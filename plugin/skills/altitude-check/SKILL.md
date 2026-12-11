---
name: altitude-check
description: "Three-checkpoint macro-invariant vs. micro-mechanism framing gate across Phase 0 discovery, Gate A design/spec review, and Gate B/C implementation & audit. Prevents both tunnel-vision narrow bandaids (CRIT-NARROW-BANDAID) and speculative premature over-engineering (CRIT-CONVOLUTED-BLOAT). Triggers: 'altitude check', 'altitude-check', 'right level of abstraction', 'too narrow', 'over-engineered', 'zoom out', 'bandaid vs abstraction', 'CRIT-WRONG-ALTITUDE', 'CRIT-NARROW-BANDAID', 'CRIT-CONVOLUTED-BLOAT'."
---

# `altitude-check`: Macro-Invariant vs. Micro-Mechanism Framing Gate

> **Zoom Out to the Invariant, Zoom In to the Mechanism, Hold Balanced Equilibrium**
> *Prevent engineers and swarm workers from solving the wrong level of problem—neither tunnel-vision symptom patches nor speculative over-engineering.*

---

## 1. Core Purpose & Wrong-Altitude Failure Modes

Agents fail at architectural altitude in two symmetric ways:

1. **Zoomed Too Low — Tunnel-Vision Bandaid (`CRIT-NARROW-BANDAID`)**:
   - Patching a single failing call-site, conditional branch, or caller-specific workaround when the real invariant belongs one layer higher, across sibling callers, or inside shared state ownership.
   - Example: Adding a duplicate retry check inside one webhook handler while two sibling RPC endpoints write to the exact same state store without idempotency enforcement.
   - Example: Checking token revocation inside one route guard while WebSocket upgrade and background refresh paths still admit revoked sessions.
2. **Zoomed Too High — Speculative Premature Bloat (`CRIT-CONVOLUTED-BLOAT`)**:
   - Inventing new abstraction layers, plugin registries, generic policy engines, indirection wrappers, or speculative configuration flags for hypothetical future callers instead of solving verified present callers directly.
   - Example: Building an extensible multi-provider `RetryPolicyRegistry` with dynamic strategy registration when the repository has one synchronous HTTP client needing a bounded 15-line backoff helper.
3. **Classic Wrong-Altitude Anti-Patterns**:
   - **Fake Holism**: Wrapping a 5-line concrete fix inside a 3-file abstraction framework for a single caller.
   - **Lazy Pragmatism**: Patching 1 failing caller when 3 sibling callers share the exact same broken invariant.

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

Only changes passing **both** checks hold Balanced Equilibrium.

---

## 3. Mandatory Three Checkpoints Across the Garden Lifecycle

| Checkpoint | Ceremony Phase & Gate | Owner | Mandatory Enforcement & Codes |
| :--- | :--- | :--- | :--- |
| **Checkpoint 1** | **Phase 0 Pre-Build Discovery** ([`frame-problem`](../frame-problem/SKILL.md) Step 1, `A0`, `A.2`) | Lead / Investigator | Challenge the problem premise, cluster scope, and proposed target seam *before* locking a spec or germinating a seed. Decide whether to build as-is, reshape to the right altitude, fold/re-sequence, or cancel. |
| **Checkpoint 2** | **Pre-Dispatch Design & Addendum Gate** ([`dialectical-pump`](../dialectical-pump/SKILL.md) Stage 2/3 & [`orchestrate-swarm`](../orchestrate-swarm/SKILL.md) Gate A) | `@architect` / `@orchestrator` | Enforce finding codes `CRIT-WRONG-ALTITUDE` (`CRIT-NARROW-BANDAID` \| `CRIT-CONVOLUTED-BLOAT`). Reject task specs, RFCs, or `[DESIGN ADDENDUM]` proposals that either special-case one symptom or invent ungrounded abstraction layers. |
| **Checkpoint 3** | **Implementation & Independent Audit** (Gate B + Gate C in [`orchestrate-swarm`](../orchestrate-swarm/SKILL.md) & [`dialectical-pump`](../dialectical-pump/SKILL.md) Stage 4) | `@implementer` (Gate B) & `@auditor` (Gate C) | **Gate B**: Worker Deliverable Claim Bundle MUST include a concise `Altitude Framing` disclosure explaining why the change sits at the right systemic altitude. **Gate C**: Key 3 auditors actively inspect diffs alongside Pillar 6 against `CRIT-NARROW-BANDAID` and `CRIT-CONVOLUTED-BLOAT` (both code-level AND design-level) and run `vine audit reject` if unresolved. |

---

## 4. Gate B & Gate C Execution Templates

### Gate B: Required Worker Claim Bundle Section (`Altitude Framing & Changeset Minimalism`)
Every implementer Deliverable Claim Bundle must include:

```markdown
## 2.6. Altitude Framing & Changeset Minimalism (Balanced Equilibrium & Diff Pruning — Gate B)
- Target Seam & Lifecycle Invariant: <Exact owner / shared seam chosen, referencing any locked Problem Frame Packet>
- Sibling Callers Checked (Anti-Bandaid): <List of sibling paths / alternate inputs verified or covered by the same invariant>
- Restraint Justification (Anti-Bloat): <Why no speculative registries, extra wrappers, or hypothetical layers were added; concrete present callers >= 2 or direct local fix>
- Sibling Idioms & Diff Pruning (`prune-changeset`): <1–2 base siblings checked; unnecessary hunks/side-effects pruned honoring Audit-Resolution Guard; tests folded into existing suite; ceremony tags scrubbed; explicit `git add <file>` verified>
```

### Gate C: Key 3 Auditor Rejection Criteria (`CRIT-WRONG-ALTITUDE`)
Alongside Pillar 6 (Anti-Heuristic, overriding Pillar 3 Literal Fidelity), Key 3 `@auditor` sessions reject (`vine audit reject`) whenever:
- **`CRIT-NARROW-BANDAID`**: The diff patches one caller, flag, or case while leaving identical sibling callers, alternate entry points, or the upstream state owner vulnerable to the same failure (even if a literal narrow prompt only mentioned one caller).
- **`CRIT-CONVOLUTED-BLOAT`**: The diff introduces unrequested generic layers, factory/plugin indirection, pass-through wrappers, or speculative configuration knobs serving fewer than 2 concrete present callers without a verified lifecycle invariant.

---

## 5. Related Skills

- [`frame-problem`](../frame-problem/SKILL.md): Runs Checkpoint 1 during Phase 0 pre-build premise audit and design alignment.
- [`prune-changeset`](../prune-changeset/SKILL.md): Orthogonal post-seam gate enforcing sibling idiom conformity, hunk necessity (with Audit-Resolution Guard), side-effect trimming, test-suite folding, and explicit staging at Gate B, Gate C, and `garden review`.
- [`dialectical-pump`](../dialectical-pump/SKILL.md): Enforces Checkpoint 2 (`Gate A`) in Stages 2–3 and Checkpoint 3 (`Gate B` / `Gate C`) in Stage 4.
- [`orchestrate-swarm`](../orchestrate-swarm/SKILL.md): Binds Problem Frame Packets and Checkpoints 2–3 across dispatch, `[DESIGN ADDENDUM]` ratification, and Key 3 trunk weaving.
- [`plan-implementation`](../plan-implementation/SKILL.md): Anchors task seams and ownership globs to the verified altitude before parallel execution.
