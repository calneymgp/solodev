#!/usr/bin/env bash
# Testa os scripts das skills em repositórios descartáveis. Roda em Linux e macOS, com os blocos em paralelo.
set -uo pipefail
R="$(cd "$(dirname "$0")/.." && pwd -P)"; T="$(mktemp -d)"; T="$(cd "$T" && pwd -P)"; F=0
trap 'rm -rf "${T:?}"' EXIT
ok(){ if [ "$1" = "$2" ]; then echo "  ok  $3"; else echo "  FALHOU  $3 (esperado '$2', veio '$1')"; F=1; fi; }
tem(){ case "$1" in *"$2"*) echo "  ok  $3";; *) echo "  FALHOU  $3 (faltou '$2' em: $1)"; F=1;; esac; }
# Cada bloco tem repositório, logs e travas só dele.
novo(){
  D="$T/$1"; mkdir "$D"; export ORQ_TRAVAS="$D/travas"; mkdir "$ORQ_TRAVAS"
  git init -q "$D/r"; cd "$D/r" || exit 1; git config user.email t@t; git config user.name t; echo a > a; git add a; git commit -qm a
  L="$D/r/.plans/x/logs"; O="bash $L/orq.sh"; bash "$R/skills/dev-coding/scripts/orq.sh" prepara "$L" >/dev/null
}

t_prova(){
ok "$(git status --porcelain)" "" "logs ficam fora do commit"
for x in regras executor advisor navegador interface-advisor simulador ux consultor; do [ -s "$L/briefs/$x.md" ] || { echo "  FALHOU  brief $x vazio"; F=1; }; done
ok "$(grep -c '<logs>' "$L/briefs/regras.md")$(grep -c "$L/orq.sh" "$L/briefs/regras.md")" "01" "briefs saem com o path real"
s="$($O prova curta -- 'echo oi | cat')"; ok $? 0 "prova verde"; tem "$s" "(limpa)" "árvore limpa registrada"
tem "$($O prova curta -- 'echo oi | cat')" "JÁ PROVADA" "mesma árvore não repete"
mkdir sub; tem "$(cd sub && $O prova curta -- 'echo oi | cat')" "saída 0 ·" "outra pasta não reaproveita"; rmdir sub
s="$($O prova curta --de-novo -- 'echo oi | cat')"; case "$s" in *JÁ*) F=1; echo "  FALHOU  --de-novo";; *) echo "  ok  --de-novo repete";; esac
$O prova cano -- 'false | cat' >/dev/null; ok $? 1 "falha dentro do cano aparece"
$O prova cod -- sh -c 'exit 7' >/dev/null; ok $? 7 "código de saída real"
$O prova cod -- sh -c 'exit 7' >/dev/null; ok $? 7 "vermelho nunca é reaproveitado"
$O prova meio -- 'false; true' >/dev/null; ok $? 1 "falha no meio da linha aparece"
C="test ! -f $D/quebra"; $O prova volta -- "$C" >/dev/null; touch "$D/quebra"; $O prova volta --de-novo -- "$C" >/dev/null; $O prova volta -- "$C" >/dev/null; ok $? 1 "vermelho novo derruba verde antigo"
echo b > b; tem "$($O prova suja -- true)" "não vale como prova" "árvore suja avisa"
git add b; git commit -qm b; tem "$($O prova curta -- 'echo oi | cat')" "saída 0 · 0s" "código mudou, roda de novo"
tem "$($O prova muda -- 'echo z > z')" "(mudou)" "árvore que muda no meio não vale"; rm -f z
}
t_versionado(){
# plano versionado: marcar [x] não invalida a prova do código
git init -q "$D/v"; ( cd "$D/v" || exit; git config user.email t@t; git config user.name t; mkdir -p .plans/x; echo p > .plans/x/PLAN.md; echo a > a; git add -A; git commit -qm a
  bash "$R/skills/dev-coding/scripts/orq.sh" prepara .plans/x/logs >/dev/null; V="bash $D/v/.plans/x/logs/orq.sh"; $V prova t -- 'test -f a' >/dev/null
  echo x >> .plans/x/PLAN.md; $V prova t -- 'test -f a' | sed -n 1p; git commit -qam plano; $V prova t -- 'test -f a' | sed -n 1p; echo b > a; git commit -qam cod; $V prova t -- 'test -f a' | sed -n 1p ) > "$D/o"
ok "$(grep -c 'JÁ PROVADA' "$D/o")$(tail -n 1 "$D/o" | grep -c '(limpa)')" 21 "editar o PLAN.md não invalida, mudar código invalida"
# plano solto ao lado do código: mudar o código ali tem de invalidar
mkdir -p "$D/v/app"; ( cd "$D/v" || exit; echo p > app/PLAN.md; echo a > app/cod; git add app; git commit -qm app; bash "$R/skills/dev-coding/scripts/orq.sh" prepara app/logs >/dev/null; V="bash $D/v/app/logs/orq.sh"
  $V prova t -- 'test -f a' >/dev/null; echo b > app/cod; $V prova t -- 'test -f a' | sed -n 1p; git commit -qam c2; $V prova t -- 'test -f a' | sed -n 1p ) > "$D/o"
ok "$(grep -c 'JÁ PROVADA' "$D/o")$(grep -c '(suja)' "$D/o")" 01 "plano fora de .plans: código ao lado conta"
}
t_fila(){
# fila pesada: duas ao mesmo tempo têm de rodar uma depois da outra
for i in 1 2; do $O prova "p$i" --pesada -- "echo ini >> $D/ordem; sleep 2; echo fim >> $D/ordem" >/dev/null 2>&1 & done; wait
ok "$(tr '\n' ' ' < "$D/ordem")" "ini fim ini fim " "fila pesada roda uma por vez"; ok "$(ls "$ORQ_TRAVAS")" "" "vaga liberada no fim"
: > "$D/ordem"; for i in 3 4; do ORQ_VAGAS=2 $O prova "p$i" --pesada --de-novo -- "echo ini >> $D/ordem; sleep 2; echo fim >> $D/ordem" >/dev/null 2>&1 & done; wait
ok "$(tr '\n' ' ' < "$D/ordem")" "ini ini fim fim " "duas vagas correm juntas"
mkdir -p "$ORQ_TRAVAS/pesada.1"; touch -t 202001010000 "$ORQ_TRAVAS/pesada.1"; $O prova orfa --pesada -- true >/dev/null; ok $? 0 "vaga órfã é recuperada"
}
t_morte(){
env ORQ_BATE=1 $O prova dura --pesada -- "sleep 4.17" >/dev/null 2>&1 & P=$!; sleep 1.5; kill -9 $P; wait $P 2>/dev/null; sleep 1
ok "$(ls "$ORQ_TRAVAS")" "pesada.1" "script morto à força: a vaga segue presa ao comando vivo"; sleep 4; ok "$(ls "$ORQ_TRAVAS")" "" "e abre quando o comando acaba"
$O prova presa --pesada -- "sleep 46.23" >/dev/null 2>&1 & P=$!; sleep 1; $O solta pesada.1 --forca >/dev/null; wait $P; ok "$?$(ls "$ORQ_TRAVAS")$(pgrep -f 'sleep 46.23')" 143 "comando travado: --forca encerra e a vaga abre"
$O prova longa --pesada -- "sleep 47.31" >/dev/null 2>&1 & P=$!; sleep 1; kill -TERM $P; wait $P; ok $? 143 "interrompida devolve 143"
sleep 0.3; ok "$(ls "$ORQ_TRAVAS")" "" "interrompida solta a vaga"; ok "$(pgrep -f 'sleep 47.31' | wc -l | tr -d ' ')" 0 "interrompida não deixa processo"
}
t_recurso(){
$O pega conta-teste a1 >/dev/null; ok $? 0 "recurso pego"; $O pega conta-teste a2 >/dev/null; ok $? 75 "segundo recebe ocupado"
$O solta conta-teste a2 2>/dev/null; ok $? 2 "só o dono solta"; tem "$($O ronda "$D/r" 2>"$D/err")" "recurso: conta-teste · a1" "ronda mostra a trava"; ok "$(cat "$D/err")" "" "ronda sem erro escondido"
$O pega outra a1 >/dev/null; $O solta --todas >/dev/null; ok "$(ls "$ORQ_TRAVAS")" "" "solta --todas limpa as deste plano"; $O pega conta-teste a1 >/dev/null
$O solta conta-teste --forca >/dev/null; $O pega conta-teste a2 >/dev/null; ok $? 0 "forçada libera"; $O pega '../x' a 2>/dev/null; ok $? 2 "nome perigoso recusado"
$O prova x -- true >/dev/null; tem "$($O tempo)" "TOTAL" "tempo soma"
}
t_plano(){
# plano: o exemplo do template passa, e um conflito plantado é pego
python3 - "$R/skills/dev-plan/PLAN-TEMPLATE.md" "$D" <<'PY' || F=1
import re, sys
t = open(sys.argv[1], encoding="utf-8").read(); t = t[t.index("```markdown") + 12:]; t = t[:t.index("\n```\n")]
i, j = t.index("#### task-03"), t.index("## Checks"); t = t[:i] + t[j:]
n = iter(range(1, 99)); t = re.sub(r"`<path>`", lambda m: f"`src/a{next(n)}.ts`", t)
open(sys.argv[2] + "/bom.md", "w").write(t)
fm = re.findall(r"files_modified: `(src/\w+\.ts)`", t); a, b = fm[0], fm[-1]
open(sys.argv[2] + "/ruim.md", "w").write(t.replace(b, a))
PY
python3 "$R/skills/dev-plan/scripts/confere.py" "$D/bom.md" > "$D/o"; ok $? 0 "template passa no confere"; [ $F = 0 ] || grep ERRO "$D/o"
s="$(python3 "$R/skills/dev-plan/scripts/confere.py" "$D/ruim.md")"; ok $? 1 "conflito entre tasks reprova"; tem "$s" "são independentes e dividem arquivo" "conflito é explicado"
# o que o confere precisa pegar: muda o plano bom e olha a saída
python3 - "$D" "$R" <<'PY' || F=1
import re, subprocess, sys
d, r = sys.argv[1:]; bom = open(d + "/bom.md", encoding="utf-8").read(); ruim = 0
fm = re.findall(r"files_modified: (`src/\w+\.ts`)", bom); a, z = fm[0], fm[-1]
def caso(nome, plano, espera):
    global ruim
    open(d + "/c.md", "w", encoding="utf-8").write(plano)
    p = subprocess.run([sys.executable, r + "/skills/dev-plan/scripts/confere.py", d + "/c.md"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT); s = p.stdout.decode()
    ok = espera in s if espera else p.returncode == 0
    ruim |= not ok; print("  ok " if ok else "  FALHOU ", "confere:", nome, "" if ok else "\n" + s)
def par(x, y): return bom.replace(a, x).replace(z, y)
def dep(x): return bom.replace("**depends_on:** []\n- **resources:** nenhum", f"**depends_on:** {x}\n- **resources:** nenhum")
assert dep("[task-01]") != bom
caso("path sem crase", bom.replace(z, z.strip("`")), "sem path entre crases")
caso("Makefile nos dois", par("`Makefile`", "`Makefile`"), "dividem arquivo: Makefile")
caso("./ é o mesmo arquivo", par("`src/q.ts`", "`./src/q.ts`"), "dividem arquivo: src/q.ts")
caso("glob avisa", par("`src/q/*.ts`", "`src/q/b.ts`"), "podem dividir arquivo")
caso("palavra entre parênteses não é arquivo", par(a + " (muda `nome`)", z + " (muda `nome`)"), "")
caso("depends_on: [01] é erro", dep("[01]"), "não tem task no formato")
caso("motivo não vira dependência", dep("[task-01 (mock que a task-02 usa)]"), "")
caso("agente que espera agente de outra task", bom.replace("02.1, 02.2 · começa já", "02.1, 02.2 · espera o agente 1"), "espera agente de fora")
m = par("`src/q.ts`", "`src/q.ts`").replace("#### task-02", "### Fase 2: outra\n\n- **entrada:** `x`\n- **rollback:** `y`\n\n#### task-02")
caso("'os de 01.1' herda os arquivos", par("`src/q.ts`", "os de 02.1").replace("- [ ] **02.1** (agente 4) <passo>\n    - files_modified: ", "- [ ] **02.1** (agente 4) <passo>\n    - files_modified: `src/q.ts`, "), "dividem arquivo: src/q.ts")
caso("fase não separa em feature", m, "dividem arquivo: src/q.ts")
mig = re.sub(r"^type:.*$", "type: migration", m, count=1, flags=re.M)
caso("fase separa em migration", mig, "")
caso("migration exige rollback de fase", mig.replace("- **rollback:** `y`\n", ""), "Fase 2 sem `rollback`")
caso("esperar o fim de uma subtask não é agente de fora", bom.replace("espera os agentes 1 e 2", "espera o agente 1 terminar a 01.2"), "")
sys.exit(ruim)
PY
awk '{print} /^#### task-02/{print "\n```\n# comentario\n##### x\n```"}' "$D/bom.md" > "$D/cerca.md"; $O task "$D/cerca.md" task-02 | grep -q '^- \*\*gate'; ok $? 0 "título dentro de cerca de código não corta a task"
python3 "$R/skills/dev-plan/scripts/confere.py" "$D/cerca.md" >/dev/null; ok $? 0 "nem confunde o confere"
$O task "$D/bom.md" task-02 | grep -q '^- \*\*gate' && ! $O task "$D/bom.md" task-02 | grep -q 'task-01: '; ok $? 0 "recorta só a task pedida"
}

BLOCOS="prova versionado fila morte recurso plano"
for b in $BLOCOS; do ( novo "$b"; "t_$b"; echo "$F" > "$T/$b.rc" ) > "$T/$b.txt" 2>&1 & done; wait
for b in $BLOCOS; do cat "$T/$b.txt"; [ "$(cat "$T/$b.rc" 2>/dev/null)" = 0 ] || { echo "  FALHOU  bloco $b"; F=1; }; done
[ $F = 0 ] && echo "scripts: tudo ok"; exit $F
