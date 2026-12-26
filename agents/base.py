"""Infraestrutura base para os agentes de geração e validação de conteúdo."""

from __future__ import annotations

from abc import ABC, abstractmethod
from dataclasses import dataclass, field
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
import json


@dataclass
class AgentContext:
    """Estado compartilhado entre os agentes durante a execução do pipeline."""

    project_name: str
    style_profile: str
    output_dir: Path
    reports_dir: Path
    seed: int = 42
    artifacts: dict[str, Any] = field(default_factory=dict)
    warnings: list[str] = field(default_factory=list)
    errors: list[str] = field(default_factory=list)

    def register(self, key: str, payload: Any) -> None:
        self.artifacts[key] = payload

    def get(self, key: str, default: Any = None) -> Any:
        return self.artifacts.get(key, default)


@dataclass
class AgentResult:
    """Resultado padronizado retornado por cada agente."""

    agent_id: str
    output_key: str
    data: Any
    files_written: list[Path] = field(default_factory=list)
    summary: str = ""
    warnings: list[str] = field(default_factory=list)
    errors: list[str] = field(default_factory=list)


class BaseAgent(ABC):
    """Classe base para todos os agentes especializados do projeto."""

    agent_id: str = "base_agent"
    display_name: str = "Agente Base"
    strategy_domain: str = "geral"
    depends_on: tuple[str, ...] = ()

    def __init__(self, llm_hook: Any | None = None) -> None:
        """Permite acoplar um LLM externo (Gemini, OpenAI, Ollama) no futuro."""
        self.llm_hook = llm_hook

    @abstractmethod
    def run(self, context: AgentContext) -> AgentResult:
        """Executa a estratégia do agente e retorna seus artefatos."""

    def save_json(self, context: AgentContext, relative_path: str, payload: Any) -> Path:
        target = context.output_dir / relative_path
        target.parent.mkdir(parents=True, exist_ok=True)
        wrapped = {
            "_meta": {
                "project": context.project_name,
                "generated_by": self.agent_id,
                "strategy_domain": self.strategy_domain,
                "style_profile": context.style_profile,
                "generated_at": datetime.now(timezone.utc).isoformat(),
                "schema_version": "1.0.0",
            },
            "data": payload,
        }
        target.write_text(
            json.dumps(wrapped, indent=2, ensure_ascii=False) + "\n",
            encoding="utf-8",
        )
        return target
