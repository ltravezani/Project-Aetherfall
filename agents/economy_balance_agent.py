"""Agente Extra 3: Balanceamento, Curva de XP, Drop Tables e Economia (+0 a +15)."""

from __future__ import annotations

from typing import Any

from .base import AgentContext, AgentResult, BaseAgent


MATERIALS = [
    {"id": "mat_aether_dust", "name": "Pó etéreo básico", "color_hex": "#8BE9FF"},
    {"id": "gem_bless", "name": "Joia da Bênção", "color_hex": "#6EA8FF"},
    {"id": "gem_soul", "name": "Joia da Alma", "color_hex": "#5EEAD4"},
    {"id": "gem_chaos", "name": "Joia do Caos", "color_hex": "#C084FC"},
    {"id": "mat_star_crystal", "name": "Cristal Estelar", "color_hex": "#FDE68A"},
    {"id": "mat_cinder_core", "name": "Núcleo do Rei Cinza", "color_hex": "#FB7185"},
    {"id": "mat_protection", "name": "Amuleto de Proteção", "color_hex": "#F5F5F4"},
]


# "speed" soma à velocidade do herói. Preço zero: não está à venda, é prêmio.
MOUNTS = [
    {"id": "mnt_brass_steed", "name": "Corcel de Latão", "price": 2500, "level": 8, "speed": 0.45,
     "text": "O modelo do estábulo do Bastião: caldeira pequena, coração teimoso."},
    {"id": "mnt_steam_stag", "name": "Cervo a Vapor", "price": 12000, "level": 18, "speed": 0.6,
     "text": "Feito para as trilhas de Sylvara. Os galhos acendem quando ele corre."},
    {"id": "mnt_winter_courser", "name": "Corcel do Inverno", "price": 0, "level": 26, "speed": 0.75,
     "text": "Só atende a quem venceu a dona da Torre Perdida."},
]


class EconomyBalanceAgent(BaseAgent):
    agent_id = "economy_balance_agent"
    display_name = "Agente de Balanceamento e Economia"
    strategy_domain = "xp_curve_drops_and_upgrades"
    depends_on = ("character_gear_agent", "combat_skill_agent")

    def run(self, context: AgentContext) -> AgentResult:
        xp_curve = [
            {
                "level": lvl,
                "xp_to_next": int(100 * (lvl ** 1.65)),
                "recommended_power": int(20 + lvl * 8.5),
            }
            for lvl in range(1, 51)
        ]

        upgrade_table = []
        for target_lvl in range(1, 16):
            # "options": cada lista pede um material; dentro dela, qualquer um serve.
            if target_lvl <= 6:
                success_rate = 1.0
                penalty = "nenhuma"
                cost_gold = target_lvl * 150
                material = "Joia da Bênção (ou pó etéreo básico)"
                options = [["mat_aether_dust", "gem_bless"]]
            elif target_lvl <= 9:
                success_rate = round(0.85 - (target_lvl - 7) * 0.1, 2)
                penalty = "mantém nível (sem perda total no modo offline amigável)"
                cost_gold = target_lvl * 450
                material = "Joia da Alma"
                options = [["gem_soul"]]
            elif target_lvl <= 12:
                success_rate = round(0.6 - (target_lvl - 10) * 0.08, 2)
                penalty = "reduz 1 nível (evitável com Amuleto de Proteção)"
                cost_gold = target_lvl * 1100
                material = "Joia do Caos + Cristal Estelar"
                options = [["gem_chaos"], ["mat_star_crystal"]]
            else:
                success_rate = round(0.4 - (target_lvl - 13) * 0.07, 2)
                penalty = "reduz 2 níveis (evitável com Amuleto de Proteção)"
                cost_gold = target_lvl * 2200
                material = "Núcleo do Rei Cinza + Joia do Caos"
                options = [["mat_cinder_core"], ["gem_chaos"]]

            upgrade_table.append(
                {
                    "target_upgrade": f"+{target_lvl}",
                    "success_rate": success_rate,
                    "gold_cost": cost_gold,
                    "material": material,
                    "material_options": options,
                    "fail_penalty": penalty,
                    "power_multiplier": round(1.0 + target_lvl * 0.09, 2),
                }
            )

        drop_tables: dict[str, Any] = {
            "normal_monster": {
                "gold_chance": 0.72,
                "potion_chance": 0.04,
                "equipment_chance": 0.14,
                "unique_chance": 0.0015,
                "rarity_weights": {"normal": 0.58, "magic": 0.28, "rare": 0.10, "excellent": 0.035, "ancient": 0.005},
                "material_chances": {
                    "mat_aether_dust": 0.45, "gem_bless": 0.06, "gem_soul": 0.03,
                    "gem_chaos": 0.012, "mat_star_crystal": 0.012, "mat_protection": 0.008,
                },
            },
            "elite_monster": {
                "gold_chance": 1.0,
                "potion_chance": 0.12,
                "equipment_chance": 0.48,
                "unique_chance": 0.03,
                "rarity_weights": {"normal": 0.20, "magic": 0.34, "rare": 0.28, "excellent": 0.14, "ancient": 0.04},
                "material_chances": {
                    "mat_aether_dust": 0.80, "gem_bless": 0.25, "gem_soul": 0.15,
                    "gem_chaos": 0.08, "mat_star_crystal": 0.08, "mat_protection": 0.04,
                },
            },
            "boss_ignis_cinder_king": {
                "gold_chance": 1.0,
                "guaranteed_gems": 3,
                "equipment_rolls": 3,
                "unique_chance": 0.35,
                "rarity_weights": {"normal": 0.0, "magic": 0.05, "rare": 0.35, "excellent": 0.40, "ancient": 0.20},
                "featured_drops": ["wpn_crimson_fang", "acc_ember_ring", "arm_valen_plate"],
                "material_chances": {
                    "mat_cinder_core": 1.0, "gem_chaos": 0.60, "mat_star_crystal": 0.40, "mat_protection": 0.25,
                },
            },
            "boss_hiberna_winter_regent": {
                "gold_chance": 1.0,
                "guaranteed_gems": 5,
                "equipment_rolls": 4,
                "unique_chance": 0.50,
                "rarity_weights": {"normal": 0.0, "magic": 0.0, "rare": 0.25, "excellent": 0.45, "ancient": 0.30},
                "featured_drops": ["acc_glacier_ring", "acc_broken_moon_pendant", "acc_living_crystal_earrings"],
                "material_chances": {
                    "mat_star_crystal": 1.0, "gem_chaos": 0.85, "mat_protection": 0.50, "mat_cinder_core": 0.35,
                },
            },
        }

        payload = {
            "xp_curve": xp_curve,
            "materials": MATERIALS,
            "upgrade_table": upgrade_table,
            "drop_tables": drop_tables,
            "mounts": MOUNTS,
        }
        path = self.save_json(context, "economy_and_balance.json", payload)
        context.register("economy_and_balance", payload)
        return AgentResult(
            agent_id=self.agent_id,
            output_key="economy_and_balance",
            data=payload,
            files_written=[path],
            summary="Curva de XP (nível 1–50), tabela de refino (+1 a +15) e drop tables balanceadas.",
        )
