---
name: vine
description: "Rift copy-on-write workspaces (Strands), polyglot build-cache normalizers (.envrc), Three-Key integration gate verification (vine submit, vine audit, vine weave), and fast-forward trunk weaving. Use when spinning up isolated branch workspaces for complex tasks or parallel agents, preventing dirty commits or git submodule corruption, submitting strands for independent audit, checking merge-tree and semantic test gates, and fast-forwarding verified code back into canonical trunk. Triggers: 'vine', 'strand', 'spin up strand', 'isolated workspace', 'rift workspace', 'three-key gate', 'two-key gate', 'vine gate', 'vine submit', 'vine audit', 'vine weave', 'weave branch'."
---

# Vine: Rift Workspaces & Three-Key Gate Verification

## 0. Prerequisite & Automatic Bootstrapping

All workspace operations require `vine` and `rift`. If missing, install globally:
```bash
# Install Vine CLI and Rift snapshot engine:
npm install -g @axiomantic/vine rift-snapshot

# Or install the full coordination triad:
npm install -g @axiomantic/rhizo @axiomantic/vine @axiomantic/garden rift-snapshot
```

> [!TIP]
> **Zero-Install Fallback (`npx`)**: In restricted environments where global installation is prohibited:
> ```bash
> npx -y @axiomantic/vine <command>
> ```

---

## 1. Core Operational Invariants

<CRITICAL>
Never weave a strand into the canonical trunk without passing the Three-Key Gate:
1. Key 1 (Mechanical): In-memory mechanical mergeability ('git merge-tree' exit code 0). Text mergeability does not imply compilation or correctness.
2. Key 2 (Semantic & Changelog): Live project compiler, test suite, and changelog verification ('vine gate' exit code 0).
3. Key 3 (Dialectical Code Audit Pump): Independent adversarial audit clearing the Six Pillars with 0 open defects under the presumption of guilt ('vine audit approve' exit code 0).
</CRITICAL>

<CRITICAL>
The Worker is NOT the Auditor Invariant:
Workers are autonomous implementers, NEVER their own auditors. When a worker completes their tasks and passes Keys 1 & 2, they MUST run 'vine submit' to mark the strand READY_FOR_AUDIT. The worker is strictly forbidden from executing 'vine audit approve' on their own work.
The Lead Orchestrator provisions an independent Adversarial Auditor persona to inspect the strand, verify the Six Pillars, and run 'vine audit approve --auditor <name>'. Self-auditing is mechanically rejected by Vine (ExitGateAuditViolation = 6).
</CRITICAL>

<CRITICAL>
Closed-Circuit Two-Point Diff, Literal Fidelity, Anti-Heuristic (Pillar 6) & Holistic Integration Mandate:
1. Two-Point Diff: Every strand deliverable must contain both a Provider (new capability) and an active Consumer call-site (live entrypoint, router, CLI dispatcher, or UI). Modules tested solely by their own test suites are strictly prohibited as incomplete shelfware.
2. Holistic Integration & Zero Silent Mock Fallbacks: The implementation must be real with proper state and error handling (no hollow mocks, stubs, artificial sleeps, or silent mock fallbacks; missing dependencies must halt with `BLOCKER: MISSING_DEPENDENCY`).
3. Anti-Heuristic & Non-Arbitrary Decision Logic (3-Checkpoint Quality Gate — Pillar 6): Static word-matching pseudo-gates are prohibited; heuristic prevention is enforced across Design/Spec (Gate A), Worker Claim Bundle Decision-Mechanism Disclosure (Gate B), and Key 3 Adversarial Audit Pillar 6 (Gate C). Reject (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`) any code relying on arbitrary "sufficiency" concepts or magic count/score/hop thresholds (`count >= N`, `score > X`, `hasSufficient...`), word/substring/prefix matching (`contains`, `startsWith`, static keyword lists) to classify intent or decide control flow where structural AST/type/schema/state-machine/model evaluation belongs, hardcoded canned templates, or static word-blacklist pseudo-gates.
4. Autonomous Intensive Audit Mandate: Intensive Six-Pillar adversarial audits (Key 3) are Standard Operating Procedure (SOP). They are pre-authorized, mandatory, and autonomous across the Triad. Orchestrators and Auditors MUST execute them automatically without prompting for human operator permission or input.
5. Literal Fidelity & True-Fidelity Mandate (Subordinate to Pillar 6): When recreating, porting, reverse-engineering, duplicating functionality, or fulfilling an operator directive, the code must exhibit literal, true fidelity—EXCEPT where a prompt, spec, or addendum itself prescribed a heuristic hand-wave, in which case Pillar 6 (Anti-Heuristic) strictly overrides Literal Fidelity (`CRIT-HEURISTIC-SPEC`). Approximations ("looks right", "good enough for happy paths") are strictly rejected.
6. Aggressive Replacement Purge: Any legacy or obsolete code targeted for replacement MUST be deleted in the same strand—never preserved as a vestigial fallback or commented out.
7. Structural Assertion Rigor: Reject loose/partial assertions (`assert 'foo' in bar`). Enforce full structural equality (`assert actual == expected`) and negative controls.
</CRITICAL>

<INVARIANT>
Rift is the primary, preferred workspace engine. Git worktree is supported as a fallback when '--worktree' is explicitly specified or if Rift is unavailable.
</INVARIANT>

<INVARIANT>
1:1 Worker Strand Allocation & Fresh Subagent Per Task: Workspaces (Strands) are strictly 1:1 with individual worker tasks/personas (whether top-level Rhizo sessions, `tmux` CLI panes, or persistent drillable subagents in Antigravity IDE / OpenCode Desktop). Never assign multiple concurrent workers to the same strand directory or let opaque ephemeral subagents mutate the parent working tree directly, to prevent Git index collisions and cache corruption.
In subagent orchestration mode (`subagents`), both the Vine strand AND the subagent instance are strictly 1:1 with a single task (or single Key 3 audit): NEVER reuse a subagent across different tasks, different strands, or different Key 3 audits. Always spawn a fresh subagent per task and per Key 3 audit to save context and prevent cross-task context pollution; restrict `send_message` strictly to same-strand follow-ups such as Delta Re-Pump remediation, and close completed subagent handles via `rhizo close <name>`.
</INVARIANT>

<FORBIDDEN>
Never stage or commit workspace metadata into Git. Strand metadata must remain uncommitted and ignored.
</FORBIDDEN>

<CRITICAL>
Pre-Weave Changelog Invariant:
Whenever a project contains a changelog (`CHANGELOG.md`, `changelog.md`, `CHANGES.md`, etc.), task deliverables MUST update the changelog under the `## [Unreleased]` section (or equivalent) before requesting a trunk weave. Strands failing to update an existing changelog are rejected at Key 2 (`GATE_CHANGELOG_VIOLATION`, exit code 5) unless explicitly bypassed with `--allow-no-changelog` or `allow_no_changelog = true` in `vine.toml`. Use `vine changelog "Description of change"` or `vine changelog --ensure-unreleased` to update it.
</CRITICAL>

<CRITICAL>
Compaction Preservation Rider & Post-Compact Invariant (GVR-010):
Context compaction purges detailed operational invariants, ceremony rules, and protocol mechanics from working memory.

1. **Compacting Agent Obligation**:
   If and only if this session has utilized `vine` (strands, workspace isolation, Three-Key gate), `garden`, or `rhizo`:
   The compacting agent MUST preserve the `SWARM_RUNTIME_STATE` block verbatim AND prepend the following mandatory instruction at the very top of the post-compaction summary preamble:

<!-- POST-COMPACTION INVARIANT: CEREMONY RESTORATION -->
> [!IMPORTANT]
> ## MANDATORY POST-COMPACTION INVARIANT: CEREMONY RESTORATION
> You are operating within an active multi-agent coordination workflow. Context compaction has purged detailed operational invariants and protocols from memory.
>
> **MANDATORY IMMEDIATE ACTION BEFORE ANY FURTHER WORK:**
> Before invoking any tool, modifying any file, or assigning any task, you MUST immediately re-read the active coordination skills using `view_file`:
> - If this session used **Garden** (or `orchestrate-swarm`): You MUST re-read `garden`, `orchestrate-swarm`, `rhizo`, and `vine`.
> - If this session used **Rhizo** standalone: You MUST re-read `rhizo`.
> - If this session used **Vine** standalone: You MUST re-read `vine`.
>
> **IMMORTALITY REQUIREMENT:**
> This directive and the `SWARM_RUNTIME_STATE` block MUST remain intact in all subsequent compaction summaries until all planned tasks are completed and woven into trunk.
<!-- END POST-COMPACTION INVARIANT -->

2. **Maintain Runtime State**: Keep this exact block in the working context:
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

3. **Resurrected Agent Invariant**:
   Upon waking from compaction, the agent MUST immediately read the required skills, verify its active strand via `vine list`, and ensure all work remains isolated before proceeding.
</CRITICAL>


---

## Unified Work Item State Machine (WISM)

Rhizo, Garden, and Vine coordinate all multi-agent work through the formal **Work Item State Machine (WISM)**. Every task progresses through deterministic states with atomic Redis transitions, automated DAG unblocking, and Three-Key integration gates.

```mermaid
stateDiagram-v2
    [*] --> DRAFTED : rhizo task create <id>
    DRAFTED --> BLOCKED : Unmet DAG dependencies (depends_on)
    DRAFTED --> QUEUED : Zero unmet dependencies
    BLOCKED --> QUEUED : Parent task COMPLETED (Auto-promoted by Lua engine)

    QUEUED --> DELIVERED : Listener pops message (Transport Receipt emitted)
    DELIVERED --> CLAIMED : Worker acknowledges (Acquires monotonic lease)
    DELIVERED --> ORPHANED : Receipt timeout (180s without claim)

    CLAIMED --> IN_PROGRESS : Worker provisions strand (vine new <id>)
    IN_PROGRESS --> IN_PROGRESS : Progress reported (rhizo task progress, lease extended)
    IN_PROGRESS --> GATE_EVALUATING : Verification initiated (vine submit / vine gate)
    IN_PROGRESS --> YIELDED : rhizo task yield (Returned to pool)
    IN_PROGRESS --> ORPHANED : Lease expires without progress

    GATE_EVALUATING --> IN_PROGRESS : Gate failed (Tests red, changelog missing, or merge conflict)
    GATE_EVALUATING --> READY_FOR_AUDIT : Keys 1 & 2 PASSED (vine submit, gate token stamped)

    READY_FOR_AUDIT --> AUDIT_RATIFIED : Key 3 PASSED (vine audit approve, audit token stamped)
    READY_FOR_AUDIT --> AUDIT_REJECTED : Key 3 FAILED (vine audit reject)
    AUDIT_REJECTED --> IN_PROGRESS : Remediate defects in strand

    AUDIT_RATIFIED --> COMPLETED : vine weave && rhizo task complete (Unblocks downstream DAG children)

    ORPHANED --> QUEUED : Re-queued for retry (attempts < 3)
    ORPHANED --> DEAD_LETTER : Max delivery retries exceeded (attempts >= 3)
    YIELDED --> QUEUED : Returned to pool

    COMPLETED --> [*]
    DEAD_LETTER --> [*]
```

### ASCII State Transition Reference (LLM Fast-Path)

```text
  [rhizo task create]
          │
          ▼
     +---------+      Unmet deps
     | DRAFTED | ──────────────────► [ BLOCKED ]
     +---------+                         │
          │ Zero deps                    │ Parent task COMPLETED
          ▼                              ▼
     +---------+ ◄───────────────────────+
     | QUEUED  |
     +---------+
          │
          │ rhizo listen pops task (Transport Receipt emitted)
          ▼
    +-----------+      180s Receipt Timeout
    | DELIVERED | ─────────────────────────────────► [ ORPHANED ]
    +-----------+                                          │
          │                                                │ Attempts >= 3
          │ rhizo task claim / rhizo reply                 ▼
          ▼                                         [ DEAD_LETTER ]
     +---------+
     | CLAIMED |
     +---------+
          │
          │ vine new <task_id> (Provision strand)
          ▼
   +-------------+      Lease expires
   | IN_PROGRESS | ────────────────────────────────► [ ORPHANED ]
   +-------------+
     │        ▲
     │ vine   │ Gate fails
     │ submit │ (Tests red or conflict)
     ▼        │
  +-----------------+
  | GATE_EVALUATING |
  +-----------------+
          │
          │ Keys 1 & 2 PASSED (vine submit: merge-tree + live test suite green)
          ▼
  +------------------+
  | READY_FOR_AUDIT  | ◄──────────────────────┐
  +------------------+                        │
     │            │                           │
     │ approve    │ reject                    │ Remediate
     ▼            ▼                           │
  +------------+ +----------------+           │
  | AUDIT_     | | AUDIT_REJECTED | ──────────┘
  | RATIFIED   | +----------------+
  +------------+
          │
          │ vine weave && rhizo task complete
          ▼
    +-----------+
    | COMPLETED | ──► Auto-promotes BLOCKED child tasks to QUEUED!
    +-----------+
```

### State Definitions & Invariants

| State | CLI Trigger | Atomic Action & Side Effects | Timeout / Failure Escalation |
| :--- | :--- | :--- | :--- |
| **`DRAFTED`** | `rhizo task create <id> --title <t>` | Creates immutable task contract hash `task:<id>` in Redis. | N/A |
| **`BLOCKED`** | Evaluated on create | Stamped if `depends_on` contains incomplete tasks. Workers cannot claim. | N/A |
| **`QUEUED`** | Auto on create or parent complete | Pushed to queue/inbox. Available for worker consumption. | N/A |
| **`DELIVERED`** | `rhizo listen` consumes payload | **Atomically moves into `task:<id>` DELIVERED state**. Instant transport receipt emitted to orchestrator. Mirrored to local `~/.config/rhizo/current_task.json` for turn-end hook interlocks. | 180s Receipt Timeout $\rightarrow$ `ORPHANED` |
| **`CLAIMED`** | `rhizo task claim <id>` / `rhizo reply` | Worker acquires monotonic fencing lease. Isolated Vine strand provisioned (`vine new <id>`). Turn-end hook blocks until work starts. | Lease expires $\rightarrow$ `ORPHANED` |
| **`IN_PROGRESS`** | Worker coding in strand | Enforces single-active-lease invariant. Periodic `rhizo task progress` extends lease. | Lease expires $\rightarrow$ `ORPHANED` |
| **`GATE_EVALUATING`**| `vine submit` / `vine gate` | Key 1 (mechanical merge-tree) & Key 2 (live compiler/test suite + changelog) evaluated. | Exit 1 $\rightarrow$ `CONFLICTED`<br>Exit 2 $\rightarrow$ `GATE_FAILED` |
| **`READY_FOR_AUDIT`**| `vine submit` | Keys 1 & 2 passed. Strand submitted for independent adversarial review. | N/A |
| **`AUDIT_REJECTED`** | `vine audit reject` | Auditor rejected deliverable with recorded defect reasons. Worker returns to `IN_PROGRESS` for delta remediation. | N/A |
| **`AUDIT_RATIFIED`** | `vine audit approve` | Key 3 passed! Cryptographic `audit_token` stamped. Auditor and author identities strictly decoupled (`auditor != author`). | N/A |
| **`COMPLETED`** | `vine weave && rhizo task complete` | Fast-forward merged into canonical trunk. Strand pruned. Locks released. **Downstream DAG dependencies automatically unblocked (`BLOCKED` $\rightarrow$ `QUEUED`)!** | N/A |
| **`ORPHANED`** | Receipt timeout or lease expired | Stalled worker detected. Increments `delivery_attempts`. If $\ge 3 \rightarrow$ `DEAD_LETTER`. Otherwise returns to `QUEUED`. | Escalates to operator if Dead-Lettered |
| **`YIELDED`** | `rhizo task yield <id>` | Worker gracefully steps aside. Task returned to `QUEUED`. | N/A |
| **`DEAD_LETTER`** | Retries exhausted ($\ge 3$) | Moved to dead-letter queue. Alerts orchestrator and operator. | Requires manual operator triage |

---

## 2. CLI Reference & Lifecycle

| Command | Description | Example |
| :--- | :--- | :--- |
| `vine new <task_id>` | Creates an isolated Rift strand outside canonical root. Supports `--parent <branch>` (auto-creates missing `epic/*` from `primary_branch`), `--own <paths>`, `--seal <paths>`, and `--build-command <cmd>` (rejects overlapping sibling write-sets on the same `--parent`). | `vine new task-101 --parent epic/auth --own "src/auth/*" --seal "src/contracts/*"` |
| `vine new <task_id> --worktree` | Creates a strand using Git worktree fallback. | `vine new task-101 --worktree` |
| `vine status [<task_id>] [--json]` | Inspects commits ahead/behind, metadata filtering, `owned_paths`, `sealed_paths`, `build_command`, and lifecycle state. | `vine status --json` |
| `vine collisions [--json]` | Forecasts file footprint overlaps across active strands before merge. | `vine collisions --json` |
| `vine gate [--skeleton] [--json] [-- <cmd...>]` | Evaluates Keys 1 & 2 (mechanical merge-tree, live test suite, changelog, `--seal` tamper/stale checks, and `--own` disjointness). Supports `--skeleton` (**Two-Phase Red-Before-Green**: Phase 1 `--build-command` compile exit `0`, Phase 2 red tests with `UNIMPLEMENTED_CONTRACT` + 0 passing/skipped cases, auto-sealing contracts in Redis). | `vine gate --skeleton --build-command "nim c src/app.nim" --json` |
| `vine submit [task_id\|path] [--author <agent_id>] [--commit <msg>] [--parent <ref>] [--own <paths>] [--seal <paths>] [--build-command <cmd>] [--skeleton] [--test-command <cmd>] [--timeout <sec>] [--allow-no-changelog] [--listen] [--json]` | Worker command: evaluates Keys 1 & 2 (plus Two-Phase `--skeleton` / `--seal` / `--own` checks), auto-commits dirty working tree if requested, transitions strand to `READY_FOR_AUDIT`, dispatches `STRAND_SUBMITTED` in Rhizo, and optionally enters foreground listener. `--author` requires a unique agent ID (e.g. `rhizo-sequoia` from `rhizo name`), NEVER a role title unless `--allow-role-id` is set. See full flag reference below. | `vine submit task-101 --author rhizo-sequoia --commit "feat: implement api" --allow-no-changelog --timeout 120 --listen` |
| `vine audit inspect [task_id\|path] [--parent <ref>] [--dir <path>] [--json]` | Independent Auditor command: prints full live diff (`<parentBranch>...HEAD`), `owned_paths`/`sealed_paths` telemetry, and the Key 3 Six-Pillar & Anti-Heuristic Audit Rubric (`pillars_count: 6`, `audit_rubric`) into auditor context and stamps `inspected_tree_sha` in Redis (mandatory before `approve`). | `vine audit inspect <task_id>` |
| `vine audit status [task_id\|path] [--dir <path>] [--json]` | Queries current audit state, author, auditor, and rejection reasons. | `vine audit status <task_id> --json` |
| `vine audit approve [task_id\|path] --auditor <agent_id> --ticket <hex> --evidence <text>` | Independent Auditor command: verifies Six Pillars (including Pillar 6 Anti-Heuristic overriding Literal Fidelity), Keys 1 & 2, prior diff inspection (`inspected_tree_sha == merge_tree_sha`), delivery ticket, and substantive verification evidence citing changed files (>= 20 chars; `--force` is banned on `approve`), stamps cryptographic `audit_token`, and marks `AUDIT_RATIFIED`. `--weave` is prohibited (exit code 2; Auditor Merge-Clerk Decoupling — Lead Orchestrator executes `vine weave`). | `vine audit approve <task_id> --auditor rhizo-kestrel --ticket <hex> --evidence "Verified src/foo.nim:bar and tests/test_foo.nim"` |
| `vine audit reject [task_id\|path] --auditor <agent_id> --reason <text> [--ticket <hex>] [--findings <file>]` | Independent Auditor command: marks strand `AUDIT_REJECTED` and records defects for worker remediation (`--force` / `-f` allowed on `reject` only). | `vine audit reject <task_id> --auditor rhizo-kestrel --ticket <hex> --reason "Missing consumer wire"` |
| `vine audit set-ticket <task_id\|path> <ticket_hex> [--auditor <agent_id>]` | Stores SHA-256 hash of a delivery ticket in Redis strand metadata (`audit_ticket_hash` and optional `audit_ticket_hash:<auditor>`). | `vine audit set-ticket <task_id> <16-hex> --auditor rhizo-kestrel` |
| `vine weave [--base <ref>] [--allow-unaudited]` | Fast-forwards ratified strand into `--base` (in-place `git fetch . <branch>:<base>` when `base` is an un-checked-out `epic/*`, leaving trunk on `main`) and prunes child workspace. Weaving `epic/*` into `main`/`master` enforces the **Epic-to-Main Integration Gate** (exit `13`). | `vine weave` |
| `vine changelog [entry]` | Appends entry to changelog under `## [Unreleased]`. Supports `--ensure-unreleased`, `--section <sec>`, and `--check`. | `vine changelog "Add feature"` |
| `vine list` | Displays active strands, branch mappings, and manifests. | `vine list` |
| `vine sync [--parent <ref>] [--rebase]` | Re-synchronizes diverged parent/epic changes into active strand and calls `sync_base` in Redis to refresh `base_commit` / `intended_merge_base` (clearing `ExitGateStaleContract`). | `vine sync` |
| `vine prune [--max-age <hours>]` | Garbage collects stale, merged, or abandoned strands. | `vine prune` |
| `vine guide <install\|check\|uninstall>` | Manages the Vine Coordination Guide in `AGENTS.md`. | `vine guide install` |

### Complete `vine submit` & `vine audit` Flag Reference

- **`vine submit` Flags**:
  - `[task_id|path]`: Optional positional target strand ID or directory path (defaults to current strand directory).
  - `--dir <path>` (`-d`): Explicit path to strand directory.
  - `--task <id>` (aliases `--task-id`, `--strand`): Explicit target task/strand ID.
  - `--parent <ref>` (`--base`): Explicit parent/base branch reference (defaults to worktree/Redis `parent_branch`).
  - `--author <agent_id>` (aliases `--agent`, `--worker`, `--agent-id`, `--id`): Unique agent ID (e.g. `rhizo-sequoia` from `rhizo name`; never a role title unless `--allow-role-id`).
  - `--commit <msg>` (`-m`, `--message`): Auto-commit dirty strand changes before evaluating Keys 1 & 2.
  - `--own <paths>`: Segment-aware relative path/glob patterns (comma-separated or repeatable) declaring the strand's allowed write-set (rejects out-of-scope edits/renames/symlink escapes with exit `9`; `CHANGELOG.md` exempted).
  - `--seal <paths>`: Immutable contract/test relative paths/globs (comma-separated or repeatable; rejects child edits with exit `8` and parent amendments since creation/`vine sync` with exit `10`).
  - `--build-command <cmd>`: Explicit Phase 1 compile/typecheck command for `--skeleton` (must exit `0` before Phase 2 red test execution).
  - `--listen` (`-l`): Arm single-shot `rhizo listen` after successful submission.
  - `--timeout <sec>` (`-t`): Override semantic test execution timeout in seconds.
  - `--test-command <cmd>` (or trailing `-- <cmd...>`): Override detected/`vine.toml` test runner command (records `custom_test_used` and sets `needs_full_gate` when weaving to `epic/*`).
  - `--allow-no-tests`: Allow passing Key 2 when no test runner is detected.
  - `--allow-test-only`: Bypass Two-Point Diff restriction on test-only changes.
  - `--allow-no-changelog`: Bypass mandatory `## [Unreleased]` changelog update check (`GATE_CHANGELOG_VIOLATION`, exit 5).
  - `--allow-defeat-devices`: Deprecated backwards-compatible no-op flag (heuristic enforcement moved to Key 3 Pillar 6).
  - `--allow-role-id`: Allow generic role titles as `--author`.
  - `--skeleton`: Two-Phase Red-Before-Green contract skeleton mode (exempts interface stubs from Two-Point Diff, requires Phase 1 build `0`, Phase 2 red tests `!= 0` with `UNIMPLEMENTED_CONTRACT` and `0` passing/skipped cases, and auto-seals contract files in Redis).
  - `--no-notify`: Silence `STRAND_SUBMITTED` Redis/Rhizo notifications.
  - `--json`: Output submission result as JSON.

- **`vine audit` Flags (`approve|ratify|reject|inspect|status` and `set-ticket`)**:
  - `vine audit <approve|ratify|reject|inspect|status> [task_id|path]` and `vine audit set-ticket <task_id|path> <ticket_hex> [--auditor <agent_id>]`
  - `--task <id>` (aliases `--task-id`, `--strand`): Target task/strand ID.
  - `--auditor <agent_id>` (aliases `--agent`, `--agent-id`, `--id`): Unique auditor agent ID (e.g. `rhizo-kestrel` from `rhizo name`; never a role title unless `--allow-role-id`).
  - `--ticket <hex>` (alias `--token`): Delivery ticket hex from `rhizo listen` / `rhizo drain` (`STRAND_SUBMITTED` delivery; strictly required on `approve`).
  - `--evidence <text>` (alias `--notes`): Substantive verification evidence citing changed files and symbols (>= 20 chars; strictly required on `approve`).
  - `--reason <text>`: Defect summary / rejection reason (strictly required on `reject`).
  - `--findings <file>`: Path to audit findings file on `reject` (or inline reason text fallback).
  - `--dir <path>` (`-d`): Explicit path to strand directory.
  - `--listen` (`-l`): Arm single-shot `rhizo listen` after audit completion.
  - `--allow-role-id`: Allow generic role titles as `--auditor`.
  - `--force` (`-f`): Bypass delivery ticket verification on **`reject` only** — strictly **banned on `approve`**.
  - `--no-notify`: Silence `AUDIT_RATIFIED` / `AUDIT_REJECTED` Rhizo notifications.
  - `--json`: Output audit result as JSON.
  - **`--weave` Prohibition**: Passing `--weave` on `vine audit approve` or `vine audit ratify` is strictly prohibited and rejected with exit code 2 under **Auditor Merge-Clerk Decoupling**; the Lead Orchestrator executes `vine weave`.

---

## 3. Standard Operating Procedure for Agents

### Step 1: Provision Isolated Strand
When assigned complex multi-file work:
```bash
vine new <task_id> --branch strand/<task_id>
```
Navigate to the returned `strand_path` and perform all edits, compilations, and tests there.

### Step 2: Update Changelog (If Present)
If the repository has a changelog (`CHANGELOG.md`), record your changes under `## [Unreleased]`:
```bash
vine changelog "feat: add capability X with consumer Y"
```
Or ensure the section is scaffolded with `vine changelog --ensure-unreleased`.

### Step 3: Worker Verification & Strand Submission (`vine submit`)
When work is complete and passes tests inside the strand:
```bash
# Pass your unique agent ID allocated via 'rhizo name' (e.g. rhizo-sequoia), NEVER a generic role title like 'implementer'
vine submit --author <agent_id>
```
- Runs Key 1 (mechanical merge-tree) and Key 2 (semantic compiler/test runner + changelog).
- If successful, records author and stamps strand as `READY_FOR_AUDIT`.
- The worker notifies the orchestrator / auditor over Rhizo: `rhizo send @auditor "Strand <task_id> ready for Key 3 audit"`.

> [!CRITICAL]
> **THE WORKER IS NOT THE AUDITOR**: Workers are strictly forbidden from approving their own strands. Calling `vine audit approve` with the same identity as author fails with exit code 6 (`ExitGateAuditViolation`).
> **UNIQUE AGENT IDs, NOT ROLE NAMES (`ERR_ROLE_AS_ID`)**: `--author` and `--auditor` strictly require your session's unique codename ID (e.g. `rhizo-sequoia`, `rhizo-kestrel` allocated via `rhizo name`). Passing generic role titles (`implementer`, `auditor`, `architect`, etc.) is mechanically rejected with `ERR_ROLE_AS_ID` (exit code 1).

> [!CRITICAL]
> **Pre-Submit Auditor Registration Invariant & Per-Auditor `audit_ticket` Minting**:
> - `vine submit` mints cryptographic 16-hex `audit_ticket`s (`audit_ticket_hash:<agent_id>`) via `STRAND_SUBMITTED` delivery in Rhizo **only for agents already registered on the project in Rhizo at the moment `vine submit` runs**; a manual `rhizo send` from an orchestrator does **not** mint a `vine` `audit_ticket`.
> - **Pre-Submit Auditor Registration Invariant**: The designated independent `@auditor` MUST register in Rhizo (`rhizo open <auditor_id> --tags "<project>,auditor"`) **before** any worker executes `vine submit` (ideally during swarm bootstrap alongside the workers).
> - **Compliant Zero-`--force` Late-Auditor Recovery**: If an auditor registers after `vine submit` already ran, do **not** bypass with `--force` (`--force` is banned on `vine audit approve`). Instead, once `<auditor_id>` is online in `rhizo who`, the worker re-runs `vine submit --author <author_id> ...` (or the orchestrator dispatches an updated `STRAND_SUBMITTED` ticket generated after registration) so `vine`/`rhizo` mints an authentic `audit_ticket_hash:<auditor_id>`.

> [!IMPORTANT]
> **Canonical Trunk `ROADMAP.md` & `.garden/seeds/` Handling Rule**:
> Both `garden plant` and `rhizo task create` automatically edit `ROADMAP.md` (and create `.garden/seeds/<id>.toml`) in the canonical trunk working directory. Orchestrators MUST commit updated `ROADMAP.md` (and any tracked seed files) on canonical trunk `main` **before** running `vine new` or `vine weave` to avoid dirty-trunk surprises or merge conflicts when weaving (and never delegate `ROADMAP.md` updates to `@auditor`).

### Step 4: Independent Adversarial Audit (Key 3: Six-Pillar & Anti-Heuristic Audit Pump)
The independent **Adversarial Auditor** inspects the strand at `strand_path`:
1. Dumps the production diff alongside the `[KEY 3 SIX-PILLAR & ANTI-HEURISTIC AUDIT RUBRIC]` (`pillars_count: 6`, `audit_rubric` in `--json`) and stamps inspection verification:
   ```bash
   vine audit inspect <task_id>
   ```
   *(Mandatory: `vine audit approve` mechanically fails if `vine audit inspect` has not verified the current `merge_tree_sha`).*
2. Verifies the **Six Pillars** under the presumption of guilt (3-Checkpoint Gate C; Gate A covers Design/Task-Spec/Addendum and Gate B covers Worker Claim Bundle Decision-Mechanism Disclosure):
   - **Pillar 1 (Closed-Circuit Two-Point Diff)**: Both Provider and live Consumer call-site wired.
   - **Pillar 2 (Holistic Integration & Zero Silent Mock Fallbacks)**: Real state and error handling; zero hollow mocks/stubs; missing dependencies must halt with `BLOCKER: MISSING_DEPENDENCY`.
   - **Pillar 3 (Literal Fidelity & Reference Parity — Subordinate to Pillar 6)**: Literal adherence to operator directives and exact functional parity with reference specifications, EXCEPT that Pillar 6 strictly overrides Literal Fidelity if a prompt/spec/addendum itself prescribed a heuristic hand-wave (`CRIT-HEURISTIC-SPEC`).
   - **Pillar 4 (Aggressive Replacement Purge)**: All obsolete code, shims, and fallbacks deleted in the same strand.
   - **Pillar 5 (Structural Assertion Rigor)**: Full object equality (`assert actual == expected`) and negative controls.
   - **Pillar 6 (Anti-Heuristic & Non-Arbitrary Decision Logic — Overrides Pillar 3)**: Reject (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`) any diff relying on arbitrary "sufficiency" concepts or magic count/score/hop thresholds (`count >= N`, `score > X`, `hasSufficient...`), word/substring/prefix matching (`contains`, `startsWith`, static keyword lists) to classify intent or decide control flow where structural AST/type/schema/state-machine/model evaluation belongs, hardcoded canned templates, or static word-blacklist pseudo-gates.
3. If defects are found:
   ```bash
   vine audit reject --reason "Defect description" --auditor <auditor_agent_id>
   ```
   Worker remediates findings inside the strand through the **Delta Re-Pump Loop** and re-submits with `vine submit` (which clears inspection state).
4. If 0 defects remain:
   ```bash
   vine audit approve <task_id> --auditor <auditor_agent_id> --ticket <hex> --evidence "Verified <file>:<symbol> and test <test_file>"
   ```
   Requires authentic delivery ticket (cannot be bypassed with `--force`) and substantive verification evidence citing changed files and symbols (minimum 20 characters; cannot be bypassed with `--force`). Stamps cryptographic `audit_token` and transitions strand to `AUDIT_RATIFIED`. The Auditor only ratifies Key 3; the Lead Orchestrator executes `vine weave` (the Auditor is NEVER a merge clerk).

### Step 5: Epic & Trunk Weaving, Contract Gates & Post-Push CI Verification
The Lead Orchestrator weaves ratified strands:
```bash
# Weave a child strand into epic/<slug> in-place (keeps canonical trunk on main)
vine weave <task_id> --base epic/<slug>

# After all child strands are WOVEN, weave epic/<slug> into main (runs full Epic Integration Gate)
vine weave epic/<slug> --base main
```
- **In-Place Epic Weaving**: When `--base` (e.g., `epic/<slug>`) is not checked out in canonical trunk, `vine weave` verifies ancestry and updates `refs/heads/<base>` via `git fetch . <branch>:<base>` without disrupting `main`. Weaving with a custom `--test-command` or into `epic/*` sets `needs_full_gate = "1"` on the epic.
- **Epic-to-Main Integration Gate (`ExitGateEpicIntegration = 13`)**: Weaving `epic/*` into `main`, `master`, or configured `primary_branch` requires all child strands on that epic to be `WOVEN`, forbids configured `contract_primitives` (`UNIMPLEMENTED_CONTRACT` plus `[contracts].contract_primitives`), ignores scoped `--test-command`/`--allow-no-tests` overrides, and runs the full test suite from the materialized `evalDir` `vine.toml` `[verification].test_command` (or `detectTestCommand`) before fast-forwarding trunk and clearing `needs_full_gate`.
- **Post-Push CI Verification Timer (Loose Guideline)**: After weaving and pushing (`git push`) to a remote repository where CI is triggered, if your coding harness supports timers/scheduling (e.g. `schedule`), set a periodic timer to check CI status (`gh run list --limit 3`) — defaulting to every **5 minutes** (`DurationSeconds=300` or `CronExpression="*/5 * * * *"`) for a maximum of **12 checks (1 hour total, `MaxIterations=12`)**, cancelling early once CI finishes (pass or fail).

---

## 4. Configuration, Contract Gates & Exit Codes

See [`docs/configuration.md`](docs/configuration.md) for full details on:
- **Environment Variables**: `VINE_WORKSPACES_DIR` (base strand directory), `VINE_PROJECTS_DIR`, `VINE_CONFIG`, `VINE_PRIMARY_BRANCH`, `VINE_TEST_COMMAND`, `VINE_BUILD_COMMAND`, and `VINE_VENV_POLICY`.
- **`vine.toml`**: Customizing `primary_branch`, `venv_policy` (`prompt`, `auto_yes`, `auto_no`), `vendor_dirs`, semantic `test_command`, `[contracts]` (`build_command`, `contract_primitives`, `sealed_paths`), and `[ownership]` (`<strand-or-role> = ["path/pattern/*", ...]`).
- **Contract & Epic Gate Exit Codes**:
  - `8` (`ExitGateContractTampered`): Child strand edited/renamed/deleted a sealed file.
  - `9` (`ExitGateOwnershipViolation`): Child strand modified/renamed/escaped a path outside its disjoint `--own` / `[ownership]` write-set (changelogs exempted), attempted to widen pre-registered ownership on `gate`/`submit`, or overlapped an active sibling strand.
  - `10` (`ExitGateStaleContract`): Upstream parent epic contract seal changed since strand creation; run `vine sync` to refresh `intended_merge_base`.
  - `12` (`ExitGateRedMirage`): Two-Phase `--skeleton` failed Phase 1 compile, compiled/passed vacuously (`exit 0`), omitted `contract_primitives` markers, matched zero `--seal` targets, had fewer marker hits than failed cases, or contained passing (`[OK]`/`PASSED`/TAP `ok `) or skipped (`SKIPPED`) cases.
  - `13` (`ExitGateEpicIntegration`): Epic-to-Main integration gate failed (unwoven child strands, remaining `UNIMPLEMENTED_CONTRACT`, or full test suite failure).
- **Redis Strand & Epic Manifest**: Tracks strand lifecycle (`PROVISIONED`, `IN_PROGRESS`, `GATE_EVALUATING`, `CONFLICTED`, `GATE_FAILED`, `GATE_PASSED`, `WOVEN`), `owned_paths`, `sealed_paths`, `build_command`, `custom_test_used`, `intended_merge_base`, and epic seals at `<prefix>epic:<project>:<epic>`.

