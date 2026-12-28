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
    {"id": "mat_hour_shard", "name": "Fragmento de Hora", "color_hex": "#B08CFF"},
    {"id": "mat_dew_drop", "name": "Gota do Orvalho", "color_hex": "#8CF5D2"},
]

MAX_LEVEL = 110


def usual_xp(level: int) -> float:
    """Experiência de um monstro comum desse nível; a mesma conta de scripts/monsters/monster.gd."""
    return 20 + 0.12 * level**3


def xp_to_next(level: int) -> int:
    """Até o 49, a curva de sempre. Dali em diante, quantos monstros do próprio nível cada nível pede: 5 no 50, 25 no 75, 40 no 100, 46 no 110."""
    if level < 50:
        return int(100 * (level**1.65))
    kills = 5 + (level - 50) * 0.8 if level <= 75 else 25 + (level - 75) * 0.6
    return round(usual_xp(level) * kills / 100) * 100


# "speed" soma à velocidade do herói. Preço zero: não está à venda, é prêmio.
MOUNTS = [
    {"id": "mnt_brass_steed", "name": "Corcel de Latão", "price": 2500, "level": 8, "speed": 0.2,
     "text": "O modelo do estábulo do Bastião: caldeira pequena, coração teimoso."},
    {"id": "mnt_steam_stag", "name": "Cervo a Vapor", "price": 12000, "level": 18, "speed": 0.28,
     "text": "Feito para as trilhas de Sylvara. Os galhos acendem quando ele corre."},
    {"id": "mnt_winter_courser", "name": "Corcel do Inverno", "price": 0, "level": 26, "speed": 0.35,
     "text": "Só atende a quem venceu a dona da Torre Perdida."},
    {"id": "mnt_black_iron", "name": "Corcel de Ferro Negro", "price": 90000, "level": 55, "speed": 0.35,
     "text": "Chegou a Valen cem anos antes de ser montado. Toren jura que ele já sabia o próprio nome."},
    {"id": "mnt_bell_strider", "name": "Andarilho do Sino", "price": 0, "level": 75, "speed": 0.38,
     "text": "Feito do que sobrou do Sineiro das Três Horas. Cada passo dele bate certo."},
    {"id": "mnt_white_stag", "name": "Cervo Branco", "price": 0, "level": 95, "speed": 0.42,
     "text": "Filho de Othrael. O Thandor não vende: troca, com a Savra de testemunha, e só com quem o cervo escolher."},
]

# O que a intendência de Vésper troca por Fragmentos de Hora. "kind": weapon, set, unique, material ou mount.
HOUR_SHOP = [
    {"id": "offer_bless", "name": "Três Joias da Bênção", "kind": "material", "target": "gem_bless", "count": 3, "cost": 4},
    {"id": "offer_soul", "name": "Três Joias da Alma", "kind": "material", "target": "gem_soul", "count": 3, "cost": 6},
    {"id": "offer_protection", "name": "Amuleto de Proteção", "kind": "material", "target": "mat_protection", "count": 1, "cost": 8},
    {"id": "offer_core", "name": "Núcleo do Rei Cinza", "kind": "material", "target": "mat_cinder_core", "count": 1, "cost": 10},
    {"id": "offer_set", "name": "Peça do conjunto de Vésper da sua classe", "kind": "set", "target": "", "level": 80, "count": 1, "cost": 30},
    {"id": "offer_weapon", "name": "Arma da resistência da sua classe", "kind": "weapon", "target": "", "level": 75, "count": 1, "cost": 45},
    {"id": "offer_wings", "name": "Asas de Vésper da sua classe", "kind": "wings", "target": "", "level": 80, "count": 1, "cost": 80},
    {"id": "offer_unique", "name": "Item único do Sineiro para a sua classe", "kind": "unique", "target": "", "level": 80, "count": 1, "cost": 120},
]

# O que a Savra, em Altacopa, troca por Gotas do Orvalho.
DEW_SHOP = [
    {"id": "dew_soul", "name": "Quatro Joias da Alma", "kind": "material", "target": "gem_soul", "count": 4, "cost": 6},
    {"id": "dew_chaos", "name": "Três Joias do Caos", "kind": "material", "target": "gem_chaos", "count": 3, "cost": 8},
    {"id": "dew_protection", "name": "Amuleto de Proteção", "kind": "material", "target": "mat_protection", "count": 1, "cost": 7},
    {"id": "dew_core", "name": "Núcleo do Rei Cinza", "kind": "material", "target": "mat_cinder_core", "count": 1, "cost": 9},
    {"id": "dew_set", "name": "Peça do conjunto de Altacopa da sua classe", "kind": "set", "target": "", "level": 100, "count": 1, "cost": 40},
    {"id": "dew_weapon", "name": "Arma de Altacopa da sua classe", "kind": "weapon", "target": "", "level": 100, "count": 1, "cost": 70},
    {"id": "dew_wings", "name": "Asas de Altacopa da sua classe", "kind": "wings", "target": "", "level": 100, "count": 1, "cost": 110},
    {"id": "dew_mount", "name": "Cervo Branco", "kind": "mount", "target": "mnt_white_stag", "level": 95, "count": 1, "cost": 90},
]
# Quantas gotas deixa quem tem "coin": [chance, menos, mais]. Os chefes sempre deixam.
COIN_DROPS = {"normal": [0.3, 1, 1], "elite": [1.0, 1, 2], "boss": [1.0, 8, 12]}


class EconomyBalanceAgent(BaseAgent):
    agent_id = "economy_balance_agent"
    display_name = "Agente de Balanceamento e Economia"
    strategy_domain = "xp_curve_drops_and_upgrades"
    depends_on = ("character_gear_agent", "combat_skill_agent")

    def run(self, context: AgentContext) -> AgentResult:
        xp_curve = [
            {
                "level": lvl,
                "xp_to_next": xp_to_next(lvl),
                "recommended_power": int(20 + lvl * 8.5),
            }
            for lvl in range(1, MAX_LEVEL + 1)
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
            "boss_alaric_thaw_prince": {
                "gold_chance": 1.0,
                "guaranteed_gems": 6,
                "equipment_rolls": 5,
                "unique_chance": 0.60,
                "rarity_weights": {"normal": 0.0, "magic": 0.0, "rare": 0.10, "excellent": 0.45, "ancient": 0.45},
                "featured_drops": ["wpn_spring_oath", "acc_prince_ring"],
                "material_chances": {
                    "mat_star_crystal": 1.0, "gem_chaos": 1.0, "mat_protection": 0.70, "mat_cinder_core": 0.70,
                },
            },
        }
        # Os três Ponteiros do Meridiano, cada um com a arma do lugar que guarda.
        for boss, featured in (
            ("boss_hand_hours", ["wpn_slag_cannon", "wpn_vesper_oath", "acc_wrong_hour_ring"]),
            ("boss_hand_minutes", ["wpn_wire_bow", "wpn_glass_garden", "acc_glass_seed_earrings"]),
            ("boss_hand_seconds", ["acc_vesper_hourglass", "wpn_glass_garden", "wpn_vesper_oath"]),
        ):
            drop_tables[boss] = {
                "gold_chance": 1.0,
                "guaranteed_gems": 5,
                "equipment_rolls": 4,
                "unique_chance": 0.45,
                "rarity_weights": {"normal": 0.0, "magic": 0.0, "rare": 0.15, "excellent": 0.50, "ancient": 0.35},
                "featured_drops": featured,
                "material_chances": {
                    "mat_star_crystal": 1.0, "gem_chaos": 0.90, "mat_protection": 0.60, "mat_cinder_core": 0.60, "mat_hour_shard": 1.0,
                },
            }
        drop_tables["boss_meridian"] = {
            "gold_chance": 1.0,
            "guaranteed_gems": 8,
            "equipment_rolls": 6,
            "unique_chance": 0.70,
            "rarity_weights": {"normal": 0.0, "magic": 0.0, "rare": 0.0, "excellent": 0.45, "ancient": 0.55},
            "featured_drops": ["wpn_hour_hand", "wpn_noon_star", "wpn_second_bow", "wpn_minute_cutter", "acc_meridian_ring"],
            "material_chances": {
                "mat_star_crystal": 1.0, "gem_chaos": 1.0, "mat_protection": 1.0, "mat_cinder_core": 1.0, "mat_hour_shard": 1.0,
            },
        }
        # O chefe de três em três horas: as peças que ninguém mais guarda.
        drop_tables["boss_bell_ringer"] = {
            "gold_chance": 1.0,
            "guaranteed_gems": 10,
            "equipment_rolls": 6,
            "unique_chance": 0.60,
            "rarity_weights": {"normal": 0.0, "magic": 0.0, "rare": 0.0, "excellent": 0.35, "ancient": 0.65},
            "featured_drops": ["unq_last_gate_helm", "unq_stolen_minutes", "unq_patient_sky", "unq_restless_boiler",
                               "wing_vesper_banner", "wing_glass_choir", "wing_sunless_moth", "wing_noon_gears"],
            "material_chances": {
                "mat_star_crystal": 1.0, "gem_chaos": 1.0, "mat_protection": 1.0, "mat_cinder_core": 1.0, "mat_hour_shard": 1.0,
            },
        }

        # Capítulo 4: o cervo, o castelão e a rainha.
        for boss, gems, rolls, chance, weights, featured in (
            ("boss_othrael", 6, 5, 0.50, {"rare": 0.05, "excellent": 0.50, "ancient": 0.45}, ["acc_leaf_earrings", "acc_dew_pendant", "wpn_hour_hand", "bts_dawn"]),
            ("boss_castellan", 7, 5, 0.55, {"rare": 0.0, "excellent": 0.50, "ancient": 0.50}, ["arm_dawn", "hlm_dawn", "pnt_dawn", "glv_dawn"]),
            ("boss_naevra", 10, 7, 0.75, {"rare": 0.0, "excellent": 0.30, "ancient": 0.70}, ["wpn_dawn_branch", "wing_dawn_feathers", "acc_naevra_ring", "arm_dawn"]),
        ):
            drop_tables[boss] = {
                "gold_chance": 1.0,
                "guaranteed_gems": gems,
                "equipment_rolls": rolls,
                "unique_chance": chance,
                "rarity_weights": {"normal": 0.0, "magic": 0.0, **weights},
                "featured_drops": featured,
                "material_chances": {
                    "mat_star_crystal": 1.0, "gem_chaos": 1.0, "mat_protection": 0.90, "mat_cinder_core": 0.90, "mat_dew_drop": 1.0,
                },
            }

        payload = {
            "xp_curve": xp_curve,
            "materials": MATERIALS,
            "upgrade_table": upgrade_table,
            "drop_tables": drop_tables,
            "mounts": MOUNTS,
            "hour_shop": HOUR_SHOP,
            "dew_shop": DEW_SHOP,
            "coin_drops": COIN_DROPS,
        }
        path = self.save_json(context, "economy_and_balance.json", payload)
        context.register("economy_and_balance", payload)
        return AgentResult(
            agent_id=self.agent_id,
            output_key="economy_and_balance",
            data=payload,
            files_written=[path],
            summary="Curva de XP (nível 1–110), tabela de refino (+1 a +15) e drop tables balanceadas.",
        )
