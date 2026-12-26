# Roteiro do vídeo de gameplay (2 minutos)

Grave com o jogo em tela cheia, no perfil gráfico Alta (menu de pausa) e com o notebook na tomada.

## Antes de gravar

1. Jogue até ter uma arma refinada e a missão da Cripta ativa. O jogo salva sozinho a partir da tela de título.
2. Grave cada cena separada e corte depois. Assim, uma luta perdida não estraga o vídeo.
3. Grave a cena 2 no começo de uma partida, quando Kael ainda tem o ícone de missão. "Novo jogo" apaga a partida atual, então grave essa cena primeiro.

## Cenas

| Tempo | O que mostrar | Narração sugerida |
| --- | --- | --- |
| 0:00–0:10 | Tela de título e clique em "Novo jogo" | "Aetherfall é um RPG de ação em 3D feito em Godot, com conteúdo gerado por oito agentes." |
| 0:10–0:25 | Praça de Valen: andar até Kael, abrir a conversa e aceitar a missão | "Os NPCs, os diálogos e as missões vêm dos arquivos gerados pelos agentes." |
| 0:25–0:50 | Lutar com slimes e goblins usando as teclas 1, 2 e 3 e o dash | "Cada classe tem três habilidades nos dados. A Vanguarda da Lâmina é a jogável nesta versão." |
| 0:50–1:00 | Item caindo com feixe de luz e a Luma recolhendo | "A cor do feixe mostra a raridade, e a raposa Luma recolhe os itens." |
| 1:00–1:15 | Forja do Garin: refinar a arma e mostrar o brilho | "O refino vai de +0 a +15, e o agente de economia define as chances e os custos." |
| 1:15–1:30 | Portal, Cripta, espinhos e um barril quebrando | "O portal leva à Cripta das Brasas, para os níveis 5 a 12." |
| 1:30–1:52 | Ignis: um golpe desviado em cada fase | "Ignis tem três fases, e o chão avisa onde cada golpe vai cair." |
| 1:52–2:00 | Terminal com o pipeline terminando em sucesso | "Um comando gera e confere tudo de novo." |

Para a última cena, rode na raiz do projeto:

```bash
python3 agents/orchestrator.py
```
