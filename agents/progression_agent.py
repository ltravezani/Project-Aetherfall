"""Agente de Evolução: atributos, níveis de skill, maestrias, títulos, juramentos e contratos de caça.

As escolhas vêm da pesquisa em jogos do gênero registrada em docs/PESQUISA_PROGRESSAO.md, feita pelo agente
pesquisador definido em .claude/agents/pesquisador-mmorpg.md.
"""

from __future__ import annotations

from typing import Any

from .base import AgentContext, AgentResult, BaseAgent


# Efeito de cada ponto. "attack_primary" vale só no atributo principal da classe; "attack_other", nos outros.
ATTRIBUTES = [
    {"id": "str", "name": "Força", "note": "Dano crítico, e um pouco de ataque para qualquer classe",
     "effects": {"crit_damage": 0.003}, "attack_other": 0.2},
    {"id": "agi", "name": "Agilidade", "note": "Chance crítica e defesa",
     "effects": {"crit_chance": 0.0008, "defense": 0.2}, "attack_other": 0.0},
    {"id": "vit", "name": "Vitalidade", "note": "Vida e defesa",
     "effects": {"health": 4.0, "defense": 0.1}, "attack_other": 0.0},
    {"id": "ene", "name": "Energia", "note": "Dano das skills e ganho de recurso",
     "effects": {"skill_damage": 0.001, "fury_gain": 0.003}, "attack_other": 0.0},
]
PRIMARY = {"blade_vanguard": "str", "aether_arcanist": "ene", "sylvan_ranger": "agi", "rune_gunblade": "str"}

# "per_rank": o que cada nível soma às skills que não crescem pelo dano.
SKILLS = {
    "sk_twisting_slash": {"milestone": "Um terceiro corte: 20% mais dano no total"},
    "sk_valen_leap": {"milestone": "Atordoa por 2 s, em uma área maior"},
    "sk_aether_bastion": {"milestone": "Ao acabar, o escudo explode e fere quem estiver perto",
                          "per_rank": {"duration": 0.3, "ratio": 0.01}, "growth": "+0,3 s e +1% de escudo por nível"},
    "sk_evil_spirits_homage": {"milestone": "Cada inimigo atingido devolve 3 de Mana, até 12 por onda"},
    "sk_meteor_bloom": {"milestone": "O chão fica em chamas e fere mais três vezes"},
    "sk_blink_step": {"milestone": "O ponto de partida explode e atordoa por 1 s",
                      "per_rank": {"cooldown": -0.15}, "growth": "-0,15 s de recarga por nível"},
    "sk_triple_shot": {"milestone": "Cinco flechas em vez de três"},
    "sk_vine_snare": {"milestone": "Prende por 3,5 s e as raízes ferem outra vez"},
    "sk_sylvara_hymn": {"milestone": "Continua a curar 1% da vida por segundo, por 8 s",
                        "per_rank": {"ratio": 0.008}, "growth": "+0,8% de cura por nível"},
    "sk_chrono_burst": {"milestone": "Um segundo disparo sai logo depois do primeiro"},
    "sk_turret_beacon": {"milestone": "A torreta explode quando a pressão acaba"},
    "sk_overdrive_arc": {"milestone": "Quem é atingido fica atordoado por 1 s"},
}

EXPLORATION = {
    "valen_bastion": {"stat": "gold", "value": 0.10},
    "crypt_of_embers": {"stat": "potion", "value": 0.05},
    "sylvara_canopy": {"stat": "speed", "value": 0.03},
    "frostspire_citadel": {"stat": "fury_gain", "value": 0.05},
    "lost_tower": {"stat": "damage", "value": 0.02},
}

# kind: kill (monstro), counter (contador da partida), refine, pois, chests ou quests.
TITLES = [
    ("ttl_orchard", "Sentinela do Pomar", "kill", "slime_aether", 100, "gold", 0.05),
    ("ttl_raiders", "Terror dos Saqueadores", "kill", "goblin_scavenger", 100, "speed", 0.02),
    ("ttl_embers", "Apaga-Brasas", "kill", "ember_skeleton", 100, "defense_ratio", 0.03),
    ("ttl_rites", "Cala-Rituais", "kill", "ash_cultist", 100, "fury_gain", 0.04),
    ("ttl_webs", "Corta-Teias", "kill", "sylvan_stalker", 100, "crit_chance", 0.015),
    ("ttl_nightmares", "Lenhador de Pesadelos", "kill", "corrupted_treant", 40, "health_ratio", 0.03),
    ("ttl_thaw", "Degelo", "kill", "frost_lancer", 100, "defense_ratio", 0.03),
    ("ttl_crystal", "Racha-Cristal", "kill", "crystal_golem", 40, "health_ratio", 0.03),
    ("ttl_cinder", "Fim do Rei Cinza", "kill", "boss_ignis_cinder_king", 1, "damage", 0.02),
    ("ttl_winter", "Fim do Inverno", "kill", "boss_hiberna_winter_regent", 1, "defense_ratio", 0.04),
    ("ttl_cold_blood", "Sangue Frio", "counter", "ignis_no_potion", 1, "potion", 0.05),
    ("ttl_altar", "Guardião do Altar", "counter", "altar", 3, "fury_gain", 0.04),
    ("ttl_anvil", "Mão de Bigorna", "refine", "weapon", 10, "damage", 0.02),
    ("ttl_spark", "Faísca Eterna", "refine", "weapon", 13, "damage", 0.03),
    ("ttl_brass_feet", "Pés de Latão", "pois", "", 23, "speed", 0.03),
    ("ttl_locks", "Caça-Trancas", "chests", "", 12, "gold", 0.05),
    ("ttl_bastion", "Voz do Bastião", "quests", "", 6, "xp", 0.03),
    ("ttl_hunter", "Lâmina de Aluguel", "counter", "contracts", 5, "gold", 0.05),
    ("ttl_alarm", "Quem Atende ao Alarme", "counter", "event", 6, "speed", 0.02),
    ("ttl_echo", "Ouvinte das Brasas", "counter", "echo", 5, "damage", 0.02),
]
TITLE_TEXT = {
    "counter:ignis_no_potion": "Vencer Ignis sem usar poção",
    "counter:altar": "Vencer o desafio do altar da Cripta 3 vezes",
    "counter:contracts": "Cumprir 5 contratos de caça do Capitão Kael",
    "counter:event": "Vencer 6 eventos dos mapas",
    "counter:echo": "Vencer 5 ecos da Cripta",
    "pois": "Visitar 23 lugares marcados nos mapas",
    "chests": "Abrir 12 baús",
    "quests": "Concluir 6 missões",
}

OATHS = {
    "blade_vanguard": [
        {"id": "oath_wall", "name": "Muralha", "note": "+6% de vida", "stat": "health_ratio", "value": 0.06},
        {"id": "oath_execution", "name": "Execução", "note": "+6% de dano em quem está abaixo de 30% da vida", "stat": "execute", "value": 0.06},
    ],
    "aether_arcanist": [
        {"id": "oath_spring", "name": "Fonte Etérea", "note": "+1,5 de mana por segundo", "stat": "regen", "value": 1.5},
        {"id": "oath_rupture", "name": "Ruptura", "note": "+12% de dano crítico", "stat": "crit_damage", "value": 0.12},
    ],
    "sylvan_ranger": [
        {"id": "oath_wind", "name": "Passo do Vento", "note": "A esquiva volta 0,2 s antes", "stat": "dash", "value": 0.2},
        {"id": "oath_eye", "name": "Olho Certeiro", "note": "+3% de chance crítica", "stat": "crit_chance", "value": 0.03},
    ],
    "rune_gunblade": [
        {"id": "oath_boiler", "name": "Caldeira Extra", "note": "A torreta dura mais 2 s", "stat": "turret", "value": 2.0},
        {"id": "oath_edge", "name": "Fio Rúnico", "note": "+5% de dano no golpe comum", "stat": "basic_damage", "value": 0.05},
    ],
}


def bonus_text(stat: str, value: float) -> str:
    names = {
        "gold": "de ouro", "speed": "de velocidade", "defense_ratio": "de defesa", "fury_gain": "de ganho de recurso",
        "crit_chance": "de chance crítica", "health_ratio": "de vida", "damage": "de dano", "potion": "de cura das poções",
        "xp": "de experiência",
    }
    amount = f"{value * 100:.1f}".rstrip("0").rstrip(".").replace(".", ",")
    return f"+{amount}% {names[stat]}"


class ProgressionAgent(BaseAgent):
    agent_id = "progression_agent"
    display_name = "Agente de Evolução do Personagem"
    strategy_domain = "attributes_skill_ranks_masteries_titles"
    depends_on = ("map_agent", "character_gear_agent", "combat_skill_agent", "quest_agent")

    def run(self, context: AgentContext) -> AgentResult:
        combat = context.get("combat_and_monsters", {})
        monsters = {m["id"]: m for m in combat.get("monsters", [])}
        warnings = [f"Skill sem marco: {s['id']}" for s in combat.get("skills", []) if s["id"] not in SKILLS]

        titles: list[dict[str, Any]] = []
        for title_id, name, kind, target, count, stat, value in TITLES:
            if kind == "kill":
                monster = monsters.get(target, {}).get("name", target)
                text = f"Derrotar {monster}" if count == 1 else f"Derrotar {count}: {monster}"
            elif kind == "refine":
                text = f"Refinar uma arma até +{count}"
            else:
                text = TITLE_TEXT[f"{kind}:{target}" if target else kind]
            titles.append({
                "id": title_id, "name": name, "kind": kind, "target": target, "count": count,
                "stat": stat, "value": value, "condition": text, "bonus": bonus_text(stat, value),
            })

        data = {
            "max_level": 50,
            "attributes": {"points_per_level": 3, "cap_per_level": 2, "primary_attack": 0.5, "primary": PRIMARY, "list": ATTRIBUTES},
            "skills": {
                "max_rank": 10, "levels_per_point": 2, "damage_per_rank": 0.03, "milestone_rank": 5,
                "final_cooldown": -0.1, "list": SKILLS,
            },
            "masteries": {
                # Pontos por nível do herói, nunca por monstro derrotado: 25 no nível 50 para 37 graus possíveis.
                "levels_per_point": 2,
                "weapon": {
                    "max_level": 10, "damage_per_level": 0.005,
                    "forge_level": 5, "forge_discount": 0.1, "trail_level": 10,
                },
                "bestiary": {
                    "damage": [0.01, 0.02, 0.04],
                },
                "exploration": {k: {**v, "text": bonus_text(v["stat"], v["value"])} for k, v in EXPLORATION.items()},
            },
            "titles": titles,
            "oaths": {"level": 20, "classes": OATHS},
            "contracts": {"giver": "npc_guild_captain_kael", "count": [12, 20], "elite_count": [4, 7], "gold_per_level": 35},
            "reset": {"free_until": 10, "attributes": 30, "skills": 40, "masteries": 30, "oath": 60},
        }
        context.register("progression", data)
        path = self.save_json(context, "progression.json", data)
        return AgentResult(
            agent_id=self.agent_id,
            output_key="progression",
            data=data,
            files_written=[path],
            summary=f"{len(ATTRIBUTES)} atributos, {len(SKILLS)} skills com 10 níveis, {len(titles)} títulos e {sum(len(v) for v in OATHS.values())} juramentos.",
            warnings=warnings,
        )
