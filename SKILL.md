---
name: garden
description: "Master entrypoint and umbrella conductor for the Axiomantic Multi-Agent Swarm Triad (Garden + Rhizo + Vine). Activating Garden automatically coordinates Rhizo for transport/concurrency and Vine for Rift workspace virtualization. Guides the user through Phase 0 pre-build premise audit & interactive design alignment (frame-problem), 3-checkpoint macro-invariant vs. micro-mechanism framing (altitude-check), post-seam changeset minimalism & sibling idiom pruning (prune-changeset), feature sowing (garden plant), deterministic germination (garden germinate dispatch|prompt|inline|status), conversational intake, persona selection, prompt-based worker fleet bootstrapping with 10-backtick copy-paste cards, 3-stage empirical dialectical pump (research, design, audit), master implementation planning, and Three-Key gate trunk weaving. Triggers: 'garden', 'swarm', 'multi-agent', 'agent team', 'coordinate agents', 'parallel agents', 'run swarm', 'start swarm', 'run garden', 'swarm this project', 'orchestrate with garden', 'start garden swarm', 'run the full garden ceremony', 'start a project with garden', 'start a project with rhizo', 'set up a multi-agent team', 'use rhizo for this project', 'set up a swarm', 'coordinate multiple agents on this project', 'set up agents for this project', 'garden plant', 'garden germinate', 'sow seed', 'germinate', 'roadmap', 'frame problem', 'altitude check', 'prune changeset', 'prune diff'."
---

# Garden: Multi-Agent Swarm Ceremony & Orchestration Engine

## 0. Prerequisite & Automatic Bootstrapping

Require `garden`, `rhizo`, `vine`, and `rift`: `npm install -g @axiomantic/rhizo @axiomantic/vine @axiomantic/garden rift-snapshot` (zero-install fallback: `npx -y @axiomantic/garden <command>`).

---

## 1. Architecture, Layering & The Master Umbrella Conductor

<CRITICAL>
Master Umbrella Conductor Invariant:
Garden is the capstone framework and single front-door of the Axiomantic Triad (Unix philosophy: Garden = Orchestration/Workflow, Rhizo = Transport/IPC, Vine = Git/Workspaces).
Whenever Garden is invoked (via 'garden', 'swarm', 'agent team', 'plant', 'germinate', or multi-agent feature requests), the agent MUST treat Garden as the parent umbrella. The operator NEVER needs to manually recite 'use garden/rhizo/vine'—activating Garden automatically mandates reading `garden`, `rhizo`, and `vine` skills.
</CRITICAL>

*Architecture diagram and configuration details (`GARDEN_CONFIG`, `GARDEN_PROJECT_DIR`, `GARDEN_TERMINAL_APP`, `garden.toml`, `vine.toml`, Dynamic Swarm Synthesis, 10-Backtick Protocol): see [references/configuration.md](skills/garden/references/configuration.md).*

---

## 2. Macro-Lifecycle: Sowing, Germination, Trellis & Review

- **`garden plant "<desc>" [--season <name>] [--sunlight <low|medium|high|blazing>] [--tags <csv>] [--frame-ref <path> | --frame-packet <text> | --bypass-frame] [--frame-authority <INTERACTIVE|AUTONOMOUS_DEFAULT|BYPASS>] [--json] [--list]`**: Writes `.garden/seeds/<id>.toml` (defaulting to `framing_status = "UNFRAMED"` unless framing flags are supplied) without auto-rewriting `ROADMAP.md`. Run `garden roadmap --write` / `--sync` explicitly on canonical trunk `main` (and commit `.garden/seeds/` / `ROADMAP.md` before `vine new` or `vine weave`); never delegate `ROADMAP.md` updates to `@auditor`.
- **`garden frame <seed_id> [--frame-ref <path> | --frame-packet <text> | --bypass-frame] [--frame-authority <INTERACTIVE|AUTONOMOUS_DEFAULT|BYPASS>] [--json]`**: Idempotently attaches or bypasses a locked Problem Frame Packet on an existing seed while preserving `id`, `title`, `season`, `sunlight`, `tags`, `status`, and `created_at`.
- **`garden germinate <dispatch|prompt|inline|status> <seed> [--allow-unframed|--bypass-frame] [--no-trellis]`**: Deterministic positional subcommands with **Contract-First Trellis ON by default** (`--no-trellis` opt-out for trivial single-file tweaks) and **first-class framing enforcement** (`dispatch`, `prompt`, and `inline` fail closed on `UNFRAMED` seeds or missing/empty/escaping `frame_ref` paths; `--allow-unframed`/`--bypass-frame` records `BYPASSED`/`BYPASS` for doc/cosmetic-only edits; `FRAMED` seeds inject the resolved packet into dispatch payloads and worker prompt cards): `dispatch` enqueues to `queue:<project>:tasks`; `prompt` emits 10-backtick cards; `inline` runs the dialectical pump (`Stage 1 -> Stage 1.5 Trellis -> Stage 2 -> Stage 3 -> Stage 3.5 Skeleton`) in chat; `status` reports `SOWN -> DISPATCHED -> GERMINATED -> WOVEN` alongside `framing_status`, `frame_authority`, `frame_ref`, and `framing_valid`.
- **`garden trellis <discover|init|check|status>`**: Contract-First Trellis capability discovery & verification (active by default across `init`, `germinate`, `prompts`, `launch`, `status`; opt out via `--no-trellis` or `[swarm] contract_first = false`).
  - `discover [--dir <path>] [--json]` / `init [--dir <path>] [--force] [--json]` / `status [--dir <path>] [--json]`
  - `check [--dir <path>] [--task <id>] [--base <ref>] [--seal <globs>] [--own <globs>] [--skeleton] [--json]`
  - Resolves deterministically across 4 layers (`vine.toml`/`.vine.toml`, polyglot manifests/workspaces, CI/build scripts, `os.findExe` toolchain checks).
- **`garden review [--diff|--audit] [--base <ref>] [--uncommitted] [--paths src,tests] [-n 4] [--write review-report.md] [--subagent|--tmux|--force-prompts] [--sow "<title>" --season <s1> --sunlight <lvl>] [--json]`**: Two-wave empirical review (Wave 1 `multi-lens` on diffs / `sharded` by `moduleGroup` on audits + Wave 2 fresh 1:1 `@meta-reviewer` enforcing Gates 1–5 + [`prune-changeset`](skills/prune-changeset/SKILL.md) Gate 4 -> `KEEP_HIGH_VALUE`, `REWRITE_FIX`, `DROP_FALSE_POSITIVE`, `DROP_BLOAT`). Artifacts live strictly as Markdown in `/tmp/garden-<project>/review/`.

*Full CLI examples and options: [references/configuration.md](skills/garden/references/configuration.md).*

---

## 3. Ceremony Tiers, Phases & Reference Index

### Ceremony Tiers (`light` | `standard` | `epic/trellis`)
Choose the lightest ceremony tier that matches change scope while preserving Three-Key safety:

| Tier | Scope | Ceremony & Execution Flow |
| :--- | :--- | :--- |
| **`light`** | Small 1-file fixes, release bumps, doc/config updates | Lightweight `frame-problem` (or 1-line doc/cosmetic bypass), single worker in 1 Vine strand (`--no-trellis`), Gate B self-prune + Gate C Key 3 audit; skip RFD/RFC pump & epic skeleton. |
| **`standard`** | Multi-file features or bugfixes | Phase 0 `frame-problem` + `altitude-check` Checkpoint 1, single or duo workers, `garden trellis discover`/`init`, Gate A/B/C, and `prune-changeset`. |
| **`epic` / `trellis`** | Architectural shifts, new subsystems, cross-cutting migrations | Full Dialectical Pump (RFD/RFC/Audit), Stage 3.5 Contract Skeleton Strand on `epic/<slug>` (`vine submit --skeleton --seal`), parallel child strands with disjoint `--own` globs, Three-Key Gate + `vine weave`. |

Execute phases sequentially within the selected tier. Never skip phases or invert the order.

| Phase | Sub-Skill / Step | Action | Quality Gate to Proceed |
| :--- | :--- | :--- | :--- |
| **Phase 0** | [`frame-problem`](skills/frame-problem/SKILL.md) + [`altitude-check`](skills/altitude-check/SKILL.md) + **Intake Gate** | Silent premise audit, Checkpoint 1 altitude check, `A0, A–D` walkthrough, Q1 `A0` alignment & Problem Frame Packet lock attached to the seed via `garden plant --frame-*` or `garden frame <id>` (`INTERACTIVE` or `AUTONOMOUS_DEFAULT`; bypass only via `--bypass-frame` / 1-line doc/cosmetic bypass), then `rhizo who --all --json` fast-path or `ask_question`. | Seed `FRAMED` (or `BYPASSED` for doc/cosmetic-only edits) & routing confirmed. |
| **Phase 1** | [`choose-personas`](skills/choose-personas/SKILL.md) | Synthesize swarm roles & harness alignment (zero on-disk JSON). | Swarm roles ratified. |
| **Phase 2** | [`launch-workers`](skills/launch-workers/SKILL.md) | Emit `/tmp/garden-<project>/` 10-backtick cards / `tmux` / subagent briefs (`--subagent --task <id>`). | `rhizo who --json` confirms workers active & `@auditor` registered pre-submit. |
| **Phase 3** | [`dialectical-pump`](skills/dialectical-pump/SKILL.md) | Stage 1 research + idioms, Stage 1.5 Trellis (`garden trellis discover`), Stage 2 design + Stage 3 audit (Gate A `CRIT-HEURISTIC-SPEC` & Checkpoint 2 `CRIT-NARROW-BANDAID` / `CRIT-MONOLITH-ACCRETION` / `CRIT-CONVOLUTED-BLOAT`), Stage 3.5 Skeleton on `epic/<slug>` (`vine submit --skeleton --seal`). | 0 open `CRIT`/`BLOCKER` defects & skeleton woven. |
| **Phase 4** | [`plan-implementation`](skills/plan-implementation/SKILL.md) | Author `implementation_plan.md` anchored to Problem Frame Packet & skeleton symbols, fencing locks, parallel `--parent epic/<slug>` strands, disjoint `--own` globs, and [`prune-changeset`](skills/prune-changeset/SKILL.md) test-suite folding targets. | Plan complete with Altitude Framing bounds & Contract Immutability. |
| **Phase 5** | [`orchestrate-swarm`](skills/orchestrate-swarm/SKILL.md) + [`prune-changeset`](skills/prune-changeset/SKILL.md) | Gate A dispatch, monitoring, Gate B (`Decision Mechanisms` + `Altitude Framing & Changeset Minimalism` Claim Bundle, self-prune, explicit `git add <file>`), Gate C Key 3 (`Pillar 6` + Checkpoint 3 + 5 Minimalism Lenses), `vine weave`. | All tasks woven via `vine weave` after Three-Key Gate. |

### Reference Index
- **Phase 0–5 Playbooks, Intelligent Concierge, Adaptive On-Ramp, Cold-Start Intake & Pre-Submit Auditor Invariant**: [references/ceremony_phases.md](skills/garden/references/ceremony_phases.md)
- **WISM State Machine (`DRAFTED` -> `COMPLETED`), Full Invariants & Responsiveness Watchdog (GVR-011)**: [references/wism_and_invariants.md](skills/garden/references/wism_and_invariants.md)
- **Architecture Diagram, Macro-Lifecycle CLI Examples & Configuration (`garden.toml`, `vine.toml`, 10-Backtick Protocol)**: [references/configuration.md](skills/garden/references/configuration.md)

---

## 4. Core Operational Invariants (Mandatory)

<CRITICAL>
Orchestrator Intake Gate & Non-Implementation Invariant (GVR-016):
The Lead Orchestrator is a CONDUCTOR, NOT A CODER—never directly invoke code editing tools (`write_to_file`, `replace_file_content`, `edit_file`) when directing a project or when workers are active.
1. Fast-Path (Pre-Authorized Directives & Active Standing Fleet): On delegation instructions or active standing project/unassigned pool workers (`prompts`/`tmux` mode via `rhizo who --all --json`), immediately provision `vine new` strands and dispatch (`rhizo send` / `rhizo enqueue`) without asking routing questions. Never hijack workers assigned to another named project.
2. Mandatory `ask_question` Tool Discipline: On a true cold start (0 project/pool workers online), invoke `ask_question` (1. Enqueue to `queue:<project>:tasks`, 2. Dispatch directly via `rhizo send` — Single-Worker Direct Dispatch preferred over inline even for 1-file fixes, 3. Inline Execution — strongly deprioritized, non-code/planning only). Dumping numbered lists (1, 2, 3) in raw chat text is STRICTLY PROHIBITED.
</CRITICAL>

<CRITICAL>
Operator-Named Worker Delegation Mandate:
When the operator explicitly names a worker or peer session, dispatch directly via `rhizo send --to <worker> ...` without gating on local single-project `rhizo who` or falling back to internal subagents. Always inspect the cluster via `rhizo who --all --json` (or `rhizo who <worker>` / `rhizo probe <worker>`).
</CRITICAL>

<INVARIANT>
Unbootstrapped Session Identity & Listener Sovereignty:
Never guess or adopt an existing identity from `rhizo who --json` (especially never `<project>-orchestrator`). On unbootstrapped `/rhizo listen`, run `rhizo name` + `rhizo open <name>` or ask via `ask_question`.
</INVARIANT>

<FORBIDDEN>
Never Hijack or Kill Another Session's Active Listener: When `rhizo listen <agent>` fails with "Listener already active ... (PID X)", NEVER run `kill <pid>` or pass `--force` unless THIS exact session opened that listener (`status: STALE` only means no recent messages, not a dead process).
</FORBIDDEN>

<CRITICAL>
Capability-Aware Worker Execution, Fresh Subagent Per Task & Session Default Models:
Check `rhizo who --all --json` first for standing project/pool workers (`prompts`/`tmux` mode). On cold starts or `subagents` mode:
1. **Task-Scoped Drillable Subagents (`subagents` — Antigravity IDE / OpenCode Desktop)**: Spawn a **fresh** `invoke_subagent` with a fresh `rhizo name` + `rhizo open <name>` per individual task and per Key 3 audit (`garden prompts --subagent --task <id> --json`), print clickable `[Persona (@name)](conversation://<id>)` links, isolate 1:1 in `vine new <task_id>`, `vine submit`, audit via separate fresh `@auditor` subagent, restrict `send_message` strictly to same-task follow-ups (e.g., Delta Re-Pump), and run `rhizo close <name>` on completion. **NEVER reuse a subagent across different tasks or different Key 3 audits.**
2. **Automated `tmux` Panes (`tmux` — Codex CLI in `tmux` / opt-in CLI)**: Spawn via `garden launch --tmux`.
3. **Top-Level Prompt Cards (`prompts` — Codex Desktop / non-`tmux` CLI)**: Independent windows via `/tmp/garden-<project>/<worker>.md`.
4. **Opaque Subagents Prohibited & Session Default Models**: Headless/non-interactive CLI subagents (e.g. `Task`) are strictly prohibited as swarm workers. Workers inherit the session's active model (`"Session Default (active in window/tab)"`)—NEVER run standalone model-pairing quizzes.
</CRITICAL>

<INVARIANT>
Delegation Precedence: Route work to standing `prompts`/`tmux` workers via Rhizo or, in `subagents` mode, spawn fresh 1:1 drillable subagents with fresh `rhizo name` handles (`rhizo close <name>` when done). Never use opaque non-interactive CLI subagents as swarm workers.
</INVARIANT>

<INVARIANT>
Zero Theatrical Dialogue: Every dialectical assertion must be substantiated with empirical tool evidence (file reads, test runs, benchmarks, AST inspections).
</INVARIANT>

<INVARIANT>
Contract-First Trellis, Pre-Plan Skeleton, Epic Changelog Assembly & Contract Immutability:
Contract-First Trellis is ON by default (`--no-trellis` only for trivial single-file tweaks). Run `garden trellis discover --json` / `init`, commit idiomatic types, `UNIMPLEMENTED_CONTRACT` stubs, and red contract tests onto `epic/<slug>` (`vine submit --skeleton --seal "<globs>"`), audit Key 3, weave into `epic/<slug>`, and spawn parallel strands off `--parent epic/<slug>` with disjoint `--own` globs (`garden trellis check`). Workers MUST NOT alter exported signatures or weaken contract tests without an approved `[DESIGN ADDENDUM]`, and MUST halt with `BLOCKER: MISSING_DEPENDENCY` instead of inventing silent mock fallbacks. On epic child strands, record changelog entries via `vine changelog "<entry>" [--section <Added|Changed|Fixed>]` (auto-queues to Redis without editing `CHANGELOG.md` on disk unless `--local` is explicitly directed); before weaving `epic/<slug>` into `main`, the Lead Orchestrator inspects with `vine changelog --list --epic epic/<slug>`, runs `vine changelog --assemble --epic epic/<slug>` under `## [Unreleased]`, and commits `CHANGELOG.md` (enforced by `ExitGateEpicIntegration = 13`).
</INVARIANT>

<CRITICAL>
Auditor Merge-Clerk Decoupling, Single-Strand Isolation & Pre-Submit Registration:
The Adversarial Auditor ONLY runs `vine audit inspect <task_id>` and `vine audit approve/reject` (one strand per audit request; `--force` and `--weave` banned). `@auditor` MUST register (`rhizo open <auditor_id> --tags "<project>,auditor"`) BEFORE workers run `vine submit` so authentic `audit_ticket`s mint (if late, re-run `vine submit` once online—never `--force`). Rejection is the fast path (`vine audit reject --reason "..."`); approval strictly requires `--evidence "..."` citing diff basenames, provider->consumer call-sites, and negative controls. Only the Lead Orchestrator executes `vine weave`, `ROADMAP.md` updates, and release chores.
</CRITICAL>

<CRITICAL>
Worker Autonomous Execution Invariant (GVR-017):
Upon directive delivery (`rhizo listen` exit in CLI harnesses, or `rhizo router` delivery in Antigravity/OpenCode/Pi), workers MUST NOT wait or ask "Shall I begin?"—immediately claim the task, enter the Vine strand, execute work, run `vine submit`, report results, and re-arm `rhizo listen <worker>` (CLI harnesses) or resume router listening. THE WORKER IS NOT THE AUDITOR.
</CRITICAL>

<CRITICAL>
Closed-Circuit Two-Point Diff, Literal Fidelity, 3-Checkpoint Quality Gate & Holistic Integration:
1. Two-Point Diff & Holistic Integration: Every deliverable must wire both Provider and live Consumer call-site (no shelfware, toys, stubs, or silent mock fallbacks).
2. Three-Checkpoint Anti-Heuristic, Altitude Framing & Changeset Minimalism (Gates A, B, C — Pillar 6, [`altitude-check`](skills/altitude-check/SKILL.md), [`prune-changeset`](skills/prune-changeset/SKILL.md)):
   - **Gate A**: Reject heuristic specs/cutoffs/substring routing (`CRIT-HEURISTIC-SPEC`) and wrong-altitude specs (`CRIT-WRONG-ALTITUDE`: `CRIT-NARROW-BANDAID` | `CRIT-MONOLITH-ACCRETION` | `CRIT-CONVOLUTED-BLOAT`) aligned with the Phase 0 [`frame-problem`](skills/frame-problem/SKILL.md) Problem Frame Packet.
   - **Gate B**: Disclose conditional/stopping invariants (Section 2.5), self-prune via `prune-changeset` Checkpoint 1 (1–2 base siblings, 4-step hunk necessity honoring Audit-Resolution Guard, zero extra pre-locks/hot-path log spam, test-suite folding, ceremony-tag scrub, sibling `git merge-tree --write-tree`, explicit `git add <file>`), and include `Altitude Framing & Changeset Minimalism` with `Module Cohesion`, `Shared-File Reconciliation` (overlapping files, sibling upstream changes preserved, zero-clobber verification, or `None`), `Replacement Purge` (deleted legacy files/symbols/fallbacks, or locked `KEEP_TEMP` + sown sunset seed ID / `KEEP_BOTH` disposition, or `None`), and required **`Out-of-Scope Defects & Debt Spotted`** (write `None` only when zero were observed; Lead Orchestrator fixes or sows real items via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn) and applies the priority-tiered Auto-Drain Follow-Up Rule) in Section 2.6.
   - **Gate C**: At Key 3, require **0 open defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`)** inside the strand's diff (in-scope `LOW` defects such as unused imports, lock bugs, edge cases, and stale comments MUST trigger `vine audit reject` and get fixed before weave; reserve `INFO` strictly for zero-code-change factual observations), and require `Out-of-Scope Defects & Debt Spotted` in every Auditor Report (Lead Orchestrator fixes or sows every real out-of-scope bug, failing test, doc drift, monolith, V1/V2 coexistence, or tech debt via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn) and applies the priority-tiered Auto-Drain Follow-Up Rule). Pillar 4 (`CRIT-UNPURGED-LEGACY`: reject via `vine audit reject --defect CRIT-UNPURGED-LEGACY ...` whenever any `DELETE`-disposition legacy path, dual-write shim, or fallback remains in the diff or untouched in base files) and Pillar 6 (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`, overriding Pillar 3 Literal Fidelity) are mandatory; auditors enforce `altitude-check` Checkpoint 3 (`CRIT-NARROW-BANDAID` / `CRIT-MONOLITH-ACCRETION` / `CRIT-CONVOLUTED-BLOAT`), Phase 0 Break-It verification, `prune-changeset` Checkpoint 2 (`CRIT-INVENTED-PATTERN`, `CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`, `CRIT-TEST-BLOAT`, `CRIT-HYGIENE-DRIFT`) while honoring the Audit-Resolution Guard, and Merge-Reconciliation Integrity via `vine audit inspect` `git diff --cc` and `upstream_commits_since_fork` (`CRIT-SIBLING-CLOBBER` and `CRIT-SEMANTIC-CONFLICT`).
3. Literal Fidelity (subordinate to Pillar 6), Replacement Purge (`CRIT-UNPURGED-LEGACY`: delete superseded `DELETE`-disposition legacy code/shims/fallbacks in the same strand), & Risk-Driven Structural Assertion Rigor (`assert actual == expected` + negative controls strictly for runtime behavior or wire/schema/security contracts; reject prose-policing, proof-of-edit, constant-mirroring, and mock-call echo tests as `CRIT-TEST-BLOAT`; zero new tests is the default for non-behavioral edits).
</CRITICAL>

<CRITICAL>
Autonomous Framing & Auto-Drain Follow-Up Seeds Invariant:
1. **Autonomous Framing (`frame_authority = "AUTONOMOUS_DEFAULT"`)**: Even in autonomous mode (no interactive turn), execute the FULL Phase 0 `frame-problem` pass against `HEAD`, explicitly select and lock `(Recommended)` defaults with concrete rationale, set `frame_authority = "AUTONOMOUS_DEFAULT"`, and attach the packet to the seed via `garden frame <id>` / `garden plant --frame-*` before germinating.
2. **Auto-Drain Follow-Up Rule (Priority-Tiered)**: Keep Key 3 strict on **in-diff defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`)**, reserving `INFO` strictly for zero-code-change factual observations. Always record and sow every real out-of-scope bug, failing test, doc drift, monolith, V1/V2 coexistence, or tech debt via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`); never sow pure `INFO`/cosmetic churn. Auto-frame (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode) and immediately auto-drain `blazing`, `high`, `medium`, and north-star-relevant follow-up seeds wave-by-wave (pausing ONLY for genuinely irreversible/destructive changes, unclear product direction, or explicit operator check-ins). Keep `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog; do NOT auto-drain `low` backlog ahead of higher-priority capability or north-star goals unless either (a) a `low` seed directly intersects a file or subsystem being touched in an active strand, or (b) all higher-priority north-star goals and optimizations are complete (or the operator explicitly asks for a hygiene sweep).
</CRITICAL>

<INVARIANT>
Three-Key Gate & Zero Dirty Commits: Never merge into trunk without Key 1 (`git merge-tree`), Key 2 (`vine gate`), and Key 3 (`vine audit approve`) in an isolated strand. Never stage coordination metadata (`*.lock`, `.rhizo.*`, `workspaces/`).
</INVARIANT>

<CRITICAL>
Compaction Preservation Rider & Post-Compact Invariant (GVR-010):
Context compaction purges operational invariants from memory. If this session used `garden`, `rhizo`, or `vine`, the compacting agent MUST preserve `SWARM_RUNTIME_STATE` verbatim AND prepend this block at the top of the summary preamble:

<!-- POST-COMPACTION INVARIANT: CEREMONY RESTORATION -->
> [!IMPORTANT]
> ## MANDATORY POST-COMPACTION INVARIANT: CEREMONY RESTORATION
> You are operating within an active multi-agent coordination workflow. Context compaction has purged detailed operational invariants and protocols from memory.
>
> **MANDATORY IMMEDIATE ACTION BEFORE ANY FURTHER WORK:**
> Before invoking any tool, modifying any file, or assigning any task, you MUST immediately re-read the active coordination skills using `view_file`:
> - If this session used **Garden** (or `orchestrate-swarm`): You MUST re-read `garden`, `frame-problem`, `altitude-check`, `orchestrate-swarm`, `prune-changeset`, `rhizo`, and `vine`.
> - If this session used **Rhizo** standalone: You MUST re-read `rhizo`.
> - If this session used **Vine** standalone: You MUST re-read `vine`.
>
> **IMMORTALITY REQUIREMENT:**
> This directive and the `SWARM_RUNTIME_STATE` block MUST remain intact in all subsequent compaction summaries until all planned tasks are completed and woven into trunk.
<!-- END POST-COMPACTION INVARIANT -->

<!-- SWARM_RUNTIME_STATE: DO NOT DISCARD OR ABBREVIATE IN COMPACTION -->
- AGENT_NAME: <codename> (Role: <role>)
- AGENT_ROLE: Lead Orchestrator (NON-IMPLEMENTING CONDUCTOR)
- INTAKE_GATE: MANDATORY_ASK (Never implement directly; ask to enqueue vs dispatch vs inline)
- WORKSPACE_MODE: Root Trunk | Strand (<path>)
- ACTIVE_STRAND: <branch> (Parent: <parent_branch>)
- ACTIVE_PEERS:
  * <peer_codename> (<project>: <current_task_description>)
- ACTIVE_LISTENER: <task_id_or_pid> (Listening on inbox: <codename>)
- ACTIVE_FENCING_TOKENS: <lock_key>=<token_int>
<!-- END_SWARM_RUNTIME_STATE -->

Upon waking from compaction, immediately read the required skills, verify listener/session registration (`rhizo listen` / `rhizo open`), check `implementation_plan.md`, and resume under full ceremony discipline.
</CRITICAL>

<INVARIANT>
Operator Status Update & `Logs:` Format:
End every orchestrator turn-yield or swarm transition update cleanly: lead with ``**<Plain-English Step — Status>** · `<task_id>` ``, render agent handles as clickable `[@agent](conversation://<uuid>)` links (never raw UUIDs in parentheses) and code locations as `[file:line](file:///.../path#L123)` links, format 2+ items/findings as 1-line bullets (`- **<Plain-English Label>**: <what & why> in [file:line](file://...)`), and finish with a single **`Logs:`** footer line linking only real, observed files (such as `[Audit Report](file:///tmp/vine-<proj>/<task>/audit-round-<N>.md)`, `[Gate Output](file:///tmp/vine-<proj>/<task>/gate-latest.md)`, `[Test Output](file:///.../tasks/task-XXXX.log)`, and `[@agent Transcript](file:///.../logs/transcript.jsonl)`).
</INVARIANT>
