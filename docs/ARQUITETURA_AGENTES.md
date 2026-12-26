# Arquitetura dos Agentes Estratégicos

O projeto tem **10 agentes Python independentes** coordenados por `agents/orchestrator.py` — os 4 solicitados diretamente por você e **6 agentes extras** criados para cobrir todos os sistemas essenciais de um MMORPG estilo *MU Online* + *Torchlight*.

## 1. Mapa de Agentes e Dependências

```mermaid
flowchart TD
    M["1. map_agent (Mapas e POIs)"]
    C["3. character_gear_agent (Classes e Itens)"]
    L["5. narrative_lore_agent (Lore e Diálogos)"]
    K["6. combat_skill_agent (Skills e Chefes)"]
    E["7. economy_balance_agent (XP, Drops e +15)"]
    Q["2. quest_agent (Missões)"]
    P["9. progression_agent (Atributos, Maestrias e Títulos)"]
    V["10. village_life_agent (Moradores e Animais)"]
    A["8. art_audio_agent (Arte, Shaders e Áudio)"]
    T["4. qa_test_agent (Análise e Testes)"]

    M --> L
    M --> A
    M --> K
    C --> K
    C --> E
    K --> E
    M --> Q
    K --> Q
    C --> Q
    K --> P
    Q --> P
    M --> V
    L --> V
    P --> T
    V --> T
    M --> T
    Q --> T
    C --> T
    K --> T
    E --> T
    L --> T
    A --> T
```

## 2. Por Que Os 4 Agentes Extras Foram Criados?

| Agente Extra | Problema que Resolve |
| --- | --- |
| **5. Narrativa & Lore** | Impede que os NPCs dos mapas sejam apenas bonecos mudos; gera saudações e opções de diálogo prontas para o *Dialogic 2*. |
| **6. Combate, Skills & Chefes** | Garante que cada classe tenha identidade tática (3+ skills), monstros balanceados por bioma e chefe multi-fase com telegráficos. |
| **7. Balanceamento & Economia** | Calcula curva de XP (1–50), drop tables (Normal/Elite/Boss) e a clássica tabela de refino `+0` a `+15` de MU Online. |
| **8. Direção de Arte & Áudio** | Padroniza o visual semi-anime em todos os mapas (paletas hex, parâmetros de shader, fontes CC0/grátis). |

## 3. Como Adicionar Um Novo Agente

1. Crie um arquivo `agents/meu_novo_agent.py` herdando de `BaseAgent`:
   ```python
   from .base import AgentContext, AgentResult, BaseAgent

   class MountAgent(BaseAgent):
       agent_id = "mount_agent"
       display_name = "Agente de Montarias"
       strategy_domain = "mounts"
       depends_on = ("character_gear_agent",)

       def run(self, context: AgentContext) -> AgentResult:
           mounts = [{"id": "mount_aether_wolf", "name": "Lobo Etéreo", "speed_mult": 1.45}]
           path = self.save_json(context, "mounts.json", mounts)
           context.register("mounts", mounts)
           return AgentResult(self.agent_id, "mounts", mounts, [path], "1 montaria gerada.")
   ```
2. Registre `MountAgent()` em `build_agents()` dentro de `agents/orchestrator.py`.
3. Se quiser validação automática, adicione checagens no `agents/qa_test_agent.py`.
4. Rode `./scripts/iniciar_projeto.sh`.

## 4. Como Conectar um LLM (Opcional — Gemini / OpenAI / Ollama)

A classe `BaseAgent` já aceita `llm_hook` no construtor (`__init__(self, llm_hook=None)`).
No modo padrão (offline e determinístico), o pipeline funciona **sem internet e sem chave de API**, ideal para compilar em qualquer computador da faculdade. 

O Agente de Narrativa já sabe usar um modelo: ele pede três saudações extras para cada NPC, descarta o que vier fora do formato, e o jogo sorteia uma a cada conversa. Com o [Ollama](https://ollama.com) aberto no computador e um modelo baixado:

```bash
AETHERFALL_LLM_URL=http://localhost:11434 AETHERFALL_LLM_MODEL=nome-do-modelo ./scripts/iniciar_projeto.sh
```

Se o modelo não responder, o pipeline avisa e segue com as falas originais. Para ligar outro agente, passe `hook_from_environment()` no construtor dele em `agents/orchestrator.py` e use `self.llm_hook(pergunta)`. O código fica em `agents/llm.py`.

## 5. Usando os Prompts com Agentes de IA

A pasta `agents/prompts/` contém instruções prontas (`01_map_agent.md` até `05_agentes_extras.md`). Você pode colar cada prompt em um subagente ou chat separado (Antigravity, Gemini, Claude, Cursor) para evoluir um domínio por vez sem bagunçar o resto do projeto.
