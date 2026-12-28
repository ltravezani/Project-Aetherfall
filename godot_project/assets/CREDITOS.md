# Créditos dos assets

| Asset | Autor | Licença | Origem |
| --- | --- | --- | --- |
| Modular Character Outfits - Fantasy (Standard) | Quaternius | CC0 1.0 | https://quaternius.itch.io/modular-character-outfits-fantasy |
| Universal Base Characters (Standard) | Quaternius | CC0 1.0 | https://quaternius.itch.io/universal-base-characters |
| Universal Animation Library (Standard) | Quaternius | CC0 1.0 | https://quaternius.itch.io/universal-animation-library |
| Medieval Village MegaKit (Standard) | Quaternius | CC0 1.0 | https://quaternius.itch.io/medieval-village-megakit |
| Stylized Nature MegaKit (Standard) | Quaternius | CC0 1.0 | https://quaternius.itch.io/stylized-nature-megakit |
| Fantasy Props MegaKit (Standard) | Quaternius | CC0 1.0 | https://quaternius.itch.io/fantasy-props-megakit |
| LowPoly Modular Dungeon Pack | Quaternius | CC0 1.0 | https://quaternius.itch.io/lowpoly-modular-dungeon-pack |
| LowPoly Animated Monsters (esqueleto) | Quaternius | CC0 1.0 | https://quaternius.itch.io/lowpoly-animated-monsters |
| Bestiary - Dungeon Monsters Kit (Standard): Puglin e Imp | Quaternius | QAL 1.0 (`assets/monsters/LICENSE_bestiary_QAL.txt`): livre em jogos, sem revenda ou redistribuição dos modelos avulsos | https://quaternius.itch.io/bestiary-dungeon-monsters-kit |
| Steamwreck (fonte) | Pixel Sagas (Neale Davidson) | Gratuita para uso pessoal e não comercial, sem oferta do arquivo para download (`assets/fonts/LICENSE_steamwreck.txt`) | https://www.fontspace.com/steamwreck-font-f18132 |
| Kenney Particle Pack (faíscas, fumaça e clarões de `assets/textures/vfx/`) | Kenney (www.kenney.nl) | CC0 1.0 | https://godotengine.org/asset-library/asset/784 |
| Brackeys VFX Bundle (explosões, impactos, anéis e redemoinhos de `assets/textures/vfx/quadros_*.png`) | Brackeys, com sequências de Thomas Iché e CodeManu | CC0 1.0 | https://brackeysgames.itch.io/brackeys-vfx-bundle |
| Brackeys 3D Game Assets (esqueleto mago e os objetos de `assets/environment/salvage/`) | KayKit, de Kay Lousberg, no pacote reunido por Brackeys | CC0 1.0 | https://kaylousberg.itch.io/kaykit-skeletons e https://kaylousberg.itch.io/kaykit-dungeon-remastered |
| Game-icons.net (silhuetas de skills e atributos, `assets/icons/silhuetas/`) | Lorc, Delapouite, Skoll, Carl Olsen e Zeromancer | CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/); as de Zeromancer são CC0 | https://game-icons.net |
| Pintura da tela de título (`assets/ui/titulo_aetheria.png`) | LTravezani, com uma ferramenta de IA | gerada por IA para este projeto | arquivo `imagemfundo.png` |
| Modular Sci-Fi MegaKit (Standard) (`assets/environment/future/`) | Quaternius | CC0 1.0 | https://quaternius.itch.io/modular-sci-fi-megakit |
| Sci-Fi Essentials Kit (Standard): os três autômatos de `assets/monsters/robos/` | Quaternius | CC0 1.0 | https://quaternius.itch.io/sci-fi-essentials-kit |
| Material Maker 1.8 (programa usado para criar as texturas do chão e das superfícies, em `assets/terrain/` e `assets/textures/superficies/`; os materiais estão em `material_maker/`) | Rodolphe Suescun e colaboradores | MIT (o programa não vai no jogo) | https://github.com/RodZill4/material-maker |
| Effekseer para Godot 1.80.7 (`addons/effekseer`) | Effekseer Project | MIT (`addons/effekseer/LICENSE`) | https://github.com/effekseer/EffekseerForGodot4 |
| Efeitos dos golpes dos chefes (`assets/effects/`), pintados com as cores do jogo a partir dos exemplos do Effekseer 1.80 | Tktk e NextSoft, para o Effekseer | CC0 1.0 | https://github.com/effekseer/Effekseer |
| Terrain3D 1.1.0 (`addons/terrain_3d`) | Cory Petkovsek e Roope Palmroos | ver `addons/terrain_3d/LICENSE.txt` | https://github.com/TokisanGames/Terrain3D |

Os modelos do Quaternius foram reduzidos com `scripts/preparar_quaternius.py`, e a textura do traje passou de 4096 para 2048 px.
Nos três pacotes de cenário entraram só os modelos usados, com texturas de até 1024 px.

Os efeitos de `assets/effects/` são preparados por `scripts/preparar_effekseer.py`, sem os sons dos exemplos.

Os efeitos sonoros de `assets/audio/` e a trilha (`music_*.wav`) foram gerados por `scripts/gerar_sons.py` e `scripts/gerar_musica.py`, feitos para este projeto, sem gravações de terceiros.
Os animais, os cavalos mecânicos e as ferramentas dos moradores são modelados por código neste projeto.
O slime e a Luma são montados por código com formas simples; o goblin e os cultistas usam o Puglin e o Imp do Bestiary, reduzidos com `scripts/preparar_bestiary.py`.
Ignis usa o corpo do ranger do Quaternius, com cores, brilho e coroa feitos por código.

## Cidadela de Gelo Eterno e classes
O lago, a catedral, a muralha, a Porta da Torre, o Golem de Cristal, a lança dos Lanceiros, os cajados, arcos, lâminas-pistola e a torreta foram modelados por código neste projeto. A música da Cidadela também é gerada por `scripts/gerar_musica.py`. Trajes e animações dos Lanceiros e das classes: Quaternius (CC0), já listado acima.

## Ícones e efeitos das skills
Os ícones dos itens (`assets/icons/itens/`) são fotos dos modelos do próprio jogo, tiradas por `tools/gerar_icones.tscn`. As joias, os materiais da forja, as espadas, os cajados, os arcos e as lâminas-pistola foram modelados por código neste projeto; a Espada Larga de Valen usa um modelo do Fantasy Props MegaKit.
As silhuetas do Game-icons.net foram convertidas para PNG de 128 px por `scripts/preparar_icones.py` e recebem a cor do jogo na hora de desenhar.
As marcas no chão (rachadura, queimado, raízes e runa) são desenhadas por `scripts/gerar_marcas.py`, que também reduz para 128 px os sprites do Kenney.
As folhas `quadros_*.png` são montadas por `scripts/preparar_efeitos.py` a partir do Brackeys VFX Bundle.
As cores dos objetos e as animações do esqueleto mago são preparadas por `scripts/preparar_pacote_brackeys.py`.

## Torre Perdida e montarias
A Torre Perdida, os pêndulos, os contrapesos, os braseiros, a Sentinela de Corda, a coroa, a foice e o mostrador de Hiberna, as três montarias e as peças dos itens novos foram modelados por código neste projeto. Hiberna usa o corpo do Quaternius (CC0), já listado acima. As duas músicas da Torre e os sons de tique e de sino também são gerados pelos scripts do projeto.

## Ruínas do Amanhã
As peças do Modular Sci-Fi MegaKit são preparadas por `scripts/preparar_kit_futuro.py`, sem os letreiros do kit e com os materiais do jogo; os autômatos, por `scripts/preparar_robos.py`; as texturas do chão e das superfícies, por `scripts/preparar_materiais.py`.
As casas e as muralhas de Vésper, os três biomas, o gongo, os faróis, o Sineiro, os Ponteiros, Meridiano, as montarias, as armaduras, as armas e as asas do Capítulo 3 foram modelados por código neste projeto. As cinco músicas e os quatro sons ambiente do mapa também são gerados por `scripts/gerar_musica.py` e `scripts/gerar_sons.py`.
O reino de Ysmerel, a cidade de Altacopa, o arco de raízes, o castelo de Ithravel, Othrael, o Castelão, Naevra, os Semluz, os elfos (sobre o corpo do Quaternius), o Cervo Branco e os itens do Capítulo 4 foram modelados por código neste projeto, com as texturas do Material Maker já listadas acima. As músicas e os sons do reino também são gerados por `scripts/gerar_musica.py` e `scripts/gerar_sons.py`.
