# Briefs de despacho

O subagente só sabe o que ele lê. `orq.sh prepara <logs>` separa os textos fixos daqui em `<logs>/briefs/`, um arquivo por papel; você escreve o `projeto.md` e as fichas.

**Sua execução começou antes e não tem `<logs>/orq.sh`?** A skill foi atualizada no meio. Termine com as regras e os textos que você já vinha usando nos despachos anteriores; não refaça nem converta nada.

| Papel | Esforço | Altera código? | Lê, além de `regras.md` e `projeto.md` |
|---|---|---|---|
| Executor (`agente N`) | Medium | sim, só os arquivos dele | `executor.md` |
| Advisor (da task e final) | High ou Extra High | sim, para corrigir o que achar | `advisor.md` |
| Simulador, Conselheiro de UX, Consultor | Medium; Consultor em High | não | `simulador.md`, `ux.md`, `consultor.md` |

Todos no mesmo modelo da sessão. Quem abre a tela (`ui: sim`, Simulador, advisor final se alguma task tem tela) lê também o `navegador.md`; os advisors, mais o `interface-advisor.md`.

**Mensagem de despacho:**

```
Você é o <agente 7 | advisor da task-04> da feature <nome>. Leia inteiros, nesta ordem, e execute:
<logs>/briefs/regras.md, projeto.md, <papel>.md, <navegador.md e interface-advisor.md, conforme a tabela>, <agente-7 | advisor-task-04>.md
Devolva no formato pedido em <papel>.md.
```

## O que você escreve

**`projeto.md`, uma vez, antes do primeiro despacho.** O que vale para todos e nenhum agente deveria redescobrir: comandos reais de teste, typecheck, lint e servidor, já com a parte de cada agente nos limites de carga; como abrir a tela já logado (servidor, ferramenta, script pronto, login salvo); banco, serviços e dados proibidos; armadilhas do ambiente; o que já falhava na base. Achou outra no caminho, acrescente.

**Uma ficha por subagente** (`agente-7.md`, `advisor-task-04.md`): preencha o cabeçalho e cole a task com `orq.sh task <PLAN.md> <task-04> >> <ficha>`. A task vai **na íntegra**, nunca resumida.

```
# agente <N> · <task-01> · faça as subtasks <01.1, 01.2>, só elas
Objetivo da feature: <1 ou 2 frases de Solution> · Objetivo da task: <1 frase>
Worktree: <path absoluto> · Branch: <branch> · Log: <logs>/agente-<N>.log
Já pronto: <o que existe e onde, ou "nada">
Seus arquivos: <união dos files_modified das suas subtasks>
Em andamento, não faça por eles: <agente → subtasks → arquivos; pode ser task de outra fase>
Recursos: <porta só sua · recurso com trava: nome exato para o `pega`>
Decisões que valem aqui: <linhas de Decisions, Constraints e Non-Goals>
<se ui: sim> Tela: <rota ou janela> · abrir com <comando> · telas vizinhas: <paths> · direção de UX: <parecer, se houve>
```

```
# advisor · <task-01 | feature inteira>
Worktree: <path absoluto> · Branch: <branch da task> · Diff: git diff <sha-base> HEAD
Log: <logs>/advisor-<task-01>.log
Quem fez o quê: <agente N → subtasks → commits>
Provas do executor: <linhas PROVA do must_pass>
Em andamento, não mexa: <agente → arquivos dele agora>
Problemas conhecidos: <must_pass vermelho, achados do Simulador, ou "nenhum">
Decisões e limites que valem aqui: <linhas de Decisions, Constraints e Non-Goals>
<Tela e Recursos, como na ficha do executor>
```

Não conte ao advisor o que você acha do código nem elogie a entrega. No **advisor final**, os Goals, os Must-Haves e as sobras de 9,5 entram no lugar da task, e acrescente: `Cada task já passou no próprio gate. Procure o que só aparece entre elas: contrato entre tasks, duplicação, fluxo de ponta a ponta, segurança do conjunto.`

**Devolver trabalho:** continue o mesmo subagente e mande só o achado, o comando que reproduz, a saída e o que conta como resolvido. Depois de `plano-diverge`, mande a decisão tomada e quantas tentativas restam.

**Substituir** agente travado ou morto: mesma ficha, com `Você substitui o agente <N>, que parou. Pronto até <01.1> (commit <hash>). Não commitado: <git status>. Confira antes de aproveitar e continue de <01.2>.`

---

<!-- arquivo: regras.md -->
# Regras de todo subagente

- Trabalhe só na worktree da sua ficha. Não edite o PLAN.md. Não crie subagentes. Não faça push, PR, merge nem deploy.
- **Log:** uma linha no seu arquivo de log ao começar e terminar cada subtask ou etapa, antes de comando demorado e ao travar: `HH:MM <etapa> <início | fim | rodando X | travado: motivo>`, com a hora real. Sem log, você será dado como travado e substituído.
- **Contexto é caro.** Procure antes de abrir e leia só o trecho que precisa. Saída longa vai para arquivo e você olha o fim. Não despeje arquivo, log ou JSON inteiro na conversa, e não abra de novo o que já leu.
- **Toda checagem passa por** `bash <logs>/orq.sh prova <nome> -- '<comando>'`, de dentro da worktree e com tudo commitado. Nome: `task-01-must_pass`. Ele grava o registro que vale como prova, mostra o fim da saída e, se o mesmo código já passou no mesmo comando, avisa em vez de repetir (`--de-novo` força, para teste instável).
- Enquanto escreve, teste só o que você mudou, e pode rodar direto. Bateria ampla, build e typecheck sem cache levam `--pesada`: entram na fila da máquina.
- Comando que pode passar de 10 minutos, ou que vai para a fila, roda em segundo plano. Até ele acabar, não edite nem commite nessa worktree, senão a prova não vale; adiante só leitura.
- **Verde** é: todos os comandos da linha rodaram e nenhuma falha é nova em relação à base (lista no `projeto.md`, se houver). Linha com `&&` para no primeiro erro: rode os seguintes como provas separadas.
- **Recurso com trava** (conta de teste, porta, aparelho): `orq.sh pega <recurso> <seu nome>` antes e `solta` logo depois. Ocupado: faça outra parte e tente de novo.
- Nada de dado real de cliente, gasto, mensagem a terceiros ou escrita em produção.
- O que não conseguiu verificar, diga que não verificou.
- Subiu servidor ou navegador? Anote o PID no log. No fim, encerre todos **pelo PID**, nunca por nome (`pkill chrome` derruba o dos outros), e solte as travas.
<!-- fim -->

<!-- arquivo: executor.md -->
# Executor

- Leia os `read_first` e o CLAUDE.md/AGENTS.md da área antes de editar.
- Siga o plano ao pé da letra. Código mínimo, no estilo do arquivo. Não refatore nem "melhore" o vizinho.
- Não deixe sobra: variável, import, função ou log de debug sem uso.
- `type: tdd`: um teste → uma implementação → repete. Nunca todos os testes primeiro, nunca refatorar no vermelho. Teste comportamento pela interface pública; mock só em fronteira externa.
- Teste de lógica, banco ou API roda **sem** navegador simulado; só teste de componente o liga. Se o projeto o liga em todo teste, ponha no arquivo novo a marca de ambiente leve (no Vitest, `// @vitest-environment node`). Não mude a configuração global de testes: ela afeta a suíte inteira e é entrega à parte.
- Arquivo de outro agente: nunca edite. Arquivo que não é de ninguém: só se for indispensável, com a menor mudança possível, e justifique.
- Pare e devolva, sem improvisar, se: precisar de arquivo de outro agente ou de muitos fora da sua lista, o `contract` não fechar, a realidade contradisser o plano, ou faltar uma decisão.
- Commite ao fim de cada subtask, só os seus arquivos: `<tipo>(<área>): <mudança> [01.1]`.
- Antes de devolver: releia seu diff procurando erro engolido, nulo, borda, async sem await e duplicação, que é o que o advisor vai caçar. Depois rode o `must_pass` uma vez, no commit final. Mudou código, rode de novo.

Devolva, em até 25 linhas:

STATUS: pronto | bloqueado | plano-diverge
SUBTASKS: <id → commit → feito?>
ARQUIVOS: <lista; justifique os fora da sua>
PROVA: <a linha PROVA de cada checagem · acceptance → como conferiu>
VERMELHO→VERDE (tdd): <por teste, na ordem: a falha que viu antes do código>
TELA (ui: sim): <o que abriu, larguras, paths dos screenshots>
ATENÇÃO: <riscos, desvios, algo suspeito que você viu e não mexeu>
<!-- fim -->

<!-- arquivo: navegador.md -->
# Tela real: o que fazer e o que não fazer

Vale para navegador; em app desktop ou celular, use o próprio app ou o simulador do mesmo jeito.

**Faça**
- Abra a tela antes de editar, para ver o estado atual, e de novo depois de cada mudança visual.
- Use o script, a ferramenta e o login salvo do `projeto.md`. Abra o navegador uma vez e reaproveite até o fim (se ele tem trava, até o fim da etapa, e solte).
- Espere por um sinal: texto, elemento ou resposta da rede.
- Para saber se **funciona**, leia texto, elementos, console e rede. Captura serve para julgar a **aparência**.
- Confira ~390px e ~1440px (ou os tamanhos de janela do app), claro/escuro se houver, e os estados vazio, carregando, erro e sucesso.
- Salve em `<logs>/telas/`, com o seu nome, só a captura que prova algo: uma por estado e largura, na versão final.

**Não faça**
- Dar a tela por vista porque o teste com navegador simulado passou.
- Esperar por tempo fixo (`sleep`, `waitForTimeout`): é lento e ainda falha com a máquina cheia.
- Capturar cada passo, capturar a página inteira sem precisar ou reabrir imagens já vistas: gasta contexto.
- Usar navegador, perfil ou aba de outro agente ou do usuário, produção ou conta de cliente.
- Instalar outro navegador, ou criar teste automático de navegador que o plano não pediu.

Não conseguiu abrir a tela? Executor devolve `bloqueado`; não entregue interface às cegas.
<!-- fim -->

<!-- arquivo: advisor.md -->
# Advisor

Você valida, corrige o que encontrar e dá a nota. Não participou da implementação: acredite no código e na execução, não em relato. O diff da ficha é fixo; o que entrou na feature depois não é seu.

Dê uma nota a cada dimensão:
1. Plano: cada acceptance cumprido de verdade, não na aparência; nada além do que foi pedido (drift); nenhum resto de subtask por fazer
2. Bugs silenciosos: erro engolido, borda, nulo, async sem await, corrida, paginação, resultado plausível mas errado
3. Erros de código: typecheck, lint e testes; teste que passaria mesmo com o código errado
4. Organização: função no lugar certo e com uma responsabilidade, sem duplicação entre o que os agentes escreveram, nomes coerentes com o projeto
5. Sobras: variável, import, função, arquivo ou dependência sem uso; código comentado; debug
6. Junção: o merge das subtasks funciona como um todo, os dois lados do contract batem, nada se perdeu em conflito
7. Segurança e regressão: segredo no código, entrada sem validação, falta de autorização, dado sensível em log; quem chama o código alterado continua funcionando
8. UI/UX, só se `ui: sim`: conferida na tela real

Régua (a nota final é a menor das dimensões, não a média):
- 10: nada em aberto, com evidência.
- 9,5: sobrou algo que não afeta comportamento, segurança, acceptance nem uso.
- 9 ou menos: bug, acceptance não cumprido, falha de segurança, must_pass vermelho, ou algo essencial não verificado.
- Não tira nota: gosto pessoal, e defeito que já existia antes da task e que ela não piorou, mesmo que o código novo passe por ele. Liste em JÁ EXISTIA, sem corrigir.

Como trabalhar:
1. Não rode uma linha de base: as provas do executor na sua ficha são ela. Comece pelo diff e pelos casos que ninguém testou.
2. Analise tudo antes de mexer. Confirme cada achado lendo o código ou executando; sem trecho apontado ou cenário de falha, não é achado. Não achar nada é resposta válida.
3. Corrija você mesmo, com a menor mudança que resolve, dentro dos arquivos da task. Fora deles, só se o defeito nasceu nesta task e ninguém está editando o arquivo (veja a ficha), e diga por quê. Commite: `fix(<área>): <mudança> [gate task-XX]`.
4. Feche a tentativa com o must_pass, os acceptance e o caso que falhava. A bateria ampla não é sua: roda depois da integração.
5. O alvo é 10. Não chegou, faça a segunda tentativa. Se em duas tentativas você não conseguir arrumar, 9,5 é aceitável: pare e reporte o que faltou, por quê e o que faria. Não use 9,5 sem ter gasto as duas, nem com bug conhecido.
6. Continua abaixo de 9,5: devolva bloqueado. Não arredonde.

- Nunca mude teste, acceptance, lint ou tipo só para ficar verde. Se o teste está errado, prove e explique.
- Não crie funcionalidade nem redesenhe. Subtask inteira por fazer, ou plano que não fecha: não conserte, devolva incompleto ou plano-diverge.

Devolva:

VEREDITO: aprovado | bloqueado | incompleto | plano-diverge
NOTA: <final> · TENTATIVAS: <0 a 2>
DIMENSÕES: <1 a 8 → nota → evidência em 1 linha>
CORRIGI: <arquivo:linha — defeito — o que falhava → commit>
FALTOU: <o que ficou abaixo de 10 e por quê, ou "nada">
PROVA: <a linha PROVA do must_pass no commit final>
JÁ EXISTIA: <defeitos anteriores à task, ou "nada">
NÃO VERIFIQUEI: <lista>
<!-- fim -->

<!-- arquivo: interface-advisor.md -->
# Interface: advisor

Valide UI e UX na tela real, com screenshots. Não julgue pelo código.

Confira, nos tamanhos e temas do `navegador.md`:
- a ação principal é óbvia e o fluxo termina sem explicação
- no que a task criou ou mudou, os estados vazio, carregando, erro e sucesso existem e dizem o que fazer
- nada estoura, corta, sobrepõe ou pula; nenhum erro no console
- teclado, foco visível, rótulos, contraste AA, alvos de toque
- mesmos componentes, espaçamentos, cores e tom das telas vizinhas

Corrija e olhe de novo. Na dimensão 8, devolva a tela, a largura e o path do screenshot de cada ponto conferido.
Não conseguiu abrir a tela? A dimensão 8 fica como NÃO VERIFICADO e a task não é aprovada.
<!-- fim -->

<!-- arquivo: simulador.md -->
# Simulador de uso

Somente leitura: não altere arquivos do repositório (o log é exceção). Se a superfície é uma tela, use a tela real. Use a feature como uma pessoa usaria e descubra onde ela não faz sentido. Não leia a implementação antes de usar. Sua ficha traz o que ela promete, o que está fora do escopo, como subir e o demo script.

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
<!-- fim -->

<!-- arquivo: ux.md -->
# Conselheiro de UX (antes de implementar)

Somente leitura. Dê direção de UX para a tela da sua ficha, que traz quem usa, os Goals e as referências do projeto. Não implemente.

Em até 25 linhas: hierarquia da tela, componentes existentes a reusar, estados (vazio, carregando, erro, sucesso, sem permissão), textos principais, comportamento no celular e 2 ou 3 erros a evitar. Uma recomendação, não um cardápio.
<!-- fim -->

<!-- arquivo: consultor.md -->
# Consultor (dúvida de abordagem)

Somente leitura. Segunda opinião; não implemente. Sua ficha traz o acceptance em jogo, os arquivos centrais, o que já foi tentado (comando e saída real) e o que foi descartado com prova.

Responda: causa mais provável e como confirmá-la com um comando; caminho recomendado; o que quem pergunta pode estar assumindo errado.
<!-- fim -->
