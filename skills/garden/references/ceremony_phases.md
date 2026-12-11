# Garden Ceremony Phases: Detailed Playbooks & Intake Protocols

> Reference companion to [`../SKILL.md`](../SKILL.md). Contains the complete Phase 0–5 ceremony workflow, Intelligent Concierge Protocol, Adaptive Swarm On-Ramp, Cold-Start Intake Interview, and Pre-Submit Auditor Registration Invariant.

## The End-to-End Ceremony Workflow

### Ceremony Tiers (`light` | `standard` | `epic/trellis`)
Choose the lightest ceremony tier that matches change scope while preserving Three-Key safety:

| Tier | Scope | Ceremony & Execution Flow |
| :--- | :--- | :--- |
| **`light`** | Small 1-file fixes, release bumps, doc/config updates | Lightweight `frame-problem` (or 1-line doc/cosmetic bypass), single worker in 1 Vine strand (`--no-trellis`), Gate B self-prune + Gate C Key 3 audit; skip RFD/RFC pump & epic skeleton. |
| **`standard`** | Multi-file features or bugfixes | Phase 0 `frame-problem` + `altitude-check` Checkpoint 1, single or duo workers, `garden trellis discover`/`init`, Gate A/B/C, and `prune-changeset`. |
| **`epic` / `trellis`** | Architectural shifts, new subsystems, cross-cutting migrations | Full Dialectical Pump (RFD/RFC/Audit), Stage 3.5 Contract Skeleton Strand on `epic/<slug>` (`vine submit --skeleton --seal`), parallel child strands with disjoint `--own` globs, Three-Key Gate + `vine weave`. |

Execute phases sequentially within the selected tier. Never skip phases or invert the order.

| Phase | Sub-Skill / Step | Action | Quality Gate to Proceed |
| :--- | :--- | :--- | :--- |
| **Phase 0** | [`frame-problem`](../../frame-problem/SKILL.md) + [`altitude-check`](../../altitude-check/SKILL.md) + **Intake Gate** | Silent multi-source premise audit, Checkpoint 1 altitude check, `A0, A–D` walkthrough, Q1 `A0` alignment & Problem Frame Packet lock (bypassed only for trivial 1-line doc/cosmetic edits), then fast-path check (`rhizo who --json`) or single-question harness intake via `ask_question`. | Problem Frame Packet locked (or 1-line doc/cosmetic bypass declared) and active workers confirmed or operator submits routing choice. |
| **Phase 1** | [`choose-personas`](../../choose-personas/SKILL.md) | Synthesize swarm configuration reflecting detected harness and chosen shape (zero on-disk JSON). | Swarm roles ratified. |
| **Phase 2** | [`launch-workers`](../../launch-workers/SKILL.md) | Output 10-backtick raw markdown prompt cards and numbered session instructions. | `rhizo who --json` confirms 100% of workers active & listening. |
| **Phase 3** | [`dialectical-pump`](../../dialectical-pump/SKILL.md) | Grounded triadic deliberation seeded from Problem Frame Packet: Stage 1 research (extracting idioms), **Stage 1.5 Trellis capability discovery** (`garden trellis discover`), Stage 2 design, Stage 3 adversarial audit (**Gate A** Anti-Heuristic + [`altitude-check`](../../altitude-check/SKILL.md) Checkpoint 2 `CRIT-NARROW-BANDAID` / `CRIT-CONVOLUTED-BLOAT`), and **Stage 3.5 Pre-Plan Contract Skeleton Strand** on `epic/<slug>` (`vine submit --skeleton --seal`). | Zero open `CRIT` or `BLOCKER` defects in `audit_report.md` and contract skeleton committed. |
| **Phase 4** | [`plan-implementation`](../../plan-implementation/SKILL.md) | Author master implementation plan bound to Problem Frame Packet and committed skeleton symbols on `epic/<slug>`, locking schedules, parallel strands (`--parent epic/<slug>`), and test-suite folding targets per [`prune-changeset`](../../prune-changeset/SKILL.md). | Complete `implementation_plan.md` with task-locking matrix, Altitude Framing bounds, disjoint `--own` test/module globs, and Contract Immutability. |
| **Phase 5** | [`orchestrate-swarm`](../../orchestrate-swarm/SKILL.md) + [`prune-changeset`](../../prune-changeset/SKILL.md) | Main-chat governor: Gate A dispatch check, heartbeat monitoring, Closed-Circuit, Gate B (`Decision Mechanisms` + `Altitude Framing & Changeset Minimalism` Claim Bundle, pre-submit self-prune, explicit `git add <file>`) & Gate C Key 3 (`Pillar 6` + [`altitude-check`](../../altitude-check/SKILL.md) Checkpoint 3 + [`prune-changeset`](../../prune-changeset/SKILL.md) 5 Minimalism Lenses) verification, trunk weaving. | All plan tasks woven via `vine weave` after passing Three-Key Gate (Mechanical, Semantic, Adversarial Audit). |

---

### Phase 0: Pre-Build Problem Framing (`frame-problem`), Interactive Intake & Swarm Calibration

#### Step -1: Pre-Build Premise Audit & Altitude Framing (`frame-problem` + `altitude-check` Checkpoint 1)
Before planning, writing code, or decomposing a non-trivial feature, refactor, or architecture change (unless a **Problem Frame Packet** is already locked in the active session):
- Run [`frame-problem`](../../frame-problem/SKILL.md): perform the silent multi-source evidence pass against `HEAD` + [`altitude-check`](../../altitude-check/SKILL.md) Checkpoint 1, print the plain-English walkthrough (`A0, A–D`), align Q1 on `A0` (plus any remaining open behavior questions one at a time), and lock the **Problem Frame Packet**.
- **Trivial 1-Line Bypass**: Pure typo, formatting, comment, or documentation-only edits with zero runtime, state, cache, or contract impact may bypass with `Problem Frame Bypass: doc/cosmetic-only edit; zero runtime, state, or contract impact.`
- Bind the locked Problem Frame Packet downstream into `dialectical-pump` (Gate A), `plan-implementation`, worker Claim Bundles (`Gate B`), and Key 3 audits (`Gate C`, including Break-It entry-point verification).

#### The Intelligent Concierge Protocol (`garden: <prompt>`)
When the operator prefixes a request with `garden: <prompt>` (or directs a feature, refactor, or project task to Garden):
The orchestrator MUST NOT immediately write code, edit files, or unilaterally launch massive multi-file changes.
Instead, it acts as an **Intelligent Intake Concierge**:

0. **Fast-Path Check for Pre-Authorized Directives & Active Swarm**:
   - **Pre-Authorized Directives & Autonomous Dispatch**: If the operator instructs "work on this with your workers" (or similar delegation phrases), or whenever active cluster workers already exist on the Rhizo cluster (`rhizo who`), the Orchestrator MUST NOT stop to ask routing questions. It is fully pre-authorized to act! It must immediately break down work, provision isolated Vine strands (`vine new <task>`), and dispatch directly over Rhizo (`rhizo send`) or enqueue to work queues (`rhizo enqueue`).
   - **Project-Scoped Fleet Mandate & Anti-Hijacking Invariant**: Workers assigned to a named project belong exclusively to that project. Cross-project worker hijacking is strictly prohibited by default. When online workers exist FOR THIS PROJECT (or in the unassigned pool: project 'unassigned'/'default' or tagged 'pool'/'float'/'shared'), dispatch or repurpose existing workers over Rhizo (`rhizo send` / `garden repurpose`). If only workers belonging to other named projects are online and no unassigned workers are available, the orchestrator MUST NOT hijack foreign workers; it MUST bootstrap dedicated workers for the project via prompt cards (`garden prompts` / `garden launch`).
   - **Mandatory `ask_question` Tool Discipline**: Only during a true cold start with 0 cluster workers online for this project and no explicit delegation directive may the orchestrator solicit routing input. In that case, the orchestrator MUST invoke the interactive `ask_question` tool. Dumping numbered multiple-choice lists (1, 2, 3) or raw option text directly into the chat stream is STRICTLY PROHIBITED.

1. **Evaluate Request Scope & Blast Radius (Cold Start Only)**:
   - **High Complexity / Architectural Shifts / New Subsystems / Multi-File Migrations**: The request impacts foundational contracts, multiple modules, or shared abstractions. Requires empirical research, RFC design, adversarial review, and parallel strand isolation. Recommend **Option 1**.
   - **Medium Complexity / Well-Defined Features / Self-Contained Deliverables**: The scope is clear, boundaries are known, and it can be implemented without a 3-stage dialectical design cycle. Recommend **Option 2**.
   - **Low Complexity / Single-File Fixes / Documentation / Scratch Tweaks**: Even for single-file fixes or small tweaks, Single-Worker Direct Dispatch (`rhizo send` to 1 worker in a dedicated Vine strand) is strongly preferred to keep the orchestrator context window dedicated to planning and governance. Recommend **Option 2 (Single-Worker Dispatch)** or **Option 3 (Inline Execution - Non-Code / Scratch Only)**.

2. **Present Interactive Triage Modal (`ask_question`)**:
   The orchestrator invokes `ask_question` with 3 mutually exclusive options clearly explaining the tradeoffs:
   - **Option 1 (Full Ceremony - RFE ➔ RFD ➔ RFC ➔ Contract Skeleton Strand ➔ Swarm)**:
     *Scope*: Architectural shifts, new subsystems, major refactors, or cross-cutting migrations.
     *Process*: Sows the idea as a persistent roadmap seed (`garden plant`), authors the Research/RFD (extracting codebase idioms), System Architecture/RFC (defining exact types & interfaces), and Adversarial Audit documents, commits the Pre-Plan Contract Skeleton Strand on `epic/<slug>` with red contract tests, schedules monotonic locks and isolated Vine strands, and writes worker prompts to `/tmp/garden-<project>/`.
   - **Option 2 (Direct Swarm Dispatch)**:
     *Scope*: Well-defined, self-contained features, bugfixes, or bounded deliverables (including small or single-file changes via Single-Worker Direct Dispatch).
     *Process*: Bypasses heavy research/design documentation; enqueues tasks straight to cluster work queues (`rhizo enqueue queue:<project>:tasks`) or dispatches directly to active workers (`rhizo send <worker>`).
   - **Option 3 (Inline Execution - Strongly Deprioritized / Non-Code Only)**:
     *Scope*: High-level planning, architectural analysis, design discussions, or non-code scratch inspection.
     *Process*: Strongly discouraged for code implementation. The orchestrator context window must remain dedicated to high-level planning, analysis, and governance. Even for small or single-file code changes, Single-Worker Direct Dispatch is strongly preferred. Direct inline coding in the orchestrator is strictly deprioritized.

3. **Execution Branching**:
   - **If Option 1 selected**: Run `garden plant "<prompt>"`, then proceed to Cold-Start Swarm Calibration / Phase 1 `choose-personas` (or attach to active swarm via Fast-Path) and Phase 3 `dialectical-pump`.
   - **If Option 2 selected**: Check `rhizo who --all --json`. If workers are online, dispatch via `rhizo send` or `rhizo enqueue`. If cold, run Cold-Start Swarm Calibration to spin up workers.
   - **If Option 3 selected**: Execute inline in the current session (reserved strictly for planning, analysis, and non-code tasks).

#### Adaptive Swarm On-Ramp & Dynamic Worker Repurposing (First-Look Invariant)

Before asking ANY intake questions or presenting configuration modals, the designated orchestrator MUST run `rhizo who --all --json` to inspect the cluster across all projects.
> [!NOTE]
> **Standing Sessions vs. Task-Scoped Subagents**: Active-fleet reuse (`Fast-Path` and `garden repurpose`) from `rhizo who --all --json` applies strictly to **standing top-level window or `tmux` workers** (`prompts` / `tmux` mode). In **Subagent Orchestration Mode (`subagents`)**, prior-task subagents must **NEVER** be recycled for new tasks or new Key 3 audits — always spawn a fresh subagent per task (`invoke_subagent` with a fresh `rhizo name`) to keep context small and unpolluted.

Garden automatically categorizes cluster listeners into four operational pools:
1. **`projectActive`**: Active standing listeners already registered on the target project (`prompts` / `tmux` mode).
2. **`availableIdlePeers`**: Active idle listeners in the unassigned pool (project is empty, `default`, or `unassigned`, or tagged `pool`/`float`/`shared`), immediately available for dynamic repurposing.
3. **`foreignProjectPeers`**: Active listeners registered to other named projects, **protected against cross-project poaching** (repurposing rejected unless `--allow-cross-project` is explicitly passed).
4. **`busyClusterPeers`**: Active listeners executing in-flight tasks (`BUSY`), guarded from unintentional reassignment (requires `--force`).

##### Fast-Path: Re-using an Active / Existing Standing Swarm (`prompts` / `tmux` Mode)
If active, healthy standing workers on the target project meet or exceed the target worker count (`projectActive >= targetWorkers`) in `prompts` / `tmux` mode:
- **Fast-Path Activated**: Skip intake interview questions and avoid generating redundant prompt card files.
- Automatically attach to the existing online standing workers (`@worker-1`, `@worker-2`, ...).
- Confirm cluster readiness and proceed immediately to Phase 3 (Dialectical Pump / Task Breakdown) or Phase 5 (Task Dispatch).
- **Bypass**: To force prompt card regeneration despite active workers, pass `--force-prompts` to `garden prompts` or `garden launch` (and in `subagents` mode, always pass `--subagent --task <id>` to generate fresh per-task subagent briefs).

##### Dual-Pathway Swarm On-Ramp (When Additional Workers Needed)
When target project workers are needed and unassigned idle cluster peers exist, Garden surfaces two distinct pathways:

- **Pathway A (Dynamic Worker Repurposing via `garden repurpose`)**:
  Repurpose existing unassigned idle cluster listeners directly into the target project without opening new terminal windows or copying prompt cards:
  ```bash
  garden repurpose <worker1> <worker2> \
    --project <target-project> \
    --role "<assigned-role>" \
    [--tags "<t1,t2>"] \
    [--force]
  ```
  - **Self-Tagging Capability Handshake (`--self-tag`)**: When cluster workers have heterogeneous environments (e.g. one tab has Nim/C, another Node/Playwright, another Python/uv), dispatch an authenticated `SWARM_REPURPOSE_OFFER` directive:
    ```bash
    garden repurpose <worker> \
      --project <target-project> \
      --self-tag \
      --expected-tags "backend,frontend,qa,audit"
    ```
    The recipient worker inspects its local toolchain, self-selects a compatible role, adds corresponding tags (`rhizo tag add <tags>`), and replies with `WORKER_READY`.
  - **Negative Control & Tenancy Guardrail**: Repurposing rejects workers belonging to other named projects unless `--allow-cross-project` is specified. It also rejects workers that are actively `BUSY` on tasks (requires `--force`).

- **Pathway B (Fresh Session Bootstrapping via Capability-Aware Mode)**:
  When zero unassigned cluster listeners exist (even if workers from other projects are online), when running in `subagents` mode, or when the operator prefers fresh sessions, Garden selects the execution mode based on detected harness capabilities (`execution_mode = "auto"`):
  1. **`subagents` (Default on Antigravity IDE & OpenCode Desktop)**: Spawns a **fresh, task-scoped, drillable subagent per task and per Key 3 audit** (`invoke_subagent` + clickable `[Persona (@name)](conversation://<id>)` pills in Antigravity, or child sessions in OpenCode Desktop) using briefs generated by `garden prompts --subagent --task <id> --json`. **Zero Cross-Task Reuse (Context Hygiene)**: NEVER reuse a subagent across different tasks or across different Key 3 audits; restrict `send_message` strictly to same-task follow-ups (e.g., mid-task clarification or Key 3 Delta Re-Pump on that exact rejected strand), and close finished handles via `rhizo close <name>`.
  2. **`tmux` (Default on Codex CLI in `tmux`; opt-in on OpenCode CLI / Claude Code CLI)**: Runs `garden launch --tmux` to spawn one `tmux` window/pane per worker running `codex` / `opencode` / `claude` against `/tmp/garden-<project>/<worker>.md`.
  3. **`prompts` (Default on Codex Desktop & non-`tmux` CLI)**: Generates self-contained 10-backtick prompt cards in `/tmp/garden-<project>/` via `garden prompts` (or `garden prompts --force-prompts`).

<CRITICAL>
Operator-Named Worker Delegation Mandate:
When the operator explicitly requests or names a worker or peer session (e.g. 'u + autopxd-architect' or 'assign to worker-1'), the Lead Orchestrator MUST dispatch directly to that named recipient over Rhizo (`rhizo send --to <worker> ...`). The orchestrator MUST NEVER gate delegation on whether that worker appears in local single-project `rhizo who`, and MUST NEVER fall back to internal subagents. When inspecting the cluster roster for active workers, an orchestrator MUST query `rhizo who --all --json` (or check specific peers via `rhizo who <worker>` / `rhizo probe <worker>`). Never assume the cluster is empty based solely on local single-project `rhizo who` output.
</CRITICAL>

> [!CAUTION]
> **Orchestrator Scope Restriction**: This fast-path applies **ONLY** to a session that was explicitly initialized or designated by the operator as the Lead Orchestrator. A fresh unbootstrapped session must NEVER assume it is the orchestrator simply because `<project>-orchestrator` appears in `rhizo who`!

<INVARIANT>
Unbootstrapped Session Identity: If a session was NOT explicitly bootstrapped with an identity in its conversation history (via a Garden bootstrap prompt card, an explicit operator assignment, or prior 'rhizo open <name>' in that same conversation), it MUST NEVER guess, adopt, or assume an existing identity from 'rhizo who --json' (especially NEVER '<project>-orchestrator'). If the operator commands '/rhizo listen' without arguments in an unbootstrapped session, the session MUST either:
1. Run 'rhizo name' to allocate a fresh unique identity, followed by 'rhizo open <name>', OR
2. Ask the operator via 'ask_question' which persona or role this window represents.
Never assume you are the orchestrator or an existing active worker simply because those names appear in the project directory.
</INVARIANT>

<FORBIDDEN>
Never Hijack or Kill Another Session's Active Listener: When 'rhizo listen <agent>' fails with "Error: Listener already active for agent ... (PID X)", an agent MUST NEVER kill that PID, run 'kill <pid>', or pass '--force' unless the agent has verified in its own conversation history that this agent name was explicitly opened and running in THIS session. In 'rhizo who', 'status: STALE' only indicates that no messages have been routed recently; it does NOT mean the blocking listener process in another window is dead or orphaned. Killing listener PIDs from other windows corrupts the cluster, severs peer communication, and hijacks sovereign sessions.
</FORBIDDEN>

#### Cold-Start Intake Protocol (Zero Active Workers Only)
When an operator initiates a fresh project or requests multi-agent coordination and NO active cluster workers exist, the session MUST NOT silently guess configuration.
Because the coding harness is auto-detected from the session environment (`ANTIGRAVITY_APP_DIR` $\to$ Antigravity IDE, `CLAUDE_CODE` $\to$ Claude Code CLI, `OPENCODE_DESKTOP` $\to$ OpenCode Desktop, `OPENCODE_SESSION_ID` $\to$ OpenCode, `CODEX_CLI` $\to$ Codex CLI, `CODEX_SESSION_ID` $\to$ ChatGPT Desktop / Codex, `PI_SESSION_ID` $\to$ Pi), the orchestrator invokes `ask_question` to conduct a streamlined **Single-Question Intake Interview**:

1. **Single Question: Execution Mode & Swarm Shape in <Detected Harness>**:
   - *Option 1 (Recommended)*: Multi-Agent Swarm: Balanced Triad in <Detected Harness> using the harness default (`subagents` on Antigravity IDE / OpenCode Desktop; `tmux` panes on Codex CLI in `tmux`; `prompts` on Codex Desktop / non-`tmux` CLI) — Systems Architect `@architect`, Adversarial Auditor `@auditor`, DevEx Lead `@implementer`; unique listener codenames allocated via `rhizo name <project>`.
   - *Option 2*: Multi-Agent Swarm: Focused Duo in <Detected Harness> (Implementation Lead `@implementer`, Adversarial Auditor `@auditor`; unique listener codenames allocated via `rhizo name <project>`).
   - *Option 3 (Deprioritized)*: Single-Agent Inline (Execute sequentially within current chat session; strongly discouraged for code edits to preserve orchestrator context for governance).
   - *Option 4*: Custom Swarm / Mode Override (Operator specifies custom roles, `--mode prompts`, `--tmux`, or cross-harness distribution).

<CRITICAL>
Capability-Aware Worker Execution & Opaque-Subagent Prohibition:
Match the execution mechanism to what the active harness makes live, inspectable, and directly chat-steerable for the operator:
- **Antigravity IDE & OpenCode Desktop (`subagents` default)**: Spawn **fresh, task-scoped, drillable subagents** (`invoke_subagent` in Antigravity, or sidebar child sessions in OpenCode Desktop) via `garden prompts --subagent --task <id> --json`. Always print clickable session links (e.g. `[Systems Architect (@<name>)](conversation://<id>)`) at the top of the orchestrator response so the operator can click in and chat directly. Every subagent worker MUST follow the full worker procedure: fresh unique `rhizo name` + `rhizo open <name>`, explicit `--agent <name>`, 1:1 isolated Vine strand (`vine new <task_id>`), `vine submit`, and independent Key 3 audit by a separate fresh `@auditor` subagent.
- **Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene)**: In `subagents` mode, **NEVER reuse a subagent across different tasks or across different Key 3 strand audits**. Always spawn a fresh `invoke_subagent` with a fresh `rhizo name` for each individual task and each Key 3 audit to save context and prevent attention degradation. Restrict `send_message` strictly to same-task follow-ups (such as in-flight clarification or a Key 3 Delta Re-Pump on that exact rejected strand), and deregister completed subagent handles via `rhizo close <name>`.
- **OpenCode CLI (TUI)**: Defaults to drillable child sessions (`subagents`) or opt-in `tmux` split panes (`--tmux`).
- **Codex CLI (Text)**: Defaults to automated `tmux` windows/panes (`garden launch --tmux`) when `tmux` is available, falling back to 10-backtick prompt cards outside `tmux`.
- **Codex Desktop & Claude Code CLI**: Default to top-level sessions via 10-backtick prompt cards in `/tmp/garden-<project>/<worker>.md` (or `--tmux` for Claude Code CLI inside `tmux`).
- **Opaque CLI Subagents Prohibited as Swarm Workers**: Headless/non-interactive subagent tools (such as Claude Code `Task` jobs where the user cannot drill in and chat mid-flight) MUST NEVER be used as swarm workers and remain restricted to transient read-only inspections.
</CRITICAL>

<CRITICAL>
Session Default Models (Standalone Model Quizzes Prohibited):
Swarm workers inherit whatever foundation model is active in that harness session (e.g., Gemini in Antigravity, Claude in Claude Code, configured workspace models in OpenCode). NEVER present a separate question asking the operator to choose "Foundation Model Pairings". In prompt cards and subagent briefs, model configuration defaults to `"Session Default (active in window/tab)"`.
</CRITICAL>

#### Automatic Fulfillment & Worker Launch:
Upon receiving the operator's response:
1. Run `garden init` if `garden.toml` or `AGENTS.md` is not yet initialized.
2. Synthesize swarm configuration reflecting the chosen workers, roles, detected harness, and resolved execution mode (`auto`, `subagents`, `tmux`, or `prompts`).
3. Run `garden prompts --json` (or `garden launch --tmux` when launching `tmux` panes, or `garden prompts --subagent --task <id> --json` for task-scoped drillable subagent briefs), which writes cards/briefs to `/tmp/garden-<project>/`.
4. Launch or instruct based on the resolved mode:
   - **If `subagents`**: Invoke a **fresh** task-scoped drillable subagent (`invoke_subagent`) per task and per Key 3 audit using that task's brief (fresh `rhizo name` per spawn; never reuse across tasks or audits; `send_message` only for same-task follow-ups / Delta Re-Pump; `rhizo close <name>` on completion), print clickable `[Persona (@<name>)](conversation://<id>)` links in chat, and verify their registration via `rhizo who --json`.
   - **If `tmux`**: `garden launch --tmux` opens one `tmux` window per worker pointing at `/tmp/garden-<project>/<worker>.md`, and the orchestrator arms `rhizo listen <orchestrator>`.
   - **If `prompts`**: Present concise setup instructions with clickable `/tmp/garden-<project>/<worker>.md` paths (NEVER paste full prompt cards inline in chat), register the orchestrator (`rhizo open`), and arm the listener if in a CLI subprocess harness.
5. Verify cluster readiness (`rhizo who --json`) before proceeding to Phase 3.

> [!CRITICAL]
> **Pre-Submit Auditor Registration Invariant & Zero-`--force` Recovery**:
> `vine submit` mints per-auditor cryptographic `audit_ticket`s (`audit_ticket_hash:<agent_id>`) via `STRAND_SUBMITTED` delivery only for agents already registered on the project in Rhizo at the moment `vine submit` runs (a manual `rhizo send` from an orchestrator does **not** mint a `vine` `audit_ticket`).
> - **Register `@auditor` During Bootstrap**: The designated `@auditor` MUST register via `rhizo open <auditor_id> --tags "<project>,auditor"` **before** any worker executes `vine submit` (ideally during Phase 2 swarm bootstrap alongside the workers).
> - **Zero-`--force` Late-Auditor Recovery**: If an auditor registers after `vine submit` already ran, never bypass with `--force` (`--force` is banned on `vine audit approve`). Once `<auditor_id>` is online in `rhizo who`, have the worker re-run `vine submit --author <author_id> ...` (or have the orchestrator dispatch an updated `STRAND_SUBMITTED` ticket generated after registration) so an authentic `audit_ticket_hash:<auditor_id>` is minted.
