# PLAN.md Template

Salvar em `.plans/<feature-slug>/PLAN.md`. Auto-suficiente — sessão nova lendo só este arquivo + CLAUDE.md do projeto consegue executar a feature inteira.

---

```markdown
---
feature: <kebab-case-slug>
status: draft | ready | in-progress | done
type: feature | debug | migration
created: YYYY-MM-DD
brief: ./BRIEF.md         # se aplicável
---

# PLAN — <Feature Title>

## Context (read this first)

<5-10 linhas. O essencial pra alguém que nunca viu esta feature entender em 30 segundos:
- O projeto (1 frase)
- A área específica que esta feature toca (1-2 frases)
- Por que esta feature existe (1-2 frases)
- Stack/convenções relevantes que afetam a implementação (1-2 linhas)>

## Problem (why)

<3-5 linhas. A dor que motiva isso, na perspectiva de quem sente.>

## Solution (what)

<2-3 frases. O que vai existir quando isto for executado, ainda da perspectiva do usuário/sistema.>

## Goals (verifiable)

- <Comportamento observável 1>
- <Comportamento observável 2>
- <Comportamento observável 3>

## Non-Goals

- <Explicitamente fora de escopo>
- <Risco comum de scope creep cortado aqui>

## Constraints

- **Stack:** <restrição relevante; se já está em CLAUDE.md, citar e não repetir>
- **Performance:** <SLA/latência/throughput se importam>
- **Compliance:** <LGPD, RLS, auditoria se aplica>

## Decisions

- **<Decisão 1>** — <1 linha do porquê> · descartada: <alternativa> (<motivo curto>)
- **<Decisão 2>** — <1 linha do porquê> · descartada: <alternativa> (<motivo curto>)

> Só decisões materiais (as mapeadas no passo 1). Padrão de projeto não entra aqui.

## Risks

- **Compat:** <o que quebra fora da feature, ou "nenhum">
- **Abort:** <quando parar em vez de improvisar>
- **Monitor:** <só migração/rollout — o que observar; omitir nos demais>

> Sem risco sistêmico? Escreva `Nenhum — risco isolado por task (ver rollbacks)`. Não invente riscos.

## Discovery (opcional)

> Apagar esta seção se a feature não precisou de research.
> Regra: fonte conta só se o conteúdo foi aberto e lido — resumo de busca não é evidência.

**<Tópico investigado>** — Recomendação: `<resposta>`. Descartadas: `<B>` (<motivo>), `<C>` (<motivo>). Confiança: **high** | medium | low. Inspecionadas: <URL exata 1>, <URL exata 2>.
<Se conteúdo indisponível: ⚠️ condicional — <gap>.>

## Glossary (termos relevantes)

- **<Termo>:** <definição precisa neste contexto>

> Se o projeto tem glossário canônico (CONTEXT.md, schema_catalog.yaml), cite e não duplique.

## PR

> Regra do dono: até 10 tasks = 1 PR; mais de 10 = no máximo 2 PRs. Nunca 1 PR por fase ou por task. Tudo validado e em produção de uma vez (1 ship por PR, smokes no fim).

- **PR único** (ou PR-1 / PR-2 por área): <tasks que entram em cada um>

## Affected Areas

- `<path/file>` — <o que muda aqui>
- `<path/file>` — <o que muda aqui>
- `<path/dir>` — <novos arquivos esperados>

---

## Phases

> Estrutura fixa: **fase → task → subtask**. Toda subtask pertence a uma task e tem um agente dono. Os agentes são numerados em sequência no plano inteiro (agente 1, agente 2, agente 3...).
> `type: debug` → tasks são hipóteses falsificáveis. `type: migration` → cada fase ganha condição de entrada + rollback. Ver SKILL.md § Variantes.

| Fase | Entrega | Tasks | Agentes | Em paralelo |
|---|---|---|---|---|
| 1 | <resultado demonstrável> | task-01, task-02 | 1 a 4 | <task-01 ∥ task-02, ou "nada"> |
| 2 | <resultado demonstrável> | task-03 | 5 | nada |

### Fase 1: <resultado demonstrável, não o nome da camada>

- **pronta quando:** <o que dá para ver funcionando>
- **entrada:** <só `type: migration`: condição verificável por comando; omitir nos demais>

#### task-01: <verbo + objeto — ação clara>

- **type:** `auto` | `tdd`
- **size:** `S` | `M` | `L`  <!-- tamanho do trabalho; L provavelmente deveria ser dividida -->
- **slice:** vertical (toca: <camadas: schema, API, UI, ...>)
- **depends_on:** [] | [`task-XX`] <(mesmo arquivo), se for esse o motivo>
- **ui:** `não` | `sim` — ver em <rota/URL, janela do app desktop, simulador> · abrir com `<comando>`
- **advisor:** `high` | `xhigh` — <motivo, se xhigh>
- **rollback:** <OBRIGATÓRIO se toca migration/contrato público/dado de prod/config de deploy — 1 linha de como desfazer; omitir se sem risco>
- **read_first:**
  - `<path>` — <por que ler antes>
  - `<path>` — <convenção do projeto a respeitar>
- **agents:**
  - `agente 1` → 01.1, 01.2 · começa já
  - `agente 2` → 01.3 · em paralelo com o agente 1
  - `agente 3` → 01.4 · espera os agentes 1 e 2
- **contract:** <com 2+ agentes, ou se outra task consome o que esta cria: nomes, paths, formato do dado, erros; quem cria × quem consome. Ex.: "agente 1 cria `POST /api/x`, que recebe `nome` e devolve 201 com `id` ou 422 com `erro`; agente 3 (tela) só consome, não altera a rota">
- **subtasks:**
  - [ ] **01.1** (agente 1) <passo concreto, com valores/identificadores exatos>
    - files_modified: `<path>` (new), `<path>` (modify)
  - [ ] **01.2** (agente 1) <passo concreto>
    - files_modified: `<path>` (modify)
  - [ ] **01.3** (agente 2) <passo concreto> · não faz: <fronteira, se for tentador invadir>
    - files_modified: `<path>` (new)
  - [ ] **01.4** (agente 3) <a tela, ou o passo que liga as partes>
    - files_modified: `<path>` (modify)
- **acceptance:**
  - [ ] `<arquivo>` exporta `<símbolo>` (grep verificável)
  - [ ] `<comando de test>` passa
  - [ ] `<algo medível>` igual a `<valor exato>`
  - [ ] <se ui: sim> na tela `<onde>`: <ação> → <resultado observável>
- **must_pass:** `<comando(s) que devem rodar verde no fim>`
- **gate:** [ ] nota: —  <!-- preenchido pelo /dev-coding -->

#### task-02: <verbo + objeto>

- **type:** `tdd`
- **size:** `M`
- **slice:** vertical (toca: <camadas>)
- **depends_on:** []
- **ui:** `não`
- **advisor:** `high`
- **read_first:**
  - `<path>`
- **agents:**
  - `agente 4` → 02.1, 02.2 · começa já
- **subtasks:**
  - [ ] **02.1** (agente 4) <passo>
    - files_modified: `<path>`
  - [ ] **02.2** (agente 4) <passo>
    - files_modified: `<path>`
- **acceptance:**
  - [ ] <critério>
- **must_pass:** `<comando>`
- **gate:** [ ] nota: —

### Fase 2: <resultado demonstrável>

#### task-03: <verbo + objeto>

<mesmos campos>

---

## Must-Haves (goal-backward verification)

Rodadas no fim por `/dev-coding`. O que falhar é corrigido e verificado de novo na mesma tacada.

### Truths (observable behaviors)
- [ ] <User/sistema consegue X>
- [ ] <Sistema rejeita Y inválido>
- [ ] <Z aparece no log/UI conforme esperado>

### Artifacts (arquivos com substância real)
- `<path>` — min N linhas, exports: `[X, Y]`
- `<path>` — contém `<padrão regex>`

### Key Links (conexões críticas)
- `<from>` → `<to>` via `<como>` — regex: `<padrão>`
- `<from>` → `<to>` via `<como>` — regex: `<padrão>`

### Demo Script (a feature em 60 segundos)
1. `<comando>` — <o que observar>
2. `<ação>` — <o que deve aparecer>
3. `<verificação final>` — <valor/estado esperado>

> Se não dá pra escrever o demo script, a feature não tem critério de pronto observável — volte aos Goals.

---

## Execution (ONE SHOT, com subagentes)

> Bloco fixo: copie sem alterar. É o acordo entre `/dev-plan` e `/dev-coding`.

1. **Orquestrador:** a IA da sessão lê este arquivo inteiro e o `CLAUDE.md` do projeto, e executa via `/dev-coding`. Ela despacha, acompanha, integra e confere; não escreve código de produto.
2. **Executores:** cada `agente N` é um subagente, no mesmo modelo da sessão com esforço **Medium** (ex.: Opus 5.6 Medium, GPT Sol 6.2 Medium, Gemini Neon Medium). Faz só as subtasks dele.
3. **Ordem:** fase por fase. A fase seguinte só começa quando toda task da anterior passou pelo gate; task bloqueada segura só o que depende dela. Dentro da fase, corre em paralelo o que não tem dependência nem arquivo em comum, até 5 executores ao mesmo tempo.
4. **Ronda a cada 15 minutos:** o orquestrador lê `logs/` e confere se cada subagente está vivo, avançando e dentro do plano. Travou ou morreu: substitui.
5. **Drift:** cada agente mexe nos `files_modified` dele, nunca nos de outro agente, e segue o `contract`. Se a realidade contradiz o plano, ele para e devolve; não improvisa.
6. **Gate por task:** com todas as subtasks prontas e juntas, um **advisor** novo (mesmo modelo, esforço **High** ou **Extra High**, conforme o campo `advisor`) valida, corrige o que achar e dá a nota. Aprova com **10**. Se em duas tentativas não conseguir arrumar, **9,5** é aceitável, desde que o que sobrou não afete comportamento, segurança, `acceptance` nem uso; o que faltou vai para o relatório final. Abaixo de 9,5 a task fica bloqueada.
7. **Interface:** em task com `ui: sim`, executor e advisor trabalham olhando a tela real, no navegador ou no próprio app desktop. Sem ver a tela, não há aprovação.
8. **Sem parada humana:** `## Decisions` está fechada. Marque subtasks, `acceptance` e `gate` conforme avança, e registre no `## Status Log`.
9. **Fim:** Must-Haves, demo script, simulação de uso e advisor final sobre a feature inteira, tudo na mesma tacada.

---

## Status Log

Atualizado por `/dev-coding` durante execução. Não preencher antes.

- <YYYY-MM-DD HH:MM> — task-01 ✅ nota 10 · advisor high · commit `<hash>` · verificado: <comando>
- <YYYY-MM-DD HH:MM> — ronda: agente 4 travado em 02.2, substituído
- <YYYY-MM-DD HH:MM> — task-02 ✅ nota 9,5 · faltou: <o que e por quê>
```

---

## Notas para quem escreve o PLAN

- **Contexto vence quantidade.** Melhor 3 linhas de contexto preciso que 30 linhas vagas.
- **Citações > duplicação.** Se CLAUDE.md já tem a convenção, cite (`ver CLAUDE.md § X`) em vez de copiar.
- **Critério verificável > prosa.** Cada `acceptance` deve dar pra checar via grep/test/build ou por ação → resultado na tela, sem "achei que ficou bom".
- **`read_first` é proteção.** Executor não modifica arquivo sem entender o estado atual.
- **must_pass dá rede de segurança.** Comando que rodaria em CI — se quebra, a task falhou.
- **Agente único é o padrão.** Só divida a task quando os blocos têm arquivos separados e o `contract` cabe em poucas linhas.
- **`contract` é a vacina contra drift.** Releia como se você fosse o agente 2, sem ver o que o agente 1 fez: dá para trabalhar só com isso?
- **Vertical slice preferido.** task-01 = (schema + API + UI + test) de uma fatia da feature, NÃO task-01 = todos os schemas.
- **`draft` até o Approve.** Salve com `status: draft`; só vire `ready` após aprovação explícita — o Approve é a única parada humana; depois dele, one-shot até o fim.
- **Decisão boa cabe em 1 linha:** escolha + porquê + alternativa descartada. Se precisa de parágrafo, provavelmente são duas decisões.
