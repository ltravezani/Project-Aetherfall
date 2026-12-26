# Roadmap para Entrega na Faculdade (6 Sprints)

Este cronograma foi pensado para entregar um **Vertical Slice jogável, bonito e defensável academicamente**, sem estourar prazo.

## Sprint 1 — Fundação & Movimentação (Semana 1–2)
- [x] Rodar `scripts/iniciar_projeto.sh` e confirmar `QA PASS`.
- [ ] Importar `godot_project/` no Godot 4.3+ e instalar `Terrain3D`, `ProtonScatter` e `Phantom Camera`.
- [x] Criar `player_base.tscn` com movimentação `WASD`, câmera estilo ARPG, dash (`Espaço`) e 1 modelo base (Quaternius).
- [x] Testar o `semi_anime_toon.gdshader` no personagem.

## Sprint 2 — Bastião de Valen Vivo (Semana 3–4)
- [x] Esculpir o terreno 512×512m de `valen_bastion`.
- [x] Aplicar as **6 camadas anti-vazio** (Praça do Obelisco, Mercado, Forja do Dragão, Pomar Invadido, Torre de Vigia).
- [x] Posicionar os 8 NPCs de `maps.json` com animação idle e ícone de interação.
- [x] Painel de diálogo próprio (no lugar do `Dialogic 2`) lendo `lore_and_dialogues.json`.

## Sprint 3 — Combate, Skills e Loot (Semana 5–6)
- [x] Implementar ataque básico + 3 skills da classe principal (**Vanguarda da Lâmina** ou **Arcanista Etéreo**).
- [x] Criar `monster_base.tscn` (Slime Etéreo e Goblin Saqueador) com IA de patrulha/perseguição/ataque.
- [x] Implementar drop físico com **feixe de luz por raridade** (estilo *Torchlight*/*MU Online*) e o pet **Luma** fazendo auto-loot.

## Sprint 4 — Inventário, Forja `+0` a `+15` e Missões (Semana 7–8)
- [x] Criar HUD (HP/Recurso/XP, hotbar, rastreador de missão).
- [x] Conectar `UpgradeSystem` à interface do ferreiro Garin e animar a aura `+7/+9/+11/+13/+15` no shader!
- [x] Finalizar a cadeia de missões `q_main_01_valen_awakening` → `q_side_01_first_upgrade`.

## Sprint 5 — Segunda Área + Dungeon com Chefe (Semana 9–10)
- [x] Montar a **Cripta das Brasas** com *Quaternius Modular Dungeon Pack* (barris destrutíveis, tochas, armadilhas).
- [x] Implementar o portal saindo do Bastião de Valen até a Cripta.
- [x] Construir **Ignis, o Rei Cinza** com as 3 fases telegrafadas no chão.
- [x] Adicionar **Bosque de Sylvara** (ou deixar pronto como expansão caso o prazo aperte).
- [x] Extra: **Cidadela de Gelo Eterno**, com a missão das asas, Lanceiros Gélidos e Golens de Cristal.
- [x] Extra: as outras 3 classes jogáveis (**Arcanista Etéreo**, **Guardiã Silvestre** e **Artífice Rúnico**).
- [x] Extra: interface no estilo Torchlight/Diablo: globos de vida e recurso, barra configurável, retrato, inventário e baú com arrastar, habilidades (K), menu do Esc com opções e até 4 personagens.
- [x] Extra: 12 lugares de equipamento, itens únicos, conjuntos, elites, eventos do mapa, Cripta repetível, coleção de aparências, montarias e retorno à cidade.
- [x] Extra: **Torre Perdida**, com pêndulos, contrapesos e a chefe **Hiberna**, a Regente do Inverno.

## Sprint 6 — Polimento, Testes e Apresentação (Semana 11–12)
- [x] Revisar SFX, trilha sonora por bioma e feedback visual (hit-flash, números flutuantes de dano, câmera shake leve).
- [ ] Executar **Agente 4 (QA)**: testes de pipeline + playtest com colegas para anotar bugs.
- [ ] Salvar build executável (`.exe` / Linux) + vídeo gameplay de 2 minutos + slides destacando a arquitetura multi-agente.
  - Prontos: executáveis em `build/`, slides e `docs/ROTEIRO_VIDEO.md`. Falta gravar o vídeo.
- [ ] *(Bônus futuro após a faculdade)*: camada de rede `ENetMultiplayerPeer` para transformar em MMORPG online real!
