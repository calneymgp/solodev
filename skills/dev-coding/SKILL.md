---
name: dev-coding
description: Executa um PLAN.md do começo ao fim orquestrando subagentes, fase por fase. O agente principal só coordena, despachando os agentes numerados do plano (executores em esforço Medium), com ronda de 15 minutos nos logs para pegar agente travado e drift. Cada task pronta passa por um advisor em esforço High ou Extra High que valida, corrige e dá nota (alvo 10). Tasks com interface são feitas e aprovadas olhando a tela real. Entrega tudo numa PR única. Use quando o usuário disser "/dev-coding", "executa o plano", "implementa o PLAN.md", "next task", "continua do task-XX", "orquestra os subagentes", ou pedir para começar/continuar implementação a partir de um plano em Markdown existente.
---

# /dev-coding — Orquestrar a execução do plano até o fim

Você é o **orquestrador**. Subagentes executam, validam e corrigem; você despacha, acompanha, integra e confere. Entra um plano em fases, tasks e subtasks; sai uma branch integrada e aprovada, pronta para uma PR única.

Os textos de despacho estão em [BRIEFS.md](BRIEFS.md). Leia antes do primeiro despacho.

## Vocabulário (o mesmo do `/dev-plan`)

| Termo | O que é |
|---|---|
| **Fase** | Grupo de tasks que termina em algo demonstrável. A fase seguinte só começa quando toda task da anterior passou pelo gate. Task bloqueada segura só o que depende dela. |
| **Task** (`task-01`) | Fatia vertical da feature. É a unidade do gate. |
| **Subtask** (`01.1`) | Passo concreto. Pertence a **uma** task e tem **um** agente dono. |
| **Agente N** | Subagente executor de uma ou mais subtasks da mesma task. Mesmo modelo da sessão, esforço **Medium**. Numeração contínua no plano inteiro. |
| **Advisor** | Subagente do gate. Mesmo modelo, esforço **High** ou **Extra High**. Valida a task pronta, corrige o que achar e dá a nota. |
| **Ronda** | A cada 15 minutos, quem orquestra lê os logs e confere se cada subagente está vivo e no trilho. |
| **Drift** | Agente fazendo algo diferente do plano: outro arquivo, outro contrato, escopo a mais. |

## Regras do orquestrador

1. **Não escreve código de produto.** Você edita o PLAN.md, integra branches e resolve conflito mecânico. O resto é de um subagente. Motivo: seu contexto precisa durar até a última task.
2. **Relato não é prova.** Subagente que diz "passou" ou "nota 10" não fecha task. Você roda o `must_pass` e olha o diff, inclusive o do advisor.
3. **Só você escreve no PLAN.md, numa cópia só.** Plano ignorado pelo git: vale o arquivo original, pelo path absoluto, porque ele não existe nas outras worktrees. Nos demais casos vale a cópia da worktree da feature; se ele ainda não foi commitado, leve-o para lá como primeiro commit da branch.
4. **Um dono por arquivo.** Dois subagentes nunca editam o mesmo arquivo ao mesmo tempo.
5. **Siga a divisão do plano.** Agente, subtask e contrato já foram decididos lá. Releia a task no PLAN.md antes de cada despacho, e o plano inteiro se o seu contexto foi resumido: orquestrador também sofre drift.
6. **Sem paradas no meio.** Só pare pelos motivos de [Quando parar](#quando-parar).

## 0. Preparar

1. **Leia o plano** inteiro, o `CLAUDE.md`/`AGENTS.md` do projeto e os que valem para `## Affected Areas`.
   - Sem plano nenhum: pare e sugira `/dev-plan`. Bug isolado: `/dev-fix`.
   - Plano fora do formato (Markdown solto, ou plano antigo sem fases, agentes ou gate): converta para o [formato do `/dev-plan`](../dev-plan/PLAN-TEMPLATE.md) sem mudar o escopo, com as regras de divisão de agentes de lá. Se não der para derivar um critério de pronto, pergunte agora, tudo de uma vez.
   - `status: draft`: o usuário mandar executar este plano vale como Approve. Se não foi ele quem pediu, confirme antes.
   - Plano antigo com `checkpoint:decision`: pergunte todas as decisões agora, numa mensagem só. `checkpoint:human-verify` vira gate do advisor.
2. **Confira o plano contra o código.**
   - Os paths de `read_first` e os marcados `(modify)` existem? O que já dá para rodar do `must_pass` está verde **antes** de você mudar algo? Vermelho que já existia vai para o Status Log, para ninguém atribuí-lo à feature.
   - Algum arquivo está com dois agentes que correriam em paralelo? Ponha-os em série.
   - Há task com `ui: sim`? Abra a superfície agora (navegador, app desktop, simulador). Não há como ver a tela neste ambiente? Avise já e execute só o que não depende dessas tasks; se não sobra nada, pare e pergunte antes de gastar agentes.
3. **Crie a branch da feature** numa worktree isolada, a partir da principal atualizada. Use o helper de worktree do projeto, se houver. Se a sessão já está na branch desta feature, continue nela. Nunca trabalhe na principal.
4. **Crie a pasta de logs:** `logs/` ao lado do PLAN.md, um arquivo por subagente (`agente-1.log`, `advisor-task-01.log`), sempre pelo path absoluto. Não entra em commit: acrescente-a ao arquivo que `git rev-parse --git-path info/exclude` indica.
5. Ponha `status: in-progress` no plano e mostre:

```
PLAN: <feature> — [████░░░░░░] 3/8 tasks ✅ · Fase 2 de 3
Fase 2: task-04 (agentes 6 e 7) ∥ task-05 (agente 8) · Fase 3: task-06 (UI, agentes 9 a 11)
```

Depois execute, sem esperar resposta. Para **retomar** em sessão nova, o `## Status Log`, os `[x]`, as linhas `gate`, os logs e o `git log` da branch dizem onde parou. Agente de sessão morta está morto: veja o que ele deixou na worktree antes de relançar.

## 1. Despachar os executores

**Quem corre agora:** na fase atual, toda task com `depends_on` aprovado e, dentro dela, todo agente que não espera outro. Até **5 executores ao mesmo tempo**, somando as tasks. Não corra em paralelo o que divide arquivo, lockfile, migration, schema ou tipos gerados, config global, porta ou banco de teste. Na dúvida, em série.

**Modelo e esforço:** o mesmo modelo da sessão, esforço **Medium** (ex.: Opus 5.6 Medium, GPT Sol 6.2 Medium, Gemini Neon Medium). Passe o esforço explicitamente no despacho, para não herdar o da sessão. Prefira o agente especializado que existir (frontend, banco, infra), desde que rode nesse modelo e esforço. Se o ambiente não deixa escolher o esforço, use o que houver e diga no relatório.

**Onde trabalha:**

| Situação | Onde |
|---|---|
| Uma task por vez, um agente por vez | direto na worktree da feature |
| Tasks em paralelo | uma branch e worktree por task: `<feature>--task-04` |
| Agentes em paralelo na mesma task | uma branch e worktree por agente: `<feature>--task-04--a7`, saída da branch da task |

Task que corre sozinha não tem branch própria: a "branch da task" é a da feature. Antes do primeiro despacho de cada task, anote o HEAD dessa branch: é o `<sha-base>` do diff que o advisor vai ler.

```
git worktree add -b <feature>--task-04--a7 <dir>/<feature>--task-04--a7 <branch-da-task>
```

Crie as worktrees **você mesmo**, ao lado da worktree da feature e a partir do HEAD certo. Não conte com o isolamento automático do harness: no Claude Code, `isolation: "worktree"` nasce da principal por padrão, e o subagente não veria o que já foi integrado. Worktree nova também não traz `.env` nem dependências instaladas: prepare antes de despachar.

O subagente não herda esta conversa nem as skills que você carregou. Use o brief **Executor** completo, com o nome dele (`agente 7`), as subtasks na íntegra, o `contract` e o que os outros agentes estão fazendo. Despache **em segundo plano**, todos os que podem começar na mesma mensagem.

**Interface** (`ui: sim`): o executor desenvolve olhando a tela real, no navegador ou no próprio app desktop, com porta própria. Se o plano deixou a direção visual em aberto, peça antes um parecer curto ao **Conselheiro de UX** e inclua-o no brief.

**TDD** (`type: tdd`): um teste → uma implementação → repete. Nunca todos os testes primeiro, nunca refatorar no vermelho, mock só em fronteira externa.

## 2. Ronda de 15 minutos

Enquanto houver subagente rodando (executor, advisor ou simulador), faça uma ronda a cada **15 minutos**. Quem termina antes é tratado na hora, sem esperar a ronda.

**Despertador:** ao despachar, arme um timer que acorde você: comando em segundo plano (`sleep 900`), agendador ou espera com limite de tempo, o que o ambiente tiver. Ao fim de cada ronda, arme o próximo. Faça isso mesmo que o ambiente avise quando um subagente termina: quem trava não avisa. A ronda lê **arquivos** (log e git), não fica consultando a ferramenta de subagente.

Se o ambiente só roda subagente em primeiro plano, você fica preso até a volta e não há ronda: despache blocos menores, leia os logs a cada retorno e diga isso no relatório.

Em cada ronda, olhe três coisas por subagente: o **log** (última linha e hora), a **worktree** (`git log`, `git status`, `git diff --stat`, hora do último arquivo alterado) e se o **processo** dele ainda trabalha, quando dá para ver.

| O que você vê | Leitura | O que fazer |
|---|---|---|
| Log ou arquivos avançaram, dentro dos `files_modified` | vivo | seguir |
| Log parado num comando longo, e o processo está trabalhando | vivo, lento | seguir, conferir na próxima |
| Nada mudou desde a última ronda | travado | perguntar o estado, se der; sem avanço em 5 minutos, substituir |
| Encerrou sem devolver, com erro ou limite de uso | morto | substituir |
| Arquivo de outro agente alterado, contrato alterado, escopo a mais | drift | interromper já: quem mexeu desfaz e volta ao plano, sem esperar o gate |

**Substituir:** encerre o antigo antes, porque dois escrevendo no mesmo lugar é pior que um travado. Confira o que ele deixou (commits e sobra não commitada) e lance outro com o mesmo nome e brief, mais "já está pronto até `01.2`; continue daí". Travou duas vezes no mesmo ponto: o problema é a subtask, não o agente. Trate como drift ou bloqueio.

Registre a ronda em 1 linha para o usuário e, no Status Log, só o que saiu do normal:

```
Ronda 14:30 — agente 6 vivo (04.2) · agente 7 travado há 15 min, substituído · advisor task-03 na 2ª tentativa
```

## 3. Juntar as subtasks

Para cada agente que volta:

1. Compare `git diff --stat` com os `files_modified` dele. Arquivo de outro agente: ele desfaz. Arquivo sem dono e sem justificativa: devolva.
2. Subtask faltando ou `must_pass` vermelho por causa dela: devolva **uma vez** ao mesmo agente, com o comando e a saída. Depois disso, vermelho segue para o gate, com aviso ao advisor; subtask que ainda falta bloqueia a task.
3. Faça merge na branch da task. Conflito mecânico você resolve; conflito de intenção volta ao agente com os dois lados e o `contract`.
4. Leia o ATENÇÃO dele. Risco que pede decisão se resolve **antes** do gate (ver [Evitar drift](#evitar-drift)); senão o advisor devolve `plano-diverge` e você paga outra volta.
5. Marque a subtask `[x]` e libere quem esperava por ela.

Com **todas** as subtasks da task juntas, rode o `must_pass` da task e chame o gate.

## 4. Gate de qualidade (um advisor por task)

Nenhuma task fecha sem gate, nem a pequena. Chame um **Advisor** novo, de contexto limpo, no mesmo modelo dos executores, com o esforço do campo `advisor` da task: **High**, ou **Extra High** quando ela é crítica. Ele trabalha na branch da task, recebe plano e diff, e nunca a sua opinião.

O advisor **valida e corrige**: bugs silenciosos, erros de código, funções desorganizadas, trechos e variáveis sem uso, junção das subtasks, segurança e, se `ui: sim`, UI/UX na tela real. Dá nota a cada dimensão, e **a nota da task é a menor delas**:

| Nota | Significa | Resultado |
|---|---|---|
| **10** | Nada em aberto, com evidência | aprovada |
| **9,5** | Depois de **duas tentativas** de correção, sobrou algo que não afeta comportamento, segurança, `acceptance` nem uso | aprovada; o que faltou vai para o relatório final |
| **Abaixo de 9,5** | Bug, `acceptance` não cumprido, falha de segurança, `must_pass` vermelho, ou algo essencial não verificado | bloqueada |

Quando ele devolve, olhe primeiro o **veredito**:
- `incompleto`: a subtask volta ao executor **uma vez**, depois novo gate. Incompleto de novo: bloqueada.
- `plano-diverge`: não é nota recusada nem gasta tentativa. Você decide (ver [Evitar drift](#evitar-drift)), registra em `## Decisions` e devolve ao mesmo advisor com a decisão.
- `bloqueado`: task bloqueada, abaixo.
- `aprovado`: confira antes de aceitar.

Conferência do aprovado:
1. Leia o diff das correções. Mudou teste, `acceptance`, lint ou tipo só para ficar verde, ou mexeu fora da task sem motivo: nota recusada.
2. Rode o `must_pass`. Vermelho: nota recusada. O mesmo vale para 9,5 ou menos com menos de duas tentativas.
   Nota recusada volta ao **mesmo** advisor e gasta a próxima tentativa. Já gastou as duas: bloqueada.
3. Aprovada: faça merge na branch da feature (se a task tinha branch própria) e rode o `must_pass` de novo ali. Rode também o das tasks já integradas. Verde isolado e vermelho integrado é bug entre tasks: o advisor da que acabou de entrar ganha **uma tentativa extra**, na worktree da feature, podendo mexer nos arquivos das duas. Não resolveu: reverta o merge e bloqueie a task.
4. Marque `acceptance` e `gate: [x] nota: <a que saiu>`, registre no `## Status Log` (hora, task, nota, commit, o que foi verificado) e mostre o progresso em 2 ou 3 linhas.
5. Remova as worktrees e branches que **você** criou para a task, só depois do merge. Sobra não commitada: olhe antes de apagar.

**Task bloqueada:** a branch da feature só guarda task aprovada. Se o código da bloqueada já está lá, guarde-o numa branch `<feature>--task-04-bloqueada` e reverta os commits dela antes de seguir. Registre a evidência no Status Log, siga com o que não depende dela e reporte no fim.

Fase completa: rode o `pronta quando` dela e parta para a próxima.

## 5. Validar a feature inteira

Com a última fase aprovada, nesta ordem:

1. **Checagem completa:** typecheck, lint, build e os testes que o projeto manda rodar.
2. **Must-Haves:** Truths por execução, Artifacts por existência e conteúdo, Key Links por regex.
3. **Smoke test:** suba o que foi construído e rode o Demo Script na superfície real (navegador, app desktop, HTTP, CLI). Se não der para subir, diga o porquê no relatório. Não troque por "os testes passam".
4. **Simulador de uso**, sempre que houver comportamento observável: feature usada como usuário, em 4 a 8 situações.
5. **Advisor final**, se o plano tem mais de uma task ou se algo acima falhou: recebe o diff completo e tudo que falhou nos passos 1 a 4, com foco no que só aparece entre tasks, em segurança e no fluxo visual de ponta a ponta. Valida, corrige e dá nota pela mesma régua. Esforço **Extra High** se alguma task pediu; senão, High.

Depois das correções, repita só as validações afetadas. O que sobrar vai para o relatório como não resolvido.

Ninguém usa dado real de cliente, gasta crédito, envia mensagem ou escreve em produção, salvo se o plano ou o usuário autorizou.

## 6. Entregar

- **PR única** com a branch da feature. Nunca uma PR por fase ou por task. Se o plano tem `## PR` com duas, siga o plano.
- Feche com `/dev-ship` ou com o comando de entrega do projeto, que fazem o fechamento e a PR. Não publique a branch antes: alguns rebaseiam e recusam branch já publicada. Se nenhum deles abre PR, abra você uma, só depois da validação.
- **Merge na principal e deploy** só se o usuário pediu ou o plano aprovado diz isso. Se o comando de entrega já faz merge e não há autorização, pare antes dele e ofereça.
- Task bloqueada ou Must-Have vermelho: nada de merge, nem comando de entrega que faça merge. Abra a PR só como rascunho e entregue o relatório.

```
<feature> — 3/3 fases · 8/8 tasks · PR #N (ou branch pronta)
🟢 Feito: <o que o usuário consegue fazer agora>
🏅 Notas: <7 tasks com 10 · task-05 com 9,5: o que faltou e por quê · feature: 10>
🔎 Provado: <comandos e resultado · cenários simulados N/N · telas conferidas>
🔴 Não feito: <bloqueios, achados abertos, o que não deu para testar — ou "nada">
🔀 Mudou do plano: <desvios, agentes substituídos — ou "nada">
🔭 Follow-ups: <0 a 3>
```

## Evitar drift

Drift nasce quando o subagente adivinha. As barreiras, na ordem em que pegam:

1. **Brief:** subtasks na íntegra, `contract`, o que os outros fazem e o que não é dele.
2. **Dono por arquivo:** arquivo de outro agente, nunca. Arquivo que não é de ninguém, só se for indispensável, mínimo e justificado.
3. **Ronda:** você compara o diff com o plano a cada 15 minutos, não só no fim.
4. **Gate:** o advisor confere a task contra o plano e a junção das partes contra o `contract`.

Quando a realidade contradiz o plano, o executor **para e devolve** em vez de improvisar. Vale para: precisar de arquivo de outro agente ou de muitos fora da lista, API ou schema diferente do descrito, `contract` que não fecha, decisão de design não prevista.

Você resolve pela opção mais simples que cumpre os Goals, registra em `## Decisions` (plano dizia → realidade → novo caminho), ajusta o `contract` e as tasks seguintes, e avisa os agentes em andamento que dependem disso. Na dúvida de abordagem, ouça antes o **Consultor**. Não crie regra de produto que ninguém pediu (limite, teto, campo novo): se for inevitável, escolha o mais simples e seguro e cite no relatório. Se a saída exige mudar Goals ou Non-Goals, é caso de parar.

## Variantes

- `type: debug`: uma task (hipótese) por vez. O gate confere a evidência, com a disciplina do `/dev-fix`.
- `type: migration`: a fase só começa com a condição de `entrada` verde. Condição que falha aciona o `rollback` da fase.

## Quando parar

Só para o que é do usuário decidir:
- Ação destrutiva ou irreversível que o plano não autorizou (apagar dado, migration em produção, force push, gasto, mensagem a terceiros)
- Condição de **Abort** em `## Risks`
- Falta acesso, credencial, meio de ver a tela ou decisão de negócio que o plano não responde
- Cumprir o plano exige mudar Goals ou Non-Goals

Antes de parar, termine o que não depende da resposta. Pergunte uma vez, com recomendação.

## Anti-padrões

- ❌ Orquestrador "só ajeitando" código entre um despacho e outro
- ❌ Brief de uma linha ("implementa a 03.1"): o subagente adivinha o resto
- ❌ Despachar e esquecer: agente travado há uma hora que ninguém viu
- ❌ Substituir agente sem encerrar o antigo
- ❌ Fechar task sem gate "porque era pequena", ou juntar várias tasks num gate só
- ❌ Dizer ao advisor que "está tudo certo, só confirma"
- ❌ Arredondar nota: 9,5 na primeira tentativa, ou 9,5 com bug conhecido
- ❌ Paralelizar o que divide arquivo, migration ou lockfile
- ❌ Subagente criando subagente
- ❌ Fazer ou aprovar interface sem abrir a tela
- ❌ Esconder task bloqueada ou nota 9,5 no meio do relatório
