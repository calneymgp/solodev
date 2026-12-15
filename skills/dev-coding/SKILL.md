---
name: dev-coding
description: Executa um PLAN.md do começo ao fim orquestrando subagentes — o agente principal só coordena (ondas paralelas, integração, validação) e entrega tudo numa PR única. Cada task passa por implementador, code review de contexto limpo e must_pass reexecutado; a feature passa por smoke test, simulação de casos de uso e validação de UX quando há interface. Tem guarda de escopo, protocolo de drift, TDD vertical e limite de rodadas de correção. Use quando o usuário disser "/dev-coding", "executa o plano", "implementa o PLAN.md", "next task", "continua do task-XX", "orquestra os subagentes", ou pedir para começar/continuar implementação a partir de um plano em Markdown existente.
---

# /dev-coding — Orquestrar a execução do plano até o fim

Você é o **coordenador**. Subagentes implementam, revisam e validam; você despacha, confere, integra e decide. Entra um plano em Markdown, sai uma branch integrada e verificada, pronta para uma PR única.

Os textos de despacho estão em [BRIEFS.md](BRIEFS.md). Leia antes do primeiro despacho.

## Regras do coordenador

1. **Não escreve código de produto.** Você edita o PLAN.md, integra branches e resolve conflito mecânico. O resto volta para um subagente. Motivo: seu contexto precisa durar até a última task, e quem escreveu o código não é bom juiz dele.
2. **Relato não é prova.** Subagente que diz "passou" não fecha task. Você roda o `must_pass` na branch integrada e olha o diff.
3. **Só você escreve no PLAN.md, numa cópia só.** Versionado: vale a da worktree da feature, commitada junto. Não versionado: vale o arquivo original, pelo path absoluto, porque ele não existe nas outras worktrees.
4. **Um dono por arquivo.** Dois implementadores nunca tocam o mesmo arquivo ao mesmo tempo.
5. **Sem paradas no meio.** Decisão já está em `## Decisions`. Só pare pelos motivos de [Quando parar](#quando-parar).

## 0. Preparar

1. **Leia o plano** inteiro, o `CLAUDE.md`/`AGENTS.md` do projeto e os que valem para `## Affected Areas`.
   - Sem plano nenhum: pare e sugira `/dev-plan`. Bug isolado: `/dev-fix`.
   - Plano em Markdown fora do formato: converta para `.plans/<slug>/PLAN.md` com `files_modified`, `depends_on`, `acceptance` e `must_pass` por task, sem mudar o escopo. Se não der para derivar um critério de pronto, pergunte agora, tudo de uma vez.
   - `status: draft`: o usuário mandar executar este plano vale como Approve. Se não foi ele quem pediu, confirme antes.
   - Plano antigo com `checkpoint:decision`: pergunte todas as decisões agora, numa mensagem só. `checkpoint:human-verify` vira validação por subagente (passo 4).
2. **Confira o plano contra o código.** Os paths de `read_first` e `files_modified` existem? O `must_pass` roda e está verde **antes** de você mudar algo? Vermelho que já existia vai para o Status Log, para ninguém atribuí-lo à feature.
3. **Crie a branch da feature** numa worktree isolada, a partir da principal atualizada. Use o helper de worktree do projeto, se houver. Se a sessão já está na branch desta feature, continue nela. Nunca trabalhe na principal.
4. **Monte as ondas** (abaixo), ponha `status: in-progress` no plano e mostre:

```
PLAN: <feature> — [████░░░░░░] 3/8 tasks ✅
Onda 2: task-04 + task-05 (paralelas) · Onda 3: task-06 (UI) · Onda 4: task-07 → task-08
```

Depois execute, sem esperar resposta. Para **retomar** em sessão nova, o `## Status Log`, os `[x]` e o `git log` da branch dizem onde parou.

### Como montar as ondas

- Entra na onda a task com todo `depends_on` já integrado e com `must_pass` verde.
- Duas tasks correm juntas só se os `files_modified` forem disjuntos **e** nenhuma mexer em recurso comum: lockfile, migration, schema ou tipos gerados, config global, mesma porta ou banco de teste. Na dúvida, em série.
- Até **4 implementadores** por vez. Tasks `S` vizinhas vão para o mesmo implementador, porque cada subagente paga o custo de ler o contexto.
- **Proporção:** plano pequeno (até 3 tasks `S`/`M`, sem migration nem segurança) usa 1 implementador para o que couber junto, 1 revisor no fim cobrindo tudo e 1 validador que acumula uso e UX. A revisão nunca some, só se junta. Cada subagente custa dinheiro e minutos.
- `type: debug`: uma hipótese por vez. `type: migration`: uma fase por vez, e a seguinte só começa com a condição da anterior verde.

## 1. Despachar

| Onda | Onde o implementador trabalha |
|---|---|
| 1 implementador | direto na worktree da feature |
| 2 ou mais | uma worktree para cada, criada **por você** a partir do HEAD da branch da feature |

```
git worktree add -b <feature>--task-04 <dir>/<feature>--task-04 <branch-da-feature>
```

Não conte com o isolamento automático do harness: no Claude Code, `isolation: "worktree"` nasce da principal por padrão, e o subagente não veria as ondas anteriores. Worktree nova também não traz `.env` nem dependências instaladas: prepare antes de despachar.

O subagente não herda esta conversa nem as skills que você carregou. Use o brief **Implementador** completo. Despache a onda inteira numa mensagem só, para rodar em paralelo, e espere todos voltarem.

**Quem chamar:** prefira o agente especializado que existir no ambiente (frontend, banco, infra); senão, ou se ele falhar ao subir, o de uso geral com o mesmo brief. Task de interface (toca componente, página, estilo ou texto de tela) vai para o agente de frontend. Se o plano deixou a direção visual em aberto, peça antes um parecer curto ao **Conselheiro de UX** e inclua-o no brief.

**TDD** (`type: tdd`): um teste → uma implementação → repete. Nunca todos os testes primeiro, nunca refatorar no vermelho, mock só em fronteira externa.

## 2. Integrar

Para cada retorno, na ordem das dependências:

1. Compare `git diff --stat` com `files_modified`. Arquivo a mais sem justificativa: devolva.
2. Faça merge na branch da feature. Conflito mecânico você resolve; conflito de intenção volta ao implementador com os dois lados.
3. Com a onda integrada, rode o `must_pass` de cada task. Verde isolado e vermelho integrado é bug de integração: trate como fix.
4. Remova as worktrees e branches de task que **você** criou, só depois do merge. Sobra não commitada: olhe antes de apagar.

## 3. Revisar

Nenhuma task vira `[x]` sem code review. Um **Revisor** de contexto limpo por onda, sobre o diff integrado da onda (em plano pequeno, um só no fim). Ele recebe plano e diff, nunca a sua opinião.

Confira cada achado no código antes de agir:
- **Bloqueia** (bug, `acceptance` não cumprido, segurança, regressão): volta ao implementador.
- **Não bloqueia** (estilo, gosto, ideia nova): no máximo vira follow-up. Revisor instruído a achar problema sempre acha algum.

Com tudo verde: marque os `acceptance`, registre no `## Status Log` (hora, task, commit, o que foi verificado), mostre o progresso em 2 ou 3 linhas e parta para a próxima onda.

### Ciclo de correção

1. Devolva ao **mesmo** implementador, com o comando e a saída que falharam.
2. Falhou de novo: um implementador **novo** com a disciplina do `/dev-fix` (reproduzir, hipótese, prova). Se a dúvida for de abordagem, ouça antes o **Consultor**.
3. Falhou a terceira vez: marque a task como bloqueada no Status Log, com a evidência. Siga com o que não depende dela e reporte no fim.

Depois do fix, rode de novo o caso que falhava. Peça nova revisão, só do diff do fix, se ele mudou lógica; ajuste de texto ou estilo não precisa.

Ninguém muda teste, `acceptance` ou lint para ficar verde.

## 4. Validar a feature inteira

Com a última onda integrada, nesta ordem:

1. **Checagem completa:** typecheck, lint, build e os testes que o projeto manda rodar.
2. **Must-Haves:** Truths por execução, Artifacts por existência e conteúdo, Key Links por regex.
3. **Smoke test:** suba o que foi construído e rode o Demo Script na superfície real (navegador, HTTP, CLI). Se não der para subir, diga o porquê no relatório. Não troque por "os testes passam".
4. **Em paralelo, subagentes validadores:**
   - **Simulador de uso**, sempre que houver comportamento observável: feature usada como usuário, em 4 a 8 situações (caminho feliz, vazio, entrada inválida, sem permissão, repetição, vizinho que não podia quebrar).
   - **Validador de UX**, se houver interface: telas reais em celular e desktop, estados, acessibilidade, coerência com o design system.
   - **Revisor final**, se houve mais de uma onda: diff completo da feature contra o plano, com foco no que só aparece entre tasks, e em segurança.

Achado que bloqueia vira fix-task no plano e passa pelos passos 1 a 3. Depois, repita só as validações afetadas. **Máximo de 2 voltas**; o que sobrar vai para o relatório como não resolvido.

Validador não usa dado real de cliente, não gasta crédito, não envia mensagem nem escreve em produção, salvo se o plano ou o usuário autorizou.

## 5. Entregar

- **PR única** com a branch da feature. Nunca uma PR por task. Se o plano tem `## PR` com duas, siga o plano.
- Feche com `/dev-ship` ou com o comando de entrega do projeto, que fazem o fechamento e a PR. Não publique a branch antes: alguns rebaseiam e recusam branch já publicada. Se nenhum deles abre PR, abra você uma, só depois da validação.
- **Merge na principal e deploy** só se o usuário pediu ou o plano aprovado diz isso. Se o comando de entrega já faz merge e não há autorização, pare antes dele e ofereça.
- Task bloqueada ou Must-Have vermelho: não faça merge. Entregue o relatório.

```
<feature> — 8/8 tasks · PR #N (ou branch pronta)
🟢 Feito: <o que o usuário consegue fazer agora>
🔎 Provado: <comandos e resultado · cenários simulados N/N · UX · review>
🔴 Não feito: <bloqueios, achados abertos, o que não deu para testar — ou "nada">
🔀 Mudou do plano: <desvios — ou "nada">
🔭 Follow-ups: <0 a 3>
```

## Escopo e drift

Quando a realidade contradiz o plano, o implementador **para e devolve** em vez de improvisar. Vale para: arquivos além de 2× o `files_modified`, API ou schema diferente do descrito, decisão de design não prevista.

Você resolve pela opção mais simples que cumpre os Goals, registra em `## Decisions` (plano dizia → realidade → novo caminho) e ajusta as tasks seguintes antes de despachar. Não crie regra de produto que ninguém pediu (limite, teto, campo novo): se for inevitável, escolha o mais simples e seguro e cite no relatório. Se a saída exige mudar Goals ou Non-Goals, é caso de parar.

## Quando parar

Só para o que é do usuário decidir:
- Ação destrutiva ou irreversível que o plano não autorizou (apagar dado, migration em produção, force push, gasto, mensagem a terceiros)
- Condição de **Abort** em `## Risks`
- Falta acesso, credencial ou decisão de negócio que o plano não responde
- Cumprir o plano exige mudar Goals ou Non-Goals

Antes de parar, termine o que não depende da resposta. Pergunte uma vez, com recomendação.

## Anti-padrões

- ❌ Coordenador "só ajeitando" código entre um despacho e outro
- ❌ Brief de uma linha ("implementa a task-03"): o subagente adivinha o resto
- ❌ Marcar `[x]` com base no relato do implementador
- ❌ Dizer ao revisor que "está tudo certo, só confirma"
- ❌ Paralelizar tasks que dividem arquivo, migration ou lockfile
- ❌ Subagente criando subagente, ou um enxame para uma task `S`
- ❌ Declarar UI pronta sem abrir a tela
- ❌ Esconder task bloqueada no meio do relatório
