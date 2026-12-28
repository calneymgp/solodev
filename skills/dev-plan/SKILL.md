---
name: dev-plan
description: Transforma um BRIEF (ou ideia já discutida) em PLAN.md ONE SHOT organizado em fases, tasks e subtasks, com cada subtask atribuída a um subagente numerado (agente 1, agente 2...) e um gate de qualidade nota 10 por task. Traz critério verificável, vertical slices, dono por arquivo e contrato entre agentes para evitar drift, fila por dependência, must-haves observáveis e validação visual obrigatória quando há interface. Sem código no plano e sem parada humana depois do Approve. Use quando o usuário disser "/dev-plan", "monta o plano", "transforma em plano", "vamos planejar", "quero plano atômico", "one shot", ou pedir para estruturar fases/tasks/subtasks após brainstorming.
---

# /dev-plan — Plano em fases, tasks e subtasks, pronto para subagentes

Esta skill produz `.plans/<feature>/PLAN.md`, um documento auto-suficiente. Uma sessão nova, lendo só esse arquivo e o CLAUDE.md do projeto, executa a feature inteira via `/dev-coding`.

> **ONE SHOT:** depois do Approve único na entrada, nada para no meio para pedir confirmação. O gate de cada task é automático: quem valida e corrige é um subagente, nunca uma pessoa.

## Vocabulário (o mesmo do `/dev-coding`)

| Termo | O que é |
|---|---|
| **Fase** | Marco: grupo de tasks que, juntas, entregam algo demonstrável. Não é barreira: a ordem vem do `depends_on`. Só em `type: migration` a fase seguinte espera a anterior. |
| **Task** (`task-01`) | Fatia vertical da feature. É a unidade do gate. |
| **Subtask** (`01.1`) | Passo concreto. Pertence a **uma** task e tem **um** agente dono. |
| **Agente N** | Subagente executor de uma ou mais subtasks da mesma task. Mesmo modelo da sessão, esforço **Medium**. Numeração contínua no plano inteiro. |
| **Advisor** | Subagente do gate. Mesmo modelo, esforço **High** ou **Extra High**. Valida a task pronta, corrige o que achar e dá a nota. |
| **Ronda** | A cada 15 minutos, quem orquestra lê os logs e confere se cada subagente está vivo e no trilho. |
| **Drift** | Agente fazendo algo diferente do plano: outro arquivo, outro contrato, escopo a mais. |
| **Prova** | Registro de uma checagem: commit, árvore, comando, código de saída e arquivo com a saída. Vale enquanto o código for o mesmo; mexer só na pasta do plano, em `.plans/`, não a invalida. |
| **Verde** | Todos os comandos da linha rodaram e nenhuma falha é nova em relação à base. Compare a lista de falhas, não só o código de saída. |
| **Navegador simulado** | jsdom, happy-dom: imitação de página dentro do teste, sem desenhar nada. Serve para teste de componente. **Não conta como ver a tela.** |
| **Tela real** | Navegador de verdade, app desktop ou simulador de celular, com o produto rodando. É o que `ui: sim` exige. |

## Princípios não-negociáveis

1. **Sem código no plano.** Sem snippets de implementação, sem TypeScript, sem SQL. Apenas: decisões, áreas afetadas, contratos de interface (prosa), critérios de aceite verificáveis. Exceção rara: snippet de tipo/schema/state-machine quando isso encoda a decisão de forma mais precisa que prosa.

2. **Todo plano tem a mesma estrutura.** Fases → tasks → subtasks, com agentes, contrato e gate. Vale para plano pequeno também: ele só tem uma fase e poucos agentes. Subtask solta, sem task ou sem agente dono, é erro de plano.

3. **Tasks atômicas com critério verificável.** Cada task tem `acceptance` que pode ser checada via grep / build / test, não "feito quando funcionar".

4. **Vertical slices.** Cada task corta TODAS as camadas (schema → API → UI → test) em uma fatia fina. Antipadrão: task-01 = todos os models, task-02 = todas as APIs. O mesmo vale para fases: "Fase 1 = banco" não demonstra nada. A divisão por camada só cabe **dentro** da task, entre agentes, com contrato escrito.

5. **Uma aprovação humana na entrada, nenhuma dentro.** O usuário responde `Approve` / `Changes` / `Cancel` uma vez. Depois disso o plano não tem `checkpoint:decision`, `checkpoint:human-verify`, ponto de `/clear` nem `## Reset Protocol`. O que era incerto vira `## Decisions` fechada antes do Approve. Por quê: corrigir granularidade no plano custa 1 turn; parar no meio quebra o one-shot.

6. **Mínimo necessário (Karpathy).** Feature pequena tem 1 fase. Cada task custa pelo menos dois subagentes (executor + advisor), então task que sozinha não demonstra nada se junta à vizinha. Sem milestones, OKRs, sprints ou riscos especulativos.

7. **Decisão sem evidência é chute.** Toda decisão material registra escolha + alternativa descartada + motivo em 1 linha. Por quê: o executor não deve reinventar tradeoffs já feitos, nem descobrir tarde que havia uma opção melhor.

8. **Regra de PRs do dono (11/11/2026, inegociável).** Até 10 tasks = **1 PR só**. Mais de 10 tasks = **no máximo 2 PRs**. Nunca 1 PR por fase, por task nem por "entrega" pequena. Tudo é desenvolvido (em paralelo, se quiser), integrado num branch, validado de uma vez (testes de contrato, tsc, build, advisor final) e vai para produção de uma vez: 1 ship, 1 deploy, smokes no fim. Advisor que sugerir quebrar em mais PRs está fora da regra: registre o risco no plano e mantenha 1–2 PRs. Por quê: plano de 20 tasks em 15 PRs (10–11/11/2026) gastou ~5 h só em fila de ship (16–20 min de gates cada, em série, dividida com outras sessões) e virou a maior dor do ciclo.

## Processo

### 1. Carregue contexto

Em ordem:
1. **Read** `.plans/<feature>/BRIEF.md` se existir → fonte primária
2. **Read** `CLAUDE.md` do projeto + sub-CLAUDEs relevantes (ex.: `src/app/CLAUDE.md`)
3. **Read** glossário/schema/CONTEXT do projeto se aplicável
4. Se não houver BRIEF, faça grilling rápido (3-5 perguntas críticas) — modo `/dev-brainstorm` condensado

Antes de explorar, **mapeie as decisões materiais**: quais escolhas (lib, API, approach, contrato, estratégia de migração) este plano precisa fechar? Só essas entram em `## Decisions` / `## Discovery`. Todo o resto é padrão do projeto ou já está no CLAUDE.md: não documente.

### 2. Explore o codebase (read-only)

Grep + Read das áreas afetadas. Não escreva nada de código ainda — só entenda:
- Padrões atuais (convenções, estilo, testes)
- Pontos de extensão naturais
- Dependências que vão ser tocadas
- Riscos de quebra (migrations, contratos públicos, schemas)

Trate um BRIEF ou plano anterior como navegação, não evidência: verifique no código atual o que eles afirmam antes de assumir como fato.

### 3. Discovery (quando há unknown)

Se há decisão pendente sobre lib / API / approach que o BRIEF não fechou, ativar **discovery curto**:
- 1-3 fontes: docs oficiais > Context7 > web search
- **Fonte conta só se inspecionada.** Resumo de busca, índice ou lista de candidatos localiza a fonte, não completa o research. Abra o conteúdo (doc oficial, repo, spec) e guarde a URL exata.
- Saída na seção `## Discovery` do PLAN com: recomendação + 1-2 alternativas descartadas (com motivo) + nível de confiança (high/medium/low) + URLs inspecionadas
- **Se o conteúdo estiver indisponível** (paywall, 404, fetch falhou): marque a recomendação como `⚠️ condicional` e registre o gap — não invente versão, API ou comportamento

**Quando NÃO fazer discovery:** padrão já estabelecido no projeto, decisão trivial, ou o BRIEF já fechou.

### 4. Quebra em fases, tasks e subtasks

**Fases:** agrupe tasks que, juntas, entregam algo que dá para ver funcionando. Dê à fase o nome desse resultado, não o da camada, e não conte com ela para separar tasks.

**Tasks:**
- **1 task = 1 vertical slice demoável.** Ao completar, algo observável melhorou (mesmo que atrás de feature flag).
- **2 a 8 subtasks por task.** Passou disso, divida a task.
- **`depends_on` é a única fonte de ordem entre tasks.** O que ele não separa vai correr junto, mesmo em fases diferentes. Entram nele, com motivo curto entre parênteses:
  - toda task que produz algo que esta usa de verdade: código, tipo, dado, mock, fixture ou script de teste;
  - toda task sem outra ligação que mexe no mesmo arquivo: `[task-01 (mesmo arquivo)]`. Conte também os de registro compartilhado: inventário, baseline, índice, traduções, lockfile.
- **Mock ou servidor usado por várias telas** tem uma task dona, vai commitado (worktree nova não enxerga o que está fora do git), e as outras dependem dela.
- **Dependência é tudo ou nada.** Só uma subtask precisa da outra task? Mova-a para uma task que espere. Precisa só do formato, não do código? Feche o formato no `contract` de quem produz e não crie dependência.
- **Caminho crítico:** a maior corrente de `depends_on` decide quanto o plano demora. Com 5 tasks ou mais, se ela passa da metade, tente encurtar: separe o arquivo disputado, tire dependência que não é real, divida task `L` cujas partes se demonstram sozinhas. Não deu: diga por quê em 1 linha. Não crie task nem agente só para paralelizar.
- **PRs:** ≤ 10 tasks = 1 PR; > 10 = no máximo 2 (princípio 8). A seção `## PR` diz qual task vai em qual PR; com 2 PRs, divida por área (ex.: back de dados × experiência do agente), nunca por ordem de chegada.

**Subtasks:** passo concreto, com valores e nomes exatos, e os próprios `files_modified`, com path por extenso e arquivo por arquivo. O ID carrega a task: `01.3` é a terceira subtask da `task-01`.

**Campos da task:**
- **read_first:** o que ler antes de editar, com o porquê. Sem isso, o executor muda arquivo sem conhecer o estado atual.
- **type:** `auto` (executor faz fim a fim) ou `tdd` (vale red-green-refactor; heurística: dá pra escrever `expect(fn(in)).toBe(out)` antes de `fn`?). Numa task `tdd` com tela, o ciclo vale para a lógica; a parte visual se confere na tela. Não existe tipo checkpoint.
- **size:** `S` (minutos) | `M` (até ~1h) | `L` (1 sessão; provavelmente deve ser dividida). É o tamanho do trabalho, não o esforço do modelo.
- **ui:** `sim` se toca tela, componente, estilo ou texto visível. Com `sim`, diga **onde ver** (rota, URL, janela do app desktop, simulador), **como abrir** e com que login e dado. Isso obriga executor e advisor a trabalhar olhando a tela real.
- **resources:** o que a task usa e só um agente por vez pode usar: `conta-teste`, `porta-3000`, banco, aparelho, serviço externo. Sem nada: `nenhum`. Prefira isolar (porta por worktree, conta por agente); não dando, declare, e o `/dev-coding` põe em fila só a etapa que usa. Recurso em comum não é motivo de `depends_on`.
- **must_pass:** curto e só da task, com meta de **até 2 minutos**: testes do que ela muda e de quem consome isso diretamente, mais o typecheck se couber. Liste arquivos ou pastas pequenas, nunca a pasta-mãe. Não coube, justifique na linha. O alcance largo é do `broad_checks`.
- **advisor:** `xhigh` só quando um erro causa dano difícil de desfazer: migration ou dado de produção, autenticação ou permissão, dinheiro, envio a terceiros sem revisão humana. Nos demais, `high`. Se mais da metade ficou `xhigh`, reveja uma por uma.
- **rollback:** OBRIGATÓRIO para task que toca migration, contrato público, dado de produção ou config de deploy. 1 linha: como desfazer. Sem risco: omitir o campo.

**Navegador, no plano:** abrir navegador é caro, então cada checagem usa o mais leve que prova o que precisa.

| O que se quer provar | Navegador | Onde entra |
|---|---|---|
| Lógica, banco, API | nenhum | `must_pass` |
| Componente: botão, formulário, modal | simulado | `must_pass` |
| Aparência e fluxo de uma tela | tela real | `acceptance`, como ação → resultado |
| Feature de ponta a ponta | tela real | Demo Script |

- **Não** ponha navegador de verdade em `must_pass` nem em `broad_checks`. Teste automático de navegador que o projeto já exige vai em `final_checks`; suíte nova, só se o usuário pediu.
- **Não** marque `ui: sim` em task que não muda o que se vê, nem crie task só para "testar no navegador": isso é trabalho do agente e do gate.
- O projeto liga o navegador simulado em todo teste? Escreva em `## Constraints` que teste novo de lógica declara ambiente leve. Mudar esse padrão é entrega à parte, não entra na feature.

### 5. Distribua os agentes (é aqui que se evita drift)

Quem decide a divisão é o plano, não o orquestrador na hora. Para cada task:

| Situação | Agentes |
|---|---|
| Subtasks mexem nos mesmos arquivos, ou uma depende da outra | **1 agente** com todas elas. É o padrão. |
| Há blocos independentes, com arquivos separados e contrato claro entre eles | **2 a 5 agentes**, um por bloco |
| Precisaria de mais de 5 | A task está grande: divida |

Dividir tem custo: cada agente relê o contexto, e o drift nasce nas fronteiras. Só divida quando o ganho de tempo é real.

Regras que valem sempre:
1. **Cada subtask tem um agente dono**, e um agente não atravessa tasks.
2. **Cada arquivo tem um dono por vez.** Dois agentes em paralelo nunca listam o mesmo path em `files_modified`. Lockfile, migration, schema, tipos gerados e config global também contam: ficam com um agente só, e os outros esperam por ele.
3. **Ordem explícita.** Cada agente diz se começa já ou de qual agente **da mesma task** ele espera; ordem entre tasks é só do `depends_on`. Agente de tela precisa ver a tela funcionando: ele espera quem cria o dado, ou é o mesmo agente.
4. **`contract` escrito** quando a task tem 2 ou mais agentes, ou quando outra task consome o que esta cria: nomes, paths, formato do dado, erros e quem cria × quem consome. Em prosa, com identificadores exatos. Se dois agentes poderiam entender coisas diferentes, o contrato está incompleto.
5. **Fronteira negativa.** Se for tentador um agente invadir a parte do outro, escreva na subtask o que ele **não** faz.

### 6. Defina as checagens e os Must-Haves

**Checagens largas**, escritas uma vez por plano em `## Checks`:
- **broad_checks:** o que a feature inteira pode quebrar: todos os `must_pass` e as pastas que **consomem** o código alterado. Não é a suíte cheia do projeto. Roda depois de cada integração, sem segurar a fila.
- **final_checks:** o que o projeto exige antes de produção: typecheck, lint e build completos. Roda no fim.

Em todos os campos de checagem, junte comandos com `&&`: a linha tem de rodar como está escrita.

**Must-Haves (goal-backward):** o que precisa ser VERDADE quando tudo acabar. 3 categorias enxutas (verificadas no fim da mesma tacada — se alguma falhar, o `/dev-coding` corrige e continua, sem pedir permissão):
- **Truths:** 3 a 5 behaviors observáveis, não 20 (ex.: *"user consegue criar X via UI"*)
- **Artifacts:** arquivos que devem existir com substância real (ex.: `src/foo/bar.ts` > 30 linhas, exporta `[X, Y]`)
- **Key Links:** conexões críticas via regex (ex.: `src/api/route.ts` faz `fetch('/api/x')` — regex `fetch\(['"]/api/x`)

**Demo script:** 3-6 passos para demonstrar a feature funcionando em até 60 segundos (comando + o que observar). Se você não consegue escrever o demo script, a feature não tem critério de pronto observável — volte aos Goals.

Por que isso importa: task ✅ ≠ goal ✅. Uma task "criar componente Chat" pode "completar" criando um placeholder vazio. Must-Haves capturam o que precisa funcionar de verdade.

### 7. Riscos globais (curto, 3-5 linhas)

Além do `rollback` por task, o plano tem UMA seção `## Risks` global:
- Impacto de compatibilidade (o que quebra fora da feature, se algo)
- Condição de abort (quando parar em vez de improvisar — ex.: "se a migration X falhar em staging, abortar, não tentar reparo manual")

Se não há risco sistêmico, escreva `Nenhum — risco isolado por task (ver rollbacks)`. Não invente riscos especulativos.

### 8. Escreva o PLAN.md

Use [PLAN-TEMPLATE.md](PLAN-TEMPLATE.md) como esqueleto. A seção `## Execution` do template é fixa: copie sem alterar, porque é o acordo com o `/dev-coding`. Resultado final em `.plans/<feature>/PLAN.md`, salvo com `status: draft`.

Antes de apresentar, rode `python3 <pasta desta skill>/scripts/confere.py <PLAN.md>`. Ele acha arquivo ou recurso disputado entre tasks e agentes que correm juntos, subtask sem dono, campo faltando e o caminho crítico. ERRO se corrige; aviso se corrige ou se justifica. Depois **releia o arquivo salvo** e cheque o que o script não vê:
- As tasks cobrem os Goals? Cada `acceptance` é verificável? `## Decisions` tem alternativa descartada?
- Task com 2 ou mais agentes tem `contract`? Task com interface diz onde ver, como abrir e com que login, e o agente da tela não corre antes de quem cria o dado?
- Todo código, mock ou dado que uma task consome tem a produtora no `depends_on`? Algum texto do plano contradiz o `depends_on`?
- Algum `must_pass` roda pasta inteira? O `broad_checks` cobre quem consome o código alterado?
- Task de risco tem `rollback`, e cada `xhigh` tem motivo?

Não apresente um plano que você não auditou.

### 9. Quiz + aprovação (1 turn)

Apresente ao usuário em 1 mensagem:
- Fases, com as tasks de cada uma (título + size + agentes + 1 linha do que faz)
- Total de subagentes (executores, um advisor por task, simulador e advisor final) e o caminho crítico: é o que o plano vai custar e demorar
- Decisões materiais fechadas (1 linha cada)
- Pergunta: *"Granularidade ok? Alguma task deveria ser dividida ou fundida? Algum critério de aceite que vai falhar como `must_pass`?"*

E finalize pedindo explicitamente: **`Approve` / `Request changes` / `Cancel`**.

Depois pare. Não execute nenhuma task, não edite código, não rode comandos de implementação até o Approve explícito. Em `Request changes`, revise, re-audite e apresente de novo. Em `Cancel`, pare. No Approve, vire o frontmatter para `status: ready` e entregue o próximo passo.

## Variantes (quando não é feature)

O template default é implementação. Fases, tasks, subtasks, agentes e gate continuam nos dois casos abaixo; muda só o conteúdo.

**Debug** (`type: debug` no frontmatter): cada task é uma hipótese falsificável, e as subtasks são as observações que a confirmam ou refutam. O gate confere a evidência. Must-Haves viram "reprodução + evidência de causa". Hipótese inconclusiva vira a próxima hipótese, não pergunta ao user.

**Migração/rollout** (`type: migration` no frontmatter): a fase volta a ser barreira: cada uma espera a anterior e ganha uma **condição de entrada** verificável por comando e um `rollback` obrigatório, que diz como desfazer aquela fase. Se a entrada de uma fase falha, o `/dev-coding` executa o `rollback` da anterior sem parar para pedir. `## Risks` ganha monitoramento + impacto visível ao usuário.

Se não é nenhum dos três (feature, debug, migração), o default de feature provavelmente serve — não invente um quarto template sem motivo real.

## Estrutura recomendada do diretório

```
.plans/<feature>/
├── BRIEF.md          (output de /dev-brainstorm — opcional)
├── PLAN.md           (output desta skill — source of truth)
├── DISCOVERY.md      (opcional, quando lib choice precisa de research)
└── logs/             (logs, briefs e provas dos subagentes, escritos pelo /dev-coding; fora do commit)
```

## Critérios de aceite (escrever bem)

Bom critério de aceite:
- ✅ `src/foo/bar.ts` exporta `someFn` (grep verificável)
- ✅ `<test runner> test foo` passa (`npm test`, `pytest tests/foo`, `cargo test foo`, etc.)
- ✅ Endpoint `POST /api/x` retorna 201 com body válido em smoke
- ✅ Migration `2026XX_foo.sql` cria tabela `foo` com PK `id uuid`
- ✅ Na tela `/foo`, clicar em "Fixar" leva o item ao topo e ele continua lá após recarregar (ação → resultado observável)

Mau critério de aceite:
- ❌ "Funciona corretamente"
- ❌ "Está bem implementado"
- ❌ "Sem regressão"
- ❌ "User pode usar a feature"

## Plan Mode interaction

No Plan Mode do Claude Code o processo é o mesmo; só o quiz e o pedido de aprovação saem pelo `ExitPlanMode`.

## Próximo passo

Após Approve (com `status: ready` já virado), diga e pare; quem chama o `/dev-coding` é o usuário, nesta sessão ou numa limpa:

> *"PLAN.md aprovado e salvo em `.plans/<feature>/PLAN.md`. `/dev-coding` vai orquestrar os <N> agentes em fila contínua, com gate nota 10 em cada task, até o fim e sem paradas."*
