# Guia Mestre — Como Construir Seu MMORPG Offline em Godot 4

Este guia reúne todas as orientações técnicas e de game design para transformar **Aetherfall: Crônicas de Valen** em um projeto de faculdade nota máxima.

---

## 1. Visão Geral e Escopo Inteligente

Para uma disciplina/TCC, tentar implementar um servidor MMO completo desde o Dia 1 quase sempre inviabiliza a entrega. A estratégia ideal é **Offline-First, Multiplayer-Ready**:

- **Fase Atual (Entrega da Faculdade):** ARPG single-player offline com mapas amplos interligados por portais, hub cheio de NPCs, 1 dungeon multi-andar com chefe de 3 fases, missões, inventário, pet auto-loot (estilo *Torchlight*), asas e refino `+0` a `+15` (estilo *MU Online*).
- **Arquitetura Pronta para Online Depois:**
  - Toda lógica de dano, XP, loot, quest e refino fica desacoplada dos modelos 3D (usando `GameDatabase` + scripts de sistema em `scripts/systems/`).
  - No futuro, basta adicionar um `NetworkManager` (Godot `ENetMultiplayerPeer` + RPCs autoritativos) para sincronizar posição, skills e inventário.

---

## 2. Passo a Passo para Executar o Projeto

### Passo 1: Rodar o Pipeline Multi-Agente
No terminal, dentro da raiz do projeto:

```bash
chmod +x scripts/iniciar_projeto.sh
./scripts/iniciar_projeto.sh
```

O script executa os **8 agentes** em ordem de dependência:
1. `map_agent` → gera `godot_project/data/maps.json`
2. `character_gear_agent` → gera `godot_project/data/characters_and_gear.json`
3. `narrative_lore_agent` → gera `godot_project/data/lore_and_dialogues.json`
4. `combat_skill_agent` → gera `godot_project/data/combat_and_monsters.json`
5. `economy_balance_agent` → gera `godot_project/data/economy_and_balance.json`
6. `quest_agent` → gera `godot_project/data/quests.json`
7. `art_audio_agent` → gera `godot_project/data/art_and_audio_guide.json`
8. `qa_test_agent` → valida tudo e gera `godot_project/data/qa_report.json` + `reports/RELATORIO_PIPELINE.md`

### Passo 2: Abrir no Godot 4.3+
1. Instale o **Godot 4.3 ou 4.4+ (Standard — GDScript)**.
2. No Gerenciador de Projetos, clique em **Importar** e selecione `godot_project/project.godot`.
3. O autoload `GameDatabase` já está configurado para ler automaticamente todos os JSONs de `res://data/`.

### Passo 3: Instalar os Addons Essenciais (AssetLib do Godot)
Busque e ative dentro do Godot (`AssetLib` → `Download` → `Install` → `Project Settings > Plugins`):
- **Terrain3D**: para esculpir os mapas amplos (512×512m e 640×640m) com LOD e pintura de texturas (grama, terra, pedra, neve).
- **ProtonScatter**: para preencher florestas, pedras, cercas, flores, lanternas e ruínas automaticamente sobre o terreno.
- **Dialogic 2** (ou *Dialogue Manager*): para menus de conversa com NPCs e entregas de missões.
- **Phantom Camera**: câmera suave estilo ARPG isométrica/terceira pessoa (com zoom e leve tremor em golpes críticos/boss).
- **Godot Jolt**: física 3D mais estável para personagens e colisões de dungeon.
- **Godot-VRM** *(opcional, se usar VRoid Studio)*: importa personagens semi-anime `.vrm` com cabelo/roupa com física.

---

## 3. Como Garantir Mapas Vivos e Sem Espaços Vazios

O maior defeito de RPGs amadores é ter terrenos enormes e vazios. Aplique a **Regra dos 15–25 Metros**:

> Em qualquer direção que o jogador olhar ou caminhar por até 25 metros, precisa existir pelo menos um ponto de atração visual ou interativo.

### Técnica das 6 Camadas de Preenchimento (World Dressing)
1. **Estrutural (Silhueta/Landmarks):** Um ponto focal alto visível de longe (Obelisco, Árvore-Mãe, Catedral Cristalina, Portão do Castelo).
2. **Circulação (Linhas Guia):** Estradas de pedra, pontes, cercas e postes/braseiros que guiam o jogador naturalmente entre POIs sem depender só de minimapa.
3. **Funcional (POIs e NPCs):** Mercados, forjas, estábulos, acampamentos, altares de buff, bonecos de treino, baús escondidos.
4. **Orgânica (`ProtonScatter`):** Camadas densas de grama, flores, arbustos, pedras pequenas na base de rochas grandes e troncos caídos.
5. **Narrativa Ambiental (Storytelling):** Uma carroça tombada com caixas espalhadas, espadas cravadas numa ruína, barris destrutíveis na dungeon (estilo *Torchlight*).
6. **Movimento e Atmosfera:** NPCs andando em rotas simples (`Path3D`), partículas de folhas/pólen/neve (`GPUParticles3D`), chamas dançando nos braseiros, bandeiras ao vento e pássaros no céu.

---

## 4. Arquitetura Recomendada das Cenas no Godot

```text
godot_project/scenes/
├── world/
│   ├── valen_bastion.tscn        # Hub inicial (inspirado em Lorencia)
│   ├── sylvara_canopy.tscn       # Floresta luminosa (inspirada em Noria)
│   └── frostspire_citadel.tscn   # Neve e castelo (inspirado em Devias)
├── dungeons/
│   └── crypt_of_embers.tscn      # Dungeon modular + arena de Ignis
├── characters/
│   ├── player_base.tscn          # CharacterBody3D + SpringArm/PhantomCamera + AnimationTree
│   ├── npc_base.tscn             # Area3D de interação + ícone ! / ? de missão
│   ├── monster_base.tscn         # Máquina de estados: Idle, Patrol, Chase, Attack, Dead
│   └── pet_luma.tscn             # Segue o jogador e coleta drops automaticamente
├── vfx/
│   ├── telegraph_circle.tscn     # Aviso no chão para skills e boss
│   ├── upgrade_aura.tscn         # Partículas para +7 / +9 / +11 / +13 / +15
│   └── loot_beam.tscn            # Feixe de luz vertical colorido por raridade (estilo Torchlight/MU)
└── ui/
    ├── hud.tscn                  # HP/MP/XP, hotbar de skills, minimapa, rastreador de quest
    ├── inventory_panel.tscn      # Mochila + slots de arma, armadura, asas, anéis, pet
    └── forge_panel.tscn          # Interface do ferreiro Garin (+0 a +15)
```

---

## 5. Controles e Câmera (Mistura MU Online + Torchlight)

Ofereça um estilo gostoso de jogar logo no primeiro minuto:
- **Câmera:** Terceira pessoa inclinada (estilo *MU Online*/*Torchlight*, ângulo ~38°–45°) com zoom pela roda do mouse.
- **Movimentação:** `WASD` para mover **OU** clique-para-mover opcional (recomendado começar com `WASD` + mouse mirando skills/ataques — sensação mais responsiva e moderna!).
- **Combate:** `LMB` ataque básico, `1` a `6` o que o jogador puser na barra (skills e poção), `Espaço` esquiva/dash com invulnerabilidade curta, `E` interagir com NPC/portal/baú, `I` inventário, `K` habilidades, `Q` diário de missões.
- **Loot Juice:** Todo item raro/excelente/ancestral cai com **feixe de luz colorido + som de cristal** (um dos momentos mais viciantes de MU Online e Torchlight!).

---

## 6. Diferenciais para Brilhar na Banca da Faculdade

1. **Pipeline Multi-Agente Real:** Mostre que você estruturou uma arquitetura modular de agentes (mapas, missões, personagens, QA, narrativa, combate, economia e arte) com validação automática em JSON.
2. **Sistema de Refino Visual `+0` → `+15`:** Use o arquivo `scripts/systems/upgrade_system.gd` + `semi_anime_toon.gdshader` para demonstrar ao vivo na apresentação uma arma ganhando brilho e partículas.
3. **Relatório Automático de Qualidade:** Apresente `reports/RELATORIO_PIPELINE.md` provando integridade referencial de mapas, NPCs, missões e itens.
