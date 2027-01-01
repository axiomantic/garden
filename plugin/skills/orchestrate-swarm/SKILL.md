---
name: orchestrate-swarm
description: "Directs live multi-agent swarm execution from the primary chat session acting as Lead Orchestrator. Binds Phase 0 frame-problem Problem Frame Packets and enforces the 3-checkpoint altitude-check (CRIT-NARROW-BANDAID / CRIT-MONOLITH-ACCRETION / CRIT-CONVOLUTED-BLOAT), Anti-Heuristic, and prune-changeset minimalism gates across Gate A dispatch, Gate B Claim Bundles & explicit staging, Gate C Key 3 audits, and garden review Gate 4. Dispatches tasks over the Rhizo Redis bus, monitors worker heartbeats with rhizo who, governs task leasing and dead-letter queues, ratifies emergent design addenda, enforces the Three-Key Gate and independent adversarial audit ratification, executes fast-forward trunk merges via vine weave, and dynamically maintains implementation plan checkboxes and harness To-Do tools. Triggers: 'orchestrate swarm', 'run implementation plan', 'execute swarm tasks', 'manage workers', 'drive plan'."
---

# `orchestrate-swarm`: Main-Chat Swarm Governance & Trunk Integration

> **The Sovereign Conductor of Autonomous Execution**  
> *The Lead Orchestrator does not write low-level code lines; it directs the symphony over Redis, unblocks dependencies, enforces the Three-Key Gate, and weaves clean strands into trunk.*

---

## 1. The Role of the Lead Orchestrator

The main chat session assumes the role of **Lead Orchestrator**:
- **Non-Interference**: Never perform multi-file edits directly when workers are active in isolated strands.
- **Strict Transport Discipline**: All task assignments, handoffs, and cancellation interrupts flow over Rhizo (`rhizo send`, `rhizo reply`, `rhizo enqueue`).
- **Gated Integration**: Never run `git merge` directly. Only weave branches that passed Key 1 (mechanical merge-tree), Key 2 (live compiler/tests + changelog), and Key 3 (`vine audit approve`).

<CRITICAL>
The Worker is NOT the Auditor Invariant:
Workers are autonomous implementers, NEVER their own auditors. Upon passing Keys 1 & 2, workers MUST run `vine submit` (`READY_FOR_AUDIT`) and are strictly forbidden from executing `vine audit approve` on their own work (`ExitGateAuditViolation = 6`). An independent Adversarial Auditor inspects the strand, verifies the Six Pillars (with Pillar 6 Anti-Heuristic overriding Literal Fidelity), and runs `vine audit approve --auditor <name>`.
</CRITICAL>

<CRITICAL>
Delegation Precedence & Operator-Named Worker Mandate:
When instructed to "delegate", "assign", or "dispatch" work, route tasks to active standing top-level / `tmux` cluster workers (`prompts` / `tmux` mode) via Rhizo (`rhizo send`, `rhizo enqueue queue:<project>:tasks`, `rhizo task assign/claim`). On cold starts or in **Subagent Orchestration Mode (`subagents`)**, dispatch via `execution_mode = "auto"`:
- **Antigravity IDE & OpenCode Desktop (`subagents`)**: Spawn **fresh, task-scoped, drillable subagents** (`invoke_subagent` / child sessions) via `garden prompts --subagent --task <id> --json`, print clickable `[Persona (@name)](conversation://<id>)` links, isolate 1:1 in Vine strands, and enforce independent Key 3 audit by a separate fresh `@auditor` subagent.
- **Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene)**: In `subagents` mode, **NEVER reuse a subagent across different tasks or different Key 3 strand audits**. Spawn a fresh `invoke_subagent` + fresh `rhizo name` per task and per audit, restrict `send_message` strictly to same-task follow-ups (clarification or Delta Re-Pump on that exact rejected strand), and run `rhizo close <name>` on completion. Active-fleet reuse via `rhizo who --all --json` applies ONLY to standing top-level / `tmux` workers.
- **Codex CLI (`tmux`) / Codex Desktop & Non-`tmux` CLI (`prompts`)**: Spawn `tmux` windows via `garden launch --tmux`, or 10-backtick prompt cards in `/tmp/garden-<project>/`.
- **Opaque CLI Subagents Prohibited & Operator-Named Override**: Headless non-interactive `Task` jobs are strictly prohibited as swarm workers. When the operator names a specific worker/peer, dispatch directly via `rhizo send --to <worker>` without gating on local `rhizo who` or falling back to internal subagents; always query `rhizo who --all --json` (or `rhizo who`/`probe <worker>`).
</CRITICAL>

<CRITICAL>
Orchestrator Intake Gate & Autonomous Dispatch Invariant (GVR-016):
The Lead Orchestrator is a CONDUCTOR, NOT A CODER—never directly invoke code editing tools (`write_to_file`, `replace_file_content`). Ensure a Phase 0 **Problem Frame Packet** from [`frame-problem`](../frame-problem/SKILL.md) (with [`altitude-check`](../altitude-check/SKILL.md) Checkpoint 1) is locked and attached directly to the seed (`garden frame <seed_id> --frame-ref/--frame-packet --frame-authority INTERACTIVE|AUTONOMOUS_DEFAULT` — `garden germinate` fails closed on `UNFRAMED` seeds; use `--allow-unframed`/`--bypass-frame` strictly for doc/cosmetic-only edits). In autonomous mode, run full Phase 0 framing, lock `(Recommended)` defaults with rationale (`AUTONOMOUS_DEFAULT`), and attach before dispatching. Then inspect `rhizo who --all --json`:
1. **Pre-Authorized Directives & Active Fleet Fast-Path**: On "work on this with your workers"/"delegate"/"dispatch", or when active standing project/unassigned pool workers (`prompts`/`tmux`) exist, DO NOT ask routing questions—immediately provision `vine new` strands and dispatch (`rhizo send` / `rhizo enqueue`), or in `subagents` mode spawn a fresh task-scoped subagent per task. Even for 1-file code fixes, Single-Worker Direct Dispatch in a dedicated strand is strongly preferred over inline editing.
2. **Mandatory `ask_question` Tool Discipline**: Only on a true cold start (0 active workers online and no explicit mode) invoke `ask_question` (Swarm vs Inline). Dumping numbered lists (`1, 2, 3`) in chat text is STRICTLY PROHIBITED. Inline coding is reserved for non-code planning/analysis.
3. **Project-Scoped Fleet & Anti-Hijacking**: Dispatch/repurpose project or unassigned pool workers (`unassigned`/`default`, `pool`/`float`/`shared`). Never hijack workers assigned to another named project; bootstrap dedicated workers instead.
</CRITICAL>

<CRITICAL>
Pre-Weave Adversarial Audit, 3-Checkpoint Quality Gate, Contract Immutability & Auditor Merge-Clerk Decoupling:
Intensive Six-Pillar adversarial audits are SOP, pre-authorized, and autonomous across the Triad.
0. **Gate A (Dispatch & Addendum Gate — `CRIT-HEURISTIC-SPEC` & `CRIT-WRONG-ALTITUDE`)**: Reject task specs or `[DESIGN ADDENDUM]` drafts with arbitrary "sufficiency" cutoffs, magic count/score/hop thresholds, word/substring/prefix control-flow routing where structural/model evaluation belongs, hardcoded canned templates, or static word-blacklist pseudo-gates (`CRIT-HEURISTIC-SPEC`). Enforce [`altitude-check`](../altitude-check/SKILL.md) Checkpoint 2 against the locked [`frame-problem`](../frame-problem/SKILL.md) Problem Frame Packet (`CRIT-NARROW-BANDAID` | `CRIT-MONOLITH-ACCRETION` | `CRIT-CONVOLUTED-BLOAT`) and bind target seam, cohesive module placement, failure invariants, and Break-It Verification Target into task briefs.
1. **Contract-First Trellis & Pre-Plan Skeleton (Default)**: Run `garden trellis discover --json` / `init`, commit idiomatic types, `UNIMPLEMENTED_CONTRACT` stubs, and red contract tests onto `epic/<slug>` (`vine new task-<slug>-skeleton --parent epic/<slug>`, `vine submit --skeleton --seal "<globs>"`, `garden trellis check --skeleton`), audit Key 3, weave into `epic/<slug>`, and spawn parallel strands off `--parent epic/<slug>` with disjoint `--own` globs (`garden trellis check`). On epic child strands, workers record entries via `vine changelog "<entry>" [--section <Added|Changed|Fixed>]` (auto-queues to Redis without editing `CHANGELOG.md` on disk unless `--local` is explicitly directed); before weaving `epic/<slug>` into `main`, the Lead Orchestrator inspects with `vine changelog --list --epic epic/<slug>`, runs `vine changelog --assemble --epic epic/<slug>` under `## [Unreleased]`, and commits `CHANGELOG.md` (enforced by `ExitGateEpicIntegration = 13`).
2. **Contract Immutability & Anti-Mock-Fallback**: Child strands off `epic/<slug>` MUST NOT alter exported signatures, sealed paths (`--seal`, exit `8`), sibling `--own` paths (exit `9`), or weaken contract tests without an approved `[DESIGN ADDENDUM]`. Silent mock fallbacks (e.g. `lesMockFallback`) are banned; halt with `BLOCKER: MISSING_DEPENDENCY`.
3. **Auditor Merge-Clerk Decoupling, Single-Strand Isolation & `--evidence`**: `@auditor` ONLY runs `vine audit inspect <task_id>` and `vine audit approve/reject` (one strand per audit request—batching strands is forbidden; `--force` and `--weave` are banned). Rejection is the fast path; approval strictly requires `--evidence "..."` citing changed file basenames, provider->consumer call-sites, and negative controls. Lead Orchestrator exclusively runs `vine weave`, `ROADMAP.md` updates, and release chores.
4. **Six-Pillar Key 3 Audit (Gate C) & Gate B Self-Prune**: Require Gate B Decision & Transition Mechanisms (Section 2.5), `Altitude Framing & Changeset Minimalism` disclosure with `Module Cohesion`, `Replacement Purge` (deleted legacy files/symbols/fallbacks, or locked `KEEP_TEMP` + sown sunset seed ID / `KEEP_BOTH` disposition, or `None`), and required **`Out-of-Scope Defects & Debt Spotted`** (Section 2.6; write `None` only when zero were observed — **Auto-Drain Follow-Up Rule (Priority-Tiered)**: keep Key 3 strict on **in-diff defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`)**, reserving `INFO` strictly for zero-code-change factual observations; fix or sow every real out-of-scope bug, failing test, doc drift, monolith, V1/V2 coexistence, or tech debt via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never sow pure `INFO`/cosmetic churn); auto-frame (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode) and immediately auto-drain `blazing`, `high`, `medium`, and north-star-relevant follow-up seeds wave-by-wave, pausing ONLY for genuinely irreversible/destructive changes, unclear product direction, or explicit operator check-ins; keep `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog and do NOT auto-drain it ahead of higher-priority capability or north-star goals unless it directly intersects a file or subsystem touched in an active strand, all higher-priority north-star goals and optimizations are complete, or the operator explicitly asks for a hygiene sweep), [`prune-changeset`](../prune-changeset/SKILL.md) pre-submit self-prune, and explicit `git add <file>` (never `git add -A`) before verifying (exit requires **0 open defects of any severity — `CRIT`, `HIGH`, `MED`, or `LOW`** — in scope; `INFO` is strictly for zero-code-change observations, and Auditor Reports MUST include `Out-of-Scope Defects & Debt Spotted`):
   - **Pillar 1 (Closed-Circuit Two-Point Diff)**: Both Provider and live Consumer call-site modified (no shelfware unless contracted `[STAGED - NOT WIRED]`).
   - **Pillar 2 (Holistic Integration)**: Real state/errors; no hollow mocks, stubs, naive string splits, swallowed exceptions, or silent mock fallbacks.
   - **Pillar 3 (Literal Fidelity — Subordinate to Pillar 6)**: True fidelity unless spec prescribed a heuristic (`CRIT-HEURISTIC-SPEC`).
   - **Pillar 4 (Replacement Purge — `CRIT-UNPURGED-LEGACY`)**: Key 3 `@auditor` MUST reject (`vine audit reject --defect CRIT-UNPURGED-LEGACY ...`) whenever any `DELETE`-disposition legacy path, dual-write shim, or fallback remains in the diff or untouched in base files.
   - **Pillar 5 (Structural Assertion Rigor & Risk-Driven Testing)**: Complete structural equality (`assert actual == expected`) + negative controls strictly for runtime behavior or wire/schema/security contracts; never demand tests for non-behavioral edits or tighten prose-policing tests (reject prose-policing, proof-of-edit, constant-mirroring, and mock-call echo tests as `CRIT-TEST-BLOAT`).
   - **Pillar 6 (Anti-Heuristic, `altitude-check` Checkpoint 3, `prune-changeset` Checkpoint 2 & Merge-Reconciliation Integrity — Overrides Pillar 3)**: Reject `CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`, enforce `CRIT-NARROW-BANDAID` / `CRIT-MONOLITH-ACCRETION` / `CRIT-CONVOLUTED-BLOAT` (honoring the non-contradiction boundary for cohesive sibling extraction and rejecting generic grab-bag modules) and Phase 0 Break-It verification, enforce [`prune-changeset`](../prune-changeset/SKILL.md) against 1–2 base siblings (`CRIT-INVENTED-PATTERN`, `CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`, `CRIT-TEST-BLOAT`, `CRIT-HYGIENE-DRIFT`) while strictly honoring the **Audit-Resolution Guard** (inspect prior `vine audit` rejections, `--seal` paths, locked `frame-problem` packets, and `gh api` comments first), and inspect `vine audit inspect` `git diff --cc` and `upstream_commits_since_fork` to reject **`CRIT-SIBLING-CLOBBER`** (merge resolution silently dropped or reverted an upstream sibling change) and **`CRIT-SEMANTIC-CONFLICT`** (mechanically clean merge introduces a logical/semantic conflict across shared files/subsystems).
</CRITICAL>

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
- AGENT_NAME: <codename> (Role: Lead Orchestrator)
- AGENT_ROLE: Lead Orchestrator (NON-IMPLEMENTING CONDUCTOR)
- INTAKE_GATE: MANDATORY_ASK (Never implement directly; ask to enqueue vs dispatch vs inline)
- WORKSPACE_MODE: Root Trunk (/Users/eek/Development/<project>)
- ACTIVE_STRAND: canonical trunk
- ACTIVE_PEERS:
  * <peer_codename> (<project>: <current_task_description>)
- ACTIVE_LISTENER: <task_id_or_pid> (Listening on inbox: <codename>)
- ACTIVE_FENCING_TOKENS: <lock_key>=<token_int>
<!-- END_SWARM_RUNTIME_STATE -->

Upon waking from compaction, immediately read the required skills, verify listener/session registration (`rhizo listen <agent>` or `rhizo open <agent>`), check `implementation_plan.md`, and resume under full ceremony discipline.
</CRITICAL>

<CRITICAL>
Orchestrator Turn-End Listener Invariant (GVR-014):
1. **Multiplexed Router Harnesses (Google Antigravity, OpenCode, Pi)**: Register via `rhizo open <orchestrator>` / `rhizo session register <orchestrator>`. Host `rhizo router` streams replies directly to your session; do NOT schedule recurring cron timers. (For heavy >5m multi-step tasks, you may arm a one-shot `schedule(DurationSeconds=300, TimerCondition="any", Prompt="Probe in-flight worker status via rhizo probe <worker>")` alongside `rhizo listen`.)
2. **CLI Subprocess Harnesses (Claude Code, Codex, Generic Shells)**: After dispatching work or emitting prompt cards, the FINAL action of the turn MUST arm a background listener: `run_command(CommandLine="rhizo listen <orchestrator>", IsDaemon=false, WaitMsBeforeAsync=500)`. Never yield a turn without an active listener in CLI harnesses.
3. **Codex / ChatGPT Watchdog Protocol**: Because background exits do not resume idle Codex sessions, arm a stepped-backoff watchdog (15m -> 30m -> 60m -> 120m -> Stand Down at streak 4, resetting immediately on activity) and run `rhizo watchdog check --agent <name> --json` (full rules in [references/sops.md](references/sops.md)).
</CRITICAL>

---

## 2. Unified Work Item State Machine (WISM)

`DRAFTED` -> (`BLOCKED` | `QUEUED`) -> `IN_PROGRESS` (`vine new`, monotonic lease) -> `GATE_EVALUATING` (`vine submit`/`gate`) -> `READY_FOR_AUDIT` -> (`AUDIT_RATIFIED` | `AUDIT_REJECTED`) -> `COMPLETED` (`vine weave`, auto-runs `rhizo task complete` to unblock DAG children; or `ORPHANED` / `YIELDED` / `DEAD_LETTER`).

*Full Mermaid & ASCII diagrams and state definitions table: [references/wism.md](references/wism.md).*

---

## Operator Status Update & `Logs:` Format

Every orchestrator turn-yield or swarm transition update MUST use this compact, clickable status format:
- **Header**: ``**<Plain-English Step — Status>** · `<task_id>` ``
- **Inline Agent Links**: Always render agent handles as clickable `[@agent](conversation://<uuid>)` links in prose (never print raw UUIDs in parentheses next to agent names).
- **Inline Code Links**: Render referenced file/line locations as clickable `[file:line](file:///.../path#L123)` links into the active strand or trunk.
- **Bulleted Findings / Tasks**: When dispatching or reporting 2+ items/findings, use short 1-line bullets (`- **<Plain-English Label>**: <what & why> in [file:line](file://...)`) instead of comma-spliced sentences.
- **`Logs:` Footer Line**: End every turn-yield / transition update with a single **`Logs:`** line linking only real, observed files (`[Audit Report](file:///tmp/vine-<proj>/<task>/audit-round-<N>.md)`, `[Gate Output](file:///tmp/vine-<proj>/<task>/gate-latest.md)`, `[Test Output](file:///.../tasks/task-XXXX.log)`, `[@agent Transcript](file:///.../logs/transcript.jsonl)`).

---

## 3. Standard Operating Procedures & Teardown Summary

| SOP | Core Commands & Invariants |
| :--- | :--- |
| **SOP 1: Dispatch Tasks** | Run `garden trellis discover/status`, commit `ROADMAP.md` / `.garden/seeds/` on `main`, ensure `@auditor` is open before `vine submit`, dispatch via `rhizo send` / `rhizo enqueue`, and arm turn-end listener (CLI). |
| **SOP 2: Health & Watchdog** | Check `rhizo who --json`, `rhizo watchdog check`, `rhizo probe <worker> --json`; escalate stalls via `ask_question` (`rhizo listen`, reboot, or `rhizo reroute <old> <new> --all`). |
| **SOP 3: Three-Key Gate & Audit** | Worker runs `vine changelog "<entry>"` (auto-queues to Redis on epic child strands) + `vine submit --author <worker>`; Orchestrator dispatches 1 strand at a time to fresh `@auditor`; Auditor runs `vine audit inspect <task_id>` + Six Pillars -> `vine audit reject --reason "..."` or `approve --evidence "..."`; Lead runs `vine changelog --list/--assemble --epic epic/<slug>` + commits `CHANGELOG.md` before epic-to-main weave (`ExitGateEpicIntegration = 13`), then `vine weave` + `rhizo unlock` + optional post-push CI check (`5m`, max `12` checks). |
| **SOP 4: Progress Checklists** | Mark `- [x]` in `implementation_plan.md` and update native To-Do tracking immediately after `vine weave`. |
| **SOP 5: Design Addenda** | Inspect `docs/addenda/addendum_<topic>.md`, enforce Gate A (`CRIT-HEURISTIC-SPEC` & `altitude-check` Checkpoint 2), update `design.md` + `implementation_plan.md`, and `rhizo reply`. |
| **SOP 6: Dynamic Repurposing** | Triage `rhizo who --all --json` and reassign via `garden repurpose <worker> --project <p> --role "<r>"` or `--self-tag`. |
| **SOP 7: Two-Wave Review** | Run `garden review [--diff\|--audit]`, spawn fresh 1:1 Wave 1 reviewers + Wave 2 `@meta-reviewer` (Gates 1–5 + `prune-changeset` Gate 4), `rhizo close`, and `garden review --sow`. |
| **Teardown** | When all tasks are `- [x]`, run trunk test suite/linter, execute `garden teardown`, and report the final summary. |

### Reference Index
- [references/wism.md](references/wism.md): Full WISM Mermaid & ASCII diagrams and state transition table.
- [references/sops.md](references/sops.md): Full SOP 1–7 command templates, Codex Watchdog stepped-backoff protocol, and Swarm Conclusion & Teardown.
