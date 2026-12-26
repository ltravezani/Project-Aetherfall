# Evolução do personagem: proposta para o Aetherfall

Pesquisa em 10 jogos feita em 25/12/2026 pelo agente `.claude/agents/pesquisador-mmorpg.md`, com a proposta que ele montou.
Os números de equilíbrio da seção 3 são simulações feitas com as fórmulas do projeto, não medições dentro do jogo.

**O que entrou no jogo:** tudo da seção 2, escrito por `agents/progression_agent.py` em `data/progression.json`, mais o título
"Lâmina de Aluguel" (5 contratos). O código fica em `scripts/systems/hero_progress.gd`, `scripts/ui/hero_panel.gd` (tecla C) e
`scripts/ui/skill_panel.gd` (tecla K). Teste: `tests/test_evolucao.tscn`.

## 1. O que os outros jogos fazem

| Jogo | Sistema | O que aproveitar | Risco | Fonte |
|---|---|---|---|---|
| MU Online | 5 pontos por nível (6 após missão); pontos de mestre só depois do nível 400 | Pontos livres a cada nível | Números inflados | [muonlinefanz](https://muonlinefanz.com/guide/characters/slayer) |
| Ragnarok Online | Subir um atributo custa mais quanto maior ele é; cada um tem efeitos secundários | Todo atributo ter efeito secundário | Tabela de custo difícil de ler | [irowiki](https://irowiki.org/wiki/Stats) |
| Grim Dawn | 1 ponto por nível vale 8 no atributo; todos dão alguma vida | Nenhum atributo inútil | Escolha óbvia | [grimdawn.com](https://www.grimdawn.com/guide/character/character-basics/) |
| Grim Dawn | Devolver ponto de skill custa de 25 a 15.000, subindo com o uso | Refazer com ouro, **sem** o preço crescente | Castiga quem experimenta | [allthings.how](https://allthings.how/?p=86100) |
| Torchlight 2 | A cada 5 pontos, a skill ativa sobe de estágio e pode mudar bastante | Marco no nível 5 | Sem refazer, obriga a criar outro personagem | [requnix](https://requnix.com/torchlight-2-review/4) |
| Lost Ark | Escolhas nos níveis 4, 7 e 10 da skill | Marcos muda-skill | 8 opções por skill é demais aqui | [maxroll](https://maxroll.gg/lost-ark/resources/skill-tree-system-guide) |
| Black Desert | Conhecimento por monstro, em graus | Bestiário por espécie | Grau sorteado vira moagem; aqui será por contagem | [guia 1](https://www.blackdesertfoundry.com/knowledge-energy-guide/), [guia 2](https://grumpygreen.cricket/bdo-knowledge-guide/) (o autor avisa que o bônus de dano pode estar desatualizado) |
| Albion Online | Usar o equipamento fortalece aquela linha | Maestria de arma pelo uso | Prender o jogador a um item | [gamemarket](https://gamemarket.gg/news/albion-online/what-is-the-albion-online-destiny-board-fame-and-specs) |
| World of Warcraft | Vários títulos ganhos, um exibido | Um ativo por vez | Nenhum relevante | [warcraft.wiki.gg](https://warcraft.wiki.gg/wiki/Title) |
| Mabinogi | O título principal dá atributos | Bônus pequeno no título | Trocar a toda hora | [wiki](https://wiki.mabinogiworld.com/view/Title) (só o resumo da busca; a página recusou acesso) |
| Guild Wars 2 | Conquistas por abates com cada arma | Contar abates | Moagem | [wiki](https://wiki.guildwars2.com/wiki/Weapon_Master) (só o resumo da busca) |

## 2. Proposta

### 2.1 Atributos
**3 pontos por nível a partir do 2**: 87 no nível 30 e 147 no 50. O limite por atributo é 2 × (nível − 1), ou seja, no máximo dois terços dos pontos no mesmo.

| Atributo | Cada ponto dá |
|---|---|
| Principal da classe | +0,5 de ataque, além do efeito da própria linha |
| Força | +0,3% de dano crítico; +0,2 de ataque se não for o principal |
| Agilidade | +0,08% de chance crítica e +0,2 de defesa |
| Vitalidade | +4 de vida e +0,1 de defesa |
| Energia | +0,1% de dano de skill e +0,3% de ganho de recurso |

Principal: Vanguarda = Força, Arcanista = Energia, Guardiã = Agilidade, Artífice = Força.

**Não some esses pontos a `base_stats`.** `player_stats` usa o maior entre os três atributos, então pontos em um atributo menor não dariam ataque. A vitalidade também renderia demais (+6 de vida por ponto). Some os efeitos à parte, em `_update_stats`.

### 2.2 Skills
- **10 níveis por skill**, começando no 1. Cada nível par do herói dá **1 ponto**: 15 no nível 30 e 25 no 50. Encher as três custa 27, então a escolha nunca some.
- **Skills de dano:** +3% do poder base por nível (+27% no 10).
- **Égide:** +0,3 s e +1 ponto percentual de escudo por nível.
- **Passo Etéreo:** −0,15 s de recarga por nível.
- **Hino:** +0,8 ponto percentual de cura por nível.
- **Nível 5:** marco da tabela. Dá para ter o primeiro no nível 8 do herói.
- **Nível 10:** −10% de recarga.

| Skill | Marco no nível 5 | Como programar |
|---|---|---|
| Corte Giratório | Terceiro corte; total +20% | 3 golpes de `power_ratio / 2.5` |
| Salto do Bastião | Atordoa 2,0 s (era 1,2) em raio 4,0 (era 3,2) | `LEAP_STUN`, `LEAP_RADIUS` |
| Égide de Fúria | Ao acabar, explode: 80% do ataque em 3,3 m | `strike` em `_end_shield`; não disparar na morte |
| Espiral Astral | Devolve 3 de Mana por inimigo, até 12 por onda | `strike` já devolve quantos acertou |
| Chuva de Meteoros | Chão em chamas: 3 pulsos de 15% | Três `after()` |
| Passo Etéreo | A partida fere (60%) e atordoa 1 s em 2,5 m | `strike` + `stun` em `from` |
| Disparo Triplo | 5 flechas; as duas novas com metade do dano | Ampliar a lista `fan` |
| Prisão de Raízes | Prende 3,5 s e dá segundo pulso de 40% | `SNARE_TIME` + `after()` |
| Hino de Sylvara | Mais 1% da vida por segundo, por 8 s | Oito `after()` |
| Rajada Crono | Segundo disparo com 30% do dano da skill | Outro `PlayerBolt.launch` |
| Torreta Etérea | Explode ao acabar: 100% do ataque em 3 m | Fim do tempo em `SteamTurret` |
| Arco de Sobrecarga | Atordoa 1 s quem for atingido | `stun` em `fresh` |

Ignis já ignora atordoamento, então os marcos de controle não o quebram.

### 2.3 Maestrias

| Maestria | Como sobe | Níveis | Bônus |
|---|---|---|---|
| Arma | Abates: normal 1, elite 3, chefe 10 | 10 níveis, em 15, 45, 100, 190, 320, 500, 720, 980, 1.280 e 1.600 pontos | +0,5% de dano por nível. No 5: refino de arma 10% mais barato. No 10: rastro visual próprio |
| Bestiário (9 espécies) | Abates da espécie: normal 15/40/100; elite 5/15/40; chefe 1/3/6 | 3 | +1%, +2% e +4% de dano só contra ela |
| Exploração (4 mapas) | Visitar todos os pontos de interesse (23 no total) | 1 por mapa | Bastião: +10% de ouro. Cripta: poção cura 45% (era 40%). Sylvara: +3% de velocidade. Frostspire: +5% de recurso |

Pela curva de XP, chegar ao nível 30 pede no máximo uns 480 abates; com as missões, menos. Isso dá arma perto do nível 5 e bestiário no II.

**Mudança depois do primeiro teste:** os pontos de maestria agora vêm só do nível do herói, 1 a cada 2 níveis (25 no nível 50), e o jogador escolhe entre a arma e as espécies do bestiário. A coluna "Como sobe" acima ficou como registro da proposta original; as derrotas contam apenas para títulos e contratos.

### 2.4 Títulos (um ativo por vez)

| Título | Condição | Bônus |
|---|---|---|
| Sentinela do Pomar | 100 slimes | +5% de ouro |
| Terror dos Saqueadores | 100 goblins | +2% de velocidade |
| Apaga-Brasas | 100 esqueletos | +3% de defesa |
| Cala-Rituais | 100 cultistas | +4% de recurso |
| Corta-Teias | 100 espreitadoras | +1,5% de chance crítica |
| Lenhador de Pesadelos | 40 ents | +3% de vida |
| Degelo | 100 lanceiros | +3% de defesa |
| Racha-Cristal | 40 golens | +3% de vida |
| Fim do Rei Cinza | Ignis 1 vez | +2% de dano |
| Sangue Frio | Ignis sem usar poção | Poção cura +5 pontos percentuais |
| Guardião do Altar | Vencer o desafio do altar 3 vezes | +4% de recurso |
| Mão de Bigorna | Arma +10 | +2% de dano |
| Faísca Eterna | Arma +13 | +3% de dano |
| Pés de Latão | Os 23 pontos de interesse | +3% de velocidade |
| Caça-Trancas | 12 baús | +5% de ouro |
| Voz do Bastião | As 6 missões | +3% de XP |

Os oito primeiros coincidem com o bestiário III e usam o mesmo contador.

### 2.5 Duas ideias extras
1. **Juramento, no nível 20:** uma escolha entre duas por classe, valendo cerca de 2%.
   - Vanguarda: +6% de vida **ou** +6% de dano em alvos abaixo de 30% da vida.
   - Arcanista: regeneração de 7 para 8,5/s **ou** +12% de dano crítico.
   - Guardiã: esquiva recarrega em 0,7 s (era 0,9) **ou** +3% de chance crítica.
   - Artífice: torreta dura +2 s **ou** golpe comum +5%.
2. **Contratos de caça:** Kael pede de 12 a 20 abates de uma espécie perto do nível do herói. Paga 35 × nível do monstro em ouro. Há só 6 missões, e isso dá motivo para voltar aos mapas.

### 2.6 Refazer escolhas
- Grátis até o nível 10. Depois, por grupo inteiro: atributos 30 × nível, skills 40 × nível, Juramento 60 × nível.
- No nível 30: 900, 1.200 e 1.800 de ouro. Uma tentativa de +10 custa 11.000.
- O preço não sobe com o uso. A janela tem "Aplicar" e "Cancelar", para errar sem pagar.

## 3. Equilíbrio

Força = √(ganho de dano × ganho de resistência). O herói de referência usa arma de nível 20 +6, armadura +4 e bônus médios de itens. As faixas cobrem as quatro classes contra dois alvos. O efeito dos marcos (+7% no dano de skill) é estimativa minha.

| Nível 30 | Dano | Resistência | Força |
|---|---|---|---|
| Só atributos, metade principal e metade vitalidade | +11% | +23 a 29% | +17 a 20% |
| **Tudo, mesma divisão** | +32 a 38% | +23 a 29% | **+28 a 32%** |
| Tudo, foco em vitalidade | +28 a 33% | +32 a 37% | +30 a 33% |
| Tudo, só ofensivo | +39 a 47% | 0 a +5% | +19 a 23% |

Com tudo e metade em vitalidade, o ganho é de +11 a 13% no nível 10 e +38 a 45% no 50. Com equipamento sem refino, o nível 30 pode chegar a +37%.

| Risco | Como os números evitam |
|---|---|
| Bônus que se multiplicam | Arma, bestiário e título **somam** entre si: no máximo +12% |
| Tudo em um atributo | Limite de dois terços |
| Atributo inútil | Todos servem a todas as classes |
| Moagem | Metas perto dos abates que o nível já pede; exploração não dá dano |
| Escolha sem volta | Refazer é barato |

## 4. Cuidados ao programar
- **Partidas salvas:** não mude `VERSION`. `read_slot` descarta qualquer outra versão. Use `data.get(...)` e calcule os pontos livres pelo nível, para os heróis antigos já receberem os seus.
- **Skills:** `skills` guarda referências ao banco de dados. Faça `duplicate()` antes de aplicar níveis, senão o bônus acumula a cada mapa.
- **Constantes:** Égide, Passo e Hino usam constantes e ignoram o dicionário da skill.
- **Nível máximo:** `gain_experience` não para no 50. Use `mini(level, 50)` nos pontos.
- **Pontos visitados:** `_visited`, em `GameMap`, não é salvo. A exploração precisa de uma lista na partida.

Ordem sugerida: atributos e refazer; skills; bestiário e títulos; arma e exploração; extras.

**Achados fora do pedido:**
- "Resistência a Fogo" aparece nos itens, mas nenhum código de dano a usava. **Corrigido:** agora reduz as bolas de fogo dos cultistas e todo o fogo de Ignis, até 75%.
- Os atributos da Vanguarda (28/20/25/10) são iguais aos iniciais do cavaleiro de MU Online, segundo o resumo da busca do [guia oficial](https://muonline.webzen.com/en/gameinfo/guide/detail/5), que não abri. Vale mudar um pouco.

**Decisão do dono:** o atributo principal do Artífice. Sugeri Força, mas os três dele são iguais (22).
