---
name: plan-implementation
description: "Generates the ceremonial master implementation plan from a ratified design document and locked Phase 0 frame-problem Problem Frame Packet. Maps exact task distributions across swarm personas, binds altitude-check Checkpoints 1–3 (CRIT-NARROW-BANDAID / CRIT-MONOLITH-ACCRETION / CRIT-CONVOLUTED-BLOAT) and cohesive module placement with disjoint --own ownership, binds prune-changeset test-suite folding & --own sibling collision avoidance, concurrency and distributed locking schedules using Rhizo monotonic fencing tokens, and workspace virtualization using Vine strands. Establishes dynamic progress tracking via markdown task checklists, synchronization with native coding harness To-Do tools, and the Emergent Design Addendum Protocol. Triggers: 'plan implementation', 'create implementation plan', 'schedule swarm work', 'build execution plan'."
---

# `plan-implementation`: Ceremonial Implementation Planning & Locking Schedules

> **Bridging the Architectural Spec to Synchronized Swarm Execution**  
> *A plan is not a wish list; it is a deterministic state machine. It dictates who works on what, what locks prevent collisions, which branches isolate code, and how progress is tracked in real time.*

---

## 1. Core Principles & Architecture

The Orchestrator authors `implementation_plan.md` adhering to four core invariants:

1. **Deterministic Assignment**: Every subtask has exactly one primary persona owner.
2. **Resource Fencing Before Mutation**: Any non-mergeable resource (e.g. database schemas, configuration files, migration scripts) must have an explicit `rhizo lock file:<path> --fencing` lease scheduled before modification begins.
3. **Workspace Isolation via Vine & Feature Integration Branch (`epic/<slug>`)**: Complex, multi-file changes must occur in isolated Rift strands branching off the feature integration branch (`vine new <task_id> --parent epic/<slug>`). Strands cannot be woven until passing the Three-Key Gate (`vine submit`, `vine audit inspect`, `vine audit approve`, `vine weave`).
4. **Contract-First Trellis & Skeleton Anchoring (Default Mode)**: Contract-First Trellis is active by default across Garden (`--no-trellis` opt-out is reserved exclusively for trivial single-file tweaks). Discover concrete toolchain/contract capabilities first via `garden trellis discover --json` (and run `garden trellis init` if `vine.toml` lacks `[contracts]`), then anchor every implementation plan directly to the committed types, interfaces, callable stubs (`UNIMPLEMENTED_CONTRACT`), and red contract test suites established during Stage 3.5 on `epic/<slug>` (`vine submit --skeleton --seal`).
   - *Contract Immutability*: Workers branching off `--parent epic/<slug>` MUST NOT alter exported type declarations, sealed contract paths (`--seal`), or signatures, nor weaken contract tests, without an approved `[DESIGN ADDENDUM]`.
   - *Disjoint Ownership (`--own`), Declared Shared Paths (`--shared`), Wave-Based Concurrency (`--depends-on`) & Sibling Collision Avoidance (`altitude-check` + `prune-changeset`)*: Every task in `implementation_plan.md` must declare cohesive target module placement (extending a single-lifecycle owner or creating a named sibling module with thin call-site wiring instead of appending to a shared multi-concern monolith, avoiding `CRIT-MONOLITH-ACCRETION` and generic grab-bag modules) and non-overlapping `--own` file ownership globs per parallel child strand (plus optional `--shared "<globs>"` / `[ownership].shared_paths` for explicitly coordinated shared files), validated via `garden trellis check --own "<globs>" --shared "<globs>" --json` (`ExitGateOwnershipViolation` = 9 on undeclared sibling overlap or edits outside owned/shared paths; sealed paths always take precedence over `--shared`). Schedule tasks in **waves**: tasks with disjoint `--own` globs or declared `--shared` files run in the **same parallel wave**, while contract or logical dependencies serialize across waves via `--depends-on`. Whenever two strands in the same wave touch a declared `--shared` file, the second strand to weave MUST run `vine sync` before `vine submit`, disclose `Shared-File Reconciliation` in Claim Bundle `## 2.6`, and pass Key 3 `git diff --cc` + `upstream_commits_since_fork` verification against `CRIT-SIBLING-CLOBBER` and `CRIT-SEMANTIC-CONFLICT`. Per [`prune-changeset`](../prune-changeset/SKILL.md) Lens 4 & Lens 5, inspect existing `tests/test_*.*` suites first and map each task's tests into existing subsystem suites (`1` test module per subsystem, never per-task test files) when non-overlapping—or declare shared test files via `--shared` / schedule disjoint `--own` test globs across concurrent strands on `epic/<slug>` so parallel strands do not blindly append to the bottom of a shared untouched test file (`CRIT-TEST-BLOAT`, `CRIT-HYGIENE-DRIFT`), verifying `git merge-tree --write-tree` against active sibling heads before `vine submit`.
   - *Epic Changelog Queue & Assembly Ceremony*: On epic child strands (`--parent epic/<slug>`), workers MUST NOT edit `CHANGELOG.md` directly (nor list `CHANGELOG.md` in `--shared`) unless explicitly directed (`--local`); instead, run `vine changelog "<entry>" [--section <Added|Changed|Fixed>]`, which auto-queues entries to Redis without touching `CHANGELOG.md` on disk and eliminates parallel merge conflicts. Before weaving `epic/<slug>` into `main`, the Lead Orchestrator inspects with `vine changelog --list --epic epic/<slug>`, assembles entries under `## [Unreleased]` via `vine changelog --assemble --epic epic/<slug>`, and commits `CHANGELOG.md` (enforced by `ExitGateEpicIntegration = 13`).
   - *Anti-Mock-Fallback*: Workers must NEVER implement silent mock fallbacks (e.g. `lesMockFallback`); missing dependencies require immediately halting with `BLOCKER: MISSING_DEPENDENCY`.
5. **Auditor Merge-Clerk Decoupling & Inverted Effort Gradient**: The independent Adversarial Auditor ONLY inspects and ratifies Key 3 (`vine audit inspect` + `vine audit approve/reject`). Rejection is the fast path for any defect (`vine audit reject`); approval requires `--evidence "..."` citing changed files, call-sites, and negative controls. Using `--force` on audit approvals is strictly prohibited. The Auditor NEVER runs `vine weave`, NEVER edits `ROADMAP.md`, and NEVER resolves `CHANGELOG.md` merge conflicts on behalf of workers. Weaving is strictly the Lead Orchestrator's role.
6. **Zero Silent Architectural Drift**: If an implementer encounters an unforeseen constraint during coding, it cannot unilaterally alter the architecture. It must submit a formal design addendum.
7. **Closed-Circuit Two-Point Diff, Replacement Purge & Holistic Integration**: Every task specification must declare both the **Provider** (new capability) and the active **Consumer Call-Site** (runtime entrypoint, router, UI canvas, or CLI loop). Modules tested only by isolated unit tests are strictly prohibited as incomplete shelfware. The implementation must holistically integrate with real application state and live events (no toys, stubs, mocks, or hollow approximations). Every task in `implementation_plan.md` MUST include an explicit **Replacement Purge** checklist item binding the locked Phase 0 `Replacement Disposition` (`DELETE` | `KEEP_TEMP (flag + sunset seed ID)` | `KEEP_BOTH` | `None`): any `DELETE`-disposition legacy path, dual-write shim, or fallback must be deleted in the same strand (enforced by Gate B `## 2.6` and Gate C Pillar 4 `CRIT-UNPURGED-LEGACY`).
8. **Gate A: Anti-Heuristic & Altitude Framing Task-Spec Gate (`CRIT-HEURISTIC-SPEC` & `CRIT-WRONG-ALTITUDE`)**: Every task specification and emergent design addendum in `implementation_plan.md` must:
   - Specify structural AST/type/schema/state-machine/model invariants rather than arbitrary "sufficiency" concepts, magic count/score/hop thresholds, word/substring/prefix matching to decide control flow, hardcoded canned templates, or static word-blacklist pseudo-gates (`CRIT-HEURISTIC-SPEC`).
   - Bind the seed's locked first-class Phase 0 [`frame-problem`](../frame-problem/SKILL.md) Problem Frame Packet (`framing_status = "FRAMED"`, `frame_authority = "INTERACTIVE" | "AUTONOMOUS_DEFAULT"`, `frame_ref` / `frame_packet` attached via `garden plant --frame-*` or `garden frame <id>` — target seam, module placement, failure matrix, 4-trap guards, and Break-It Verification Target), satisfy [`altitude-check`](../altitude-check/SKILL.md) Checkpoints 1–3 (Checkpoint 1 seam and module placement locked before planning, Checkpoint 2 `Gate A` rejecting `CRIT-NARROW-BANDAID`, `CRIT-MONOLITH-ACCRETION`, or `CRIT-CONVOLUTED-BLOAT`, Checkpoint 3 `Altitude Framing` and `Module Cohesion` disclosure in Gate B & audit in Gate C), and bind [`prune-changeset`](../prune-changeset/SKILL.md) Checkpoints 1–2 (`Gate B` pre-submit self-prune + `## 2.6. Altitude Framing & Changeset Minimalism` disclosure and `Gate C` enforcement against `CRIT-INVENTED-PATTERN`, `CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`, `CRIT-TEST-BLOAT`, `CRIT-HYGIENE-DRIFT`, honoring the Audit-Resolution Guard). When sowing follow-up seeds discovered during planning or execution, record appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn), apply Autonomous Framing (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode), and immediately auto-drain `blazing`, `high`, `medium`, and north-star-relevant seeds wave-by-wave (pausing only for irreversible/destructive changes, unclear product direction, or explicit operator check-ins), keeping `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog unless it directly intersects a file or subsystem touched in an active strand, all higher-priority north-star goals and optimizations are complete, or the operator explicitly asks for a hygiene sweep.

---

## 2. Structure of `implementation_plan.md`

The generated implementation plan must follow this exact template:

```markdown
# Implementation Plan: [Feature / Project Name]

## 1. Swarm Roster & Role Mapping
| Swarm Role (@tag) | Unique Listener Codename | Persona | Role Title | Assigned Subsystems |
| :--- | :--- | :--- | :--- | :--- |
| `@architect` | `<project>-sequoia` | Bramblestitch (or topical spirit) | Staff Systems Architect | Core data structures, API contracts |
| `@auditor` | `<project>-kestrel` | Prickle-Thistle (or topical spirit) | Verification & Adversarial Auditor | Unit tests, negative controls, Key 3 audit |
| `@implementer` | `<project>-falcon` | Moss-Weaver (or topical spirit) | DevEx & Implementation Lead | CLI commands, adapters, docs |

---

## 2. Wave-Based Concurrency & Distributed Locking Schedule
Schedule tasks into waves using `--own` / `--shared` and `--depends-on`:
- **Same Parallel Wave**: Tasks with disjoint `--own` globs OR explicitly declared `--shared` (`[ownership].shared_paths`) files run concurrently. Any strand touching a `--shared` file after a sibling weaves MUST run `vine sync` and pass Key 3 `git diff --cc` reconciliation (`CRIT-SIBLING-CLOBBER` / `CRIT-SEMANTIC-CONFLICT`).
- **Serialized Across Waves (`--depends-on`)**: Tasks with contract, schema, or logical producer->consumer dependencies serialize via `--depends-on <upstream_task_id>`.

| Wave | Task ID | Owner | `--own` Globs | `--shared` Globs | `--depends-on` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Wave 1 | `task-core-ds` | `@architect` | `src/types.nim,src/parser.nim` | `src/registry.nim` | *(none)* |
| Wave 1 | `task-test-harness` | `@auditor` | `tests/test_harness.py` | `src/registry.nim` | *(none)* |
| Wave 2 | `task-cli-wiring` | `@implementer` | `src/commands/generate.nim` | *(none)* | `task-core-ds,task-test-harness` |

Before modifying any non-mergeable resource (e.g. migration scripts, binary fixtures), the designated worker must obtain an atomic lease:
- **Lock Target**: `file:src/config.nim`
  - *Owner*: `@architect` (`<project>-sequoia`)
  - *Command*: `rhizo lock file:src/config.nim 600 --fencing`
  - *Monotonic Fencing Counter*: Record token in task execution log.
- **Lock Target**: `file:migrations/001_schema.sql`
  - *Owner*: `@implementer` (`<project>-falcon`)
  - *Command*: `rhizo lock file:migrations/001_schema.sql 300 --fencing`

---

## 3. Vine Strand Lifecycle & Verification Matrix
For all parallel development tracks:
1. **Provision Strand Branching off Feature Integration Branch (`epic/<slug>`)**:
   ```bash
   vine new <task_id> --parent epic/<slug> --worktree
   ```
   *Note: Vine stores strand identity in `.git/config` (`vine.taskId`, `vine.project`) and authoritative state in Redis (zero on-disk `.vine.json` state files).*
2. **Execute Work Inside Strand Under Contract Immutability**:
   - Implement real provider logic turning committed red contract stubs into green passing code.
   - Do NOT modify exported contract signatures or weaken contract tests without an approved `[DESIGN ADDENDUM]`.
   - Never implement fake mock fallbacks (`lesMockFallback`); halt with `BLOCKER: MISSING_DEPENDENCY` if dependencies are unavailable.
   - Run local unit tests and formatters.
3. **Three-Key Gate Verification**:
   - **Worker**: Records changelog via `vine changelog "<entry>" [--section <Added|Changed|Fixed>]` (auto-queues to Redis on `--parent epic/<slug>` without editing `CHANGELOG.md` on disk unless `--local` is explicitly directed), then runs `vine submit --author <worker>` (evaluates Key 1 mechanical merge-tree + Key 2 live compiler/test suite + changelog, and stamps cryptographic delivery ticket / `gate_token`).
   - **Independent Auditor**: Inspects Six Pillars (including Pillar 6 Anti-Heuristic overriding Literal Fidelity) via `vine audit inspect <task_id>` and runs:
     ```bash
     # Step 1: Mandatory forensic inspection
     vine audit inspect <task_id>
     # Step 2: To ratify approval with evidence (Auditor NEVER weaves):
     vine audit approve <task_id> --auditor <auditor> --ticket <hex> --evidence "<files, call-sites, negative controls>" --listen
     # Or to reject if defects are found:
     vine audit reject <task_id> --auditor <auditor> --ticket <hex> --reason "<findings>" --listen
     ```
     *(Note: In Multiplexed Router harnesses such as Google Antigravity, OpenCode, and Pi, per-turn `--listen` re-arming is handled automatically by the host `rhizo router` service).*
     Remember: THE WORKER IS NOT THE AUDITOR. Auditors NEVER use `--force` and NEVER act as release/merge clerks (no editing `ROADMAP.md`, no resolving `CHANGELOG.md` merge conflicts, and no weaving on behalf of workers).
4. **Trunk Weaving & DAG Cascading (Lead Orchestrator Role)**:
   *Before weaving `epic/<slug>` into `main`, inspect queued epic changelog entries (`vine changelog --list --epic epic/<slug>`), assemble them under `## [Unreleased]` (`vine changelog --assemble --epic epic/<slug>`), and commit `CHANGELOG.md` (enforced by `ExitGateEpicIntegration = 13`). Then fast-forward the ratified branch into `epic/<slug>` or `main`, automatically calling `rhizo task complete <task_id>` and unblocking downstream DAG child tasks (`BLOCKED` $\rightarrow$ `QUEUED`):*
   ```bash
   # Before epic/<slug> -> main weave:
   vine changelog --list --epic epic/<slug>
   vine changelog --assemble --epic epic/<slug>
   git add CHANGELOG.md && git commit -m "docs: assemble changelog for epic/<slug>"
   vine weave
   ```

---

## 4. Phase-by-Phase Task Checklist

### Phase 0: Contract Skeleton & Trellis Discovery (Pre-Plan Stage 1.5 + Stage 3.5 on `epic/<slug>`)
- [x] **Task 0.0: Trellis Capability Discovery & `vine.toml` Alignment** (`@architect`)
  - *Command*: `garden trellis discover --json` and `garden trellis init` (configures `[verification].test_command`, `[contracts]` `build_command`, `contract_primitive`, `sealed_paths`)
- [x] **Task 0.1: Contract Skeleton Strand & Red Tests** (`@architect`)
  - *Strand*: `strand/task-<slug>-skeleton` (`--parent epic/<slug>`, `--own "src/types.nim,src/api.nim,tests/test_contract.nim"`)
  - *Committed Deliverables*: Idiomatic types, interfaces, and callable stubs with `UNIMPLEMENTED_CONTRACT` in `src/types.nim`, `src/api.nim`
  - *Committed Contract Tests*: `tests/test_contract.nim` asserting contract compliance (failing red against stubs)
  - *Weave*: `garden trellis check --skeleton && vine submit --skeleton --seal "src/types.nim,tests/test_contract.nim" && vine audit inspect task-<slug>-skeleton && vine audit approve task-<slug>-skeleton && vine weave`

### Phase 1: Core Engine Primitives (Branching off `epic/<slug>`, Disjoint `--own` Globs)
- [ ] **Task 1.1: Core Data Structures** (`@architect`)
  - *Strand*: `strand/task-core-ds` (`--parent epic/<slug>`, `--own "src/types.nim,src/parser.nim,tests/test_core.nim"`)
  - *Anchored Skeleton Symbols*: `src/types.nim:15-80` (`ASTNode`, `NodeKind`, `serializeNode`)
  - *Contract Test Suite*: `tests/test_contract.nim` (must turn from red to green)
  - *Lock*: `rhizo lock file:src/types.nim 300 --fencing`
  - *Provider*: `src/types.nim` (AST node kinds and serializers)
  - *Consumer / Call-Site*: Wire into `src/parser.nim` parse loop and `src/eval.nim`
  - *Replacement Purge*: Delete deprecated ad-hoc string tuples in `src/legacy_types.nim` (binding locked Phase 0 `Replacement Disposition`: `DELETE` | `KEEP_TEMP (flag + sunset seed ID)` | `KEEP_BOTH` | `None`; disclose in Claim Bundle Section 2.6)
  - *Decision / Transition Invariant*: Structural AST/state-machine transitions only (no arbitrary count cutoffs or word/substring matching; disclose in Claim Bundle Section 2.5)
  - *Target Module Placement & Cohesion*: <Cohesive single-lifecycle module extended or named sibling module created with thin call-site wiring; disjoint `--own` globs avoiding shared monolith collisions>
  - *Altitude Framing, Changeset Minimalism & Break-It Target*: <Target seam / sibling paths covered per Problem Frame Packet; disclose in Claim Bundle Section 2.6 (`altitude-check` Checkpoints 1–3 + `Module Cohesion` + `prune-changeset` sibling idioms, suite folding, zero ceremony tags in code/tests, and explicit `git add <file>` staging) and verify Break-It Test Recipe>
  - *Holistic Verification*: Real AST nodes evaluate in full parser pipeline (no dummy mocks)
  - *Weave*: `garden trellis check --own "src/types.nim,src/parser.nim,tests/test_core.nim" && vine submit && vine audit inspect task-core-ds && vine audit approve && vine weave && rhizo unlock file:src/types.nim`

- [ ] **Task 1.2: Test Harness & Negative Controls** (`@auditor`)
  - *Strand*: `strand/task-test-harness` (`--parent epic/<slug>`)
  - *Provider*: `tests/test_harness.py`
  - *Consumer / Call-Site*: Wire test runner into CI workflow and `tests/all.py`
  - *Verification*: `pytest tests/test_harness.py` (proves negative controls catch malformed JSON)
  - *Weave*: `vine submit && vine audit inspect task-test-harness && vine audit approve && vine weave`

### Phase 2: High-Level CLI & Integration
- [ ] **Task 2.1: CLI Subcommand Wiring** (`implementer`)
  - *Dependency*: Task 1.1, Task 1.2
  - *Strand*: `strand/task-cli-wiring`
  - *Provider*: `src/commands/generate.nim`
  - *Consumer / Call-Site*: Wire into `src/main.nim` CLI argument dispatcher table
  - *Replacement Purge*: Delete old prototype script `scripts/gen_proto.sh` (or cite locked `KEEP_TEMP` + sunset seed ID / `KEEP_BOTH` / `None`)
  - *Holistic Verification*: Run compiled binary `app generate --input data.json` and verify live output
  - *Weave*: `vine submit && vine audit approve && vine weave`

---

## 5. Dynamic Progress Tracking & Harness To-Do Protocol
1. **Markdown Checkboxes**:
   - As each task begins, the orchestrator updates status notes.
   - When verified woven, the orchestrator changes `- [ ]` to `- [x]`.
2. **Harness To-Do Synchronization**:
   - If the runtime harness provides native To-Do tools (e.g. `todo_write`, `manage_tasks`), the orchestrator mirrors the active phase tasks into the harness's To-Do list.
   - Mark items complete in the harness tool at the moment of `vine weave`.

---

## 6. Emergent Design Addendum Protocol
If a worker discovers that an assumption in `design.md` is flawed, impossible to implement, or requires an opportunistic local split of a tangled block to keep the active task and its tests materially simpler and safer:
1. **DO NOT silently diverge code from `design.md`**.
2. Draft an addendum document: `docs/addenda/addendum_<topic>.md`:
   - *Problem Statement*: Why the original design cannot work as specified, or which tangled concern warrants an opportunistic local split.
   - *Proposed Deviation*: Exact technical changes and cohesive target module boundary (with updated `--own` globs if needed).
   - *Tradeoff Analysis*: Performance, ergonomics, backwards compatibility, and test isolation.
3. Submit notification to Orchestrator via `rhizo send --to orchestrator --subject "Design Addendum: <topic>"`.
4. Orchestrator reviews the addendum against **Gate A (Anti-Heuristic & Altitude Spec Gate)** (`CRIT-HEURISTIC-SPEC` and `CRIT-WRONG-ALTITUDE`: `CRIT-NARROW-BANDAID` | `CRIT-MONOLITH-ACCRETION` | `CRIT-CONVOLUTED-BLOAT`), ratifies if clean, updates `design.md`, updates `implementation_plan.md`, and replies with approval before implementation resumes.
```

---

## 3. Plan Review & Gate Clearance

Before handing off to [`orchestrate-swarm`](../orchestrate-swarm/SKILL.md):
1. Assert that every task names a concrete persona owner.
2. Assert that tasks are grouped into explicit waves (`--own` / `--shared` for parallel waves, `--depends-on` for serialized dependencies), non-mergeable resources have fencing locks scheduled, and shared-file strands mandate `vine sync` + Key 3 `git diff --cc` reconciliation.
3. Assert that all tasks requiring branch isolation specify `vine new`, `vine submit`, and `vine audit approve`.
4. Assert alignment with any locked Phase 0 [`frame-problem`](../frame-problem/SKILL.md) Problem Frame Packet (including its `Replacement Disposition` bound to each task's **Replacement Purge** checklist item) and [`altitude-check`](../altitude-check/SKILL.md) Checkpoints 1–3 (Gate A cleared with zero `CRIT-NARROW-BANDAID`, `CRIT-MONOLITH-ACCRETION`, or `CRIT-CONVOLUTED-BLOAT` specs, cohesive module placement with disjoint `--own` ownership, and Break-It Verification Targets assigned).
5. Save file to `implementation_plan.md` in the project root.
