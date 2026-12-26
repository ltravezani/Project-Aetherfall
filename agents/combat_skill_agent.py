"""Agente Extra 2: Combate, Habilidades, Monstros e Chefes de Dungeon."""

from __future__ import annotations

from typing import Any

from .base import AgentContext, AgentResult, BaseAgent


# Ecos da Cripta: cada visita tem um efeito bom e um ruim. Quem lê "stats" é scripts/systems/echoes.gd.
ECHOES: dict[str, Any] = {
    "quest": "q_main_03_ember_seal",
    "min_level": 20,
    "kills": 14,
    "good": [
        {"id": "gold", "name": "Cinza Dourada", "text": "Os monstros deixam 60% mais ouro", "icon": "gold", "stats": {"gold": 0.6}},
        {"id": "fist", "name": "Punho de Brasa", "text": "Você causa 20% mais dano", "icon": "attack", "stats": {"damage": 0.2}},
        {"id": "wind", "name": "Passo Leve", "text": "Você anda 15% mais rápido", "icon": "speed", "stats": {"speed": 0.15}},
        {"id": "spring", "name": "Fonte Fervente", "text": "Um frasco volta a cada 3 monstros", "icon": "potion", "stats": {"potion_kills": -3}},
        {"id": "blood", "name": "Brasa que Cura", "text": "Cada monstro derrotado cura 4% da vida", "icon": "health", "stats": {"heal_on_kill": 0.04}},
        {"id": "clock", "name": "Relógio Adiantado", "text": "As skills voltam 15% mais cedo", "icon": "cooldown", "stats": {"cooldown": 0.15}},
        {"id": "vault", "name": "Cofre Rachado", "text": "O baú do fim guarda mais um equipamento", "icon": "chest", "stats": {"prize": 1}},
    ],
    "bad": [
        {"id": "hide", "name": "Casca Grossa", "text": "Os monstros têm 30% mais vida", "icon": "defense", "stats": {"monster_health": 0.3}},
        {"id": "claws", "name": "Garras Quentes", "text": "Os monstros causam 25% mais dano", "icon": "crit_damage", "stats": {"monster_attack": 0.25}},
        {"id": "rush", "name": "Passo Febril", "text": "Os monstros são 25% mais rápidos", "icon": "wings", "stats": {"monster_speed": 0.25}},
        {"id": "court", "name": "Corte do Rei", "text": "Um em cada três monstros é de elite", "icon": "boss", "stats": {"elite_chance": 0.33}},
        {"id": "ceiling", "name": "Teto em Brasa", "text": "Círculos de brasa aparecem sob os seus pés", "icon": "fire_resist", "stats": {"embers": 0.09}},
        {"id": "drought", "name": "Frasco Seco", "text": "As poções curam metade", "icon": "dismantle", "stats": {"potion_cut": 0.5}},
    ],
}


class CombatSkillAgent(BaseAgent):
    agent_id = "combat_skill_agent"
    display_name = "Agente de Combate, Skills e Chefes"
    strategy_domain = "combat_skills_and_enemies"
    depends_on = ("character_gear_agent", "map_agent")

    def run(self, context: AgentContext) -> AgentResult:
        skills: list[dict[str, Any]] = [
            # Vanguarda da Lâmina
            {"id": "sk_twisting_slash", "class_id": "blade_vanguard", "name": "Corte Giratório", "kind": "aoe_melee", "cooldown": 2.5, "cost": 12, "power_ratio": 1.6, "note": "Giro de 360° que fere todos em volta"},
            {"id": "sk_valen_leap", "class_id": "blade_vanguard", "name": "Salto do Bastião", "kind": "gap_closer", "cooldown": 6.0, "cost": 18, "power_ratio": 1.9, "note": "Salta até o alvo e atordoa quem estiver no chão"},
            {"id": "sk_aether_bastion", "class_id": "blade_vanguard", "name": "Égide de Fúria", "kind": "buff", "cooldown": 14.0, "cost": 25, "power_ratio": 0.0, "note": "+35% de defesa e um escudo por 6 s"},
            # Arcanista Etéreo
            {"id": "sk_evil_spirits_homage", "class_id": "aether_arcanist", "name": "Espiral Astral", "kind": "aoe_ranged", "cooldown": 3.0, "cost": 22, "power_ratio": 1.75, "note": "Oito espíritos saem em espiral e ferem em duas ondas"},
            {"id": "sk_meteor_bloom", "class_id": "aether_arcanist", "name": "Chuva de Meteoros", "kind": "aoe_ground", "cooldown": 8.0, "cost": 35, "power_ratio": 2.6, "note": "Marca o chão com um círculo dourado e derruba cinco meteoros"},
            {"id": "sk_blink_step", "class_id": "aether_arcanist", "name": "Passo Etéreo", "kind": "mobility", "cooldown": 5.0, "cost": 15, "power_ratio": 0.0, "note": "Teleporte curto que escapa de golpes avisados"},
            # Guardiã Silvestre
            {"id": "sk_triple_shot", "class_id": "sylvan_ranger", "name": "Disparo Triplo", "kind": "cone_ranged", "cooldown": 1.8, "cost": 10, "power_ratio": 1.4, "note": "Três flechas em leque que atravessam os inimigos"},
            {"id": "sk_vine_snare", "class_id": "sylvan_ranger", "name": "Prisão de Raízes", "kind": "cc_aoe", "cooldown": 9.0, "cost": 24, "power_ratio": 1.2, "note": "Raízes prendem os inimigos da área por 2,5 s"},
            {"id": "sk_sylvara_hymn", "class_id": "sylvan_ranger", "name": "Hino de Sylvara", "kind": "buff_heal", "cooldown": 12.0, "cost": 28, "power_ratio": 0.0, "note": "Cura 18% da vida e ataca 15% mais rápido por 8 s"},
            # Artífice Rúnico
            {"id": "sk_chrono_burst", "class_id": "rune_gunblade", "name": "Rajada Crono", "kind": "mid_range", "cooldown": 2.2, "cost": 14, "power_ratio": 1.55, "note": "Corte rápido seguido de um disparo que atravessa"},
            {"id": "sk_turret_beacon", "class_id": "rune_gunblade", "name": "Torreta Etérea", "kind": "summon", "cooldown": 15.0, "cost": 32, "power_ratio": 0.9, "note": "Monta uma torreta a vapor que atira por 10 s"},
            {"id": "sk_overdrive_arc", "class_id": "rune_gunblade", "name": "Arco de Sobrecarga", "kind": "aoe_dash", "cooldown": 7.0, "cost": 24, "power_ratio": 2.2, "note": "Avanço elétrico que fere tudo no caminho"},
        ]

        # "typical_slot": a peça que aquela espécie mais deixa cair, motivo para caçar uma ou outra.
        monsters: list[dict[str, Any]] = [
            {"id": "slime_aether", "name": "Slime Etéreo", "map_id": "valen_bastion", "level": 2, "hp": 85, "atk": 9, "xp": 28, "tier": "normal", "typical_slot": "earrings"},
            {"id": "goblin_scavenger", "name": "Goblin Saqueador", "map_id": "valen_bastion", "level": 6, "hp": 175, "atk": 16, "xp": 54, "tier": "normal", "typical_slot": "gloves"},
            {"id": "sylvan_stalker", "name": "Espreitadora Rubra", "map_id": "sylvara_canopy", "level": 15, "hp": 420, "atk": 32, "xp": 320, "tier": "normal", "typical_slot": "boots"},
            {"id": "corrupted_treant", "name": "Ent Corrompido", "map_id": "sylvara_canopy", "level": 22, "hp": 860, "atk": 48, "xp": 900, "tier": "elite", "typical_slot": "armor"},
            {"id": "frost_lancer", "name": "Lanceiro Gélido", "map_id": "frostspire_citadel", "level": 22, "hp": 1050, "atk": 62, "xp": 1300, "tier": "normal", "typical_slot": "weapon"},
            {"id": "crystal_golem", "name": "Golem de Cristal", "map_id": "frostspire_citadel", "level": 27, "hp": 2100, "atk": 82, "xp": 3200, "tier": "elite", "typical_slot": "ring"},
            {"id": "ember_skeleton", "name": "Esqueleto das Brasas", "map_id": "crypt_of_embers", "level": 6, "hp": 210, "atk": 21, "xp": 95, "tier": "normal", "typical_slot": "helmet"},
            {"id": "ash_cultist", "name": "Cultista das Cinzas", "map_id": "crypt_of_embers", "level": 8, "hp": 260, "atk": 27, "xp": 140, "tier": "normal", "typical_slot": "pendant"},
            {"id": "forge_bonecaller", "name": "Ossomante da Fundição", "map_id": "crypt_of_embers", "level": 10, "hp": 330, "atk": 30, "xp": 230, "tier": "normal", "typical_slot": "armor"},
            {
                "id": "boss_ignis_cinder_king",
                "name": "Ignis, o Rei Cinza",
                "map_id": "crypt_of_embers",
                "level": 12,
                "hp": 7200,
                "atk": 66,
                "xp": 2400,
                "tier": "boss",
                "phases": [
                    {"hp_threshold": 100, "mechanic": "Círculo de Brasas telegrafado no chão + invocação de 2 Esqueletos"},
                    {"hp_threshold": 60, "mechanic": "Onda de Choque giratória em cruz (força uso de dash/esquiva)"},
                    {"hp_threshold": 25, "mechanic": "Fúria do Rei Cinza: chuva de meteoros contínua e arena em chamas nas bordas"},
                ],
            },
            {"id": "clockwork_sentry", "name": "Sentinela de Corda", "map_id": "lost_tower", "level": 28, "hp": 1550, "atk": 76, "xp": 2300, "tier": "normal", "typical_slot": "pants"},
            {
                "id": "boss_hiberna_winter_regent",
                "name": "Hiberna, a Regente do Inverno",
                "map_id": "lost_tower",
                "level": 30,
                "hp": 27000,
                "atk": 128,
                "xp": 26000,
                "tier": "boss",
                "phases": [
                    {"hp_threshold": 100, "mechanic": "Lanças de gelo em linha reta, avisadas no chão + invocação de 2 Lanceiros"},
                    {"hp_threshold": 65, "mechanic": "Ponteiros do Relógio: dois feixes de gelo giram aos saltos, a cada tique"},
                    {"hp_threshold": 30, "mechanic": "Fim do Tempo: nevasca que fere quem está longe do braseiro aceso, que muda de lugar"},
                ],
            },
        ]

        payload = {"skills": skills, "monsters": monsters, "echoes": ECHOES}
        path = self.save_json(context, "combat_and_monsters.json", payload)
        context.register("combat_and_monsters", payload)
        return AgentResult(
            agent_id=self.agent_id,
            output_key="combat_and_monsters",
            data=payload,
            files_written=[path],
            summary=f"{len(skills)} habilidades (3 por classe) e {len(monsters)} inimigos (incluindo 2 chefes com 3 fases).",
        )
