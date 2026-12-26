# Direção de Arte e Guia Detalhado de Assets (Godot 4)

## 1. Qual é o Estilo Visual Alvo?

Você descreveu: *"similar a jogos como anime (Aura Kingdom), mas nem tanto"*.

O ponto doce exato para isso é **Semi-Anime Stylized Fantasy**:
- **Proporções:** 6.5 a 7 cabeças (mais maduro que chibi, mais estilizado que realismo).
- **Cores:** Vibrantes e limpas, com **sombras azuladas/roxas suaves** em vez de cinza/preto sujo.
- **Shading:**
  - **Nos personagens e NPCs:** `semi_anime_toon.gdshader` (3 bandas suaves de luz/sombra + *rim light* sutil + *outline* bem fino `0.008–0.012`). Isso dá a leitura "anime limpa" sem parecer desenho 2D chapado.
  - **Nos cenários:** Texturas *hand-painted* estilizadas ou low-poly suave **sem contorno preto pesado**. Isso faz os personagens, inimigos e VFX saltarem visualmente do cenário.
- **Brilho e Fantasia:** Auras discretas em itens comuns e explosão visual em itens `+9/+11/+13/+15` e asas (assinatura de *MU Online* + *Aura Kingdom*).

---

## 2. Quais Assets Usar (Gratuitos e com Licença Segura)

### A. Cenários, Cidades, Natureza e Dungeons
| Fonte | Licença | Packs Recomendados | Onde usar no jogo |
| --- | --- | --- | --- |
| **Quaternius** (`quaternius.com`) | **CC0** (domínio público) | *Medieval Village MegaKit*, *Fantasy Props MegaKit*, *Stylized Nature MegaKit* | **Bastião de Valen** (casas, mercado, barracas, cercas, árvores) e **Bosque de Sylvara** (floresta, rochas, ruínas). |
| **KayKit** (`kaylousberg.itch.io`) | **CC0** | *Dungeon Pack*, *Forest Nature*, *Medieval Hexagon/Props* | **Cripta das Brasas** (paredes modulares, pilares, escadas, tochas, armadilhas, baús e barris destrutíveis). |
| **Sketchfab (filtro CC0 / Downloadable)** | CC0 / CC BY | Cristais etéreos, portais rúnicos, estátuas de dragão | Landmarks centrais (Obelisco, Catedral Cristalina, estátuas). |

> **Dica de importação no Godot 4:** Sempre prefira **`.glb` / `.gltf`** em vez de `.fbx` para cenários e props — o suporte do Godot 4 a glTF é nativo e mantém materiais e hierarquia limpos.

### B. Personagens, NPCs e Inimigos
| Fonte | Licença | Como usar |
| --- | --- | --- |
| **VRoid Studio** (software grátis) | Uso livre para modelos criados por você | **Melhor opção para o visual "semi-anime Aura Kingdom contido"!** Crie os heróis das 4 classes e NPCs principais (Garin, Lyra, Kael, Sylph) ajustando olhos/rosto para ficarem menos exagerados e mais RPG fantástico. Exporte `.vrm` e importe com o plugin **Godot-VRM**. |
| **Quaternius** (`Characters - Fantasy Races` & `Modular Outfits`) | **CC0** | Excelente para **NPCs secundários, guardas e monstros base**, pois já vem com rig e atlas único (super leve). |
| **KayKit** (`Character Pack: Adventurers` + `Character Animations`) | **CC0** | Ótimo para prototipagem rápida no Sprint 1 antes de trocar os heróis finais por modelos VRoid. |
| **Mixamo** (`mixamo.com`, conta Adobe grátis) | Grátis | Auto-rigging rápido em qualquer modelo 3D e dezenas de animações de fantasia (Idle, Run, Slash, Two-Handed Spin, Cast Spell, Bow Shot, Hit, Death). |

### C. Armas, Asas, Pets e Props de Combate
- **KayKit Fantasy Weapons Bits (CC0):** espadas, cajados, arcos, escudos prontos para encaixar em um `BoneAttachment3D` na mão do personagem.
- **Asas:** Modelos simples de asas estilizadas (ou criadas rapidamente no Blender com planos + textura alpha de penas/cristal) anexadas ao osso da coluna (`Spine`/`UpperChest`) com um shader Fresnel aditivo!
- **Pet (Luma, Raposa Etérea):** Pesquise por *stylized fox low poly CC0* no Sketchfab/Poly Pizza e aplique um shader com brilho azul/dourado suave.

### D. Interface (UI), Ícones e Áudio
- **Game-Icons.net (CC BY 3.0):** Milhares de ícones SVG (espadas, cajados, poções, asas, anéis, skills). Como são vetoriais, você pode colorir dinamicamente no Godot via `modulate` conforme a raridade! *(Lembre-se de dar crédito aos artistas na tela de Créditos da faculdade.)*
- **Kenney UI & Audio (CC0):** Painéis limpos, molduras, botões, sons de clique, pop, compra/venda e inventário.
- **OpenGameArt.org / Itch.io (free SFX):** Efeitos de corte de espada, magia, drop de ouro/joia, abertura de baú e trilhas orquestrais de fantasia.

---

## 3. Como Misturar Assets Diferentes Sem Parecer "Frankenstein"

Um erro comum ao usar packs grátis é cada objeto ter uma cara diferente. Resolva isso com **3 regras simples**:
1. **Unifique a paleta de luz:** Use **1 único `WorldEnvironment`** por mapa com `Tonemap: ACES`, *glow* sutil e uma cor de sombra harmoniosa (ex: azulado no campo e na neve, roxo escuro na cripta).
2. **Aplique o mesmo material base nos heróis/NPCs:** Coloque `semi_anime_toon.gdshader` em todos os personagens humanos/elfos, mesmo se vierem de packs diferentes.
3. **Ajuste saturação e escala:** Antes de importar definitivamente, garanta que `1 unidade = 1 metro` (personagem adulto ≈ `1.75m` de altura, portas ≈ `2.8m`).

---

## 4. Receita Pronta por Mapa (Para Não Sobrar Espaço Vazio)

### Bastião de Valen (`valen_bastion`)
- **Base:** Quaternius *Medieval Village* + *Fantasy Props* + Terrain3D (grama dourada, pedra, terra).
- **Detalhes obrigatórios:** Barracas coloridas no mercado, forja com bigorna + fumaça + fagulhas, placas direcionais, fonte central com água estilizada, guardas andando com tochas, borboletas/folhas ao vento.

### Bosque de Sylvara (`sylvara_canopy`)
- **Base:** Quaternius *Stylized Nature MegaKit* + cogumelos/cristais luminosos.
- **Detalhes obrigatórios:** Raízes gigantes, rio com ponte de madeira e lanternas suspensas, pedras cobertas de musgo, raios de luz atravessando a copa (`godrays`), pólen flutuando.

### Cidadela de Gelo Eterno (`frostspire_citadel`)
- **Base:** Terrain3D com neve + paredes/pilares medievais recoloridos + cristais azuis.
- **Detalhes obrigatórios:** Contraste quente/frio (braseiros laranjas acesos contra neve azulada), estandartes balançando, estátuas congeladas, lago com textura rachada translúcida, neve contínua em `GPUParticles3D`.

### Cripta das Brasas (`crypt_of_embers`)
- **Base:** KayKit *Dungeon Pack* modular + props vulcânicos.
- **Detalhes obrigatórios:** Barris, vasos e caixas quebráveis que dropam ouro (clássico *Torchlight*), correntes penduradas, armadilhas de chão com aviso visual, tochas com luz quente piscando e arena circular épica para **Ignis, o Rei Cinza**.
