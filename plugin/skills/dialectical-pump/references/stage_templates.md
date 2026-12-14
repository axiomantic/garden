# Dialectical Pump: Stages 1–3.5 Detailed Playbooks & Templates

> Reference companion to [`../SKILL.md`](../SKILL.md). Contains the complete verbatim Stage 1 (Research & `understanding.md`), Stage 1.5 (Trellis Discovery), Stage 2 (`design.md`), Stage 3 (`audit_report.md`), and Stage 3.5 (Pre-Plan Contract Skeleton Strand on `epic/<slug>`) procedures.

## Stage 1: Grounded Research & Fact-Check Gate

### Step 1.1: Research Plan Formulation
The triadic personas inspect the assignment (including any locked Phase 0 **Problem Frame Packet** from [`frame-problem`](../../frame-problem/SKILL.md) and its `altitude-check` Checkpoint 1 verdict) and agree on the empirical questions:
- What are the existing invariants in the codebase?
- What dependencies and protocols exist?
- What test suites cover this subsystem?
- Which sibling callers, competing writers, and failure traps were identified in `A0`, `B`, and `C`?

### Step 1.2: Codebase Exploration
Workers read actual files, verify test suites, and map domain structures.

### Step 1.3: Generate Understanding Document (`understanding.md`)
The triad synthesizes their findings into `understanding.md` containing:
- Domain Glossary & Invariants.
- **Existing Codebase Idioms, Type Conventions & Test Patterns**:
  - *Naming Conventions*: Module, type, procedure/function, and variable casing conventions (e.g. `camelCase` procs vs `PascalCase` types in Nim; `snake_case` in Python/Rust; private symbol prefixes).
  - *Error-Handling Styles*: Result types (`Result[T, E]`), optional types (`Option[T]`), error return codes, or language-specific exception hierarchies.
  - *Header, Type & Module Layout*: How public types, constants, interfaces, and exported symbols are structured across files.
  - *Test Harness & Assertion Patterns*: Test runner conventions (`unittest`, `tripwire`, `pytest-tripwire`), golden file strategies, and negative control idioms.
- Data Flow Diagrams.
- Identified Constraints & Technical Debt.

### Step 1.4: The Strict Fact-Check Gate
Before proceeding to design, a dedicated Auditor persona audits `understanding.md`:
- Every file reference must exist (`test -f <path>`).
- Every function signature cited must match reality.
- If any claim is ungrounded or fabricated, the pump repeats Step 1.2 until 100% verified.

---

## Stage 1.5: Contract-First Trellis Capability Discovery (Default)

Before entering architectural design (`design.md`), discover concrete repository language, type checker, runtime schema library, build/test commands, and sealed contract globs deterministically via Trellis:
```bash
garden trellis discover --json
# Populate missing [verification] and [contracts] in vine.toml if not yet configured:
garden trellis init
```
Ground Stage 2 type definitions and Stage 3.5 stubs strictly in the discovered `contract_primitive` and `build_command` (e.g., `nim check` + `typeof(proc)` for Nim, `mypy`/`pyright` + `pydantic`/`typing.Protocol` for Python, `tsc --noEmit` + `zod` for TypeScript, `cargo check --tests` + `trait` for Rust, `go test -run=^$` + `interface` for Go). Pass `--no-trellis` only when the operator explicitly opts out for a trivial single-file tweak.

---

## Stage 2: Architecture & System Design (`design.md`)

Once research is fact-checked, the pump shifts to product and technical design:

### Step 2.1: The Thesis (Systems Architect)
The Systems Architect proposes the macro architecture:
- Module decomposition adhering to discovered codebase idioms, the Placement Decision Rule (extend a single-lifecycle owner, or create a cohesive sibling module with thin call-site wiring instead of appending to a multi-concern file), and the Anti-Grab-Bag Rule (name new modules after the concrete domain or lifecycle they own).
- Data structures and wire formats.
- Concurrency model and lifecycle states.

### Step 2.2: The Antithesis (Purist Auditor)
The Purist Auditor stress-tests the proposal against concrete failure modes:
- Concurrency race conditions: "What happens if process A dies between lines X and Y?"
- Resource leaks: "Where are file descriptors closed during exception unwinding?"
- Backwards compatibility: "Does this break existing configs or CLI arguments?"

### Step 2.3: The Synthesis (DevEx & Implementation Lead)
The DevEx Lead resolves the dialectic:
- Eliminates unnecessary abstractions that create ergonomics drag.
- Hardens the API contracts: specifies exact public types, headers/interfaces, exported procedure/function signatures, and contract test cases adhering to discovered idioms.
- Enforces **Gate A (Design & Spec Anti-Heuristic + Altitude Gate)**:
  - Ensures `design.md` never prescribes arbitrary "sufficiency" thresholds, magic count/score/hop cutoffs, word/substring/prefix matching to classify intent or decide control flow where structural AST/type/schema/state-machine/model evaluation belongs, hardcoded canned templates, or static word-blacklist pseudo-gates (`CRIT-HEURISTIC-SPEC`).
  - Explicitly runs [`altitude-check`](../../altitude-check/SKILL.md) (**Checkpoint 2**) against any locked [`frame-problem`](../../frame-problem/SKILL.md) Problem Frame Packet: verifies cohesive target module placement (zero monolith accretion or generic grab-bag modules) and confirms the design avoids narrow single-caller bandaids (`CRIT-NARROW-BANDAID`), multi-concern file accretion (`CRIT-MONOLITH-ACCRETION`), and speculative abstraction layers (`CRIT-CONVOLUTED-BLOAT`).
- Produces the ratified **`design.md`**.

---

## Stage 3: Adversarial Review & Audit Report

### Step 3.1: Forensic Audit Inspection
An Auditor persona performs a line-by-line inspection of `design.md` against single-source truth, ISO standards, and **Gate A (Anti-Heuristic & Altitude Design/Spec Gate)**, generating **`audit_report.md`**:
- Defect codes: `CRIT-01`, `CRIT-HEURISTIC-SPEC`, `CRIT-WRONG-ALTITUDE` (`CRIT-NARROW-BANDAID` | `CRIT-MONOLITH-ACCRETION` | `CRIT-CONVOLUTED-BLOAT`), `WARN-02`, `DOC-03`.
- Any design section, contract, or task spec that prescribes heuristic hand-waves (`CRIT-HEURISTIC-SPEC`) or fails `altitude-check` Checkpoint 2 (`CRIT-NARROW-BANDAID`, `CRIT-MONOLITH-ACCRETION`, or `CRIT-CONVOLUTED-BLOAT`) is rejected back to Stage 2 before entering Stage 3.5 or Stage 4.
- Root cause analysis.
- Specific non-prescriptive recommendation options.

### Step 3.2: Remediation & Resolution
The triad meets to address every finding in `audit_report.md`:
- For each defect code: select an option, update `design.md`, and record the resolution in the audit report.
- The gate only clears when **0 critical or blocker defects remain open**.

---

## Stage 3.5: Pre-Plan Contract Skeleton Strand on `epic/<slug>`

Before authoring `implementation_plan.md` and dispatching parallel workers, the Triad commits the idiomatic public contracts, callable stubs, and red contract tests onto the feature integration branch `epic/<slug>`:

```mermaid
sequenceDiagram
    autonumber
    participant A as Architect (Lead)
    participant S as Skeleton Strand (epic/slug)
    participant V as Auditor (Key 3)
    participant P as Implementation Plan (Stage 4)

    A->>S: vine new task-<slug>-skeleton --parent epic/<slug>
    Note over S: Commit idiomatic types, headers & callable stubs (UNIMPLEMENTED_CONTRACT)
    Note over S: Commit red contract test suites (asserting contract compliance)
    S->>V: vine submit --skeleton (evaluates Keys 1 & 2)
    Note over V: vine audit inspect task-<slug>-skeleton
    V->>S: vine audit approve --ticket <hex> --evidence "<files, types, red tests>"
    Note over S: Lead Orchestrator runs vine weave into epic/<slug>
    S->>P: Stage 4 anchors implementation_plan.md to committed skeleton files & lines
```

### Step 3.5.1: Provision the Skeleton Strand
```bash
vine new task-<slug>-skeleton --parent epic/<slug>
```
*Creates the feature integration branch `epic/<slug>` if not already present, isolating foundational contracts from canonical `main`.*

### Step 3.5.2: Commit Idiomatic Contracts & Red Stubs
Inside the strand, the Architect implements:
1. **Public Types & Interfaces**: Concrete types, enums, structs/objects matching the discovered idioms from Stage 1 and Stage 2.
2. **Exported Callable Stubs**: Exported procedures/functions that compile cleanly but return an explicit `UNIMPLEMENTED_CONTRACT` defect or error code (or throw a structured `NotImplementedDefect` / exception).
3. **Red Contract Test Suites**: Rigorous contract tests that call the exported stubs. Under test execution, these tests must run and fail deterministically with `UNIMPLEMENTED_CONTRACT` (proving that tests genuinely invoke the contract and do not pass vacuously).

### Step 3.5.3: Submit and Audit the Skeleton Strand
- The worker executes `garden trellis check --skeleton --json` and `vine submit --skeleton --seal "<contract_globs>"` (evaluating Key 1 merge-tree, Key 2 contract skeleton fail-on-stub execution, and sealing contract globs against unapproved drift).
- The Adversarial Auditor runs `vine audit inspect task-<slug>-skeleton` to forensic-check type signatures and error semantics against `design.md`.
- Upon verification, the auditor ratifies Key 3 (evidence-bound approval without weaving):
  ```bash
  vine audit approve task-<slug>-skeleton --auditor <auditor_name> --ticket <hex> --evidence "Committed idiomatic types in src/types.nim, stubs in src/api.nim, and red contract tests in tests/test_contract.nim" --listen
  ```
- The Lead Orchestrator then weaves the verified skeleton into `epic/<slug>`:
  ```bash
  vine weave
  ```

Proceed to [`plan-implementation`](../../plan-implementation/SKILL.md) to author `implementation_plan.md` anchored to the committed skeleton symbols, and spawn parallel worker strands branching off `--parent epic/<slug>`.
