---
name: frame-problem
description: "Phase 0 pre-build premise audit, multi-source codebase evidence pass, altitude check (Checkpoint 1), and interactive design alignment before planning or swarming. Prevents building on stale seeds, broken premises, hidden failure traps, or wrong-altitude changes. Triggers: '/frame-problem', 'frame problem', 'frame the problem', 'pre-build ceremony', 'run the ceremony', 'before we build', 'before starting', 'audit the premise', and automatic Phase 0 dispatch in Garden before non-trivial implementation, refactor, or design work."
---

# `frame-problem`: Phase 0 Pre-Build Premise Audit & Design Alignment

> **Verify the Premise, Set the Altitude, Align the Invariants — Before Writing Code or Spawning Strands**
> *A structured Phase 0 pre-build ceremony that tests assumptions against `HEAD`, runs `altitude-check` Checkpoint 1, surfaces hidden state and failure traps, aligns decisions one question at a time in plain English, and locks a Problem Frame Packet into downstream Garden gates.*

---

## 1. Activation, Scope & Trivial 1-Line Bypass

### When `frame-problem` Runs
- Automatically at **Phase 0** of [`garden`](../garden/SKILL.md) before non-trivial implementation, refactoring, or architectural design work (unless a Problem Frame Packet is already locked in the current session).
- Explicitly when invoked via `/frame-problem`, `frame problem`, `frame the problem`, `pre-build ceremony`, `run the ceremony`, `before we build`, `before starting`, or `audit the premise`.

### Trivial 1-Line Bypass
Skip the ceremony **ONLY** for pure typo, formatting, comment, or documentation-only edits that cannot change runtime behavior, persistent state, caches, configuration defaults, or public/wire contracts.

When bypassing, output this exact single-line declaration before proceeding:
```text
Problem Frame Bypass: doc/cosmetic-only edit; zero runtime, state, or contract impact.
```
Never use this bypass for bug fixes, migrations, state-machine changes, concurrency fixes, CLI option edits, or schema changes.

---

## 2. Plain-English Standard (ISO 24495-1:2023)

All user-facing briefs (`A0`, `A`–`D`), summaries, and interactive questions MUST follow **ISO 24495-1:2023** plain-language discipline:
- **Main point first**: Lead with the conclusion, decision, or concrete consequence before background details.
- **Short sentences, active voice, everyday words**: Say who does what and what breaks if omitted.
- **Expand domain acronyms on first use per message**: For example, write `Abstract Syntax Tree (AST)`, `Time to Live (TTL)`, `Request for Comments (RFC)`, or `Application Programming Interface (API)` the first time each appears in a user-facing message.
- **Zero opaque jargon in user-facing questions**: Ban ops slang (`bake`, `soak`, `seam`, `plumbing`), raw internal symbol names as nouns (`cacheInvalidator`, `revokeTokenMap`), and shorthand labels (`Option A/B`). Describe concrete system behavior and user-visible impact.

---

## 3. Step 1: Silent Multi-Source Evidence Pass & Premise Skepticism

Before printing any walkthrough or asking the user any question, run a silent, tool-grounded investigation across repository-native sources:

### A. Repository-Native Evidence Sources
1. **Garden Seeds & Roadmap**:
   - Inspect `.garden/seeds/*.toml`, `ROADMAP.md`, `garden plant --list`, `garden germinate status <seed_id>`, and `garden status --json`.
   - Note any overlapping, duplicate, or prerequisite seeds in the same season or tag cluster.
2. **Design Docs & Architecture Records**:
   - Read `AGENTS.md`, `README.md`, `docs/DESIGN_JOURNAL.md` (if present), `docs/rfc/**`, `docs/rfd/**`, `docs/ceremony_lifecycle.md`, and `docs/dialectical_pump_protocol.md`.
   - Extract settled architectural invariants, prior rejected alternatives, and non-goals.
3. **Live Codebase Call-Chain, AST & Sibling Trace**:
   - Trace the exact entry points, callers, callees, state owners, and sibling implementations sharing the same lifecycle or data contract.
   - Do not stop at the file named in the prompt—inspect every sibling path that touches the same state, cache, auth check, or storage format.
4. **Git Archaeology (Seed/Spec Provenance & Edit History)**:
   - Run `git log -S <symbol>`, `git log -n 20 --oneline`, and `git blame` on relevant paths.
   - Explicitly distinguish **original human intent** from **prior automated or agent-authored edits/workarounds** that may have introduced drift, dead shims, or stale assumptions.
5. **Code Graph & Contract Boundary Checks**:
   - Run `garden trellis discover --json` (and `garden trellis status --json` if configured) to verify toolchain checks, runtime contract primitives, sealed paths, and strand ownership boundaries.
6. **Superseded Legacy Inventory**:
   - Inventory every superseded legacy code path, dual-write shim, or fallback (`file:line` + symbol) that the proposed change replaces or overlaps with so Phase 0 can lock an explicit replacement disposition instead of leaving dead tech debt behind.
7. **Repository Issue & Pull Request History (Optional)**:
   - Run `gh issue view <id>` or `gh pr view <id>` **ONLY** when the `gh` CLI is installed, authenticated, and directly referenced by the seed or branch.

### B. Challenge Assumptions Against `HEAD` & Run `altitude-check` (Checkpoint 1)
- Test every claim in the prompt or seed against live `HEAD`: Does the cited bug still exist? Does the target module already solve part of it? Have callers migrated elsewhere?
- Explicitly invoke [`altitude-check`](../altitude-check/SKILL.md) (**Checkpoint 1**):
  - **Zoom Out** to upstream/downstream callers, siblings, and authoritative state ownership.
  - **Zoom In** to exact `file:line` runtime mechanics and error paths.
  - **Responsibility & `--own` Cohesion Check**: List the distinct lifecycles any target file already owns. Apply the `altitude-check` Placement Decision Rule and 3-Tier Evolving-Code Rule: extend an existing single-lifecycle owner, extract a cohesive sibling module with thin call-site wiring when the target file already owns 2+ unrelated lifecycles (avoiding `CRIT-MONOLITH-ACCRETION`), approve an opportunistic local split when it simplifies the active task and its tests, and note out-of-scope monoliths or V1/V2 coexistence for `garden plant`.
  - Evaluate whether the requested change risks `CRIT-NARROW-BANDAID` (patching one symptom while leaving siblings broken), `CRIT-MONOLITH-ACCRETION` (appending an independent lifecycle onto a multi-concern file), or `CRIT-CONVOLUTED-BLOAT` (inventing generic layers or grab-bag modules for hypothetical callers).

### C. Four-Bucket Finding Classification
Classify every discovery internally before drafting Step 2:
1. **Verified Fact**: Confirmed directly in live code, git history, docs, or command output (with exact `file:line` or command citation).
2. **Broken / Stale Premise**: Contradicted by current `HEAD`, already fixed, or based on obsolete behavior or prior agent drift.
3. **Unverified Workflow Assumption**: Assumed caller behavior, deployment order, configuration, or operator expectation lacking empirical proof in the repo.
4. **Open Decision / Brainstorming Question**: A real product, state-ownership, failure-mode, or architectural tradeoff that cannot be settled from code alone.

### D. Mandatory 5-Item Semantic Question Checklist
Before drafting any question for the user, reject or rewrite any candidate question that fails ANY of these 5 checks:
1. **System Behavior, Never Bookkeeping**: Ask about system behavior, invariants, ownership, failure handling, or design boundaries—**NEVER** about seed metadata, roadmap wording, file naming, or tracker bookkeeping.
2. **Original Human Intent & Live Code**: Frame choices around verified human intent and current `HEAD` behavior—**NEVER** treat prior agent edits or temporary stubs as immutable requirements.
3. **No Artificial Dichotomies**: Never force a false choice between two options when one approach can cover both cleanly or when a stronger structural option exists.
4. **Zero Lookup Questions**: Never ask the operator anything that reading the codebase, git history, docs, or `.garden/seeds/*.toml` already answers.
5. **3-Check Plain-English & Relevance Gate (ISO 24495-1:2023)**:
   - Zero operational slang (`bake`, `soak`, `seam`, `plumbing`).
   - Zero raw internal code-identifier nouns in question prose.
   - Zero opaque shorthand labels; every option clearly describes concrete runtime behavior and tradeoff.

---

## 4. Step 2: Full Written Walkthrough (`A0, A–D`) Before Question 1

Print the complete, self-contained walkthrough (`A0`, `A`, `B`, `C`, `D`) directly in chat as a **standalone turn with NO `ask_question` tool call** so the operator can read the entire overview without an interrupting modal. End that turn by inviting the operator to proceed (or answer Q1 directly), and invoke `ask_question` only in a **subsequent turn** after the operator has seen the printed overview. (For large multi-seed audits, also save a full copy as a Markdown session artifact while keeping a complete, self-contained walkthrough in chat.)

### Section `A0`: Premise Validity, Cluster Zoom-Out & Altitude Check (Checkpoint 1)
- **Premise Validity on `HEAD`**: List Verified Facts vs. Broken / Stale Premises with `file:line` citations and commit references.
- **Cluster Zoom-Out**: Summarize adjacent `.garden/seeds/*.toml` seeds or sibling paths in `ROADMAP.md` and the codebase that overlap, supersede, or depend on this work.
- **Altitude Check (`altitude-check` Checkpoint 1)**: State the requested change boundary vs. the zoomed-out lifecycle boundary and zoomed-in `file:line` mechanics. Explicitly rule out `CRIT-NARROW-BANDAID`, `CRIT-MONOLITH-ACCRETION`, and `CRIT-CONVOLUTED-BLOAT`.
- **Responsibility & `--own` Cohesion Check**: List each distinct lifecycle an existing target file already owns. Apply the Placement Decision Rule and 3-Tier Evolving-Code Rule: keep changes inside a cohesive single-lifecycle owner, place new capabilities in a cohesive sibling module with thin call-site wiring when the nearest file owns 2+ unrelated lifecycles, approve an opportunistic local split if it simplifies the active task and its tests, and sow out-of-scope monolith splits or V1/V2 coexistence cleanups via `garden plant` rather than expanding active scope.
- **Recommended Disposition** (state one clearly):
  - `Build as-is`
  - `Reshape or simplify`
  - `Fold or re-sequence`
  - `Cancel`
- **Mandatory Follow-Up Seed Rule**: If scope is removed, split out, or deferred while reshaping in `A0`, immediately capture it with `garden plant "<title>" ...` **IF AND ONLY IF** that deferred work is genuinely still needed for the larger project. Never plant busywork seeds for cancelled or obsolete ideas.

### Section `A`: Five-Sentence Problem Frame Brief
Write exactly five crisp, plain-English sentences (ISO 24495-1:2023):
1. **Who Needs What**: Who encounters this problem or workflow, when it happens, and what outcome they need.
2. **Why This Shape**: Why this target boundary and altitude solve the root invariant cleanly without narrow bandaids or speculative bloat (referencing `altitude-check` Checkpoint 1).
3. **What the System Can Actually Know**: Authoritative inputs, persistent state, and runtime signals verifiable at `HEAD`.
4. **What Must Never Happen**: Hard failure boundaries (data corruption, split-brain writes, stale reads, silent fallbacks, security or contract bypasses).
5. **What Will Convince Us**: Exact falsifiable runtime checks, negative controls, and break-it test entry points that prove the change works.

### Section `B`: Fact & Failure Matrix
Provide a 5-row structured table grounded in real code citations:

| Dimension | Grounded Reality on `HEAD` & Required Invariant |
| :--- | :--- |
| **1. Authoritative Owner** | Single source of truth (module, database table, store, or config) and exact lifecycle owner. |
| **2. Competing Writers & Caches** | Every code path, worker, or background job that mutates state or reads derived/cached views. |
| **3. Staleness & Invalidation** | Cache Time to Live (TTL), version/epoch checks, invalidation triggers, and stale-read blast radius. |
| **4. Valid Empty vs. Not Configured vs. Timeout / Partial Read** | Distinct handling for legitimate empty results, missing configuration, and transport/timeout errors without collapsing errors into empty. |
| **5. Retry & Recovery** | Idempotency keys, monotonic fencing tokens/leases, crash recovery, and safe replay behavior. |

Diagrams are optional and never mandatory by default—include a compact `<= 8`-node Mermaid diagram only when Section `B` reveals branching or cyclic interactions across distinct state owners or sibling callers that a flat list obscures, with every node and edge grounded in exact `file:line` citations.

### Section `C`: Four-Trap Promise Check, Alternatives, Counter-Example & Break-It Recipe
1. **Four-Trap Promise Check** (verify each against the proposed design):
   - **Trap 1 — Lost response after write**: Caller writes state, transport fails before acknowledgment arrives, and caller retries (for example, retry idempotency key ensures safe replay instead of duplicate mutation).
   - **Trap 2 — Session or state open before change**: Existing active session, connection, or lease stays open across a permission, membership, or schema change (for example, session revocation checks active state rather than checking only at login).
   - **Trap 3 — Cache warm before decision**: Cached policy, routing, or capability data populated before an update serves stale decisions (for example, cache invalidation or version-stamped reads prevent stale authorization).
   - **Trap 4 — Mixed-version rollout & competing writers**: Older and newer versions write or read shared state concurrently during rollout (for example, additive schema compatibility, fencing tokens, and safe handling of unknown fields).
2. **Alternatives Considered**: Compare 2–3 concrete options (including keeping current behavior, a narrower patch, and the recommended structural altitude) with verified pros, cons, and `altitude-check` verdicts.
3. **Strongest Counter-Example**: State the hardest concrete input, race condition, or failure sequence most likely to falsify the preferred design.
4. **Break-It Test Recipe**: Specify exact entry-point commands, inputs, and assertions that reproduce and disprove the strongest counter-example (proving real failure protection rather than hollow unit mocks).

### Section `D`: Upfront Question Overview Table
Before asking Question 1, give the user a complete map of every open question:

| # | Topic | Evidence & Why It Matters | Options (`(Recommended)` first) |
| :--- | :--- | :--- | :--- |
| **Q1** | Premise, Altitude & Disposition (`A0`) | Summary of `A0` premise check and `altitude-check` verdict | `(Recommended) <Disposition & target shape>`; `<Alternative disposition>`; `<Cancel / defer>` |
| **Q2** *(when superseded legacy paths exist)* | Replacement Disposition | Inventory of superseded legacy paths, dual-write shims, or fallbacks (`file:line` + symbol); defaults to deleting replaced legacy code rather than keeping dead/dual-write tech debt side-by-side | `(Recommended) Delete replaced legacy code in the same change`; `Keep temporarily behind an explicit flag/fallback (requires sowing a sunset seed)`; `Keep both intentionally as supported modes` |
| **Q3** | `<Core behavior / failure-mode question>` | `<Verified code citation and why the decision matters>` | `(Recommended) <Option 1>`; `<Option 2>` |

*(If zero open questions remain beyond `A0`, Q1 still confirms `A0` before proceeding.)*

---

## 5. Step 3: Interactive Alignment Protocol

1. **One Seed / Task at a Time**: Never mix multiple unrelated seeds or initiatives into one alignment pass.
2. **One Question at a Time**: Call `ask_question` for **one question per turn**. Never bundle Q1 + Q2 into a multi-question batch when Q1 determines whether the work reshapes or cancels.
3. **Full Written Context First (Standalone Turn Rule)**: NEVER call `ask_question` in the same turn that prints the initial `A0`–`D` walkthrough, and never call `ask_question` before the operator has read the full `A0`–`D` overview in a prior visible turn. Wait for a subsequent turn after presenting `A0`–`D` before calling `ask_question` for Q1.
4. **Mandatory Q1 Alignment on `A0`**: Question 1 MUST align on Section `A0` (Premise Validity, `altitude-check` Checkpoint 1 Verdict, and Recommended Disposition). Only advance to Q2+ once the operator confirms building or reshaping the target problem.
5. **Mandatory Replacement Disposition Question (When Superseded Legacy Paths Exist)**: Whenever Step 1's Superseded Legacy Inventory identifies any superseded legacy code path, dual-write shim, or fallback, ask a dedicated plain-English **Replacement Disposition** question (defaulting to deleting replaced legacy code/fallbacks rather than keeping dead/dual-write tech debt side-by-side) with these exact three options (`(Recommended)` first):
   - `(Recommended) Delete replaced legacy code in the same change`
   - `Keep temporarily behind an explicit flag/fallback (requires sowing a sunset seed)`
   - `Keep both intentionally as supported modes`
   If the operator chooses temporary retention, immediately sow a sunset seed via `garden plant` and record its seed ID and flag in the Problem Frame Packet.
6. **Clean Peer / Team Escalation Drafts (When Requested)**:
   If resolving an open question requires checking with another engineer, team, or external service owner, draft a concise plain-English message containing only:
   - What verified fact on `HEAD` triggered the question.
   - The concrete behavior decision needed (never raw internal symbol dumps).
   - The recommended default and its user-visible impact.
   - What happens if no answer arrives or how easily the choice can be reversed later.

---

## 6. Step 4: Lock Problem Frame Packet & Bind Downstream Gates

Once Q1..Qn are resolved (or if `Cancel` is chosen, close/update notes cleanly and stop):

### A. Emit the Locked Problem Frame Packet
```markdown
# PROBLEM FRAME PACKET
- Target / Seed: <task-or-seed-id>
- Disposition: <Build as-is | Reshape or simplify | Fold or re-sequence>
- Problem Frame (5-Sentence Brief):
  1. Who Needs What: ...
  2. Why This Shape: ...
  3. What the System Can Actually Know: ...
  4. What Must Never Happen: ...
  5. What Will Convince Us: ...
- Altitude Verdict (Checkpoint 1): <Target shared seam / lifecycle owner; module placement & cohesion decision; sibling paths covered; rejected bandaid, monolith accretion & bloat alternatives>
- Fact & Failure Matrix Lock: <Key owner, competing writers, invalidation, error-vs-empty, and retry invariants>
- 4-Trap Guards: <Lost-response retry, open-session revocation, warm-cache invalidation, mixed-version writer protections>
- Resolved Alignment Decisions: <Q1..Qn operator decisions>
- Replacement Disposition: <DELETE | KEEP_TEMP (flag + sunset seed ID) | KEEP_BOTH | None> — <Exact superseded files/symbols/flags from Step 1 inventory>
- Follow-Up Seeds Planted: <garden plant IDs or None>
- Break-It Verification Target: <Exact entry-point command / test recipe from Section C>
```

### B. Persist as First-Class Seed Framing & Select Execution Path
- **Persist on the Seed (First-Class Framing)**: Never leave a locked Problem Frame Packet only in chat prose. Save the Markdown packet inside the project root (for example `docs/frames/<seed_id>.md`) and attach it directly to the seed using `--frame-ref` or `--frame-packet` (with `--frame-authority INTERACTIVE` or `AUTONOMOUS_DEFAULT`):
  ```bash
  # At sow time:
  garden plant "<title>" --frame-ref docs/frames/<seed_id>.md --frame-authority INTERACTIVE
  # Or post-sow (idempotent, preserves id/status/tags/created_at):
  garden frame <seed_id> --frame-ref docs/frames/<seed_id>.md --frame-authority INTERACTIVE
  # Embedded single-line/compact packet alternative:
  garden frame <seed_id> --frame-packet "<locked packet>" --frame-authority AUTONOMOUS_DEFAULT
  ```
  - Legacy and newly planted unframed seeds default to `framing_status = "UNFRAMED"`.
  - `garden germinate <dispatch|prompt|inline>` **fails closed** on `UNFRAMED` seeds (and on missing, empty, or path-escaping `frame_ref` values). Use `--allow-unframed` / `--bypass-frame` (which records `BYPASSED`/`BYPASS`) strictly for trivial doc/cosmetic-only edits.
- **Autonomous Framing Mode (`frame_authority = "AUTONOMOUS_DEFAULT"`)**: When executing autonomously without an interactive operator turn (including drained follow-up seeds), still run the FULL Phase 0 `frame-problem` pass against `HEAD` (`A0, A–D` evidence, 4-Trap check, Break-It Test Recipe, `altitude-check` Checkpoint 1), explicitly select and lock the `(Recommended)` default for every open question with concrete rationale, record `frame_authority = "AUTONOMOUS_DEFAULT"`, and attach the locked packet via `garden frame <seed_id>` (or `garden plant --frame-*`) before germinating.
- **Auto-Drain Follow-Up Seeds (Priority-Tiered)**: Keep Key 3 strict on **in-diff defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`)**, reserving `INFO` strictly for zero-code-change factual observations. Whenever framing, implementation, review, or Key 3 audit surfaces a real out-of-scope bug, failing test, doc drift, monolith, V1/V2 coexistence, or tech debt, sow it via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never sow pure `INFO`/cosmetic churn). Auto-frame (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode) and immediately auto-drain `blazing`, `high`, `medium`, and north-star-relevant follow-up seeds wave-by-wave (pausing ONLY for genuinely irreversible/destructive changes, unclear product direction, or explicit operator check-ins); keep `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog and do NOT auto-drain it ahead of higher-priority capability or north-star goals unless it directly intersects a file or subsystem touched in an active strand, all higher-priority north-star goals and optimizations are complete, or the operator explicitly asks for a hygiene sweep.
- **Never write on-disk `.json` state files** in Garden repositories.
- **Select Execution Path**:
  - **Multi-file, architectural, or parallelizable work**: Proceed to [`garden`](../garden/SKILL.md) Phase 1–5 (`choose-personas` $\to$ `launch-workers` $\to$ `dialectical-pump` $\to$ `plan-implementation` $\to$ `orchestrate-swarm` + isolated [`vine`](../vine/SKILL.md) strands).
  - **Small, well-bounded single-track change**: Dispatch 1 `@implementer` + 1 independent `@auditor` in an isolated Vine strand (`vine new`), or execute inline only when explicitly authorized for non-code/trivial scope.

### C. Downstream Gate Binding (Checkpoints 2 & 3)
Pass the locked Problem Frame Packet downstream as a binding contract:
1. **[`dialectical-pump`](../dialectical-pump/SKILL.md) & [`plan-implementation`](../plan-implementation/SKILL.md) (Checkpoint 2 — Gate A)**:
   - Seed `understanding.md` directly with Sections `A0`, `B`, and `C`.
   - Enforce Gate A (`CRIT-HEURISTIC-SPEC` + `CRIT-WRONG-ALTITUDE`: `CRIT-NARROW-BANDAID` | `CRIT-MONOLITH-ACCRETION` | `CRIT-CONVOLUTED-BLOAT`) on `design.md`, `implementation_plan.md`, and any `[DESIGN ADDENDUM]`.
2. **Worker Deliverable Claim Bundles (Checkpoint 3 — Gate B)**:
   - Implementers MUST include `Altitude Framing`, `Module Cohesion`, `Replacement Purge` (listing deleted legacy files/symbols/fallbacks, or citing the locked `KEEP_TEMP` + sown sunset seed ID / `KEEP_BOTH` disposition, or `None`), and the required `Out-of-Scope Defects & Debt Spotted` section (write `None` only when zero were observed; Lead Orchestrator fixes or sows real items via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn) and applies the priority-tiered Auto-Drain Follow-Up Rule) in Section 2.6 alongside `Decision & Transition Mechanisms` (Section 2.5), citing the locked Problem Frame Packet seam, replacement disposition, and sibling invariants.
3. **Key 3 Adversarial Audit & Break-It Verification (Checkpoint 3 — Gate C)**:
   - Key 3 `@auditor` sessions inspect diffs against Pillar 4 (`CRIT-UNPURGED-LEGACY` whenever any `DELETE`-disposition legacy path, dual-write shim, or fallback remains in the diff or untouched in base files), Pillar 6, AND [`altitude-check`](../altitude-check/SKILL.md) (`CRIT-NARROW-BANDAID` / `CRIT-MONOLITH-ACCRETION` / `CRIT-CONVOLUTED-BLOAT`), reject on **any open in-scope defect of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`; reserve `INFO` strictly for zero-code-change observations)**, include the required `Out-of-Scope Defects & Debt Spotted` section in every Auditor Report, and verify the Break-It Test Recipe from Section `C` against the live entry point before `vine audit approve`.
