"""Orquestrador multi-agente do projeto Aetherfall (MMORPG offline em Godot 4)."""

from __future__ import annotations

from datetime import datetime, timezone
from pathlib import Path
import argparse
import sys

# Permite executar tanto via `python3 -m agents.orchestrator` quanto diretamente
ROOT_DIR = Path(__file__).resolve().parent.parent
if str(ROOT_DIR) not in sys.path:
    sys.path.insert(0, str(ROOT_DIR))

from agents.llm import hook_from_environment
from agents.art_audio_agent import ArtAudioAgent
from agents.base import AgentContext, AgentResult, BaseAgent
from agents.character_gear_agent import CharacterGearAgent
from agents.combat_skill_agent import CombatSkillAgent
from agents.economy_balance_agent import EconomyBalanceAgent
from agents.map_agent import MapCreationAgent
from agents.narrative_lore_agent import NarrativeLoreAgent
from agents.progression_agent import ProgressionAgent
from agents.qa_test_agent import QATestAgent
from agents.quest_agent import QuestCreationAgent
from agents.village_life_agent import VillageLifeAgent


def build_agents() -> list[BaseAgent]:
    return [
        MapCreationAgent(),
        CharacterGearAgent(),
        NarrativeLoreAgent(hook_from_environment()),
        CombatSkillAgent(),
        EconomyBalanceAgent(),
        QuestCreationAgent(),
        ProgressionAgent(),
        VillageLifeAgent(),
        ArtAudioAgent(),
        QATestAgent(),
    ]


def resolve_execution_order(agents: list[BaseAgent]) -> list[BaseAgent]:
    by_id = {agent.agent_id: agent for agent in agents}
    ordered: list[BaseAgent] = []
    visiting: set[str] = set()
    visited: set[str] = set()

    def visit(agent_id: str) -> None:
        if agent_id in visited:
            return
        if agent_id in visiting:
            raise ValueError(f"Dependência circular detectada em: {agent_id}")
        visiting.add(agent_id)
        for dep in by_id[agent_id].depends_on:
            if dep not in by_id:
                raise ValueError(f"Agente '{agent_id}' depende de '{dep}', que não existe.")
            visit(dep)
        visiting.remove(agent_id)
        visited.add(agent_id)
        ordered.append(by_id[agent_id])

    for agent in agents:
        visit(agent.agent_id)
    return ordered


def write_markdown_report(context: AgentContext, results: list[AgentResult]) -> Path:
    report_path = context.reports_dir / "RELATORIO_PIPELINE.md"
    report_path.parent.mkdir(parents=True, exist_ok=True)
    qa = context.get("qa_report", {})

    lines = [
        f"# Relatório de Execução — {context.project_name}",
        "",
        f"- **Data (UTC):** {datetime.now(timezone.utc).strftime('%Y-%m-%d %H:%M:%S')}",
        f"- **Estilo Visual:** {context.style_profile}",
        f"- **Status QA:** `{qa.get('status', 'N/A')}` ({qa.get('passed', 0)}/{qa.get('total_checks', 0)} testes passaram)",
        "",
        "## Agentes Executados",
        "",
        "| Ordem | Agente | ID | Domínio | Resumo |",
        "| --- | --- | --- | --- | --- |",
    ]
    names = {agent.agent_id: agent.display_name for agent in build_agents()}
    for idx, res in enumerate(results, start=1):
        lines.append(
            f"| {idx} | {names[res.agent_id]} | `{res.agent_id}` | `{res.output_key}` | {res.summary} |"
        )

    lines.extend(["", "## Arquivos Gerados para o Godot 4", ""])
    for res in results:
        for file_path in res.files_written:
            shown = file_path.relative_to(ROOT_DIR) if file_path.is_relative_to(ROOT_DIR) else file_path
            lines.append(f"- `{shown}`")

    if context.errors or context.warnings:
        lines.extend(["", "## Alertas e Erros", ""])
        for err in context.errors:
            lines.append(f"- **ERRO:** {err}")
        for warn in context.warnings:
            lines.append(f"- **AVISO:** {warn}")
    else:
        lines.extend(["", "## Alertas e Erros", "", "- Nenhum erro ou aviso encontrado!"])

    report_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return report_path


def main() -> int:
    parser = argparse.ArgumentParser(description="Executa os agentes estratégicos do projeto Aetherfall.")
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=ROOT_DIR / "godot_project" / "data",
        help="Pasta onde os JSONs consumidos pelo Godot serão salvos.",
    )
    parser.add_argument(
        "--reports-dir",
        type=Path,
        default=ROOT_DIR / "reports",
        help="Pasta onde o relatório Markdown será salvo.",
    )
    parser.add_argument("--seed", type=int, default=42, help="Seed determinística do pipeline.")
    args = parser.parse_args()

    context = AgentContext(
        project_name="Aetherfall: Crônicas de Valen",
        style_profile="Semi-Anime Stylized Fantasy (Aura Kingdom contido + Torchlight II)",
        output_dir=args.output_dir.resolve(),
        reports_dir=args.reports_dir.resolve(),
        seed=args.seed,
    )

    agents = resolve_execution_order(build_agents())
    results: list[AgentResult] = []

    print(f"=== Pipeline {context.project_name} ===")
    for agent in agents:
        res = agent.run(context)
        results.append(res)
        context.warnings.extend(res.warnings)
        context.errors.extend(res.errors)
        print(f"[OK] {agent.display_name} ({agent.agent_id}) -> {res.summary}")

    report_path = write_markdown_report(context, results)
    print(f"\nRelatório gerado em: {report_path}")

    qa_status = context.get("qa_report", {}).get("status", "PASS")
    if qa_status != "PASS":
        print("[FALHA] O Agente de Análise e Testes encontrou erros críticos.")
        return 1
    print("[SUCESSO] Todos os agentes e testes de QA passaram!")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
