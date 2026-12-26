"""Agente Extra 1: Narrativa, Lore, Facções e Diálogos dos NPCs (lidos por scripts/ui/dialogue_panel.gd)."""

from __future__ import annotations

import json

from typing import Any

from .base import AgentContext, AgentResult, BaseAgent


MAX_GREETING = 200


class NarrativeLoreAgent(BaseAgent):
    agent_id = "narrative_lore_agent"
    display_name = "Agente de Narrativa e Lore"
    strategy_domain = "lore_factions_and_dialogues"
    depends_on = ("map_agent",)

    def run(self, context: AgentContext) -> AgentResult:
        maps = context.get("maps", [])
        npc_lines: dict[str, dict[str, Any]] = {}

        custom_greetings = {
            "npc_blacksmith_garin": (
                "Sinta o calor desta forja! Traga seus cristais etéreos e farei sua arma cantar até +15.",
                ["Forjar / Refinar (+0 a +15)", "Consertar equipamento", "Ouvir rumores da Cripta"],
            ),
            "npc_guild_captain_kael": (
                "As fendas abissais voltaram a tremer perto de Valen. Preciso de aventureiros que aguentem a linha de frente.",
                ["Aceitar missão principal", "Ver mural de caçadas", "Perguntar sobre os cristais"],
            ),
            "npc_merchant_lyra": (
                "Trago provisões de Sylvara e da Cidadela! Poções frescas, pergaminhos de retorno e bugigangas raras.",
                ["Abrir loja", "Vender itens da mochila", "Fechar"],
            ),
            "npc_alchemist_mirelle": (
                "Cuidado com o frasco azul, ele morde! A água desta fonte é a melhor base para poções de Valen.",
                ["Comprar poções", "Receber bênção", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_stable_toren": (
                "Shhh, devagar. Os animais sentem quando as fendas tremem, e hoje eles não dormiram.",
                ["Ver montarias e pets", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_archivist_elena": (
                "Um rosto novo! Sente-se, viajante. Cada pessoa que passa por Valen deixa uma página para eu escrever.",
                ["Consultar bestiário", "Perguntar sobre os cristais", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_warehouse_bram": (
                "Nada entra e nada sai do meu cofre sem eu anotar. Nem poeira.",
                ["Abrir baú", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_sentinel_rui": (
                "Alto! Daqui para o norte é o Bosque de Sylvara. Não siga sozinho sem uma boa lâmina.",
                ["Pedir passagem", "Ouvir rumores da Cripta", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_ranger_sylph": (
                "O Bosque de Sylvara está inquieto. As teias rubras avançam mais perto da Árvore-Mãe a cada noite.",
                ["Curar e salvar checkpoint", "Informações sobre o Santuário", "Sobre este lugar", "Até breve"],
            ),
            "npc_botanist_finn": (
                "Encoste a mão no tronco. Sentiu? A seiva da Árvore-Mãe pulsa como um coração, só que um pouco mais rápido do que deveria.",
                ["Receber bênção", "Sobre as raízes corrompidas", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_smith_lirael": (
                "Em Valen batem no aço. Aqui eu escuto a madeira e só depois acendo a caldeira. Trouxe algo para refinar?",
                ["Forjar / Refinar (+0 a +15)", "Vender itens da mochila", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_spirit_ora": (
                "A água mostra quem você é. Às vezes ela demora, porque também está decidindo.",
                ["Receber bênção", "Quem afundou as runas?", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_scout_dario": (
                "Pssiu. Este atalho sai dentro da Cripta das Brasas, lá embaixo. Subir a escada foi fácil, difícil foi parar de tremer.",
                ["Comprar poções", "Ouvir rumores da Cripta", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_commander_valerie": (
                "Se o frio não te quebrar, os golens da Cidadela vão tentar. Mantenha-se perto dos braseiros!",
                ["Curar e salvar checkpoint", "Qual é a ameaça da Torre?", "Sobre este lugar", "Sair"],
            ),
            "npc_jeweler_sora": (
                "Asa boa não se costura, se lapida. Uma pena de cristal por vez, e nenhuma pode cantar desafinada.",
                ["Vender itens da mochila", "Como nascem as asas?", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_smith_borin": (
                "Fogo eu tenho, bigorna também. O que falta aqui é dedo que não congele. Mostre logo esse aço!",
                ["Forjar / Refinar (+0 a +15)", "Comprar poções", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_hermit_kuro": (
                "Shh. Os lanceiros marcham em círculos sobre o gelo. Conte os passos deles, e eles nunca vão contar os seus.",
                ["Receber bênção", "O que há sob o gelo?", "Despedir-se"],
            ),
            "npc_keeper_nea": (
                "A porta da Torre só reconhece quem já ouviu o gelo cantar. Enquanto a Sora não lhe der asas, ela nem vai olhar para você.",
                ["O que há na Torre?", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_lost_scholar_vey": (
                "Não acredito... outro ser vivo aqui embaixo! Ignis despertou há três dias e trancou os selos da Cripta.",
                ["Como quebro os selos?", "Curar e salvar checkpoint", "Seguir adiante"],
            ),
            "npc_clockmaker_isidro": (
                "Sessenta e um, sessenta e dois... Perdão. Conto os segundos desde que o relógio parou. Já são quatrocentos anos, e eu errei uma vez.",
                ["Como solto os contrapesos?", "Quem é Hiberna?", "Curar e salvar checkpoint", "Seguir adiante"],
            ),
            "npc_tower_peddler_quill": (
                "Tique! Freguês! Taque! Tenho frascos cheios e bolsos vazios. Compro, vendo e não cobro pela corda.",
                ["Comprar poções", "Vender itens da mochila", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_ghost_peddler_ren": (
                "Não se assuste, morto também paga imposto. Tenho poções frescas, ou quase. Aqui embaixo ninguém confere a validade.",
                ["Comprar poções", "Vender itens da mochila", "Sobre este lugar", "Despedir-se"],
            ),
        }

        premise = (
            "Há séculos, a Queda do Coração Etéreo espalhou cristais luminosos por Valen, "
            "criando florestas radiantes, cidadelas de gelo e grandes reinos prósperos. "
            "Agora, fendas abissais reabrem antigas criptas como a Cripta das Brasas, ameaçando corromper os cristais."
        )

        # Opções que apenas encerram a conversa.
        closing_options = {"Fechar", "Despedir-se", "Até breve", "Sair", "Seguir adiante"}

        # Respostas por NPC. Opções sem resposta e que não encerram são serviços do jogo (loja, forja...).
        custom_responses = {
            "npc_blacksmith_garin": {
                "Ouvir rumores da Cripta": (
                    "Dizem que as brasas da Cripta nunca se apagam. Meu avô forjou o selo da entrada, "
                    "e na semana passada eu o ouvi estalar."
                ),
            },
            "npc_guild_captain_kael": {"Perguntar sobre os cristais": premise},
            "npc_archivist_elena": {
                "Perguntar sobre os cristais": premise,
                "Sobre este lugar": (
                    "Esta é a Biblioteca Aberta. Quem tem teto tem dono, e o conhecimento de Valen não tem nenhum."
                ),
            },
            "npc_alchemist_mirelle": {
                "Sobre este lugar": "O Jardim da Fonte nasceu onde caiu um estilhaço do Coração Etéreo. As flores aqui nunca murcham.",
            },
            "npc_stable_toren": {
                "Sobre este lugar": "O Estábulo Leste já abrigou cem cavalos da Ordem do Bastião. Hoje cuido dos poucos que voltaram.",
            },
            "npc_warehouse_bram": {
                "Sobre este lugar": "O Mercado Central abre antes do sol. Se procura preço bom, fale com a Lyra. Se procura segurança, fale comigo.",
            },
            "npc_sentinel_rui": {
                "Ouvir rumores da Cripta": "Fica a nordeste, depois do Pomar Invadido. À noite dá para ver a fumaça saindo da fenda.",
                "Sobre este lugar": "O Portão Norte nunca caiu. Pretendo manter assim no meu turno.",
            },
            "npc_lost_scholar_vey": {
                "Como quebro os selos?": "Um selo vive nos esqueletos do corredor, o outro nos cultistas do altar. Derrote dez dos primeiros e seis dos segundos. E olhe para o chão: quando ele brilhar, saia de cima.",
            },
            "npc_clockmaker_isidro": {
                "Como solto os contrapesos?": "São três alavancas: a oeste, nos Contrapesos; a leste, na Oficina; a noroeste, na Galeria. Cada uma acorda as sentinelas em volta. No corredor, espere o pêndulo passar e só então corra.",
                "Quem é Hiberna?": "A rainha que pediu um inverno a mais, para o filho não partir na primavera. O relógio obedeceu. O filho partiu do mesmo jeito, e ela nunca mais deu corda. Quando a nevasca vier, corra para o braseiro aceso.",
            },
            "npc_tower_peddler_quill": {
                "Sobre este lugar": "O Vestíbulo dos Ponteiros. Aqui o frio não entra, porque o Isidro briga com ele. As sentinelas também não entram, porque eu devo dinheiro a elas.",
            },
            "npc_ghost_peddler_ren": {
                "Sobre este lugar": "O Salão das Correntes prendia reis. Agora prende só o altar. Se tocar nele, os cultistas vêm todos de uma vez, mas a relíquia vale o susto.",
            },
            "npc_ranger_sylph": {
                "Informações sobre o Santuário": "Fica a noroeste, depois da Árvore-Mãe. A água de lá é um espelho desde a Queda. Há uma semana ela parou de refletir as estrelas, e quero saber por quê.",
                "Sobre este lugar": "O Acampamento dos Arqueiros vigia a estrada de Valen. Dormimos em turnos e ninguém dorme bem.",
            },
            "npc_botanist_finn": {
                "Sobre as raízes corrompidas": "Alguém enterrou engrenagens de ferro negro no Anfiteatro, a sudoeste. As árvores de lá beberam o óleo e acordaram zangadas.",
                "Sobre este lugar": "A Árvore-Mãe brotou no dia da Queda, em volta de um estilhaço do Coração Etéreo. Os canos de latão são meus: eles só levam a seiva até as mudas.",
            },
            "npc_smith_lirael": {
                "Sobre este lugar": "Cada lanterna desta ponte tem o nome de um guardião que atravessou o rio e não voltou. Eu mantenho todas acesas.",
            },
            "npc_spirit_ora": {
                "Quem afundou as runas?": "Mãos com cheiro de cinza. O Culto quis cegar o Santuário para que Sylvara não visse Ignis acordar.",
                "Sobre este lugar": "Aqui a lua desce para beber. Ande devagar pela margem, ela é tímida.",
            },
            "npc_scout_dario": {
                "Ouvir rumores da Cripta": "Os cultistas chegam por baixo e soltam as aranhas por cima. Aquelas pernas de latão não nasceram em ovo nenhum.",
                "Sobre este lugar": "A Entrada do Abismo era uma mina de cristal. Os mineiros saíram correndo e deixaram até o almoço.",
            },
            "npc_commander_valerie": {
                "Qual é a ameaça da Torre?": "Os lanceiros eram a nossa guarnição. A Torre os chamou uma noite, e na manhã seguinte eles marchavam para o outro lado.",
                "Sobre este lugar": "A Muralha dos Braseiros nunca apagou. Queimamos carvão, móveis e uma vez o piano do capitão.",
            },
            "npc_jeweler_sora": {
                "Como nascem as asas?": "O núcleo de um golem canta em uma nota só. Quando junto quatro na mesma nota, o cristal esquece que é pedra e quer voar.",
                "Sobre este lugar": "A Catedral Cristalina cresceu sozinha, uma coluna por inverno. Eu só varro o chão.",
            },
            "npc_smith_borin": {
                "Sobre este lugar": "Esta forja bebe vapor da montanha. Se a caldeira apitar duas vezes, corra. Se apitar três, já não adianta.",
            },
            "npc_hermit_kuro": {
                "O que há sob o gelo?": "Um exército inteiro, em pé, de olhos abertos. O gelo não os matou. Só pediu que esperassem.",
            },
            "npc_keeper_nea": {
                "O que há na Torre?": "Alguém que manda no inverno. Quando você subir, vá com amigos e com fogo.",
                "Sobre este lugar": "São mil degraus até a porta. Os cem primeiros são de pedra, os outros são de teimosia.",
            },
        }

        for m in maps:
            for npc in m["npcs"]:
                greeting, options = custom_greetings.get(
                    npc["id"],
                    (
                        f"Saudações, viajante! Eu cuido de '{npc['zone']}' em {m['name']}. Em que posso ajudar?",
                        ["Interagir", "Sobre este lugar", "Despedir-se"],
                    ),
                )
                npc_lines[npc["id"]] = {
                    "npc_name": npc["name"],
                    "map_id": m["id"],
                    "role": npc["role"],
                    "greeting": greeting,
                    "choices": options,
                    "responses": custom_responses.get(npc["id"], {}),
                    "closing_choices": [option for option in options if option in closing_options],
                }

        warnings = self._add_variants(npc_lines)

        lore = {
            "world_name": "Continente de Valen",
            "title": "Aetherfall: Crônicas de Valen",
            "premise": premise,
            "factions": [
                {"id": "order_of_valen", "name": "Ordem do Bastião", "theme": "Protetores dourados e forjadores do Bastião de Valen"},
                {"id": "sylvara_wardens", "name": "Guardiões de Sylvara", "theme": "Arqueiros e botânicos dedicados à Árvore-Mãe"},
                {"id": "frost_conclave", "name": "Conclave Ártico", "theme": "Estudiosos de runas e criadores de asas cristalinas"},
                {"id": "cinder_cult", "name": "Culto das Cinzas", "theme": "Facção antagonista liderada por Ignis, o Rei Cinza"},
            ],
            "npc_dialogues": npc_lines,
        }

        path = self.save_json(context, "lore_and_dialogues.json", lore)
        context.register("lore_and_dialogues", lore)
        return AgentResult(
            agent_id=self.agent_id,
            output_key="lore_and_dialogues",
            data=lore,
            files_written=[path],
            warnings=warnings,
            summary=f"{len(lore['factions'])} facções e diálogos para {len(npc_lines)} NPCs gerados.",
        )

    def _add_variants(self, npc_lines: dict) -> list[str]:
        """Com um modelo ligado, pede outras saudações para cada NPC. O que vier fora do formato é descartado."""
        if self.llm_hook is None:
            return []
        warnings = []
        for npc_id, npc in npc_lines.items():
            prompt = (
                "Você escreve falas para um RPG de fantasia steampunk sombrio, em português do Brasil. "
                f"Personagem: {npc['npc_name']}. Exemplo da voz dele: \"{npc['greeting']}\" "
                'Escreva 3 saudações novas, de até 160 caracteres cada, no mesmo tom, sem citar lugares ou fatos novos. '
                'Responda só com JSON: {"saudacoes": ["...", "...", "..."]}'
            )
            try:
                answer = json.loads(self.llm_hook(prompt))["saudacoes"]
                variants = [line.strip() for line in answer if isinstance(line, str) and 10 <= len(line.strip()) <= MAX_GREETING]
            except (OSError, ValueError, KeyError, TypeError) as error:
                warnings.append(f"Modelo de IA sem resposta válida para {npc_id}: {error}")
                if isinstance(error, OSError):
                    break
                continue
            npc["greeting_variants"] = variants[:3]
        return warnings
