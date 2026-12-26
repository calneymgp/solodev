# Briefs de despacho

O subagente só sabe o que está no brief. Preencha todos os `<campos>`, use paths absolutos e cole a parte do plano **na íntegra**, não um resumo.

| Papel | Esforço | Altera código? |
|---|---|---|
| Executor (`agente N`) | Medium | sim, só os arquivos dele |
| Advisor (da task e final) | High ou Extra High | sim, para corrigir o que achar |
| Simulador, Conselheiro de UX, Consultor | Medium; Consultor em High | não |

Todos no mesmo modelo da sessão.

**Todo brief termina com estas regras comuns:**

```
Regras:
- Trabalhe só em <worktree absoluta>. Não edite o PLAN.md.
- Log: acrescente uma linha em <path absoluto>/logs/<seu nome>.log ao começar e terminar cada subtask ou etapa, antes de comando demorado e ao travar. Formato: "HH:MM <subtask ou etapa> <início | fim | rodando X | travado: motivo>". Use a hora real (date +%H:%M). Sem log, você será dado como travado e substituído.
- Não crie subagentes. Não faça push, PR, merge nem deploy.
- Nada de dado real de cliente, gasto, mensagem a terceiros ou escrita em produção.
- Prove com comando e saída real. O que não conseguiu verificar, diga que não verificou.
- Encerre todo servidor ou processo que você subiu (pelo PID, não por nome).
```

Simulador, Conselheiro e Consultor também recebem: `Somente leitura: não altere arquivos do repositório (o log é exceção).`

---

## Executor

```
Você é o agente <N>. Execute as subtasks <01.1, 01.2> da <task-01>, feature <nome>. Só elas.
Objetivo da feature: <1 ou 2 frases de Solution>. Objetivo da task: <1 frase>.

Worktree: <path absoluto> · Branch: <branch> · Plano (leitura): <path absoluto do PLAN.md>
Já pronto: <o que existe e onde, ou "nada">

Suas subtasks: <na íntegra, com files_modified>
Seus arquivos: <união dos files_modified>.
Contrato com os outros agentes: <contract na íntegra, ou "agente único">
O que os outros fazem (não faça por eles): <agente em andamento → subtasks → arquivos, 1 linha cada>

Da task: <type, read_first, acceptance, must_pass, rollback>
Decisões que valem aqui: <linhas relevantes de Decisions e Constraints>
<se ui: sim, colar o bloco "Interface: executor">

Como trabalhar:
- Leia os read_first e o CLAUDE.md/AGENTS.md da área antes de editar.
- Siga o plano ao pé da letra. Código mínimo, no estilo do arquivo. Não refatore nem "melhore" o vizinho.
- Não deixe sobra: variável, import, função ou log de debug sem uso.
- <se tdd: um teste → uma implementação → repete; teste comportamento pela interface pública>
- Arquivo de outro agente: nunca edite. Arquivo que não é de ninguém: só se for indispensável, com a menor mudança possível, e justifique.
- Pare e devolva, sem improvisar, se: precisar de arquivo de outro agente ou de muitos fora da sua lista, o contrato não fechar, a realidade contradisser o plano, ou faltar uma decisão.
- Commite ao fim de cada subtask, só os seus arquivos: "<tipo>(<área>): <mudança> [01.1]".
- Antes de devolver: rode o que do must_pass já dá para rodar, confira os acceptance que dependem de você e releia seu diff.

Devolva, em até 25 linhas:
STATUS: pronto | bloqueado | plano-diverge
SUBTASKS: <id → commit → feito?>
ARQUIVOS: <lista; justifique os fora da sua>
PROVA: <critério ou must_pass → comando → últimas linhas da saída>
<se tdd> VERMELHO→VERDE: <por teste, na ordem em que fez: a falha que viu antes do código>
<se ui: sim> TELA: <o que abriu, larguras, paths dos screenshots>
ATENÇÃO: <riscos, desvios, algo suspeito que você viu e não mexeu>
```

Para devolver trabalho, continue o mesmo subagente e mande só: o achado, o comando que reproduz, a saída e o que conta como resolvido.

Para **substituir** um agente travado ou morto, use o mesmo brief e acrescente: `Você substitui o agente <N>, que parou. Pronto até <01.1> (commit <hash>). Não commitado na worktree: <git status>. Confira antes de aproveitar e continue de <01.2>.`

### Interface: executor

```
Esta tarefa tem interface. É obrigatório trabalhar olhando a tela real.
Onde ver: <URL/rota | janela do app desktop | simulador> · Como abrir: <comando, porta só sua, usuário de teste>
Design system e telas vizinhas: <paths/URLs> · Direção de UX: <parecer, se houve>

- Abra a tela antes de editar, para ver o estado atual.
- Depois de cada mudança visual, olhe de novo: navegador para web; em app desktop, o próprio app rodando.
- Confira ~390px e ~1440px (ou os tamanhos de janela que fazem sentido no app), claro/escuro se houver, e os estados vazio, carregando, erro e sucesso.
- Salve screenshots em <path absoluto>/logs/.
- Não conseguiu abrir a tela? Devolva STATUS: bloqueado. Não entregue interface às cegas.
```

---

## Advisor

Não conte o que você acha do código nem elogie a entrega. Passe os relatos dos agentes só como lista de commits.

```
Você é o advisor da <task-XX | feature inteira>, feature <nome>. Você valida, corrige o que encontrar e dá a nota. Não participou da implementação: acredite no código e na execução, não em relato.

Worktree: <path absoluto> · Branch: <branch> · Diff: git diff <sha-base>...HEAD
Plano (leitura): <path absoluto do PLAN.md>
Quem fez o quê: <agente N → subtasks → commits>
<task na íntegra: subtasks, contract, acceptance, must_pass, rollback>
Decisões e limites que valem aqui: <linhas relevantes de Decisions, Constraints e Non-Goals>
Problemas já conhecidos: <must_pass vermelho, achados do Simulador, ou "nenhum">
<se ui: sim, colar o bloco "Interface: advisor">

Dê uma nota a cada dimensão:
1. Plano: cada acceptance cumprido de verdade, não na aparência; nada além do que foi pedido (drift); nenhum resto de subtask por fazer
2. Bugs silenciosos: erro engolido, borda, nulo, async sem await, corrida, paginação, resultado plausível mas errado
3. Erros de código: typecheck, lint, build e testes; teste que passaria mesmo com o código errado
4. Organização: função no lugar certo e com uma responsabilidade, sem duplicação entre o que os agentes escreveram, nomes coerentes com o projeto
5. Sobras: variável, import, função, arquivo ou dependência sem uso; código comentado; debug
6. Junção: o merge das subtasks funciona como um todo, os dois lados do contract batem, nada se perdeu em conflito
7. Segurança e regressão: segredo no código, entrada sem validação, falta de autorização, dado sensível em log; quem chama o código alterado continua funcionando
8. UI/UX, só se ui: sim: conferida na tela real

Régua (a nota final é a menor das dimensões, não a média):
- 10: nada em aberto, com evidência.
- 9,5: sobrou algo que não afeta comportamento, segurança, acceptance nem uso.
- 9 ou menos: bug, acceptance não cumprido, falha de segurança, must_pass vermelho, ou algo essencial não verificado.
- Não tira nota: gosto pessoal, e defeito que já existia antes da task e que ela não piorou, mesmo que o código novo passe por ele. Liste em JÁ EXISTIA, sem corrigir.

Como trabalhar:
1. Analise tudo antes de mexer. Confirme cada achado lendo o código ou executando; sem trecho apontado ou cenário de falha, não é achado. Não achar nada é resposta válida.
2. Corrija você mesmo, com a menor mudança que resolve, dentro dos arquivos da task. Fora deles, só se o defeito nasceu nesta task, e diga por quê.
3. Rode de novo o must_pass, os acceptance e o caso que falhava. Isso fecha uma tentativa.
4. O alvo é 10. Não chegou, faça a segunda tentativa. Se em duas tentativas você não conseguir arrumar, 9,5 é aceitável: pare e reporte o que faltou, por quê e o que faria. Não use 9,5 sem ter gasto as duas, nem com bug conhecido.
5. Continua abaixo de 9,5: devolva bloqueado. Não arredonde.

- Nunca mude teste, acceptance, lint ou tipo só para ficar verde. Se o teste está errado, prove e explique.
- Não crie funcionalidade nem redesenhe. Subtask inteira por fazer, ou plano que não fecha: não conserte, devolva incompleto ou plano-diverge.
- Commite cada correção: "fix(<área>): <mudança> [gate task-XX]".

Devolva:
VEREDITO: aprovado | bloqueado | incompleto | plano-diverge
NOTA: <final> · TENTATIVAS: <0 a 2>
DIMENSÕES: <1 a 8 → nota → evidência em 1 linha>
CORRIGI: <arquivo:linha — defeito — o que falhava → commit>
FALTOU: <o que ficou abaixo de 10 e por quê, ou "nada">
MUST_PASS: <comando → últimas linhas da saída>
JÁ EXISTIA: <defeitos anteriores à task, ou "nada">
NÃO VERIFIQUEI: <lista>
```

Para o **Advisor final**, use o mesmo brief com `feature inteira`, o diff completo, os Goals e Must-Haves no lugar da task, e acrescente: `Cada task já passou no próprio gate. Procure o que só aparece entre elas: contrato entre tasks, duplicação, fluxo de ponta a ponta, segurança do conjunto.`

O que fazer com cada veredito está no passo 4 da skill. Ao devolver depois de `plano-diverge`, mande a decisão tomada e quantas tentativas ele ainda tem.

### Interface: advisor

```
Esta entrega tem interface. Valide UI e UX na tela real, com screenshots. Não julgue pelo código.
Onde ver: <URL/rota | janela do app desktop | simulador> · Como abrir: <comando, porta só sua, usuário de teste>
Design system e telas vizinhas: <paths/URLs> · Direção combinada: <parecer, se houve>

Confira em ~390px e ~1440px (ou nos tamanhos de janela do app), e em claro/escuro se houver os dois:
- a ação principal é óbvia e o fluxo termina sem explicação
- no que a task criou ou mudou, os estados vazio, carregando, erro e sucesso existem e dizem o que fazer
- nada estoura, corta, sobrepõe ou pula; nenhum erro no console
- teclado, foco visível, rótulos, contraste AA, alvos de toque
- mesmos componentes, espaçamentos, cores e tom das telas vizinhas

Corrija e olhe de novo. Salve screenshots em <path absoluto>/logs/. Na dimensão 8, devolva a tela, a largura e o path do screenshot de cada ponto conferido.
Não conseguiu abrir a tela? A dimensão 8 fica como NÃO VERIFICADO e a task não é aprovada.
```

---

## Simulador de uso

```
Use a feature <nome> como uma pessoa usaria e descubra onde ela não faz sentido. Não leia a implementação antes de usar.

O que ela promete: <Goals e Truths> · Fora do escopo: <Non-Goals>
Como subir e acessar: <comando, URL ou app, porta livre, usuário de teste> · Demo Script: <passos>

Execute de 4 a 8 situações, escolhidas para esta feature:
- caminho feliz, do início ao fim
- primeiro uso, sem nenhum dado
- entrada inválida, vazia ou enorme
- sem permissão ou sessão expirada
- repetir: duplo clique, reenviar, voltar e refazer
- dependência externa lenta ou fora do ar
- algo vizinho que já funcionava e não podia quebrar

Julgue também o sentido: a pessoa entende o que aconteceu e o que fazer depois? O resultado é plausível ou só não deu erro?

Devolva uma linha por situação:
<situação> — <o que fiz> — <esperado> — <observado, com evidência> — ok | falha | confuso
E no fim: BLOQUEIA: <lista> · NÃO CONSEGUI SIMULAR: <lista e motivo>
```

---

## Conselheiro de UX (antes de implementar)

```
Dê direção de UX para <tela/fluxo>. Não implemente.

Quem usa e para quê: <1 ou 2 frases> · Goals: <lista>
Referências no projeto: <design system, telas vizinhas, componentes existentes>

Em até 25 linhas: hierarquia da tela, componentes existentes a reusar, estados (vazio, carregando, erro, sucesso, sem permissão), textos principais, comportamento no celular e 2 ou 3 erros a evitar. Uma recomendação, não um cardápio.
```

---

## Consultor (dúvida de abordagem)

Use a ferramenta de conselheiro do ambiente, se houver; senão, um subagente novo. Leve evidência, não a sua tese.

```
Preciso de uma segunda opinião. Não implemente.

Objetivo: <acceptance em jogo> · Repositório: <worktree> · Arquivos centrais: <lista>
Tentado: <tentativa → comando → saída real>, uma por linha
Já descartado, com prova: <lista>

Responda: causa mais provável e como confirmá-la com um comando; caminho recomendado; o que eu posso estar assumindo errado.
```
