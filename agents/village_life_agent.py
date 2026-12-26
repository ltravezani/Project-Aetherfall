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
