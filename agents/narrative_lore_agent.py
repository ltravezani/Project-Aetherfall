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
                ["Curar e salvar checkpoint", "Ver mural de caçadas", "Informações sobre o Santuário", "Sobre este lugar", "Até breve"],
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
                ["Curar e salvar checkpoint", "Ver mural de caçadas", "Qual é a ameaça da Torre?", "Sobre este lugar", "Sair"],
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
            "npc_commander_vera": (
                "Fale baixo e não pergunte as horas. Se veio ajudar, temos trabalho. Se veio comer, temos sopa.",
                ["Curar e salvar checkpoint", "Ver mural de caçadas", "O que aconteceu com Valen?", "Sobre este lugar", "Sair"],
            ),
            "npc_smith_brasa": (
                "Cuidado com a faísca. Metade desta forja é portão velho, a outra metade é teimosia. Mostre o que você trouxe.",
                ["Forjar / Refinar (+0 a +15)", "Vender itens da mochila", "Sobre a segunda brasa", "Despedir-se"],
            ),
            "npc_quartermaster_otto": (
                "Moeda de ouro aqui segura porta. O que vale são os Fragmentos de Hora que caem nos faróis. Traga, e eu abro o depósito.",
                ["Trocar Fragmentos de Hora", "Como consigo fragmentos?", "Despedir-se"],
            ),
            "npc_healer_lumen": (
                "Sente-se perto da vela. Ela dura o tempo de um curativo, e é assim que eu sei que acabei.",
                ["Receber bênção", "Comprar poções", "Curar e salvar checkpoint", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_scrapper_zeca": (
                "Tudo aqui caiu de alguma máquina. Algumas ainda procuram a peça, então compre rápido e não olhe para trás.",
                ["Abrir loja", "Vender itens da mochila", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_vault_dona_cida": (
                "O Bram me deixou a caderneta dele. Bom, deixou para a minha bisavó. Nem poeira entra sem eu anotar.",
                ["Abrir baú", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_child_nina": (
                "Oi! Você veio pela porta que não abre? Eu sei contar até cem, mas é segredo.",
                ["O que você conta?", "Até breve"],
            ),
            "npc_copyist_abilio": (
                "Copio à luz de uma vela só. Se a chama treme, eu paro, porque letra tremida vira outra história.",
                ["Consultar bestiário", "Quem é o Meridiano?", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_beacon_iris": (
                "Quatro faróis, quatro estradas. Enquanto um estiver aceso, tem alguém vivo para contar.",
                ["Como funcionam os faróis?", "Quem é o Sineiro?", "Despedir-se"],
            ),
            "npc_scout_baltazar": (
                "Abaixe. Escutou esse tinido? São eles mastigando trilho. Daqui para o oeste, tudo o que brilha morde.",
                ["Comprar poções", "O que há na Fundição?", "Despedir-se"],
            ),
            "npc_gardener_olivia": (
                "Pare! Olhe onde pisa. Aqui a grama corta bota, e aquela muda ali sou eu que defendo.",
                ["Curar e salvar checkpoint", "Comprar poções", "O que há no Jardim?", "Despedir-se"],
            ),
            "npc_sentinel_sete": (
                "Saudação. Unidade sete, sem ordens. Se veio me desligar, fila à esquerda. Se veio conversar, a fila está vazia.",
                ["Por que você parou de obedecer?", "O que há no Arquivo?", "Despedir-se"],
            ),
            "npc_ghost_peddler_ren": (
                "Não se assuste, morto também paga imposto. Tenho poções frescas, ou quase. Aqui embaixo ninguém confere a validade.",
                ["Comprar poções", "Vender itens da mochila", "Sobre este lugar", "Despedir-se"],
            ),
            # Capítulo 4: Ysmerel e Ithravel.
            "npc_ilvane_vesper": (
                "Você é quem fez o sol daqui andar. Dá para ver, fica um pouco nas mãos. Sou Ilvane, de Ysmerel. O caminho de volta é longo e eu sozinha não chego. Quando tiver força para nós dois, ali pelo nível 90, fale com a Vera.",
                ["O que é Ysmerel?", "Por que as máquinas seguem você?", "Despedir-se"],
            ),
            "npc_archkeeper_tamiel": (
                "Não pise nas raízes, por favor. Parecem mortas, mas ouvem. Vigio este arco desde antes de Vésper ter muro.",
                ["O que é este arco?", "Há quanto tempo você espera?", "Despedir-se"],
            ),
            "npc_oriel": (
                "Seja bem-vindo a Altacopa. Sente-se onde quiser, menos naquele degrau. Aquele é da minha irmã.",
                ["Aceitar missão principal", "Quem são os Semluz?", "Quem é Naevra?", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_ilvane_home": (
                "Cheguei antes de você e já contei tudo. Duas vezes. Na segunda, os monstros eram maiores.",
                ["O que faz uma emissária?", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_smith_ferune": (
                "Aqui não se bate em metal. Pede-se. Mas se quiser bater, eu viro para o outro lado.",
                ["Forjar / Refinar (+0 a +15)", "Como se forja uma folha?", "Despedir-se"],
            ),
            "npc_perfumer_mirsa": (
                "Cheire este. Chuva em pedra quente. Agora este: poção de vida, com um pouco de hortelã. O segundo é mais útil, eu sei.",
                ["Abrir loja", "Vender itens da mochila", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_rootkeeper_eloen": (
                "O seu baú está aqui embaixo. As raízes seguram tudo o que se confia a elas. Uma vez seguraram o meu irmão por três dias.",
                ["Abrir baú", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_moonweaver_savra": (
                "Fio de luar embaraça se a gente tem pressa. Tem gotas do orvalho antigo? Com elas eu teço qualquer coisa. Sem elas, só cachecol.",
                ["Trocar Gotas do Orvalho", "Como consigo gotas?", "Despedir-se"],
            ),
            "npc_archivist_ondriel": (
                "Cada folha desta parede é um livro. No outono a leitura fica emocionante.",
                ["Consultar bestiário", "Ver mural de caçadas", "O que aconteceu com o castelo?", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_bard_lirio": (
                "Compus uma balada sobre você! Ainda não sei o seu nome, então por enquanto rima com \"alguém\".",
                ["O que se canta por aqui?", "O que há para fazer na cidade?", "Despedir-se"],
            ),
            "npc_child_pim": (
                "Você tem orelha redonda! Posso encostar? Dói? Por que é assim?",
                ["O que há para fazer na cidade?", "Despedir-se"],
            ),
            "npc_wellkeeper_nive": (
                "Fale baixo. A lua está dormindo aí dentro. Ela trabalha muito para uma metade só de céu.",
                ["Receber bênção", "O que é o Poço da Lua?", "Despedir-se"],
            ),
            "npc_clockmaker_tamsin": (
                "Você veio de Vésper? Lá tem engrenagem de verdade? De latão? Fale mais devagar, eu quero anotar!",
                ["Por que chamam você de herege?", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_marksman_calis": (
                "Ombro baixo. Não esse. O outro. Pronto, agora podemos conversar.",
                ["Como funciona o Campo de Tiro?", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_stagkeeper_thandor": (
                "Eles escolhem a gente, não o contrário. Fique parado, respire e não olhe nos olhos do grandão.",
                ["Ver montarias e pets", "Quem é Othrael?", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_captain_seren": (
                "Posto da Raiz. Última lanterna antes da noite. Se vai descer, coma antes. Se vai subir, limpe as botas.",
                ["Ver mural de caçadas", "Como estão as coisas lá embaixo?", "Sobre este lugar", "Despedir-se"],
            ),
            "npc_healer_bruma": (
                "Mostre as mãos. As duas. Está bem, ainda são da mesma cor. Sente-se.",
                ["Curar e salvar checkpoint", "Comprar poções", "O que acontece com quem perde a luz?", "Despedir-se"],
            ),
            "npc_exile_corvane": (
                "Guarde a arma. Se eu quisesse briga, tinha ficado do lado de dentro. Estes olhos são o que sobra quando a luz apaga. A gente se acostuma. Os outros, não.",
                ["Aceitar missão principal", "Por que você saiu do castelo?", "O que são os selos?", "Despedir-se"],
            ),
            "npc_mirror_maelis": (
                "Aqui, no espelho. Não, no outro. Isso. Desculpe não apertar a sua mão: da última vez, a pessoa ficou.",
                ["Como quebro os selos?", "Quem vive neste castelo?", "Como você foi parar aí?", "Despedir-se"],
            ),
            "npc_page_orin": (
                "Psiu! Entra, fecha a porta! Ah, não tem porta. Tenho poção, tenho pão, tenho um pedaço de vela. A vela não está à venda.",
                ["Comprar poções", "Vender itens da mochila", "Sobre este lugar", "Despedir-se"],
            ),
        }

        # Saudações que mudam com a história: vale a da última missão concluída da lista.
        later_greetings = {
            "npc_commander_valerie": [
                ("q_main_05_lost_tower", "O relógio voltou a bater e a neve afinou. Eu devia estar feliz, mas o lago estala a noite inteira."),
                ("q_main_10_promised_spring", "Dei folga a metade dos braseiros hoje cedo. Fiquei olhando a fumaça subir e não soube o que fazer com as mãos."),
            ],
            "npc_hermit_kuro": [
                ("q_main_05_lost_tower", "Shh. Escute embaixo dos seus pés. Eles pararam de marchar em círculos. Agora marcham para cima."),
                ("q_main_10_promised_spring", "Não conto mais passos. Conto peixes. Já vi três."),
            ],
            "npc_keeper_nea": [
                ("q_main_04_frozen_wings", "A porta olhou para você e destravou. Ela nunca fez isso por ninguém vivo."),
                ("q_main_05_lost_tower", "Ouça o relógio. Quatrocentos anos de silêncio, e agora ele não erra uma batida."),
                ("q_main_10_promised_spring", "Doze. Era para ter parado no doze. Suba comigo na conta: ele bate de novo à meia-noite."),
                ("q_main_14_echo_of_tomorrow", "Porta não se convence, se cumprimenta. Diga o seu nome e o do lugar aonde quer ir. O resto ela já sabe."),
                ("q_main_15_door_of_tomorrow", "Há uma porta dentro da minha porta agora. Eu cumprimento as duas."),
                ("q_main_20_last_hour", "Doze badaladas ontem. Doze hoje. Nunca gostei tanto de um número."),
            ],
            "npc_smith_borin": [
                ("q_main_10_promised_spring", "Descongelei os dez dedos! Agora sobra mão e falta desculpa. Mostre logo esse aço!"),
            ],
            "npc_guild_captain_kael": [
                ("q_main_03_ember_seal", "A Cripta se calou, e foi você quem a calou. O mural de caçadas continua cheio, se o braço ainda estiver quente."),
                ("q_main_08_north_gate", "O Portão Norte aguentou. Durmo com a armadura ao lado da cama, mas durmo."),
                ("q_main_10_promised_spring", "Já me pediram uma estátua sua na praça. Eu disse que você preferiria mais contratos no mural. Acertei?"),
                ("q_main_13_black_iron", "Ferro que ainda não existe, no meu Pomar. Dobrei a guarda e não contei o motivo. Quem ia acreditar?"),
                ("q_main_20_last_hour", "Você viu Valen daqui a cem anos? Então me diga só uma coisa: ainda há bandeira no muro? Bom. É o que eu precisava."),
            ],
            "npc_sentinel_rui": [
                ("q_main_07_voices_in_water", "Alto! Ah, é você. Olhe para o norte: aquilo não são árvores. São Quebra-Muralhas, e eu contei todos."),
                ("q_main_08_north_gate", "O Portão Norte nunca caiu, e agora tenho testemunha. Passe quando quiser."),
                ("q_main_16_city_without_hours", "Uma bisneta? Eu? Comandante? ... Me dê um minuto. O portão pode esperar um minuto."),
            ],
            "npc_spirit_ora": [
                ("q_main_06_cracked_lake", "A água trouxe vozes esta noite. Falam uma língua velha, e todas perguntam a mesma coisa."),
                ("q_main_10_promised_spring", "A lua voltou a descer para beber. Hoje ela trouxe companhia."),
            ],
            "npc_smith_lirael": [
                ("q_side_04_lantern_names", "Dez lanternas mais claras. Quem passa por aqui agora pergunta os nomes, e eu sei responder."),
            ],
            "npc_clockmaker_isidro": [
                ("q_main_05_lost_tower", "Um, dois, três... Que beleza começar do um! O relógio bate, e eu posso perder a conta à vontade."),
                ("q_main_08_north_gate", "O príncipe? Alarico. Partiu para a guerra na primavera, e a rainha parou o relógio para a primavera não chegar. Os vitrais da Galeria contam o resto."),
                ("q_main_11_thirteenth_bell", "Dez, onze, doze... e treze. Não me olhe assim. Eu só desenho relógios, não mando neles."),
                ("q_main_14_echo_of_tomorrow", "Rasguei a planta em nove pedaços. Devia ter comido."),
                ("q_main_15_door_of_tomorrow", "A porta está aberta e os ponteiros estão certos. Se encontrar a minha máquina, diga que eu sinto muito."),
                ("q_main_20_last_hour", "Comecei outra planta. No lugar do dono, escrevi o nome de todo mundo. Vai precisar de um papel maior."),
            ],
            "npc_blacksmith_garin": [
                ("q_main_13_black_iron", "Passei a noite olhando a segunda brasa que ainda não desenhei. É estranho ter saudade de quem não nasceu."),
                ("q_main_20_last_hour", "Desenhei a segunda brasa hoje cedo. Ficou torta. Ela vai saber consertar."),
            ],
            "npc_botanist_finn": [
                ("q_main_12_buried_gears", "Desenterrei a última engrenagem. As árvores do Anfiteatro ainda resmungam, mas já resmungam em seiva."),
                ("q_side_09_real_seeds", "Comi uma maçã pensando em alguém que você conheceu. Estava ótima. Escrevi isso no caderno."),
            ],
            "npc_archivist_elena": [
                ("q_side_06_blank_page", "Deixei uma página em branco no fim do livro, de propósito. Quem sabe ela responde."),
                ("q_side_10_copied_book", "Apareceu uma linha nova hoje: \"Quarenta nomes recuperados\". A letra não é minha. É mais bonita."),
            ],
            "npc_commander_vera": [
                ("q_main_16_city_without_hours", "O meu bisavô escreveu que o Portão Norte nunca caiu. Este aqui caiu duas vezes. Nós levantamos duas."),
                ("q_main_17_hour_hand", "O oeste apagou. Pela primeira vez, a fumaça da Fundição não cobre a minha janela."),
                ("q_main_19_second_hand", "Três Ponteiros a menos. Ninguém na praça tem coragem de dizer em voz alta, mas estão todos sorrindo."),
                ("q_main_20_last_hour", "Pergunte as horas. Vamos, pergunte! São três e quinze. Que coisa linda de se dizer."),
                ("q_main_21_emissary", "Um reino inteiro atrás de um arco, e eu passando em frente dele todo inverno. Mande notícias."),
            ],
            "npc_ilvane_home": [
                ("q_main_24_hollow_stag", "O Thandor assobiou hoje. Cem anos sem assobiar. Desafinado, mas assobiou."),
                ("q_main_26_fallen_castle", "Os selos caíram! Deu para ouvir daqui, três sinos rachando. A Oriel não disse nada. Segurou o corrimão."),
                ("q_main_27_dawnless_queen", "Fui à Clareira ver o sol nascer do lado de lá. Fiquei com frio, fiquei com sono e não queria estar em outro lugar."),
            ],
            "npc_oriel": [
                ("q_main_23_sunless", "Obrigada por me contar com calma. Mandei acender as lanternas da ponte. Todas, até as que apontam para baixo."),
                ("q_main_25_borrowed_light", "A sua luz ainda está aí? Bom. Não aperte a mão, ela gosta de ar."),
                ("q_main_27_dawnless_queen", "Ela dorme muito. Quando acorda, pergunta se já amanheceu, e eu digo que sim. Todo dia eu digo que sim."),
            ],
            "npc_child_pim": [
                ("q_side_13_first_day", "Gente, este é o meu amigo de fora! Fui eu que descobri!"),
                ("q_main_27_dawnless_queen", "Tem uma menina nova na praça, ela veio de baixo. Ela corre mais que eu! Eu deixei."),
            ],
            "npc_bard_lirio": [
                ("q_main_23_sunless", "Acabei a segunda estrofe. Você luta com doze e não tropeça nenhuma vez. Licença poética."),
                ("q_main_27_dawnless_queen", "Joguei a balada fora. A de verdade ficou melhor que a minha, e quem canta é a cidade inteira."),
            ],
            "npc_clockmaker_tamsin": [
                ("q_side_14_wooden_gears", "Três encomendas! Três! E uma é da Oriel, mas é segredo. Fale alto que é segredo."),
            ],
            "npc_stagkeeper_thandor": [
                ("q_main_24_hollow_stag", "O filhote maior já tem dois galhos. Pendurei um sino. Só um, para ele ir se acostumando."),
            ],
            "npc_captain_seren": [
                ("q_main_24_hollow_stag", "A patrulha de ontem voltou inteira. Escrevi isso no diário duas vezes, para ler de novo depois."),
                ("q_main_27_dawnless_queen", "Tirei a armadura. Esqueci como se anda sem ela. Se eu cair, finja que não viu."),
            ],
            "npc_exile_corvane": [
                ("q_main_26_fallen_castle", "Passei a vida achando que chave serve para fechar."),
                ("q_main_27_dawnless_queen", "Subi a ponte ontem. Uma senhora me deu bom-dia e um pão. Comi o pão. Não soube o que fazer com o bom-dia."),
            ],
            "npc_archkeeper_tamiel": [
                ("q_main_21_emissary", "Já contei trinta e duas flores. Se você ficar quieto, dá para ouvir abrir a trinta e três."),
                ("q_main_27_dawnless_queen", "A Seren me escreveu. Uma linha só: \"Volte, está claro\". Vou assim que terminar de regar."),
            ],
            "npc_smith_brasa": [
                ("q_main_17_hour_hand", "Martelo e duas brasas. Pintei a marca de volta na porta. Se o velho Garin perguntar, diga que está reta."),
                ("q_main_20_last_hour", "Agora faço dobradiça, panela e grade de berço. Espada só para você."),
            ],
            "npc_child_nina": [
                ("q_side_11_bell_man", "Um, dois, três, quatro! A Vera deixou. Falou que pode até gritar."),
                ("q_main_20_last_hour", "Eu cheguei no mil! Depois do mil tem mais. Você sabia?"),
            ],
            "npc_beacon_iris": [
                ("q_side_07_first_beacon", "Os atiradores perguntam por você toda noite. Eu digo que você já vem."),
                ("q_side_12_dead_hour", "Quem segurou a Hora Morta não paga sopa nesta cidade. Ordem minha."),
            ],
            "npc_gardener_olivia": [
                ("q_main_18_minute_hand", "Nasceram mais três folhas. Uma já tem lagarta. Nunca fiquei tão feliz com uma praga."),
            ],
            "npc_sentinel_sete": [
                ("q_main_19_second_hand", "Rota até o centro: calculada. Probabilidade de sucesso: baixa. Recalculando com você. Melhor."),
                ("q_main_20_last_hour", "Função atual: ensinar Nina a contar até dez mil. Prazo: nenhum. Gostei da palavra."),
            ],
            "npc_lost_scholar_vey": [
                ("q_main_03_ember_seal", "Ignis caiu e a Cripta ficou quieta, mas ela se lembra. Encoste no orbe da Antecâmara e ouça os ecos."),
            ],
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
                "Consertar equipamento": "Consertar? O que sai da minha forja não quebra. Entorta um pouco, reclama, e no dia seguinte está inteiro. Se quer que ele melhore, aí sim: traga joias.",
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
                "Pedir passagem": "Passe. O portal está logo atrás de mim. Se ele não acender, é porque a sua missão ainda não chegou até lá, e não porque eu fechei a cara.",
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
            "npc_commander_vera": {
                "O que aconteceu com Valen?": "O Coração Etéreo enfraqueceu, e colaram uma máquina velha para cuidar dele: o Meridiano. Ele achou que a hora mais segura é uma hora parada. Para onde os três Ponteiros dele apontam, nada nasce e nada morre.",
                "Sobre este lugar": "Vésper é o que sobrou do Bastião. Aquele toco no meio da praça era o obelisco. Aqui contamos o tempo por velas, porque vela não faz tique-taque.",
            },
            "npc_smith_brasa": {
                "Sobre a segunda brasa": "A marca da minha casa é um martelo e duas brasas. A primeira é do fundador. A segunda, diz a família, é de um amigo que veio de longe. Ninguém lembra quem.",
            },
            "npc_quartermaster_otto": {
                "Como consigo fragmentos?": "Acenda os faróis: quanto mais difícil, mais fragmentos. O Sineiro, que vem à praça de três em três horas, deixa um punhado. E as missões da cidade pagam com eles também.",
            },
            "npc_healer_lumen": {
                "Sobre este lugar": "A Enfermaria das Velas nunca apaga. Quando uma chama acaba, acendo a outra nela. Dizem que a primeira foi acesa em um braseiro da Cidadela.",
            },
            "npc_scrapper_zeca": {
                "Sobre este lugar": "A Feira dos Refugiados abre quando chega gente e fecha quando toca o alarme. Hoje abriu quatro vezes.",
            },
            "npc_vault_dona_cida": {
                "Sobre este lugar": "O cofre é o único móvel do Bastião que as máquinas não conseguiram abrir. Dormi dentro dele uma vez. Não recomendo.",
            },
            "npc_child_nina": {
                "O que você conta?": "Segundo! Um, dois, três... mas baixinho, porque a Vera disse que as máquinas escutam. A Sete contou comigo uma vez. Ela é muito boa nisso.",
            },
            "npc_copyist_abilio": {
                "Quem é o Meridiano?": "O Relógio sem Dono. Alguém o desenhou, alguém rasgou o desenho e alguém o colou de volta. Na placa de quem responde por ele, deixaram o espaço em branco. Uma máquina assim só obedece à própria conta.",
                "Sobre este lugar": "Esta é a Biblioteca de Vésper: uma estante, duas goteiras e o livro de uma cronista chamada Elena. Copio uma página por vela.",
            },
            "npc_beacon_iris": {
                "Como funcionam os faróis?": "Encoste no farol, escolha a dificuldade e aguente. Vencer uma abre a próxima: Patrulha, Cerco, Hora Morta. A resistência manda atiradores, menos quando a coisa fica feia demais. Depois, a luz precisa descansar uns minutos.",
                "Quem é o Sineiro?": "Tocava o sino da cidade quando o relógio parou. Ficou preso na badalada. Vem à Praça das Três Horas de três em três horas, à meia-noite, às três, às seis... Olhe para a onda e passe pela abertura.",
            },
            "npc_scout_baltazar": {
                "O que há na Fundição?": "O ferro de Valen inteira. Entra portão, sai soldado. Os escaravelhos carregam, os Forjadores sem Rosto batem, e lá no fundo, na Boca do Alto-Forno, o Primor marca a hora com o martelo.",
            },
            "npc_gardener_olivia": {
                "O que há no Jardim?": "O Pomar de Valen, copiado em vidro. O Meridiano não gosta de folha que cai. As espreitadoras podam quem se mexe, e a Verdana, na Estufa-Mãe, poda o resto.",
            },
            "npc_sentinel_sete": {
                "Por que você parou de obedecer?": "Ordem recebida: apagar vela. Atrás da vela havia uma criança contando. Um, dois, três. Eu quis saber o quatro. Desde então, não recebo mais ordens. Recebo visitas.",
                "O que há no Arquivo?": "Cada hora que o Meridiano parou, copiada e guardada em estante. As sombras são as pessoas que estavam dentro dessas horas. Dissipar não fere. Solta.",
            },
            "npc_ilvane_vesper": {
                "O que é Ysmerel?": "O reino do primeiro orvalho. Quando o relógio de vocês parou, a nossa manhã parou junto, na metade do caminho. De um lado, dia. Do outro, noite. Cem anos assim.",
                "Por que as máquinas seguem você?": "Elas procuram o que ainda brilha. E não são as únicas atrás de mim.",
            },
            "npc_archkeeper_tamiel": {
                "O que é este arco?": "Uma porta que cresceu. Ninguém construiu, só se pediu licença. Ela abre para quem as raízes conhecem.",
                "Há quanto tempo você espera?": "Cem anos e uma tarde. A tarde foi a pior parte.",
            },
            "npc_oriel": {
                "Quem são os Semluz?": "Gente nossa. Cada elfo nasce com uma luz no peito. A de quem ficou na noite se apagou de frio. Eles não têm culpa. Têm medo, e medo com espada na mão é perigoso.",
                "Quem é Naevra?": "A rainha. A minha irmã. Desceu com uma lanterna para buscar os que ficaram e resolveu que era mais fácil acostumar todo mundo com o escuro.",
                "Sobre este lugar": "Altacopa nasceu em volta da Árvore-Coroa. As casas crescem devagar. A minha ainda está fazendo a cozinha.",
            },
            "npc_ilvane_home": {
                "O que faz uma emissária?": "Anda muito, fala pouco e finge que conhece o caminho.",
                "Sobre este lugar": "Aquela escada tem cem degraus, um para cada inverno. Está na hora de parar de construir escada.",
            },
            "npc_smith_ferune": {
                "Como se forja uma folha?": "Escolhe-se uma que já queria cair. Dá-se orvalho, dá-se nome, e ela decide se vira faca ou se vira chá.",
            },
            "npc_perfumer_mirsa": {
                "Sobre este lugar": "A Rua das Pétalas é varrida ao contrário: a gente põe as pétalas no chão de manhã e tira à noite. Quando havia noite, digo.",
            },
            "npc_rootkeeper_eloen": {
                "Sobre este lugar": "As raízes da Coroa passam por baixo de cada casa. Se alguém ri no jardim, a gente sente aqui, no pé.",
            },
            "npc_moonweaver_savra": {
                "Como consigo gotas?": "O orvalho antigo ficou preso em quem ficou na noite. Os Semluz, os bichos do bosque e o povo do castelo sempre levam um pouco. As missões daqui pagam com ele também.",
            },
            "npc_archivist_ondriel": {
                "O que aconteceu com o castelo?": "Ithravel ficava em cima da linha exata entre a manhã e a noite. Meio castelo dormia, meio castelo acordava. Um dia a rainha fechou as janelas do lado claro, e o resto caiu por dentro.",
                "Sobre este lugar": "O Arquivo Vivo não tem índice. Você pensa na pergunta e espera a folha cair. Às vezes cai a errada, e era a certa.",
            },
            "npc_bard_lirio": {
                "O que se canta por aqui?": "Canção de colher, canção de costurar, canção de pedir desculpa. A mais pedida é a de pedir desculpa.",
                "O que há para fazer na cidade?": "A harpa fica bem aqui, a roda de dança ali, e o chá é na esquina das pétalas. Fora do portão tem os Jardins, o Terraço, o Prado e o Lago. Experimente tudo, preciso de versos.",
            },
            "npc_child_pim": {
                "O que há para fazer na cidade?": "Tem a harpa! Tem a roda! Tem chá, mas chá é chato. No Prado tem cervo que come maçã, e no Lago você solta uma lanterna e ela vai emboraaa.",
            },
            "npc_wellkeeper_nive": {
                "O que é o Poço da Lua?": "Cada um vê uma coisa diferente lá embaixo. Eu vejo a minha mãe penteando o cabelo. Olhe uma vez. Se não gostar, a água esquece.",
            },
            "npc_clockmaker_tamsin": {
                "Por que chamam você de herege?": "Porque o tempo parou por culpa de um relógio e eu fiz outro. De madeira! Com orvalho no lugar da mola! Ele nem manda em ninguém!",
                "Sobre este lugar": "O Terraço dos Artesãos: vidreiros, entalhadores, eu. Os vidreiros não me convidam para o almoço. Ainda.",
            },
            "npc_marksman_calis": {
                "Como funciona o Campo de Tiro?": "Encoste na corda e a rodada começa. Os alvos acendem um por vez: acerte o que estiver aceso com o golpe comum ou com uma skill. Seis acertos no tempo e você ganhou.",
                "Sobre este lugar": "Este chão é plano porque eu mandei. Tudo o mais em Ysmerel tem curva.",
            },
            "npc_stagkeeper_thandor": {
                "Quem é Othrael?": "O maior de todos. Puxava a primeira manhã do ano. Agora puxa a noite, e não sabe. Fica na Clareira Oca.",
                "Sobre este lugar": "O Prado é deles. Eu só conserto a cerca, e a cerca é só para as crianças terem onde sentar.",
            },
            "npc_captain_seren": {
                "Como estão as coisas lá embaixo?": "A oeste, o Acampamento sem Estrelas. A leste, o Bosque de Breu e o charco. Mais ao fundo, a oeste, o castelo. Tudo quer apagar esta lanterna. Ninguém conseguiu.",
                "Sobre este lugar": "A raiz que atravessa o posto é da Árvore-Coroa. Veio até aqui sozinha, por baixo do rio. Por isso a gente não recua.",
            },
            "npc_healer_bruma": {
                "O que acontece com quem perde a luz?": "Primeiro, frio. Depois, os olhos clareiam. Depois a pessoa para de falar do futuro. Se ela ainda faz planos para amanhã, dá tempo.",
            },
            "npc_exile_corvane": {
                "Por que você saiu do castelo?": "Mandaram apagar a janela do berçário. Eu tinha a chave na mão. Fechei a porta, sentei no chão e pensei: que tipo de gente fecha a janela de um berçário?",
                "O que são os selos?": "Três nós de noite, um em cada ala. A rainha amarrou, eu segurei a ponta da corda. Quebre nos lugares certos e a porta do salão se abre.",
            },
            "npc_mirror_maelis": {
                "Como quebro os selos?": "Na Torre das Luas, gire os espelhos até o raio chegar ao selo. No Jardim sem Luz, não fique parado no escuro: vá de lampião em lampião. Na Galeria, pare quando elas estiverem perto e corra quando estiverem longe.",
                "Quem vive neste castelo?": "Cavaleiros que esqueceram a quem serviam. Damas que copiam rostos. O Morvane, que tem a chave de tudo e não abre nada. E ela.",
                "Como você foi parar aí?": "Eu era a bibliotecária. Olhei para o espelho errado na hora errada. Aqui dentro é silencioso. Dá para pensar.",
            },
            "npc_page_orin": {
                "Sobre este lugar": "A Barbacã é o único canto em que a noite não entra direito. Acho que é porque eu deixo a vela acesa. É só uma, mas é boa.",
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
                    "later_greetings": [{"quest": quest, "text": text} for quest, text in later_greetings.get(npc["id"], [])],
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
                {"id": "vesper_resistance", "name": "Resistência de Vésper", "theme": "Refugiados da Valen de amanhã, que contam o tempo com velas"},
                {"id": "ownerless_clock", "name": "O Relógio sem Dono", "theme": "Meridiano e os seus três Ponteiros: ferro negro que quer parar todas as horas"},
                {"id": "ysmerel_court", "name": "Corte do Orvalho", "theme": "Elfos de Altacopa, que guardam a metade do reino onde é sempre manhã"},
                {"id": "sunless", "name": "Os Semluz", "theme": "Elfos sombrios que perderam a luz do peito quando a noite parou sobre eles, liderados por Naevra"},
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
