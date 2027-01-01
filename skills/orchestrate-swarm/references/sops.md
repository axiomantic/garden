# Lead Orchestrator Standard Operating Procedures (SOPs 1–7) & Watchdog Protocol

> Reference companion to [`../SKILL.md`](../SKILL.md). Contains the complete Standard Operating Procedures (SOP 1–7), Codex Watchdog stepped-backoff protocol, and Swarm Conclusion & Teardown procedures.

## Standard Operating Procedures

### SOP 1: Dispatching Tasks to Workers
Depending on the task distribution model in `implementation_plan.md`:

- **Pre-Dispatch Hygiene (`ROADMAP.md`, `@auditor` Readiness & Trellis Ownership)**:
  - Run `garden trellis discover --json` (and `garden trellis status --json`) before dispatching parallel strands so `vine.toml` `[contracts]` / `[verification]` match the repo toolchain and child strands carry disjoint `--own` ownership globs checked with `garden trellis check --json`.
  - Both `garden plant` and `rhizo task create` (`autoSowGardenTask`) write `.garden/seeds/<id>.toml` (with `framing_status = "UNFRAMED"` unless `--frame-ref`, `--frame-packet`, or `--bypass-frame` is supplied). Attach the locked Problem Frame Packet via `garden frame <id> --frame-ref/--frame-packet [--frame-authority INTERACTIVE|AUTONOMOUS_DEFAULT]` before running `garden germinate`, and run `garden roadmap --write`/`--sync` explicitly on canonical trunk `main` when syncing `ROADMAP.md`. Commit updated `ROADMAP.md` (and tracked seed files) on `main` **before** running `vine new` or `vine weave` so strands branch from a clean trunk and never collide on `ROADMAP.md`.
  - Confirm the designated `@auditor` is already registered (`rhizo open <auditor_id> --tags "<project>,auditor"` visible in `rhizo who --json`) **before** dispatching implementation tasks so per-auditor `audit_ticket`s mint automatically when workers run `vine submit` (see SOP 3).

- **Direct Assignment (O2O)**:
  ```bash
  rhizo send --to @architect \
    --subject "Task 1.1: Core Data Structures" \
    --body '{"task_id": "task-core-ds", "instructions": "Implement AST node kinds and message serializers. Use vine strand.", "strand": "strand/task-core-ds"}'
  # (Can also address worker by unique listener codename: rhizo send --to <unique_id> ...)
  ```

- **Competing-Consumers Work Queue**:
  ```bash
  rhizo enqueue queue:myproject:tasks \
    --subject "Task 1.2: Test Harness" \
    --body '{"task_id": "task-test-harness", "strand": "strand/task-test-harness"}'
  ```

- **Mandatory Turn-End Listener Arming / Router Verification**:
  - In **Multiplexed Router Harnesses** (Google Antigravity, OpenCode, Pi): Your session is already registered with the singleton `rhizo router` via `rhizo open <orchestrator>` or `rhizo session register`. Incoming worker responses, arrival handshakes, and gate reports stream directly into your context. Spawning per-turn blocking `rhizo listen` subprocesses is NOT required.
  - In **CLI Subprocess Harnesses** (Claude Code, Codex, Generic Shells): Immediately after executing `rhizo send` or `rhizo enqueue`, arm your single-shot background listener before completing your turn:
    ```
    run_command(CommandLine="rhizo listen <project>-orchestrator", IsDaemon=false, WaitMsBeforeAsync=500)
    ```
    *(Never end your turn in CLI harnesses without this active background task; without it, worker gate reports cannot wake you up).*

### SOP 2: Monitoring Swarm Health, Watchdog & Escalation (GVR-011)
Check active workers and cluster status:
```bash
rhizo who --json
```

#### Orchestrator Self-Audit Watchdog
Verify that the orchestrator itself is actively listening while tasks are in-flight:
```bash
rhizo watchdog check [--agent <orchestrator>] [--json]
```
Returns:
- `status: OK (LISTENING)`: Listener process active and healthy.
- `status: ACTION_REQUIRED (REARM_LISTENER)`: In-flight tasks exist but listener is dead/missing. Re-arm immediately.
- `status: ACTION_REQUIRED (UNREAD_MESSAGES)`: Unconsumed inbox messages waiting. Drain immediately.
- `status: STAND_DOWN (IDLE)`: Zero in-flight tasks and zero unread messages. Stand down.

#### Safety Net: In-Flight Task Liveness Probe & Codex Watchdog Protocol
- **Antigravity & OpenCode Idle Exemption**: When idle or waiting for routine replies in Google Antigravity (using background `run_command(CommandLine="rhizo listen <orchestrator>", IsDaemon=false, WaitMsBeforeAsync=500)`) and OpenCode (using background ear), DO NOT schedule recurring cron timers. Antigravity's task manager natively and reactively receives incoming messages via process exit or `rhizo router`.
- **In-Flight Task Liveness Probe (Preventing Indefinite Orchestrator Deadlocks)**: When an orchestrator dispatches a heavy multi-step task (e.g., multi-file UI work or E2E Playwright suites taking >5 minutes) and wants a safeguard against silent worker stalls, it may arm a **one-shot conditional timer** (`schedule(DurationSeconds=300, TimerCondition="any", Prompt="Probe in-flight worker status via rhizo probe <worker>")`) alongside its `rhizo listen` task. Because `TimerCondition="any"` is set, the timer cancels automatically with zero overhead if the worker replies within 5 minutes; if 5 minutes elapse in silence, the timer wakes the orchestrator to run `rhizo probe <worker>` (which inspects `current_task`, `task_state`, `task_progress`, and `task_lease_remaining_sec`) to distinguish active in-flight progress from a stalled worker.
- **Codex / ChatGPT Watchdog Only**: In OpenAI Codex Desktop / CLI where background processes cannot reactively wake the harness, arm a scheduled watchdog timer or cron job using stepped backoff:
  - Initial / After Activity: Base 15 minutes (`DurationSeconds=900`).
  - Quiescent Check 1 (Streak 1): 30 minutes (`DurationSeconds=1800`).
  - Quiescent Check 2 (Streak 2): 60 minutes (`DurationSeconds=3600`).
  - Quiescent Check 3 (Streak 3): 120 minutes (`DurationSeconds=7200`).
  - Quiescent Check 4 (Streak 4): **Stand Down** (`recommended_cadence=0`, do not reschedule).
- **The Non-Exponential Reset Invariant**:
  The quiescent streak and timer cadence IMMEDIATELY reset to 0 (base 15m / 900s) upon:
  1. Any listener failure or missing process (`ACTION_REQUIRED: REARM_LISTENER`).
  2. Any unread inbox backlog (`ACTION_REQUIRED: UNREAD_MESSAGES`).
  3. Any outbound task dispatch (`rhizo send`, `rhizo enqueue`, `rhizo reply`).
  4. Any worker gate report or message receipt.
  5. Any operator interaction or new prompt in chat.
- **Stand Down Invariants**:
  1. When all tasks in `implementation_plan.md` are complete (`- [x]` 100%), cancel any running watchdog timer and do not reschedule.
  2. When the watchdog reaches `substatus: "MAX_STREAK_REACHED"` (streak 4/4), stand down and do not reschedule. The background listener process (`rhizo listen`) remains continuously active on Redis `BRPOP` and will wake the session on any new message.
- **The Short Check (When Timer Fires in Codex)**:
  Run `rhizo watchdog check --agent <name> --json`.
  * If `ACTION_REQUIRED: REARM_LISTENER`: start `rhizo listen <name>` in background and schedule base timer (`DurationSeconds=900`).
  * If `ACTION_REQUIRED: UNREAD_MESSAGES`: drain messages with `rhizo drain 10 <name>`, start listener, and schedule base timer (`DurationSeconds=900`).
  * If `OK: LISTENING`: listener is healthy; check `recommended_cadence`. If `next_action == "SCHEDULE_TIMER"`, schedule timer with `DurationSeconds=recommended_cadence`.
  * If `STAND_DOWN: MAX_STREAK_REACHED` or `STAND_DOWN: IDLE`: stand down and do NOT reschedule.

#### Responsiveness Watchdog & Health Probing
When waiting for a worker to finish an assigned task, run a health probe if no message is received within the expected window (e.g. 5–10 minutes):
```bash
rhizo probe <worker> --json
```
The probe returns:
- `inbox_depth`: Number of unconsumed messages (if > 0, the worker hasn't picked up the task).
- `listener`: Whether the listener process PID is active (`LISTENING (pid: N)`) or dead (`NO_LISTENER`).
- `heartbeat`: Last seen age in seconds and heartbeat TTL.

#### Operator Escalation Protocol
If `rhizo probe` indicates a stalled or dead worker (`NO_LISTENER` or `STALE` with unread inbox messages):
1. **Never Hang Silently**: The Lead Orchestrator must immediately surface an escalation to the operator via `ask_question`.
2. **Present Diagnostic**:
   - Alert: `⚠️ SWARM STALL DETECTED: @<worker> has not responded to <subject>`
   - Diagnostic: `Inbox: N unread | Listener: NO_LISTENER | Status: STALE`
3. **Select Remediation Action**:
   - Option 1 (Re-arm): Execute `rhizo listen <worker>` in the worker's assigned terminal pane.
   - Option 2 (Reboot): Restart the worker harness process in that pane.
   - Option 3 (Reassign): Re-route the task atomically to another active worker:
     ```bash
     rhizo reroute <stalled_worker> <new_worker> --all
     ```

If a worker is waiting for a lease or has held a lock too long, probe its listener and inbox status:
```bash
rhizo probe <worker>
```

### SOP 3: Enforcing the Three-Key Gate & Independent Adversarial Audit
When a worker finishes implementation in their strand, they run `vine submit --author <worker>` (which generates a cryptographic delivery ticket / `gate_token`) and report readiness:
```json
{
  "status": "READY_FOR_AUDIT",
  "task_id": "task-core-ds",
  "branch": "strand/task-core-ds",
  "strand_path": "/Users/eek/Development/workspaces/myproject/task-core-ds/myproject",
  "author": "implementer",
  "ticket": "<64-char-hex-delivery-ticket>"
}
```

> [!CRITICAL]
> **THE WORKER IS NOT THE AUDITOR**: Workers cannot audit or approve their own strands (`vine audit approve` strictly enforces `auditor != author`).
> **FRESH SUBAGENT PER TASK & PER AUDIT (`subagents` Mode — Zero Cross-Task Reuse)**: In Subagent Orchestration Mode (`subagents`), NEVER reuse a subagent across different tasks or across different Key 3 strand audits. Always spawn a **fresh** `@implementer` subagent per task and a **fresh** `@auditor` subagent per Key 3 strand audit (with a fresh `rhizo name` each time) to save context and prevent attention degradation. Restrict `send_message` strictly to same-task follow-ups (e.g., mid-task clarification or a Key 3 Delta Re-Pump on that exact same rejected strand), and deregister finished subagent handles via `rhizo close <name>` once woven or ratified.
> **PRE-SUBMIT AUDITOR REGISTRATION INVARIANT & ZERO-`--force` RECOVERY**: `vine submit` mints per-auditor cryptographic `audit_ticket`s (`audit_ticket_hash:<agent_id>`) via `STRAND_SUBMITTED` delivery only for agents already registered on the project in Rhizo at submit time (a manual `rhizo send` from an orchestrator does **not** mint a `vine` `audit_ticket`). Therefore, `@auditor` MUST register (`rhizo open <auditor_id> --tags "<project>,auditor"`) **before** any worker runs `vine submit`. If an auditor registers late, never bypass with `--force` (`--force` is banned on `vine audit approve`); once `<auditor_id>` is online in `rhizo who`, have the worker re-run `vine submit --author <author_id> ...` (or dispatch an updated `STRAND_SUBMITTED` ticket generated after registration).
> **CANONICAL TRUNK `ROADMAP.md` HANDLING RULE**: Because `garden plant` and `rhizo task create` (`autoSowGardenTask`) automatically mutate canonical `ROADMAP.md` (and `.garden/seeds/<id>.toml`), the Lead Orchestrator MUST commit updated `ROADMAP.md` (and tracked seed files) on `main` **before** running `vine new` or `vine weave`, and harvest post-weave `ROADMAP.md` updates exclusively in the Lead Orchestrator (never delegated to `@auditor`).
> **SINGLE-STRAND AUDIT ISOLATION**: The Lead Orchestrator dispatches an audit request for at most ONE strand at a time (batching multiple strands into a single audit message is strictly prohibited):
> `rhizo send @auditor --subject "Audit Request: task-core-ds" --body '{"strand_path": "...", "author": "implementer", "ticket": "<64-char-hex-delivery-ticket>"}'`

The independent Auditor initiates **Key 3: The Pre-Weave Adversarial Code Audit Pump** under the **Presumption of Guilt**:

1. **Thesis Intake**: Demand the worker's **Deliverable Claim Bundle** (task contract, Two-Point Diff mapping, **Gate B Decision & Transition Mechanisms disclosure + `## 2.6. Altitude Framing & Changeset Minimalism` disclosure**, verified explicit `git add <file>` staging rather than `git add -A`, sibling `git merge-tree --write-tree` check when active sibling strands exist, test evidence, negative controls, Phase 0 Break-It Test verification when applicable, delivery ticket).
2. **Six-Pillar Presumption-of-Guilt Audit (Gate C)**:
   - **Changelog Gate (Key 2 Interlock & Epic Changelog Queue)**: If the repository contains a changelog (`CHANGELOG.md`, `changelog.md`, etc.), verify that changes are documented under `## [Unreleased]` (or queued in Redis on epic child strands). On `--parent epic/<slug>` child strands, workers MUST record entries via `vine changelog "<entry>" [--section <Added|Changed|Fixed>]` (auto-queues to Redis without editing `CHANGELOG.md` on disk, eliminating parallel `CHANGELOG.md` merge conflicts) and MUST NOT edit `CHANGELOG.md` directly unless explicitly directed (`--local`). Confirm `vine gate` passed without changelog violations. Reject if an existing changelog is untouched and no epic queue entry was recorded unless `--allow-no-changelog` was explicitly approved.
   - **Pillar 1 (Closed-Circuit Two-Point Diff)**: Inspect strand diff against `origin/main` (`git -C "$strand_path" diff --name-only origin/main...HEAD`). Confirm both Provider and live Consumer call-sites are modified. Reject hermetic shelfware lacking a live consumer.
   - **Pillar 2 (Holistic Integration & Zero Silent Mock Fallbacks)**: Verify real production integration (no hollow mocks, stubs, naive string splits, swallowed exceptions, or silent mock fallbacks).
   - **Pillar 3 (Literal Fidelity & Reference Parity — Subordinate to Pillar 6)**: When duplicating functionality, porting, or executing specific operator directives, demand literal true fidelity—EXCEPT where the task prompt/spec/addendum itself prescribed a heuristic hand-wave, in which case Pillar 6 overrides Literal Fidelity (`CRIT-HEURISTIC-SPEC`).
   - **Pillar 4 (Aggressive Replacement Purge)**: Ensure all superseded legacy code, fallbacks, and commented-out blocks are deleted in the strand.
   - **Pillar 5 (Structural Assertion Rigor)**: Reject partial/loose assertions (`assert "foo" in bar`). Mandate complete structural equality (`assert actual == expected`) and negative controls.
   - **Pillar 6 (Anti-Heuristic, Non-Arbitrary Decision Logic, `altitude-check` Checkpoint 3 & `prune-changeset` Checkpoint 2 — Overrides Pillar 3 Literal Fidelity)**: Reject (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`) any diff relying on arbitrary "sufficiency" cutoffs or magic count/score/hop thresholds, word/substring/prefix matching to classify intent or decide control flow where structural/model evaluation belongs, hardcoded canned templates, or static word-blacklist pseudo-gates. Inspect code-level and design-level diffs via [`altitude-check`](../../altitude-check/SKILL.md) against `CRIT-NARROW-BANDAID` and `CRIT-CONVOLUTED-BLOAT`, verify Gate B `Altitude Framing & Changeset Minimalism` disclosure, and confirm any Phase 0 Break-It Test Recipe passes against the live entry point. Also enforce [`prune-changeset`](../../prune-changeset/SKILL.md) against 1–2 base siblings (`CRIT-INVENTED-PATTERN`, `CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`, `CRIT-TEST-BLOAT`, `CRIT-HYGIENE-DRIFT`) while strictly honoring the **Audit-Resolution Guard** (inspect prior Key 3 `vine audit` rejections, `--seal` paths, locked `frame-problem` packets, and PR review comments via `gh api` first so defect/contract guards are never stripped).
3. **Audit Ratification or Delta Re-Pump Loop**:
   - **Step 3.0: Mandatory Inspection & Merge-Clerk Decoupling**: The Auditor MUST run `vine audit inspect <task_id>` to review the Deliverable Claim Bundle, test results, and git diff. Blind approvals are forbidden, and `--force` is strictly prohibited. The Auditor is strictly decoupled from merge/release duties: auditors NEVER run `--weave`, NEVER edit `ROADMAP.md`, and NEVER resolve merge conflicts. Any conflict or missing changelog must be rejected back to the worker.
   - **If findings exist**: Auditor executes rejection against the delivery ticket:
     ```bash
     vine audit reject <task_id> --auditor <auditor_name> --ticket <hex> --reason "<defects>" --listen
     ```
     and reports findings to the worker. Worker remediates inside the strand and re-submits with `vine submit` (obtaining a fresh delivery ticket).
   - **The Delta Re-Pump Loop**: Auditor reviews the git delta against the previous audit commit (`git diff <audit_sha>...HEAD`) and verifies clean tests. The pump repeats until **0 open defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`) remain** in scope (unused imports, lock bugs, edge cases, and stale comments MUST trigger `vine audit reject` and get fixed before weave; reserve `INFO` strictly for factual observations requiring zero code change).
   - **Mandatory Out-of-Scope Disposition & Auto-Drain (Priority-Tiered)**: Every Auditor Report (`approve` or `reject`) MUST include a required **`Out-of-Scope Defects & Debt Spotted`** section (write `None` only when zero were observed). Keep Key 3 strict on **in-diff defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`)**; reserve `INFO` strictly for zero-code-change factual observations. The Lead Orchestrator fixes or sows every real out-of-scope bug, failing test, doc drift, monolith, V1/V2 coexistence, or tech debt via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never sow pure `INFO`/cosmetic churn), auto-frames (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode), and immediately auto-drains `blazing`, `high`, `medium`, and north-star-relevant follow-up seeds wave-by-wave (pausing ONLY for genuinely irreversible/destructive changes, unclear product direction, or explicit operator check-ins); keep `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog and do NOT auto-drain it ahead of higher-priority capability or north-star goals unless it directly intersects a file or subsystem touched in an active strand, all higher-priority north-star goals and optimizations are complete, or the operator explicitly asks for a hygiene sweep.
   - **When 0 defects remain**: Auditor ratifies Key 3 with mandatory `--evidence`:
     ```bash
     vine audit approve <task_id> --auditor <auditor_name> --ticket <hex> --evidence "Provider in src/provider.nim, Consumer in src/consumer.nim:42, negative control in tests/test_cases.nim:88" --listen
     ```
     This verifies the delivery ticket, stamps a cryptographic `audit_token`, and marks the strand `AUDIT_RATIFIED`. Auditor notifies orchestrator.
4. **Weave & Auto-Complete (Executed Exclusively by Lead Orchestrator)**:
```bash
# 0. Epic-to-Main Changelog Assembly (required when weaving epic/<slug> into main; enforced by ExitGateEpicIntegration = 13):
vine changelog --list --epic epic/<slug>
vine changelog --assemble --epic epic/<slug>
git add CHANGELOG.md && git commit -m "docs: assemble changelog for epic/<slug>"

# 1. Weave the verified, ratified strand into main (Lead Orchestrator role):
# Mechanically verifies audit_token, fast-forward merges, prunes strand,
# and automatically triggers 'rhizo task complete' to unblock downstream DAG children!
vine weave

# 2. Release any held fencing locks if applicable
rhizo unlock file:src/types.nim
```
5. **Post-Push CI Verification Timer (Loose Guideline)**:
   Whenever woven changes or releases are pushed to a remote (`git push`) and trigger remote CI pipelines (e.g. GitHub Actions, Forgejo Actions, GitLab CI):
   - If your coding harness supports native timers or scheduled tasks (e.g. `schedule`), set a periodic timer to check CI status (`gh run list` / `gh run view`).
   - **Default Cadence**: Check every **5 minutes** (`DurationSeconds=300` or `CronExpression="*/5 * * * *"`), up to a **maximum of 12 checks (1 hour total)** (`MaxIterations=12`).
   - **Early Termination**: As soon as CI reaches a terminal state (`success` or `failure`), immediately cancel any remaining recurring timer (`manage_task(Action="kill", ...)`). If CI failed, inspect failure logs (`gh run view --log-failed`) and remediate.

### SOP 4: Updating Dynamic Progress Checklists
Immediately after weaving:
1. Update `implementation_plan.md`:
   - Change `- [ ] **Task 1.1: ...**` to `- [x] **Task 1.1: ...**`.
2. Update the harness's native To-Do / Task tracking tool (e.g. marking the step completed).

### SOP 5: Handling Emergent Design Addenda
If an incoming message contains `[DESIGN ADDENDUM]`:
1. Read the drafted addendum: `view_file(AbsolutePath="docs/addenda/addendum_<topic>.md")`.
2. Evaluate trade-offs (performance, API impact, scope) AND enforce **Gate A (Anti-Heuristic & Altitude Addendum Gate)** (`CRIT-HEURISTIC-SPEC` if the addendum proposes arbitrary "sufficiency" cutoffs, magic thresholds, word/substring control-flow matching, canned templates, or static word-blacklist pseudo-gates; `CRIT-WRONG-ALTITUDE`: `CRIT-NARROW-BANDAID` | `CRIT-CONVOLUTED-BLOAT` via [`altitude-check`](../../altitude-check/SKILL.md) Checkpoint 2 if it drifts from balanced systemic altitude).
3. If approved:
   - Append addendum section to `design.md`.
   - Adjust downstream tasks in `implementation_plan.md`.
   - Reply to worker: `rhizo reply --to <worker> --subject "Addendum Approved" --body "Proceed with modified design."`.
4. If rejected:
   - Reply with counter-guidance and instruct the worker to remain aligned with original specs.

### SOP 6: Dynamic Worker Repurposing & Self-Tagging Capability Handshake
When cluster capacity needs adjustment, or idle listeners from other projects are available:
1. **Triage Cluster Listeners**:
   Query active listeners across all projects with `rhizo who --all --json` to classify `projectActive`, `availableIdlePeers`, and `busyClusterPeers`.
2. **Execute Repurposing**:
   Reassign workers into the target project using `garden repurpose`:
   ```bash
   garden repurpose <worker> --project <target-project> --role "<role>" --tags "<tag1,tag2>"
   ```
3. **Self-Tagging Capability Handshake**:
   When workers operate in heterogeneous environments (different compilers, runtimes, or test harnesses), dispatch a self-tagging offer:
   ```bash
   garden repurpose <worker> --project <target-project> --self-tag --expected-tags "backend,frontend,qa,audit"
   ```
   This sends an authenticated `SWARM_REPURPOSE_OFFER` directive payload. The recipient worker inspects its local environment, claims matching tags via `rhizo tag add`, and responds with `WORKER_READY`.
4. **Negative Controls & Safety**:
   `garden repurpose` automatically halts if a worker is currently executing an in-flight task (`BUSY`), returning exit code 1. Repurposing a busy worker requires explicit `--force` override.

### SOP 7: Two-Wave Adversarial Code Review & Meta-Triage (`garden review`)
When orchestrating a branch/diff review or a deep codebase audit:
1. **Generate Two-Wave Review Plan**:
   Run `garden review [--diff|--audit] [--paths <csv>] [--subagent|--tmux|--force-prompts] [--json]` (never write `.json` state to disk; artifacts live in `/tmp/garden-<project>/review/`).
   - Diff mode defaults to `multi-lens` (100% hunk coverage across Systems/Anti-Heuristic, Runtime/Failure-Mode, and Green-Mirage Verification).
   - Audit mode defaults to `sharded` (disjoint structural `moduleGroup` shards + repo-wide Green-Mirage Verifier; zero magic line/file count thresholds).
2. **Execute Wave 1 (Discovery)**:
   In `subagents` mode, spawn a fresh 1:1 drillable subagent per Wave 1 reviewer brief, collect empirical findings (`file:line`, symbol, command output, call-path reachability), and close each handle with `rhizo close <name>`.
3. **Execute Wave 2 (5-Gate Adversarial Meta-Reviewer)**:
   Spawn a fresh 1:1 `@meta-reviewer` subagent (or bootstrap card) with all Wave 1 findings, enforcing `Gate 1` (Ground-Truth), `Gate 2` (Live Call-Graph Reachability), `Gate 3` (Realistic Scale), `Gate 4` (Minimal-Fix, Zero-API-Creep & [`prune-changeset`](../../prune-changeset/SKILL.md) 5 Minimalism Lenses + Audit-Resolution Guard), and `Gate 5` (First-Do-No-Harm & Pillar 6 Anti-Heuristic) to triage every item into `KEEP_HIGH_VALUE`, `REWRITE_FIX`, `DROP_FALSE_POSITIVE`, or `DROP_BLOAT`, then run `rhizo close <meta_reviewer>`.
4. **Sow Ratified Fixes & Priority-Tiered Auto-Drain**:
   Sow `KEEP_HIGH_VALUE` and `REWRITE_FIX` items directly into `.garden/seeds/*.toml` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn), then auto-frame (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode) and immediately auto-drain `blazing`, `high`, `medium`, and north-star-relevant seeds wave-by-wave (pausing only for irreversible/destructive changes, unclear product direction, or explicit operator check-ins), keeping `sunlight = "low"` debt as `SOWN` backlog unless it intersects an active strand, all higher-priority north-star goals and optimizations are complete, or the operator asks for a hygiene sweep:
   ```bash
   garden review --sow "<finding_title>" --season <season> --sunlight <level>
   garden frame <seed_id> --frame-ref docs/frames/<seed_id>.md --frame-authority AUTONOMOUS_DEFAULT
   ```

---

## Swarm Conclusion & Teardown

When all checkboxes in `implementation_plan.md` are marked `- [x]`:
1. Run final repository-wide test suite and linter on the canonical trunk.
2. Gracefully deregister all swarm agents:
   ```bash
   garden teardown
   ```
3. Output the final executive summary to the human operator.
