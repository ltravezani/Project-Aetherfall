"""Agente de Vida nas Vilas: moradores com rotina e falas, crianças, bichos e aves (scripts/world/village_life.gd)."""

from __future__ import annotations

from typing import Any

from .base import AgentContext, AgentResult, BaseAgent


# Cada parada é (x, z, o que faz, segundos). O jogo acha o caminho a pé entre elas.
# Atos: idle, talk, work, pick, kneel, hammer, sit, train, shoot, warm, run.
VILLAGERS: dict[str, list[dict[str, Any]]] = {
    "valen_bastion": [
        {"name": "Marta", "job": "feirante", "look": "f1", "tool": "",
         "stops": [(-13, 17, "pick", 9), (-19, 19, "talk", 8), (-9, 13, "idle", 5), (5, 17, "talk", 9)],
         "lines": ["Maçã do pomar, só hoje! Antes que os slimes comam o resto.", "Lyra jura que o tempero dela vem da Cidadela. Eu duvido.", "Se vir o meu gato, diga que o jantar esfriou."]},
        {"name": "Osvin", "job": "acendedor de lampiões", "look": "m1", "tool": "lantern",
         "stops": [(4, 9, "idle", 5), (13, -4, "idle", 5), (-4, -13, "idle", 5), (-15, 4, "idle", 5), (-9, 13, "idle", 4)],
         "lines": ["Trinta e dois lampiões. Apago um e a neblina já fica atrevida.", "O gás anda fraco. São os cristais, dizem.", "De noite eu conto os guardas. Ontem faltou um."]},
        {"name": "Berta", "job": "ajudante da forja", "look": "f2", "tool": "hammer",
         "stops": [(22, -23, "hammer", 14), (27, -22, "work", 8), (31, -10, "pick", 7), (18, -24, "work", 9)],
         "lines": ["Garin diz que +10 é questão de fé. Eu digo que é de carvão.", "Não encoste no cano. Esse é o quente. O outro também.", "Se a arma quebrar, eu não estava aqui."]},
        {"name": "Tobias", "job": "carregador", "look": "m2", "tool": "cart",
         "stops": [(-23, 11, "pick", 8), (-3, 17, "idle", 5), (18, 6, "work", 8), (31, -9, "pick", 8), (14, -2, "idle", 4)],
         "lines": ["Bram pesa tudo duas vezes. Até o meu almoço.", "A roda range porque quer companhia.", "Ferro para lá, maçã para cá. Um dia eu troco e vemos."]},
        {"name": "Ilda", "job": "jardineira", "look": "f3", "tool": "",
         "stops": [(-19, -15, "kneel", 12), (-25, -21, "kneel", 10), (-15, -19, "pick", 8), (-22, -11, "idle", 6)],
         "lines": ["Mirelle rega as flores com o que sobra dos frascos. Elas brilham, coitadas.", "Esta fonte já curou febre. Hoje cura só a sede.", "Pise na trilha, por favor. As raízes mordem."]},
        {"name": "Anselmo", "job": "relojoeiro aposentado", "look": "m3", "tool": "",
         "stops": [(-6, 8, "sit", 40), (3, -5, "talk", 9), (-4, -8, "sit", 30)],
         "lines": ["O obelisco atrasa quatro segundos por dia. Ninguém me escuta.", "No meu tempo Ignis era só história para criança dormir.", "Engrenagem boa não faz barulho. Gente também."]},
        {"name": "Pipa", "job": "criança", "look": "k1", "tool": "",
         "stops": [(3, 6, "run", 0), (-4, 5, "run", 0), (-7, -4, "run", 2), (1, -7, "run", 0), (8, -3, "run", 0), (9, 5, "run", 3)],
         "lines": ["Pega! Pega! Não valeu, você tem asa!", "Quando eu crescer vou ter um canhão a vapor!", "O Nico tem medo de galinha."]},
        {"name": "Nico", "job": "criança", "look": "k2", "tool": "", "follows": "Pipa", "stops": [],
         "lines": ["Espera, Pipa! Minha bota soltou!", "Eu não tenho medo de galinha. Elas é que correm.", "O capitão disse que eu já posso segurar uma espada. De pau."]},
        {"name": "Rosalva", "job": "estalajadeira", "look": "f4", "tool": "",
         "stops": [(5, 24, "idle", 7), (9, 16, "pick", 9), (1, 21, "talk", 9), (-4, 23, "work", 8)],
         "lines": ["Sopa quente, cama sem pulga. Ou o contrário, depende do dia.", "Chegou gente de Sylvara ontem. Pagaram com folhas.", "Quem vai à Cripta paga adiantado."]},
        {"name": "Valter", "job": "tratador", "look": "m4", "tool": "",
         "stops": [(41, 19, "work", 10), (47, 17, "pick", 9), (46, 23, "idle", 6), (38, 20, "talk", 8)],
         "lines": ["Cavalo de latão não come, mas morde o balde. Vai entender.", "Toren dá corda neles de manhã. Eu só converso.", "As galinhas mandam aqui. Eu obedeço."]},
        {"name": "Irina", "job": "recruta", "look": "g1", "tool": "sword",
         "stops": [(56, -33, "train", 14), (60, -36, "idle", 5), (62, -33, "train", 12)],
         "lines": ["O boneco está ganhando. Por enquanto.", "Kael mandou mil golpes. Estou no duzentos, eu acho.", "Pé esquerdo, giro, corte. Pé esquerdo..."]},
        {"name": "Duarte", "job": "recruta", "look": "g2", "tool": "sword",
         "stops": [(59, -47, "train", 13), (56, -44, "talk", 7), (63, -47, "train", 13)],
         "lines": ["Ouviu? Goblins na estrada do norte outra vez.", "Minha espada tem nome. Não riam: é Neblina.", "Um dia guardo o Portão Norte. Hoje guardo este boneco."]},
    ],
    "sylvara_canopy": [
        {"name": "Aylin", "job": "arqueira", "look": "r1", "tool": "bow",
         "stops": [(20, 131, "shoot", 14), (15, 137, "idle", 5), (24, 130, "shoot", 13)],
         "lines": ["Solte o ar, depois a flecha. Nunca os dois juntos.", "As teias rubras chegam mais perto a cada lua.", "O vento daqui fala. Hoje ele está de mau humor."]},
        {"name": "Theron", "job": "batedor", "look": "r2", "tool": "bow",
         "stops": [(11, 143, "warm", 14), (3, 137, "work", 8), (8, 128, "idle", 7), (17, 143, "talk", 8)],
         "lines": ["Se a trilha brilhar, siga. Se cantar, volte.", "Dario ainda não mandou notícia do norte.", "Durma perto do fogo. As raízes andam."]},
        {"name": "Mirna", "job": "cozinheira do acampamento", "look": "f5", "tool": "",
         "stops": [(17, 145, "work", 13), (18, 139, "pick", 9), (4, 142, "pick", 8)],
         "lines": ["Cogumelo azul no caldo, nunca o vermelho. Nunca.", "Coma antes de caçar. Depois pode não dar.", "Sylph come em pé. Diz que é disciplina."]},
        {"name": "Bento", "job": "aprendiz de botânica", "look": "m5", "tool": "",
         "stops": [(-46, 20, "kneel", 12), (-36, 21, "kneel", 10), (-48, 21, "pick", 8)],
         "lines": ["Finn pediu sete folhas iguais. Não existem duas!", "A Árvore-Mãe pulsa. Encoste o ouvido.", "Anotei tudo. Só não sei onde pus o caderno."]},
        {"name": "Selma", "job": "aprendiz da forja", "look": "f2", "tool": "hammer",
         "stops": [(61, -21, "hammer", 13), (57, -20, "work", 9), (56, -28, "idle", 6)],
         "lines": ["Lirael forja à luz das lanternas. Eu só acho o martelo pelo som.", "A ponte aguenta. Já a pessoa, depende."]},
    ],
    "frostspire_citadel": [
        {"name": "Sargento Hald", "job": "sentinela", "look": "g3", "tool": "sword",
         "stops": [(-7, 98, "idle", 7), (-18, 102, "idle", 7), (-8, 113, "warm", 13)],
         "lines": ["Dedos, conte todos antes de dormir.", "Os lanceiros já foram dos nossos. Mire rápido, sem pena.", "A muralha segura o gelo. Nós seguramos a muralha."]},
        {"name": "Eira", "job": "sentinela", "look": "g4", "tool": "sword",
         "stops": [(7, 99, "idle", 7), (18, 103, "idle", 7), (10, 122, "warm", 12), (3, 110, "talk", 7)],
         "lines": ["Valerie não dorme. Então nós também não.", "Se o braseiro apagar, corra. Depois pergunte.", "Ouvi o lago estalar de novo."]},
        {"name": "Oto", "job": "foguista", "look": "m2", "tool": "cart",
         "stops": [(14, 117, "pick", 8), (24, 110, "work", 8), (5, 121, "idle", 5), (-12, 116, "pick", 7)],
         "lines": ["Carvão, carvão e mais carvão. O inverno come mais que a tropa.", "Borin diz que o meu carvão é úmido. A barba dele é que é."]},
        {"name": "Greta", "job": "ajudante da forja", "look": "f4", "tool": "hammer",
         "stops": [(29, 107, "hammer", 13), (26, 111, "work", 8), (22, 108, "warm", 9)],
         "lines": ["Aqui o metal esfria antes de eu bater duas vezes.", "Cristal de gelo na lâmina: bonito e teimoso."]},
        {"name": "Irmão Luca", "job": "zelador da catedral", "look": "m3", "tool": "lantern",
         "stops": [(-30, 46, "idle", 9), (-23, 48, "work", 9), (-38, 42, "idle", 8)],
         "lines": ["Os cristais cantam ao amanhecer. Fique, se puder.", "Sora mede a luz. Eu só a agradeço."]},
    ],
    "tomorrow_ruins": [
        {"name": "Joana", "job": "refugiada", "look": "f1", "tool": "",
         "stops": [(26, 232, "pick", 9), (12, 222, "talk", 8), (22, 214, "idle", 6), (34, 220, "talk", 8)],
         "lines": ["Saí de casa com uma vela e um gato. A vela acabou.", "Quanto tempo faz? Aqui a gente não pergunta isso.", "Se passar pelo Jardim, não encoste nas flores. Elas encostam de volta."]},
        {"name": "Dito", "job": "aprendiz da forja", "look": "m2", "tool": "hammer",
         "stops": [(33, 181, "hammer", 14), (39, 190, "work", 9), (28, 190, "pick", 7)],
         "lines": ["Portão, panela, espada. A Brasa derrete tudo e pede desculpa antes.", "Isto aqui era trilho de trem. O que é trem?", "O martelo dela tem duas brasas no cabo. O meu tem fita."]},
        {"name": "Cabo Ravel", "job": "resistência", "look": "g1", "tool": "sword",
         "stops": [(-5, 150, "idle", 8), (5, 147, "idle", 8), (-12, 158, "warm", 10)],
         "lines": ["Portão Norte. Caiu duas vezes, levantamos duas.", "Se ouvir tique-taque e não for relógio, corra.", "O Sineiro é pontual. É a única coisa boa dele."]},
        {"name": "Soldado Neri", "job": "resistência", "look": "g4", "tool": "sword",
         "stops": [(-56, 205, "idle", 8), (-50, 214, "warm", 9), (-54, 196, "idle", 8)],
         "lines": ["Daqui dá para ver o clarão da Fundição. De noite parece festa.", "O Baltazar volta quando quer. Um dia não volta.", "Ferro negro não sangra. Eu já me acostumei."]},
        {"name": "Soldada Alba", "job": "resistência", "look": "g2", "tool": "sword",
         "stops": [(56, 205, "idle", 8), (50, 197, "warm", 9), (53, 214, "idle", 8)],
         "lines": ["O Jardim brilha bonito, não é? É assim que ele pega a gente.", "Treino com a esquerda agora. A direita ficou lá.", "Quem veio de antes come primeiro. Ordem da Vera."]},
        {"name": "Tia Zuleide", "job": "cozinheira", "look": "f5", "tool": "",
         "stops": [(-17, 214, "work", 13), (-22, 206, "pick", 8), (-13, 221, "talk", 8)],
         "lines": ["Sopa de raiz. De raiz de verdade, das que a Olívia deixou.", "Uma vela, uma panela. Passou da vela, queimou.", "Coma. Ninguém salva Valen de barriga vazia."]},
        {"name": "Seu Olavo", "job": "acendedor de velas", "look": "m3", "tool": "lantern",
         "stops": [(6, 196, "idle", 6), (12, 206, "idle", 6), (-4, 217, "idle", 6), (-13, 204, "idle", 6)],
         "lines": ["Quarenta velas na praça. Cada uma é um turno.", "O meu avô acendia lampião a gás. Trinta e dois, dizia ele.", "Se todas apagarem juntas, segure a mão de alguém."]},
        {"name": "Tico", "job": "criança", "look": "k2", "tool": "",
         "stops": [(-14, 194, "run", 0), (-6, 189, "run", 0), (6, 189, "run", 2), (14, 198, "run", 0), (3, 219, "run", 3)],
         "lines": ["A Nina disse que sabe contar até cem. Eu sei até onze!", "Eu vi um batedor voando! Joguei uma pedra. Errei.", "Quando eu crescer vou ser atirador do farol."]},
        {"name": "Lia", "job": "criança", "look": "k1", "tool": "", "follows": "Tico", "stops": [],
         "lines": ["O Tico corre porque tem medo. Eu corro porque é legal.", "A Sete me deu um parafuso. É o meu melhor parafuso."]},
        {"name": "Bruna", "job": "atiradora do farol", "look": "r1", "tool": "bow",
         "stops": [(16, 160, "shoot", 13), (13, 152, "idle", 6), (20, 164, "warm", 9)],
         "lines": ["Miro no olho de vidro. Se piscar, errei.", "A Íris acende, a gente segura. Simples de dizer.", "Na Hora Morta só um de nós vai. Tiramos na sorte."]},
    ],
    # "needs_quest": o morador só aparece depois dessa missão. "until_quest": some depois dela.
    "ysmerel_realm": [
        {"name": "Aurin", "job": "varredor de pétalas", "look": "e2", "tool": "",
         "stops": [(-9, -112, "work", 9), (4, -124, "idle", 5), (-12, -140, "work", 9), (8, -146, "talk", 8)],
         "lines": ["De manhã eu espalho, à noite eu recolho. Só que a noite não vem. Estou acumulando.", "Bonito, não é? Amanhã faço em espiral.", "Pode pisar. É para isso que serve."]},
        {"name": "Selene", "job": "florista", "look": "e1", "tool": "",
         "stops": [(-25, -152, "pick", 9), (-31, -158, "kneel", 11), (-18, -146, "talk", 8), (-10, -152, "idle", 5)],
         "lines": ["Esta abre só quando alguém mente. Ande, diga que gostou da minha saia.", "Lírio compra rosa todo dia e não diz para quem.", "Flor de baixo do rio não tem cheiro. Trouxe uma e estou tentando ensinar."]},
        {"name": "Corin", "job": "padeiro", "look": "e4", "tool": "",
         "stops": [(27, -146, "work", 12), (22, -154, "pick", 7), (12, -150, "talk", 8), (30, -140, "idle", 5)],
         "lines": ["Pão de nozes, pão de mel, pão de saudade. O de saudade é só sal demais.", "Faço doze a mais e deixo na ponte. De manhã não tem nenhum. Ninguém comenta.", "Você tem cara de quem come em pé. Sente-se!"]},
        {"name": "Mestra Elowen", "job": "regente do coro", "look": "e5", "tool": "",
         "stops": [(-14, -180, "talk", 11), (-6, -186, "idle", 6), (-20, -186, "talk", 10)],
         "lines": ["Falta uma voz grave. A que tínhamos ficou do outro lado.", "Mais baixo no segundo verso. Mais baixo! Isso é um grito educado.", "A harpa toca sozinha com vento de leste. Finge que é ensaio."]},
        {"name": "Fenn", "job": "cantor do coro", "look": "e6", "tool": "",
         "stops": [(-17, -184, "talk", 12), (-23, -178, "idle", 5), (-11, -174, "sit", 20)],
         "lines": ["Lá, lá... não, espere. Lá. Agora foi.", "A Mestra diz que canto como um ganso. Um ganso afinado!", "Quer entrar para o coro? Sabe respirar? Já é meio caminho."]},
        {"name": "Nima", "job": "dançarina", "look": "e3", "tool": "",
         "stops": [(20, -164, "dance", 26), (24, -156, "dance", 26), (15, -160, "talk", 7)],
         "lines": ["Dois para lá, um para cá, e se errar é passo novo.", "Quem veio de fora dança com o joelho duro. É a armadura, eu sei.", "Aqui a festa não acaba porque ninguém sabe que horas são."]},
        {"name": "Joran", "job": "dançarino", "look": "e8", "tool": "",
         "stops": [(25, -163, "dance", 24), (19, -157, "dance", 24), (28, -168, "idle", 6)],
         "lines": ["A Nima conduz. A Nima sempre conduz.", "Já gastei quatro pares de sapato neste círculo. O quinto está no pé.", "Entre na roda! O pior que pode acontecer é ser divertido."]},
        {"name": "Guarda Iselle", "job": "guarda da ponte", "look": "eg1", "tool": "sword",
         "stops": [(-7, -62, "idle", 10), (-6, -30, "idle", 10), (-8, -84, "idle", 8)],
         "lines": ["Da ponte para baixo é noite. Se for descer, leve casaco.", "Às vezes alguém fica parado na outra ponta, olhando. Eu aceno. Um dia acenaram de volta.", "As lanternas da ponte são trocadas de hora em hora. De hora em hora! Que luxo."]},
        {"name": "Guarda Merric", "job": "guarda do portão", "look": "eg2", "tool": "sword",
         "stops": [(7, -86, "idle", 10), (9, -96, "talk", 8), (7, -64, "idle", 9)],
         "lines": ["Portão aberto. É o costume. A guarda está aqui para dar bom-dia.", "O meu irmão ficou lá embaixo. Usa o mesmo elmo que eu.", "Se vir um rapaz com a orelha esquerda cortada, não bata com muita força."]},
        {"name": "Vovó Ilse", "job": "contadora de histórias", "look": "e7", "tool": "",
         "stops": [(-6, -152, "sit", 40), (4, -184, "sit", 34), (-4, -190, "talk", 9)],
         "lines": ["Quando eu era menina, anoitecia todo dia. Ninguém acredita.", "Tenho trezentos e doze anos e ainda perco os óculos.", "A Naevra trançava o meu cabelo. Mãos leves, aquela menina."]},
        {"name": "Tilo", "job": "criança", "look": "ek1", "tool": "",
         "stops": [(-8, -148, "run", 0), (8, -146, "run", 0), (13, -170, "run", 1), (4, -186, "run", 0), (-13, -172, "run", 3)],
         "lines": ["Eu sou você e a Bia é o relógio malvado! Morre, relógio!", "No teatro eu ganho sempre. Na vida real também!", "O Pim disse que viu você primeiro. Mentira, fui eu."]},
        {"name": "Bia", "job": "criança", "look": "ek2", "tool": "", "follows": "Tilo", "stops": [],
         "lines": ["Tique, taque, tique, taque! Eu sou o relógio. Por que eu sempre sou o relógio?", "Amanhã eu sou a heroína. Já está combinado."]},
        {"name": "Haldan", "job": "vidreiro", "look": "e4", "tool": "hammer",
         "stops": [(144, -170, "hammer", 13), (150, -162, "work", 9), (140, -152, "talk", 7)],
         "lines": ["Lanterna boa pesa menos acesa do que apagada.", "A Tamsin? Boa menina. Barulhenta. O relógio dela é bonito, mas não conte.", "Sopro o vidro e penso em alguém. Fica mais redondo."]},
        {"name": "Yara", "job": "entalhadora", "look": "e3", "tool": "",
         "stops": [(163, -164, "work", 12), (156, -156, "pick", 7), (168, -156, "kneel", 9)],
         "lines": ["A madeira já é uma cadeira. Eu só tiro o que não é cadeira.", "Cheire. Cedro. Agora cheire a minha mão. Também cedro.", "A mesa da praça fui eu. A mancha de vinho foi o Lírio."]},
        {"name": "Aprendiz Rin", "job": "aprendiz de tiro", "look": "e6", "tool": "bow",
         "stops": [(160, -128, "shoot", 14), (166, -126, "shoot", 12), (156, -134, "idle", 6)],
         "lines": ["A Mestra diz: solte a corda como quem solta um passarinho. O meu passarinho bate na cerca.", "Acertei uma maçã! Eu estava mirando no alvo.", "Seis alvos em um minuto. Ela fez em vinte segundos, de costas."]},
        {"name": "Orla", "job": "jardineira", "look": "e1", "tool": "",
         "stops": [(-160, -146, "kneel", 12), (-170, -142, "kneel", 11), (-156, -160, "pick", 8), (-146, -166, "idle", 6)],
         "lines": ["Aquele canteiro é seu. Cada coisa que você faz lá embaixo, brota uma aqui.", "Orvalho se colhe com a língua. Ou com copo, se tiver visita.", "Não arranque as ervas feias. Elas estão tentando."]},
        {"name": "Pascal", "job": "tratador", "look": "e8", "tool": "cart",
         "stops": [(-138, -276, "pick", 8), (-146, -294, "work", 9), (-160, -288, "pick", 8), (-152, -270, "idle", 5)],
         "lines": ["Um cervo come quarenta maçãs por dia. Eu contei. Depois contei de novo, porque ele roubou uma.", "Se um deles encostar a testa em você, não se mexa. É elogio.", "O Thandor finge que não chora no curral."]},
        {"name": "Lua", "job": "barqueira", "look": "e5", "tool": "lantern",
         "stops": [(140, -264, "idle", 7), (134, -274, "idle", 7), (150, -258, "talk", 9), (160, -262, "idle", 6)],
         "lines": ["Escreve-se um nome na lanterna e deixa-se ir. Não precisa ser de alguém que já partiu.", "O lago leva as luzes até a queda, e a queda leva até a noite. Alguém lá embaixo vê.", "Hoje soltaram trinta. Ontem, vinte e oito."]},
        {"name": "Sentinela Bryn", "job": "guarda do posto", "look": "eg3", "tool": "bow",
         "stops": [(-14, 162, "shoot", 12), (-6, 168, "idle", 9), (-18, 154, "warm", 10)],
         "lines": ["Conto as fogueiras deles toda noite. Bom, é sempre noite. Conto sempre.", "Ontem deixaram um cesto de cogumelos na cerca. Sem bilhete.", "A Capitã ronca. Não fui eu que disse."]},
        {"name": "Sentinela Tarek", "job": "guarda do posto", "look": "eg2", "tool": "sword",
         "stops": [(13, 164, "idle", 9), (18, 152, "warm", 10), (6, 170, "idle", 9)],
         "lines": ["Do lado de lá o nome é outro. Aqui, a gente chama de escuro mesmo.", "Quando a luz do peito treme, a gente canta. Não importa o quê.", "Se ouvir uma mulher cantando no acampamento, tape os ouvidos e siga em frente."]},
        # Os três que saíram das gaiolas de Ithravel.
        {"name": "Isaura", "job": "resgatada de Ithravel", "look": "e7", "tool": "", "needs_quest": "q_side_17_open_cages",
         "stops": [(-16, -196, "sit", 40), (-10, -190, "talk", 9), (-22, -194, "idle", 7)],
         "lines": ["Ainda acordo procurando a grade. Aí sinto o cheiro do pão do Corin.", "Obrigada. Digo isso toda vez que passar, vá se acostumando."]},
        {"name": "Davin", "job": "resgatado de Ithravel", "look": "e2", "tool": "", "needs_quest": "q_side_17_open_cages",
         "stops": [(33, -152, "work", 11), (26, -148, "pick", 8), (20, -150, "talk", 8)],
         "lines": ["O Corin me deu um avental. Queimei doze pães e ele disse que é assim mesmo.", "Lá dentro o tempo não cheirava a nada."]},
        {"name": "Lume", "job": "criança resgatada", "look": "ek3", "tool": "", "follows": "Bia", "stops": [], "needs_quest": "q_side_17_open_cages",
         "lines": ["A raposa volta para casa no fim! A Maelis mandou dizer!", "Eu tenho uma luz pequena, olha. Apagou, mas acendeu de novo."]},
        # Semluz que atravessaram a ponte depois do amanhecer.
        {"name": "Ioren", "job": "Semluz recém-chegado", "look": "d1", "tool": "", "needs_quest": "q_main_27_dawnless_queen",
         "stops": [(-4, -104, "idle", 9), (6, -116, "talk", 9), (-8, -128, "sit", 24)],
         "lines": ["Está claro demais. Não reclame por mim, eu gosto.", "A Ilvane ainda nada mal. Eu ensinei errado.", "Acenaram para mim da ponte, um dia. Demorei para acreditar que era para mim."]},
        {"name": "Vesna", "job": "antiga Entoadora", "look": "d2", "tool": "", "needs_quest": "q_main_27_dawnless_queen",
         "stops": [(-19, -190, "talk", 12), (-12, -182, "talk", 10), (-24, -184, "sit", 20)],
         "lines": ["A Mestra Elowen guardou o meu lugar no coro. Cem anos, e a cadeira ainda range.", "Canto baixo para ninguém se assustar. Eles pedem mais alto."]},
    ],
}

# Bichos: (tipo, x, z, quantos, até onde andam). "follows" segue um morador.
CRITTERS: dict[str, list[dict[str, Any]]] = {
    "valen_bastion": [
        {"kind": "horse", "at": (39.5, 28.5), "count": 3, "reach": 3.8},
        {"kind": "chicken", "at": (45, 16), "count": 6, "reach": 4.5},
        {"kind": "chicken", "at": (9, 21), "count": 4, "reach": 3.5},
        {"kind": "cat", "at": (-11, 17), "count": 2, "reach": 6},
        {"kind": "cat", "at": (-33, 27), "count": 1, "reach": 5},
        {"kind": "dog", "at": (4, 4), "count": 1, "reach": 3, "follows": "Pipa"},
        {"kind": "dog", "at": (24, -21), "count": 1, "reach": 5},
        {"kind": "sheep", "at": (57, 9), "count": 4, "reach": 5},
        {"kind": "crow", "at": (3, 7), "count": 7, "reach": 3.5},
        {"kind": "crow", "at": (-20, -14), "count": 5, "reach": 3},
        {"kind": "rat", "at": (-24, 9), "count": 2, "reach": 5},
    ],
    "sylvara_canopy": [
        {"kind": "deer", "at": (-34, 30), "count": 3, "reach": 8},
        {"kind": "deer", "at": (8, 112), "count": 3, "reach": 9},
        {"kind": "rabbit", "at": (-45, 12), "count": 4, "reach": 6},
        {"kind": "rabbit", "at": (12, 128), "count": 3, "reach": 6},
        {"kind": "dog", "at": (12, 141), "count": 1, "reach": 5, "follows": "Theron"},
        {"kind": "crow", "at": (62, -30), "count": 5, "reach": 3},
        {"kind": "cat", "at": (57, -24), "count": 1, "reach": 5},
    ],
    "frostspire_citadel": [
        {"kind": "wolfhound", "at": (-4, 113), "count": 2, "reach": 6, "follows": "Sargento Hald"},
        {"kind": "horse", "at": (18, 122), "count": 2, "reach": 3},
        {"kind": "crow", "at": (0, 105), "count": 6, "reach": 4},
        {"kind": "rabbit", "at": (-25, 85), "count": 3, "reach": 7},
        {"kind": "cat", "at": (27, 110), "count": 1, "reach": 4},
    ],
    "crypt_of_embers": [
        {"kind": "rat", "at": (0, 92), "count": 4, "reach": 5},
        {"kind": "rat", "at": (60, 8), "count": 3, "reach": 5},
    ],
    "tomorrow_ruins": [
        {"kind": "cat", "at": (24, 230), "count": 2, "reach": 5},
        {"kind": "dog", "at": (-4, 210), "count": 1, "reach": 4, "follows": "Tico"},
        {"kind": "crow", "at": (0, 200), "count": 6, "reach": 4},
        {"kind": "crow", "at": (-190, 98), "count": 5, "reach": 4},
        {"kind": "rat", "at": (-36, 192), "count": 4, "reach": 6},
        {"kind": "chicken", "at": (22, 222), "count": 3, "reach": 4},
        {"kind": "rat", "at": (0, 360), "count": 3, "reach": 6},
    ],
    "ysmerel_realm": [
        {"kind": "stag", "at": (-150, -288), "count": 4, "reach": 13},
        {"kind": "fawn", "at": (-158, -280), "count": 3, "reach": 9},
        {"kind": "deer", "at": (-70, -300), "count": 4, "reach": 14},
        {"kind": "deer", "at": (80, -110), "count": 3, "reach": 12},
        {"kind": "rabbit", "at": (-110, -120), "count": 5, "reach": 10},
        {"kind": "rabbit", "at": (104, -196), "count": 4, "reach": 10},
        {"kind": "cat", "at": (-30, -170), "count": 2, "reach": 6},
        {"kind": "dog", "at": (4, -150), "count": 1, "reach": 4, "follows": "Tilo"},
        {"kind": "dove", "at": (4, -168), "count": 8, "reach": 6},
        {"kind": "dove", "at": (-150, -158), "count": 5, "reach": 5},
        {"kind": "dove", "at": (152, -154), "count": 5, "reach": 5},
        {"kind": "swan", "at": (152, -292), "count": 4, "reach": 11},
        {"kind": "crow", "at": (-6, 286), "count": 5, "reach": 5},
        {"kind": "crow", "at": (-262, 104), "count": 4, "reach": 4},
        {"kind": "rat", "at": (-196, 206), "count": 4, "reach": 8},
    ],
    "ithravel_castle": [
        {"kind": "rat", "at": (0, 120), "count": 3, "reach": 4},
        {"kind": "crow", "at": (0, 52), "count": 5, "reach": 6},
        {"kind": "dove", "at": (4, 126), "count": 2, "reach": 3},
    ],
    "lost_tower": [
        {"kind": "crow", "at": (0, 96), "count": 4, "reach": 5},
        {"kind": "rat", "at": (-70, -8), "count": 3, "reach": 5},
    ],
}


class VillageLifeAgent(BaseAgent):
    agent_id = "village_life_agent"
    display_name = "Agente de Vida nas Vilas"
    strategy_domain = "villagers_animals_and_routines"
    depends_on = ("map_agent", "narrative_lore_agent")

    def run(self, context: AgentContext) -> AgentResult:
        data: dict[str, Any] = {}
        warnings: list[str] = []
        for game_map in context.get("maps", []):
            map_id = game_map["id"]
            villagers = [
                {**person, "stops": [{"at": [x, z], "act": act, "seconds": seconds} for x, z, act, seconds in person["stops"]]}
                for person in VILLAGERS.get(map_id, [])
            ]
            critters = [{**group, "at": list(group["at"])} for group in CRITTERS.get(map_id, [])]
            if not critters:
                warnings.append(f"Mapa sem bichos: {map_id}")
            data[map_id] = {"villagers": villagers, "critters": critters}
        context.register("village_life", data)
        path = self.save_json(context, "village_life.json", data)
        people = sum(len(v["villagers"]) for v in data.values())
        animals = sum(group["count"] for v in data.values() for group in v["critters"])
        return AgentResult(
            agent_id=self.agent_id,
            output_key="village_life",
            data=data,
            files_written=[path],
            summary=f"{people} moradores com rotina e falas e {animals} bichos em {len(data)} mapas.",
            warnings=warnings,
        )
