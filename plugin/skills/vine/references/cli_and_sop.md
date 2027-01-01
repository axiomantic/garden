## 2. CLI Reference & Lifecycle

| Command | Description | Example |
| :--- | :--- | :--- |
| `vine new <task_id>` | Creates an isolated Rift strand outside canonical root. Supports `--parent <branch>` (auto-creates missing `epic/*` from `primary_branch`), `--own <paths>`, `--shared <paths>`, `--seal <paths>`, and `--build-command <cmd>` (rejects undeclared overlapping sibling write-sets on the same `--parent` while allowing declared `shared_paths` overlaps). | `vine new task-101 --parent epic/auth --own "src/auth/*" --shared "src/registry.nim" --seal "src/contracts/*"` |
| `vine new <task_id> --worktree` | Creates a strand using Git worktree fallback. | `vine new task-101 --worktree` |
| `vine status [<task_id>] [--json]` | Inspects commits ahead/behind, metadata filtering, `orig_base_commit`, `owned_paths`, `shared_paths`, `sealed_paths`, `build_command`, and lifecycle state. | `vine status --json` |
| `vine collisions [--json]` | Forecasts file footprint overlaps across active strands before merge, split into undeclared `collisions` and declared `shared_overlaps`. | `vine collisions --json` |
| `vine gate [--skeleton] [--shared <paths>] [--json] [-- <cmd...>]` | Evaluates Keys 1 & 2 (mechanical merge-tree, live test suite, changelog, `--seal` tamper/stale checks, and `--own` / `--shared` ownership & sibling overlap enforcement). Supports `--skeleton` (**Two-Phase Red-Before-Green**: Phase 1 `--build-command` compile exit `0`, Phase 2 red tests with `UNIMPLEMENTED_CONTRACT` + 0 passing/skipped cases, auto-sealing contracts in Redis) and `--amend-contract` (allows intentional sealed contract edits, mutually exclusive with `--skeleton`, and surfaces `[CONTRACT AMENDMENT]` in `vine audit inspect`). | `vine gate --skeleton --build-command "nim c src/app.nim" --json` |
| `vine submit [task_id\|path] [--author <agent_id>] [--commit <msg>] [--parent <ref>] [--own <paths>] [--shared <paths>] [--seal <paths>] [--build-command <cmd>] [--skeleton] [--test-command <cmd>] [--timeout <sec>] [--allow-no-changelog] [--listen] [--json]` | Worker command: evaluates Keys 1 & 2 (plus Two-Phase `--skeleton` / `--seal` / `--own` / `--shared` checks), auto-commits dirty working tree if requested, transitions strand to `READY_FOR_AUDIT`, dispatches `STRAND_SUBMITTED` in Rhizo, and optionally enters foreground listener. `--author` requires a unique agent ID (e.g. `rhizo-sequoia` from `rhizo name`), NEVER a role title unless `--allow-role-id` is set. See full flag reference below. | `vine submit task-101 --author rhizo-sequoia --commit "feat: implement api" --allow-no-changelog --timeout 120 --listen` |
| `vine audit inspect [task_id\|path] [--parent <ref>] [--dir <path>] [--json]` | Independent Auditor command: prints full live diff (`<parentBranch>...HEAD`), `owned_paths`/`sealed_paths` telemetry, Merge & Shared-File Forensics (`orig_base_commit`, `upstream_commits_since_fork`, `shared_overlap_files`, `merge_commits` with `git diff --cc` conflict resolutions, also rendered in `audit-round-<N>.md` / `audit-latest.md`), and the Key 3 Six-Pillar & Anti-Heuristic Audit Rubric (`pillars_count: 6`, `audit_rubric`) into auditor context and stamps `inspected_tree_sha` in Redis (mandatory before `approve`). | `vine audit inspect <task_id>` |
| `vine audit status [task_id\|path] [--dir <path>] [--json]` | Queries current audit state, author, auditor, and rejection reasons. | `vine audit status <task_id> --json` |
| `vine audit approve [task_id\|path] --auditor <agent_id> --ticket <hex> --evidence <text>` | Independent Auditor command: verifies Six Pillars (including Pillar 6 Anti-Heuristic overriding Literal Fidelity), Keys 1 & 2, prior diff inspection (`inspected_tree_sha == merge_tree_sha`), delivery ticket, and substantive verification evidence citing changed files (>= 20 chars; `--force` is banned on `approve`), stamps cryptographic `audit_token`, and marks `AUDIT_RATIFIED`. `--weave` is prohibited (exit code 2; Auditor Merge-Clerk Decoupling — Lead Orchestrator executes `vine weave`). | `vine audit approve <task_id> --auditor rhizo-kestrel --ticket <hex> --evidence "Verified src/foo.nim:bar and tests/test_foo.nim"` |
| `vine audit reject [task_id\|path] --auditor <agent_id> --reason <text> [--ticket <hex>] [--findings <file>]` | Independent Auditor command: marks strand `AUDIT_REJECTED` and records defects for worker remediation (`--force` / `-f` allowed on `reject` only). | `vine audit reject <task_id> --auditor rhizo-kestrel --ticket <hex> --reason "Missing consumer wire"` |
| `vine audit set-ticket <task_id\|path> <ticket_hex> [--auditor <agent_id>]` | Stores SHA-256 hash of a delivery ticket in Redis strand metadata (`audit_ticket_hash` and optional `audit_ticket_hash:<auditor>`). | `vine audit set-ticket <task_id> <16-hex> --auditor rhizo-kestrel` |
| `vine weave [--base <ref>] [--allow-unaudited]` | Fast-forwards ratified strand into `--base` (in-place `git fetch . <branch>:<base>` when `base` is an un-checked-out `epic/*`, leaving trunk on `main`) and prunes child workspace. Weaving `epic/*` into `main`/`master` enforces the **Epic-to-Main Integration Gate** (exit `13`). | `vine weave` |
| `vine changelog [entry]` | Appends entry to changelog under `## [Unreleased]`, or queues idempotently in Redis on `epic/*` child strands without touching `CHANGELOG.md`. Supports `--ensure-unreleased`, `--section <sec>`, `--epic <branch>`, `--local`, `--list`, `--assemble`, `--check`, and `--json`. | `vine changelog "Add feature"` |
| `vine list` | Displays active strands, branch mappings, and manifests. | `vine list` |
| `vine sync [--parent <ref>] [--rebase]` | Re-synchronizes diverged parent/epic changes into active strand (merge by default, surfacing `conflicted_files` and next steps on conflict) and calls `sync_base` in Redis to refresh `base_commit` / `intended_merge_base` and clear stale Key 2/Key 3 fields (clearing `ExitGateStaleContract` and `ExitGateBaseDiverged`). | `vine sync` |
| `vine own <task_id>` | Inspects or atomically updates a strand's `owned_paths` (`--add`, `--remove`, `--set`, `--repo`, `--json`). Enforces active sibling disjointness on the same repo and `parent_branch` (exit `9`) and clears stale `gate_token`, `audit_token`, and `inspected_tree_sha`, resetting state to `PROVISIONED`. | `vine own task-101 --add "src/auth/helpers.nim"` |
| `vine prune [task_id]` | Garbage collects stale/merged/abandoned strands, or targets a single strand by `<task_id>` / `--task <id>` (alias `drop`) regardless of status or age while leaving siblings untouched. Blocks remote-host strands unless `--all-machines` is set. | `vine prune task-101 --apply` |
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
  - `--shared <paths>`: Segment-aware relative path/glob patterns (comma-separated or repeatable) declaring shared files that concurrent sibling strands may modify (merged with strand manifest `shared_paths` and `[ownership].shared_paths`; passes Key 2 and records `shared_overlap_files` when both sides or repo config declare the path shared, while sealed-path protection still takes precedence unless `--amend-contract` is passed).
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
  - `--amend-contract`: Allows intentional modifications to files matching `--seal` / `[contracts].sealed_paths` or epic `sealed_hashes` on a passing suite (mutually exclusive with `--skeleton`). Records `contract_amended` and `amended_sealed_paths`, surfaces a `[CONTRACT AMENDMENT]` callout in `vine audit inspect` and audit reports, and refreshes `epic/*` `sealed_hashes` on `vine weave` so sibling strands detect `ExitGateStaleContract` until they run `vine sync`. Keeps Two-Point Diff active (pass `--allow-test-only` explicitly for test-only contract updates).
  - `--no-notify`: Silence `STRAND_SUBMITTED` Redis/Rhizo notifications.
  - `--json`: Output submission result as JSON.

- **`vine audit` Flags (`approve|ratify|reject|inspect|status` and `set-ticket`)**:
  - `vine audit <approve|ratify|reject|inspect|status> [task_id|path]` and `vine audit set-ticket <task_id|path> <ticket_hex> [--auditor <agent_id>]`
  - `--task <id>` (aliases `--task-id`, `--strand`): Target task/strand ID.
  - `--auditor <agent_id>` (aliases `--agent`, `--agent-id`, `--id`): Unique auditor agent ID (e.g. `rhizo-kestrel` from `rhizo name`; never a role title unless `--allow-role-id`).
  - `--ticket <hex>` (alias `--token`): Delivery ticket hex from `rhizo listen` / `rhizo drain` (`STRAND_SUBMITTED` delivery; strictly required on `approve`).
  - `--evidence <text>` / `--notes <text>`: Substantive verification evidence citing changed files and symbols (>= 20 chars combined; strictly required on `approve`). `--notes` is a standalone fallback when `--evidence` is omitted and is appended (`\nNotes: ...`) when both are supplied.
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
- On `epic/*` child strands (or with `--epic <epic_branch>`), `vine changelog` queues the entry idempotently in Redis by `task_id` without editing `CHANGELOG.md` on disk (pass `--local` to force an on-disk edit), satisfying Key 2 with `changelog_queued: true`.
- Before weaving `epic/*` into `main`, inspect with `vine changelog --list --epic <epic_branch>` and assemble with `vine changelog --assemble --epic <epic_branch>` (which writes entries grouped by section under `## [Unreleased]` and clears the Redis queue), then commit `CHANGELOG.md`.
- Or ensure the section is scaffolded with `vine changelog --ensure-unreleased`.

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
> Both `garden plant` and `rhizo task create` write `.garden/seeds/<id>.toml` (with `framing_status = "UNFRAMED"`) without auto-editing `ROADMAP.md`; run `garden roadmap --write` or `garden roadmap --sync` explicitly to update `ROADMAP.md`. Commit any tracked seed files (and any updated `ROADMAP.md`) on canonical trunk `main` **before** running `vine new` or `vine weave` to avoid dirty-trunk surprises or merge conflicts when weaving (and never delegate `ROADMAP.md` updates to `@auditor`).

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
   - **Pillar 4 (Aggressive Replacement Purge — `CRIT-UNPURGED-LEGACY`)**: All obsolete code, shims, and fallbacks deleted in the same strand. Key 3 `@auditor` MUST reject (`vine audit reject --defect CRIT-UNPURGED-LEGACY ...`) whenever any `DELETE`-disposition legacy path, dual-write shim, or fallback remains in the diff or untouched in base files.
   - **Pillar 5 (Structural Assertion Rigor)**: Full object equality (`assert actual == expected`) and negative controls strictly for tests guarding real runtime behavior or wire/schema/security contracts. Never demand tests for non-behavioral edits or ask to tighten prose-policing tests; reject prose-policing, proof-of-edit, constant-mirroring, and mock-call echo tests as `CRIT-TEST-BLOAT`.
   - **Pillar 6 (Anti-Heuristic & Non-Arbitrary Decision Logic — Overrides Pillar 3)**: Reject (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`) any diff relying on arbitrary "sufficiency" concepts or magic count/score/hop thresholds (`count >= N`, `score > X`, `hasSufficient...`), word/substring/prefix matching (`contains`, `startsWith`, static keyword lists) to classify intent or decide control flow where structural AST/type/schema/state-machine/model evaluation belongs, hardcoded canned templates, or static word-blacklist pseudo-gates.
3. If any defect of any severity (`CRIT`, `HIGH`, `MED`, or `LOW` — including unused imports, lock bugs, edge cases, or stale comments) is found inside the strand's diff:
   ```bash
   vine audit reject <task_id> --reason "Defect description" --auditor <auditor_agent_id> [--ticket <hex>] [--defect <tag>] [--findings|--report-file <file>]
   ```
   Worker remediates findings inside the strand through the **Delta Re-Pump Loop** and re-submits with `vine submit` (which clears inspection state).
4. If 0 open defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`; reserve `INFO` strictly for factual observations requiring zero code change) remain inside the strand's diff, include an **`Out-of-Scope Defects & Debt Spotted`** section (listing every real out-of-scope bug, failing test, doc drift, monolith, V1/V2 coexistence, or tech debt observed, or `None`) in the Auditor Report for the Lead Orchestrator to fix or sow via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never sowing pure `INFO`/cosmetic churn). Auto-frame (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode) and immediately auto-drain `blazing`, `high`, `medium`, and north-star-relevant follow-up seeds wave-by-wave (pausing only for genuinely irreversible/destructive changes, unclear product direction, or explicit operator check-ins); keep `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog and do NOT auto-drain it ahead of higher-priority capability or north-star goals unless it directly intersects a file or subsystem touched in an active strand, all higher-priority north-star goals and optimizations are complete, or the operator explicitly asks for a hygiene sweep:
   ```bash
   vine audit approve <task_id> --auditor <auditor_agent_id> --ticket <hex> --evidence "Verified <file>:<symbol> and test <test_file>" [--findings|--report-file <file>]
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
- **Seed Framing Preservation on Weave**: When auto-harvesting a matching `.garden/seeds/<id>.toml`, `vine weave` updates only top-level `status = "WOVEN"` and `updated_at`, preserving first-class framing fields (`framing_status` = `UNFRAMED` | `FRAMED` | `BYPASSED`, `frame_authority`, `frame_ref`, and single-line escaped `frame_packet`) byte-for-byte.
- **In-Place Epic Weaving**: When `--base` (e.g., `epic/<slug>`) is not checked out in canonical trunk, `vine weave` verifies ancestry and updates `refs/heads/<base>` via `git fetch . <branch>:<base>` without disrupting `main`. Weaving with a custom `--test-command` or into `epic/*` sets `needs_full_gate = "1"` on the epic.
- **Epic-to-Main Integration Gate (`ExitGateEpicIntegration = 13`)**: Weaving `epic/*` into `main`, `master`, or configured `primary_branch` requires all child strands on that epic to be `WOVEN`, requires the epic's Redis changelog queue to be empty (returning `pending_changelog_entries` and remediation if un-assembled entries remain), forbids configured `contract_primitives` (`UNIMPLEMENTED_CONTRACT` plus `[contracts].contract_primitives`), ignores scoped `--test-command`/`--allow-no-tests` overrides, and runs the full test suite from the materialized `evalDir` `vine.toml` `[verification].test_command` (or `detectTestCommand`) before fast-forwarding trunk and clearing `needs_full_gate`.
- **Post-Push CI Verification Timer (Loose Guideline)**: After weaving and pushing (`git push`) to a remote repository where CI is triggered, if your coding harness supports timers/scheduling (e.g. `schedule`), set a periodic timer to check CI status (`gh run list --limit 3`) — defaulting to every **5 minutes** (`DurationSeconds=300` or `CronExpression="*/5 * * * *"`) for a maximum of **12 checks (1 hour total, `MaxIterations=12`)**, cancelling early once CI finishes (pass or fail).

---

## 4. Configuration, Contract Gates & Exit Codes

See [`docs/configuration.md`](docs/configuration.md) for full details on:
- **Environment Variables**: `VINE_WORKSPACES_DIR` (base strand directory), `VINE_PROJECTS_DIR`, `VINE_CONFIG`, `VINE_PRIMARY_BRANCH`, `VINE_TEST_COMMAND`, `VINE_BUILD_COMMAND`, and `VINE_VENV_POLICY`.
- **Timeouts**: Key 2 test timeout defaults to 180 seconds. Set it with `--timeout/-t <sec>` on `vine gate`, `vine submit`, and `vine weave` (standard and epic-to-trunk weaves), `VINE_GATE_TIMEOUT` (checked first), `VINE_TEST_TIMEOUT` (fallback), or `timeout` under `[verification]` in `vine.toml`. Environment variables override `vine.toml`.
- **`[cache]` in `vine.toml`**: `enabled` (default `true`), `ccache` (`auto`|`off`, default `auto`), `prefix_map` (`debug`|`file`|`off`, default `debug`), `sccache` (`auto`|`off`, default `auto`), `go_trimpath` (default `true`). Environment overrides: `VINE_CACHE_ENABLED`, `VINE_CACHE_DISABLE`, `VINE_CACHE_CCACHE`, `VINE_CACHE_PREFIX_MAP`, `VINE_CACHE_SCCACHE`, `VINE_CACHE_GO_TRIMPATH`, and `VINE_CACHE_SHIM_DIR` (shim directory, default `$XDG_CACHE_HOME/vine/ccache-shims` or `~/.cache/vine/ccache-shims`). See [`docs/cache_normalization.md`](docs/cache_normalization.md).
- **`vine.toml`**: Customizing `primary_branch`, `venv_policy` (`prompt`, `auto_yes`, `auto_no`), `vendor_dirs`, semantic `test_command`, `[contracts]` (`build_command`, `contract_primitives`, `sealed_paths`), and `[ownership]` (`shared_paths = [...]`, `<strand-or-role> = ["path/pattern/*", ...]`).
- **Contract & Epic Gate Exit Codes**:
  - `8` (`ExitGateContractTampered`): Child strand edited/renamed/deleted a sealed file without `--amend-contract`.
  - `9` (`ExitGateOwnershipViolation`): Child strand modified/renamed/escaped a path outside its `--own` / `--shared` / `[ownership]` write-set (changelogs exempted), attempted to widen pre-registered ownership on `gate`/`submit`, or had an undeclared overlap with an active sibling strand.
  - `10` (`ExitGateStaleContract`): Upstream parent epic contract seal changed since strand creation; run `vine sync` to refresh `intended_merge_base`.
  - `11` (`ExitGateBaseDiverged`): Parent/base branch moved ahead (`commits_behind > 0`); checked before Key 2 on `vine gate`/`vine submit` and before `audit_token` verification on `vine weave`. Run `vine sync` (or manual `git merge <base>`, which auto-heals Redis `base_commit` on the next gate), resolve any conflicts, re-run `vine submit` for a fresh full Key 2 run, and obtain a fresh Key 3 audit.
  - `12` (`ExitGateRedMirage`): Two-Phase `--skeleton` failed Phase 1 compile, compiled/passed vacuously (`exit 0`), omitted `contract_primitives` markers, matched zero `--seal` targets, had fewer marker hits than failed cases, or contained passing (`[OK]`/`PASSED`/TAP `ok `) or skipped (`SKIPPED`) cases.
  - `13` (`ExitGateEpicIntegration`): Epic-to-Main integration gate failed (unwoven child strands, un-assembled Redis changelog entries, remaining `UNIMPLEMENTED_CONTRACT`, or full test suite failure).
- **Redis Strand & Epic Manifest**: Tracks strand lifecycle (`PROVISIONED`, `IN_PROGRESS`, `GATE_EVALUATING`, `CONFLICTED`, `GATE_FAILED`, `GATE_PASSED`, `WOVEN`), `orig_base_commit`, `owned_paths`, `shared_paths`, `sealed_paths`, `build_command`, `custom_test_used`, `intended_merge_base`, epic seals at `<prefix>epic:<project>:<epic>`, and epic changelog queues at `<prefix>epic:<project>:<epic>:changelog`.

