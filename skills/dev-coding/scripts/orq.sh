#!/usr/bin/env bash
# orq.sh — ferramentas do /dev-coding. Bash 3.2+ (Linux e macOS), sem flock nem setsid.
#   prepara <logs>                     cria a pasta de logs com os briefs e uma cópia deste script
#   task <PLAN.md> <task-01>           recorta a task do plano
#   prova <nome> [--pesada] [--de-novo] -- <comando>   roda na worktree atual e grava o registro
#   pega <recurso> <dono> · solta <recurso> <dono|--forca> · solta --todas   trava de recurso único
#   solta pesada.1 --forca             encerra o comando travado que segura a fila pesada
#   ronda [worktree...]                último sinal de cada agente, worktrees e travas
#   tempo                              tempo somado por prova
# Depois do prepara, use sempre a cópia em <logs>/orq.sh: a execução não muda se a skill for atualizada.
set -uo pipefail
AQUI="$(cd "$(dirname "$0")" && pwd -P)"; LOGS="${ORQ_LOGS:-$AQUI}"
# As travas valem para a máquina inteira: dois planos podem disputar a mesma conta ou CPU.
TRAVAS="${ORQ_TRAVAS:-/tmp/solodev-travas-$(id -un)}"
VAGAS="${ORQ_VAGAS:-1}"; MORTA=120   # segundos sem sinal para uma vaga pesada ser dada como órfã
die(){ echo "orq: $*" >&2; exit 2; }
mtime(){ stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null || echo 0; }
idade(){ echo $(( $(date +%s) - $(mtime "$1") )); }
nome_ok(){ case "$1" in ''|*[!A-Za-z0-9._-]*) die "nome inválido: '$1' (use letras, números, ponto, hífen)";; esac; }
em_logs(){ [ -d "$LOGS/provas" ] || die "rode 'orq.sh prepara <logs>' e use a cópia em <logs>/orq.sh"; }

prepara(){
  [ $# -eq 1 ] || die "uso: prepara <logs>"
  mkdir -p "$1/briefs" "$1/provas" || exit 2
  local d; d="$(cd "$1" && pwd -P)"
  D="$d" awk '/^<!-- arquivo: /{f=ENVIRON["D"] "/briefs/" $3; printf "" > f; next} /^<!-- fim -->/{f=""}
    f{while(i=index($0,"<logs>")) $0=substr($0,1,i-1) ENVIRON["D"] substr($0,i+6); print > f}' "$AQUI/../BRIEFS.md" || exit 2
  cp "$AQUI/orq.sh" "$d/orq.sh"
  if git -C "$d" rev-parse --git-dir >/dev/null 2>&1 && ! git -C "$d" check-ignore -q "$d/orq.sh"; then
    ( cd "$d" && x="$(git rev-parse --git-path info/exclude)" && mkdir -p "$(dirname "$x")" && echo "/$(git rev-parse --show-prefix)" >> "$x" )
  fi
  # Marcar [x] no PLAN.md não pode invalidar prova de código. Só vale em .plans/: noutra pasta pode haver código junto.
  ( cd "$d/.." && git rev-parse --show-prefix 2>/dev/null ) | grep -E '(^|/)\.plans/.' > "$d/.plano"
  echo "$d"; ls "$d/briefs"
}

task(){
  [ $# -eq 2 ] || die "uso: task <PLAN.md> <task-01>"
  awk -v t="$2" '/^[ \t]*(```|~~~)/{c=!c} !c && (/^##?#?#? /||/^---$/){on=($1=="####" && ($2==t || $2==t":"))} on{print; n=1} END{exit !n}' "$1" || die "$2 não está em $1"
}

# Vaga pesada: diretório com batimento. Sem batimento há mais de MORTA segundos, o dono morreu.
limpa_orfa(){
  [ -d "$1" ] && [ "$(idade "$1")" -gt "$MORTA" ] || return 0
  mkdir "$1.limpa" 2>/dev/null || { [ "$(idade "$1.limpa")" -gt "$MORTA" ] && rmdir "$1.limpa" 2>/dev/null; return 0; }
  [ -d "$1" ] && [ "$(idade "$1")" -gt "$MORTA" ] && rm -rf "$1"
  rmdir "$1.limpa" 2>/dev/null
}
VAGA=""; FILHO=""; BATE=""; EU=""
minha(){ [ -n "$VAGA" ] && [ "$(cat "$VAGA/dono" 2>/dev/null)" = "$EU" ]; }
libera(){ [ -z "$BATE" ] || kill "$BATE" 2>/dev/null; ! minha || rm -rf "$VAGA"; VAGA=""; BATE=""; }
# Bate enquanto este script OU o comando dele viver: morto o script, a vaga só abre quando o comando acabar.
batimento(){
  while kill -0 $$ 2>/dev/null || kill -0 -- "-$(cat "$VAGA/filho" 2>/dev/null || echo x)" 2>/dev/null; do minha || exit 0; touch "$VAGA"; sleep "${ORQ_BATE:-20}"; done
  ! minha || rm -rf "$VAGA"
}
interrompe(){ [ -z "$FILHO" ] || kill -TERM -- "-$FILHO" 2>/dev/null; libera; exit 143; }
pega_vaga(){
  mkdir -p "$TRAVAS"; local i avisou=""
  while :; do
    i=1; while [ "$i" -le "$VAGAS" ]; do
      limpa_orfa "$TRAVAS/pesada.$i"
      if mkdir "$TRAVAS/pesada.$i" 2>/dev/null; then
        VAGA="$TRAVAS/pesada.$i"; EU="$1 ($LOGS) #$$-$RANDOM"; echo "$EU" > "$VAGA/dono"
        set -m; batimento >/dev/null 2>&1 & BATE=$!; set +m
        return
      fi; i=$((i+1)); done
    [ -n "$avisou" ] || { echo "orq: na fila pesada, atrás de: $(cat "$TRAVAS"/pesada.*/dono 2>/dev/null | tr '\n' ' ')" >&2; avisou=1; }
    sleep 3
  done
}

PLANO="$(cat "$LOGS/.plano" 2>/dev/null)"
estado(){ if [ -n "$(git status --porcelain -- ':/' ${PLANO:+":(top,exclude)$PLANO"} 2>/dev/null)" ]; then echo suja; else echo limpa; fi; }
arvore(){ git ls-tree -r --full-tree HEAD | P="$PLANO" awk -F'\t' 'ENVIRON["P"]=="" || index($2,ENVIRON["P"])!=1' | git hash-object --stdin | cut -c1-12; }
prova(){
  em_logs; [ $# -ge 1 ] || die "uso: prova <nome> [--pesada] [--de-novo] -- <comando>"
  local nome="$1" pesada="" denovo="" arv com est reg cmd saida t0 t1 t2 rc; shift; nome_ok "$nome"
  while [ $# -gt 0 ]; do case "$1" in --pesada) pesada=1;; --de-novo) denovo=1;; --) shift; break;; *) die "opção desconhecida: $1 (o comando vem depois de --)";; esac; shift; done
  [ $# -gt 0 ] || die "faltou o comando depois de --"
  com="$(git rev-parse --short=12 HEAD 2>/dev/null)" || die "rode dentro da worktree, com ao menos um commit"
  arv="$(arvore)"; est="$(estado)"; reg="$LOGS/provas/registro.tsv"
  cmd="$(printf '%s ' "$@" | tr '\t\n' '  ' | sed 's/ $//') [em $(git rev-parse --show-prefix)]"
  if [ -z "$denovo" ] && [ "$est" = limpa ] && [ -f "$reg" ]; then
    # Mesmo comando, mesma árvore limpa: se o registro mais novo é verde, vale e não repete.
    local ja; ja="$(C="$cmd" awk -F'\t' -v a="$arv" '$3==a && $5=="limpa" && $10==ENVIRON["C"]{l=($6==0 ? $0 : "")} END{print l}' "$reg")"
    if [ -n "$ja" ]; then echo "$ja" | awk -F'\t' '{printf "PROVA %s · JÁ PROVADA em %s · saída 0 · árvore %s · %s\n",$2,$1,$3,$9}'; return 0; fi
  fi
  trap libera EXIT; trap interrompe INT TERM HUP
  t0=$(date +%s); [ -z "$pesada" ] || pega_vaga "$nome"; t1=$(date +%s)
  saida="$LOGS/provas/$(date +%m%d-%H%M%S)-$nome-$$.txt"
  set -m   # grupo próprio: interromper leva junto os processos que o comando abriu
  if [ $# -eq 1 ]; then bash -e -o pipefail -c "$1" </dev/null >"$saida" 2>&1 & else "$@" </dev/null >"$saida" 2>&1 & fi
  FILHO=$!; [ -z "$VAGA" ] || echo "$FILHO" > "$VAGA/filho"; wait "$FILHO"; rc=$?; FILHO=""; set +m
  t2=$(date +%s); libera
  { [ "$arv" = "$(arvore)" ] && [ "$est" = "$(estado)" ]; } || est=mudou
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(date '+%F %H:%M')" "$nome" "$arv" "$com" "$est" "$rc" "$((t2-t1))" "$((t1-t0))" "$saida" "$cmd" >> "$reg"
  echo "PROVA $nome · saída $rc · $((t2-t1))s (fila $((t1-t0))s) · commit $com · árvore $arv ($est) · $saida"
  if [ "$est" != limpa ]; then
    echo "ATENÇÃO: árvore $est, este registro não vale como prova. Commite e rode de novo. Se é cache ou link que a checagem cria, ignore em $(git rev-parse --git-path info/exclude), que vale para todas as worktrees:"
    git status --porcelain | head -5
  fi
  if [ "$rc" -eq 0 ]; then tail -n 12 "$saida"; else tail -n 40 "$saida"; fi
  return "$rc"
}

pega(){
  em_logs; [ $# -eq 2 ] || die "uso: pega <recurso> <dono>"; nome_ok "$1"; mkdir -p "$TRAVAS"
  case "$1" in pesada.*) die "a fila pesada é automática: use prova --pesada";; esac
  local d="$TRAVAS/recurso.$1" eu="$2 ($LOGS)"
  if mkdir "$d" 2>/dev/null; then echo "$eu" > "$d/dono"; echo "é seu: $1"; return 0; fi
  [ "$(cat "$d/dono" 2>/dev/null)" = "$eu" ] && { echo "já era seu: $1"; return 0; }
  echo "ocupado: $1, com $(cat "$d/dono" 2>/dev/null) há $(( $(idade "$d") / 60 )) min. Faça outra parte e tente depois."; return 75
}
# Encerra o comando, não a vaga: quem apaga a pasta é o dono ou o batimento, quando o comando morrer.
solta_pesada(){
  local d="$TRAVAS/$1" g i=0; [ "$2" = --forca ] || die "a vaga abre sozinha; --forca encerra o comando que está nela"
  [ -d "$d" ] || { echo "já estava livre: $1"; return 0; }
  g="$(cat "$d/filho" 2>/dev/null)"; case "$g" in ''|*[!0-9]*) die "$1 ainda não tem comando; tente de novo em instantes";; esac
  echo "encerrando: $(cat "$d/dono")"; kill -TERM -- "-$g" 2>/dev/null
  while kill -0 -- "-$g" 2>/dev/null; do i=$((i+1)); [ "$i" -lt 10 ] || { kill -KILL -- "-$g" 2>/dev/null; break; }; sleep 1; done
  echo "encerrado; a vaga abre em até ${ORQ_BATE:-20} s"
}
solta(){
  em_logs; local d
  if [ "${1:-}" = --todas ]; then   # as deste plano: no fim, ou ao retomar uma sessão que morreu
    for d in "$TRAVAS"/recurso.*; do case "$(cat "$d/dono" 2>/dev/null)" in *"($LOGS)") rm -rf "$d"; echo "livre: ${d##*/recurso.}";; esac; done; return 0
  fi
  [ $# -eq 2 ] || die "uso: solta <recurso> <dono|--forca> | solta --todas"; nome_ok "$1"
  case "$1" in pesada.*) solta_pesada "$@"; return;; esac
  d="$TRAVAS/recurso.$1"; [ -d "$d" ] || { echo "já estava livre: $1"; return 0; }
  [ "$2" = --forca ] || [ "$(cat "$d/dono" 2>/dev/null)" = "$2 ($LOGS)" ] || die "$1 é de $(cat "$d/dono")"
  rm -rf "$d"; echo "livre: $1"
}

ronda(){
  em_logs; local f w u m x
  echo "== $(date +%H:%M) · agentes (minutos desde o último sinal)"
  ls -t "$LOGS"/*.log 2>/dev/null | head -12 | while IFS= read -r f; do printf '%4d min  %-22s %s\n' "$(( $(idade "$f")/60 ))" "$(basename "$f" .log)" "$(tail -n 1 "$f" | cut -c1-150)"; done
  for w in "$@"; do
    [ -d "$w" ] || continue
    u="$(git -C "$w" log -1 --format='%h há %cr: %s' 2>/dev/null | cut -c1-110)"; m=""
    while IFS= read -r x; do { [ -n "$x" ] && [ -e "$w/$x" ]; } || continue; x="$(idade "$w/$x")"; { [ -n "$m" ] && [ "$m" -le "$x" ]; } || m="$x"; done <<EOF
$(git -C "$w" status --porcelain 2>/dev/null | cut -c4- | head -40)
EOF
    echo "-- $(basename "$w") · $u · não commitados: $(git -C "$w" status --porcelain 2>/dev/null | wc -l | tr -d ' ')${m:+, último mexido há $((m/60)) min}"
  done
  echo "== travas (máquina)"; for f in "$TRAVAS"/pesada.* "$TRAVAS"/recurso.*; do
    [ -f "$f/dono" ] || continue
    x=" · há $(( $(idade "$f/dono")/60 )) min"
    f="${f%/}"; echo "$(basename "$f" | sed 's/^recurso\./recurso: /') · $(cat "$f/dono")$x"
  done
  echo "== última saída de prova"; f="$(ls -t "$LOGS"/provas/*.txt 2>/dev/null | head -1)"; [ -z "$f" ] || echo "$(( $(idade "$f")/60 )) min  $f"
  uptime
}
tempo(){ em_logs; [ -f "$LOGS/provas/registro.tsv" ] || die "nenhuma prova ainda"
  awk -F'\t' '{n[$2]++; d[$2]+=$7; q[$2]+=$8; f[$2]+=($6!=0); D+=$7; Q+=$8} END{for(k in n) printf "%6.1f min  fila %5.1f  %3dx  vermelhas %d  %s\n",d[k]/60,q[k]/60,n[k],f[k],k; printf "%6.1f min  fila %5.1f  TOTAL\n",D/60,Q/60}' "$LOGS/provas/registro.tsv" | sort -rn; }

c="${1:-}"; [ $# -eq 0 ] || shift
case "$c" in prepara|task|prova|pega|solta|ronda|tempo) "$c" "$@";; *) sed -n '2,11p' "$0"; exit 2;; esac
