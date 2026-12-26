"""Agente 2: Criação de Missões (principais, secundárias, caçadas e dungeon)."""

from __future__ import annotations

from typing import Any

from .base import AgentContext, AgentResult, BaseAgent


class QuestCreationAgent(BaseAgent):
    agent_id = "quest_agent"
    display_name = "Agente de Criação de Missões"
    strategy_domain = "quests_and_progression"
    depends_on = ("map_agent", "combat_skill_agent", "character_gear_agent")

    def run(self, context: AgentContext) -> AgentResult:
        quests: list[dict[str, Any]] = [
            {
                "id": "q_main_01_valen_awakening",
                "title": "O Despertar do Bastião",
                "briefing": "Os slimes do Pomar Invadido estão bebendo os cristais das raízes. Derrote cinco deles, a nordeste da praça. Depois fale com Garin na forja, porque quem luta por Valen precisa conhecer o ferreiro.",
                "progress": "O pomar fica a nordeste da praça. E não se esqueça de falar com Garin, na forja.",
                "completion": "O pomar respira de novo, e Garin já me falou de você. Esta raposa etérea seguiu seu rastro até aqui. O nome dela é Luma, e parece que ela já escolheu com quem quer ficar.",
                "type": "main",
                "recommended_level": 1,
                "map_id": "valen_bastion",
                "giver_npc_id": "npc_guild_captain_kael",
                "turnin_npc_id": "npc_guild_captain_kael",
                "prerequisite_quest_id": None,
                "objectives": [
                    {"kind": "kill", "target_id": "slime_aether", "count": 5, "description": "Derrote 5 Slimes Etéreos no Pomar Invadido"},
                    {"kind": "talk", "target_id": "npc_blacksmith_garin", "count": 1, "description": "Conheça Garin na Forja do Dragão Ancião"},
                ],
                "rewards": {"xp": 220, "gold": 180, "items": ["pet_luma_fox"]},
            },
            {
                "id": "q_side_01_first_upgrade",
                "title": "Brilho de Forja",
                "briefing": "Os goblins levaram minha sucata para a Torre de Vigia Caída. Dê um jeito em quatro deles e depois refine uma arma aqui comigo. Quero ouvir seu aço cantar pela primeira vez.",
                "progress": "Os goblins estão na torre caída, a noroeste da praça. Para o refino você vai precisar de 150 de ouro e de pó etéreo, que os monstros deixam cair.",
                "completion": "Ouviu isso? É o som de uma lâmina acordando. Fique com este amuleto, ele era do meu avô. Quando tiver joias de verdade, volte e vamos até o +15.",
                "type": "side_tutorial",
                "recommended_level": 4,
                "map_id": "valen_bastion",
                "giver_npc_id": "npc_blacksmith_garin",
                "turnin_npc_id": "npc_blacksmith_garin",
                "prerequisite_quest_id": "q_main_01_valen_awakening",
                "objectives": [
                    {"kind": "kill", "target_id": "goblin_scavenger", "count": 4, "description": "Recupere sucata derrotando Goblins na Torre de Vigia Caída"},
                    {"kind": "upgrade_item", "target_id": "any_weapon", "count": 1, "description": "Refine qualquer arma pelo menos para +1 na Forja"},
                ],
                "rewards": {"xp": 340, "gold": 250, "items": ["acc_aether_pendant"]},
            },
            {
                "id": "q_main_02_sylvara_call",
                "title": "Sussurros da Árvore-Mãe",
                "type": "main",
                "recommended_level": 12,
                "briefing": "As aranhas do Covil das Teias Rubras têm pernas de latão e fome de cristal. Derrube oito delas, a leste do rio. Depois vá ao Santuário das Águas, a noroeste, e veja por que a água parou de refletir as estrelas.",
                "progress": "O Covil fica a leste, do outro lado da Ponte das Lanternas. O Santuário fica a noroeste, depois da Árvore-Mãe.",
                "completion": "Runas afundadas e cheiro de cinza na água... Então o Culto já passou por aqui. A Árvore-Mãe dormiu tranquila pela primeira vez em semanas, e esta arma é o agradecimento dos Guardiões.",
                "map_id": "sylvara_canopy",
                "giver_npc_id": "npc_ranger_sylph",
                "turnin_npc_id": "npc_ranger_sylph",
                "prerequisite_quest_id": "q_main_01_valen_awakening",
                "objectives": [
                    {"kind": "kill", "target_id": "sylvan_stalker", "count": 8, "description": "Limpe o Covil das Teias Rubras"},
                    {"kind": "visit_poi", "target_id": "poi_mirror_shrine", "count": 1, "description": "Inspecione o Santuário das Águas Espelhadas"},
                ],
                "rewards": {"xp": 9000, "gold": 850, "items": ["wpn_sap_claymore"]},
            },
            {
                "id": "q_side_02_corrupted_roots",
                "title": "Raízes Corrompidas",
                "type": "side_bounty",
                "recommended_level": 20,
                "briefing": "As árvores do Anfiteatro Esquecido beberam óleo negro e acordaram. Não têm cura, eu tentei. Derrube três Ents Corrompidos, a sudoeste daqui, antes que as raízes deles cheguem à Árvore-Mãe.",
                "progress": "O Anfiteatro fica a sudoeste. Os Ents batem devagar, mas batem com o peso de uma floresta.",
                "completion": "Sinto a seiva correndo limpa outra vez. Encontrei esta armadura presa no tronco de um deles, ainda inteira. Fique com ela.",
                "map_id": "sylvara_canopy",
                "giver_npc_id": "npc_botanist_finn",
                "turnin_npc_id": "npc_botanist_finn",
                "prerequisite_quest_id": "q_main_02_sylvara_call",
                "objectives": [
                    {"kind": "kill", "target_id": "corrupted_treant", "count": 3, "description": "Derrote 3 Ents Corrompidos no Anfiteatro Esquecido"},
                ],
                "rewards": {"xp": 24000, "gold": 1200, "items": ["arm_sap_plate"]},
            },
            {
                "id": "q_main_03_ember_seal",
                "title": "Selos da Cripta das Brasas",
                "type": "dungeon_main",
                "recommended_level": 5,
                "briefing": "Ignis fechou a própria porta com dois selos. Um está preso aos ossos do Corredor das Lâminas, a oeste. O outro, ao ritual do Altar das Brasas, a leste. Derrube quem os guarda e a barreira da arena cai.",
                "progress": "Os esqueletos ficam no corredor a oeste, depois dos espinhos do chão. Os cultistas, no salão do altar, a leste. Com os dois selos quebrados, a barreira do norte se abre.",
                "completion": "Ignis, derrotado? Então o tremor que sentimos aqui em cima foi a Cripta se calando. Valen inteira deve a você, e o anel dele agora é seu. Leve também estas asas de latão: eram dos vigias da antiga fundição.",
                "map_id": "crypt_of_embers",
                "giver_npc_id": "npc_lost_scholar_vey",
                "turnin_npc_id": "npc_guild_captain_kael",
                "prerequisite_quest_id": "q_side_01_first_upgrade",
                "objectives": [
                    {"kind": "kill", "target_id": "ember_skeleton", "count": 10, "description": "Abra caminho pelo Corredor das Lâminas"},
                    {"kind": "kill", "target_id": "ash_cultist", "count": 6, "description": "Quebre o ritual no Altar das Brasas"},
                    {"kind": "kill", "target_id": "boss_ignis_cinder_king", "count": 1, "description": "Derrote Ignis, o Rei Cinza"},
                ],
                "rewards": {"xp": 3000, "gold": 4000, "items": ["acc_ember_ring", "wpn_crimson_fang", "wing_brass_glider"]},
            },
            {
                "id": "q_main_04_frozen_wings",
                "title": "Asas Sob a Neve Eterna",
                "type": "main",
                "recommended_level": 22,
                "briefing": "Dez Lanceiros Gélidos marcham sobre o Lago Congelado, a leste. Eram dos meus. Dê descanso a eles e depois traga núcleos dos Golens de Cristal, no Altar do Vento. Entregue tudo à Sora, na Catedral.",
                "progress": "O Lago Congelado fica a leste e o Altar do Vento a noroeste. Quando terminar, procure a Sora na Catedral Cristalina.",
                "completion": "Escute só: quatro núcleos, a mesma nota. Fique parado um instante... Pronto. Estas asas escolheram você, e olha que elas são exigentes.",
                "map_id": "frostspire_citadel",
                "giver_npc_id": "npc_commander_valerie",
                "turnin_npc_id": "npc_jeweler_sora",
                "prerequisite_quest_id": "q_main_03_ember_seal",
                "objectives": [
                    {"kind": "kill", "target_id": "frost_lancer", "count": 10, "description": "Afaste os Lanceiros Gélidos do Lago Congelado"},
                    {"kind": "kill", "target_id": "crystal_golem", "count": 4, "description": "Colete núcleos dos Golens de Cristal no Altar do Vento"},
                ],
                "rewards": {"xp": 120000, "gold": 6500, "items": ["wing_valkyrie_ember"]},
            },
            {
                "id": "q_main_05_lost_tower",
                "title": "O Relógio do Inverno",
                "type": "dungeon_main",
                "recommended_level": 26,
                "briefing": "O gelo da porta rachou quando você chegou com essas asas. Lá em cima existe um relógio que parou no dia da Queda, e a dona dele não deixa o inverno acabar. Derrube as sentinelas da Oficina, solte os três contrapesos e suba ao Salão da Regente. Leve fogo no peito.",
                "progress": "São três alavancas: na Câmara dos Contrapesos, na Oficina dos Autômatos e na Galeria dos Vitrais. Com as três soltas, o gelo do salão cai.",
                "completion": "Escute. O relógio voltou a bater, e a neve está caindo mais fina. Hiberna guardou o inverno por tanto tempo que esqueceu o motivo. Agora ele pode acabar. Fique com o que era dela.",
                "map_id": "frostspire_citadel",
                "giver_npc_id": "npc_keeper_nea",
                "turnin_npc_id": "npc_keeper_nea",
                "prerequisite_quest_id": "q_main_04_frozen_wings",
                "objectives": [
                    {"kind": "kill", "target_id": "clockwork_sentry", "count": 8, "description": "Derrube 8 Sentinelas de Corda na Oficina dos Autômatos"},
                    {"kind": "visit_poi", "target_id": "poi_great_dial", "count": 1, "description": "Encontre o Grande Mostrador"},
                    {"kind": "kill", "target_id": "boss_hiberna_winter_regent", "count": 1, "description": "Derrote Hiberna, a Regente do Inverno"},
                ],
                "rewards": {"xp": 260000, "gold": 14000, "items": ["acc_glacier_ring", "acc_broken_moon_pendant"]},
            },
        ]

        path = self.save_json(context, "quests.json", quests)
        context.register("quests", quests)
        return AgentResult(
            agent_id=self.agent_id,
            output_key="quests",
            data=quests,
            files_written=[path],
            summary=f"{len(quests)} missões encadeadas (principais, tutorial de forja, caçada e dungeon).",
        )
