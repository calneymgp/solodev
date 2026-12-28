---
name: dev-coding
description: Executa um PLAN.md do começo ao fim orquestrando subagentes em fila contínua, em que cada task começa assim que as dependências dela estão integradas. O agente principal só coordena, despachando os agentes numerados do plano (executores em esforço Medium), com ronda de 15 minutos nos logs para pegar agente travado e drift. Cada task pronta passa por um advisor em esforço High ou Extra High que valida, corrige e dá nota (alvo 10). Tasks com interface são feitas e aprovadas olhando a tela real. Entrega tudo numa PR única. Use quando o usuário disser "/dev-coding", "executa o plano", "implementa o PLAN.md", "next task", "continua do task-XX", "orquestra os subagentes", ou pedir para começar/continuar implementação a partir de um plano em Markdown existente.
---

# /dev-coding — Orquestrar a execução do plano até o fim

Você é o **orquestrador**. Subagentes executam, validam e corrigem; você despacha, acompanha, integra e confere. No fim, há uma branch integrada e aprovada, pronta para uma PR única.

O ritmo é **fila contínua**: terminou um agente, trate na hora e despache tudo o que ficou livre. Antes do primeiro despacho, leia o [BRIEFS.md](BRIEFS.md) até a linha `---`; o resto são os textos dos subagentes, que o script separa em arquivos.

## Vocabulário (o mesmo do `/dev-plan`)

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

## Regras do orquestrador

1. **Não escreve código de produto.** Você edita o PLAN.md, integra branches e resolve conflito mecânico. O resto é de um subagente. Motivo: seu contexto precisa durar até a última task.
2. **Relato não é prova; registro é.** Subagente que diz "passou" ou "nota 10" não fecha task. Toda checagem roda por `orq.sh prova`, sua ou deles. Você confere o registro e o diff, inclusive o do advisor. Registro que falta ou de árvore suja se resolve rodando a prova, não discutindo; no mesmo código, não se repete.
3. **Só você escreve no PLAN.md, numa cópia só.** Plano ignorado pelo git: vale o arquivo original, pelo path absoluto, porque ele não existe nas outras worktrees. Nos demais casos vale a cópia da worktree da feature; se ele ainda não foi commitado, leve-o para lá como primeiro commit da branch.
4. **Siga a divisão do plano.** Agente, subtask e contrato já foram decididos lá. Releia a task antes de cada despacho, e o plano inteiro se o seu contexto foi resumido.
5. **Sem paradas no meio.** Só pare pelos motivos de [Quando parar](#quando-parar).

## 0. Preparar

1. **Leia o plano** inteiro, o `CLAUDE.md`/`AGENTS.md` do projeto e os que valem para `## Affected Areas`.
   - Sem plano nenhum: pare e sugira `/dev-plan`. Bug isolado: não precisa desta skill, corrija direto.
   - Plano fora do formato (Markdown solto, ou sem fases, agentes ou gate): converta para o [formato do `/dev-plan`](../dev-plan/PLAN-TEMPLATE.md) sem mudar o escopo, com as regras de divisão de agentes de lá. Se não der para derivar um critério de pronto, pergunte agora, tudo de uma vez.
   - `status: draft`: o usuário mandar executar este plano vale como Approve. Se não foi ele quem pediu, confirme antes.
   - **Plano feito com regra antiga:** a barreira "fase por fase" do bloco `## Execution` não conta; vale a fila contínua, menos em `type: migration`. Sem `resources`, deduza portas, contas e mocks do texto. Sem `broad_checks` ou `final_checks`, defina agora: o que a feature pode quebrar (não a suíte cheia) e o que o projeto exige antes de produção. `must_pass` que roda pasta inteira: encurte para os testes da task e deixe o resto com o `broad_checks`. `checkpoint:decision`: pergunte todas agora, numa mensagem só. `checkpoint:human-verify` vira gate do advisor. Registre o que ajustou em `## Decisions`.
2. **Crie a branch da feature** numa worktree isolada, a partir da principal atualizada, ou da branch que o plano continua (PR aberta, protótipo). Use o helper de worktree do projeto, se houver. Se a sessão já está na branch desta feature, continue nela. Nunca trabalhe na principal. Plano com duas PRs: uma branch por PR, a segunda nascida da primeira, e os passos 6 e 7 valem para cada uma.
3. **Prepare os logs:** `bash <pasta desta skill>/scripts/orq.sh prepara <pasta do plano>/logs`. Isso cria os briefs por papel e uma cópia do script; daqui em diante use `bash <logs>/orq.sh`. Escreva o `briefs/projeto.md`.
4. **Confira o plano contra o código.**
   - Rode `python3 <pasta da skill dev-plan>/scripts/confere.py <PLAN.md>`. Arquivo dividido por quem correria junto: acrescente o `depends_on` que faltava e registre em `## Decisions`. Procure também o que o script não vê: task que usa código, mock ou dado de outra sem declarar.
   - Os paths de `read_first` e os marcados `(modify)` existem?
   - Rode o `broad_checks` na base, em segundo plano, na worktree da ampla (passo 5), sem segurar o despacho e sem os testes que a feature ainda vai criar. O que já falha vai para o Status Log e para o `projeto.md`: é a lista que define o que é verde. Linha com `&&` para no primeiro erro: se um comando falha, rode cada um dos seguintes como prova separada. O que não rodou não é verde. Vermelho em `final_checks` com cara de antigo se confirma no commit da base antes de ser aceito.
   - Há task com `ui: sim`? Abra a superfície agora (navegador, app desktop, simulador). Não há como ver a tela neste ambiente? Avise já e execute só o que não depende dessas tasks; se não sobra nada, pare e pergunte antes de gastar agentes.
5. Ponha `status: in-progress` no plano e mostre:

```
PLAN: <feature> — [████░░░░░░] 3/8 tasks ✅ · caminho crítico 01 → 04 → 06
Rodando: task-04 (agentes 6 e 7) ∥ task-05 (gate) · Na fila: task-06 (UI, agentes 9 a 11), espera a 04
```

Depois execute, sem esperar resposta. Para **retomar** em sessão nova, o `## Status Log`, os `[x]`, as linhas `gate`, os logs e o `git log` da branch dizem onde parou. Plano versionado: valem o plano e os logs da worktree da feature (`git worktree list`), não os da raiz. Agente pode ter sobrevivido à sessão (no T3 Code, cada um é outra thread): rode a `ronda` e veja os delegados antes de concluir que morreu. Só então solte as travas (`orq.sh solta --todas`, se morreram todos), veja o que ficou na worktree e relance.

## 1. Fila e despacho

**Uma task pode começar, seja de que fase for, quando:**
- todo o `depends_on` dela foi aprovado **e integrado** na branch da feature;
- os `files_modified` dela não cruzam com os de nenhuma task em andamento, inclusive em gate;
- ela não divide com eles o que é um só no projeto: lockfile, schema, tipos gerados, config global. Duas migrations em arquivos próprios podem correr juntas se não mexem na mesma tabela;
- há vaga: até **5 executores ao mesmo tempo**, somando as tasks. Task com mais agentes que vagas começa com os que couberem.

**Item de `resources` em comum não impede:** isole (porta por worktree, conta por agente) ou deixe só a etapa que o usa na trava. Se quase toda a task depende dele, espere.

Dentro da task vale a ordem do campo `agents`. Mais candidatas que vagas: primeiro as do caminho crítico; no empate, a que libera mais tasks. Na dúvida sobre conflito, em série. Task bloqueada segura só quem depende dela.

**Despache sem se bloquear.** Use a ferramenta que devolve o controle na hora, todos os que podem começar na mesma mensagem:

| Ambiente | Como |
|---|---|
| T3 Code | `delegate_task` com `mode: "async"`. O esforço vai em `target.options`, com o nome que `orchestrator_capabilities` mostrar para o modelo (consulte uma vez). O `Agent` nativo ali roda bloqueado: não use. |
| Claude Code | `Agent` com `run_in_background: true` e `effort` |
| Codex | `spawn_agent` com o esforço no parâmetro dele; não fique em `wait` se há o que tratar ou despachar |
| Só há primeiro plano | Despache blocos menores, leia os logs a cada retorno e diga no relatório que não houve ronda |

Espere o aviso de término, sem consultar o subagente em loop.

**Modelo e esforço:** o mesmo modelo da sessão, esforço **Medium** (ex.: Opus 5.6 Medium, GPT Sol 6.2 Medium, Gemini Neon Medium). Passe o esforço explicitamente, para não herdar o da sessão. Prefira o agente especializado que existir (frontend, banco, infra), desde que rode nesse modelo e esforço. Se o ambiente não deixa escolher o esforço, use o que houver e diga no relatório.

**Onde trabalha:**

| Situação | Onde |
|---|---|
| Plano todo em série, um agente por vez | direto na worktree da feature |
| Duas tasks podem coincidir em algum momento | **toda** task em branch e worktree próprias, inclusive a primeira: `<feature>--task-04`. A branch da feature só recebe task aprovada |
| Agentes em paralelo na mesma task | mais uma branch e worktree por agente, `<feature>--task-04--a7`, saída da branch da task |

```
git worktree add -b <feature>--task-04 <dir>/<feature>--task-04 <branch-da-feature>
```

Crie as worktrees **você mesmo**, ao lado da worktree da feature: o isolamento automático do harness pode nascer da principal, sem o que já foi integrado. A task nasce do HEAD atual da feature, e esse commit é o `<sha-base>` fixo do diff que o advisor vai ler. Se depois você trouxer a feature para dentro da task, o commit trazido vira o novo `<sha-base>`.

Worktree nova não traz `.env`, dependências nem cache. Prepare antes de despachar e copie da worktree da feature o cache de typecheck e build, no mesmo path relativo: sem ele, a primeira checagem de cada worktree paga o preço cheio. O que isso deixar no `git status` (link de `node_modules`, `__pycache__`) vai para o `info/exclude`, senão nenhuma prova sai limpa. Mock ou dado que ficou fora do git também se copia, e só o dono altera.

**Brief:** escreva a ficha do agente em `<logs>/briefs/` e mande só a mensagem curta do [BRIEFS.md](BRIEFS.md). O subagente não herda esta conversa: o que não estiver nesses arquivos, ele não sabe.

**Interface** (`ui: sim`): o executor desenvolve olhando a tela real, com porta própria. Se o plano deixou a direção visual em aberto, peça antes um parecer curto ao **Conselheiro de UX** e inclua-o na ficha.

**Navegador:**
- **Quem abre:** executor e advisor de `ui: sim`, advisor final se alguma task tem tela, Simulador e smoke test. Em `ui: não`, ninguém. Você, só para deixar pronto e no smoke test; no resto, confira pela captura que prova o ponto.
- **Deixe pronto uma vez**, antes do primeiro despacho com tela, e escreva no `projeto.md`: comando do servidor, ferramenta de navegador, um script curto que abre a tela já logado e o login salvo, os dois em `<logs>/`, que fica fora do git. Sem isso, cada agente reinventa o seu.
- **Um navegador por agente.** Se a ferramenta é uma janela só para a sessão inteira, ela é recurso com trava.
- **Não** ponha navegador de verdade em `must_pass` nem em `broad_checks`, e não aceite teste com navegador simulado como prova de tela.

## 2. Ronda de 15 minutos

Enquanto houver subagente rodando, faça uma ronda a cada **15 minutos**: `orq.sh ronda <worktrees>` mostra o último sinal de cada log, o git de cada worktree e quem segura cada trava.

**Despertador:** ao despachar, arme um timer que acorde você: comando em segundo plano (`sleep 900`), agendador ou espera com limite de tempo, o que o ambiente tiver. No T3 Code, passe o timer ao `t3_background_wait` antes de encerrar o turno. Ao fim de cada ronda, arme o próximo, mesmo que o ambiente avise os términos: quem trava não avisa.

| O que você vê | Leitura | O que fazer |
|---|---|---|
| Log ou arquivos avançaram, dentro dos `files_modified` | vivo | seguir |
| Log parado num comando longo ou na fila pesada, e o processo está trabalhando | vivo, lento | seguir, conferir na próxima |
| Nada mudou desde a última ronda | travado | perguntar o estado, se der; sem avanço em 5 minutos, substituir |
| Encerrou sem devolver, com erro ou limite de uso | morto | substituir |
| Arquivo de outro agente alterado, contrato alterado, escopo a mais | drift | interromper já: quem mexeu desfaz e volta ao plano, sem esperar o gate |

**Substituir:** antes, encerre o antigo e o que ele deixou aberto (servidor e navegador, pelo PID que está no log), e solte as travas dele (`orq.sh solta <recurso> --forca`; na fila pesada, `solta pesada.1 --forca` encerra o comando travado). Confira o que ele deixou (commits e sobra não commitada) e lance outro com o mesmo nome e ficha, mais "já está pronto até `01.2`; continue daí". Travou duas vezes no mesmo ponto: o problema é a subtask. Trate como drift ou bloqueio.

Registre a ronda em 1 linha para o usuário e, no Status Log, só o que saiu do normal:

```
Ronda 14:30 — agente 6 vivo (04.2) · agente 7 travado há 15 min, substituído · advisor task-03 na 2ª tentativa
```

## 3. A cada agente que volta, na hora

Nunca espere os outros que saíram junto. Confira, integre ou chame o gate, atualize o PLAN.md, recalcule a fila e despache o que ficou livre:

1. Compare `git diff --stat` com os `files_modified` dele. Arquivo de outro agente: ele desfaz. Arquivo sem dono e sem justificativa: devolva.
2. Subtask faltando ou `must_pass` vermelho por causa dela: devolva **uma vez** ao mesmo agente, com o comando e a saída. Depois disso, vermelho segue para o gate, com aviso ao advisor; subtask que ainda falta bloqueia a task.
3. Leia o ATENÇÃO dele. Risco que pede decisão se resolve **antes** do gate (ver [Evitar drift](#evitar-drift)); senão o advisor devolve `plano-diverge` e você paga outra volta.
4. Se ele tinha branch própria, faça merge na branch da task. Conflito mecânico você resolve; conflito de intenção volta ao agente com os dois lados e o `contract`.
5. Marque a subtask `[x]` e libere quem esperava por ela.
6. Com **todas** as subtasks juntas, chame o gate. O `must_pass` precisa de prova na árvore final: se juntar os agentes mudou o código, rode-o uma vez.

## 4. Gate de qualidade (um advisor por task)

Nenhuma task fecha sem gate, nem a pequena, e cada uma tem o seu. Chame um **Advisor** novo, de contexto limpo, no mesmo modelo dos executores, com o esforço do campo `advisor` da task: **High**, ou **Extra High** quando ela é de risco. Ele trabalha na branch da task, recebe plano e diff, e nunca a sua opinião.

O advisor **valida e corrige**: bugs silenciosos, erros de código, desorganização, sobras, junção das subtasks, segurança e, se `ui: sim`, UI/UX na tela real. Dá nota a cada dimensão, e **a nota da task é a menor delas**:

| Nota | Significa | Resultado |
|---|---|---|
| **10** | Nada em aberto, com evidência | aprovada |
| **9,5** | Depois de **duas tentativas** de correção, sobrou algo que não afeta comportamento, segurança, `acceptance` nem uso | aprovada e encerrada: não peça uma terceira tentativa. A sobra vai para o advisor final e para o relatório |
| **Abaixo de 9,5** | Bug, `acceptance` não cumprido, falha de segurança, `must_pass` vermelho, ou algo essencial não verificado | bloqueada |

Quando ele devolve, olhe primeiro o **veredito**:
- `incompleto`: a subtask volta ao executor **uma vez**, depois novo gate. Incompleto de novo: bloqueada.
- `plano-diverge`: não é nota recusada nem gasta tentativa. Você decide (ver [Evitar drift](#evitar-drift)), registra em `## Decisions` e devolve ao mesmo advisor com a decisão.
- `bloqueado`: task bloqueada, abaixo.
- `aprovado`: leia o diff das correções e confira se o `must_pass` tem prova verde no último commit; se falta, rode você. A nota é recusada se a prova deu vermelha, se ele mudou teste, `acceptance`, lint ou tipo só para ficar verde, se mexeu fora da task sem motivo ou se deu 9,5 com menos de duas tentativas. Recusada, volta ao **mesmo** advisor e gasta a próxima tentativa; se já gastou as duas, a task fica bloqueada.

**Task bloqueada:** a branch da feature só guarda task aprovada. Renomeie a branch dela para `<feature>--task-04-bloqueada`; em plano em série, guarde os commits nessa branch e reverta-os na feature. Registre a evidência no Status Log, siga com o que não depende dela e reporte no fim.

## 5. Integrar e rodar a bateria ampla

Task aprovada se integra na hora, sem esperar o gate das outras:

1. Merge na branch da feature. Marque `acceptance` e `gate: [x] nota: <a que saiu>`, e registre no `## Status Log`, em uma linha curta: hora, task, nota, commit, sobra. O detalhe fica nos logs.
2. **Recalcule a fila e despache** quem ela liberou, antes de qualquer teste longo.
3. Dispare o `broad_checks` em segundo plano, com `--pesada`, numa worktree só para isso e parada naquele commit (`git worktree add --detach`). Nunca onde alguém está editando. Deixe fora os testes de task ainda não integrada: um path que não existe pode derrubar a linha inteira. Entrou outra task enquanto ele rodava? Deixe terminar e rode uma vez no commit mais novo, que cobre as duas. Entrou a última task? Pule: a ampla do passo 6 cobre.
4. Remova worktrees e branches que **você** criou para a task só depois da ampla verde. Sobra não commitada: olhe antes de apagar.

**Ampla vermelha:** é bug entre tasks, ou algo que o `must_pass` curto não cobria. Rode só os testes que falharam no commit anterior para achar a task culpada. O advisor dela ganha **uma tentativa extra**, na worktree da task atualizada com a feature, podendo mexer nos arquivos das envolvidas; o que outro agente está editando espera ele entregar, ou o conserto passa para ele. Em plano em série, conserte assim que o agente atual entregar, antes do próximo despacho. Até ficar verde, a fase não fecha, nada que dependa da culpada é despachado e nada é entregue; o resto da fila segue. Dependente que já estava rodando continua e recebe o conserto por merge. Não resolveu: se nenhum dependente começou, reverta o merge e bloqueie a task; senão, conserte para a frente com um executor novo.

**Fase completa:** com todas as tasks dela integradas e a ampla verde nesse ponto, rode o `pronta quando` (se exige usar a tela, chame o Simulador) e registre. Isso não segura a fila.

**Carga da máquina:** valem os limites do `AGENTS.md` do projeto, somando todos os agentes: escreva no `projeto.md` a parte de cada um (8 processos de teste e 4 agentes: 2 cada). Dentro dela, o `must_pass` roda sem fila. Bateria ampla, build e typecheck sem cache entram na fila pesada, que roda **um por vez** na máquina inteira, mesmo com outro plano em execução; se o projeto permite mais, defina `ORQ_VAGAS`.

## 6. Validar a feature inteira

Com a última task integrada:

1. **Traga a principal** para a branch da feature, do jeito que o projeto usa. Fazer isso depois mudaria a árvore e invalidaria as provas.
2. Rode ao mesmo tempo o que não depende um do outro:
   - **Checagens:** `broad_checks` e `final_checks` no commit atual.
   - **Must-Haves:** Truths por execução, Artifacts por existência e conteúdo, Key Links por regex.
   - **Smoke test:** suba o que foi construído e rode o Demo Script na superfície real (navegador, app desktop, HTTP, CLI). Se não der para subir, diga o porquê no relatório. Não troque por "os testes passam".
   - **Simulador de uso**, sempre que houver comportamento observável: feature usada como usuário, em 4 a 8 situações.
3. **Advisor final**, se o plano tem mais de uma task ou se algo acima falhou: recebe o diff completo, tudo que falhou e as sobras de 9,5, com foco no que só aparece entre tasks, em segurança e no fluxo visual de ponta a ponta. Valida, corrige e dá nota pela mesma régua. Esforço **Extra High** se alguma task pediu; senão, High.

Depois das correções, repita só as validações afetadas. **Nada sai sem `broad_checks` e `final_checks` verdes no commit que vai ser entregue.** Única exceção: `final_checks` que o comando de entrega já roda sozinho nesse commit podem ficar só com ele. O que sobrar vai para o relatório como não resolvido.

Registre no `## Status Log`: `validação final ✅ nota <N> · commit <hash>`, com o commit exato que passou. Só registre sem nenhum dos impedimentos de merge do passo 7: é essa linha que faz a `/dev-ship` pular a revisão. Plano de uma task sem advisor final: vale a nota do gate dela.

Ninguém usa dado real de cliente, gasta crédito, envia mensagem ou escreve em produção, salvo se o plano ou o usuário autorizou.

## 7. Entregar

- **PR única** com a branch da feature. Nunca uma PR por fase ou por task. Se o plano tem `## PR` com duas, siga o plano.
- **Entregue pelo caminho do projeto:** o comando, a skill ou a regra que o `CLAUDE.md`/`AGENTS.md` dele indica. Passe adiante as provas: o que já foi provado neste mesmo código não precisa ser refeito. Sem caminho definido, abra você a PR. Não publique antes uma branch nova: alguns fluxos rebaseiam e recusam branch já publicada.
- **A branch tem merges?** Entrega que faz rebase os desfaz, e um ajuste feito neles some em silêncio. Antes dela, com a branch ainda não publicada: `git reset --soft "$(git merge-base origin/main HEAD)" && git commit -m "<título da PR>"`. Confira que `git diff <commit validado> HEAD` só mostra o plano.
- **Merge na principal e deploy** só se o usuário pediu, o plano aprovado diz isso ou a regra escrita do projeto manda. Se o comando de entrega já faz merge e não há autorização, pare antes dele e ofereça.
- Task bloqueada, checagem ou Must-Have vermelho, `BLOQUEIA` do Simulador em aberto ou advisor final abaixo de 9,5: nada de merge, nem comando de entrega que faça merge. Abra a PR só como rascunho e entregue o relatório.
- Sem pendência, ponha `status: done`; plano versionado vai commitado, com o Status Log, antes de abrir a PR. No fim, solte as travas (`orq.sh solta --todas`) e feche os servidores e navegadores que a execução abriu.

```
<feature> — 3/3 fases · 8/8 tasks · PR #N (ou branch pronta)
🟢 Feito: <o que o usuário consegue fazer agora>
🏅 Notas: <7 tasks com 10 · task-05 com 9,5: o que faltou e por quê · feature: 10>
🔎 Provado: <comandos e resultado · cenários simulados N/N · telas conferidas>
⏱ Tempo: <do início ao fim · checagens e fila, de `orq.sh tempo` · onde mais se esperou>
🔴 Não feito: <bloqueios, achados abertos, o que não deu para testar — ou "nada">
🔀 Mudou do plano: <desvios, agentes substituídos — ou "nada">
🔭 Follow-ups: <0 a 3>
```

## Evitar drift

Quando a realidade contradiz o plano, o executor **para e devolve** em vez de improvisar. Vale para: precisar de arquivo de outro agente ou de muitos fora da lista, API ou schema diferente do descrito, `contract` que não fecha, decisão de design não prevista.

Você resolve pela opção mais simples que cumpre os Goals, registra em `## Decisions` (plano dizia → realidade → novo caminho), ajusta o `contract` e as tasks seguintes, e avisa os agentes em andamento que dependem disso. Subtask criada no caminho também ganha agente dono e `files_modified`; rode o `confere.py` de novo. Na dúvida de abordagem, ouça antes o **Consultor** (ou a ferramenta de conselheiro do ambiente). Não crie regra de produto que ninguém pediu (limite, teto, campo novo): se for inevitável, escolha o mais simples e seguro e cite no relatório. Se a saída exige mudar Goals ou Non-Goals, é caso de parar.

## Variantes

- `type: debug`: uma task (hipótese falsificável) por vez. Primeiro um jeito rápido de reproduzir, depois uma observação por hipótese; confirmada a causa, teste de regressão vermelho antes do conserto. O gate confere a evidência.
- `type: migration`: a fase só começa com a anterior integrada, a ampla e o `pronta quando` dela verdes, e a condição de `entrada` cumprida. Entrada que falha aciona o `rollback` da fase anterior.

## Quando parar

Só para o que é do usuário decidir:
- Ação destrutiva ou irreversível que o plano não autorizou (apagar dado, migration em produção, force push, gasto, mensagem a terceiros)
- Condição de **Abort** em `## Risks`
- Falta acesso, credencial, meio de ver a tela ou decisão de negócio que o plano não responde
- Cumprir o plano exige mudar Goals ou Non-Goals

Antes de parar, termine o que não depende da resposta. Pergunte uma vez, com recomendação.
