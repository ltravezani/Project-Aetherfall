"""Agente Extra 2: Combate, Habilidades, Monstros e Chefes de Dungeon."""

from __future__ import annotations

from typing import Any

from .base import AgentContext, AgentResult, BaseAgent


# Ecos: cada visita repetida a uma masmorra tem um efeito bom e um ruim. Quem lê "stats" é scripts/systems/echoes.gd.
# "orb": onde fica o orbe, em x, z. "swap": o nome e o texto de um efeito que mudam naquele lugar.
ECHOES: dict[str, Any] = {
    "places": {
        "crypt_of_embers": {
            "name": "Ecos da Cripta", "quest": "q_main_03_ember_seal", "min_level": 20, "kills": 14,
            "orb": [-9, 101], "room": "Antecâmara", "boss": "Ignis", "memory": "A Cripta se lembra de cada batalha.",
            "locked": "Os ecos só falam com quem já calou Ignis e entregou a missão ao Capitão Kael", "swap": {},
        },
        "lost_tower": {
            "name": "Ecos da Torre", "quest": "q_main_05_lost_tower", "min_level": 32, "kills": 18,
            "orb": [11, 109], "room": "Vestíbulo", "boss": "Hiberna", "memory": "O relógio guarda cada inverno que já bateu.",
            "locked": "Os ecos só falam com quem já derrotou Hiberna e entregou a missão ao Isidro",
            "swap": {
                "gold": {"name": "Moeda Congelada"},
                "fist": {"name": "Punho de Latão"},
                "spring": {"name": "Degelo Quente"},
                "blood": {"name": "Tique que Cura"},
                "claws": {"name": "Garras de Geada"},
                "court": {"name": "Corte da Regente"},
                "ceiling": {"name": "Vitral Partido", "text": "Lanças de gelo caem sob os seus pés"},
            },
        },
        "ithravel_castle": {
            "name": "Ecos de Ithravel", "quest": "q_main_27_dawnless_queen", "min_level": 106, "kills": 22,
            "orb": [-8, 116], "room": "Barbacã", "boss": "Naevra", "memory": "O castelo sonha com a noite em que caiu.",
            "locked": "Os ecos só falam com quem já devolveu a manhã a Naevra e contou a Oriel",
            "swap": {
                "gold": {"name": "Folha de Ouro"},
                "fist": {"name": "Punho de Cerne"},
                "spring": {"name": "Orvalho da Manhã"},
                "blood": {"name": "Seiva que Cura"},
                "hide": {"name": "Casca de Breu"},
                "claws": {"name": "Garras de Vidro"},
                "rush": {"name": "Passo sem Estrelas"},
                "court": {"name": "Corte da Rainha"},
                "ceiling": {"name": "Noite que Pinga", "text": "Gotas de noite caem sob os seus pés"},
            },
        },
    },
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


# Combates dos Faróis da Resistência, nas Ruínas do Amanhã. Vencer um grau abre o seguinte em todos os faróis.
# "level": níveis acima do herói. "elite": chance de cada inimigo vir de elite. "shards": Fragmentos de Hora.
SKIRMISH: dict[str, Any] = {
    "min_level": 75,
    "rest": 300,
    "grades": [
        {"id": "patrol", "name": "Patrulha", "text": "Três ondas pequenas, do seu nível", "level": 0, "health": 0.0, "attack": 0.0,
         "speed": 0.0, "elite": 0.0, "waves": [4, 5, 6], "captain": False, "allies": 2, "shards": 3, "gold": 1.0, "equipment": 2,
         "rarity_weights": {"rare": 0.70, "excellent": 0.28, "ancient": 0.02}, "unique_chance": 0.0},
        {"id": "siege", "name": "Cerco", "text": "Inimigos mais fortes e alguns de elite. Um capitão vem no fim", "level": 2, "health": 0.35, "attack": 0.2,
         "speed": 0.05, "elite": 0.2, "waves": [5, 6, 7], "captain": True, "allies": 2, "shards": 7, "gold": 1.8, "equipment": 3,
         "rarity_weights": {"rare": 0.45, "excellent": 0.47, "ancient": 0.08}, "unique_chance": 0.04},
        {"id": "dead_hour", "name": "Hora Morta", "text": "Quatro ondas, muita elite e só um atirador da resistência ao seu lado", "level": 4, "health": 0.8, "attack": 0.45,
         "speed": 0.1, "elite": 0.4, "waves": [5, 6, 7, 8], "captain": True, "allies": 1, "shards": 14, "gold": 3.0, "equipment": 4,
         "rarity_weights": {"rare": 0.15, "excellent": 0.65, "ancient": 0.20}, "unique_chance": 0.10},
        {"id": "last_hour", "name": "Última Hora", "text": "Para quem já calou o Meridiano. Ninguém vem ajudar", "level": 6, "health": 1.4, "attack": 0.75,
         "speed": 0.15, "elite": 0.55, "waves": [6, 7, 8, 9], "captain": True, "allies": 0, "shards": 24, "gold": 4.5, "equipment": 5,
         "needs_quest": "q_main_20_last_hour",
         "rarity_weights": {"rare": 0.0, "excellent": 0.62, "ancient": 0.38}, "unique_chance": 0.18},
    ],
}

# O chefe de campo toca às 0h, 3h, 6h, 9h, 12h, 15h, 18h e 21h do relógio do computador e fica até ser vencido.
# Cada badalada rende uma vitória com prêmio.
WORLD_BOSS: dict[str, Any] = {"monster_id": "boss_bell_ringer", "hours": 3, "min_level": 75, "warn_minutes": 5, "shards": 30, "mount": "mnt_bell_strider", "mount_chance": 0.12}


# A passiva de cada classe abre no nível 25 e cresce sozinha a cada 25 níveis, sem gastar pontos.
# Os graus de 75 e 100 já estão prontos para quando o nível máximo subir.
PASSIVE_LEVELS = [25, 50, 75, 100]
PASSIVES = [
    {"id": "ps_tempered_fury", "class_id": "blade_vanguard", "name": "Fúria Temperada", "kind": "wounded",
     "note": "Quanto menos vida você tem, mais dano causa: até +{0}%", "values": [0.12, 0.18, 0.24, 0.30]},
    {"id": "ps_ether_echo", "class_id": "aether_arcanist", "name": "Eco Etéreo", "kind": "echo_charge", "count": 3,
     "note": "Depois de três skills, a próxima de dano sai de graça e {0}% mais forte", "values": [0.25, 0.40, 0.55, 0.70]},
    {"id": "ps_hunter_eye", "class_id": "sylvan_ranger", "name": "Olho da Caçada", "kind": "marks", "count": 5, "seconds": 5.0,
     "note": "Cada acerto marca o alvo, até cinco marcas. Cada marca aumenta o seu dano nele em {0}%", "values": [0.02, 0.03, 0.04, 0.05]},
    {"id": "ps_overpressure", "class_id": "rune_gunblade", "name": "Sobrepressão", "kind": "pressure", "count": 3,
     "note": "Cada skill carrega os três golpes comuns seguintes: +{0}% de dano", "values": [0.25, 0.40, 0.55, 0.70]},
]


def passives() -> list[dict[str, Any]]:
    ready = []
    for passive in PASSIVES:
        texts = [passive["note"].format(f"{value * 100:.0f}") for value in passive["values"]]
        ready.append({key: value for key, value in passive.items() if key != "note"} | {"levels": PASSIVE_LEVELS, "notes": texts})
    return ready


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
            {"id": "sk_valen_rift", "class_id": "blade_vanguard", "name": "Fenda de Valen", "kind": "line_quake", "cooldown": 8.0, "cost": 26, "power_ratio": 2.3, "note": "Racha o chão em linha reta por 10 m, fere e atordoa"},
            # Arcanista Etéreo
            {"id": "sk_evil_spirits_homage", "class_id": "aether_arcanist", "name": "Espiral Astral", "kind": "aoe_ranged", "cooldown": 3.0, "cost": 22, "power_ratio": 1.75, "note": "Oito espíritos saem em espiral e ferem em duas ondas"},
            {"id": "sk_meteor_bloom", "class_id": "aether_arcanist", "name": "Chuva de Meteoros", "kind": "aoe_ground", "cooldown": 8.0, "cost": 35, "power_ratio": 2.6, "note": "Marca o chão com um círculo dourado e derruba cinco meteoros"},
            {"id": "sk_blink_step", "class_id": "aether_arcanist", "name": "Passo Etéreo", "kind": "mobility", "cooldown": 5.0, "cost": 15, "power_ratio": 0.0, "note": "Teleporte curto que escapa de golpes avisados"},
            {"id": "sk_star_chain", "class_id": "aether_arcanist", "name": "Corrente Estelar", "kind": "chain", "cooldown": 5.0, "cost": 24, "power_ratio": 2.0, "note": "Um raio que salta entre até cinco inimigos"},
            # Guardiã Silvestre
            {"id": "sk_triple_shot", "class_id": "sylvan_ranger", "name": "Disparo Triplo", "kind": "cone_ranged", "cooldown": 1.8, "cost": 10, "power_ratio": 1.4, "note": "Três flechas em leque que atravessam os inimigos"},
            {"id": "sk_vine_snare", "class_id": "sylvan_ranger", "name": "Prisão de Raízes", "kind": "cc_aoe", "cooldown": 9.0, "cost": 24, "power_ratio": 1.2, "note": "Raízes prendem os inimigos da área por 2,5 s"},
            {"id": "sk_sylvara_hymn", "class_id": "sylvan_ranger", "name": "Hino de Sylvara", "kind": "buff_heal", "cooldown": 12.0, "cost": 28, "power_ratio": 0.0, "note": "Cura 18% da vida e ataca 15% mais rápido por 8 s"},
            {"id": "sk_arrow_rain", "class_id": "sylvan_ranger", "name": "Chuva de Flechas", "kind": "arrow_rain", "cooldown": 8.0, "cost": 26, "power_ratio": 2.5, "note": "Seis levas de flechas caem sobre a área"},
            # Artífice Rúnico
            {"id": "sk_chrono_burst", "class_id": "rune_gunblade", "name": "Rajada Crono", "kind": "mid_range", "cooldown": 2.2, "cost": 14, "power_ratio": 1.55, "note": "Corte rápido seguido de um disparo que atravessa"},
            {"id": "sk_turret_beacon", "class_id": "rune_gunblade", "name": "Torreta Etérea", "kind": "summon", "cooldown": 15.0, "cost": 32, "power_ratio": 0.9, "note": "Monta uma torreta a vapor que atira por 10 s"},
            {"id": "sk_overdrive_arc", "class_id": "rune_gunblade", "name": "Arco de Sobrecarga", "kind": "aoe_dash", "cooldown": 7.0, "cost": 24, "power_ratio": 2.2, "note": "Avanço elétrico que fere tudo no caminho"},
            {"id": "sk_pressure_bomb", "class_id": "rune_gunblade", "name": "Bomba de Pressão", "kind": "pressure_bomb", "cooldown": 8.0, "cost": 26, "power_ratio": 2.4, "note": "Suga os inimigos em volta e estoura em seguida"},
        ]

        # "typical_slot": a peça que aquela espécie mais deixa cair, motivo para caçar uma ou outra.
        monsters: list[dict[str, Any]] = [
            {"id": "slime_aether", "name": "Slime Etéreo", "map_id": "valen_bastion", "level": 2, "hp": 85, "atk": 9, "xp": 28, "tier": "normal", "typical_slot": "earrings"},
            {"id": "goblin_scavenger", "name": "Goblin Saqueador", "map_id": "valen_bastion", "level": 6, "hp": 175, "atk": 16, "xp": 54, "tier": "normal", "typical_slot": "gloves"},
            {"id": "sylvan_stalker", "name": "Espreitadora Rubra", "map_id": "sylvara_canopy", "level": 15, "hp": 420, "atk": 32, "xp": 520, "tier": "normal", "typical_slot": "boots"},
            {"id": "corrupted_treant", "name": "Ent Corrompido", "map_id": "sylvara_canopy", "level": 22, "hp": 860, "atk": 48, "xp": 1900, "tier": "elite", "typical_slot": "armor"},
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
            # Capítulo 2, o exército sob o gelo. Eles sobem junto com o nível do herói, até o 50.
            {"id": "thawed_soldier", "name": "Soldado do Degelo", "map_id": "frostspire_citadel", "level": 36, "hp": 2350, "atk": 94, "xp": 3800, "tier": "normal", "typical_slot": "helmet"},
            {"id": "drowned_archer", "name": "Arqueira Submersa", "map_id": "sylvara_canopy", "level": 40, "hp": 2450, "atk": 102, "xp": 4700, "tier": "normal", "typical_slot": "earrings"},
            {"id": "siege_breaker", "name": "Quebra-Muralhas", "map_id": "valen_bastion", "level": 43, "hp": 5000, "atk": 128, "xp": 9500, "tier": "elite", "typical_slot": "armor"},
            {"id": "royal_guard", "name": "Guarda do Príncipe", "map_id": "lost_tower", "level": 46, "hp": 3700, "atk": 122, "xp": 6600, "tier": "normal", "typical_slot": "weapon"},
            {
                "id": "boss_alaric_thaw_prince",
                "name": "Alarico, o Príncipe do Degelo",
                "map_id": "frostspire_citadel",
                "level": 50,
                "hp": 70000,
                "atk": 196,
                "xp": 90000,
                "tier": "boss",
                "phases": [
                    {"hp_threshold": 100, "mechanic": "Marcha: fileiras de soldados atravessam o gelo, sempre com uma faixa livre + 2 Soldados do Degelo"},
                    {"hp_threshold": 65, "mechanic": "Gelo Rachado: o chão estoura onde o herói pisa, várias vezes seguidas"},
                    {"hp_threshold": 30, "mechanic": "Maré do Degelo: ondas em anel saem do chefe, com uma abertura que muda de lado"},
                ],
            },
            # Entre os capítulos 2 e 3: ferro negro que chega do futuro. Também sobem com o herói.
            {"id": "black_sentinel", "name": "Sentinela de Ferro Negro", "map_id": "lost_tower", "level": 52, "hp": 4700, "atk": 150, "xp": 17000, "tier": "normal", "typical_slot": "gloves"},
            {"id": "scout_drone", "name": "Batedor do Amanhã", "map_id": "sylvara_canopy", "level": 57, "hp": 4600, "atk": 176, "xp": 22000, "tier": "normal", "typical_slot": "pendant"},
            {"id": "iron_beetle", "name": "Escaravelho de Ferro Negro", "map_id": "valen_bastion", "level": 63, "hp": 7400, "atk": 220, "xp": 32000, "tier": "normal", "typical_slot": "boots"},
            # Capítulo 3, as Ruínas do Amanhã: dois inimigos por bioma, nunca abaixo do nível do herói.
            {"id": "slag_beetle", "name": "Escaravelho de Escória", "map_id": "tomorrow_ruins", "level": 76, "hp": 9600, "atk": 385, "xp": 53000, "tier": "normal", "typical_slot": "pants"},
            {"id": "slag_smith", "name": "Forjador sem Rosto", "map_id": "tomorrow_ruins", "level": 78, "hp": 17600, "atk": 430, "xp": 100000, "tier": "elite", "typical_slot": "weapon"},
            {"id": "glass_stalker", "name": "Espreitadora de Vidro", "map_id": "tomorrow_ruins", "level": 78, "hp": 9300, "atk": 405, "xp": 57000, "tier": "normal", "typical_slot": "earrings"},
            {"id": "wire_gardener", "name": "Jardineiro de Arame", "map_id": "tomorrow_ruins", "level": 79, "hp": 18400, "atk": 435, "xp": 104000, "tier": "elite", "typical_slot": "armor"},
            {"id": "hour_shade", "name": "Sombra da Hora Parada", "map_id": "tomorrow_ruins", "level": 81, "hp": 9500, "atk": 430, "xp": 64000, "tier": "normal", "typical_slot": "ring"},
            {"id": "archive_trilobite", "name": "Trilobita do Arquivo", "map_id": "tomorrow_ruins", "level": 82, "hp": 20000, "atk": 455, "xp": 117000, "tier": "elite", "typical_slot": "helmet"},
            {
                "id": "boss_hand_hours",
                "name": "Primor, o Ponteiro das Horas",
                "map_id": "tomorrow_ruins",
                "level": 78,
                "hp": 92000,
                "atk": 520,
                "xp": 285000,
                "tier": "boss",
                "phases": [
                    {"hp_threshold": 100, "mechanic": "Pancada da Hora: doze marcas acendem no chão e estouram uma a uma, em volta dele"},
                    {"hp_threshold": 60, "mechanic": "Vazamento: poças de metal derretido ficam onde o martelo cai"},
                    {"hp_threshold": 25, "mechanic": "Meio-Dia: todas as marcas acendem juntas, menos três"},
                ],
            },
            {
                "id": "boss_hand_minutes",
                "name": "Verdana, o Ponteiro dos Minutos",
                "map_id": "tomorrow_ruins",
                "level": 81,
                "hp": 100000,
                "atk": 555,
                "xp": 320000,
                "tier": "boss",
                "phases": [
                    {"hp_threshold": 100, "mechanic": "Poda: uma lâmina longa varre a arena, sempre no mesmo sentido"},
                    {"hp_threshold": 60, "mechanic": "Canteiro de Vidro: sementes brotam sob o herói e estouram em cruz"},
                    {"hp_threshold": 25, "mechanic": "Hora da Colheita: duas lâminas opostas giram mais depressa"},
                ],
            },
            {
                "id": "boss_hand_seconds",
                "name": "Instante, o Ponteiro dos Segundos",
                "map_id": "tomorrow_ruins",
                "level": 84,
                "hp": 104000,
                "atk": 580,
                "xp": 360000,
                "tier": "boss",
                "phases": [
                    {"hp_threshold": 100, "mechanic": "Tique: some e reaparece atrás do herói, com o golpe avisado no chão"},
                    {"hp_threshold": 60, "mechanic": "Eco do Segundo: cada golpe se repete no mesmo lugar um segundo depois"},
                    {"hp_threshold": 25, "mechanic": "Contagem: três saltos seguidos e uma rajada em leque"},
                ],
            },
            {
                "id": "boss_meridian",
                "name": "Meridiano, o Relógio sem Dono",
                "map_id": "tomorrow_ruins",
                "level": 88,
                "hp": 215000,
                "atk": 640,
                "xp": 580000,
                "tier": "boss",
                "phases": [
                    {"hp_threshold": 100, "mechanic": "Três Ponteiros: feixes giram a partir do centro, cada um no seu passo"},
                    {"hp_threshold": 70, "mechanic": "Hora Parada: o chão congela em fatias de relógio, e só três ficam livres"},
                    {"hp_threshold": 35, "mechanic": "Décima Terceira Badalada: um anel fecha sobre a arena; quem quebra o sino do lado aberto o interrompe"},
                ],
            },
            # Chefe de campo: vem de três em três horas e fica no nível do herói.
            {
                "id": "boss_bell_ringer",
                "name": "O Sineiro das Três Horas",
                "map_id": "tomorrow_ruins",
                "level": 80,
                "hp": 240000,
                "atk": 560,
                "xp": 500000,
                "tier": "boss",
                "phases": [
                    {"hp_threshold": 100, "mechanic": "Badalada: ondas em anel saem do sino, com uma abertura que muda de lado"},
                    {"hp_threshold": 66, "mechanic": "Horas Roubadas: três Sombras da Hora Parada sobem do chão"},
                    {"hp_threshold": 33, "mechanic": "Repique: ondas mais juntas e pedaços do obelisco que caem na praça"},
                ],
            },
            # Capítulo 4: Ysmerel e Ithravel. "coin": o que estes monstros deixam além do comum.
            {"id": "dusk_blade", "name": "Lâmina Semluz", "map_id": "ysmerel_realm", "level": 91, "hp": 12200, "atk": 485, "xp": 90000, "tier": "normal", "typical_slot": "gloves", "coin": "mat_dew_drop"},
            {"id": "gloom_hound", "name": "Cão de Breu", "map_id": "ysmerel_realm", "level": 92, "hp": 11600, "atk": 480, "xp": 92000, "tier": "normal", "typical_slot": "boots", "coin": "mat_dew_drop"},
            {"id": "dusk_archer", "name": "Arqueira Semluz", "map_id": "ysmerel_realm", "level": 93, "hp": 11400, "atk": 490, "xp": 96000, "tier": "normal", "typical_slot": "earrings", "coin": "mat_dew_drop"},
            {"id": "rot_treant", "name": "Carvalho Oco", "map_id": "ysmerel_realm", "level": 94, "hp": 26000, "atk": 515, "xp": 176000, "tier": "elite", "typical_slot": "armor", "coin": "mat_dew_drop"},
            {"id": "dusk_weaver", "name": "Entoadora Semluz", "map_id": "ysmerel_realm", "level": 95, "hp": 24000, "atk": 505, "xp": 182000, "tier": "elite", "typical_slot": "pendant", "coin": "mat_dew_drop"},
            {"id": "moon_wisp", "name": "Luz Fujona", "map_id": "ysmerel_realm", "level": 96, "hp": 11200, "atk": 500, "xp": 106000, "tier": "normal", "typical_slot": "ring", "coin": "mat_dew_drop"},
            {"id": "fallen_knight", "name": "Cavaleiro Caído", "map_id": "ithravel_castle", "level": 101, "hp": 15800, "atk": 540, "xp": 124000, "tier": "normal", "typical_slot": "helmet", "coin": "mat_dew_drop"},
            {"id": "mirror_maiden", "name": "Dama do Espelho", "map_id": "ithravel_castle", "level": 102, "hp": 14600, "atk": 540, "xp": 127000, "tier": "normal", "typical_slot": "pendant", "coin": "mat_dew_drop"},
            {"id": "living_statue", "name": "Estátua Desperta", "map_id": "ithravel_castle", "level": 103, "hp": 31000, "atk": 580, "xp": 232000, "tier": "elite", "typical_slot": "pants", "coin": "mat_dew_drop"},
            {
                "id": "boss_othrael",
                "name": "Othrael, o Cervo Oco",
                "map_id": "ysmerel_realm",
                "level": 97,
                "hp": 165000,
                "atk": 680,
                "xp": 600000,
                "tier": "boss",
                "coin": "mat_dew_drop",
                "phases": [
                    {"hp_threshold": 100, "mechanic": "Arrancada: risca o chão com os galhos e atravessa a clareira em linha reta"},
                    {"hp_threshold": 65, "mechanic": "Flores Pálidas: brotam em volta e o curam; quem pisa nelas as desfaz"},
                    {"hp_threshold": 30, "mechanic": "Galhada: raízes em anel fecham a clareira, com uma abertura, e as arrancadas vêm três seguidas"},
                ],
            },
            {
                "id": "boss_castellan",
                "name": "Morvane, o Castelão de Pedra",
                "map_id": "ithravel_castle",
                "level": 103,
                "hp": 180000,
                "atk": 725,
                "xp": 700000,
                "tier": "boss",
                "coin": "mat_dew_drop",
                "phases": [
                    {"hp_threshold": 100, "mechanic": "Molho de Chaves: três faixas de chaves caem lado a lado, e uma sempre fica livre"},
                    {"hp_threshold": 60, "mechanic": "Troca da Guarda: duas Estátuas Despertas descem dos pedestais"},
                    {"hp_threshold": 30, "mechanic": "Portas Fechadas: paredes de lanças cruzam o salão, uma atrás da outra, com uma passagem em cada"},
                ],
            },
            {
                "id": "boss_naevra",
                "name": "Naevra, a Rainha sem Aurora",
                "map_id": "ithravel_castle",
                "level": 107,
                "hp": 330000,
                "atk": 780,
                "xp": 1060000,
                "tier": "boss",
                "coin": "mat_dew_drop",
                "phases": [
                    {"hp_threshold": 100, "mechanic": "Feixes de Noite: leques de sombra partem do trono, com vãos claros entre eles"},
                    {"hp_threshold": 70, "mechanic": "Raízes da Coroa: prendem o herói, que se solta com golpes"},
                    {"hp_threshold": 40, "mechanic": "Sala Apagada: a escuridão fere quem fica fora da luz; acender os quatro lampiões a derruba"},
                ],
            },
        ]

        payload = {
            "skills": skills, "monsters": monsters, "echoes": ECHOES, "passives": passives(),
            "skirmish": SKIRMISH, "world_boss": WORLD_BOSS,
        }
        path = self.save_json(context, "combat_and_monsters.json", payload)
        context.register("combat_and_monsters", payload)
        return AgentResult(
            agent_id=self.agent_id,
            output_key="combat_and_monsters",
            data=payload,
            files_written=[path],
            summary=f"{len(skills)} habilidades (4 por classe), {len(PASSIVES)} passivas e {len(monsters)} inimigos (incluindo {sum(m['tier'] == 'boss' for m in monsters)} chefes com 3 fases).",
        )
