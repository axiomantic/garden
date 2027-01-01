# Dialectical Pump: Stage 4 Deliverable Claim Bundle & Six-Pillar Audit Rubric

> Reference companion to [`../SKILL.md`](../SKILL.md). Contains the complete verbatim Stage 4 Deliverable Claim Bundle template, Pre-Submit Worker Self-Prune Checklist (`prune-changeset` Checkpoint 1), Six-Pillar Forensic Code Audit checklists (Pillars 0–6), Contract Immutability invariant, Delta Re-Pump Loop, and Gate Clearance commands.

## Stage 4: Pre-Weave Adversarial Code Audit Pump (The Third Key Gate)

Before any strand is woven into canonical trunk (`vine weave`), it must pass the **Adversarial Code Audit Pump**. Passing Key 1 (mechanical merge-tree) and Key 2 (semantic test runner) is necessary but insufficient: tests may be green mirages, and code may be disconnected shelfware or heuristic hand-waves.

<CRITICAL>
The Presumption-of-Guilt Invariant:
The Adversarial Auditor approaches every deliverable with the active operational presumption that the code IS disconnected shelfware, IS a half-baked heuristic hand-wave, DOES contain hollow mocks, DOES rely on loose partial assertions, and FAILS true fidelity until mathematically and empirically disproven through tool execution.
</CRITICAL>

### Step 4.1: Assembling the Thesis (The Deliverable Claim Bundle)

The Thesis in a code review is neither a raw dump of files nor vague conversational prose. The implementer must formulate a structured **Deliverable Claim Bundle**:

```markdown
# DELIVERABLE CLAIM BUNDLE (Thesis)
- Task ID: <task-id>
- Strand Path: <strand-path>
- Base Commit: origin/main (<sha>)

## 1. Contract & Deliverables
- Target Deliverables: List of files created/modified
- Operator Directive: Exact prompt requirements & references

## 2. Closed-Circuit Two-Point Diff
- Provider: Primary new logic / capability modules
- Consumer Call-Sites: Live production callers (CLI parser, HTTP router, UI canvas, event loop)
- Replacement Purge: Explicit list of obsolete files, functions, or fallbacks deleted in this diff

## 2.5. Decision & Transition Mechanisms (Anti-Heuristic Disclosure — Gate B)
- Conditional Branches / Classifiers / Stopping Conditions: Every new branch, classifier, state transition, or loop exit added in this strand
- Structural / Invariant Mechanism: Exact AST/type/schema/state-machine/model evaluation backing each decision (confirming zero arbitrary "sufficiency" cutoffs, magic count thresholds, word/substring control-flow matching, canned templates, or static word-blacklist pseudo-gates)

## 2.6. Altitude Framing & Changeset Minimalism (Gate B / Checkpoints 1 & 3)
- Target Seam & Lifecycle Invariant: Shared owner / invariant chosen (referencing any locked `frame-problem` Problem Frame Packet)
- Module Cohesion: Existing single-lifecycle module extended, or cohesive sibling module created with thin call-site wiring (avoiding `CRIT-MONOLITH-ACCRETION` and generic grab-bag modules)
- Sibling Callers Checked (Anti-Bandaid): Alternate callers or inputs verified against `CRIT-NARROW-BANDAID`
- Restraint Justification (Anti-Bloat): Why no speculative wrappers, registries, grab-bag modules, or ungrounded abstractions were added (`CRIT-CONVOLUTED-BLOAT`)
- Sibling Idioms & Diff Pruning (`prune-changeset`):
  - Base Siblings Inspected: 1–2 existing sibling files on `main` / `epic/<slug>` checked for idiomatic parity (`CRIT-INVENTED-PATTERN`)
  - Hunks & Side-Effects Pruned (Audit-Resolution Guard honored): Unnecessary hunks, extra pre-locks, hot-path log spam, and unneeded intermediate state trimmed while keeping all prior audit/contract/Problem Frame guards intact (`CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`)
  - Test Folding & Rigor: New tests folded into existing `tests/test_*.*` suite (`--own` safe; 1 representative happy + boundary/no-op + negative controls per branch; zero per-task test files; `CRIT-TEST-BLOAT`)
  - Hygiene & Explicit Staging: Internal ceremony/rubric/ticket tags stripped from code/tests; `git merge-tree --write-tree` clean against active sibling strands; files staged explicitly via `git add <file>` (never `git add -A`; `CRIT-HYGIENE-DRIFT`)
- Replacement Purge: Deleted legacy files/symbols/fallbacks, or locked `KEEP_TEMP` + sown sunset seed ID / `KEEP_BOTH` disposition (or `None`)
- Out-of-Scope Defects & Debt Spotted (Required): Out-of-scope bugs, failing tests, doc drift, multi-lifecycle monoliths, V1/V2 coexistence, or tech debt observed — Lead Orchestrator fixes or sows real items via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn), auto-draining `blazing`/`high`/`medium` and north-star seeds wave-by-wave while keeping `sunlight = "low"` debt as `SOWN` backlog unless intersecting an active strand, higher-priority goals are complete, or the operator requests a hygiene sweep (write `None` only when zero were observed)

## 3. Test Evidence & Assertion Rigor
- Test Suite Executed: Exact command and execution time
- Assertion Style: Complete structural equality (`assert actual == expected`) or tripwire snapshots
- Negative Controls: List of tests asserting failure under invalid/adversarial inputs
- Break-It Verification: Result of running any Phase 0 `frame-problem` Break-It Test Recipe against the live entry point

## 4. Changelog & Release Discipline
- Changelog Target: Path to changelog (`CHANGELOG.md`) or explicitly marked bypass (`--allow-no-changelog`)
- Unreleased Entry: Exact entry recorded under `## [Unreleased]` via `vine changelog`
```

#### Pre-Submit Worker Self-Prune Checklist (`prune-changeset` Checkpoint 1 — Before `vine submit`)
1. **Inspect 1–2 Base Siblings**: Confirm diff uses existing repo/Stage 1 `understanding.md` idioms only (no invented dynamic compilation, reflection walkers, global monkey-patching, dump fixtures, or wrapper classes).
2. **Run 4-Step Hunk Necessity Check (Audit-Resolution Guard FIRST)**: Inspect prior `vine audit` rejections, `--seal` paths, locked `frame-problem` packets, and PR comments (`gh api`) before trimming anything; revert unnecessary hunks to `0` diff and eliminate collateral edits to unrelated existing tests outside `--own`.
3. **Strip Side-Effect Bloat**: Remove extra pre-locks before atomic writes/Lua scripts, hot-path no-op `info`/metric logs, and redundant intermediate wrapper structs/tuples.
4. **Fold & Right-Size Tests**: Fold into existing `tests/test_*.*` suites (respecting `--own` isolation) with 1 happy path + boundary/no-op + negative controls asserting structural equality (`assert actual == expected`); remove cartesian $N \times M$ duplicates and per-task test files.
5. **Scrub Ceremony Tags, Check Sibling Merge-Tree & Stage Explicitly**: Strip `CRIT-*`, `Pillar 6`, `Gate B`, `Task X.Y`, `Round N`, `AC#` from code/test names and comments; run `git merge-tree --write-tree` against active sibling strands (`vine list`); stage files explicitly by path (`git add <file1> <file2>`, NEVER `git add -A`); ensure Claim Bundle paths and test counts match `git diff`.

### Step 4.2: The Six-Pillar Forensic Code Audit (Antithesis)

The Auditor executes the following checks against the Claim Bundle and the strand diff (`git diff origin/main...HEAD`, inspected via `vine audit inspect` which emits the Six-Pillar rubric):

#### Pillar 0: Changelog Gate & Release Discipline
- [ ] **Changelog Updated**: If the project contains a changelog (`CHANGELOG.md`, `changelog.md`, etc.), verify that the strand diff modifies it under `## [Unreleased]`.
- [ ] **No Unreleased Section Missing**: Verify that `## [Unreleased]` exists (scaffolded via `vine changelog --ensure-unreleased` if needed).
- [ ] **Exit Code 5 Clearance**: Confirm `vine gate` passed without `GATE_CHANGELOG_VIOLATION` (or `--allow-no-changelog` was explicitly justified).

#### Pillar 1: Disconnected Shelfware & Closed-Circuit Consumer Audit
- [ ] **Live Consumer Call-Site Verification**: Does the new capability plug directly into the production entrypoint, router, CLI dispatcher, or UI?
- [ ] **Import Audit**: Is the provider module imported and exercised outside of its own unit test files?
- [ ] **Hermetic Shelfware Rejection**: Code tested only by its own unit tests is rejected back to the worker as incomplete shelfware (unless explicitly contracted as `[STAGED - NOT WIRED]` in `implementation_plan.md`).

#### Pillar 2: Holistic Integration & Zero Silent Mock Fallbacks
- [ ] **Anti-Stub & Anti-Toy Check**: Does the implementation handle real application state, real network/file I/O, and real concurrent events?
- [ ] **No Hollow Mocks in Production**: Reject artificial `sleep()` calls, hardcoded success responses, or fake test doubles in production paths.
- [ ] **Absolute Ban on Silent Mock Fallbacks (`BLOCKER: MISSING_DEPENDENCY`)**: Strictly prohibit inventing silent mock fallbacks (e.g. `lesMockFallback`, synthetic mock questionnaires, or dummy stub responses) when an external dependency, hardware target, API key, or neural model is unavailable. If a dependency cannot be satisfied, the worker MUST immediately halt execution and emit a formal blocker (`BLOCKER: MISSING_DEPENDENCY`). Sweeping missing dependencies under the rug with silent fake mocks is grounds for immediate audit rejection (`CRIT-MOCK-FALLBACK`).
- [ ] **Autonomous Intensive Audit Mandate**: Intensive Six-Pillar audits are Standard Operating Procedure (SOP) and pre-authorized. Auditors must execute without requesting operator confirmation or input.
- [ ] **Brittle String-Split Hacks**: Reject naive string splits (`str.split(" ")[0]`) pretending to parse structured protocols or payloads; compliant lexers/parsers must be used.
- [ ] **Swallowed Exceptions**: Reject empty `except: pass` or `catch: discard` blocks that sweep real error conditions under the rug.

#### Pillar 3: Literal Fidelity & Reference Parity Mandate (Subordinate to Pillar 6)
<CRITICAL>
Literal Fidelity & True-Fidelity Mandate (Subordinate to Pillar 6):
When a deliverable is recreating, porting, reverse-engineering, duplicating functionality from an existing reference, or executing an operator directive where fidelity is expected:
1. Anti-Approximation Rule: "Approximate", "looks right", "heuristic shortcut", "gist-level", or "good enough for happy paths" implementations are STRICTLY REJECTED.
2. Literal Specification Adherence: The implementation must be literally and precisely the thing that was asked for—EXCEPT where the task prompt, spec, or addendum itself prescribed a heuristic hand-wave, in which case Pillar 6 (Anti-Heuristic) strictly overrides Literal Fidelity (`CRIT-HEURISTIC-SPEC`).
3. Zero Corner-Cutting: Tedious, difficult, or complex cases cannot be hand-waved away or substituted with shallow shortcuts.
4. Empirical Parity Testing: Wherever a reference implementation or specification exists, the audit requires characterization tests, golden file outputs, or structural round-trip comparisons proving exact functional parity.
</CRITICAL>

#### Pillar 4: Aggressive Replacement Purge (`CRIT-UNPURGED-LEGACY` — Zero Dead-Code Carcasses)
- [ ] **Zero Vestigial Fallbacks**: Key 3 `@auditor` MUST reject (`vine audit reject --defect CRIT-UNPURGED-LEGACY ...`) whenever any `DELETE`-disposition legacy path, dual-write shim, or fallback remains in the diff or untouched in base files.
- [ ] **No Zombie Shims**: Commented-out legacy code, dead helper functions, or deprecated fallback branches are strictly prohibited unless explicitly locked as `KEEP_TEMP` (with a sown sunset seed ID) or `KEEP_BOTH` in the Phase 0 Problem Frame Packet and disclosed under `Replacement Purge` in Claim Bundle `## 2.6`.

#### Pillar 5: Green Mirage Elimination & Structural Assertion Rigor
<CRITICAL>
Assertion Rigor & Risk-Driven Testing Mandate:
1. Scope (Every Test Must Pay Rent): Structural assertion rigor applies strictly to tests guarding real runtime behavior or wire/schema/security contracts. Zero new tests is the right default for non-behavioral edits (help text, descriptions, comments, docs, formatting, compiler-checked renames).
2. Complete Object Equality: On behavioral and contract tests, partial or loose assertions are forbidden:
   - ❌ FORBIDDEN: `assert "foo" in response`
   - ❌ FORBIDDEN: `assert len(result) > 0`
   - ❌ FORBIDDEN: `assert obj.status == "ok"` (ignoring payload fields)
   - ✅ MANDATED: `assert actual == expected` comparing the complete expected parent object, schema, or full deterministic string.
3. Structural Snapshotting: Prefer Nim's `tripwire` library or Python's `pytest-tripwire` to assert complete structural integrity without brittle manual mocks.
4. Mandatory Negative Controls: Tests for runtime behavior must explicitly assert that invalid inputs, expired leases, missing files, or corrupted data fail deterministically with expected error codes.
5. Zero Happy-Path-Only Testing: Boundary values (empty, 0, 1, max, unicode, timeout, disconnection) must be explicitly exercised on runtime paths.
6. Audit Discipline: Never demand tests for non-behavioral edits, and never ask to tighten a prose-policing test. Reject prose-policing / tooltip tests, proof-of-edit / change-detector tests, constant-mirroring tests, and mock-call echo tests as `CRIT-TEST-BLOAT` and delete them.
</CRITICAL>

#### Pillar 6: Anti-Heuristic, Non-Arbitrary Decision Logic, Altitude Framing & Changeset Minimalism (Gate C — Overrides Pillar 3 Literal Fidelity)
<CRITICAL>
Anti-Heuristic, Altitude Framing & Changeset Minimalism Quality Gate (Pillar 6 Overrides Pillar 3 Literal Fidelity):
1. **Anti-Heuristic Gate**: Reject (`CRIT-HEURISTIC-HANDWAVE` for unrequested heuristics; `CRIT-HEURISTIC-SPEC` when a task prompt, design spec, or addendum itself prescribed a heuristic) any strand diff that relies on:
   - **Arbitrary "Sufficiency" Concepts & Magic Thresholds**: Magic count, score, or hop cutoffs (`count >= N`, `score > X`, `hasSufficient...`) used as a proxy for structural or semantic completeness.
   - **Word / Substring / Prefix Matching as Control-Flow Decision Logic**: Using `contains`, `startsWith`, regex keyword bags, or static keyword lists to classify intent, infer state, or route execution where structural AST/type/schema/state-machine/model evaluation belongs.
   - **Hardcoded Canned Templates or Domain/Benchmark Spoofing**: Emitting static canned templates or domain-specific bypass branches instead of genuine data-driven synthesis.
   - **Static Word-Blacklist Pseudo-Gates**: Hardcoded keyword blacklists masquerading as semantic quality verification.
2. **Altitude Framing & Module Cohesion Check ([`altitude-check`](../../altitude-check/SKILL.md) Checkpoint 3)**: Actively inspect both code-level and design-level diffs against `CRIT-WRONG-ALTITUDE`, verifying Gate B `Altitude Framing` and `Module Cohesion` disclosures and any Phase 0 [`frame-problem`](../../frame-problem/SKILL.md) Break-It Test Recipe:
   - **`CRIT-NARROW-BANDAID`**: Reject tunnel-vision symptom patches at one call-site/flag when sibling callers or a shared lifecycle invariant remain broken.
   - **`CRIT-MONOLITH-ACCRETION`**: Reject appending a new lifecycle, external integration, or independent subsystem onto an existing multi-concern file when a clean sibling module boundary exists.
   - **`CRIT-CONVOLUTED-BLOAT`**: Reject speculative premature abstractions, registries, 1-caller pass-through wrappers, empty adapters, or generic grab-bag modules (`utils`, `helpers`, `common`, `misc`) without an existing repo convention. Extracting a cohesive sibling submodule from a multi-lifecycle file is REQUIRED and must never be rejected as `CRIT-CONVOLUTED-BLOAT`.
3. **Changeset Minimalism Check ([`prune-changeset`](../../prune-changeset/SKILL.md) Checkpoint 2 — With Audit-Resolution Guard)**: Compare the diff against 1–2 existing sibling files on base (`main` / `epic/<slug>`) and verify Gate B `Sibling Idioms & Diff Pruning`, strictly honoring the **Audit-Resolution Guard** (inspect prior Key 3 `vine audit` rejections, `--seal` paths, locked `frame-problem` packets, and PR review comments via `gh api` FIRST so guards/negative controls resolving prior defects are never rejected as bloat):
   - **`CRIT-INVENTED-PATTERN`**: Reject foreign abstractions absent from base siblings and `understanding.md` idioms (dynamic eval/compilation, reflection walkers, global monkey-patching, dump fixtures, single-use wrapper or factory classes).
   - **`CRIT-UNNECESSARY-HUNK`**: Reject production hunks failing the 4-step necessity check or causing collateral edits to unrelated existing tests outside `--own`.
   - **`CRIT-SIDE-EFFECT-BLOAT`**: Reject extra pre-locking before atomic writes/Lua scripts, hot-path no-op `info`/metric log spam, or unneeded intermediate wrapper structs/tuples.
   - **`CRIT-TEST-BLOAT`**: Reject prose-policing / tooltip tests, proof-of-edit / change-detector tests, constant-mirroring tests without runtime consumer checks, mock-call echo tests, demands for tests on non-behavioral edits, standalone per-task test files, duplicate harnesses instead of folding into existing `tests/test_*.*` suites, unit tests placed in heavy integration suites, re-testing untouched base code, or cartesian $N \times M$ matrices instead of 1 representative happy + boundary/no-op + negative controls.
   - **`CRIT-HYGIENE-DRIFT`**: Reject internal ceremony/rubric/ticket tags (`CRIT-1`, `Pillar 6`, `Gate B`, `Task 3.2`, `Round 2`, `AC#4`) inside source comments/identifiers/test names, unverified sibling `git merge-tree` collisions, bulk `git add -A` staging artifacts, or stale Claim Bundle paths/counts.
Workers who discover a spec violates Gate A / Pillar 6 / `altitude-check` MUST halt or escalate via `[DESIGN ADDENDUM]` rather than implementing a heuristic or wrong-altitude patch verbatim.
</CRITICAL>

#### Contract Immutability & Anti-Drift Invariant
<CRITICAL>
Contract Immutability on Feature Integration Branches (`epic/<slug>`):
When parallel implementation strands branch off `--parent epic/<slug>` following the Stage 3.5 Skeleton Ceremony:
1. Exported Contract Immutability: Workers MUST NOT alter exported type declarations, procedure/function signatures, error types, or CLI options established in the committed contract skeleton. If an implementation constraint requires modifying an exported signature, the worker MUST NOT unilaterally drift code; it MUST draft a formal `docs/addenda/addendum_<topic>.md` and await Orchestrator ratification.
2. Contract Test Protection: Workers MUST NOT weaken, disable, comment out, or delete contract tests committed during Stage 3.5. Contract tests define the acceptance criteria; all tests must turn from red to green under genuine production logic.
3. Anti-Mock-Fallback: If an external dependency or hardware environment cannot be satisfied, workers MUST NOT invent fake fallbacks (e.g. `lesMockFallback`); they MUST halt and report `BLOCKER: MISSING_DEPENDENCY`.
</CRITICAL>

### Step 4.3: The Delta Re-Pump Loop (Iterative until Zero Findings)

A single review pass is never sufficient. The Adversarial Code Audit executes as an **iterative dialectical pump**:

```mermaid
sequenceDiagram
    autonumber
    participant W as Worker (Strand)
    participant A as Adversarial Auditor
    participant G as Gate (Vine / Garden)

    Note over W: Worker finishes and runs 'vine submit'
    W->>A: Submit Deliverable Claim Bundle ('vine submit')
    Note over A: Step 4.3.0: Mandatory Inspection ('vine audit inspect <task_id>')
    A->>A: Six-Pillar Presumption-of-Guilt Audit (Antithesis + Gate C)
    
    alt Findings > 0 (CRIT / HIGH / MED / LOW)
        A->>G: 'vine audit reject --ticket <hex> --reason <text>'
        A-->>W: Emit audit_report.md with empirical citations
        Note over W: Worker remediates findings inside Strand
        W->>A: Re-pump: 'vine submit' (Delta Claim Bundle + git diff against last audit commit)
        A->>A: Delta Audit: Verify fix + full test regression sweep
        Note over A,W: Loop repeats until 0 open defects
    else Findings == 0
        A->>G: 'vine audit approve --ticket <hex>' (Stamps audit_token)
        G->>G: Execute vine weave (Trunk Fast-Forward)
    end
```

> [!CRITICAL]
> **THE WORKER IS NOT THE AUDITOR**: Workers cannot audit or approve their own strands (`vine audit approve` strictly enforces `auditor != author`). The audit MUST be performed by an independent Adversarial Auditor session.

#### Key 3 Auditor Discipline, Single-Strand Isolation & Forensic Standards

<CRITICAL>
Auditor Merge-Clerk Decoupling Invariant:
The Adversarial Auditor ONLY inspects and ratifies/rejects Key 3 (`vine audit inspect` + `vine audit approve/reject`). The Lead Orchestrator is solely responsible for running `vine weave` after Key 3 ratification. The Orchestrator is strictly forbidden from delegating weaving (`--weave`), merge conflict resolution, `ROADMAP.md` updates, or release chores to the Adversarial Auditor. Turning the Auditor into a merge clerk biases the LLM toward rubber-stamping audits just to finish its administrative checklist.
</CRITICAL>

<CRITICAL>
Single-Strand Audit Isolation (Anti-Batching Invariant):
Orchestrators MUST dispatch at most ONE strand per Key 3 audit request. Batching multiple strands into a single audit message (e.g. "Audit tasks 3.1, 3.2, 3.3, 3.5") collapses LLM attention, blinds the auditor to edge cases, and causes rubber-stamping. Every strand must be audited independently in its own focused turn.
</CRITICAL>

<CRITICAL>
Inverted Approval vs Rejection Effort Gradient (`--evidence` Mandate):
Rejection is the low-friction fast path whenever ANY doubt, defect, green mirage, or missing negative control exists:
`vine audit reject <task_id> --auditor <name> --ticket <hex> --reason "<findings>" --listen`

Approval is intentionally high-friction and evidence-bound. Running `vine audit approve` strictly requires `--evidence "..."` citing specific changed file basenames, provider->consumer call-sites, and negative control assertions from the diff:
`vine audit approve <task_id> --auditor <name> --ticket <hex> --evidence "<changed files, provider->consumer call-sites, negative controls>" --listen`
Passing vague praise or empty justifications without empirical diff citations is mechanically and procedurally rejected.

> [!NOTE]
> **Multiplexed Router vs CLI Subprocesses**: In CLI subprocess harnesses (Claude Code, Codex), `--listen` re-arms the single-shot listener upon delivering the audit decision. In Multiplexed Router harnesses (Google Antigravity, OpenCode, Pi), the session is continuously connected to the host router, so per-turn listener re-arming is not required.
</CRITICAL>

1. **Mandatory Inspection (`vine audit inspect <task_id>`)**: Before issuing any audit decision (`approve` or `reject`), the Auditor MUST execute `vine audit inspect <task_id>` to inspect the deliverable claim bundle, delivery ticket, strand git diff, and test evidence. Approving an audit blindly without inspection is strictly prohibited.
2. **Strict Prohibition on `--force` on Approvals**: Auditors MUST NEVER pass `--force` to bypass failing tests, uncommitted dirty files, or mismatched delivery tickets. If verification fails, the auditor MUST reject (`vine audit reject`) back to the worker.
3. **Auditors Are NOT Release or Merge Clerks**: Auditors are adversarial verifiers of code correctness, NOT administrative clerks.
   - Auditors MUST NEVER edit `ROADMAP.md` or update roadmap statuses on behalf of workers.
   - Auditors MUST NEVER resolve `CHANGELOG.md` or code merge conflicts on behalf of workers.
   - If a strand has merge conflicts or a missing/conflicted changelog entry, the Auditor rejects the deliverable with a defect code (`REJECT: MERGE_CONFLICT` or `REJECT: CHANGELOG_VIOLATION`); the worker must resolve it cleanly inside the strand.
4. **Defect Issuance**: If defects are discovered, the Auditor runs `vine audit reject <task_id> --auditor <auditor_name> --ticket <hex> --reason "<defects>" --listen` and records findings in `audit_report.md` with defect codes (`CRIT-XX`, `CRIT-UNPURGED-LEGACY`, `CRIT-MONOLITH-ACCRETION`, `CRIT-INVENTED-PATTERN`, `CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`, `CRIT-TEST-BLOAT`, `CRIT-HYGIENE-DRIFT`, `HIGH-XX`, `FIDELITY-XX`, `MIRAGE-XX`), exact file lines, and failure proof.
5. **In-Strand Remediation**: The worker fixes findings strictly inside the isolated Vine strand.
6. **The Delta Re-Pump**: When resubmitting with `vine submit` (which generates a refreshed delivery ticket), the auditor audits the **exact delta** (`git diff <audit_commit>...HEAD`) to ensure fixes do not introduce secondary defects, while re-running the full project test suite (`vine gate`) to guarantee no regressions.
7. **Exit Condition**: The pump loops until **0 open defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`) remain** for anything inside the strand's diff. In-scope `LOW` defects (unused imports, lock bugs, edge cases, stale comments) MUST trigger `vine audit reject` and get fixed before weave; reserve `INFO` strictly for factual observations requiring zero code change.
8. **Mandatory Out-of-Scope Disposition & Auto-Drain (Priority-Tiered)**: Every Auditor Report (`approve` or `reject`) MUST include a required **`Out-of-Scope Defects & Debt Spotted`** section listing any observed out-of-scope bugs, failing tests, doc drift, multi-lifecycle monoliths, V1/V2 coexistence, or tech debt (write `None` only when zero were observed). Keep Key 3 strict on **in-diff defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`)**, reserving `INFO` strictly for zero-code-change factual observations. Under the **Auto-Drain Follow-Up Rule (Priority-Tiered)**, the Lead Orchestrator fixes or sows every real out-of-scope item via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never sow pure `INFO`/cosmetic churn), auto-frames (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode), and immediately auto-drains `blazing`, `high`, `medium`, and north-star-relevant follow-up seeds wave-by-wave (pausing ONLY for genuinely irreversible/destructive changes, unclear product direction, or explicit operator check-ins); keep `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog and do NOT auto-drain it ahead of higher-priority capability or north-star goals unless it directly intersects a file or subsystem touched in an active strand, all higher-priority north-star goals and optimizations are complete, or the operator explicitly asks for a hygiene sweep.

### Step 4.4: Gate Clearance & Cryptographic Token

When all findings reach 0, the independent auditor ratifies Key 3 (evidence-bound approval, with `--weave` removed):
```bash
# 1. Mandatory inspection
vine audit inspect <task_id>

# 2. Ratify Key 3 with empirical evidence citations (Auditor NEVER runs --weave):
vine audit approve <task_id> --auditor <auditor_name> --ticket <hex> --evidence "Provider in src/provider.nim, Consumer in src/consumer.nim:42, negative control in tests/test_cases.nim:88" --listen
```
This mechanically verifies Keys 1 & 2 against the delivery ticket, checks that the strand has zero uncommitted changes, ensures `auditor != author`, verifies that `--evidence` is provided, and stamps a cryptographic `audit_token`. Vine stores strand identity in `.git/config` (`vine.taskId`, `vine.project`) and authoritative state in Redis (zero on-disk state files).

Only strands in `AUDIT_RATIFIED` state with a valid cryptographic audit token are permitted to weave into trunk. **The Lead Orchestrator then executes trunk weaving**:
```bash
# Executed by Lead Orchestrator upon receiving Key 3 ratification:
vine weave
```
*(This automatically invokes `rhizo task complete` and promotes downstream DAG child tasks from `BLOCKED` to `QUEUED`).*
