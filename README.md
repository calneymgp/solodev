# solodev

> **Plan > Vibes.** Five Claude Code skills for solo devs who refuse to vibe-code and refuse enterprise ceremony.

```
/dev-brainstorm   →   /dev-plan   →   /dev-coding   →   /dev-ship
   BRIEF.md            PLAN.md         executes          optional closing

/dev-council  (a decision deserves a debate, any time)
```

---

## The fusion

solodev is not a new framework. It's a **distillation** — four of the best dev-discipline projects for AI coding, compressed into five lean skills that fit one person shipping fast.

```mermaid
flowchart TB
    MP["<b>Matt Pocock — skills</b><br/><sub>grilling · TDD vertical<br/>diagnose loop · to-prd · to-issues</sub>"]
    OS["<b>OpenSpec</b><br/><sub>spec-driven philosophy<br/>BRIEF → PLAN → archive lifecycle</sub>"]
    GSD["<b>get-shit-done</b><br/><sub>atomic task frontmatter<br/>must-haves · checkpoints · read_first</sub>"]
    ECC["<b>everything-claude-code</b><br/><sub>verification-loop · search-first<br/>anti-vibe patterns catalog</sub>"]
    KAR["<b>Karpathy rules</b><br/><sub>think before coding<br/>surgical changes · no speculation</sub>"]

    MP   --discipline--> SOLO
    OS   --philosophy--> SOLO
    GSD  --structure--> SOLO
    ECC  --catalog--> SOLO
    KAR  --DNA--> SOLO

    SOLO(("<b>solodev</b>"))

    SOLO --> B["/dev-brainstorm"]
    SOLO --> CO["/dev-council"]
    SOLO --> P["/dev-plan"]
    SOLO --> C["/dev-coding"]
    SOLO --> SH["/dev-ship"]

    style SOLO fill:#0ea5e9,stroke:#0369a1,stroke-width:3px,color:#fff
    style B fill:#f8fafc,stroke:#0ea5e9,stroke-width:1px,color:#0f172a
    style CO fill:#f8fafc,stroke:#0ea5e9,stroke-width:1px,color:#0f172a
    style P fill:#f8fafc,stroke:#0ea5e9,stroke-width:1px,color:#0f172a
    style C fill:#f8fafc,stroke:#0ea5e9,stroke-width:1px,color:#0f172a
    style SH fill:#f8fafc,stroke:#0ea5e9,stroke-width:1px,color:#0f172a
```

---

## Built for one person, not twenty

Most AI dev frameworks were written for **teams**: milestones, sprints, epics, OKRs, sub-rituals, agent boards, integration officers. You are not twenty people. You are one person shipping a feature this afternoon.

**solodev removes the ceremony.** What's left is the smallest set of disciplines that consistently prevents AI from making you regret asking it to code:

| You want | solodev gives you | We dropped |
|---|---|---|
| Stress-test the idea | `/dev-brainstorm` — 1 question at a time, with recommendation | Persona workshops, opportunity sizing |
| Decide with evidence | `/dev-council` — three opposing profiles, web research, one recommendation | Architecture review boards, weighted scoring matrices |
| Plan that survives reset | `/dev-plan` — phases → tasks → subtasks, every subtask owned by a numbered agent, verifiable acceptance | Sprints, milestones, estimates in points |
| Execute reliably | `/dev-coding` — one orchestrator, medium-effort executors, a high-effort advisor that fixes and scores each task, a single PR | Orchestration servers, shared state machines, agent boards |
| Ship what's verified | `/dev-ship` — reviews only what isn't proven yet, then your project's own gates | Release trains, change-advisory boards, sign-off matrices |

### The over-engineering tax (and why we refuse to pay it)

Solo devs lose more time to **planning theater** than to bad code. Symptoms you'll recognize:

- BRD → PRD → TDD → ADR → RFC → SDS for a CRUD endpoint
- 14-page spec where 2 paragraphs would land the same outcome
- Seven phases for a feature that fits in one
- Backlog grooming for a backlog you alone wrote yesterday
- A `must_haves` checklist with 30 items, of which 25 are obvious to anyone reading the code

**The 9 vs 10 rule:** a 9/10 *plan* you start today beats a 10/10 plan that takes three weeks. Don't polish the plan. The *code* is the opposite: subagents make quality cheap, so each task has to score 10 at its gate (9.5 is accepted only after two honest attempts, and it gets reported).

### What stayed

- **One question at a time** with a recommendation — never ten at once, never silent assumptions (Karpathy)
- **No code in the plan** — decisions, contracts, verifiable acceptance criteria; code lives in code
- **Vertical slices** — each task cuts schema → API → UI → test in a thin slice, not "all the models first"
- **Reset-friendly** — drop the session, read the `PLAN.md`, resume. Auto-sufficient on purpose.
- **Verify before done** — every acceptance criterion is grep/build/test-able; no "works correctly" allowed
- **Surgical changes** — touch what was asked; don't refactor adjacent code; don't add abstractions for hypothetical futures

### What we cut

- ❌ Sprints, epics, milestones, OKRs (you have phases, tasks and subtasks, and a small feature has one phase)
- ❌ Orchestration infrastructure (no server, queue or state machine — the `PLAN.md` and git are the state)
- ❌ Goal trees with 30 must-have rows (3–5 verifiable truths is enough)
- ❌ SUMMARY chaining between adjacent plans (false dependencies)
- ❌ User-setup documents separated from the plan (just put it inline)
- ❌ Gates that wait for a human (the quality gate is a subagent; you approve once, at the start)

---

## The five skills

### `/dev-brainstorm`

Structured grilling **before** you plan. Mirrors back what it understood (so a spoken, stream-of-consciousness idea doesn't get grilled in the wrong direction), triages the idea as S/M/L so a 30-minute task doesn't pay BRIEF tax, then asks one question at a time, always with a recommendation inline. Explores the codebase silently to answer what code can answer. Adds a product lens (empty/error/loading/permission states) and closes with a top-3 risk radar. Builds a one-page `BRIEF.md` live as decisions crystallize.

**Use when:** you have a raw idea and want to stress-test it before committing to a plan.

### `/dev-council`

Three subagents debate one decision. A domain specialist and a provocateur always sit; the third seat is a web researcher (stack, tools, architecture) or the customer's voice (product, UX, pricing). They give independent opinions with dated sources, then rebut each other. The main agent checks the facts that matter and closes with one recommendation, the real disagreement, and what would change its mind.

**Use when:** you're choosing a stack, a tool or a direction, and being wrong is expensive.

### `/dev-plan`

Transforms the `BRIEF.md` (or a finished discussion) into a `PLAN.md` structured as **phases → tasks → subtasks**. A phase ends in something you can demo, a task is a vertical slice, and every subtask belongs to one task and is owned by one numbered agent (`agente 1`, `agente 2`...). One agent per task is the default; independent blocks with separate files get 2 to 5. Drift is designed out up front: one owner per file, explicit order, and a written `contract` between agents. `depends_on` is the only source of order between tasks: a phase is a milestone, not a barrier. `resources` names what only one agent can use at a time (a test account, a port), so only that step waits. Each task also carries `size`, `ui` (where to see the screen), `advisor` (high, or xhigh for real risk), `read_first`, `acceptance` (verifiable), a short `must_pass` (about 2 minutes), and `rollback` (for tasks that touch migrations, public contracts, or prod data). The plan states its critical path and, once, the wide `broad_checks` and `final_checks`. `scripts/confere.py` audits it for file conflicts between tasks that would run together, missing owners and missing fields. Plus a Must-Haves block (truths, artifacts, key links) and a 60-second demo script that get verified at the end. Every material decision logs the choice plus the rejected alternative, and the plan ships as `draft` until an explicit `Approve` flips it to `ready`. **No code in the plan.**

**Use when:** the BRIEF is closed and you want an execution document that runs in one shot.

### `/dev-coding`

Takes the `PLAN.md` and runs it to the end as a **continuous queue**: a task starts as soon as its dependencies are merged and nothing running touches its files. It works by orchestrating the agents the plan already named. Same vocabulary as `/dev-plan`, same contract.

- **Executors** run on your session's model at **medium** effort, in parallel only when their files don't overlap.
- **Every 15 minutes** the orchestrator does a round: reads each agent's log and worktree, replaces the ones that are stuck or dead, and stops drift while it's small.
- **Every finished task** goes to an **advisor**: same model, **high or extra-high** effort, fresh context. It hunts silent bugs, code errors, messy functions, unused code and bad merges between subtasks, **fixes what it finds**, and scores the task. The target is 10; 9.5 is accepted after two attempts and shows up in the final report; below that the task is blocked.
- **UI work** is built and approved looking at the real screen, in the browser or in the desktop app itself. A test passing in a simulated browser (jsdom) never counts as seeing it, and tasks without UI never open a browser.
- **"It passed" is not proof; a record is.** Checks run through `scripts/orq.sh`, which stores commit, tree, command, exit code and output. The same check never runs twice on the same code.
- **The wide test run never holds the queue.** It runs in the background after each merge, in its own worktree. Red blocks dependents and delivery, not independent work.

The finished feature then goes through Must-Haves, a real smoke test, a use-case simulator and a final advisor. It all lands as a **single PR**. Dispatch briefs live in `BRIEFS.md`.

**Use when:** you have a plan in Markdown and want it executed, validated and ready to ship.

### `/dev-ship`

Reviews what is still unreviewed, then delivers the way your project already does (gates → PR → merge). If `/dev-coding` already validated the exact same code, the review is skipped; if something changed since, only the difference is reviewed: leftovers, author bugs, security, migrations, Must-Haves and demo. **It names no stack.** Type checker, linter and test runner belong in your repo's `scripts/ship-gates.sh`, and the skill carries the rules for a fast, trustworthy gate: measure first, run only what the diff touches, run independent steps in parallel, never check the same thing twice, and prove a new tool catches the same errors before swapping. Also runs standalone as a disciplined pre-commit review.

**Use when:** you want to ship, want a diff reviewed before committing, or your gate got slow.

---

## Install

```bash
git clone https://github.com/calneymgp/solodev.git
cd solodev && ./install.sh             # global   → ~/.claude/skills/
# or
cd solodev && ./install.sh --project   # project  → ./.claude/skills/
```

Open any Claude Code session and type `/` — the five skills appear in autocomplete.

## Workflow

```
1. > /dev-brainstorm
   Mirrors the idea back, triages S/M/L, asks one question at a time
   with a recommendation. .plans/<feature>/BRIEF.md is written live.

2. > /dev-plan
   Reads BRIEF + your CLAUDE.md + codebase, writes PLAN.md.
   Phases → tasks → subtasks, numbered agents, contracts, must-haves, demo script.

3. > /clear  (optional — reset context)
   PLAN.md is auto-sufficient.

4. > /dev-coding
   Continuous queue: agents execute → advisor fixes and scores → merge → next.
   A round every 15 min catches stuck agents. Then smoke test, use-case
   simulation and a final advisor. One PR.

5. > /dev-ship  (optional — /dev-coding delivers the way your project already does)
   Reviews only what /dev-coding hasn't validated, then gates → PR → merge.
   Done means verified, not "looks done".
```

Outputs live in:

```
.plans/<feature-slug>/
├── BRIEF.md          # /dev-brainstorm (optional)
├── PLAN.md           # /dev-plan       (source of truth)
├── DISCOVERY.md      # /dev-plan       (when library research was needed)
└── logs/             # /dev-coding     (logs, briefs and check records, never committed)
```

---

## Origin & credits

solodev cherry-picks what compounds across four leading dev-discipline projects for AI coding agents — and drops what doesn't fit a solo dev.

- **[Matt Pocock — skills](https://github.com/mattpocock/skills)** — `grill-with-docs` taught the "one question at a time, with recommendation, explore-codebase-first" pattern. `tdd` taught vertical tracer bullets (never horizontal slicing). `diagnose` taught "build the feedback loop first — that IS the skill". `to-prd` and `to-issues` showed independently-grabbable vertical slices.

- **[OpenSpec (Fission-AI)](https://github.com/Fission-AI/OpenSpec)** — `proposal.md` → `tasks.md` → archive lifecycle. The "agree before you build" anti-vibe philosophy.

- **[get-shit-done (gsd-build)](https://github.com/gsd-build/get-shit-done)** — per-task frontmatter (`type`, `slice`, `depends_on`, `files_modified`, `read_first`, `must_pass`), checkpoint patterns, and Must-Haves (truths/artifacts/key_links) for goal-backward verification. solodev keeps the spirit, drops the enterprise weight.

- **[design.md (Google Labs)](https://github.com/google-labs-code/design.md)** — separate concern; not pulled in directly. Worth knowing about for UI-token-heavy work.

- **[everything-claude-code (affaan-m)](https://github.com/affaan-m/everything-claude-code)** — the comprehensive catalog that helped identify which patterns actually compound (search-first, verification-loop) vs. which are framework-bound noise.

### Karpathy's anti-LLM rules baked in

- **Think before coding** — surface ambiguity, never assume in silence
- **Surgical changes** — touch only what was asked
- **Goal-driven** — vague tasks → verifiable criteria before starting
- **No speculative engineering** — minimum code that solves the actual problem

---

## What this is NOT

- **Not a framework.** No daemon, no state machine, no version pinning. Markdown files Claude reads, plus two small scripts it runs.
- **Not a methodology.** Skip `/dev-brainstorm` if the brief is already clear in your head. Skip Must-Haves on a 30-line script. Use it where it pays.
- **Not for teams.** Ten PMs + thirty engineers? Use full GSD or OpenSpec. solodev is the lean version for one person.
- **Not anti-AI.** It's pro-AI — by removing the "vibe" failure mode that makes AI coding unreliable for solo devs.

---

## Contributing

Open an issue if a pattern bites you in real solo-dev usage. Improvements should make the skills **shorter** and **sharper**, not longer.

PRs welcome if they reduce ceremony without sacrificing discipline.

## License

MIT — see [LICENSE](LICENSE). If you fork: keep the credits. The four upstream projects deserve the visibility.
