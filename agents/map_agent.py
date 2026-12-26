"""Agente 1: Criação de Mapas Amplos, Dungeons e Estratégia Anti-Vazio."""

from __future__ import annotations

from typing import Any

from .base import AgentContext, AgentResult, BaseAgent


class MapCreationAgent(BaseAgent):
    agent_id = "map_agent"
    display_name = "Agente de Criação de Mapas"
    strategy_domain = "world_design_and_density"
    depends_on = ()

    def run(self, context: AgentContext) -> AgentResult:
        maps: list[dict[str, Any]] = [
            {
                "id": "valen_bastion",
                "name": "Bastião de Valen",
                "inspiration": "Lorencia (MU Online) + Torchlight Hub",
                "type": "hub_overworld",
                "level_range": [1, 15],
                "size_meters": {"width": 512, "depth": 512},
                "biome": "golden_meadows_castle",
                "density_rule": {
                    "max_empty_radius_meters": 18,
                    "min_pois": 6,
                    "min_npcs": 8,
                    "prop_layers": [
                        "estradas_de_pedra_com_lanternas",
                        "barracas_de_mercado_e_toldos",
                        "vegetacao_proton_scatter_com_flores",
                        "placas_estatuas_e_fontes_centrais",
                        "particulas_folhas_e_vagalumes",
                        "npc_patrols_e_guardas_em_rotina",
                    ],
                },
                "landmarks": [
                    "Praça do Obelisco Etéreo (spawn central)",
                    "Forja do Dragão Ancião",
                    "Portão Norte para Bosque de Sylvara",
                    "Fenda Selada do Bastião (entrada de dungeon)",
                ],
                "npcs": [
                    {"id": "npc_blacksmith_garin", "name": "Garin, o Ferreiro Etéreo", "role": "blacksmith_upgrade", "zone": "Forja do Dragão Ancião", "pos": [24, 0, -18]},
                    {"id": "npc_merchant_lyra", "name": "Lyra, Mercadora Ambulante", "role": "general_shop", "zone": "Mercado Central", "pos": [-15, 0, 12]},
                    {"id": "npc_guild_captain_kael", "name": "Capitão Kael", "role": "main_quest_giver", "zone": "Praça do Obelisco", "pos": [4, 0, -6]},
                    {"id": "npc_alchemist_mirelle", "name": "Mirelle, Alquimista", "role": "potions_and_buffs", "zone": "Jardim da Fonte", "pos": [-28, 0, -14]},
                    {"id": "npc_stable_toren", "name": "Toren, Mestre de Montarias", "role": "mounts_and_pets", "zone": "Estábulo Leste", "pos": [42, 0, 16]},
                    {"id": "npc_archivist_elena", "name": "Elena, Cronista", "role": "lore_and_bestiary", "zone": "Biblioteca Aberta", "pos": [-34, 0, 26]},
                    {"id": "npc_warehouse_bram", "name": "Bram, Guardião do Baú", "role": "stash_vault", "zone": "Mercado Central", "pos": [-22, 0, 8]},
                    {"id": "npc_sentinel_rui", "name": "Sentinela Rui", "role": "dungeon_gatekeeper", "zone": "Portão Norte", "pos": [0, 0, -145]},
                ],
                "pois": [
                    {"id": "poi_obelisk_plaza", "name": "Praça do Obelisco", "kind": "landmark", "radius": 28, "pos": [0, 0, 0], "activities": ["spawn", "teleport_hub", "quest_board"]},
                    {"id": "poi_dragon_forge", "name": "Forja do Dragão", "kind": "crafting_hub", "radius": 22, "pos": [24, 0, -18], "activities": ["upgrade_+0_+15", "repair", "socket_gems"]},
                    {"id": "poi_artisan_market", "name": "Mercado dos Artesãos", "kind": "social_hub", "radius": 30, "pos": [-18, 0, 10], "activities": ["buy_sell", "stash", "rumors"]},
                    {"id": "poi_training_yard", "name": "Pátio de Treino", "kind": "combat_tutorial", "radius": 24, "pos": [60, 0, -40], "activities": ["dps_dummies", "skill_test"]},
                    {"id": "poi_slime_orchard", "name": "Pomar Invadido", "kind": "hunting_zone", "radius": 45, "pos": [95, 0, -110], "activities": ["early_grinding", "herb_gathering"]},
                    {"id": "poi_abandoned_watchtower", "name": "Torre de Vigia Caída", "kind": "micro_event", "radius": 26, "pos": [-115, 0, -90], "activities": ["wave_defense", "hidden_chest"]},
                ],
                "spawn_zones": [
                    {"monster_id": "slime_aether", "pos": [92, 0, -108], "radius": 26, "max_alive": 8},
                    {"monster_id": "goblin_scavenger", "pos": [-112, 0, -88], "radius": 30, "max_alive": 7},
                ],
                # Desafios de um lugar do mapa. "kind": waves (ondas), giant (monstro gigante) ou hold (segurar a posição).
                "events": [
                    {"id": "evt_watchtower", "poi": "poi_abandoned_watchtower", "kind": "waves", "machine": "siren", "pos": [-114, 0, -88],
                     "name": "Alarme da Torre", "verb": "soar a sirene (desafio)", "goal": "Vença as três ondas de saqueadores",
                     "monster_id": "goblin_scavenger"},
                ],
                "portals": [
                    {"to_map": "sylvara_canopy", "label": "Bosque de Sylvara", "pos": [0, 0, -230]},
                    {"to_map": "crypt_of_embers", "label": "Cripta das Brasas", "pos": [155, 0, -155]},
                ],
                "godot_tooling": {
                    "terrain": "Terrain3D (heightmap 512x512, 4 texture layers)",
                    "scatter": "ProtonScatter (árvores, pedras, grama, cercas, postes)",
                    "atmosphere": "WorldEnvironment com névoa suave dourada e DirectionalLight3D",
                },
            },
            {
                "id": "sylvara_canopy",
                "name": "Bosque de Sylvara",
                "inspiration": "Noria (MU Online) com toque Aura Kingdom",
                "type": "open_field",
                "level_range": [12, 30],
                "size_meters": {"width": 640, "depth": 640},
                "biome": "luminous_emerald_forest",
                "density_rule": {
                    "max_empty_radius_meters": 20,
                    "min_pois": 6,
                    "min_npcs": 5,
                    "prop_layers": [
                        "arvores_gigantes_com_raizes_esculturais",
                        "kogumelos_bioluminescentes_e_cristais",
                        "pontes_de_madeira_sobre_riachos",
                        "ruinas_elficas_cobertas_de_musgo",
                        "particulas_polen_e_raios_godrays",
                    ],
                },
                "landmarks": [
                    "Árvore-Mãe de Sylvara",
                    "Santuário das Águas Espelhadas",
                    "Ponte das Lanternas",
                    "Acampamento dos Arqueiros",
                ],
                "npcs": [
                    {"id": "npc_ranger_sylph", "name": "Sylph, Capitã dos Guardiões", "role": "zone_quest_giver", "zone": "Acampamento dos Arqueiros", "pos": [10, 0, 140]},
                    {"id": "npc_botanist_finn", "name": "Finn, Botânico", "role": "gathering_and_quests", "zone": "Árvore-Mãe", "pos": [-45, 0, 20]},
                    {"id": "npc_smith_lirael", "name": "Lirael, Armeira Élfica", "role": "equipment_vendor", "zone": "Ponte das Lanternas", "pos": [60, 0, -25]},
                    {"id": "npc_spirit_ora", "name": "Oráculo Ora", "role": "shrine_blessing", "zone": "Santuário das Águas", "pos": [-95, 0, -110]},
                    {"id": "npc_scout_dario", "name": "Batedor Dario", "role": "dungeon_messenger", "zone": "Entrada do Abismo", "pos": [140, 0, -180]},
                ],
                "pois": [
                    {"id": "poi_mother_tree", "name": "Árvore-Mãe", "kind": "landmark", "radius": 38, "pos": [-40, 0, 10], "activities": ["safe_zone", "blessing"]},
                    {"id": "poi_lantern_bridge", "name": "Ponte das Lanternas", "kind": "scenic_crossing", "radius": 24, "pos": [60, 0, -25], "activities": ["merchant", "fishing_spot"]},
                    {"id": "poi_mirror_shrine", "name": "Santuário das Águas", "kind": "puzzle_poi", "radius": 30, "pos": [-95, 0, -110], "activities": ["rune_puzzle", "elite_spawn"]},
                    {"id": "poi_spider_hollow", "name": "Covil das Teias Rubras", "kind": "hunting_zone", "radius": 52, "pos": [110, 0, 50], "activities": ["quest_hunt", "treasure_chest"]},
                    {"id": "poi_ruined_amphitheater", "name": "Anfiteatro Esquecido", "kind": "world_event", "radius": 40, "pos": [-150, 0, 120], "activities": ["world_mini_boss", "rare_drop"]},
                    {"id": "poi_archer_camp", "name": "Acampamento dos Arqueiros", "kind": "outpost", "radius": 28, "pos": [10, 0, 140], "activities": ["respawn_point", "repair", "quests"]},
                ],
                "spawn_zones": [
                    {"monster_id": "sylvan_stalker", "pos": [110, 0, 50], "radius": 38, "max_alive": 10},
                    {"monster_id": "corrupted_treant", "pos": [-150, 0, 120], "radius": 34, "max_alive": 6},
                ],
                "events": [
                    {"id": "evt_amphitheater", "poi": "poi_ruined_amphitheater", "kind": "giant", "machine": "organ", "pos": [-150, 0, 119],
                     "name": "A Última Plateia", "verb": "girar a manivela do realejo (desafio)", "goal": "Derrube a Raiz Esquecida",
                     "monster_id": "corrupted_treant", "helper_id": "sylvan_stalker", "giant_name": "Raiz Esquecida"},
                ],
                "portals": [
                    {"to_map": "valen_bastion", "label": "Bastião de Valen", "pos": [0, 0, 290]},
                    {"to_map": "frostspire_citadel", "label": "Cidadela de Gelo Eterno", "pos": [0, 0, -290]},
                    {"to_map": "crypt_of_embers", "label": "Atalho: Cripta das Brasas", "pos": [150, 0, -190]},
                ],
                "godot_tooling": {
                    "terrain": "Terrain3D (640x640 com rio rebaixado)",
                    "scatter": "ProtonScatter (samambaias, flores luminosas, troncos caídos, pedras com musgo)",
                    "atmosphere": "Shader de água estilizada + godrays + pássaros em órbita",
                },
            },
            {
                "id": "frostspire_citadel",
                "name": "Cidadela de Gelo Eterno",
                "inspiration": "Devias (MU Online) + Castelo Anime Estilizado",
                "type": "open_field",
                "level_range": [20, 35],
                "size_meters": {"width": 640, "depth": 640},
                "biome": "azure_snow_mountains",
                "density_rule": {
                    "max_empty_radius_meters": 22,
                    "min_pois": 6,
                    "min_npcs": 5,
                    "prop_layers": [
                        "pinheiros_nevados_e_cristais_azuis",
                        "muralhas_rachadas_e_estandartes_ao_vento",
                        "braseiros_quentes_com_fogo_estilizado",
                        "neve_soprando_gpuparticles3d",
                        "estatuas_de_cavaleiros_congelados",
                    ],
                },
                "landmarks": [
                    "Muralha dos Braseiros",
                    "Catedral Cristalina",
                    "Lago Congelado Rachado",
                    "Escadaria da Torre Perdida",
                ],
                "npcs": [
                    {"id": "npc_commander_valerie", "name": "Comandante Valerie", "role": "zone_quest_giver", "zone": "Muralha dos Braseiros", "pos": [0, 0, 120]},
                    {"id": "npc_jeweler_sora", "name": "Sora, Lapidadora Rúnica", "role": "wing_and_gem_crafter", "zone": "Catedral Cristalina", "pos": [-30, 0, 40]},
                    {"id": "npc_smith_borin", "name": "Borin, Forjador Ártico", "role": "blacksmith_upgrade", "zone": "Muralha dos Braseiros", "pos": [28, 0, 108]},
                    {"id": "npc_hermit_kuro", "name": "Eremita Kuro", "role": "hidden_quest_giver", "zone": "Lago Congelado", "pos": [125, 0, -40]},
                    {"id": "npc_keeper_nea", "name": "Guardiã Nea", "role": "portal_master", "zone": "Escadaria da Torre", "pos": [0, 0, -210]},
                ],
                "pois": [
                    {"id": "poi_brazier_wall", "name": "Muralha dos Braseiros", "kind": "outpost", "radius": 32, "pos": [0, 0, 118], "activities": ["safe_zone", "upgrade", "quests"]},
                    {"id": "poi_crystal_cathedral", "name": "Catedral Cristalina", "kind": "landmark", "radius": 36, "pos": [-30, 0, 40], "activities": ["wings_crafting", "lore"]},
                    {"id": "poi_frozen_lake", "name": "Lago Congelado", "kind": "hunting_zone", "radius": 58, "pos": [125, 0, -40], "activities": ["ice_golems", "hidden_quest"]},
                    {"id": "poi_fallen_caravan", "name": "Caravana Soterrada", "kind": "micro_event", "radius": 24, "pos": [-135, 0, -35], "activities": ["escort_or_loot", "chest"]},
                    {"id": "poi_wind_shrine", "name": "Altar do Vento", "kind": "buff_poi", "radius": 22, "pos": [-110, 0, -170], "activities": ["temp_buff", "mini_boss"]},
                    {"id": "poi_tower_stairs", "name": "Escadaria da Torre Perdida", "kind": "dungeon_approach", "radius": 34, "pos": [0, 0, -215], "activities": ["portal_to_dungeon"]},
                ],
                "spawn_zones": [
                    {"monster_id": "frost_lancer", "pos": [125, 0, -40], "radius": 42, "max_alive": 9},
                    {"monster_id": "crystal_golem", "pos": [-110, 0, -170], "radius": 34, "max_alive": 6},
                ],
                "events": [
                    {"id": "evt_caravan", "poi": "poi_fallen_caravan", "kind": "hold", "machine": "boiler", "pos": [-135, 0, -35],
                     "name": "Fogo na Neve", "verb": "acender a caldeira (desafio)", "goal": "Fique perto da caldeira até ela esquentar",
                     "monster_id": "frost_lancer"},
                ],
                "portals": [
                    {"to_map": "sylvara_canopy", "label": "Bosque de Sylvara", "pos": [0, 0, 290]},
                    {"to_map": "crypt_of_embers", "label": "Cripta das Brasas", "pos": [-20, 0, -204]},
                    # "needs_quest": o portal só abre depois dessa missão.
                    {"to_map": "lost_tower", "label": "Torre Perdida", "pos": [0, 0, -245], "needs_quest": "q_main_04_frozen_wings",
                     "locked": "A porta está presa no gelo. Termine antes as missões da Cidadela"},
                ],
                "godot_tooling": {
                    "terrain": "Terrain3D (640x640 com elevações escalonadas)",
                    "scatter": "ProtonScatter (neve acumulada, pinheiros, pedras, cristais)",
                    "atmosphere": "Neve leve + contraste quente dos braseiros laranja vs gelo azul",
                },
            },
            {
                "id": "crypt_of_embers",
                "name": "Cripta das Brasas",
                "inspiration": "Lost Tower (MU Online) + Dungeon Procedural (Torchlight)",
                "type": "dungeon",
                "level_range": [5, 12],
                "size_meters": {"width": 280, "depth": 280},
                "biome": "obsidian_volcanic_ruins",
                "floors": 3,
                "density_rule": {
                    "max_empty_radius_meters": 14,
                    "min_pois": 5,
                    "min_npcs": 2,
                    "prop_layers": [
                        "pilares_modulares_quaternius_dungeon",
                        "tochas_braseiros_e_correntes",
                        "barris_quebraveis_com_ouro",
                        "armadilhas_de_piso_telegrafadas",
                        "altares_de_maldicao_ou_buff",
                    ],
                },
                "landmarks": [
                    "Antecâmara dos Espíritos (checkpoint)",
                    "Salão das Correntes (andar 2)",
                    "Arena de Ignis, o Rei Cinza (chefe)",
                ],
                "npcs": [
                    {"id": "npc_lost_scholar_vey", "name": "Erudito Vey", "role": "dungeon_quest_and_lore", "zone": "Antecâmara", "pos": [0, 0, 95]},
                    {"id": "npc_ghost_peddler_ren", "name": "Mercador Espectral Ren", "role": "emergency_merchant", "zone": "Salão das Correntes", "pos": [66, 0, 10]},
                ],
                "pois": [
                    {"id": "poi_crypt_entry", "name": "Antecâmara dos Espíritos", "kind": "safe_zone", "radius": 18, "pos": [0, 0, 95], "activities": ["checkpoint", "vendor"]},
                    {"id": "poi_trap_corridor", "name": "Corredor das Lâminas", "kind": "puzzle_trap", "radius": 22, "pos": [-40, 0, 35], "activities": ["trap_avoidance", "bonus_chest"]},
                    {"id": "poi_ember_altar", "name": "Altar das Brasas", "kind": "risk_reward", "radius": 18, "pos": [45, 0, -10], "activities": ["cursed_wave", "rare_relic"]},
                    {"id": "poi_armory_vault", "name": "Câmara do Arsenal", "kind": "loot_room", "radius": 20, "pos": [-55, 0, -55], "activities": ["destructibles", "set_item_drop"]},
                    {"id": "poi_ignis_arena", "name": "Arena do Rei Cinza", "kind": "boss_arena", "radius": 34, "pos": [0, 0, -110], "activities": ["boss_fight_ignis"]},
                ],
                "spawn_zones": [
                    {"monster_id": "ember_skeleton", "pos": [-40, 0, 35], "radius": 24, "max_alive": 8},
                    {"monster_id": "ash_cultist", "pos": [45, 0, -10], "radius": 26, "max_alive": 7},
                    {"monster_id": "forge_bonecaller", "pos": [-55, 0, -55], "radius": 20, "max_alive": 4},
                    {"monster_id": "boss_ignis_cinder_king", "pos": [0, 0, -110], "radius": 18, "max_alive": 1},
                ],
                "portals": [
                    {"to_map": "valen_bastion", "label": "Portal de Retorno (Bastião)", "pos": [0, 0, 118]},
                    {"to_map": "frostspire_citadel", "label": "Saída Superior (Gelo Eterno)", "pos": [0, 0, -135]},
                ],
                "godot_tooling": {
                    "terrain": "Peças do Quaternius Modular Dungeon + Fantasy Props",
                    "scatter": "Props destrutíveis (caixas, vasos, barris) e iluminação pontual quente",
                    "atmosphere": "Iluminação dramática laranja/roxo com rim light nos personagens",
                },
            },
            {
                "id": "lost_tower",
                "name": "Torre Perdida",
                "inspiration": "Lost Tower (MU Online) + torres de relógio de Torchlight",
                "type": "dungeon",
                "level_range": [26, 32],
                "size_meters": {"width": 280, "depth": 280},
                "biome": "frozen_clockwork_tower",
                "floors": 3,
                "density_rule": {
                    "max_empty_radius_meters": 14,
                    "min_pois": 5,
                    "min_npcs": 2,
                    "prop_layers": [
                        "colunas_e_paredes_de_pedra_gelada",
                        "engrenagens_gigantes_paradas_no_vazio",
                        "pendulos_que_varrem_o_corredor",
                        "cristais_de_gelo_e_vitrais",
                        "braseiros_para_a_luta_final",
                    ],
                },
                "landmarks": [
                    "Vestíbulo dos Ponteiros (checkpoint)",
                    "Grande Mostrador",
                    "Salão da Regente (chefe)",
                ],
                "npcs": [
                    {"id": "npc_clockmaker_isidro", "name": "Relojoeiro Isidro", "role": "dungeon_quest_and_lore", "zone": "Vestíbulo dos Ponteiros", "pos": [-6, 0, 101]},
                    {"id": "npc_tower_peddler_quill", "name": "Quill, Mascate de Corda", "role": "emergency_merchant", "zone": "Vestíbulo dos Ponteiros", "pos": [7, 0, 101]},
                ],
                "pois": [
                    {"id": "poi_tower_vestibule", "name": "Vestíbulo dos Ponteiros", "kind": "safe_zone", "radius": 18, "pos": [0, 0, 102], "activities": ["checkpoint", "vendor"]},
                    {"id": "poi_great_dial", "name": "Grande Mostrador", "kind": "landmark", "radius": 26, "pos": [0, 0, 10], "activities": ["lore"]},
                    {"id": "poi_counterweights", "name": "Câmara dos Contrapesos", "kind": "hunting_zone", "radius": 26, "pos": [-66, 0, 8], "activities": ["lever", "bonus_chest"]},
                    {"id": "poi_automaton_works", "name": "Oficina dos Autômatos", "kind": "hunting_zone", "radius": 26, "pos": [66, 0, 8], "activities": ["lever", "destructibles"]},
                    {"id": "poi_frozen_gallery", "name": "Galeria dos Vitrais", "kind": "hunting_zone", "radius": 20, "pos": [-52, 0, -52], "activities": ["lever", "lore"]},
                    {"id": "poi_hiberna_hall", "name": "Salão da Regente", "kind": "boss_arena", "radius": 34, "pos": [0, 0, -98], "activities": ["boss_fight_hiberna"]},
                ],
                "spawn_zones": [
                    {"monster_id": "crystal_golem", "pos": [-66, 0, 8], "radius": 24, "max_alive": 5},
                    {"monster_id": "clockwork_sentry", "pos": [66, 0, 8], "radius": 24, "max_alive": 9},
                    {"monster_id": "frost_lancer", "pos": [-52, 0, -52], "radius": 20, "max_alive": 8},
                    {"monster_id": "boss_hiberna_winter_regent", "pos": [0, 0, -98], "radius": 18, "max_alive": 1},
                ],
                "portals": [
                    {"to_map": "frostspire_citadel", "label": "Descer à Cidadela", "pos": [0, 0, 117]},
                ],
                "godot_tooling": {
                    "terrain": "Peças do Quaternius Modular Dungeon + engrenagens feitas por código",
                    "scatter": "Cristais, sucata, barris e caixas quebráveis",
                    "atmosphere": "Luz azul fria, latão e braseiros quentes; nevasca que entra pelos vitrais",
                },
            },
        ]

        path = self.save_json(context, "maps.json", maps)
        context.register("maps", maps)
        return AgentResult(
            agent_id=self.agent_id,
            output_key="maps",
            data=maps,
            files_written=[path],
            summary=f"{len(maps)} mapas gerados (3 amplos + 2 masmorras) com {sum(len(m['npcs']) for m in maps)} NPCs e {sum(len(m['pois']) for m in maps)} POIs.",
        )
