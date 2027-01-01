---
name: dialectical-pump
description: "Drives empirical multi-perspective deliberation and synthesis across agent personas. Enforces the strict invariant that dialectical exchanges are NOT theatrical dialogue: every turn must be grounded in tool calls (reading file lines, executing tests, running benchmarks, checking git history). Operates across four sequential stages seeded by any Phase 0 frame-problem Problem Frame Packet: (1) Research & Understanding Doc with Codebase Idioms and Fact-Check Gate, (2) Product & System Architecture Design Doc (Gate A Anti-Heuristic & altitude-check Checkpoint 2 Design Gate), (3) Adversarial Design Review, (3.5) Pre-Plan Contract Skeleton Strand on epic/<slug>, and (4) Pre-Weave Six-Pillar Adversarial Code Audit Pump with Contract Immutability (The Third Key Gate: Shelfware, Gate B Decision-Mechanism, Altitude Framing & prune-changeset Changeset Minimalism Disclosure, Gate C Pillar 6 Anti-Heuristic overriding Literal Fidelity + altitude-check Checkpoint 3 + prune-changeset Checkpoint 2, Carcass Purge, Green Mirage elimination, and Delta Re-Pump). Triggers: 'dialectical pump', 'run dialectical pump', 'pump perspectives', 'triadic deliberation', 'adversarial code audit', 'code audit pump', 'pre-weave audit', 'literal fidelity audit', 'contract skeleton'."
---

# `dialectical-pump`: Grounded Multi-Persona Deliberation Engine

> **Thesis $\times$ Antithesis $\to$ Empirical Synthesis**  
> *The Dialectical Pump is an epistemic machine. It prevents hallucinated consensus, superficial approximations, and green mirages by forcing opposing personas to prove every assertion through real tool execution.*

---

## 1. The Core Invariant: Zero Theatrical Dialogue

> [!CAUTION] **STRICT PROHIBITION: Theatrical Dialogue is Rejected**
> A common failure mode in LLM roleplay is generating conversational chit-chat:  
> *"Persona A: I think we should use Redis! Persona B: I agree, but what about memory? Persona A: Good point!"*  
> **This is banned.**

Every turn taken by a persona in the Dialectical Pump must follow the **Empirical Grounding Protocol**:
1. **Tool Invocation**: Every claim must be substantiated by a tool call (`view_file`, `run_command("pytest ...")`, `time`, `git log -S ...`).
2. **Hard Evidence Citations**: Every critique must cite verifiable file paths, line numbers, symbols, and measured outputs—never vague impressions.

---

## 2. The Dialectical Stages & Contract Skeleton Ceremony

**Contract-First Trellis is the default ceremony mode** across Garden (`--no-trellis` opt-out applies only to trivial single-file tweaks): `RFD -> Trellis Discovery -> RFC -> Contract Skeleton Strand on epic/<slug> -> Implementation Plan -> Parallel Strands`.

```mermaid
flowchart TD
    subgraph DesignPhase["Design Dialectics (Pre-Implementation)"]
        Stage1["Stage 1: Grounded Research (understanding.md + Idioms + Fact-Check Gate)"]
        Stage15["Stage 1.5: Trellis Discovery (garden trellis discover/init)"]
        Stage2["Stage 2: Architecture & Design (design.md)"]
        Stage3["Stage 3: Adversarial Design Audit (audit_report.md)"]
        Stage35["Stage 3.5: Pre-Plan Contract Skeleton Strand on epic/slug"]
        Stage1 --> Stage15 --> Stage2 --> Stage3 --> Stage35
    end

    subgraph ImplementationPhase["Implementation Dialectics (Pre-Weave)"]
        Stage4["Stage 4: Adversarial Code Audit Pump (The Third Key Gate)"]
        Stage4A["4.1 Deliverable Claim Bundle (Thesis)"]
        Stage4B["4.2 Presumption of Guilt Audit (Antithesis)"]
        Stage4C["4.3 Remediation inside Strand (Synthesis)"]
        Stage4D["4.4 Delta Re-Pump Loop (Until 0 Findings)"]
        Stage4 --> Stage4A --> Stage4B --> Stage4C --> Stage4D
        Stage4D -.->|"Findings > 0"| Stage4B
    end

    Stage35 --> ImplementationPhase
    Stage4D -->|"0 Findings"| Weave["vine weave (Trunk Fast-Forward)"]
```

---

## 3. Stages 1–3.5: Pre-Implementation Deliberation & Skeleton Strand

- **Stage 1 (`understanding.md`)**: Inspect the seed's locked first-class Problem Frame Packet (`framing_status = "FRAMED"`, `frame_authority = "INTERACTIVE" | "AUTONOMOUS_DEFAULT"`, `frame_ref` / `frame_packet` from [`frame-problem`](../frame-problem/SKILL.md) and `altitude-check` Checkpoint 1), explore live files/tests, extract **Existing Codebase Idioms, Type Conventions & Test Patterns**, and pass the Fact-Check Gate (`test -f`, exact symbol signatures).
- **Stage 1.5 (Trellis Discovery)**: Run `garden trellis discover --json` and `garden trellis init` (`--no-trellis` only for trivial 1-file tweaks) to lock language, type checker, runtime schema library, `build_command`, `test_command`, and sealed paths into `vine.toml`.
- **Stage 2 (`design.md`)**: Architect (Thesis) -> Purist Auditor (Antithesis) -> DevEx Lead (Synthesis) enforcing **Gate A**: zero heuristic cutoffs/substring routing/canned templates/word blacklists (`CRIT-HEURISTIC-SPEC`), cohesive target module placement (applying the Placement Decision Rule and Anti-Grab-Bag Rule), and [`altitude-check`](../altitude-check/SKILL.md) **Checkpoint 2** (`CRIT-WRONG-ALTITUDE`: `CRIT-NARROW-BANDAID` | `CRIT-MONOLITH-ACCRETION` | `CRIT-CONVOLUTED-BLOAT`).
- **Stage 3 (`audit_report.md`)**: Forensic line-by-line review (`CRIT-01`, `CRIT-HEURISTIC-SPEC`, `CRIT-WRONG-ALTITUDE`, `CRIT-MONOLITH-ACCRETION`, `WARN-02`, `DOC-03`); clears only when **0 critical/blocker defects remain**.
- **Stage 3.5 (Contract Skeleton Strand on `epic/<slug>`)**: Provision `vine new task-<slug>-skeleton --parent epic/<slug>`, commit idiomatic public types, `UNIMPLEMENTED_CONTRACT` stubs, and red contract tests, run `garden trellis check --skeleton --json` and `vine submit --skeleton --seal "<globs>"`, pass Key 3 (`vine audit inspect` + `vine audit approve --evidence "..."`), and `vine weave` into `epic/<slug>` before [`plan-implementation`](../plan-implementation/SKILL.md).

*Full verbatim templates & step-by-step instructions: [references/stage_templates.md](references/stage_templates.md).*

---

## 4. Stage 4: Pre-Weave Adversarial Code Audit Pump (The Third Key Gate)

<CRITICAL>
The Presumption-of-Guilt Invariant:
The Adversarial Auditor approaches every deliverable presuming it IS disconnected shelfware, IS a heuristic hand-wave, DOES contain hollow mocks, DOES rely on loose partial assertions, and FAILS true fidelity until empirically disproven through tool execution.
</CRITICAL>

### Step 4.1: Deliverable Claim Bundle & Gate B Self-Prune
Implementers assemble a structured Claim Bundle (`1. Contract & Deliverables`, `2. Closed-Circuit Two-Point Diff`, `2.5. Decision & Transition Mechanisms`, `2.6. Altitude Framing & Changeset Minimalism`, `3. Test Evidence & Assertion Rigor`, `4. Changelog & Release Discipline`) and complete [`prune-changeset`](../prune-changeset/SKILL.md) Checkpoint 1 before `vine submit`:

```markdown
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
- Shared-File Reconciliation:
  - Overlapping Files: `shared_overlap_files` or merge-commit files touched (or `None`)
  - Sibling Upstream Changes Preserved: Upstream sibling commits/edits preserved across `vine sync` / merge (or `None`)
  - Zero-Clobber Verification: `git diff --cc` / test verification confirming zero dropped sibling logic and zero semantic conflicts (or `None`)
- Replacement Purge: Deleted legacy files/symbols/fallbacks, or locked `KEEP_TEMP` + sown sunset seed ID / `KEEP_BOTH` disposition (or `None`)
- Out-of-Scope Defects & Debt Spotted (Required): Out-of-scope bugs, failing tests, doc drift, multi-lifecycle monoliths, V1/V2 coexistence, or tech debt observed — Lead Orchestrator fixes or sows real items via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn), auto-draining `blazing`/`high`/`medium` and north-star seeds wave-by-wave while keeping `sunlight = "low"` debt as `SOWN` backlog unless intersecting an active strand, higher-priority goals are complete, or the operator requests a hygiene sweep (write `None` only when zero were observed)
```

### Step 4.2: Six-Pillar Forensic Audit (Gate C) & Contract Immutability
The independent `@auditor` runs `vine audit inspect <task_id>` (single-strand isolation; `--force` and `--weave` strictly banned; THE WORKER IS NOT THE AUDITOR) and verifies:
- **Pillar 0 (Changelog Gate)**: `CHANGELOG.md` updated under `## [Unreleased]` (unless `--allow-no-changelog`).
- **Pillar 1 (Closed-Circuit Two-Point Diff)**: Both Provider and live Consumer call-site modified (no shelfware unless contracted `[STAGED - NOT WIRED]`).
- **Pillar 2 (Holistic Integration & Zero Silent Mock Fallbacks)**: Real production state/I/O/errors; no hollow mocks, brittle string splits, swallowed exceptions, or silent mock fallbacks (`BLOCKER: MISSING_DEPENDENCY` required instead).
- **Pillar 3 (Literal Fidelity — Subordinate to Pillar 6)**: True fidelity without corner-cutting, except where Pillar 6 overrides a heuristic spec.
- **Pillar 4 (Replacement Purge — `CRIT-UNPURGED-LEGACY`)**: Key 3 `@auditor` MUST reject (`vine audit reject --defect CRIT-UNPURGED-LEGACY ...`) whenever any `DELETE`-disposition legacy path, dual-write shim, or fallback remains in the diff or untouched in base files (verify against Claim Bundle `## 2.6` `Replacement Purge` and any locked Phase 0 `Replacement Disposition`).
- **Pillar 5 (Structural Assertion Rigor & Risk-Driven Testing)**: Complete equality (`assert actual == expected`) + negative controls + boundary cases strictly for tests guarding real runtime behavior or wire/schema/security contracts; never demand tests for non-behavioral edits (help text, descriptions, comments, docs, formatting, compiler-checked renames) or ask to tighten prose-policing tests (reject prose-policing, proof-of-edit, constant-mirroring, and mock-call echo tests as `CRIT-TEST-BLOAT`).
- **Pillar 6 (Anti-Heuristic, `altitude-check` Checkpoint 3 & `prune-changeset` Checkpoint 2 — Overrides Pillar 3 Literal Fidelity)**:
  - Reject (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`) arbitrary cutoffs/thresholds, word/substring control-flow matching, canned templates, or static word-blacklist pseudo-gates.
  - Reject wrong-altitude patches (`CRIT-NARROW-BANDAID` / `CRIT-MONOLITH-ACCRETION` / `CRIT-CONVOLUTED-BLOAT`, honoring the non-contradiction boundary that cohesive sibling extraction from multi-lifecycle files is required while generic grab-bag modules are rejected) and verify any Phase 0 [`frame-problem`](../frame-problem/SKILL.md) Break-It Test Recipe.
  - Enforce [`prune-changeset`](../prune-changeset/SKILL.md) against 1–2 base siblings (`CRIT-INVENTED-PATTERN`, `CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`, `CRIT-TEST-BLOAT`, `CRIT-HYGIENE-DRIFT`) while strictly honoring the **Audit-Resolution Guard** (check prior `vine audit` rejections, `--seal` paths, locked `frame-problem` packets, and `gh api` comments first).
  - Enforce **Merge-Reconciliation Integrity** whenever `shared_overlap_files` or merge commits appear in `vine audit inspect` (`git diff --cc` and `upstream_commits_since_fork`): reject **`CRIT-SIBLING-CLOBBER`** (merge resolution silently dropped or reverted an upstream sibling change) and **`CRIT-SEMANTIC-CONFLICT`** (mechanically clean merge introduces a logical/semantic conflict across shared files or subsystems).
- **Contract Immutability (`epic/<slug>`)**: Child strands MUST NOT alter exported signatures or weaken Stage 3.5 contract tests without an approved `docs/addenda/addendum_<topic>.md`.

### Step 4.3–4.4: Delta Re-Pump & Gate Clearance
- **Rejection (Fast Path)**: `vine audit reject <task_id> --auditor <name> --ticket <hex> --reason "<defects>" --listen` -> worker remediates inside strand -> `vine submit` -> auditor checks `git diff <audit_commit>...HEAD` + full `vine gate` until **0 open defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`) remain** in scope (unused imports, lock bugs, edge cases, and stale comments MUST reject and be fixed before weave; reserve `INFO` strictly for factual observations requiring zero code change).
- **Approval (`--evidence` Mandate)**: `vine audit approve <task_id> --auditor <name> --ticket <hex> --evidence "<files, provider->consumer call-sites, negative controls>" --listen` (Auditor NEVER weaves; report MUST include the required `Out-of-Scope Defects & Debt Spotted` section — write `None` only when zero were observed). Lead Orchestrator runs `vine weave` and follows the **Auto-Drain Follow-Up Rule (Priority-Tiered)**: keep Key 3 strict on **in-diff defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`; reserve `INFO` strictly for zero-code-change observations)**; fix or sow every real out-of-scope bug, failing test, doc drift, monolith, V1/V2 coexistence, or tech debt via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn); auto-frame (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode) and immediately auto-drain `blazing`, `high`, `medium`, and north-star-relevant follow-up seeds wave-by-wave (pause only for genuinely irreversible/destructive changes, unclear product direction, or explicit operator check-ins); keep `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog unless it directly intersects a file or subsystem touched in an active strand, all higher-priority north-star goals and optimizations are complete, or the operator explicitly asks for a hygiene sweep.

*Full Claim Bundle template, Pre-Submit Checklist, Six-Pillar checklists, Delta Re-Pump sequence diagram, and Auditor Discipline rules: [references/audit_rubric.md](references/audit_rubric.md).*

---

## 5. Output Artifacts & Reference Index

1. `understanding.md` (Stage 1), `design.md` (Stage 2), `design_audit_report.md` (Stage 3), committed Contract Skeleton & Red Tests on `epic/<slug>` (Stage 3.5), and `code_audit_report.md` (Stage 4).
2. Proceed to [`orchestrate-swarm`](../orchestrate-swarm/SKILL.md) for trunk weaving.

- [references/stage_templates.md](references/stage_templates.md): Detailed Stage 1–3.5 playbooks, idioms checklist, and Contract Skeleton sequence diagram.
- [references/audit_rubric.md](references/audit_rubric.md): Full Deliverable Claim Bundle template, Gate B self-prune checklist, Six-Pillar audit checklists, Contract Immutability, and Delta Re-Pump Loop.
