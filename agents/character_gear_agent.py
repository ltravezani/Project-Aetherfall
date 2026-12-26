"""Agente 3: Criação de Personagens, Classes e Equipamentos (+0 a +15 estilo MU + Torchlight)."""

from __future__ import annotations

from typing import Any

from .base import AgentContext, AgentResult, BaseAgent


# Defesa total de cada conjunto e as peças que acompanham o peito. O peito fica com 45%.
DEFENSE_SHARE = {"helmet": 0.15, "gloves": 0.10, "pants": 0.20, "boots": 0.10}
PIECE_PREFIX = {"helmet": "hlm", "gloves": "glv", "pants": "pnt", "boots": "bts"}
# Bônus que só aquela peça tem, nos níveis 3, 10 e 20.
PIECE_BONUS = {
    "helmet": ("Redução de Recarga", {3: 2, 10: 3, 20: 4}),
    "gloves": ("Dano do Golpe Comum", {3: 3, 10: 4, 20: 6}),
    "pants": ("Vida Máxima", {3: 2, 10: 3, 20: 4}),
    "boots": ("Velocidade", {3: 3, 10: 4, 20: 5}),
}
SETS: list[dict[str, Any]] = [
    {"id": "set_valen_guard", "name": "Guarda de Valen", "key": "valen", "class_id": "blade_vanguard", "rarity": "rare", "req_level": 10, "defense": 32,
     "two": "Vida Máxima", "four": ("sk_twisting_slash", "Corte Giratório", 8),
     "pieces": {"helmet": "Elmo da Guarda de Valen", "gloves": "Manoplas da Guarda de Valen", "pants": "Coxotes da Guarda de Valen", "boots": "Grevas da Guarda de Valen"}},
    {"id": "set_astral_weave", "name": "Trama Astral", "key": "astral", "class_id": "aether_arcanist", "rarity": "rare", "req_level": 10, "defense": 22,
     "two": "Regeneração de Recurso", "four": ("sk_evil_spirits_homage", "Espiral Astral", 8),
     "pieces": {"helmet": "Tiara Astral", "gloves": "Luvas Astrais", "pants": "Saiote Astral", "boots": "Botas Astrais"}},
    {"id": "set_emerald_hunt", "name": "Caçada Esmeralda", "key": "emerald", "class_id": "sylvan_ranger", "rarity": "rare", "req_level": 10, "defense": 26,
     "two": "Velocidade", "four": ("sk_triple_shot", "Disparo Triplo", 8),
     "pieces": {"helmet": "Coroa de Folhas Esmeralda", "gloves": "Braçadeiras Esmeralda", "pants": "Calças da Caçada Esmeralda", "boots": "Botas da Caçada Esmeralda"}},
    {"id": "set_chronos_artificer", "name": "Artífice do Tempo", "key": "clockwork", "class_id": "rune_gunblade", "rarity": "rare", "req_level": 10, "defense": 28,
     "two": "Redução de Recarga", "four": ("sk_chrono_burst", "Rajada Crono", 8),
     "pieces": {"helmet": "Óculos de Engrenagem", "gloves": "Luvas de Engrenagem", "pants": "Calças de Engrenagem", "boots": "Botas de Engrenagem"}},
    {"id": "set_living_sap", "name": "Seiva Viva", "key": "sap", "class_id": "blade_vanguard", "rarity": "excellent", "req_level": 20, "defense": 54,
     "two": "Vida Máxima", "four": ("sk_valen_leap", "Salto do Bastião", 10),
     "pieces": {"helmet": "Elmo da Seiva", "gloves": "Manoplas da Seiva", "pants": "Coxotes da Seiva", "boots": "Grevas da Seiva"}},
    {"id": "set_drowned_moon", "name": "Lua Submersa", "key": "moon", "class_id": "aether_arcanist", "rarity": "excellent", "req_level": 20, "defense": 40,
     "two": "Redução de Recarga", "four": ("sk_meteor_bloom", "Chuva de Meteoros", 10),
     "pieces": {"helmet": "Tiara da Lua Submersa", "gloves": "Luvas da Lua Submersa", "pants": "Saiote da Lua Submersa", "boots": "Botas da Lua Submersa"}},
    {"id": "set_grove_guardians", "name": "Guardiões do Bosque", "key": "guardian", "class_id": "sylvan_ranger", "rarity": "excellent", "req_level": 20, "defense": 46,
     "two": "Vida Máxima", "four": ("sk_vine_snare", "Prisão de Raízes", 10),
     "pieces": {"helmet": "Galhada dos Guardiões", "gloves": "Braçadeiras dos Guardiões", "pants": "Calças dos Guardiões", "boots": "Botas dos Guardiões"}},
    {"id": "set_boilermaker", "name": "Mestre Caldeireiro", "key": "boiler", "class_id": "rune_gunblade", "rarity": "excellent", "req_level": 20, "defense": 49,
     "two": "Dano do Golpe Comum", "four": ("sk_turret_beacon", "Torreta Etérea", 10),
     "pieces": {"helmet": "Elmo de Caldeireiro", "gloves": "Luvas de Caldeireiro", "pants": "Calças de Caldeireiro", "boots": "Botas de Caldeireiro"}},
]
# Itens únicos: mudam o jeito de uma skill. No jogo, só dois podem estar em uso.
# Classe, id, nome, lugar, nível, números, skill, efeito no código e o texto da ficha.
UNIQUES: list[tuple[Any, ...]] = [
    ("blade_vanguard", "unq_whirlwind_gauntlets", "Manoplas do Redemoinho", "gloves", 12, {"defense": 4, "bonus": "+5% Dano do Golpe Comum"}, "sk_twisting_slash", "spin_refund",
     "Cada inimigo atingido pelo Corte Giratório tira 0,3 s da recarga do Salto do Bastião, até 1,5 s."),
    ("blade_vanguard", "unq_lodestone_greaves", "Grevas do Ímã Abissal", "boots", 18, {"defense": 6, "bonus": "+5% Velocidade"}, "sk_valen_leap", "leap_pull",
     "A queda do Salto do Bastião puxa para perto quem estiver a até 5 m."),
    ("blade_vanguard", "unq_vengeance_plate", "Couraça da Vingança", "armor", 24, {"defense": 31, "bonus": "+4% Vida Máxima"}, "sk_aether_bastion", "aegis_thorns",
     "Com a Égide de Fúria, cada golpe recebido devolve 40% do seu ataque a quem estiver a até 3 m, uma vez por segundo."),
    ("aether_arcanist", "unq_echoing_crown", "Coroa do Eco Estelar", "helmet", 12, {"defense": 5, "bonus": "+4% Redução de Recarga"}, "sk_evil_spirits_homage", "spiral_return",
     "Uma terceira onda da Espiral Astral volta para o centro, com 35% do dano."),
    ("aether_arcanist", "unq_homeward_boots", "Botas do Caminho de Volta", "boots", 18, {"defense": 5, "bonus": "+5% Velocidade"}, "sk_blink_step", "blink_back",
     "Use o Passo Etéreo de novo em até 3 s para voltar ao ponto de partida, sem custo."),
    ("aether_arcanist", "unq_lonely_comet", "Cajado do Cometa Solitário", "weapon", 24, {"power": 106}, "sk_meteor_bloom", "lone_meteor",
     "A Chuva de Meteoros vira um só meteoro: 25% mais dano e 1 s de atordoamento, em uma área 30% menor."),
    ("sylvan_ranger", "unq_boomerang_bracers", "Braçadeiras da Flecha que Volta", "gloves", 12, {"defense": 4, "bonus": "+5% Dano do Golpe Comum"}, "sk_triple_shot", "arrow_return",
     "As flechas do Disparo Triplo voltam para você e ferem de novo, com 40% do dano."),
    ("sylvan_ranger", "unq_hungry_roots", "Calças das Raízes Famintas", "pants", 18, {"defense": 9, "bonus": "+4% Vida Máxima"}, "sk_vine_snare", "root_spread",
     "Quem morre preso na Prisão de Raízes passa as raízes ao vizinho mais próximo por 1,5 s."),
    ("sylvan_ranger", "unq_endless_song", "Amuleto do Canto sem Fim", "pendant", 24, {"bonus": "+22% Regeneração de Recurso, +5% Velocidade"}, "sk_sylvara_hymn", "free_shots",
     "Depois do Hino de Sylvara, os três Disparos Triplos seguintes não gastam Foco."),
    ("rune_gunblade", "unq_twin_goggles", "Óculos dos Gêmeos de Latão", "helmet", 12, {"defense": 6, "bonus": "+4% Redução de Recarga"}, "sk_turret_beacon", "twin_turrets",
     "A Torreta Etérea vem em dupla, e cada uma causa 60% do dano."),
    ("rune_gunblade", "unq_rewinding_boots", "Botas da Corda Infinita", "boots", 18, {"defense": 5, "bonus": "+5% Velocidade"}, "sk_overdrive_arc", "arc_rewind",
     "Atravessar uma torreta com o Arco de Sobrecarga dá a ela mais 4 s."),
    ("rune_gunblade", "unq_split_prism", "Lâmina do Prisma Partido", "weapon", 24, {"power": 102}, "sk_chrono_burst", "split_shot",
     "O tiro da Rajada Crono que passa por uma torreta solta mais dois, cada um com 40% do dano."),
]
# Peças comuns do começo do jogo: servem em qualquer classe e não formam conjunto.
TRAVELER = {"key": "traveler", "class_id": "any", "rarity": "normal", "req_level": 3, "defense": 9,
            "pieces": {"helmet": "Touca de Viajante", "gloves": "Luvas de Viajante", "pants": "Calças de Viajante", "boots": "Botas de Viajante"}}


def set_pieces() -> list[dict[str, Any]]:
    pieces: list[dict[str, Any]] = []
    for group in [TRAVELER, *SETS]:
        for slot, name in group["pieces"].items():
            label, values = PIECE_BONUS[slot]
            piece = {
                "id": f"{PIECE_PREFIX[slot]}_{group['key']}", "name": name, "slot": slot, "class_id": group["class_id"],
                "rarity": group["rarity"], "req_level": group["req_level"], "defense": max(1, round(group["defense"] * DEFENSE_SHARE[slot])),
                "bonus": f"+{values[group['req_level']]}% {label}", "upgrade_max": 15 if "id" in group else 9,
            }
            if "id" in group:
                piece["set_id"] = group["id"]
            pieces.append(piece)
    return pieces


def unique_items() -> list[dict[str, Any]]:
    return [
        {
            "id": item_id, "name": name, "slot": slot, "class_id": class_id, "rarity": "ancient", "req_level": level, **numbers,
            "upgrade_max": 15, "unique": {"skill": skill, "effect": effect, "text": text},
        }
        for class_id, item_id, name, slot, level, numbers, skill, effect, text in UNIQUES
    ]


def set_entry(group: dict[str, Any]) -> dict[str, Any]:
    skill, skill_name, percent = group["four"]
    return {
        "id": group["id"], "name": group["name"], "class_id": group["class_id"],
        "two": f"+5% {group['two']}", "four": {"skill": skill, "power": percent / 100, "text": f"{skill_name} causa {percent}% mais dano"},
    }


class CharacterGearAgent(BaseAgent):
    agent_id = "character_gear_agent"
    display_name = "Agente de Personagens e Equipamentos"
    strategy_domain = "characters_classes_and_items"
    depends_on = ()

    def run(self, context: AgentContext) -> AgentResult:
        classes: list[dict[str, Any]] = [
            {
                "id": "blade_vanguard",
                "name": "Vanguarda da Lâmina",
                "inspiration": "Dark Knight / Blade Knight (MU Online)",
                "role": "Corpo a corpo e defesa",
                "description": "Aguenta firme no meio da luta. Golpes largos de espada enchem a Fúria, que paga giros, saltos e um escudo.",
                "resource": "Fúria",
                "visual_style": "Armadura estilizada semi-anime com capa fluida, espada longa rúnica e ombreiras luminosas",
                "base_stats": {"str": 28, "agi": 20, "vit": 25, "ene": 10},
                "starting_weapon": "wpn_iron_greatsword",
                "signature_wings": "wing_valkyrie_ember",
            },
            {
                "id": "aether_arcanist",
                "name": "Arcanista Etéreo",
                "inspiration": "Dark Wizard (MU Online) + Embermage (Torchlight)",
                "role": "Dano à distância e em área",
                "description": "Frágil, mas devastadora de longe. A Mana Etérea volta sozinha e chama espirais, meteoros e um teleporte curto.",
                "resource": "Mana Etérea",
                "visual_style": "Sobretudo estilizado com runas douradas, cajado de cristal flutuante e partículas sutis",
                "base_stats": {"str": 14, "agi": 18, "vit": 16, "ene": 34},
                "starting_weapon": "wpn_starlight_staff",
                "signature_wings": "wing_astral_seraph",
            },
            {
                "id": "sylvan_ranger",
                "name": "Guardiã Silvestre",
                "inspiration": "Fairy Elf (MU Online) + Outlander (Torchlight)",
                "role": "Distância, controle e cura",
                "description": "Rápida e precisa. Acertar flechas recupera Foco, usado para prender inimigos em raízes e cantar o hino de cura.",
                "resource": "Foco",
                "visual_style": "Traje leve esmeralda e branco com arco de energia, aljava ornada e aura natural",
                "base_stats": {"str": 18, "agi": 30, "vit": 17, "ene": 18},
                "starting_weapon": "wpn_windsong_bow",
                "signature_wings": "wing_emerald_gale",
            },
            {
                "id": "rune_gunblade",
                "name": "Artífice Rúnico",
                "inspiration": "Magic Gladiator (MU) + Engineer/Gunslinger (Torchlight)",
                "role": "Híbrido com engenhocas",
                "description": "Corta de perto e atira de longe com a lâmina-pistola. Monta torretas e avança em arcos elétricos.",
                "resource": "Sobrecarga",
                "visual_style": "Visual anime-fantasia moderno com lâmina-pistola, engrenagens douradas e braço mecânico arcano",
                "base_stats": {"str": 22, "agi": 22, "vit": 20, "ene": 22},
                "starting_weapon": "wpn_chronos_gunblade",
                "signature_wings": "wing_clockwork_dawn",
            },
        ]

        rarities = [
            {"id": "normal", "label": "Comum", "color_hex": "#E2E8F0", "affix_count": [0, 0]},
            {"id": "magic", "label": "Mágico", "color_hex": "#60A5FA", "affix_count": [1, 2]},
            {"id": "rare", "label": "Raro", "color_hex": "#FACC15", "affix_count": [2, 3]},
            {"id": "excellent", "label": "Excelente", "color_hex": "#34D399", "affix_count": [3, 4]},
            {"id": "ancient", "label": "Ancestral", "color_hex": "#F97316", "affix_count": [4, 5]},
        ]

        equipment: list[dict[str, Any]] = [
            # Armas iniciais e de progressão
            {"id": "wpn_iron_greatsword", "name": "Espada Larga de Valen", "slot": "weapon", "class_id": "blade_vanguard", "rarity": "normal", "req_level": 1, "power": 24, "upgrade_max": 15},
            {"id": "wpn_crimson_fang", "name": "Presa Carmesim", "slot": "weapon", "class_id": "blade_vanguard", "rarity": "excellent", "req_level": 10, "power": 58, "upgrade_max": 15},
            {"id": "wpn_starlight_staff", "name": "Cajado da Luz Estelar", "slot": "weapon", "class_id": "aether_arcanist", "rarity": "normal", "req_level": 1, "power": 26, "upgrade_max": 15},
            {"id": "wpn_frost_nova_rod", "name": "Cetro da Aurora Gélida", "slot": "weapon", "class_id": "aether_arcanist", "rarity": "excellent", "req_level": 20, "power": 88, "upgrade_max": 15},
            {"id": "wpn_windsong_bow", "name": "Arco Canto-do-Vento", "slot": "weapon", "class_id": "sylvan_ranger", "rarity": "normal", "req_level": 1, "power": 23, "upgrade_max": 15},
            {"id": "wpn_sylvara_longbow", "name": "Arco Grande de Sylvara", "slot": "weapon", "class_id": "sylvan_ranger", "rarity": "excellent", "req_level": 20, "power": 82, "upgrade_max": 15},
            {"id": "wpn_chronos_gunblade", "name": "Lâmina-Pistola Chronos", "slot": "weapon", "class_id": "rune_gunblade", "rarity": "normal", "req_level": 1, "power": 25, "upgrade_max": 15},
            {"id": "wpn_ember_railblade", "name": "Lâmina Voltaica das Brasas", "slot": "weapon", "class_id": "rune_gunblade", "rarity": "ancient", "req_level": 32, "power": 130, "upgrade_max": 15},
            {"id": "wpn_sap_claymore", "name": "Montante da Seiva", "slot": "weapon", "class_id": "blade_vanguard", "rarity": "excellent", "req_level": 20, "power": 84, "upgrade_max": 15},
            {"id": "wpn_blizzard_breaker", "name": "Quebra-Nevasca", "slot": "weapon", "class_id": "blade_vanguard", "rarity": "ancient", "req_level": 32, "power": 128, "upgrade_max": 15},
            {"id": "wpn_steam_scepter", "name": "Cajado do Vapor Arcano", "slot": "weapon", "class_id": "aether_arcanist", "rarity": "excellent", "req_level": 10, "power": 60, "upgrade_max": 15},
            {"id": "wpn_broken_sun_staff", "name": "Cajado do Sol Partido", "slot": "weapon", "class_id": "aether_arcanist", "rarity": "ancient", "req_level": 32, "power": 134, "upgrade_max": 15},
            {"id": "wpn_geared_bow", "name": "Arco de Engrenagens", "slot": "weapon", "class_id": "sylvan_ranger", "rarity": "excellent", "req_level": 10, "power": 56, "upgrade_max": 15},
            {"id": "wpn_aurora_bow", "name": "Arco da Aurora Boreal", "slot": "weapon", "class_id": "sylvan_ranger", "rarity": "ancient", "req_level": 32, "power": 126, "upgrade_max": 15},
            {"id": "wpn_lightning_rivet", "name": "Rebite-Relâmpago", "slot": "weapon", "class_id": "rune_gunblade", "rarity": "excellent", "req_level": 10, "power": 57, "upgrade_max": 15},
            {"id": "wpn_copper_thunder", "name": "Trovoada de Cobre", "slot": "weapon", "class_id": "rune_gunblade", "rarity": "excellent", "req_level": 20, "power": 83, "upgrade_max": 15},
            # Peitos: cada um guarda 45% da defesa do conjunto; o resto está em SETS.
            {"id": "arm_valen_plate", "name": "Couraça da Guarda de Valen", "slot": "armor", "class_id": "blade_vanguard", "rarity": "rare", "req_level": 10, "defense": 15, "set_id": "set_valen_guard", "upgrade_max": 15},
            {"id": "arm_astral_robe", "name": "Manto Astral Tecido", "slot": "armor", "class_id": "aether_arcanist", "rarity": "rare", "req_level": 10, "defense": 11, "set_id": "set_astral_weave", "upgrade_max": 15},
            {"id": "arm_emerald_brigandine", "name": "Brigantina Esmeralda", "slot": "armor", "class_id": "sylvan_ranger", "rarity": "rare", "req_level": 10, "defense": 11, "set_id": "set_emerald_hunt", "upgrade_max": 15},
            {"id": "arm_clockwork_coat", "name": "Sobretudo de Engrenagem", "slot": "armor", "class_id": "rune_gunblade", "rarity": "rare", "req_level": 10, "defense": 12, "set_id": "set_chronos_artificer", "upgrade_max": 15},
            {"id": "arm_sap_plate", "name": "Couraça da Seiva", "slot": "armor", "class_id": "blade_vanguard", "rarity": "excellent", "req_level": 20, "defense": 25, "set_id": "set_living_sap", "upgrade_max": 15},
            {"id": "arm_moon_robe", "name": "Manto da Lua Submersa", "slot": "armor", "class_id": "aether_arcanist", "rarity": "excellent", "req_level": 20, "defense": 18, "set_id": "set_drowned_moon", "upgrade_max": 15},
            {"id": "arm_guardian_leathers", "name": "Traje dos Guardiões", "slot": "armor", "class_id": "sylvan_ranger", "rarity": "excellent", "req_level": 20, "defense": 20, "set_id": "set_grove_guardians", "upgrade_max": 15},
            {"id": "arm_boiler_coat", "name": "Sobretudo de Caldeireiro", "slot": "armor", "class_id": "rune_gunblade", "rarity": "excellent", "req_level": 20, "defense": 22, "set_id": "set_boilermaker", "upgrade_max": 15},
            *set_pieces(),
            *unique_items(),
            # Asas (assinatura clássica de MU Online + Aura Kingdom)
            {"id": "wing_brass_glider", "name": "Asas de Latão do Vigia", "slot": "wings", "class_id": "any", "rarity": "rare", "req_level": 8, "power": 8, "defense": 8, "upgrade_max": 15},
            {"id": "wing_valkyrie_ember", "name": "Asas da Valquíria Ígnea", "slot": "wings", "class_id": "blade_vanguard", "rarity": "ancient", "req_level": 30, "power": 40, "defense": 30, "upgrade_max": 15},
            {"id": "wing_astral_seraph", "name": "Asas do Serafim Astral", "slot": "wings", "class_id": "aether_arcanist", "rarity": "ancient", "req_level": 30, "power": 46, "defense": 24, "upgrade_max": 15},
            {"id": "wing_emerald_gale", "name": "Asas da Brisa Esmeralda", "slot": "wings", "class_id": "sylvan_ranger", "rarity": "ancient", "req_level": 30, "power": 38, "defense": 26, "upgrade_max": 15},
            {"id": "wing_clockwork_dawn", "name": "Asas da Aurora Mecânica", "slot": "wings", "class_id": "rune_gunblade", "rarity": "ancient", "req_level": 30, "power": 42, "defense": 28, "upgrade_max": 15},
            # Acessórios & Pets (Torchlight vibe)
            {"id": "acc_ember_ring", "name": "Anel do Rei Cinza", "slot": "ring", "class_id": "any", "rarity": "excellent", "req_level": 9, "bonus": "+8% Dano Crítico, +6% Resistência a Fogo", "upgrade_max": 9},
            {"id": "acc_aether_pendant", "name": "Amuleto de Cristal Etéreo", "slot": "pendant", "class_id": "any", "rarity": "rare", "req_level": 5, "bonus": "+12% Regeneração de Recurso, +5% Velocidade", "upgrade_max": 9},
            {"id": "acc_copper_ring", "name": "Anel de Cobre", "slot": "ring", "class_id": "any", "rarity": "normal", "req_level": 3, "bonus": "+4% Dano Crítico", "upgrade_max": 9},
            {"id": "acc_rune_ring", "name": "Anel das Runas Gastas", "slot": "ring", "class_id": "any", "rarity": "rare", "req_level": 14, "bonus": "+8% Dano Crítico", "upgrade_max": 9},
            {"id": "acc_glacier_ring", "name": "Anel do Gelo Eterno", "slot": "ring", "class_id": "any", "rarity": "excellent", "req_level": 24, "bonus": "+11% Dano Crítico", "upgrade_max": 9},
            {"id": "acc_storm_pendant", "name": "Amuleto da Tempestade Engarrafada", "slot": "pendant", "class_id": "any", "rarity": "rare", "req_level": 14, "bonus": "+16% Regeneração de Recurso", "upgrade_max": 9},
            {"id": "acc_broken_moon_pendant", "name": "Amuleto da Lua Partida", "slot": "pendant", "class_id": "any", "rarity": "excellent", "req_level": 24, "bonus": "+21% Regeneração de Recurso", "upgrade_max": 9},
            {"id": "acc_brass_earrings", "name": "Brincos de Latão", "slot": "earrings", "class_id": "any", "rarity": "normal", "req_level": 3, "bonus": "+3% Cura da Poção", "upgrade_max": 9},
            {"id": "acc_ember_earrings", "name": "Brincos de Rubi em Brasa", "slot": "earrings", "class_id": "any", "rarity": "rare", "req_level": 12, "bonus": "+4% Cura da Poção", "upgrade_max": 9},
            {"id": "acc_living_crystal_earrings", "name": "Brincos de Cristal Vivo", "slot": "earrings", "class_id": "any", "rarity": "excellent", "req_level": 22, "bonus": "+5% Cura da Poção", "upgrade_max": 9},
            {"id": "pet_luma_fox", "name": "Luma, Raposa Etérea", "slot": "pet", "class_id": "any", "rarity": "rare", "req_level": 1, "bonus": "Coleta automática de ouro/itens (auto-loot estilo Torchlight) e pode vender lixo na cidade", "upgrade_max": 0},
        ]

        upgrade_visuals = [
            {"level_range": "+0 a +6", "aura": "Sem brilho intenso, textura limpa semi-anime"},
            {"level_range": "+7 a +8", "aura": "Brilho metálico suave com rim light sutil"},
            {"level_range": "+9 a +10", "aura": "Aura dourada pulsante + faíscas ocasionais"},
            {"level_range": "+11 a +12", "aura": "Trilha de energia ao atacar + halo nas costas"},
            {"level_range": "+13 a +15", "aura": "Aura prismática/elemental + partículas contínuas (icônico MU Online)"},
        ]

        payload = {
            "classes": classes,
            "rarities": rarities,
            "equipment": equipment,
            "sets": [set_entry(group) for group in SETS],
            "upgrade_visuals": upgrade_visuals,
        }

        path = self.save_json(context, "characters_and_gear.json", payload)
        context.register("characters_and_gear", payload)
        return AgentResult(
            agent_id=self.agent_id,
            output_key="characters_and_gear",
            data=payload,
            files_written=[path],
            summary=f"{len(classes)} classes, {len(rarities)} raridades e {len(equipment)} itens/equipamentos/asas/pet definidos.",
        )
