---
name: dev-ship
description: Revisa o que falta e entrega uma feature pelo caminho do projeto (gates → PR → merge). Confere diff, segurança, banco e Must-Haves do PLAN.md sem repetir o que o /dev-coding já validou no mesmo código. Não define stack; traz as regras para montar ou acelerar o gate do projeto. Use quando o usuário disser "/dev-ship", "sobe", "ship", "fecha a feature", "abre o PR", "terminei", "pode shippar?", "tá pronto?", "manda pra produção", "bota em produção", "revisa antes de commitar", "o ship está lento", ou quando /dev-coding terminar a última task de um PLAN.md.
---

# /dev-ship — Revisar o que falta e entregar

Pronto é estado provado, não sensação. Esta skill **revisa**; quem roda gates, PR e merge é o comando de entrega do projeto.

## Regras

- **O projeto manda no como.** Comando de entrega, gates, worktree, migration e deploy estão no `CLAUDE.md`/`AGENTS.md` dele. Aqui não há ferramenta nem stack.
- **O pedido define até onde ir.** "Sobe", "ship" e "bota em produção" autorizam o merge. "Abre o PR" autoriza só a PR. "Tá pronto?" e "revisa" autorizam só a revisão. Chamada pelo `/dev-coding`: vale o que o usuário, o plano aprovado ou a regra do projeto autorizou.
- Branch ou worktree isolada. Nunca na principal, nunca force push, nunca merge por fora do caminho do projeto.
- Migration que quebra o que está no ar nunca entra sem "pode" do usuário.

## Passos

1. **Situar:** `git fetch`, commite o que falta (cite a issue) e leia o `AGENTS.md` mais próximo.
   **Já veio validado?** O `## Status Log` do plano traz a linha `validação final ✅` com o commit. Rode `git diff --stat <commit> HEAD -- ':/' ':(top,exclude).plans'`:
   - vazio: pule os passos 2 a 4. Revisar de novo o mesmo código só gasta tempo;
   - mudou algo: faça os passos 2 a 4 só sobre essa diferença. O que veio da principal sem conflito fica com o gate;
   - sem essa linha, ou com nota abaixo de 9,5: faça tudo.
2. **Must-Haves** (se há `.plans/<feature>/PLAN.md`): Truths por execução, Artifacts por conteúdo, Key Links por regex, Demo Script na superfície real. Falhou: conserte e confira de novo.
3. **Diff inteiro, com olhos de revisor:** log de debug, `TODO` novo, código comentado, import e arquivo órfão; `catch` que engole erro, async sem await, borda sem cobertura, paginação.
4. **Segurança, nos arquivos tocados:** segredo no código (inclusive em teste), entrada externa em query, comando ou path sem validação, rota nova sem a permissão que as vizinhas têm, dado sensível em log.
5. **Banco:** classifique cada migration em retrocompatível ou não, e confira colisão de número com a principal e com as branches abertas. Nunca aplique sem "pode".
6. **Entregar:**
   - **Há comando do projeto ou da máquina que faz tudo** (gates → PR → merge)? Use-o, e não rode os gates antes à mão. Só para a PR, e ele também faz merge: não o use; siga o item abaixo.
   - **Não há:** rode `scripts/ship-gates.sh`; se o repo não tem, crie um com as regras de [Gate](#gate-rápido-e-confiável). Depois abra a PR e, se autorizado, faça o merge.
   - Os testes do que você mudou ainda não têm prova? Rode só eles antes: reprovar dentro do gate custa a fila de todos.
   - **Vermelho:** corrija a causa. "É instável" só depois de provar, rodando o teste isolado.
   - Depois do merge, confirme o deploy do jeito que o projeto indica. Merge não é produção.

**Comando `ship`, se a máquina tem um:** roda `scripts/ship-gates.sh`, abre a PR e faz o squash-merge. Saída `0` é entregue. Saída `3` é PR aberta **sem merge** por causa de migration: aplique com "pode" e rode `ship --hold-ok`. Outra saída é reprovado, ou a principal avançou no meio: nesse caso, rode de novo. `--watch` espera o deploy.

## Gate rápido e confiável

Para criar ou acelerar o `scripts/ship-gates.sh`. Ferramenta e stack ficam **nesse arquivo**, nunca nesta skill.

1. **Meça antes.** Cada etapa imprime o próprio tempo. Comece pela maior; ganho de segundos não paga uma troca.
2. **Só o que o diff toca.** Documento sem código não roda gate. Arquivo que muita coisa importa puxa quase todos os testes: se isso se repete, o conserto é desacoplar o arquivo, não cortar teste.
3. **Barato primeiro, independente ao mesmo tempo.** Uma etapa reprovou: encerre as outras e barre a entrega. Deixe uma variável para voltar ao modo em fila, e compare os dois com a máquina em uso normal.
4. **Nada duas vezes.** Tipos conferidos no gate não se conferem de novo no build. Lista fixa de testes não repete os que o diff já puxou.
5. **Trocar de ferramenta exige prova.** Plante erros e confira que a nova acusa os mesmos. Guarde a antiga num comando à parte e rode-a fora da entrega por um tempo, comparando.
6. **Teste que o gate reprova.** Depois de mexer nele, plante uma falha por etapa e confira que a entrega é barrada. Gate que só foi visto verde não foi testado.
7. **Não derrube a máquina.** Respeite o limite de CPU e memória do projeto. O que o gate abre (servidor, build em segundo plano) morre com ele, também quando é interrompido.

Contrato do arquivo: saída `0` verde, `3` verde mas sem merge, outra reprova. Pode receber `SHIP_BASE`, `SHIP_CHANGED` (arquivo com a lista de alterados), `SHIP_LOG` (pasta de logs) e `SHIP_HOLD_OK`.

## Entrega (1 mensagem)

PR #N, título · gates (verde ou vermelho, e o tempo) · revisão (feita agora, ou já validada no commit `<hash>`) · segurança · banco (nenhum, retrocompatível ou pausado) · commit na principal e deploy, ou "sem merge" · follow-ups (0 a 3)

**Modo revisão** ("revisa antes de commitar", "tá pronto?"): só os passos 3 e 4 sobre o diff atual, mais o 2 se há plano. Sem push nem PR.

## Anti-padrões

- ❌ Declarar pronto com teste vermelho "não relacionado" sem provar
- ❌ Pular o demo porque "os testes passam"
- ❌ Inflar o escopo com follow-ups: anote e ofereça outro ciclo
