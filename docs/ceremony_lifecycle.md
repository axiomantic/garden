# Garden Ceremony Lifecycle Specification

> **End-to-End Multi-Agent Swarm Governance & Execution Protocol**  
> *A normative specification defining the 6 sequential phases of the Garden swarm lifecycle, quality gates, and sovereign session bootstrapping.*

---

## 1. Lifecycle Overview & Phase Sequence

Garden governs autonomous AI coding swarms through 6 sequential, deterministic phases. Phases must execute in order; skipping phases or inverting their order is strictly prohibited.

```mermaid
flowchart TD
    Phase0["Phase 0: frame-problem & Intake Gate<br/>(Premise Audit, altitude-check Ckpt 1, Cluster Check)"]
    Phase1["Phase 1: choose-personas<br/>(Triad Balancing & garden-swarm.json)"]
    Phase2["Phase 2: launch-workers<br/>(10-Backtick Prompt Cards & Session Bootstrapping)"]
    Phase3["Phase 3: dialectical-pump<br/>(Stage 1 Research ➔ Stage 2 Design + Gate A ➔ Stage 3 Audit)"]
    Phase4["Phase 4: plan-implementation<br/>(Master Scheduling, Fencing Locks & Strands)"]
    Phase5["Phase 5: orchestrate-swarm<br/>(Redis Dispatch, Gate B/C altitude-check & prune-changeset, Weave)"]

    Phase0 --> Phase1 --> Phase2 --> Phase3 --> Phase4 --> Phase5
```

---

## 2. Phase 0: Pre-Build Problem Framing (`frame-problem`), Project Intake & Swarm Calibration

### Pre-Build Premise Audit & Alignment (`frame-problem` + `altitude-check` Checkpoint 1)
For non-trivial implementation, refactoring, or architectural design work, run [`frame-problem`](../skills/frame-problem/SKILL.md) before intake decomposition or planning (bypassed only for pure doc/cosmetic 1-line edits with zero runtime, state, or contract impact):
1. Run a silent multi-source evidence pass across `.garden/seeds/*.toml`, `ROADMAP.md`, docs, live code/AST callers, git archaeology, and `garden trellis discover`, plus [`altitude-check`](../skills/altitude-check/SKILL.md) Checkpoint 1.
2. Print the plain-English walkthrough (`A0, A–D`) in chat before Question 1, align one question at a time (`Q1` confirming `A0` premise validity & disposition), and lock the **Problem Frame Packet**.
3. Bind the Problem Frame Packet into `dialectical-pump` (`Gate A`), `plan-implementation`, worker Claim Bundles (`Gate B` `Altitude Framing`), and Key 3 audits (`Gate C` `CRIT-NARROW-BANDAID` / `CRIT-CONVOLUTED-BLOAT` + Break-It Test verification).

### Fast-Path Check (First-Look Invariant)
Before presenting any configuration questions or prompting the operator, the Lead Orchestrator MUST execute:
```bash
rhizo who --all --json
```
- **If active, healthy standing top-level/`tmux` workers exist on the cluster (`prompts` / `tmux` mode)**:
  1. Skip swarm setup and persona quizzes entirely.
  2. Latch directly onto the existing online standing workers (`@worker-1`, `@worker-2`, ...).
  3. Proceed immediately to Phase 3 (Dialectical Pump / Task Breakdown) or Phase 5 (Task Dispatch).
  *(Note: In `subagents` mode, active-fleet reuse applies only to standing top-level/`tmux` sessions — never recycle prior-task subagents across new tasks or new Key 3 audits.)*

### Cold-Start Intake Protocol (Zero Active Workers Only)
If and only if no active cluster workers exist, the session conducts a streamlined **Single-Question Intake Interview**:
- The coding harness is auto-detected from the environment (`ANTIGRAVITY_APP_DIR` $\to$ Antigravity IDE, `CLAUDE_CODE` $\to$ Claude Code CLI, `OPENCODE_SESSION_ID` $\to$ OpenCode, `CODEX_SESSION_ID` $\to$ Codex, `PI_SESSION_ID` $\to$ Pi).
- The orchestrator presents options combining swarm shape and the detected harness:
  - *Option 1 (Recommended)*: Multi-Agent Swarm: Balanced Triad in <Detected Harness> (Architect, Auditor, DevEx Lead).
  - *Option 2*: Multi-Agent Swarm: Focused Duo in <Detected Harness> (Implementer, Auditor).
  - *Option 3 (Deprioritized)*: Single-Agent Inline (Execute sequentially within current chat; strongly discouraged for code edits to preserve orchestrator context for governance).
  - *Option 4*: Custom Swarm (Operator specifies roles).

> [!CRITICAL]
> **Capability-Aware Worker Modes & Opaque Subagent Prohibition**:
> On cold starts (`execution_mode = "auto"`), Garden matches worker execution to harness visibility and chat steerability:
> - **Antigravity IDE & OpenCode Desktop (`subagents` default)**: Fresh, task-scoped drillable child sessions (`invoke_subagent` with clickable `conversation://<id>` links, or OpenCode sidebar child sessions) following the full worker procedure (fresh `rhizo name` + `rhizo open`, explicit `--agent <name>`, 1:1 Vine strand `vine new`, `vine submit`, independent Key 3 audit by a separate fresh `@auditor` subagent).
> - **Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene)**: In `subagents` mode, NEVER reuse a subagent across different tasks or across different Key 3 audits — always spawn a fresh `invoke_subagent` with a fresh `rhizo name` per task and per Key 3 audit to keep context small and unpolluted. Restrict `send_message` strictly to same-task follow-ups (e.g., mid-task clarification or Key 3 Delta Re-Pump on that exact rejected strand), and deregister completed handles via `rhizo close <name>`.
> - **Codex CLI in `tmux` (`tmux` default) & opt-in CLI**: `garden launch --tmux` spawns one `tmux` window per worker pointing at `/tmp/garden-<project>/<worker>.md`.
> - **Codex Desktop & non-`tmux` CLI (`prompts` default)**: Top-level interactive sessions bootstrapped via 10-backtick prompt cards.
> Opaque, non-interactive CLI subagents (such as headless `Task` calls where the user cannot drill in and chat) remain STRICTLY PROHIBITED as cluster swarm workers.

> [!CRITICAL]
> **Session Default Models**:
> Swarm workers operate in sovereign sessions and inherit whatever foundation model is active in that window/tab. Standalone model pairing questionnaires are strictly prohibited. Prompt cards specify `Model: Session Default (active in window/tab)`.

---

## 3. Phase 1: Persona Formulation & Balancing (`choose-personas`)

Analyzes the repository context, tech stack, and task requirements to configure a balanced triad of complementary personas with opposing priorities:

1. **Systems Architect (`@architect`)**: Focuses on correctness, clean abstractions, backwards compatibility, and API stability.
2. **Adversarial Auditor (`@auditor`)**: Focuses on failure modes, race conditions, edge cases, regression risks, and security vulnerabilities.
3. **DevEx & Implementation Lead (`@implementer`)**: Focuses on implementation velocity, ergonomically simple code, test suite execution, and clean documentation.

Outputs the ratified configuration to `garden-swarm.json`.

---

## 4. Phase 2: Session Bootstrapping (`launch-workers`)

Generates distinct, copy-pasteable bootstrap prompts for each worker session:

1. Wraps each prompt card in **10 backticks** (` ``````````markdown `) to guarantee that coding harnesses render the block as clean, unrendered raw markdown.
2. Instructs the operator:
   ```text
   1. Open X terminal tabs or windows in your detected coding harness.
   2. Copy the raw block inside each 10-backtick pre block below and paste it into its corresponding session.
   3. Once pasted, tell me here (or I will automatically detect them online via rhizo who).
   ```
3. Arms the orchestrator presence (`rhizo open <project>-orchestrator`).
4. Verifies cluster heartbeat readiness via `rhizo who --json` before proceeding.

---

## 5. Phase 3: Empirical Dialectical Pump (`dialectical-pump`)

Drives multi-perspective deliberation across workers. Roleplay without empirical tool grounding is strictly prohibited:

- **Stage 1: Grounded Research & Understanding**: Workers read code, ASTs, and git history to produce `docs/research_and_understanding.md`. Verified by an automated Fact-Check Gate (`docs/fact_check_report.md`).
- **Stage 2: Product & System Architecture Design**: The Architect drafts `docs/design.md`.
- **Stage 3: Adversarial Design Review & Audit**: The Auditor stress-tests the design, identifies gaps, and produces `docs/audit_report.md`. Any discrepancies require formal resolution before proceeding.

---

## 6. Phase 4: Ceremonial Master Implementation Planning (`plan-implementation`)

Authors `implementation_plan.md` mapping:
1. Exact task distribution across personas.
2. Distributed locking schedules via Rhizo monotonic fencing tokens.
3. Workspace virtualization via Vine Rift Copy-on-Write strands.
4. Dynamic markdown task checklists synchronized with native coding harness To-Do tracking.
5. Emergent Design Addendum Protocol (`addendum_<topic>.md`).

---

## 7. Phase 5: Live Conductor & Swarm Orchestration (`orchestrate-swarm`)

The Lead Orchestrator governs execution:
- Dispatches tasks over the Rhizo Redis bus (`rhizo send`, `rhizo enqueue`).
- Workers autonomously claim tasks, provision isolated Vine strands (`vine new <id>`), and implement code.
- Before `vine submit`, workers execute [`prune-changeset`](../skills/prune-changeset/SKILL.md) Checkpoint 1 (**Gate B** pre-submit self-prune across the 5 Minimalism Lenses, honoring the Audit-Resolution Guard, checking sibling `git merge-tree --write-tree`, staging explicitly via `git add <file>`, and disclosing `## 2.6. Altitude Framing & Changeset Minimalism`).
- Workers verify changes against Keys 1 & 2 (`vine gate` / `vine submit`).
- An independent `@auditor` enforces Key 3 (**Gate C** Six Pillars + `altitude-check` Checkpoint 3 + `prune-changeset` Checkpoint 2 against `CRIT-INVENTED-PATTERN`, `CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`, `CRIT-TEST-BLOAT`, `CRIT-HYGIENE-DRIFT`, honoring the Audit-Resolution Guard) via `vine audit inspect` and `vine audit approve`/`reject`.
- For standalone branch/PR or deep codebase reviews, `garden review` enforces `prune-changeset` Checkpoint 3 across Wave 1 discovery lenses (`reviewer-systems`, `reviewer-api-purge`, `reviewer-verification`) and Wave 2 `Gate 4` (`Minimal-Fix, Zero-API-Creep & prune-changeset Minimalism Check`).
- Lead Orchestrator executes fast-forward trunk merges (`vine weave`) and acknowledges tasks (`rhizo ack`).
- Lead Orchestrator arms its background listener at the end of every turn (in CLI subprocess harnesses) to await worker gate reports.
