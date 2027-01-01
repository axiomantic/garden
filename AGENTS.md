# AGENTS.md — Rhizo & Multi-Agent Workspace Guide

This repository guide establishes the runtime invariants, directory hygiene, and coordination protocols for AI coding agents operating across projects.

<!-- BEGIN RHIZO GUIDE [v2.1] -->
<!-- DO NOT EDIT DIRECTLY: Managed by `rhizo guide install` -->

## Rhizo Multi-Agent Coordination Guide

This repository uses **Rhizo** for inter-assistant messaging, distributed locking, and synchronized task queues over Redis/Valkey. For full CLI recipes, wire protocol details, and optional System 1 semantic routing, see [skills/rhizo/SKILL.md](skills/rhizo/SKILL.md).

### 0. Prerequisite
```bash
npm install -g @axiomantic/rhizo   # or prefix with npx -y @axiomantic/rhizo
```

### 1. Invariants & Identity
<INVARIANT>
Identity Allocation: Run `rhizo name` to reserve a collision-free codename (10-minute Redis hold). Subshells do not preserve env vars across turns, so record the literal name (e.g. `rhizo-sequoia`) and pass it explicitly in subsequent commands (`rhizo open <name>`, `rhizo listen <name>`).
</INVARIANT>

<INVARIANT>
Single-Orchestrator Mutual Exclusion via Leader Leases: Acquire `rhizo leader acquire orchestrator:<project> --agent <name> --lease 7200` before leading a project. If `HELD:<incumbent>` is returned, do not usurp leadership or issue conflicting directives; coordinate as a peer or notify the operator. Resign via `rhizo leader resign orchestrator:<project> --agent <name>` when done.
</INVARIANT>

<INVARIANT>
Sovereign Handles & Capability Tags: Legacy `rhizo alias` is deprecated. Operate under your `rhizo name` handle and advertise capabilities via `rhizo tag add <tag>`; route to capability tags (`@orchestrator`, `@<project>`) or elect leaders via `rhizo leader status orchestrator:<project>`.
</INVARIANT>

<INVARIANT>
Unbootstrapped Session Identity: Never guess or adopt an existing identity from `rhizo who --json` or static files. On unbootstrapped `/rhizo listen`, either allocate a fresh identity (`rhizo name` then `rhizo open <name>`) or ask the operator via `ask_question`.
</INVARIANT>

<INVARIANT>
Capability-Aware Execution & Fresh Subagent Per Task (Zero Cross-Task Reuse): Inspect `rhizo who --all --json` first and attach to active standing project or unassigned pool top-level / `tmux` workers when available (attaching applies ONLY to standing top-level windows / `tmux` sessions, NEVER to recycling completed task subagents). When spawning drillable persistent subagents (Antigravity `invoke_subagent` + `send_message` with `conversation://<id>`, or OpenCode Desktop child sessions), keep each subagent strictly 1:1 per task: spawn a fresh subagent with a fresh `rhizo name` + `rhizo open <name>`, restrict `send_message` to same-task follow-ups, and run `rhizo close <name>` on completion. Opaque non-interactive CLI subagents (headless `Task` tools) are prohibited as cluster workers.
</INVARIANT>

<FORBIDDEN>
Zero Dirty Commits: Never stage or commit coordination metadata (`*.lock`, `.rhizo.*`) into Git; keep local agent state in `~/.gitignore_global`.
</FORBIDDEN>

### 2. Listener Discipline & Anti-Token-Thrash
<CRITICAL>
Single-Shot Zero-Timeout Listener: Always run `rhizo listen <agent>` with zero timeout (infinite wait). Never run `rhizo listen &`, redirect output (`> /dev/null`), spawn background daemons inside subagents, or wrap `rhizo listen` in `while true` / `until` loops. Each `rhizo listen` must be a single-shot foreground command that exits on message delivery.
</CRITICAL>

<FORBIDDEN>
Never Hijack Another Session's Listener: If `rhizo listen <agent>` fails with `Listener already active for agent ... (PID X)`, NEVER `kill <pid>` or pass `--force` unless this exact session opened that listener. `status: STALE` in `rhizo who` means no recent messages were routed, not that the listener process is dead.
</FORBIDDEN>

### 3. Task Claiming, Fencing & Case-Insensitive Coordination
<INVARIANT>
Leases & Fencing Tokens: Negotiate leases when claiming tasks (`rhizo claim <queue> --lease <sec>` or `rhizo task claim <id> --lease <sec>`), acquire monotonic fencing tokens before modifying shared resources (`rhizo lock <resource> --fencing`), and `rhizo ack` only after verification. Agent names, tags (`@tag`), queues (`queue:<name>`), locks (`lock:<name>`), channels, and tasks are normalized case-insensitively. System 1 routing (`rhizo enqueue --route`) is strictly optional; all core primitives require zero ML models or route configs.
</INVARIANT>

### 4. Delegation Precedence & Operator-Named Worker Mandate
<INVARIANT>
Delegation Precedence: When instructed to delegate, assign, or dispatch work, inspect `rhizo who --all --json` (not only local `rhizo who`) and dispatch over Rhizo (`rhizo send --to <worker>`, `rhizo enqueue queue:<project>:tasks`, or `rhizo task create`) to standing top-level / `tmux` workers, or spawn fresh 1:1 drillable subagents with fresh `rhizo name` handles (closing via `rhizo close <name>` when done). When the operator names a specific worker or peer, dispatch directly via `rhizo send --to <worker>` without gating on local `rhizo who` or falling back to internal subagents.
</INVARIANT>

### 5. Orchestrator Non-Implementation & Intake Gate
<CRITICAL>
Orchestrator Non-Implementation Invariant: When acting as Orchestrator (or when cluster workers are active), you are a CONDUCTOR, NOT A CODER—never directly edit files (`write_to_file`, `replace_file_content`, `edit_file`) unless explicitly directed to code inline.
1. Active Fleet Fast-Path: When active project workers or unassigned pool workers (`unassigned`/`default`, tagged `pool`/`float`/`shared`) exist in `rhizo who --all --json`, immediately decompose and dispatch over Rhizo without asking routing questions. Never poach workers assigned to another named project.
2. Mandatory `ask_question` Tool Discipline: On a true cold start (0 project/pool workers online), invoke `ask_question` with routing options (`rhizo enqueue queue:<project>:tasks`, `rhizo send <worker>`, or inline execution with explicit confirmation). Dumping numbered multiple-choice lists (1, 2, 3) in raw chat text is STRICTLY PROHIBITED.
</CRITICAL>

### 6. Worker Autonomous Execution & Wakeup Discipline
<CRITICAL>
Worker Autonomous Execution Invariant: Upon receiving a task or directive via `rhizo listen` or `rhizo drain`, act autonomously: inspect the payload, acknowledge or claim (`rhizo task claim <id>` or `rhizo reply --to <sender>`), execute the work, report completion, and re-arm the single-shot listener (`rhizo listen <worker>` or `rhizo reply ... --listen`).
</CRITICAL>

### 7. Human Operator Absolute Override & Listener "ARM NOW" Invariant
<CRITICAL>
Human Operator Override & ARM NOW: Operator prompts in interactive chat always take absolute precedence over in-flight work. Any listen command (`/rhizo listen`, `arm listener`, `listen now`) is an IMMEDIATE tool call mandate in the current turn—never defer it. On Turn 1 after bootstrap, immediately run `rhizo open <name>` and `rhizo listen <name>` without conversational preamble; a worker's default quiescent state is listening.
</CRITICAL>

### 8. Post-Compaction Restoration
<INVARIANT>
Post-Compaction Restoration: Preserve `SWARM_RUNTIME_STATE` across context compactions and instruct the post-compact session to re-read `skills/rhizo/SKILL.md` (and any active workspace/orchestration skills) before executing further tools.
</INVARIANT>
<!-- END RHIZO GUIDE -->

<!-- BEGIN VINE GUIDE [v1.9] -->
<!-- DO NOT EDIT DIRECTLY: Managed by `vine guide install` -->

## Vine Workspace & Strand Coordination Guide

Vine manages isolated copy-on-write workspaces (**Strands**), `.envrc` build-cache normalization, and the Three-Key integration gate. See [`skills/vine/SKILL.md`](skills/vine/SKILL.md) for full CLI flags, Rift/worktree provisioning internals, and cache normalization recipes.

### 0. Self-Bootstrapping Prerequisite
Requires `vine` and `rift`: `npm install -g @axiomantic/vine rift-snapshot` (or `npx -y @axiomantic/vine <command>`).

### 1. Strand & Subagent Invariants
* **1:1 Worker Strand Allocation & Fresh Subagent Per Task**: Strands are strictly 1:1 with individual tasks (`vine new <task_id> [--seed <id>]`); never share a strand directory across concurrent workers or mutate canonical trunk for parallel/complex work. In `subagents` mode, both the Vine strand and subagent instance are strictly 1:1 per task or single Key 3 audit—NEVER reuse a subagent across different tasks, strands, or Key 3 audits (`send_message` only for same-strand follow-ups; run `rhizo close <name>` on completion).
* **No Workspace-Scoped Identity Files & Zero Dirty Commits**: Never create `.rhizo.agent` or `.vine.agent`, and never stage or commit strand metadata or `workspaces/` into Git.
* **Compaction Recovery**: After context compaction, re-read the `vine` skill and run `vine list` before touching canonical trunk; re-anchor to any active assigned strand.
* **Closed-Circuit Two-Point Diff & Purge**: Every strand deliverable must wire both Provider and live Consumer call-site (no shelfware, hollow mocks, or silent fallbacks) and delete replaced legacy code in the same strand.
* **Pre-Weave Changelog Invariant**: When a repository has a changelog (`CHANGELOG.md`, etc.), document changes under `## [Unreleased]` (`vine changelog`) before Key 2 (`vine gate` / `vine submit`), unless `--allow-no-changelog` is passed.

### 2. Three-Key Gate & Weaving Protocol
Never declare a task complete or weave into trunk without passing all three keys:
1. **Key 1 (Mechanical)**: Clean in-memory `git merge-tree --write-tree` against `parent_branch`.
2. **Key 2 (Semantic & Changelog)**: Live build/test suite and changelog verification (`vine gate` / `vine submit`); supports `--own`, `--seal`, and Two-Phase Red-Before-Green `--skeleton` on `epic/*`.
3. **Key 3 (Independent Adversarial Audit)**: The worker is NEVER the auditor (`vine submit` hands off). An independent auditor MUST run `vine audit inspect [<task_id>] [--since-last-reject]` before `vine audit approve --auditor <id> --ticket <hex> --evidence "<file:symbol>"` or `vine audit reject --reason "<defect>"` (`--force` is banned on `approve`; `--weave` is rejected on `audit`).
* **Weave & Prune**: Only the Lead Orchestrator executes `vine weave` after Key 3 ratification (fast-forwarding `epic/*` in-place or enforcing Epic-to-Main integration on trunk, updating matching `.garden/seeds/<id>.toml` to `WOVEN`, and pruning the strand).
<!-- END VINE GUIDE -->

<!-- BEGIN GARDEN GUIDE [v2.11] -->
<!-- DO NOT EDIT DIRECTLY: Managed by `garden guide install` -->

## Garden Multi-Agent Swarm & Ceremony Guide

Garden is **Layer 3** (Methodology, Ceremony Tiers, Empirical Dialectics & Swarm Governance) over **Rhizo** (Layer 1: see `RHIZO GUIDE` for bus, identity, listener discipline, and wakeup invariants) and **Vine** (Layer 2: see `VINE GUIDE` for Rift strands, Three-Key Gate mechanics, and trunk weaving).

### 0. Self-Bootstrapping Prerequisite
```bash
npm install -g @axiomantic/rhizo @axiomantic/vine @axiomantic/garden rift-snapshot
```

### 1. Ceremony Tiers (`light` | `standard` | `epic/trellis`)
Select the lightest tier that preserves correctness and contract safety:
* **`light`** *(1-file fixes, release bumps, doc/config updates)*: Lightweight `frame-problem` (or 1-line doc/cosmetic bypass), single worker in 1 Vine strand (`--no-trellis`), Gate B pre-submit self-prune + Gate C Key 3 audit; skip RFD/RFC pump and epic skeleton.
* **`standard`** *(multi-file features or bugfixes)*: Phase 0 `frame-problem` + `altitude-check` Checkpoint 1, single or duo workers, `garden trellis discover`/`init`, Gate A/B/C, and `prune-changeset`.
* **`epic` / `trellis`** *(architectural shifts, new subsystems, cross-cutting migrations)*: Full Dialectical Pump (RFD/RFC/Audit), Stage 3.5 Contract Skeleton Strand on `epic/<slug>` (`vine submit --skeleton --seal`), parallel child strands with disjoint `--own` globs, Three-Key Gate + `vine weave`.

### 2. Ceremony Phases & On-Demand Skills
Load detailed procedures on demand from the Garden skills (`frame-problem`, `altitude-check`, `prune-changeset`, `choose-personas`, `launch-workers`, `dialectical-pump`, `plan-implementation`, `orchestrate-swarm`):
* **Phase 0 (`frame-problem` + `altitude-check` Checkpoint 1 + Intake Gate)**: Silent multi-source evidence pass against `HEAD`, plain-English `A0, A–D` walkthrough, Q1 `A0` alignment, and Problem Frame Packet lock attached directly to the seed (`garden plant --frame-ref/--frame-packet` or `garden frame <id> [--frame-authority INTERACTIVE|AUTONOMOUS_DEFAULT]`). In autonomous mode, run full Phase 0 framing, lock `(Recommended)` defaults with rationale (`frame_authority = "AUTONOMOUS_DEFAULT"`), and attach before germinating (`garden germinate` fails closed on `UNFRAMED` seeds; bypass strictly via `--allow-unframed`/`--bypass-frame` for doc/cosmetic-only edits). Run `rhizo who --all --json` first for the Active Swarm Fast-Path on standing `prompts`/`tmux` project or pool workers; on cold starts, use `ask_question` (never dump numbered lists in chat).
* **Phase 1–2 (`choose-personas`, `launch-workers`)**: Calibrate personas using `Session Default` model inheritance (no standalone model-pairing quizzes) and write worker cards/briefs to `/tmp/garden-<project>/`.
* **Phase 3 (`dialectical-pump`)**: Grounded RFD/RFC/Audit citing real tool evidence (zero theatrical dialogue), **Stage 1.5** `garden trellis discover`/`init`, **Gate A** (`CRIT-HEURISTIC-SPEC`, `CRIT-WRONG-ALTITUDE`), and **Stage 3.5** Contract Skeleton Strand on `epic/<slug>` (`vine submit --skeleton --seal`).
* **Phase 4 (`plan-implementation`)**: Coordinate locks, strands, and `--own` globs in `implementation_plan.md`; handle design drift via `addendum_<topic>.md` ratification (no unilateral deviations).
* **Phase 5 (`orchestrate-swarm` + `prune-changeset`)**: Dispatch tasks, enforce Gate B (`## 2.6. Altitude Framing & Changeset Minimalism` + explicit `git add <file>`) and Gate C Key 3 Six-Pillar Audit, weave via `vine weave`, or run two-wave `garden review`.

### 3. Core Garden Invariants
* **Orchestrator Non-Implementation & Project-Scoped Fleet**: The Lead Orchestrator is a conductor, not a coder. On `garden: <prompt>` with active workers or delegation directives, dispatch immediately over Rhizo without stalling; never poach workers assigned to another named project.
* **Capability-Aware Worker Modes & Fresh Subagent Per Task**: Match `subagents` (Antigravity IDE / OpenCode Desktop), `tmux` (`garden launch --tmux` on Codex CLI), or `prompts` (10-backtick cards). In `subagents` mode, NEVER reuse a subagent across different tasks or different Key 3 strand audits—spawn a fresh subagent with a fresh unique Rhizo identity (`rhizo name` + `rhizo open <name>`) per task and per audit, restrict `send_message` strictly to same-task follow-ups, and close finished handles with `rhizo close <name>`. Opaque non-interactive CLI subagents remain restricted to ad-hoc inspections.
* **Three-Checkpoint Quality Gates (Altitude, Minimalism & Anti-Heuristic)**:
  - **Altitude (`altitude-check`)**: Checkpoints 1–3 prevent `CRIT-WRONG-ALTITUDE` (`CRIT-NARROW-BANDAID` vs `CRIT-CONVOLUTED-BLOAT`).
  - **Changeset Minimalism (`prune-changeset`)**: Gate B self-prune, Gate C Key 3, and `garden review` Gate 4 enforce 1–2 base-sibling idiom match (`CRIT-INVENTED-PATTERN`), 4-step hunk necessity honoring the **Audit-Resolution Guard** (`CRIT-UNNECESSARY-HUNK`), zero extra locks/hot-path logs (`CRIT-SIDE-EFFECT-BLOAT`), risk-driven suite folding (test behavioral risk, never the diff; reject prose-policing, proof-of-edit, constant-mirroring, and mock-call echo tests as `CRIT-TEST-BLOAT`), and ceremony-tag scrubbing + explicit `git add <file>` (`CRIT-HYGIENE-DRIFT`).
  - **Anti-Heuristic Pillar 6**: Reject arbitrary thresholds, word/substring routing where structural checks belong, canned templates, and blacklists (`CRIT-HEURISTIC-SPEC` / `CRIT-HEURISTIC-HANDWAVE`), overriding Literal Fidelity when a spec itself prescribes a heuristic.
* **Auditor Merge-Clerk Decoupling**: `@auditor` runs `vine audit inspect` and approves/rejects Key 3 (`--evidence`, never `--force`); Lead Orchestrator runs `vine weave`, `ROADMAP.md` syncs, and release chores (`garden release`, `garden doctor`).
* **Contract-First Trellis & `ROADMAP.md` Decoupling**: Contract-First Trellis is default (`--no-trellis` only for trivial/light edits). `garden plant` writes `.garden/seeds/*.toml` without auto-mutating `ROADMAP.md`; run `garden roadmap --write` / `--sync` explicitly.
* **Auto-Drain Follow-Up Seeds (Priority-Tiered)**: Keep Key 3 strict on in-diff defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`; reserve `INFO` strictly for zero-code-change observations). Always sow every real out-of-scope bug, failing test, doc drift, monolith, V1/V2 coexistence, or tech debt via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn). Auto-frame (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode) and immediately auto-drain `blazing`, `high`, `medium`, and north-star-relevant follow-up seeds wave-by-wave (pause only for genuinely irreversible/destructive changes, unclear product direction, or explicit operator check-ins); keep `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog and do NOT auto-drain it ahead of higher-priority capability or north-star goals unless it directly intersects a file or subsystem touched in an active strand, all higher-priority north-star goals and optimizations are complete, or the operator explicitly asks for a hygiene sweep.
* **Operator Status Update & `Logs:` Format**: Lead turn-yield updates with ``**<Plain-English Step — Status>** · `<task_id>` ``, clickable `[@agent](conversation://<uuid>)` and `[file:line](file:///...)` links, 1-line bullets for 2+ items, and a single `Logs:` footer linking only observed files.
* **Post-Compaction Ceremony Restoration**: Preserve `SWARM_RUNTIME_STATE` across compaction and instruct the resurrected agent to immediately re-read `garden`, `frame-problem`, `altitude-check`, `orchestrate-swarm`, `prune-changeset`, `rhizo`, and `vine`.
<!-- END GARDEN GUIDE -->

---

## 4. Garden Ceremony Pipeline & Orchestration Architecture

Garden orchestrates heterogeneous coding agent teams across terminals, editors, and hosts using Rhizo as the transport bus and Vine as the workspace virtualization layer.

```mermaid
flowchart TD
    subgraph Ceremony["Garden Swarm Ceremony Pipeline"]
        Phase0["Phase 0: frame-problem & Intake Gate (altitude-check Ckpt 1)"]
        Phase1["Phase 1: choose-personas (Ratify garden-swarm.json)"]
        Phase2["Phase 2: launch-workers (10-Backtick Raw Markdown Cards)"]
        Phase3["Phase 3: dialectical-pump (Research ➔ Design + Gate A ➔ Audit)"]
        Phase4["Phase 4: plan-implementation (Locks & Strands)"]
        Phase5["Phase 5: orchestrate-swarm (Gate B/C altitude-check & prune-changeset, Weave)"]
    end

    subgraph Infrastructure["Coordination Infrastructure"]
        Rhizo["Rhizo (Redis Transport, Fencing Mutexes, Work Queues)"]
        Vine["Vine (Rift CoW Strands, Three-Key Gate, Fast-Forward Weave)"]
    end

    Phase0 --> Phase1 --> Phase2 --> Phase3 --> Phase4 --> Phase5
    Phase2 -.-> Rhizo
    Phase3 -.-> Rhizo
    Phase4 -.-> Rhizo & Vine
    Phase5 -.-> Rhizo & Vine
```

---

## 5. Garden Machine Constitution & Core Invariants

All agents operating within the Garden ceremony engine MUST adhere to these strict invariants:

<INVARIANT>
Zero Theatrical Dialogue:
Every statement, critique, or assertion made by an agent during the Dialectical Pump MUST be grounded in empirical evidence obtained via tool calls (file citations, AST analysis, test suite runs, compiler output). Unsubstantiated conversational affirmations are strictly prohibited.
</INVARIANT>

<INVARIANT>
Capability-Aware Worker Execution & Subagent Policy:
First check 'rhizo who --all --json' and attach to active standing project or unassigned pool workers ('prompts' / 'tmux') when available. On cold starts, execution mode matches harness visibility and direct chat interactivity:
- 'subagents' (Default on Antigravity IDE & OpenCode Desktop): Task-scoped drillable child sessions with clickable 'conversation://<id>' / session-tree links, following the full worker procedure (fresh Rhizo name, 'rhizo open <name>', explicit '--agent <name>', 1:1 isolated Vine strand, 'vine submit', and independent Key 3 audit by a separate fresh auditor).
- Fresh Subagent Per Task Invariant (Zero Cross-Task Reuse — Context Hygiene): In 'subagents' mode, NEVER reuse a subagent across different tasks or across different Key 3 strand audits. Always spawn a FRESH subagent ('invoke_subagent') with a fresh 'rhizo name' per task and per Key 3 audit to keep context windows small and unpolluted; restrict 'send_message' strictly to same-task follow-ups (e.g., mid-task clarification or Key 3 Delta Re-Pump on that exact rejected strand), and deregister completed subagents via 'rhizo close <name>'. Active-fleet reuse from 'rhizo who --all --json' applies only to standing top-level / 'tmux' sessions, not completed task subagents.
- 'tmux' (Default on Codex CLI in tmux; opt-in for OpenCode CLI / Claude Code CLI): Automated 'tmux' windows/panes wired to 'rhizo listen' and prompt cards via 'garden launch --tmux'.
- 'prompts' (Default on Codex Desktop & non-tmux CLI): Independent interactive windows bootstrapped via 10-backtick prompt cards in '/tmp/garden-<project>/'.
Opaque, non-interactive CLI subagents (such as headless 'Task' jobs that cannot be drilled into or chatted with) remain strictly prohibited as cluster swarm workers.
</INVARIANT>

<INVARIANT>
Session Default Models:
Swarm workers operate in sovereign interactive sessions and inherit whatever foundation model is active in that harness session. Standalone model pairing questionnaires are strictly prohibited. Prompt cards specify 'Model: Session Default (active in window/tab)'.
</INVARIANT>

<INVARIANT>
Orchestrator Non-Implementation Invariant:
When acting as an Orchestrator (or in any session with active cluster workers), you are a CONDUCTOR, NOT A CODER. When the operator presents a task, feature request, bugfix, or asks to work on something, the orchestrator MUST NEVER directly write code or edit files. It MUST STOP and prompt the operator to choose routing (Enqueue to cluster queue, Dispatch to worker, or Execute inline).
</INVARIANT>

<INVARIANT>
Worker Autonomous Execution Invariant:
When 'rhizo listen' unblocks and exits, a task has been delivered! Swarm workers operate as sovereign, autonomous implementers, not passive chatbots. Workers MUST NOT wait for an operator prompt or ask "Shall I start?". They MUST immediately transition to active execution: claim the task, enter the isolated Vine strand, perform the work, submit the strand for independent audit ('vine submit'), report results, and re-arm the single-shot listener. Remember: THE WORKER IS NOT THE AUDITOR; an independent adversarial auditor must review and ratify Key 3 ('vine audit approve').
</INVARIANT>

<INVARIANT>
Emergent Design Addendum Protocol:
Workers discovering architectural discrepancies are strictly forbidden from unilaterally altering 'docs/design.md' or deviating silently from the plan. They MUST author 'docs/addenda/addendum_<topic>.md', dispatch it to the Lead Orchestrator for ratification, update 'docs/design.md', and refresh 'implementation_plan.md'.
</INVARIANT>

---

## 6. Dynamic Documentation Sync & Verification

To verify that all ceremony definitions, manifest schemas, and prompt templates remain synchronized with code:

```bash
# Verify test suite & ceremony logic
nimble test
```

---

## 7. Documentation Directory & Reading Paths

Agents and human engineers operating in this repository must consult the dedicated documentation modules:

| Document | Path | Description |
| :--- | :--- | :--- |
| **Ceremony Lifecycle** | [`docs/ceremony_lifecycle.md`](docs/ceremony_lifecycle.md) | The 6 sequential ceremony phases, quality gates, and sovereign session bootstrapping. |
| **Swarm Manifest Schema** | [`docs/swarm_manifest_schema.md`](docs/swarm_manifest_schema.md) | JSON/TOML specification for `garden-swarm.json` and `garden.toml`. |
| **Dialectical Pump Protocol** | [`docs/dialectical_pump_protocol.md`](docs/dialectical_pump_protocol.md) | Grounded multi-perspective debate, Stage 1-3 deliverables, and the Addendum Protocol. |
| **CLI Reference Manual** | [`docs/cli_reference.md`](docs/cli_reference.md) | Complete catalog of Garden commands (`init`, `prompts`, `launch`, `status`, `teardown`). |
| **Configuration Architecture** | [`docs/configuration.md`](docs/configuration.md) | Project-level configuration, strand options, and test runner configurations. |

---

## 8. Polyform Build & Test Conventions

| Task | Command | Notes |
|---|---|---|
| Setup | `just setup` | Installs project dependencies |
| Run tests | `just test` | Discovers and runs all test files via `nimble test` |
| Fast unit tests | `just test-fast` | Bundles pure unit suites (`tests/unit/` or non-`*_integration.nim`) into one binary |
| Lint | `just lint` | `nimble check` |
| Auto-format | `just fmt` | `nph .` (in-place) |
| Nimony check | `just check-nimony` | Nimony / Nim 3.0 strict compatibility check |

- **Bounded test suites:** every Nim test task routes through `runSuite` in `garden.nimble`, which runs each compiled suite under GNU `timeout --kill-after=10 <secs>` (default 300s) with stdin from the null device. Never add raw `nim c -r` / `nim r` calls to test tasks. `GARDEN_TEST_TIMEOUT=<secs>` overrides the budget (`=0` disables the bound for local debugging only). Without GNU `timeout`/`gtimeout` (stock macOS, Windows) it falls back to `scripts/bounded_run.nim` (compiled once into `nimcache/tools/`); `GARDEN_FORCE_PORTABLE_TIMEOUT=1` forces that fallback.
- **Fast bundled unit tests (`just test-fast` / `nimble testFast`):** place pure unit suites under `tests/unit/t*.nim` (or mark heavy integration suites as `tests/*_integration.nim`). `just test-fast` compiles matching unit suites into one binary under `nimcache/megatest.nim` with the same wall-clock timeout, while `just test` runs every suite individually.
- **Cross-workspace compiler caching:** `config.nims` and `.envrc` apply `-ffile-prefix-map` (mapping the physical checkout root to `/garden`) and configure `ccache` with `CCACHE_BASEDIR` and `CCACHE_NOHASHDIR=1`, while keeping `NIMCACHE` isolated per workspace (`nimcache/`). Set `CCACHE_DISABLE=1` or `POLYFORM_NO_CCACHE=1` to bypass `ccache`.
- **Dependencies:** Automated exclusively via Renovate (`.github/renovate.json`) with necessary-only `rangeStrategy: "update-lockfile"` and `**/*.nimble` rules for `elijahr/renovate` (GitHub native Dependabot security alerts remain enabled at the repository level).











