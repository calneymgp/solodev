#!/usr/bin/env python3
"""confere.py <PLAN.md> — audita a estrutura do plano: dependências, conflitos de arquivo e de recurso,
donos, campos e caminho crítico. Só lê. Sai com 1 se achar ERRO."""
import itertools, posixpath, re, sys

txt = open(sys.argv[1], encoding="utf-8").read()
txt = re.sub(r"^[ \t]*(```|~~~).*?^[ \t]*\1[ \t]*$", "", txt, flags=re.M | re.S)   # título dentro de cerca de código não é título
migracao = re.search(r"^type:\s*migration\b", txt, re.M)
erros, avisos, sem_rec, cruzam = [], [], [], []

def campo(bloco, nome):
    m = re.search(rf"^- \*\*{nome}:\*\*[ \t]*(.*(?:\n(?!- \*\*|#).*)*)", bloco, re.M)
    return re.sub(r"<!--.*?-->", "", m.group(1), flags=re.S).strip() if m else None

def limpo(s):
    """Tira o que está entre parênteses, menos dentro de crase (path pode ter parênteses)."""
    n, crase, out = 0, False, ""
    for ch in s:
        if ch == "`" and n == 0: crase = not crase
        if ch == "(" and not crase: n += 1
        if n == 0: out += ch
        if ch == ")" and not crase: n = max(0, n - 1)
    return out

def lista(s):
    """Conteúdo do primeiro [...], respeitando colchetes internos."""
    n, out = 0, ""
    for ch in s or "":
        if ch == "]":
            n -= 1
            if n == 0: return out
        if n: out += ch
        if ch == "[": n += 1
    return s or ""

def pastas(a, b):
    """Pasta ou glob de um lado que pode conter arquivo do outro."""
    raiz = lambda p: re.split(r"[*?{]", p)[0].rstrip("/") if re.search(r"[*?{]", p) else p
    return sorted({min(x, y, key=len) for x in a for y in b if x != y and
                   any(p == q or p.startswith(q + "/") for p, q in ((raiz(x), raiz(y)), (raiz(y), raiz(x))))})

T, dono_agente, fases, marco = {}, {}, [], []
partes = re.split(r"^(#{2,4} .*)$", txt, flags=re.M)
for tit, corpo in zip(partes[1::2], partes[2::2]):
    if re.match(r"### (Fase|Phase) ", tit): fases.append([]); marco.append((tit[4:].split(":")[0], corpo)); continue
    m = re.match(r"#### (task-\d+)", tit)
    if not m: continue
    t, subs = m.group(1), {}
    if t in T: erros.append(f"{t} aparece duas vezes")
    if fases: fases[-1].append(t)
    for sm in re.finditer(r"^\s+- \[.\] \*\*(\d+\.\d+)\*\*(.*(?:\n(?!\s+- \[|- \*\*|#).*)*)", corpo, re.M):
        s, ag, fm = sm.group(1), re.search(r"\(agente (\d+)[),]", sm.group(2)), re.search(r"files_modified:(.*)", sm.group(2), re.S)
        fs = {posixpath.normpath(p) for p in re.findall(r"`([^`\s][^`]*)`", limpo(fm.group(1)))} if fm else set()
        ref = re.findall(r"\bos de (\d+\.\d+)", fm.group(1)) if fm else []   # "os de 01.1" herda a lista da outra subtask
        for x in ref: fs |= subs.get(x, (0, set()))[1]
        subs[s] = (ag and ag.group(1), fs)
        if not ag: erros.append(f"{s} sem agente dono")
        if not fm: erros.append(f"{s} sem files_modified")
        elif not fs and not re.match(r"\s*`?nenhum", fm.group(1)): erros.append(f"{s}: files_modified sem path entre crases")
        if int(s.split(".")[0]) != int(t[5:]): erros.append(f"{s} está dentro da {t}")
        if ag and dono_agente.setdefault(ag.group(1), t) != t: erros.append(f"agente {ag.group(1)} atravessa {dono_agente[ag.group(1)]} e {t}")
    if not subs: erros.append(f"{t} sem subtasks")
    for c in ("depends_on", "ui", "advisor", "agents", "must_pass", "acceptance", "gate"):
        if campo(corpo, c) is None: erros.append(f"{t} sem `{c}`")
    dep = limpo(lista(campo(corpo, "depends_on"))); deps = set(re.findall(r"task-\d+", dep))
    if dep.strip() and not deps: erros.append(f"{t}: depends_on '{dep.strip()}' não tem task no formato `task-01`")
    r = campo(corpo, "resources"); rec = set(re.findall(r"`([^`]+)`", limpo(r or ""))) - {"nenhum"}
    if r is None: sem_rec.append(t)
    elif not rec and not re.match(r"`?nenhum", r): avisos.append(f"{t}: escreva cada item de `resources` entre crases")
    espera = {}
    for a, l in re.findall(r"^\s*- `agente (\d+)`(.*)$", campo(corpo, "agents") or "", re.M):
        e = re.search(r"espera ([^·;]*)", l); espera[a] = set(re.findall(r"\d+", re.sub(r"task-\d+|\d+\.\d+", "", e.group(1)))) if e else set()
        if re.search(r"task-\d+", l): cruzam.append(t)
    meus = {a for a, _ in subs.values() if a}
    for a, es in espera.items():
        if es - meus: erros.append(f"{t}: agente {a} espera agente de fora da task ({', '.join(sorted(es - meus))}); use `depends_on`")
    T[t] = dict(contract=campo(corpo, "contract"), deps=deps, subs=subs, espera={a: es & meus for a, es in espera.items()}, meus=meus,
                files=set().union(*[f for _, f in subs.values()]), rec=rec,
                adv="xhigh" if "xhigh" in (campo(corpo, "advisor") or "")[:12] else "high", size=(re.search(r"[SML]\b", campo(corpo, "size") or "") or [""])[0])
if not T: sys.exit("nenhuma task no formato '#### task-01: ...'")

def fecho(n, viz, vistos=()):
    if n in vistos: raise ValueError(" → ".join([*vistos, n]))
    r = set()
    for d in viz(n): r |= {d} | fecho(d, viz, (*vistos, n))
    return r
for t, v in T.items():
    for d in sorted(v["deps"] - T.keys()): erros.append(f"{t} depende de {d}, que não existe")
    v["deps"] &= T.keys()
if migracao:   # só aqui a fase é barreira
    for i, (nome, corpo) in enumerate(marco):
        for c in ("entrada", "rollback") if i else ("rollback",):
            if fases[i] and not campo(corpo, c): erros.append(f"{nome} sem `{c}` (obrigatório em migration)")
    for antes_, depois in zip(fases, fases[1:]):
        for t in depois: T[t]["deps"] |= set(antes_)
try: antes = {t: fecho(t, lambda n: T[n]["deps"]) for t in T}
except ValueError as e: sys.exit(f"ERRO: dependência circular: {e}")

def disputa(quem, a, b, conserto):
    if c := sorted(a & b): erros.append(f"{quem} e dividem arquivo: {', '.join(c)} → {conserto}")
    if c := pastas(a, b): avisos.append(f"{quem} e podem dividir arquivo em {', '.join(c)}: liste os arquivos, não a pasta")
for a, b in itertools.combinations(T, 2):
    if a in antes[b] or b in antes[a]: continue
    disputa(f"{a} e {b} são independentes", T[a]["files"], T[b]["files"], "crie `depends_on` (mesmo arquivo)")
    if c := T[a]["rec"] & T[b]["rec"]: avisos.append(f"{a} e {b} disputam recurso: {', '.join(sorted(c))} → isole ou deixe a etapa na trava")
for t, v in T.items():
    ag = {a: set().union(*[f for d, f in v["subs"].values() if d == a]) for a in v["meus"]}
    try: ant = {a: fecho(a, lambda n: v["espera"].get(n, set())) for a in ag}
    except ValueError as e: erros.append(f"{t}: agentes esperam em círculo: {e}"); continue
    for a, b in itertools.combinations(sorted(ant, key=int), 2):
        if a not in ant[b] and b not in ant[a]: disputa(f"{t}: agentes {a} e {b} correm juntos", ag[a], ag[b], "um espera o outro")
    if len(ant) > 1 and not v["contract"]: erros.append(f"{t} tem {len(ant)} agentes e não tem `contract`")
if curtos := sorted({p for v in T.values() for p in v["files"] if re.match(r"[A-Z]/", p)}): avisos.append(f"path abreviado ({curtos[0]}...): escreva por extenso, senão o conflito com o path completo passa despercebido")
if cruzam: avisos.append(f"`agents` fala de outra task em {', '.join(dict.fromkeys(cruzam))}; a ordem entre tasks é só do `depends_on`")
if sem_rec: avisos.append(f"sem `resources`: {', '.join(sem_rec)}")
for c in ("broad_checks", "final_checks"):
    if f"**{c}:**" not in txt: avisos.append(f"plano sem `{c}`")

def peso(c): return sum({"S": 1, "L": 3}.get(T[x]["size"], 2) for x in c), len(c)   # o tamanho conta, não só a quantidade
def corrente(t): return max((corrente(d) for d in sorted(T[t]["deps"])), key=peso, default=[]) + [t]
crit = max((corrente(t) for t in T), key=peso)
print(f"{len(T)} tasks · {len(dono_agente)} agentes · xhigh em {sum(v['adv'] == 'xhigh' for v in T.values())}")
print(f"Caminho crítico: {' → '.join(x[5:] for x in crit)} ({len(crit)} de {len(T)} tasks)" + "".join(f" · {x} é L" for x in crit if T[x]["size"] == "L"))
print("Começam já:", ", ".join(t for t in T if not T[t]["deps"]))
if len(T) >= 5 and len(crit) * 2 > len(T): avisos.append("caminho crítico passa da metade das tasks: encurte ou justifique em 1 linha")
if len(T) > 2 and sum(v["adv"] == "xhigh" for v in T.values()) * 2 > len(T): avisos.append("mais da metade das tasks em xhigh: reveja uma por uma")
for e in erros: print("ERRO:", e)
for a in avisos: print("aviso:", a)
print("ok" if not erros else f"{len(erros)} erro(s)")
sys.exit(bool(erros))
