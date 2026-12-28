---
name: dev-ship
description: Revisa o que falta e entrega uma feature pelo caminho do projeto (gates → PR → merge). Confere diff, segurança, banco e Must-Haves do PLAN.md sem repetir o que o /dev-coding já validou no mesmo código. Não define stack; traz as regras para montar ou acelerar o gate do projeto. Use quando o usuário disser "/dev-ship", "sobe", "ship", "fecha a feature", "abre o PR", "terminei", "pode shippar?", "tá pronto?", "manda pra produção", "bota em produção", "revisa antes de commitar", "o ship está lento", ou quando /dev-coding terminar a última task de um PLAN.md.
---

# /dev-ship — Revisar o que falta e entregar

Pronto é estado provado, não sensação. Esta skill **revisa**; quem roda gates, PR e merge é o comando de entrega do projeto.

## Regras

- **O projeto manda no como.** Comando de entrega, gates, worktree, migration e deploy estão no `CLAUDE.md`/`AGENTS.md` dele. Aqui não há ferramenta nem stack.
- **O pedido define até onde ir:**
  - "sobe", "ship", "manda pra produção", "bota em produção" ou `/dev-ship`: até o merge;
  - "abre o PR", "terminei", "fecha a feature": até a PR, e ofereça o merge;
  - "tá pronto?", "pode shippar?", "revisa": só a revisão.

  Regra escrita do projeto que manda seguir até o merge também autoriza, menos na revisão. Chamada pelo `/dev-coding`, vale o que o usuário, o plano aprovado ou a regra do projeto autorizou.
- Branch ou worktree isolada. Nunca na principal, nunca force push, nunca merge por fora do caminho do projeto.
- Migration que quebra o que está no ar nunca entra sem "pode" do usuário.

## Passos

1. **Situar:** `git fetch`, commite o que falta (cite a issue) e leia o `AGENTS.md` mais próximo. Procure o plano em `.plans/<feature>/PLAN.md`; se `.plans/` está fora do git, ele só existe na worktree principal (`git worktree list`).

   **Já veio validado?** O `## Status Log` do plano traz a linha `validação final ✅` com o commit. Compare o que a feature muda hoje com o que mudava ali (troque `origin/main` pela principal do projeto):
   ```
   diff <(git diff origin/main...<commit> -- ':/' ':(top,exclude).plans') <(git diff origin/main...HEAD -- ':/' ':(top,exclude).plans')
   ```
   - vazio: pule os passos 2 a 4. Revisar de novo o mesmo código só gasta tempo;
   - apareceu diferença: faça os passos 2 a 4 só sobre ela;
   - sem essa linha, ou com nota abaixo de 9,5: faça tudo.
2. **Must-Haves** (se há plano): Truths por execução, Artifacts por conteúdo, Key Links por regex, Demo Script na superfície real. Falhou: conserte e confira de novo.
3. **Diff inteiro, com olhos de revisor:** log de debug, `TODO` novo, código comentado, import e arquivo órfão; `catch` que engole erro, async sem await, borda sem cobertura, paginação.
4. **Segurança, nos arquivos tocados:** segredo no código (inclusive em teste), entrada externa em query, comando ou path sem validação, rota nova sem a permissão que as vizinhas têm, dado sensível em log, e as regras de segurança do próprio projeto (acesso por linha, permissões de banco).
5. **Banco:** classifique cada migration em retrocompatível ou não, e confira colisão de número com a principal e com as branches abertas. Nunca aplique sem "pode".
6. **Entregar:**
   - **O gate existe?** `scripts/ship-gates.sh` (ou o que o projeto usa) precisa existir e ser executável. Sem ele, o comando de entrega pode fazer o merge **sem checar nada**. Falta: crie com as regras de [Gate](#gate-rápido-e-confiável).
   - **A branch tem commit de merge?** Entrega que faz rebase desfaz os merges: um ajuste feito neles some em silêncio, e conflito já resolvido volta. Se a branch ainda não foi publicada, junte tudo num commit antes:
     ```
     git reset --soft "$(git merge-base origin/main HEAD)" && git commit -m "<título da PR>"
     ```
     Use o ancestral comum, como está escrito: `reset` direto na principal apagaria o que entrou nela depois. Repita a comparação do passo 1: tem de dar vazio.
   - Os testes do que você mudou ainda não têm prova? Rode só eles antes: reprovar dentro do gate custa a fila de todos.
   - **Até o merge, e há comando que faz tudo** (gates → PR → merge): use-o, sem rodar os gates antes à mão. **Só até a PR, ou não há comando:** traga a principal, rode o gate à mão (comando abaixo), publique e abra a PR; se autorizado, faça o merge.
   - **Vermelho ou conflito:** corrija a causa e volte ao passo 1, porque o conserto também precisa de revisão. "É instável" só depois de provar, rodando o teste isolado.
   - Depois do merge, confirme o deploy do jeito que o projeto indica. Merge não é produção.

**Comando `ship`, se a máquina tem um:** faz rebase, roda `scripts/ship-gates.sh`, abre a PR (`--title "<título>"`) e faz o squash-merge. `--watch` espera o deploy.

| Saída | Significa | O que fazer |
|---|---|---|
| `0` | entregue. Sem GitHub ou `gh`, só publicou a branch | no segundo caso, avise e abra a PR à mão |
| `3` | PR aberta **sem merge**, por causa de migration | aplique com "pode" e rode `ship --hold-ok` |
| outra | gate reprovado, conflito, ou a principal avançou no meio | corrija, ou só rode de novo se ela avançou |
| push recusado | a branch já estava publicada e o rebase a mudou | apague a branch remota (isso fecha a PR) e rode de novo. Nunca force |

## Gate rápido e confiável

Para criar ou acelerar o `scripts/ship-gates.sh`. Ferramenta e stack ficam **nesse arquivo**, nunca nesta skill.

1. **Meça antes.** Cada etapa imprime o próprio tempo. Comece pela maior; ganho de segundos não paga uma troca.
2. **Só o que o diff toca.** Documento sem código não roda gate. Arquivo que muita coisa importa puxa quase todos os testes: se isso se repete, o conserto é desacoplar o arquivo, não cortar teste.
3. **Barato primeiro, independente ao mesmo tempo.** Uma etapa reprovou: encerre as outras e barre a entrega. Deixe uma variável para voltar ao modo em fila, e compare os dois com a máquina em uso normal.
4. **Nada duas vezes.** Tipos conferidos no gate não se conferem de novo no build. Lista fixa de testes não repete os que o diff já puxou.
5. **Trocar de ferramenta exige prova.** Plante erros e confira que a nova acusa os mesmos. Guarde a antiga num comando à parte e rode-a fora da entrega por um tempo, comparando.
6. **Teste que o gate reprova.** Depois de mexer nele, plante uma falha por etapa e confira que a entrega é barrada. Gate que só foi visto verde não foi testado.
7. **Não derrube a máquina.** Respeite o limite de CPU e memória do projeto. O que o gate abre (servidor, build em segundo plano) morre com ele, também quando é interrompido.

**Contrato do arquivo:** executável; saída `0` verde, `3` verde mas sem merge, outra reprova. Para rodar à mão, passe as mesmas variáveis que a entrega passa, senão ele aborta ou pula etapa:
```
L=$(mktemp -d); git diff --name-only origin/main...HEAD > "$L/changed.txt"
SHIP_BASE=origin/main SHIP_CHANGED="$L/changed.txt" SHIP_LOG="$L" SHIP_HOLD_OK=0 scripts/ship-gates.sh
```

## Entrega (1 mensagem)

PR #N, título · gates (verde ou vermelho, e o tempo) · revisão (feita agora, ou já validada no commit `<hash>`) · segurança · banco (nenhum, retrocompatível ou pausado) · commit na principal e deploy, ou "sem merge" · follow-ups (0 a 3)

**Modo revisão** ("revisa antes de commitar", "tá pronto?"): só os passos 3 e 4 sobre o diff atual, mais o 2 se há plano. Sem push nem PR.

## Anti-padrões

- ❌ Declarar pronto com teste vermelho "não relacionado" sem provar
- ❌ Pular o demo porque "os testes passam"
- ❌ Inflar o escopo com follow-ups: anote e ofereça outro ciclo
