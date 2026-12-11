# /Users/eek/Development/garden/src/guide.nim
# Manages installable/uninstallable demarcated documentation blocks in AGENTS.md
# for the Garden Multi-Agent Swarm Orchestration Engine.

import std/[os, strutils]

const
  GuideVersion* = "v2.8"
  BeginMarker* = "<!-- BEGIN GARDEN GUIDE [" & GuideVersion & "] -->"
  EndMarker* = "<!-- END GARDEN GUIDE -->"
  MarkerPrefix* = "<!-- BEGIN GARDEN GUIDE"

const CanonicalGuideContent* = """
<!-- BEGIN GARDEN GUIDE [v2.8] -->
<!-- DO NOT EDIT DIRECTLY: Managed by `garden guide install` -->

## Garden Multi-Agent Swarm & Ceremony Guide

Garden directs high-level methodology, persona deliberations, and synchronized task execution on top of Rhizo (transport) and Vine (workspace integrator).

### 0. Self-Bootstrapping Prerequisite
This project requires `rhizo`, `vine`, and `garden`. If missing, install via npm:
```bash
npm install -g @axiomantic/rhizo @axiomantic/vine @axiomantic/garden rift-snapshot
```

### 1. Invariants & Epistemic Protocol
* **Zero Theatrical Dialogue**:
  Every dialectical exchange must cite empirical evidence obtained from tool execution (file line citations, test suite runs, AST analysis, compiler output). Theatrical roleplay without tool grounding is strictly prohibited.
* **Single-Source Planning**:
  All tasks, locks, and strands must be coordinated via `implementation_plan.md`. Dynamic progress must be tracked in lockstep with plan checkboxes (`- [ ]` to `- [x]`) and harness To-Do tracking.
* **Emergent Design Addendum Protocol**:
  Workers discovering architectural discrepancies cannot unilaterally deviate from `design.md`. They must submit a formal `addendum_<topic>.md` with rationale, await Orchestrator ratification, update `design.md`, and refresh `implementation_plan.md`.
* **Closed-Circuit & Holistic Integration Invariant**:
  Never build isolated code in a vacuum. Every deliverable must exhibit a Two-Point Diff: the Provider (new capability) and the Consumer (live production call-site, router, UI canvas, or CLI entrypoint). Modules that are only imported by their own test suites are strictly prohibited as incomplete shelfware. Furthermore, the implementation must holistically integrate into the live application—it must never be a toy, stub, mock, or hollow heuristic approximation. If the deliverable is intended to replace, upgrade, or obsolete existing code or configuration, the legacy code MUST be deleted immediately in the same strand; hoarding dead code, maintaining vestigial fallbacks, or leaving commented-out logic in the codebase is strictly prohibited.
* **Phase 0 Premise Audit & Design Alignment (`frame-problem` Skill)**:
  Before planning, decomposing, or implementing non-trivial changes (bypassed only via `Problem Frame Bypass: doc/cosmetic-only edit; zero runtime, state, or contract impact.` for pure doc/cosmetic 1-line edits), run `frame-problem`: perform a silent multi-source evidence pass against `HEAD` + `altitude-check` Checkpoint 1, present the plain-English walkthrough (`A0, A–D`) before Q1, align one question at a time (`Q1` confirming `A0` premise validity & disposition), and lock a Problem Frame Packet bound into Gate A, Gate B, and Gate C (including Break-It Test entry-point verification).
* **Three-Checkpoint Altitude Framing Gate (`altitude-check` Skill)**:
  Prevent both tunnel-vision narrow bandaids and speculative over-engineering via Zoom Out (callers, siblings, lifecycle ownership) -> Zoom In (`file:line` mechanics) -> Balanced Equilibrium across three checkpoints: (1) **Checkpoint 1 (`frame-problem` Phase 0)**: verify target seam & disposition in `A0` before locking scope; (2) **Checkpoint 2 (Gate A — Design / Task-Spec / Addendum)**: reject (`CRIT-WRONG-ALTITUDE`: `CRIT-NARROW-BANDAID` for narrow symptom patches | `CRIT-CONVOLUTED-BLOAT` for speculative premature abstractions); (3) **Checkpoint 3 (Gate B + Gate C)**: implementers disclose `Altitude Framing` in their Deliverable Claim Bundle (`Gate B`), and Key 3 auditors actively inspect diffs alongside Pillar 6 for `CRIT-NARROW-BANDAID` and `CRIT-CONVOLUTED-BLOAT` (`Gate C`), rejecting if unresolved.
* **Pre-Submit Changeset Pruning & Sibling Idiom Gate (`prune-changeset` Skill)**:
  Orthogonal to `altitude-check` (which selects the architectural seam), `prune-changeset` minimizes the diff footprint inside that seam via 5 Structural Minimalism Lenses across three checkpoints—**Checkpoint 1 (Gate B Pre-Submit Self-Prune)**: inspect 1–2 base siblings for idiom parity (`CRIT-INVENTED-PATTERN`), run the 4-step hunk necessity check while honoring the **Audit-Resolution Guard** (inspect prior Key 3 `vine audit` rejections, `--seal` paths, locked `frame-problem` packets, and PR comments via `gh api` before trimming any guard or negative control; `CRIT-UNNECESSARY-HUNK`), strip extra pre-locks/hot-path no-op logs/redundant wrapper structs (`CRIT-SIDE-EFFECT-BLOAT`), fold tests into existing `tests/test_*.*` suites with 1 representative happy + boundary/no-op + negative controls asserting structural equality (`CRIT-TEST-BLOAT`), scrub ceremony/ticket tags from code/tests, check sibling `git merge-tree --write-tree`, stage explicitly with `git add <file>` rather than `git add -A` (`CRIT-HYGIENE-DRIFT`), and disclose in Claim Bundle `## 2.6. Altitude Framing & Changeset Minimalism`; **Checkpoint 2 (Gate C Key 3 Audit)**: `@auditor` rejects unresolved minimalism defects while honoring the Audit-Resolution Guard; **Checkpoint 3 (`garden review`)**: Wave 1 lenses and Wave 2 `Gate 4` enforce the same 5 lenses.
* **Three-Checkpoint Anti-Heuristic Quality Gate & Pillar 6 Mandate**:
  Static word-matching pseudo-gates are prohibited; genuine heuristic prevention operates across three checkpoints: (1) **Gate A (Design / Task-Spec / Addendum Gate)**: reject specs or addenda prescribing arbitrary "sufficiency" cutoffs, word/substring control-flow branches, canned templates, or static word-blacklist pseudo-gates (`CRIT-HEURISTIC-SPEC`); (2) **Gate B (Worker Decision-Mechanism Disclosure)**: implementers must disclose every new decision/transition mechanism in the Deliverable Claim Bundle; (3) **Gate C (Key 3 Pillar 6 Adversarial Audit)**: reject (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`) arbitrary "sufficiency" thresholds or magic count/score/hop cutoffs, word/substring/prefix matching where structural AST/type/schema/state-machine/model evaluation belongs, hardcoded canned templates, and static word-blacklist pseudo-gates. Pillar 6 strictly overrides Literal Fidelity when a spec itself prescribed a heuristic.
* **Autonomous Intensive Audit Mandate (Authorized SOP)**:
  Intensive Six-Pillar adversarial audits (Key 3) are Standard Operating Procedure (SOP). They are pre-authorized, mandatory, and autonomous across the Triad. Orchestrators and Auditors MUST execute them automatically without prompting for human operator permission or input.
* **Literal Fidelity & Reference Parity Mandate (Anti-Approximation — Subordinate to Pillar 6)**:
  When recreating, porting, reverse-engineering, duplicating functionality from an existing reference, or executing an operator directive where fidelity is expected, the deliverable must exhibit literal, true fidelity—EXCEPT where a prompt, spec, or addendum itself prescribed a heuristic hand-wave, in which case Pillar 6 (Anti-Heuristic) strictly overrides Literal Fidelity (`CRIT-HEURISTIC-SPEC`). Approximations ("looks right", "good enough for happy paths", or "approximate heuristic") are STRICTLY REJECTED. The implementation must literally be the thing that was asked for, matching all edge cases, type boundaries, flags, and error flows.
* **Structural Assertion Rigor (Anti-Green-Mirage)**:
  Partial or loose assertions ("loosey goosey" tests like `assert "foo" in bar` or `assert len(arr) > 0`) are strictly forbidden. Tests must assert complete object equality (`assert actual == expected`) and cover negative controls.

### 2. Fleet Lifecycle & Session Coordination
* **Human Operator Absolute Override & ARM-NOW Invariant**:
  A prompt, message, or slash command from the human operator in the interactive chat window ALWAYS takes absolute precedence over in-flight tasks, background execution, or autonomous worker mandates. Agents must NEVER ignore, defer, or deprioritize an operator directive. Furthermore, in CLI subprocess harnesses, the Rhizo listener is an ARM NOW primitive, NEVER an "ARM WHEN I'M DONE" afterthought: when the operator issues any listen instruction ('/rhizo listen', 'arm listener', 'listen now', 'bro arm it now'), it is an IMMEDIATE TOOL CALL MANDATE in the current turn. Workers in CLI harnesses are strictly forbidden from deferring arming behind a multi-step plan. In Multiplexed Router harnesses (Antigravity, OpenCode, Pi), running 'rhizo open <name>' or 'rhizo session register <name>' immediately activates and verifies router reception.
* **Unbootstrapped Session Identity Invariant**:
  If a session was NOT explicitly bootstrapped with an identity in its conversation history (via a Garden bootstrap prompt card, an explicit operator assignment, or prior 'rhizo open <name>' in that same conversation), it MUST NEVER guess, adopt, or assume an existing identity from 'rhizo who --json' or 'garden-swarm.json' (especially NEVER '<project>-orchestrator'). If the operator commands '/rhizo listen' without arguments in an unbootstrapped session, the session MUST either run 'rhizo name' + 'rhizo open <name>' to acquire a fresh unique identity, or ask the operator via 'ask_question' which persona or role this window represents. Never assume you are the orchestrator or an existing active worker simply because those names appear in the project directory.
* **Never Hijack or Kill Another Session's Active Listener**:
  When 'rhizo listen <agent>' fails with "Error: Listener already active for agent ... (PID X)", an agent MUST NEVER kill that PID, run 'kill <pid>', or pass '--force' unless the agent has verified in its own conversation history that this agent name was explicitly opened and running in THIS session. In 'rhizo who', 'status: STALE' only indicates that no messages have been routed recently; it does NOT mean the blocking listener process in another window is dead or orphaned. Killing listener PIDs from other windows corrupts the cluster, severs peer communication, and hijacks sovereign sessions.
* **Intelligent Concierge Protocol (`garden: <prompt>`)**:
  When an operator prompts with `garden: <prompt>`, the orchestrator acts as an intake concierge:
  - **Pre-Authorized Directives & Autonomous Dispatch**: When the operator instructs "work on this with your workers" (or similar delegation phrases), or whenever active cluster workers already exist on the Rhizo cluster (`rhizo who`), the Orchestrator MUST NOT stop to ask routing questions. It is fully pre-authorized to act! It must immediately break down work, provision isolated Vine strands (`vine new <task>`), and dispatch directly over Rhizo (`rhizo send`) or enqueue to work queues (`rhizo enqueue`).
  - **Mandatory `ask_question` Tool Discipline**: If operator routing input is genuinely required (true cold start with 0 cluster workers online and no explicit delegation directive), the orchestrator MUST invoke the interactive `ask_question` tool. Dumping numbered multiple-choice lists (1, 2, 3) or raw option text directly into the chat stream is STRICTLY PROHIBITED.
  - **Project-Scoped Fleet Mandate & Anti-Hijacking Invariant**: Workers assigned to a named project belong exclusively to that project. Cross-project worker poaching is strictly prohibited by default. When online workers exist FOR THIS PROJECT (or in the unassigned pool: project 'unassigned'/'default' or tagged 'pool'/'float'/'shared'), dispatch or repurpose them over Rhizo (`rhizo send` / `garden repurpose`). If only workers of OTHER projects are online and no unassigned workers are available, the orchestrator MUST NOT hijack foreign workers; it MUST bootstrap dedicated workers for the project via prompt cards (`garden prompts` / `garden launch`).
  - **Routing Modes (when solicited via `ask_question`)**:
    - **Option 1 (Full Ceremony - RFE ➔ RFD ➔ RFC ➔ Contract Skeleton Strand ➔ Swarm)**: For architectural shifts, new subsystems, major refactors, or cross-cutting migrations. Sows the idea as a persistent roadmap seed (`garden plant`), authors the Research/RFD (extracting codebase idioms), System Architecture/RFC (defining exact types & interfaces), and Adversarial Audit documents, commits the Pre-Plan Contract Skeleton Strand on `epic/<slug>` with red contract tests, schedules monotonic locks and isolated Vine strands, and writes worker prompts to `/tmp/garden-<project>/`.
    - **Option 2 (Direct Swarm Dispatch)**: For well-defined, self-contained features. Bypasses long design ceremonies and enqueues tasks straight to cluster queues (`rhizo enqueue`) or dispatches to active workers (`rhizo send`).
    - **Option 3 (Inline Execution - Strongly Deprioritized / Non-Code Only)**: Strongly discouraged for code implementation. The orchestrator context window must remain dedicated to high-level planning, architectural analysis, and governance. Even for small or single-file code changes, Single-Worker Direct Dispatch (`rhizo send` to 1 worker in a dedicated Vine strand) is strongly preferred over Orchestrator Inline Execution. Inline execution in the orchestrator is reserved strictly for high-level planning, analysis, design discussions, or non-code scratch inspection.
* **Capability-Aware Harness Execution & Worker Modes**:
  Before provisioning new standing top-level or `tmux` sessions, always run `rhizo who --all --json` first: if active standing project workers or unassigned idle pool peers exist (`prompts` / `tmux` mode), reuse or repurpose them via the Active Swarm Fast-Path (never recycle prior-task subagents). On cold starts (`execution_mode = "auto"`), Garden matches the execution primitive to harness visibility and direct chat interactivity:
  - **Task-Scoped Drillable Subagents (`subagents` — Default on Antigravity IDE & OpenCode Desktop)**: On harnesses where the user can click directly into a child session (`conversation://<id>` pills in Antigravity or the sidebar session tree in OpenCode Desktop) to inspect live output and chat interactively, task-scoped drillable subagents (`invoke_subagent` + same-task `send_message`, or OpenCode child sessions) are first-class swarm workers when they follow the full worker procedure: fresh unique Rhizo identity (`rhizo name` + `rhizo open <name>`), explicit `--agent <name>` invocation, 1:1 isolated Vine strand (`vine new <task_id>`), `vine submit`, and independent Key 3 audit by a separate fresh `@auditor` subagent.
  - **Fresh Subagent Per Task Invariant (Zero Cross-Task Reuse — Context Hygiene)**: In Subagent Orchestration Mode (`subagents`), NEVER reuse a subagent across different tasks or across different Key 3 strand audits. Always spawn a FRESH subagent (`invoke_subagent`) with a fresh Rhizo identity (`rhizo name`) for every individual task and every Key 3 audit to keep context windows small and unpolluted. Use `send_message` ONLY for same-task follow-ups (such as mid-task clarification or a Key 3 Delta Re-Pump on that exact same rejected strand), and deregister completed subagents via `rhizo close <name>`.
  - **Automated `tmux` Pane Factory (`tmux` — Default on Codex CLI in `tmux`, Opt-In for OpenCode CLI / Claude Code CLI)**: On CLI harnesses where internal subagents cannot be drilled into and chatted with directly, `garden launch --tmux` spawns a dedicated `tmux` window/pane per worker wired to `rhizo listen` and `/tmp/garden-<project>/<worker>.md`.
  - **Prompt-Bootstrapped Top-Level Sessions (`prompts` — Default on Codex Desktop & Non-Tmux CLI)**: On Codex Desktop (where top-level threads are the interactive UI unit) or non-`tmux` terminals, Garden emits 10-backtick prompt cards in `/tmp/garden-<project>/<worker>.md`.
  - **Opaque Ephemeral Subagent Restriction**: Non-interactive, opaque subagents (such as headless CLI `Task` calls that the user cannot drill into and steer mid-flight) remain restricted to transient ad-hoc inspections and must NEVER replace interactive swarm workers.
* **Active Swarm Fast-Path & Intake Protocol**:
  Before asking ANY intake questions or configuring new personas, the designated orchestrator MUST inspect the cluster via `rhizo who --all --json`. If active standing top-level window or `tmux` workers (`prompts` / `tmux` mode) are already registered and healthy on the Rhizo cluster FOR THIS PROJECT (or in the unassigned pool), the orchestrator MUST skip swarm setup, latch directly onto the existing standing workers, and proceed immediately to task planning and dispatch. In **Subagent Orchestration Mode (`subagents`)**, reusing existing workers from `rhizo who --all --json` applies ONLY to standing top-level / `tmux` workers — prior-task subagents must NEVER be recycled for new tasks; always spawn a fresh subagent per task (`invoke_subagent` with a fresh `rhizo name`). Note: This fast-path applies ONLY to workers belonging to the same project or unassigned pool; workers belonging to other named projects are protected against cross-project poaching. Fresh unbootstrapped sessions must never latch onto `<project>-orchestrator`.
  Only during cold starts (zero active cluster workers for this project) does the orchestrator conduct intake (`garden` / `choose-personas`) and configure workers (`garden prompts` / `garden launch`). Because the current coding harness is auto-detected from the session environment (`ANTIGRAVITY_APP_DIR`, `CLAUDE_CODE`, `OPENCODE_DESKTOP`, `OPENCODE_SESSION_ID`, `CODEX_CLI`, `CODEX_SESSION_ID`, `PI_SESSION_ID`), intake consists of at most a SINGLE concise question: Execution mode & swarm shape in the detected harness (defaulting to Drillable Subagents on Antigravity IDE / OpenCode Desktop, `tmux` panes on Codex CLI when `tmux` is active, and 10-backtick Prompt Cards on Codex Desktop / non-`tmux` CLI).
  Standalone "foundation model pairing" questions are STRICTLY PROHIBITED: swarm workers inherit whatever foundation model is active in that harness session (`Session Default (active in this window)`).
* **Prompt-Bootstrapped Sessions & Subagent Briefs**:
  When bootstrapping top-level or `tmux` workers, prompt cards are automatically written to `/tmp/garden-<project>/<worker>.md` (and subagent task briefs to `/tmp/garden-<project>/subagent-<worker>.md`) instead of dumping thousands of lines inline into chat. Never detach unmanaged background processes with `&` or redirect output.
* **Listener Discipline, Multiplexed Router & Session Registry**:
  Swarm coordination operates in two listener models based on the harness:
  - **Multiplexed Router Harnesses (Google Antigravity, OpenCode, Pi)**: Sessions register their identity, session/conversation ID, and token/address mapping via `rhizo open <name>` / `rhizo session register <name>`. One singleton `rhizo router` service listens for all agents on the machine and routes messages directly to the right session/conversation ID, while hooks and CLI commands automatically update `rhizo:agent:<name>` and `rhizo:agy_host:<machine_id>` whenever the language server address or CSRF token changes. Agents in these harnesses (and task-scoped subagents using same-task `send_message` follow-ups) DO NOT need to spawn blocking `rhizo listen` subprocesses every turn.
  - **CLI Subprocess Harnesses (Claude Code, Codex, Generic Shells)**: Workers arm their single-shot Rhizo listener (`rhizo listen <agent>`) with zero-timeout infinite wait to prevent token thrashing. Never wrap `rhizo listen` in a shell while-loop.
* **Delegation Precedence**:
  When instructed to "delegate", "assign", or "dispatch" work, the orchestrator MUST route tasks to active standing top-level / `tmux` cluster workers (`prompts` / `tmux` mode) via Rhizo (`rhizo send`, `rhizo enqueue`, `rhizo task assign/claim`). In **Subagent Orchestration Mode (`subagents`)**, prior-task subagents must NEVER be recycled for new tasks or new Key 3 strand audits — always spawn a fresh subagent per task and per Key 3 audit (`invoke_subagent` with a fresh `rhizo name`), restrict `send_message` strictly to same-task follow-ups (such as mid-task clarification or a Key 3 Delta Re-Pump on that exact rejected strand), and deregister finished subagent handles via `rhizo close <name>`. On cold starts without online standing workers, dispatch via the harness's default execution mode (`subagents` with clickable `conversation://` / child-session links on Antigravity IDE & OpenCode Desktop; `tmux` panes or 10-backtick prompt cards on CLI / Codex Desktop). Opaque non-interactive CLI subagents (where the user cannot drill in and chat) must NEVER be used to fulfill cluster swarm roles; they are restricted solely to transient ad-hoc inspections.
* **Orchestrator Non-Implementation Invariant**:
  When acting as an Orchestrator (or in any session with active cluster workers), the session is a conductor, not a coder. The orchestrator context window must remain dedicated to high-level planning, architectural analysis, and governance. When the operator presents a task, feature request, bugfix, or asks to work on something, the orchestrator MUST NEVER directly write code or edit files. If active cluster workers exist or delegation is commanded, the orchestrator MUST autonomously break down the task, provision isolated Vine strands (`vine new <task>`), and dispatch work to cluster workers via Rhizo (`rhizo send` / `rhizo enqueue`). Even for small or single-file changes, Single-Worker Direct Dispatch (`rhizo send` to 1 worker in a dedicated Vine strand) is strongly preferred over Orchestrator Inline Execution. It is strictly forbidden from stalling execution by asking routing questions when workers are available. Only during a true cold start with 0 cluster workers may it solicit routing via the interactive `ask_question` tool.
* **Operator Status Update & `Logs:` Format**:
  On every orchestrator turn-yield or transition update, start with ``**<Plain-English Step — Status>** · `<task_id>` ``, render agent handles as clickable `[@agent](conversation://<uuid>)` links (never raw UUIDs in parentheses) and file/line references as `[file:line](file:///.../path#L123)` links, list 2+ items/findings as short 1-line bullets (`- **<Plain-English Label>**: <what & why> in [file:line](file://...)`), and end with a single **`Logs:`** footer line linking only real, observed files (`[Audit Report](file:///tmp/vine-<proj>/<task>/audit-round-<N>.md)`, `[Gate Output](file:///tmp/vine-<proj>/<task>/gate-latest.md)`, `[Test Output](file:///.../tasks/task-XXXX.log)`, `[@agent Transcript](file:///.../logs/transcript.jsonl)`).
* **Post-Compaction Ceremony Restoration**:
  Whenever context compaction occurs in a session that used Garden, Rhizo, or Vine, the compaction summary MUST include an explicit directive commanding the resurrected agent to re-read the active coordination skills (`garden`, `frame-problem`, `altitude-check`, `orchestrate-swarm`, `prune-changeset`, `rhizo`, `vine`) before executing any further tools. Upon waking from compaction, the agent MUST immediately re-read those skills to restore ceremony, gate protocols, and listener discipline. This directive must remain intact across all future compactions.
* **Worker Autonomous Execution Invariant**:
  When a task is delivered (via 'rhizo listen' unblocking in CLI subprocess harnesses, or reactively delivered into session context via the Multiplexed Router in Antigravity, OpenCode, and Pi), a task has arrived! Swarm workers operate as sovereign, autonomous implementers, not passive chatbots. Workers MUST NOT wait for an operator prompt or ask "Shall I start?". They MUST immediately transition to active execution: claim the task, enter the isolated Vine strand, perform the work, update the changelog (`vine changelog`) if present, verify the Three-Key Gate, report results, and re-arm the single-shot listener (in CLI harnesses) or resume listening via the Multiplexed Router. Remember: THE WORKER IS NOT THE AUDITOR; an independent adversarial auditor must review and ratify Key 3 ('vine audit approve').

### 3. The Three-Key Gate, Contract Skeleton & Strand Weaving
Never weave a strand into the canonical trunk without passing all three keys:
* **Pre-Plan Contract Skeleton Ceremony (Option B)**:
  Before authoring `implementation_plan.md` and dispatching parallel workers, the Triad commits idiomatic public types, callable stubs (`UNIMPLEMENTED_CONTRACT`), and red contract test suites onto the feature integration branch `epic/<slug>` via `vine new task-<slug>-skeleton --parent epic/<slug>`, `vine submit --skeleton`, and Key 3 audit. Parallel implementation strands branch off `--parent epic/<slug>`.
* **Contract Immutability & Anti-Mock-Fallback**:
  Workers branching off `--parent epic/<slug>` MUST NOT alter exported contract signatures or weaken contract tests without an approved `[DESIGN ADDENDUM]`. Workers are strictly prohibited from implementing silent mock fallbacks (e.g. `lesMockFallback`); missing dependencies require halting immediately with `BLOCKER: MISSING_DEPENDENCY`.
* **Key 1 (Mechanical)**: In-memory conflict pre-check (`git merge-tree --write-tree`).
* **Key 2 (Semantic & Changelog)**: Automated compiler, test suite, and changelog verification inside the strand (`vine gate`). If the repository contains a changelog, changes must be documented under `## [Unreleased]`.
* **Key 3 (Adversarial Code Audit Pump & Auditor Merge-Clerk Decoupling)**:
  Six-pillar adversarial audit under the presumption of guilt (Changelog gate, Two-point diff, holistic integration, literal fidelity subordinate to Pillar 6, carcass purge, structural assertions, anti-heuristic & non-arbitrary decision logic where Pillar 6 overrides Literal Fidelity, `altitude-check` Checkpoint 3 against `CRIT-NARROW-BANDAID` / `CRIT-CONVOLUTED-BLOAT`, plus `prune-changeset` Checkpoint 2 against `CRIT-INVENTED-PATTERN`, `CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`, `CRIT-TEST-BLOAT`, and `CRIT-HYGIENE-DRIFT` honoring the Audit-Resolution Guard) with iterative Delta Re-Pump loop until 0 open defects remain.
  - *Auditor Merge-Clerk Decoupling Invariant*: The Adversarial Auditor ONLY inspects and ratifies/rejects Key 3 (`vine audit inspect` + `vine audit approve/reject`). The Lead Orchestrator is solely responsible for running `vine weave` after Key 3 ratification. The Orchestrator is strictly forbidden from delegating weaving (`--weave`), merge conflict resolution, `ROADMAP.md` updates, or release chores to the Adversarial Auditor. Turning the Auditor into a merge clerk biases the LLM toward rubber-stamping audits just to finish its administrative checklist.
  - *Inverted Effort Gradient & Evidence Mandate*: Rejection is the fast path whenever ANY doubt or defect exists (`vine audit reject <task_id> --ticket <hex> --reason "..."`). Approval is evidence-bound and strictly requires `--evidence "..."` citing specific changed file basenames, provider->consumer call-sites, and negative control assertions from the diff (`vine audit approve <task_id> --ticket <hex> --evidence "..."`).
  - *Inspection & Anti-Force*: The independent Auditor MUST execute `vine audit inspect <task_id>` before approval; using `--force` on approvals is strictly prohibited. Auditors are adversarial verifiers, NOT release or merge clerks.
* **Weave**: `vine weave && rhizo ack queue:<project>:tasks <task_id>`
* **Two-Wave Adversarial Review & Meta-Triage (`garden review`)**:
  For branch diffs (`garden review [--diff]`) or deep codebase audits (`garden review --audit`), Garden orchestrates a deterministic two-wave review ceremony: Wave 1 runs parallel discovery reviewers (multi-lens across 100% of diff hunks in `--diff` mode, or disjoint structural `moduleGroup` shards + repo-wide Green-Mirage verifier in `--audit` mode; zero magic line/file thresholds); Wave 2 spawns a fresh Adversarial Meta-Reviewer (`@meta-reviewer`) enforcing all 5 Empirical Triage Gates (`Gate 1` Ground-Truth, `Gate 2` Live Call-Graph Reachability, `Gate 3` Realistic Scale, `Gate 4` Minimal-Fix / Zero-API-Creep & `prune-changeset` 5 Minimalism Lenses honoring the Audit-Resolution Guard, `Gate 5` First-Do-No-Harm & Pillar 6 Anti-Heuristic) and the 4-bucket scorecard (`KEEP_HIGH_VALUE`, `REWRITE_FIX`, `DROP_FALSE_POSITIVE`, `DROP_BLOAT`). Ratified fixes sow directly into `.garden/seeds/*.toml` via `garden review --sow "<finding_title>"` with zero on-disk JSON.
* **Post-Push CI Verification**: After weaving and pushing to remote when CI is running, if your coding harness supports native timers/schedules, set a periodic check (default: every 5m, max 12 checks / 1h) to verify CI completion (`gh run list` / `gh run view`) and cancel the timer once CI passes or fails.

### 4. Contract-First Trellis as Default Mode (`garden trellis`)
Contract-First Trellis is **ON by default** across `garden init` (`[swarm].contract_first = true`), `garden germinate`, `garden prompts`, and `garden launch`. Pass `--no-trellis` ONLY for trivial single-file tweaks, typo fixes, or documentation-only edits.
* **`garden trellis` CLI Subcommands**:
  - `garden trellis discover [--dir <path>] [--json]`: Runs 4-layer deterministic discovery (Layer 1 `vine.toml`/`.vine.toml` overrides -> Layer 2 manifest/dependency parsing -> Layer 3 CI workflow/script extraction -> Layer 4 `os.findExe` toolchain checks).
  - `garden trellis init [--dir <path>] [--force] [--json]`: Scaffolds or in-place merges `[verification]` (`test_command`) and `[contracts]` (`build_command`, `contract_primitive`, `contract_primitives`, `sealed_paths`) into `vine.toml` while preserving `[project]`, `[strand]`, and `[ownership]`.
  - `garden trellis check [--dir <path>] [--task <id>] [--base <ref>] [--seal <globs>] [--own <globs>] [--skeleton] [--json]`: Invokes `vine gate` (with `--skeleton` / `--seal` / `--own`) + `vine collisions --repo <dir> --json`, failing closed on Red Mirage (`12`), Contract Tampering (`8`), Ownership Violations / Collisions (`9`), or Stale Contracts (`10`).
  - `garden trellis status [--dir <path>] [--json]`: Combines discovered capabilities, `vine.toml` sealed paths / ownership rules, and `vine list --json`.
* **Polyglot Capability Discovery Table**:
  | Stack | Manifests | Type Checker / Build | Runtime Contract Lib | Default Test Command | Default Sealed Paths |
  | :--- | :--- | :--- | :--- | :--- | :--- |
  | **Nim** | `*.nimble`, `config.nims`, `nim.cfg` | `nim check` / `nimble check` | `typeof(proc) + UnimplementedContractError` | `nimble test` | `src/*_contract*.nim`, `src/contracts/**`, `tests/contract_*.nim`, `tests/contracts/**` |
  | **Python** | `pyproject.toml`, `requirements*.txt`, `setup.py` | `[uv/poetry run] mypy .` / `pyright` / `python3 -m compileall -q .` | `pydantic` / `msgspec` / `attrs` / `marshmallow` / `beartype` / `typing.Protocol + inspect.signature` | `[uv/poetry run] pytest` / `python3 -m unittest discover` | `src/**/contracts*.py`, `src/**/protocols*.py`, `tests/contract_*.py`, `tests/test_contract_*.py` |
  | **TypeScript / JS** | `package.json`, `tsconfig.json`, `pnpm-workspace.yaml` | `tsc --noEmit` (`npx tsc --noEmit` / `scripts.typecheck`) / recursive non-stdin `node --check` | `zod` / `valibot` / `typebox` / `io-ts` / `arktype` / interface + guard | `vitest` / `jest` / `node --test` / `npm test` | `src/**/*.contract.ts`, `src/contracts/**`, `tests/*.contract.test.ts`, `tests/contracts/**` |
  | **Rust** | `Cargo.toml` | `cargo check --tests` | `trait + serde` | `cargo test` | `src/contracts.rs`, `src/contracts/**`, `tests/contract_*.rs` |
  | **Go** | `go.mod` | `go test -run=^$ ./...` | `Go interface` | `go test ./...` | `*_contract.go`, `contracts/**`, `*_contract_test.go` |
* **Vine Two-Phase Skeleton & `--seal`/`--own` Integration**:
  - **Stage 1.5**: Run `garden trellis discover --json` and `garden trellis init` before drafting contracts.
  - **Stage 3.5**: On `vine new task-<slug>-skeleton --parent epic/<slug>`, commit typed contracts, `UNIMPLEMENTED_CONTRACT` stubs, and red contract tests; run `vine submit --skeleton --seal "<sealed_paths>"` (Phase 1 build must exit `0`; Phase 2 tests must fail explicitly on `UNIMPLEMENTED_CONTRACT` with zero `[OK]`/`PASSED`/`SKIPPED`, rejecting mirages with `ExitGateRedMirage = 12`); complete Key 3 audit and `vine weave` into `epic/<slug>`.
  - **Parallel Child Strands**: Branch off `--parent epic/<slug>` with disjoint `--own "<owned_paths>"` globs (or `[ownership]` in `vine.toml`). `vine gate` and `garden trellis check` enforce `ExitGateOwnershipViolation (9)` on cross-strand overlaps/out-of-scope edits, `ExitGateContractTampered (8)` on sealed file edits, and `ExitGateStaleContract (10)` after epic contract amendments.
<!-- END GARDEN GUIDE -->
"""

type
  GuideStatus* = enum
    gsInstalled,
    gsNotFound,
    gsMalformed,
    gsFileMissing

proc checkGuide*(targetPath: string): GuideStatus =
  if not fileExists(targetPath):
    return gsFileMissing

  let content = readFile(targetPath)
  let hasBegin = content.contains(MarkerPrefix)
  let hasEnd = content.contains(EndMarker)

  if hasBegin and hasEnd:
    return gsInstalled
  elif hasBegin xor hasEnd:
    return gsMalformed
  else:
    return gsNotFound

proc installGuide*(targetPath: string): tuple[success: bool, message: string] =
  let status = checkGuide(targetPath)

  if status == gsMalformed:
    return (false, "Error: Malformed markers detected in " & targetPath & " (one marker found without matching pair). Aborting to prevent data loss.")

  let pid = getCurrentProcessId()
  let tmpPath = targetPath & ".tmp." & $pid

  try:
    if status == gsFileMissing:
      let parentDir = targetPath.splitPath.head
      if parentDir.len > 0:
        createDir(parentDir)
      let initialContent = "# AGENTS.md — Multi-Agent Coordination Guide\n\n" & CanonicalGuideContent.strip() & "\n"
      writeFile(tmpPath, initialContent)
      moveFile(tmpPath, targetPath)
      return (true, "Created " & targetPath & " and installed Garden Guide [" & GuideVersion & "].")

    let content = readFile(targetPath)

    if status == gsInstalled:
      # In-place update between markers
      let lines = content.splitLines()
      var newLines: seq[string] = @[]
      var inBlock = false
      var replaced = false

      for line in lines:
        if line.contains(MarkerPrefix):
          inBlock = true
          if not replaced:
            newLines.add(CanonicalGuideContent.strip())
            replaced = true
          continue
        elif inBlock and line.contains(EndMarker):
          inBlock = false
          continue

        if not inBlock:
          newLines.add(line)

      writeFile(tmpPath, newLines.join("\n") & "\n")
      moveFile(tmpPath, targetPath)
      return (true, "Updated Garden Guide to [" & GuideVersion & "] in " & targetPath & ".")

    else:
      # Append block cleanly
      var newContent = content.strip() & "\n\n" & CanonicalGuideContent.strip() & "\n"
      writeFile(tmpPath, newContent)
      moveFile(tmpPath, targetPath)
      return (true, "Appended Garden Guide [" & GuideVersion & "] to " & targetPath & ".")
  except CatchableError as e:
    if fileExists(tmpPath):
      try: removeFile(tmpPath) except CatchableError: discard
    return (false, "Error installing Garden Guide into " & targetPath & ": " & e.msg)

proc uninstallGuide*(targetPath: string): tuple[success: bool, message: string] =
  let status = checkGuide(targetPath)

  case status
  of gsFileMissing:
    return (false, "Target file does not exist: " & targetPath)
  of gsNotFound:
    return (true, "Garden Guide is not present in " & targetPath & " (nothing to remove).")
  of gsMalformed:
    return (false, "Error: Malformed markers detected in " & targetPath & " (unbalanced begin/end markers). Refusing to modify file.")
  of gsInstalled:
    let pid = getCurrentProcessId()
    let tmpPath = targetPath & ".tmp." & $pid

    try:
      let content = readFile(targetPath)
      let lines = content.splitLines()
      var newLines: seq[string] = @[]
      var inBlock = false

      for line in lines:
        if line.contains(MarkerPrefix):
          inBlock = true
          continue
        elif inBlock and line.contains(EndMarker):
          inBlock = false
          continue

        if not inBlock:
          newLines.add(line)

      # Clean up trailing whitespace
      var cleanOutput = newLines.join("\n").strip()
      if cleanOutput.len > 0:
        cleanOutput &= "\n"

      writeFile(tmpPath, cleanOutput)
      moveFile(tmpPath, targetPath)
      return (true, "Uninstalled Garden Guide from " & targetPath & ".")
    except CatchableError as e:
      if fileExists(tmpPath):
        try: removeFile(tmpPath) except CatchableError: discard
      return (false, "Error removing Garden Guide from " & targetPath & ": " & e.msg)
