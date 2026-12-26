# Aetherfall: Crônicas de Valen (Projeto de Faculdade)

Protótipo de **MMORPG inicialmente offline (ARPG 3D)** inspirado em **MU Online** e **Torchlight**, desenvolvido para **Godot 4.3+** com direção de arte **Semi-Anime Stylized Fantasy** (inspirado em *Aura Kingdom*, porém mais contido e limpo).

## O que não está neste repositório

Dois itens usados no jogo não podem ser oferecidos para download avulso, então ficaram de fora:

- **Modelos Puglin e Imp**, do *Bestiary - Dungeon Monsters Kit*, de Quaternius (licença QAL). Aqui, o Goblin Saqueador e o Cultista das Cinzas usam modelos CC0 do mesmo autor no lugar.
- **Fonte Steamwreck**, de Pixel Sagas. Aqui, os textos usam uma fonte do seu sistema.

O projeto abre e roda assim, só com a aparência desses dois monstros e das letras diferente. As imagens de `docs/` e `reports/` mostram a versão completa. As origens e as licenças de todos os assets estão em [godot_project/assets/CREDITOS.md](godot_project/assets/CREDITOS.md).

Para abrir: instale o Godot 4.7 ou mais novo, importe `godot_project/project.godot` e espere a primeira importação terminar. Os executáveis de `build/` não fazem parte do repositório.

## Estrutura do Projeto

```text
projeto-mmorpg-godot/
├── agents/                      # Código inicial dos 10 agentes estratégicos + orquestrador
│   ├── base.py                  # Classe base BaseAgent, AgentContext, AgentResult
│   ├── orchestrator.py          # Resolve dependências e executa o pipeline
│   ├── map_agent.py             # 1) Criação de Mapas e Regra Anti-Vazio
│   ├── quest_agent.py           # 2) Criação de Missões encadeadas
│   ├── character_gear_agent.py  # 3) Personagens, Classes, Itens, Asas e Pet
│   ├── qa_test_agent.py         # 4) Análise e Testes Automatizados (QA)
│   ├── narrative_lore_agent.py  # 5) Extra: Narrativa, Facções e Diálogos
│   ├── combat_skill_agent.py    # 6) Extra: Combate, Skills e Chefes
│   ├── economy_balance_agent.py # 7) Extra: Curva de XP, Drops e Refino +0 a +15
│   ├── art_audio_agent.py       # 8) Extra: Direção de Arte, Paletas e Fontes de Assets
│   ├── progression_agent.py    # 9) Extra: Atributos, Níveis de Skill, Maestrias e Títulos
│   ├── village_life_agent.py   # 10) Extra: Moradores, Rotinas, Falas e Animais
│   └── prompts/                 # Prompts prontos para usar em agentes de IA
├── scripts/
│   └── iniciar_projeto.sh       # Script bootstrap (executa pipeline + QA)
├── docs/
│   ├── GUIA_MESTRE.md           # Passo a passo completo do projeto
│   ├── ASSETS_E_DIRECAO_DE_ARTE.md
│   ├── ARQUITETURA_AGENTES.md
│   ├── PESQUISA_PROGRESSAO.md   # Ideias de 10 jogos do gênero e o que virou regra aqui
│   └── ROADMAP_FACULDADE.md
├── godot_project/               # Esqueleto pronto para abrir no Godot 4.3+
│   ├── project.godot
│   ├── data/                    # JSONs gerados automaticamente pelos agentes
│   ├── scripts/core/game_database.gd
│   ├── scripts/systems/upgrade_system.gd
│   └── assets/shaders/semi_anime_toon.gdshader
└── reports/
    └── RELATORIO_PIPELINE.md    # Gerado a cada execução do orquestrador
```

## O Jogo

- 5 mapas ligados por portais: Bastião de Valen, Cripta das Brasas, Bosque de Sylvara, Cidadela de Gelo Eterno e Torre Perdida (a porta dela abre com a última missão da Cidadela).
- 2 chefes de três fases: Ignis, na Cripta, e Hiberna, na Torre Perdida.
- 4 classes, escolhidas em "Novo personagem", cada uma com 3 skills, armas e asas próprias.
- Teclas: WASD ou botão direito para andar, clique para atacar, 1 a 6 para o que estiver na barra (skills e poção), Espaço para o dash, E para interagir, I para o inventário, K para as habilidades e os níveis delas, C para atributos, maestrias, títulos e juramento, Enter para o chat, Q para as missões, M para o mapa, X para a montaria, T para voltar à cidade mais próxima, Esc para o menu e Alt+1, Alt+2... para ir sozinho até a missão.
- As skills miram sozinhas no monstro mais próximo, marcado no chão com um aro de latão; se ele estiver longe, o herói anda até ele e então usa a skill. Para mirar com o mouse, desligue em Esc, Jogo, "Skills miram no mais próximo".
- Mapa (M) e minimapa: foto aérea de cada lugar com ícones para vendedores, missões, baú e chefe. Depois de mudar um cenário, tire as fotos de novo com `godot --path godot_project res://tools/gerar_mapas.tscn` (precisa de tela; acrescente `-- <mapa>` para um só).
- Itens e skills são arrastados com o mouse: entre a mochila, o herói e o baú (Valen, Sylvara e Cidadela), e das Habilidades para a barra.
- Até 4 personagens, cada um com o próprio arquivo de partida. O menu do Esc salva, troca de personagem e ajusta gráficos, sons e tela.
- Cada mapa tem ruínas, máquinas e baús escondidos pelos cantos, e clima próprio: chuva com raios, névoa, nevasca, cinzas e tremores. O clima pode ser desligado em Esc, Jogo.
- A armadura equipada aparece no herói, e o metal brilha conforme o refino.
- Equipamento: 12 lugares (elmo, armadura, luvas, calças, botas, arma, dois anéis, brincos, colar, asas e pet), 88 itens, 8 conjuntos com bônus e 12 itens únicos, que mudam o jeito de usar uma skill.
- Efeitos: cada uma das 12 skills tem marcas, rastros e impacto próprios.
- Monstros de elite com poderes, eventos em três lugares do mapa (Torre de Vigia, Anfiteatro e Caravana) e a Cripta repetível, em que cada visita traz um efeito bom e um ruim.
- Ossomante da Fundição, na Câmara do Arsenal da Cripta: atira de longe e levanta até dois esqueletos, que desmoronam quando ele cai. Pilhas de caixas com frascos, nas masmorras, quase sempre rendem uma poção.
- Coleção de aparências e três montarias: duas à venda com o Toren, no estábulo de Valen, e uma que só Hiberna entrega. A tecla X, ou o cavalo da barra, monta e desce.
- Retorno à cidade mais próxima (tecla T ou a casa da barra): três segundos parado, e o herói aparece na praça.
- Poções: quatro frascos no cinto, que as vilas enchem de graça, e até 20 ao todo com as compradas (40 de ouro) e as recolhidas do chão.
- Venda e desmonte de vários itens de uma vez: o botão "Vários" do inventário, ou Ctrl+clique nos itens. Na loja da Lyra, a mochila já abre assim.
- Ícones dos itens: fotos dos modelos do próprio jogo. Depois de criar ou mudar um item, rode `godot --path godot_project res://tools/gerar_icones.tscn -- <id do item>`.
- Para jogar pelo código: `godot --path godot_project`. Executáveis prontos ficam em `build/`.
- Evolução: 3 pontos de atributo por nível, 1 ponto de skill e 1 de maestria a cada 2 níveis, marcos no nível 5 de cada skill, bestiário, 20 títulos e contratos de caça com o Capitão Kael.
- Interface: cresce com a janela; o tamanho fica em Esc > Tela.
- Vilas: moradores com rotina e falas (E para cumprimentar), crianças e animais, definidos em `agents/village_life_agent.py`.
- Fonte Steamwreck, de Pixel Sagas: grátis só para uso não comercial. O arquivo não pode ser oferecido para download avulso; vender o jogo exige a licença paga.
- Testes: `godot --headless --path godot_project res://tests/test_classes.tscn` (e as outras cenas de `godot_project/tests/`).

## Como Executar Agora

```bash
chmod +x scripts/iniciar_projeto.sh
./scripts/iniciar_projeto.sh
```

Ou diretamente em Python (zero dependências externas):

```bash
python3 agents/orchestrator.py
```

Depois, consulte:
1. [docs/GUIA_MESTRE.md](docs/GUIA_MESTRE.md) — guia completo de execução e arquitetura.
2. [docs/ASSETS_E_DIRECAO_DE_ARTE.md](docs/ASSETS_E_DIRECAO_DE_ARTE.md) — lista de assets gratuitos, licenças e shader semi-anime.
3. [docs/ARQUITETURA_AGENTES.md](docs/ARQUITETURA_AGENTES.md) — como estender ou ligar LLMs nos agentes.
4. [docs/ROADMAP_FACULDADE.md](docs/ROADMAP_FACULDADE.md) — cronograma de sprints para a entrega.
