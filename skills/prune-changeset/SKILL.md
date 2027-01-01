---
name: prune-changeset
description: "Post-seam changeset minimalism, sibling idiom conformity, hunk necessity, side-effect trimming, test-suite folding, and commit/strand hygiene gate across Gate B pre-submit self-prune, Gate C Key 3 audit, and garden review. Triggers: 'prune changeset', 'prune diff', 'prune-changeset', 'minimal changeset', 'review for simplicity', 'trim bloat', 'following repo standards', 'test bloat', 'CRIT-INVENTED-PATTERN', 'CRIT-UNNECESSARY-HUNK', 'CRIT-SIDE-EFFECT-BLOAT', 'CRIT-TEST-BLOAT', 'CRIT-HYGIENE-DRIFT'."
---

# `prune-changeset`: Changeset Minimalism, Sibling Idiom Conformity & Hygiene Gate

> **Smallest Idiomatic Diff, Zero Invented Patterns, Right-Sized Tests, Clean Strand Hygiene**
> *Once [`altitude-check`](../altitude-check/SKILL.md) confirms the right systemic seam, `prune-changeset` strips everything in the diff that fails sibling idiom equivalence, structural hunk necessity, side-effect discipline, test-suite folding, or staging hygiene.*

---

## 1. Core Purpose & Orthogonality to `altitude-check`

`altitude-check` and `prune-changeset` enforce two orthogonal dimensions of engineering quality:

1. **[`altitude-check`](../altitude-check/SKILL.md) selects the architectural seam and module boundary**:
   - Rejects **too narrow** symptom patches that leave sibling callers or shared state owners broken (`CRIT-NARROW-BANDAID`).
   - Rejects **monolith accretion** that appends a new lifecycle, external integration, or independent subsystem onto an existing multi-concern file when a clean sibling module boundary exists (`CRIT-MONOLITH-ACCRETION`).
   - Rejects **too high** speculative frameworks, plugin registries, 1-caller pass-through wrappers, or generic grab-bag modules (`utils`, `helpers`, `common`, `misc`) built without a clear state or dependency boundary (`CRIT-CONVOLUTED-BLOAT`).
2. **`prune-changeset` minimizes the diff footprint inside that chosen seam**:
   - Enforces **sibling idiom conformity** against existing files on base (`main` or `epic/<slug>`) so implementations never introduce foreign patterns (`CRIT-INVENTED-PATTERN`).
   - Eliminates **unnecessary hunks**, dead exports, and collateral test churn while preserving fixes required by prior audits or sealed contracts (`CRIT-UNNECESSARY-HUNK`).
   - Trims **unnecessary side-effects** such as extra pre-locks, hot-path log spam, and redundant intermediate wrapper structs (`CRIT-SIDE-EFFECT-BLOAT`).
   - **Folds and right-sizes tests** into existing subsystem suites without cartesian permutation bloat (`CRIT-TEST-BLOAT`).
   - Preserves **code, strand, and commit hygiene** through explicit path staging, sibling `git merge-tree --write-tree` checks, and rubric-tag scrubbing (`CRIT-HYGIENE-DRIFT`).

Every limit in `prune-changeset` is structural rather than an arbitrary numeric line cutoff: decisions rely on sibling idiom equivalence, verified live caller reachability, branch coverage with negative controls, and one test module per subsystem.

---

## 2. The 5 Structural Minimalism Lenses

Execute all five lenses with empirical tool evidence (`read_file`, `git diff`, `vine list`, `vine audit inspect`, and test runs) before submitting or approving a changeset:

### Lens 1: Follow Existing Repo & Sibling Idioms Only (`CRIT-INVENTED-PATTERN`)
- **Mandatory Base-Sibling Comparison**: Before writing or auditing a diff, inspect **1–2 existing sibling files** in the same module/directory on base (`main` or `epic/<slug>`) plus Stage 1 `understanding.md` idioms and `garden trellis discover --json` conventions.
- **Strip Foreign Patterns Absent from Siblings**: Reject and replace any mechanism invented in the diff when existing siblings already solve the same class of problem more directly:
  - Custom dynamic compilation/eval or runtime code transformation when siblings import or call typed modules directly.
  - Generic reflection walkers when siblings use explicit field/variant handling or compile-time dispatch.
  - Global prototype or module monkey-patching when siblings pass dependencies explicitly as parameters or hooks.
  - Heavy dump fixtures or self-hash manifest locks when siblings construct inputs with inline test helpers.
  - Single-use factory, adapter, or wrapper classes that merely re-indent callers or rename parameters without enforcing a real lifecycle boundary.
  - Generic grab-bag modules (`utils`, `helpers`, `common`, `misc`) with no clear state or dependency boundary, unless the repository already uses that exact sibling convention (name new modules after the concrete domain or lifecycle they own).
- **Non-Contradiction Boundary with `CRIT-MONOLITH-ACCRETION`**: Extracting a cohesive sibling submodule from a multi-lifecycle file (leaving thin call-site wiring in the existing file) is REQUIRED under [`altitude-check`](../altitude-check/SKILL.md) and must never be misflagged as `CRIT-INVENTED-PATTERN` or `CRIT-CONVOLUTED-BLOAT`.

### Lens 2: The 4-Step Hunk Necessity Check & Audit-Resolution Guard (`CRIT-UNNECESSARY-HUNK`)
Run these four steps in exact order on every production file and diff hunk:

1. **Step 1 — Audit & Contract Resolution Guard (Execute FIRST)**:
   - Before deleting or reverting any helper, guard, validation branch, or negative control, inspect:
     - Prior Key 3 `vine audit` rejections (`vine audit inspect <task_id>` / Redis delivery history).
     - Sealed contract paths (`--seal` / `[contracts].sealed_paths`) and Stage 3.5 `epic/<slug>` contracts.
     - Locked Phase 0 [`frame-problem`](../frame-problem/SKILL.md) Problem Frame Packets attached to the seed (`framing_status = "FRAMED"`, `frame_authority = "INTERACTIVE" | "AUTONOMOUS_DEFAULT"`, `frame_ref` / `frame_packet`).
     - PR or branch review comments (`gh api` when `gh` is configured and a PR exists).
   - **Invariant**: NEVER revert or trim a fix, boundary guard, or negative control added to satisfy a prior audit finding, contract seal, or Problem Frame Packet invariant.
2. **Step 2 — Name the Requirement**:
   - Map every modified production file and hunk to an explicit sown seed, ratified `design.md` contract, Problem Frame Packet invariant, or verified defect fix. Any hunk lacking a traceable requirement is bloat.
3. **Step 3 — Trace Live Callers**:
   - Verify concrete runtime callers reach every added function, flag, branch, and option (`rg -n` / AST call-chain trace). Delete dead exports, unused configuration flags, and speculative options.
4. **Step 4 — Revert Test & Collateral Test Blast Radius**:
   - Mentally (or empirically on a scratch diff) test reverting any suspect hunk: if every stated requirement, sealed contract, and negative control remains green without it, revert that hunk to `0` diff.
   - Treat production edits that force modifications to unrelated existing tests outside this strand's `--own` scope as over-reach requiring simplification at the boundary rather than test-suite patching.

### Lens 3: Zero Pre-Locking, Hot-Path Log Spam & Intermediate State Threading (`CRIT-SIDE-EFFECT-BLOAT`)
- **Zero Extra Pre-Locking**: Remove speculative pre-read locks, extra `rhizo lock` scopes, or redundant row locks placed immediately before already-atomic conditional writes, CAS operations, or single-roundtrip Redis Lua scripts (`EVALSHA`).
- **Silent Hot No-Op Paths**: Remove newly added `info`-level logs, debug telemetry prints, or metric increments on hot no-op paths where sibling handlers stay silent; reserve logging for state transitions, failures, and explicit CLI diagnostics.
- **Reuse Existing Mutation Signals**: Do not thread extra intermediate wrapper structs, status envelopes, or multi-field return tuples through callers when an existing return value, boolean flag, or error type already distinguishes the outcome—unless a verified contract or caller specifically requires distinguishing a new state.

### Lens 4: Risk-Driven Testing & Suite Folding (`CRIT-TEST-BLOAT`)
- **Test Behavioral Risk, Never the Diff (3-Part Rent Test)**:
  1. Ask what realistic, silent bug would ship if this regresses. Skip tests when someone would have to intentionally undo a static string edit or when the compiler already rejects the change.
  2. Assert observable contracts (inputs, outputs, state transitions, wire/schema contracts, error paths, security invariants) rather than phrasing or diff shape.
  3. Zero new tests is the right default for non-behavioral changes (help text, descriptions, comments, docs, formatting, compiler-checked renames).
- **Banned Test Anti-Patterns (Delete on Sight)**:
  - **Prose-policing / tooltip tests**: asserting that help text, descriptions, log wording, error prose, or comments contain or omit specific words (`assert "old_word" not in description`).
  - **Proof-of-edit / change-detector tests**: tests manufactured solely to fail before a patch and pass after when no runtime behavior changed.
  - **Constant-mirroring tests**: duplicating a static list or string in a test and asserting `ACTUAL == EXPECTED_COPY` without exercising the runtime consumer that enforces it.
  - **Mock-call echo tests**: asserting a mock received the exact arguments hardcoded three lines above, with no real state or boundary tested.
- **Review & Audit Discipline**: Never demand tests for non-behavioral edits, and never ask to make a prose-policing test stricter. Reject it as `CRIT-TEST-BLOAT` and delete it.
- **Inspect Existing Suites First**: Check existing `tests/test_*.*` files before creating any new test file.
- **Fold Into Existing Module Suites (1 Test Module Per Subsystem)**: Fold new tests into the existing module test file and its existing `suite` / `describe` harness rather than creating standalone per-task/per-ticket test files or copy-pasting duplicate setup harnesses (respecting `--own` isolation when sibling strands are active; see Lens 5).
- **Separate Pure Unit Tests from Heavy Integration Suites**: Keep fast, pure in-memory unit tests out of heavy DB, Redis, filesystem, or network integration files, and never re-test untouched base functions just to inflate test counts.
- **Eliminate Cartesian Permutation Matrices**: Replace $N \times M$ cartesian loops exercising the same code branch with **1 representative happy path + 1 boundary/no-op path + mandatory negative controls** per distinct behavioral branch or failure mode, asserting complete structural equality (`assert actual == expected`) on runtime/wire contracts rather than partial substring checks.

### Lens 5: Code/Comment Hygiene, Explicit Path Staging & Sibling-Strand `git merge-tree` Guard (`CRIT-HYGIENE-DRIFT`)
- **Strip Internal Ceremony & Rubric Tags**: Remove internal process/rubric/ticket labels (`CRIT-1`, `Pillar 6`, `Gate B`, `Task 3.2`, `Round 2`, `AC#4`, etc.) from source code comments, identifiers, docstrings, and test names; describe the technical behavior and invariant in plain engineering prose. *(Skill specifications and Gate A/B/C prompt generators themselves naturally document these protocol names; this rule governs production code, code comments, identifiers, and test case names.)*
- **Sibling-Strand Collision & `git merge-tree --write-tree` Guard**: When active sibling strands exist (`vine list`), fold new tests into files already owned (`--own`) or modified by this strand rather than appending to the bottom of a shared untouched test file. Before `vine submit`, verify conflict-free mergeability against active sibling strand heads using `git merge-tree --write-tree <sibling_head> HEAD`.
- **Explicit Path Staging Only**: Always stage modified, added, and deleted files explicitly by path (`git add <file1> <file2>` / `git rm <file>`) — **NEVER** run `git add -A`, `git add .`, or `git commit -a` which sweep untracked binaries, scratch artifacts, or stray files into commits.
- **Sync Claim Bundle & PR Metadata**: Verify that every file path, changed symbol, and test count reported in the Deliverable Claim Bundle or PR description matches `git diff --name-only <base>...HEAD` and observed test runner output verbatim.

---

## 3. Mandatory Three Checkpoints Across the Garden Lifecycle

| Checkpoint | Ceremony Phase & Gate | Owner | Mandatory Enforcement & Codes |
| :--- | :--- | :--- | :--- |
| **Checkpoint 1** | **Stage 4.1 Pre-Submit Worker Self-Prune (`Gate B`)** ([`dialectical-pump`](../dialectical-pump/SKILL.md) Step 4.1, `src/garden.nim`, `src/germinate.nim`) | `@implementer` | Executed immediately before `vine submit`: inspect 1–2 base siblings, apply Lenses 1–5 while honoring the Audit-Resolution Guard, check sibling `git merge-tree --write-tree` when sibling strands exist, stage explicitly (`git add <file>`), and disclose in `## 2.6. Altitude Framing & Changeset Minimalism` in the Deliverable Claim Bundle. |
| **Checkpoint 2** | **Stage 4.2 Key 3 Adversarial Audit (`Gate C`)** ([`dialectical-pump`](../dialectical-pump/SKILL.md) Step 4.2 & [`orchestrate-swarm`](../orchestrate-swarm/SKILL.md) SOP 3) | `@auditor` | Executed during `vine audit inspect`: reject (`vine audit reject`) on `CRIT-INVENTED-PATTERN`, `CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`, `CRIT-TEST-BLOAT`, or `CRIT-HYGIENE-DRIFT`, while strictly honoring the **Audit-Resolution Guard** so prior audit fixes and contract controls are never rejected as bloat. |
| **Checkpoint 3** | **`garden review` Wave 1 / Wave 2 `Gate 4` & Standalone Simplification Pass** ([`src/review.nim`](../../src/review.nim)) | Wave 1 Reviewers, `@meta-reviewer`, or Standalone Operator | Wave 1 lenses (`reviewer-systems`, `reviewer-api-purge`, `reviewer-verification`) flag minimalism and risk-driven testing violations (reject prose-policing, proof-of-edit, constant-mirroring, and mock-call echo tests as `CRIT-TEST-BLOAT`; never demand tests for non-behavioral edits); Wave 2 `@meta-reviewer` enforces all 5 Minimalism Lenses inside `Gate 4` (`Minimal-Fix, Zero-API-Creep & prune-changeset Minimalism Check`, honoring the Audit-Resolution Guard). Runnable standalone emitting a `Ranked Simplification Opportunities` table and `Before vs. After` line-count summary. |

---

## 4. Execution Templates & Reporting Formats

### Gate B: Claim Bundle Disclosure (`## 2.6. Altitude Framing & Changeset Minimalism`)
Every `@implementer` Deliverable Claim Bundle combines [`altitude-check`](../altitude-check/SKILL.md) and `prune-changeset` in Section 2.6 before `vine submit`:

```markdown
## 2.6. Altitude Framing & Changeset Minimalism (Gate B / Checkpoints 1 & 3)
- Target Seam & Lifecycle Invariant: <Shared owner / seam chosen, referencing locked Problem Frame Packet>
- Module Cohesion: <Existing single-lifecycle module extended, or cohesive sibling module created with thin call-site wiring; zero monolith accretion (`CRIT-MONOLITH-ACCRETION`) and zero grab-bag modules>
- Sibling Callers Checked (Anti-Bandaid): <Sibling paths / alternate inputs verified or covered by the same invariant>
- Restraint Justification (Anti-Bloat): <Why no speculative wrappers, registries, grab-bag modules, or ungrounded abstractions were added>
- Sibling Idioms & Diff Pruning (prune-changeset):
  - Base Siblings Inspected: <1–2 base files checked for idiomatic parity>
  - Hunks & Side-Effects Pruned (Audit-Resolution Guard honored): <Unnecessary hunks/locks/logs reverted, or 'None needed'; confirm prior audit/contract guards preserved>
  - Test Folding & Rigor: <Existing test suite extended + 1 happy/boundary/negative control per branch; zero per-task test files>
  - Hygiene & Explicit Staging: <Zero ceremony/ticket tags in code/tests; sibling `git merge-tree` status; explicit `git add <paths>` confirmed>
- Shared-File Reconciliation:
  - Overlapping Files: <`shared_overlap_files` or merge-commit files touched, or 'None'>
  - Sibling Upstream Changes Preserved: <Upstream sibling commits/edits preserved across `vine sync` / merge, or 'None'>
  - Zero-Clobber Verification: <`git diff --cc` / test verification confirming zero dropped sibling logic and zero semantic conflicts, or 'None'>
- Replacement Purge: <Deleted legacy files/symbols/fallbacks, or locked `KEEP_TEMP` + sown sunset seed ID / `KEEP_BOTH` disposition, or 'None'>
- Out-of-Scope Defects & Debt Spotted (Required): <Out-of-scope bugs, failing tests, doc drift, multi-lifecycle monoliths, V1/V2 coexistence, or tech debt observed — Lead Orchestrator fixes or sows real items via `garden plant` with `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn), auto-draining `blazing`/`high`/`medium` and north-star seeds wave-by-wave while keeping `sunlight = "low"` debt as `SOWN` backlog unless intersecting an active strand, higher-priority goals are complete, or the operator requests a hygiene sweep; write 'None' only when zero were observed>
```

### Gate C: Key 3 Rejection Criteria (`prune-changeset` Defect Codes)
Key 3 `@auditor` sessions reject (`vine audit reject`) whenever any of the five minimalism defects remain unresolved (after checking the Audit-Resolution Guard first):
- **`CRIT-INVENTED-PATTERN`**: Diff introduces dynamic compilation, reflection walkers, global monkey-patching, dump fixtures, or single-use wrapper or factory classes absent from 1–2 base siblings and Stage 1 `understanding.md`.
- **`CRIT-UNNECESSARY-HUNK`**: Production hunk fails the 4-step necessity check (no mapped requirement, unreachable live caller, reverts cleanly with all controls green, or forces collateral edits to unrelated existing tests outside `--own`).
- **`CRIT-SIDE-EFFECT-BLOAT`**: Adds unnecessary pre-locks before atomic writes/Lua scripts, hot-path `info`/metric spam where siblings stay silent, or redundant intermediate wrapper structs/tuples.
- **`CRIT-TEST-BLOAT`**: Adds non-rent-paying tests (prose-policing / tooltip tests, proof-of-edit / change-detector tests, constant-mirroring tests that never exercise the runtime consumer, or mock-call echo tests), demands tests for non-behavioral edits or tighter prose assertions, adds standalone per-task test files or duplicate harnesses instead of folding into existing `tests/test_*.*`, mixes unit tests into heavy integration files, re-tests untouched base code, or uses cartesian $N \times M$ matrices instead of 1 representative happy + boundary/no-op + negative controls with structural equality.
- **`CRIT-HYGIENE-DRIFT`**: Leaves internal ceremony/rubric/ticket tags (`CRIT-*`, `Pillar 6`, `Gate B`, `Task X.Y`, `Round N`, `AC#`) in source/test identifiers or comments, collides with active sibling strands via unverified shared-file appends, uses bulk staging (`git add -A`) leaking unintended artifacts, or leaves Claim Bundle/PR file paths and test counts out of sync with the diff.

### Checkpoint 3: Standalone & `garden review` Output Format
When invoked standalone (e.g. `prune changeset`, `review for simplicity`) or summarized inside `garden review`, output:

1. **Ranked Simplification Opportunities**:

| Rank | Defect Code | Target (`file:line`) | Structural Finding & Audit-Resolution Guard Check | Concrete Simplification |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `CRIT-...` | `<path>:<line>` | <Base sibling comparison / caller trace / guard verified safe to trim> | <Revert hunk / fold into `tests/test_*.nim` / inline helper> |

2. **Before vs. After Line-Count Summary**:

```markdown
### Before vs. After Changeset Summary
- Files Changed: <before_count> -> <after_count>
- Production Diff (`git diff --stat <base>...HEAD` excl. tests): +<before_add>/-<before_del> -> +<after_add>/-<after_del>
- Test Diff: +<before_test_add>/-<before_test_del> -> +<after_test_add>/-<after_test_del>
- Preserved Audit / Contract Guards: <List of verified fixes/negative controls kept intact>
```

---

## 5. Related Skills

- [`altitude-check`](../altitude-check/SKILL.md): Upstream orthogonal gate choosing the right systemic seam and cohesive module boundary (`CRIT-NARROW-BANDAID`, `CRIT-MONOLITH-ACCRETION`, and `CRIT-CONVOLUTED-BLOAT`).
- [`dialectical-pump`](../dialectical-pump/SKILL.md): Integrates Stage 4.1 (`Gate B` pre-submit self-prune + `## 2.6`) and Stage 4.2 (`Gate C` Key 3 audit + Audit-Resolution Guard).
- [`orchestrate-swarm`](../orchestrate-swarm/SKILL.md): Enforces `prune-changeset` across Gate B Claim Bundles, Gate C Key 3 audits, explicit staging, and `garden review` `Gate 4`.
- [`plan-implementation`](../plan-implementation/SKILL.md): Assigns test-suite folding targets and disjoint `--own` globs to prevent sibling strand collisions.
- [`launch-workers`](../launch-workers/SKILL.md): Instills explicit path staging (`git add <file>`) and Gate B/C minimalism mandates in worker prompts.
- [`garden`](../garden/SKILL.md): Master ceremony entrypoint registering `prune-changeset` across the lifecycle and Post-Compaction Restoration.
