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

> Regra do dono: até 10 tasks = 1 PR; mais de 10 = no máximo 2 PRs. Tudo validado e em produção de uma vez (1 ship por PR, smokes no fim).

- **PR único** (ou PR-1 / PR-2 por área): <tasks que entram em cada um>

## Affected Areas

- `<path/file>` — <o que muda aqui>
- `<path/file>` — <o que muda aqui>
- `<path/dir>` — <novos arquivos esperados>

---

## Tasks

> `type: debug` → itens viram hipóteses falsificáveis (hipótese / observação / evidência que confirma ou refuta). `type: migration` → tasks viram fases com condições automáticas + rollback obrigatório (nunca pergunta humana). Ver SKILL.md § Variantes.

### task-01: <verb + object — ação clara>

- **type:** `auto` | `tdd`  <!-- sem checkpoint: one-shot do começo ao fim -->
- **effort:** `S` | `M` | `L`  <!-- L provavelmente deveria ser dividida -->
- **slice:** vertical (toca: <camadas: schema, API, UI, ...>)
- **depends_on:** [] | [`task-XX`]
- **rollback:** <OBRIGATÓRIO se toca migration/contrato público/dado de prod — 1 linha de como desfazer; omitir se sem risco>
- **read_first:**
  - `<path>` — <por que ler antes>
  - `<path>` — <convenção do projeto a respeitar>
- **files_modified:**
  - `<path>` (modify)
  - `<path>` (new)
- **action (subtasks):**
  1. <Subtask 1.1: passo concreto, com valores/identificadores exatos>
  2. <Subtask 1.2: passo concreto>
  3. <Subtask 1.3: passo concreto>
- **acceptance:**
  - [ ] `<arquivo>` exporta `<símbolo>` (grep verificável)
  - [ ] `<comando de test>` passa
  - [ ] `<algo medível>` igual a `<valor exato>`
- **must_pass:** `<comando(s) que devem rodar verde no fim>`

### task-02: <verb + object>

- **type:** `tdd`
- **effort:** `M`
- **slice:** vertical (toca: <camadas>)
- **depends_on:** [`task-01`]
- **read_first:**
  - `<path>`
- **files_modified:**
  - `<path>`
- **action:**
  1. <Subtask>
  2. <Subtask>
- **acceptance:**
  - [ ] <critério>
  - [ ] <critério>
- **must_pass:** `<comando>`

---

## Must-Haves (goal-backward verification)

Rodadas no fim por `/dev-coding`. Se qualquer uma falhar, geramos fix-tasks.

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

## Execution (ONE SHOT)

Este plano executa do começo ao fim sem paradas:

1. **Read** este arquivo integralmente + `CLAUDE.md` do projeto
2. Executar as tasks em ordem via `/dev-coding`, sem pedir confirmação, escolha ou verificação humana no meio
3. Decisões já estão fechadas em `## Decisions` — não reabrir durante a execução
4. Marcar `[x]` em `acceptance` à medida que progride; atualizar `## Status Log` no fim
5. Must-Haves validados no fim da mesma tacada — falha gera fix-task executada em seguida, sem novo gate

---

## Status Log

Atualizado por `/dev-coding` durante execução. Não preencher antes.

- <YYYY-MM-DD HH:MM> — task-01 ✅ (commit `<hash>`)
- <YYYY-MM-DD HH:MM> — task-02 in progress
```

---

## Notas para quem escreve o PLAN

- **Contexto vence quantidade.** Melhor 3 linhas de contexto preciso que 30 linhas vagas.
- **Citações > duplicação.** Se CLAUDE.md já tem a convenção, cite (`ver CLAUDE.md § X`) em vez de copiar.
- **Critério verificável > prosa.** Cada `acceptance` deve dar pra checar via grep/test/build sem julgamento humano.
- **`read_first` é proteção.** Executor não modifica arquivo sem entender o estado atual.
- **must_pass dá rede de segurança.** Comando que rodaria em CI — se quebra, a task falhou.
- **Vertical slice preferido.** task-01 = (schema + API + UI + test) de uma fatia da feature, NÃO task-01 = todos os schemas.
- **`draft` até o Approve.** Salve com `status: draft`; só vire `ready` após aprovação explícita — o Approve é o único gate; depois dele, one-shot até o fim.
- **Decisão boa cabe em 1 linha:** escolha + porquê + alternativa descartada. Se precisa de parágrafo, provavelmente são duas decisões.
