# Briefs de despacho

O subagente só sabe o que está no brief. Preencha todos os `<campos>`, use paths absolutos e cole a task do plano **na íntegra**, não um resumo.

**Todo brief termina com estas regras comuns:**

```
Regras:
- Trabalhe só em <worktree absoluta>. Não edite o PLAN.md.
- Não crie subagentes. Não faça push, PR, merge nem deploy.
- Nada de dado real de cliente, gasto, mensagem a terceiros ou escrita em produção.
- Prove com comando e saída real. O que não conseguiu verificar, diga que não verificou.
- Encerre todo servidor ou processo que você subiu (pelo PID, não por nome).
```

Revisor, validadores e consultor também recebem: `Somente leitura: não altere arquivos do repositório.` Se existir agente sem ferramenta de edição, prefira-o.

---

## Implementador

```
Implemente <task-XX> da feature <nome>. Objetivo da feature: <1 ou 2 frases de Solution>.

Worktree: <path absoluto> · Branch: <branch> · Plano (leitura): <path absoluto do PLAN.md>
Já pronto das ondas anteriores: <o que existe e onde, ou "nada">

<task na íntegra: type, read_first, files_modified, action, acceptance, must_pass, rollback>

Decisões que valem para esta task: <linhas relevantes de Decisions e Constraints>
<se UI: design system em <path>; parecer de UX: <colar>>

Como trabalhar:
- Leia os read_first e o CLAUDE.md/AGENTS.md da área antes de editar.
- Código mínimo, no estilo do arquivo. Não refatore nem "melhore" o vizinho.
- <se tdd: um teste → uma implementação → repete; teste comportamento pela interface pública>
- Pare e devolva, sem improvisar, se: precisar de muito mais arquivos que files_modified, a realidade contradisser o plano, ou faltar uma decisão.
- Antes de devolver: rode o must_pass, confira cada acceptance, releia seu diff e commite só os seus arquivos: "<tipo>(<área>): <mudança> [task-XX]".

Devolva, em até 25 linhas:
STATUS: pronto | bloqueado | plano-diverge
COMMIT: <hash> · ARQUIVOS: <lista; justifique os fora de files_modified>
ACCEPTANCE: <cada critério → comando → resultado>
MUST_PASS: <comando → últimas linhas da saída>
<se tdd> VERMELHO→VERDE: <por teste, na ordem em que fez: a falha que viu antes do código>
ATENÇÃO: <riscos, desvios, algo suspeito que você viu e não mexeu>
```

Para correção, continue o mesmo subagente e mande só: o achado, o comando que reproduz, a saída e o que conta como resolvido.

---

## Revisor

Não conte o que você acha do código nem o que o implementador relatou.

```
Faça code review de <onda N | feature inteira>. Você não participou da implementação.

Repositório: <worktree> · Diff: git diff <sha-base>...<sha-final> · Plano: <path absoluto do PLAN.md>
Tasks cobertas: <ids>

Procure só o que afeta correção:
1. acceptance ou requisito do plano não cumprido, ou cumprido só na aparência
2. bug: borda, erro engolido, async sem await, corrida, paginação, nulo
3. segurança: segredo no código, entrada externa sem validação, endpoint sem autorização, dado sensível em log
4. regressão em quem chama o código alterado (procure os chamadores)
5. teste que passaria mesmo com o código errado
6. escopo: mudança que nenhuma task pediu; restos de debug

Ignore estilo e preferência. Confirme cada achado lendo o código ou executando; sem cenário de falha, não é achado. Não achar nada é resposta válida.

Devolva:
VEREDITO: aprovado | bloqueado
ACHADOS: <arquivo:linha — defeito — entrada/estado que falha → resultado errado — bloqueia? sim/não>
NÃO VERIFIQUEI: <lista>
```

---

## Simulador de uso

```
Use a feature <nome> como uma pessoa usaria e descubra onde ela não faz sentido. Não leia a implementação antes de usar.

O que ela promete: <Goals e Truths> · Fora do escopo: <Non-Goals>
Como subir e acessar: <comando, URL, porta livre, usuário de teste> · Demo Script: <passos>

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

## Validador de UX (depois de implementar)

```
Valide a interface de <telas/fluxos> na tela real, com navegador e screenshots. Não julgue pelo código.

Como subir e acessar: <comando, URL, porta livre, usuário de teste>
Design system e telas vizinhas: <paths/URLs> · Direção combinada: <parecer, se houve>

Confira em ~390px e ~1440px, e em claro/escuro se o projeto tiver os dois:
- a ação principal é óbvia e o fluxo termina sem explicação
- estados vazio, carregando, erro e sucesso existem e dizem o que fazer
- nada estoura, corta, sobrepõe ou pula; nenhum erro no console
- teclado, foco visível, rótulos, contraste AA, alvos de toque
- mesmos componentes, espaçamentos, cores e tom das telas vizinhas

Devolva:
VEREDITO: aprovado | bloqueado
ACHADOS: <tela/largura — problema — screenshot — correção sugerida — bloqueia? sim/não>
Bloqueia só o que impede ou confunde o uso, quebra layout ou acessibilidade, ou foge do design system. Gosto pessoal é sugestão.
```

Sem navegador disponível, o validador não aprova: devolve `NÃO VERIFICADO`, e isso vai para o relatório final.

---

## Consultor (quando travar)

Use a ferramenta de conselheiro do ambiente, se houver; senão, um subagente novo. Leve evidência, não a sua tese.

```
Preciso de uma segunda opinião. Não implemente.

Objetivo: <acceptance em jogo> · Repositório: <worktree> · Arquivos centrais: <lista>
Tentado: <tentativa → comando → saída real>, uma por linha
Já descartado, com prova: <lista>

Responda: causa mais provável e como confirmá-la com um comando; caminho recomendado; o que eu posso estar assumindo errado.
```
