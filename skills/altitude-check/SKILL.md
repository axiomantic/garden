---
name: altitude-check
description: "Three-checkpoint macro-invariant, structural modularization, and micro-mechanism framing gate across Phase 0 discovery, Gate A design/spec review, and Gate B/C implementation & audit. Prevents tunnel-vision narrow bandaids (CRIT-NARROW-BANDAID), appending new lifecycles onto multi-concern monoliths (CRIT-MONOLITH-ACCRETION), and speculative premature over-engineering or grab-bag splitting (CRIT-CONVOLUTED-BLOAT). Triggers: 'altitude check', 'altitude-check', 'right level of abstraction', 'too narrow', 'over-engineered', 'zoom out', 'bandaid vs abstraction', 'module cohesion', 'monolith accretion', 'CRIT-WRONG-ALTITUDE', 'CRIT-NARROW-BANDAID', 'CRIT-MONOLITH-ACCRETION', 'CRIT-CONVOLUTED-BLOAT'."
---

# `altitude-check`: Macro-Invariant vs. Micro-Mechanism Framing Gate

> **Zoom Out to the Invariant, Zoom In to the Mechanism, Hold Balanced Equilibrium**
> *Prevent engineers and swarm workers from solving the wrong level of problem—neither tunnel-vision symptom patches nor speculative over-engineering.*

---

## 1. Core Purpose & Wrong-Altitude Failure Modes

Agents fail at architectural altitude and module cohesion in three symmetric ways:

1. **Zoomed Too Low: Tunnel-Vision Bandaid (`CRIT-NARROW-BANDAID`)**:
   - Patching a single failing call-site, conditional branch, or caller-specific workaround when the real invariant belongs one layer higher, across sibling callers, or inside shared state ownership.
   - Example: Adding a duplicate retry check inside one webhook handler while two sibling RPC endpoints write to the exact same state store without idempotency enforcement.
   - Example: Checking token revocation inside one route guard while WebSocket upgrade and background refresh paths still admit revoked sessions.
2. **Tangled Ownership: Multi-Concern Monolith Accretion (`CRIT-MONOLITH-ACCRETION`)**:
   - Appending a new lifecycle, external integration, or independent subsystem onto an existing multi-concern file when a clean sibling module boundary exists.
   - Example: Adding a new billing webhook verifier and persistence layer directly into a CLI dispatcher file that already mixes argument parsing, config loading, and terminal rendering.
3. **Zoomed Too High: Speculative Premature Bloat (`CRIT-CONVOLUTED-BLOAT`)**:
   - Inventing new abstraction layers, plugin registries, generic policy engines, indirection wrappers, or speculative configuration flags for hypothetical future callers instead of solving verified present callers directly.
   - Splitting a single cohesive lifecycle into 1-caller pass-through wrappers, empty adapters, or generic grab-bag modules (`utils`, `helpers`, `common`, `misc`) with no clear state or dependency boundary.
   - Example: Building an extensible multi-provider `RetryPolicyRegistry` with dynamic strategy registration when the repository has one synchronous HTTP client needing a bounded backoff helper.
4. **Classic Wrong-Altitude Anti-Patterns**:
   - **Fake Holism**: Wrapping a small concrete fix inside a multi-file abstraction framework for a single caller.
   - **Lazy Pragmatism**: Patching 1 failing caller when 3 sibling callers share the exact same broken invariant.
   - **Monolith Dumping**: Appending an independent capability onto a catch-all file instead of placing it in a cohesive sibling module with thin call-site wiring.

**Explicit Non-Contradiction Boundary & Anti-Grab-Bag Rule**: Extracting a cohesive sibling submodule from a multi-lifecycle file is REQUIRED and must never be misflagged as `CRIT-CONVOLUTED-BLOAT`. Generic grab-bag module names (`utils`, `helpers`, `common`, `misc`) are rejected as `CRIT-CONVOLUTED-BLOAT` unless the repository already uses that exact sibling convention; name new modules after the concrete domain or lifecycle they own.

Once `altitude-check` selects the balanced architectural seam, [`prune-changeset`](../prune-changeset/SKILL.md) acts orthogonally inside that seam to verify sibling idiom conformity (`CRIT-INVENTED-PATTERN`), 4-step hunk necessity honoring the Audit-Resolution Guard (`CRIT-UNNECESSARY-HUNK`), zero side-effect bloat (`CRIT-SIDE-EFFECT-BLOAT`), existing test-suite folding (`CRIT-TEST-BLOAT`), and commit/strand hygiene (`CRIT-HYGIENE-DRIFT`).

---

## 2. The Three-Step Framing Procedure

Execute all three steps with real tool evidence (`file:line` reads, AST/symbol lookups, git log, test output)—never abstract speculation:

### Step 1: Zoom Out (System & Lifecycle Frame)
- Trace upstream and downstream callers of the target code path.
- Find sibling implementations, alternate entry points, and competing writers sharing the same state or resource lifecycle.
- Identify the authoritative owner of the state, configuration, or invariant, and check existing repository idioms and utilities.
- Ask: *Is this symptom caused one layer higher or earlier in the lifecycle than the failing line? Do sibling paths share this exact invariant?*

### Step 2: Zoom In (Concrete Mechanism Frame)
- Read exact `file:line` AST/type definitions, control flow, precedence rules, error handling, and boundary conditions.
- Verify every live caller and test assertion currently active on `HEAD`.
- Never design in the abstract without confirming the concrete runtime mechanics on disk.
- Ask: *What exact inputs, state transitions, failure modes, and live callers exist right now?*

### Step 3: Balanced Equilibrium Test (Two Falsifiable Questions)
Test any candidate design, task spec, addendum, or diff against both falsifiable questions:

1. **Anti-Bandaid Check**:
   > *"If the same mechanism fails through a sibling caller, alternate input/path, or slightly different case, does this change already prevent it structurally without special-casing?"*
   - If **No** $\to$ **Fail (`CRIT-NARROW-BANDAID`)**. Lift the fix to the shared invariant, middleware, state owner, or upstream contract seam.
2. **Anti-Bloat Check**:
   > *"Does every new abstraction, parameter, registry, or layer earn its keep from 2+ concrete present callers or a verified lifecycle invariant, OR does it serve hypothetical future callers?"*
   - If **hypothetical** $\to$ **Fail (`CRIT-CONVOLUTED-BLOAT`)**. Collapse the change to the simplest structural mechanism covering the verified present callers.

Only changes passing **both** checks and the Structural Modularization & Cohesion Rules below hold Balanced Equilibrium.

---

## 2.5. Structural Modularization & Cohesion Rules (Zero Line-Count Heuristics)

Module placement decisions rely strictly on ownership, dependency boundaries, testability, and parallel isolation (zero arbitrary numeric line-count cutoffs).

### A. The 5 Structural Modularization Criteria
When a capability triggers **2 or more** of these criteria, it belongs in its own cohesive module (or an existing sibling module already owning that concern):
1. **Distinct State or Lifecycle Ownership**: Owns its own state, cache, schema, protocol envelope, or resource lifecycle.
2. **Independent Reason to Change**: Changes to this capability should not require editing unrelated subsystems in the same file.
3. **Clean, Narrow Dependency Boundary**: Explicit inputs and outputs (small set of types and procs) without passing half of the caller's internal state or creating circular imports.
4. **Independent Testability**: Core behavior can be unit-tested directly against its public procs without booting the parent runtime (HTTP server, CLI dispatcher, Redis loop).
5. **Parallel Ownership (`--own`)**: Parallel tasks on unrelated features can own disjoint files cleanly without colliding on one shared monolith.

### B. Placement Decision Rule (Phase 0 / Gate A)
1. If an existing cohesive module already owns this exact lifecycle, extend it there.
2. If the nearest existing file already owns 2+ unrelated lifecycles (e.g., CLI parsing + business logic + persistence, or server routing + execution engine + UI rendering), **do not append to it**. Create a cohesive sibling module with explicit imports and keep only thin call-site wiring in the existing file.
3. If this is a brand-new capability with its own state, types, or external boundary, place it in a new cohesive module from day one and wire the live consumer call-site (Two-Point Diff).

### C. 3-Tier Evolving-Code Rule (Spotting Modularization Opportunities Without Scope Creep)
- **Touch-adjacent extraction (do now, same strand)**: When adding a new capability onto a multi-concern file, place the new capability in a cohesive sibling module and keep edits to the old file to thin wiring.
- **Opportunistic local split (Phase 0 / Gate A or mid-task `[DESIGN ADDENDUM]`)**: When modifying an already-tangled block where separating one clean concern makes the current task and its tests materially simpler and safer, approve that split in the Problem Frame Packet / plan or via `[DESIGN ADDENDUM]`.
- **Out-of-scope defects, monoliths & V1/V2 coexistence (record & priority-tiered auto-drain)**: When spotting an out-of-scope bug, failing test, doc drift, multi-lifecycle monolith, duplicated subsystem, legacy V1 living alongside V2, or tech debt outside the active task's scope, do not refactor it in-flight; record it under the required **`Out-of-Scope Defects & Debt Spotted`** section in both Claim Bundles (`## 2.6`) and Auditor Reports (write `None` only when zero were observed) so the Lead Orchestrator fixes or sows a seed via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never sow pure `INFO`/cosmetic churn), auto-frames it (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode), and immediately auto-drains `blazing`, `high`, `medium`, and north-star-relevant follow-up seeds wave-by-wave (pausing only for genuinely irreversible/destructive changes, unclear product direction, or explicit operator check-ins) while keeping `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog unless it directly intersects a file or subsystem touched in an active strand, all higher-priority north-star goals and optimizations are complete, or the operator explicitly asks for a hygiene sweep.

---

## 3. Mandatory Three Checkpoints Across the Garden Lifecycle

| Checkpoint | Ceremony Phase & Gate | Owner | Mandatory Enforcement & Codes |
| :--- | :--- | :--- | :--- |
| **Checkpoint 1** | **Phase 0 Pre-Build Discovery** ([`frame-problem`](../frame-problem/SKILL.md) Step 1, `A0`, `A.2`) | Lead / Investigator | Challenge the problem premise, cluster scope, target file lifecycle count, and proposed target seam *before* locking a spec or germinating a seed. Apply the Placement Decision Rule and 3-Tier Evolving-Code Rule to decide whether to build as-is, extract a cohesive sibling module, reshape to the right altitude, fold/re-sequence, or cancel. |
| **Checkpoint 2** | **Pre-Dispatch Design & Addendum Gate** ([`dialectical-pump`](../dialectical-pump/SKILL.md) Stage 2/3 & [`orchestrate-swarm`](../orchestrate-swarm/SKILL.md) Gate A) | `@architect` / `@orchestrator` | Enforce finding codes `CRIT-WRONG-ALTITUDE` (`CRIT-NARROW-BANDAID` \| `CRIT-MONOLITH-ACCRETION` \| `CRIT-CONVOLUTED-BLOAT`). Reject task specs, RFCs, or `[DESIGN ADDENDUM]` proposals that special-case one symptom, append new lifecycles onto multi-concern files, or invent ungrounded abstraction layers or grab-bag modules. |
| **Checkpoint 3** | **Implementation & Independent Audit** (Gate B + Gate C in [`orchestrate-swarm`](../orchestrate-swarm/SKILL.md) & [`dialectical-pump`](../dialectical-pump/SKILL.md) Stage 4) | `@implementer` (Gate B) & `@auditor` (Gate C) | **Gate B**: Worker Deliverable Claim Bundle MUST include concise `Altitude Framing` and `Module Cohesion` disclosures explaining why the change sits at the right systemic altitude and module boundary, plus the required `Out-of-Scope Defects & Debt Spotted` section (write `None` only when zero were observed). **Gate C**: Key 3 auditors actively inspect diffs alongside Pillar 6 against `CRIT-NARROW-BANDAID`, `CRIT-MONOLITH-ACCRETION`, and `CRIT-CONVOLUTED-BLOAT` (respecting the non-contradiction boundary), run `vine audit reject` on any open in-scope defect of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`), and include the required `Out-of-Scope Defects & Debt Spotted` section in every Auditor Report. |

---

## 4. Gate B & Gate C Execution Templates

### Gate B: Required Worker Claim Bundle Section (`Altitude Framing & Changeset Minimalism`)
Every implementer Deliverable Claim Bundle must include:

```markdown
## 2.6. Altitude Framing & Changeset Minimalism (Balanced Equilibrium & Diff Pruning — Gate B)
- Target Seam & Lifecycle Invariant: <Exact owner / shared seam chosen, referencing any locked Problem Frame Packet>
- Module Cohesion: <Existing single-lifecycle module extended, or new cohesive sibling module created with thin call-site wiring; zero monolith accretion and zero grab-bag modules>
- Sibling Callers Checked (Anti-Bandaid): <List of sibling paths / alternate inputs verified or covered by the same invariant>
- Restraint Justification (Anti-Bloat): <Why no speculative registries, extra wrappers, grab-bag modules, or hypothetical layers were added; concrete present callers >= 2 or direct local fix>
- Sibling Idioms & Diff Pruning (`prune-changeset`): <1–2 base siblings checked; unnecessary hunks/side-effects pruned honoring Audit-Resolution Guard; tests folded into existing suite; ceremony tags scrubbed; explicit `git add <file>` verified>
- Shared-File Reconciliation:
  - Overlapping Files: <`shared_overlap_files` or merge-commit files touched, or 'None'>
  - Sibling Upstream Changes Preserved: <Upstream sibling commits/edits preserved across `vine sync` / merge, or 'None'>
  - Zero-Clobber Verification: <`git diff --cc` / test verification confirming zero dropped sibling logic and zero semantic conflicts, or 'None'>
- Replacement Purge: <Deleted legacy files/symbols/fallbacks, or locked `KEEP_TEMP` + sown sunset seed ID / `KEEP_BOTH` disposition, or 'None'>
- Out-of-Scope Defects & Debt Spotted (Required): <Out-of-scope bugs, failing tests, doc drift, multi-lifecycle monoliths, V1/V2 coexistence, or tech debt observed — Lead Orchestrator fixes or sows real items via `garden plant` with `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn), auto-draining `blazing`/`high`/`medium` and north-star seeds wave-by-wave while keeping `sunlight = "low"` debt as `SOWN` backlog unless intersecting an active strand, higher-priority goals are complete, or the operator requests a hygiene sweep; write 'None' only when zero were observed>
```

### Gate C: Key 3 Auditor Rejection Criteria (`CRIT-WRONG-ALTITUDE`)
Alongside Pillar 6 (Anti-Heuristic, overriding Pillar 3 Literal Fidelity), Key 3 `@auditor` sessions reject (`vine audit reject`) whenever:
- **`CRIT-NARROW-BANDAID`**: The diff patches one caller, flag, or case while leaving identical sibling callers, alternate entry points, or the upstream state owner vulnerable to the same failure (even if a literal narrow prompt only mentioned one caller).
- **`CRIT-MONOLITH-ACCRETION`**: The diff appends a new lifecycle, external integration, or independent subsystem onto an existing multi-concern file when a clean sibling module boundary exists.
- **`CRIT-CONVOLUTED-BLOAT`**: The diff introduces unrequested generic layers, factory/plugin indirection, 1-caller pass-through wrappers, empty adapters, generic grab-bag modules (`utils`, `helpers`, `common`, `misc`) without an existing repo convention, or speculative configuration knobs serving fewer than 2 concrete present callers without a verified lifecycle invariant.

*Non-Contradiction Boundary*: Extracting a cohesive sibling submodule from a multi-lifecycle file is REQUIRED and must never be rejected as `CRIT-CONVOLUTED-BLOAT`.

---

## 5. Related Skills

- [`frame-problem`](../frame-problem/SKILL.md): Runs Checkpoint 1 during Phase 0 pre-build premise audit and design alignment.
- [`prune-changeset`](../prune-changeset/SKILL.md): Orthogonal post-seam gate enforcing sibling idiom conformity, hunk necessity (with Audit-Resolution Guard), side-effect trimming, test-suite folding, and explicit staging at Gate B, Gate C, and `garden review`.
- [`dialectical-pump`](../dialectical-pump/SKILL.md): Enforces Checkpoint 2 (`Gate A`) in Stages 2–3 and Checkpoint 3 (`Gate B` / `Gate C`) in Stage 4.
- [`orchestrate-swarm`](../orchestrate-swarm/SKILL.md): Binds Problem Frame Packets and Checkpoints 2–3 across dispatch, `[DESIGN ADDENDUM]` ratification, and Key 3 trunk weaving.
- [`plan-implementation`](../plan-implementation/SKILL.md): Anchors task seams and ownership globs to the verified altitude before parallel execution.
