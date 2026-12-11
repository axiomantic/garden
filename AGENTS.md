# AGENTS.md — Rhizo & Multi-Agent Workspace Guide

This repository guide establishes the runtime invariants, directory hygiene, and coordination protocols for AI coding agents operating across projects.

<!-- BEGIN RHIZO GUIDE [v2.0] -->
<!-- DO NOT EDIT DIRECTLY: Managed by `rhizo guide install` -->

## Rhizo Multi-Agent Coordination Guide

This repository utilizes **Rhizo** for inter-assistant communication, distributed locking, and synchronized task queues over Redis/Valkey.

### 0. Self-Bootstrapping Prerequisite
All multi-agent coordination requires `rhizo` and `rift`:
```bash
npm install -g @axiomantic/rhizo rift-snapshot
```
*(In restricted environments: prefix with `npx -y @axiomantic/rhizo` or `npx -y rift-snapshot`).*

### 1. Invariants & Identity
<INVARIANT>
Identity Allocation: Agent identity must be unique and collision-free. Run 'rhizo name' to acquire an atomically reserved unique codename (held in Redis for 10 minutes). Coding harness subshells do not preserve environment variables across tool turns. Record the literal name output from 'rhizo name' (e.g. 'rhizo-sequoia') in your reasoning context and pass it explicitly in all subsequent commands: 'rhizo open <name>', 'rhizo listen <name>'.
</INVARIANT>

<INVARIANT>
Single-Orchestrator Mutual Exclusion via Leader Leases: Every project has at most ONE active Orchestrator. When assuming or claiming the orchestrator role for a project, the candidate session MUST acquire the distributed leader lease:
```bash
rhizo leader acquire orchestrator:<project> --agent <name> --lease 7200
```
If the command outputs 'HELD:<incumbent>' (or status is active under another leader), an active orchestrator is already leading the cluster for <project>. The incoming session MUST NOT usurp leadership, force-kill the incumbent, or issue conflicting directives. It must stand by, coordinate as a peer worker, or notify the operator. When the orchestrator voluntarily steps down or completes the mission, it must run 'rhizo leader resign orchestrator:<project> --agent <name>'.
</INVARIANT>

<INVARIANT>
Deprecation of Aliases in Favor of Sovereign Handles & Capability Tags: Legacy aliases ('rhizo alias') are deprecated. Swarms must not rely on mutable alias redirections or static role names. Every session operates under its sovereign unique codename (allocated via 'rhizo name') and advertises its capabilities dynamically via tags (e.g. 'rhizo tag add orchestrator', 'rhizo tag add lead'). Multicast and routing target capability tags directly (e.g. '@orchestrator', '@<project>') or elect dynamic leaders via 'rhizo leader status orchestrator:<project>'.
</INVARIANT>

<INVARIANT>
Unbootstrapped Session Identity: If a session was NOT explicitly bootstrapped with an identity in its conversation history (via a Garden bootstrap prompt card, an explicit operator assignment, or prior 'rhizo open <name>' in that same conversation), it MUST NEVER guess, adopt, or assume an existing identity from 'rhizo who --json' or static role files. If the operator commands '/rhizo listen' without arguments in an unbootstrapped session, the session MUST either:
1. Run 'rhizo name' to allocate a fresh unique identity, followed by 'rhizo open <name>', OR
2. Ask the operator via 'ask_question' which persona or role this window represents.
Never assume you are the orchestrator or an existing active worker simply because those names appear in the project directory.
</INVARIANT>

<INVARIANT>
Capability-Aware Worker Execution & Subagent Policy: First check 'rhizo who --all --json' and attach to active standing project or unassigned pool top-level/'tmux' workers when available (attaching to existing active workers in 'rhizo who --all --json' applies to standing top-level windows / 'tmux' sessions, NEVER to recycling completed task subagents). On cold starts or when spawning subagent workers, execution mode matches harness visibility and direct chat interactivity:
1. Drillable Persistent Subagents (Default on Antigravity IDE & OpenCode Desktop): Persistent child sessions where the operator can click in and chat interactively (e.g., Antigravity 'invoke_subagent' + 'send_message' with clickable 'conversation://<id>' links, or OpenCode Desktop child sessions) are valid swarm workers when they follow the full worker procedure (fresh subagent + unique 'rhizo name' + 'rhizo open <name>', explicit '--agent <name>', isolated 1:1 Vine strand, 'vine submit', independent Key 3 audit by a separate fresh auditor subagent, and 'rhizo close <name>' on completion).
2. Automated 'tmux' Panes (Codex CLI in tmux / opt-in CLI): CLI sessions spawned in 'tmux' panes wired to 'rhizo listen' and prompt cards.
3. Top-Level Prompt Card Sessions (Default on Codex Desktop & non-tmux CLI): Independent interactive windows bootstrapped via Garden 10-backtick prompt cards.
Opaque, non-interactive CLI subagents (such as headless 'Task' jobs that cannot be drilled into or steered) are STRICTLY PROHIBITED as cluster swarm workers.
</INVARIANT>

<INVARIANT>
Fresh Subagent Per Task Invariant (Zero Cross-Task Reuse — Context Hygiene): In subagent orchestration mode ('subagents'), subagents ('invoke_subagent' on Antigravity IDE / child sessions on OpenCode Desktop) are strictly 1:1 per task (or per single-strand Key 3 audit) and MUST NEVER be reused across different tasks or across different Key 3 strand audits (saves context and prevents attention degradation). Always spawn a fresh subagent with a fresh 'rhizo name' for every new task and every Key 3 audit; restrict 'send_message' strictly to same-task follow-ups (e.g., mid-task clarification or a Key 3 Delta Re-Pump on that exact rejected strand), and run 'rhizo close <name>' once the strand is woven or the audit concludes. Attaching to existing active workers in 'rhizo who --all --json' applies ONLY to standing top-level windows / 'tmux' sessions, NEVER to recycling completed task subagents.
</INVARIANT>

<FORBIDDEN>
Zero Dirty Commits: Never stage or commit coordination metadata (*.lock, .rhizo.*) into Git. Keep all agent state in ~/.gitignore_global.
</FORBIDDEN>

### 2. Listener Discipline & Anti-Token-Thrash
<CRITICAL>
Always run 'rhizo listen <agent>' with zero timeout (infinite wait). Bounded timeouts cause empty LLM turn wakeups that exhaust token budgets. Never execute 'rhizo listen &' or redirect output ('> /dev/null').
</CRITICAL>

<FORBIDDEN>
Never Hijack or Kill Another Session's Active Listener: When 'rhizo listen <agent>' fails with "Error: Listener already active for agent ... (PID X)", an agent MUST NEVER kill that PID, run 'kill <pid>', or pass '--force' unless the agent has verified in its own conversation history that this agent name was explicitly opened and running in THIS session. In 'rhizo who', 'status: STALE' only indicates that no messages have been routed recently; it does NOT mean the blocking listener process in another window is dead or orphaned. Killing listener PIDs from other windows corrupts the cluster, severs peer communication, and hijacks sovereign sessions.
</FORBIDDEN>

<INVARIANT>
No Double-Daemons: If an ad-hoc subagent is explicitly requested by the operator for a one-off inspection, 'rhizo listen' inside that subagent must run as a synchronous blocking foreground command that exits on message receipt. Never spawn background daemons inside subagents.
</INVARIANT>

<FORBIDDEN>
Never Wrap 'rhizo listen' in a Bash Loop: Never execute 'while true; do rhizo listen; done' or 'until rhizo listen'. Coding harnesses and parent agents only receive output and wake up when the tool execution TERMINATES. An infinite loop inside a single command prevents the process from returning, trapping the message payload inside an unmonitored subshell log and hanging the parent task forever. Each 'rhizo listen' must be a single-shot execution that exits on delivery; re-arming is the orchestrator's job in a separate task or subsequent turn.
</FORBIDDEN>

### 3. Task Claiming & Fencing
<INVARIANT>
Always negotiate leases when claiming tasks: 'rhizo claim <queue> --lease <sec>'. Acquire fencing tokens before modifying shared resources: 'rhizo lock <resource> --fencing'. Acknowledge completion with 'rhizo ack' only after verification.
</INVARIANT>

### 4. Task Routing & Optional System 1
<INVARIANT>
System 1 Routing is strictly optional. All core primitives (messaging, locking, explicit queues 'rhizo enqueue <queue>') require zero ML models and zero configuration files. Semantic routing ('rhizo enqueue --route <text>') is an optional triage accelerator; it resolves cascading rules starting from a machine-wide global configuration (~/.config/rhizo/rhizo-routes.yaml or routes.yaml, created via 'rhizo route init --global') down through repo-root and subdirectory rhizo-routes.yaml files (scaffold via 'rhizo route init'). All projects inherit global rules unless overridden.
</INVARIANT>

### 5. Case-Insensitive Coordination
<INVARIANT>
Case-Insensitive Channels & Entities: Agent codenames, inbox addresses, multicast tags ('@tag'), work queues ('queue:<name>'), distributed locks ('lock:<name>'), pub/sub channels ('channel:<name>'), tasks, and run cancellations are normalized case-insensitively. Agents may freely route and coordinate without concern for casing variations.
</INVARIANT>

### 6. Delegation Precedence & Operator-Named Worker Mandate
<INVARIANT>
Delegation Precedence & Operator-Named Worker Mandate: When instructed to "delegate", "assign", or "dispatch" work, an orchestrator MUST dispatch tasks to active standing top-level / 'tmux' workers in the cluster over Rhizo ('rhizo send <worker>', 'rhizo enqueue queue:<project>:tasks', or 'rhizo task assign/claim'). Attaching to existing active workers in 'rhizo who --all --json' applies to standing top-level windows / 'tmux' sessions, NEVER to recycling completed task subagents. In subagent orchestration mode ('subagents'), NEVER reuse subagents across different tasks or across different Key 3 strand audits (Zero Cross-Task Reuse — Context Hygiene): always spawn a fresh subagent ('invoke_subagent' on Antigravity IDE / child session on OpenCode Desktop) with a fresh 'rhizo name' per task and per single-strand Key 3 audit (Fresh Subagent Per Task), restrict 'send_message' strictly to same-task follow-ups (e.g., mid-task clarification or a Key 3 Delta Re-Pump on that exact rejected strand), and run 'rhizo close <name>' once the strand is woven or the audit concludes. On cold starts with no active standing cluster workers, use the harness's capability-aware default (fresh 1:1 drillable subagents with clickable session links on Antigravity IDE & OpenCode Desktop; automated 'tmux' panes or 10-backtick prompt cards on CLI / Codex Desktop). Opaque non-interactive subagents (e.g. headless 'Task' tools without drill-in chat) must NEVER fulfill cluster swarm roles and remain restricted to transient single-turn ad-hoc inspections.
Furthermore, when the operator explicitly requests or names a worker or peer session (e.g. 'u + autopxd-architect' or 'assign to worker-1'), the orchestrator MUST dispatch directly to that named recipient over Rhizo ('rhizo send --to <worker> ...'). The orchestrator MUST NEVER gate delegation on whether that worker appears in local single-project 'rhizo who', and MUST NEVER fall back to internal subagents. When inspecting the cluster roster for active workers, an orchestrator MUST query 'rhizo who --all --json' (or check specific peers via 'rhizo who <worker>' / 'rhizo probe <worker>'). Never assume the cluster is empty based solely on local single-project 'rhizo who' output.
</INVARIANT>

### 7. Post-Compaction Ceremony Restoration
<INVARIANT>
Post-Compaction Ceremony Restoration: If a session utilizes Rhizo, Garden, or Vine, context compaction purges operational invariants from memory. Compacting agents MUST preserve the `SWARM_RUNTIME_STATE` block and insert the mandatory instruction commanding the post-compact agent to immediately re-read the active coordination skills (`rhizo`, `garden`, `vine`, `orchestrate-swarm`) before executing further tools. Post-compact agents MUST obey this instruction and preserve it across all future compactions.
</INVARIANT>

### 8. Orchestrator Non-Implementation & Intake Gate
<CRITICAL>
Orchestrator Non-Implementation Invariant: When acting as an Orchestrator (or in any session with active cluster workers), you are a CONDUCTOR, NOT A CODER. When the operator presents a task, feature request, bugfix, or asks to work on something: YOU MUST NEVER DIRECTLY BEGIN WRITING CODE OR EDITING FILES (`write_to_file`, `replace_file_content`, `edit_file`).

1. Pre-Authorized Directives & Active Fleet Fast-Path: When the operator instructs 'work on this with your workers', 'delegate this', 'dispatch to the swarm', or when active cluster workers exist in `rhizo who --all`, the Orchestrator MUST NOT stop to ask routing questions or wait for human confirmation. It must immediately break down work, provision strands (`vine strand`), and dispatch directly over Rhizo (`rhizo send --to <worker>`) or enqueue to work queues (`rhizo enqueue queue:<project>:tasks`).
2. Mandatory ask_question Tool Discipline: If operator routing input is genuinely required (a true cold start with 0 cluster workers online), the orchestrator MUST invoke the interactive `ask_question` tool. Dumping numbered multiple-choice lists (1, 2, 3) in raw chat text is STRICTLY PROHIBITED.
3. Project-Scoped Fleet Mandate & Anti-Hijacking Invariant: When online workers exist FOR THIS PROJECT (or in the unassigned pool: project 'unassigned'/'default' or tagged 'pool'/'float'/'shared'), dispatch or repurpose existing workers over Rhizo. Workers assigned to another named project are protected against cross-project poaching. If only foreign project workers are online, the orchestrator MUST NOT hijack them, but must instead bootstrap dedicated workers via prompt cards.
4. Cold-Start Routing Options (via ask_question only):
   - Enqueue to Cluster Work Queue (`rhizo enqueue queue:<project>:tasks`)
   - Dispatch Directly to Worker (`rhizo send <worker>`)
   - Execute Inline in Main Chat (only with explicit operator confirmation)
Direct inline implementation is strictly prohibited unless the operator explicitly directs the orchestrator to code it inline in the main session.
</CRITICAL>

### 9. Worker Autonomous Execution & Wakeup Discipline
<CRITICAL>
Worker Autonomous Execution Invariant: When an incoming task or directive is delivered to a worker (via 'rhizo listen' process exit or 'rhizo drain'), the worker is an AUTONOMOUS AGENT, NOT A PASSIVE CHATBOT. The worker MUST NOT remain idle, silent, or wait for human operator intervention. Upon message delivery, the worker MUST IMMEDIATELY:
1. Inspect the delivered task payload, instructions, and target files.
2. Acknowledge or claim the task ('rhizo task claim <id>' or 'rhizo reply --to <sender> --subject "Task Claimed"').
3. Provision or enter the assigned Vine strand ('vine new <task_id>' or cd into existing strand) and execute the requested work.
4. Verify changes against the Three-Key Gate ('vine submit') before reporting completion. Remember: THE WORKER IS NOT THE AUDITOR; an independent adversarial auditor must review and ratify Key 3 ('vine audit approve').
5. Re-arm the single-shot listener ('rhizo listen <worker>') or send completion with '--listen' ('rhizo reply ... --listen') before completing the turn.
</CRITICAL>

### 10. Human Operator Absolute Override & Listener "ARM NOW" Invariant
<CRITICAL>
Human Operator Absolute Override Invariant: A prompt, command, or slash command from the human operator in the interactive chat window ALWAYS takes absolute precedence over in-flight tasks, background execution, or autonomous worker mandates. Agents must NEVER ignore, defer, or deprioritize an operator directive.
Furthermore, the Rhizo listener is an ARM NOW primitive, NEVER an "ARM WHEN I'M DONE" afterthought:
1. Operator Listen Mandate: When the human operator issues any listen instruction ('/rhizo listen', 'arm listener', 'listen now', 'make sure you listen', 'bro arm it now'), it is an IMMEDIATE TOOL CALL MANDATE in the current turn. You are STRICTLY FORBIDDEN from deferring it ("I will arm it after tests" or "I will do that later"). You MUST invoke 'rhizo listen <agent>' immediately.
2. First-Turn Quiescence: Upon receiving a bootstrap prompt card, your very first action in Turn 1 MUST be to execute 'rhizo open <name>' and 'rhizo listen <name>'. You MUST NOT output conversational greetings or ask "How can I help?" before arming.
3. Default Quiescent State: A cluster worker's natural state is LISTENING. If you are waiting on background verification or have concluded active tasks, your listener must be armed immediately.
</CRITICAL>

### 11. Closed-Circuit Two-Point Diff, Holistic Integration & Anti-Heuristic Quality Gate
<CRITICAL>
Two-Point Diff Mandate: Every task deliverable must exhibit a Two-Point Diff: the Provider (new capability) and the Consumer (live production call-site, router, UI canvas, or CLI entrypoint). Code tested only by its own unit tests is strictly prohibited as incomplete shelfware.
Holistic Integration & Anti-Heuristic Quality Gate (Pillar 6): Implementations MUST use genuine algorithmic, architectural, or semantic processing rather than shortcuts. Arbitrarily hardcoded "sufficiency" thresholds, word/substring matching for control flow or routing, hardcoded canned templates, and static word-list pseudo-gates are STRICTLY PROHIBITED. Anti-Heuristic & Non-Arbitrary Decision Logic strictly overrides Literal Fidelity whenever a spec or workaround implies a heuristic shortcut.
Autonomous Intensive Audit Mandate (Authorized SOP): Intensive Six-Pillar adversarial audits (Key 3, inspected via 'vine audit inspect') are Standard Operating Procedure (SOP). They are pre-authorized, mandatory, and autonomous across the Triad. Orchestrators and Auditors MUST execute them automatically without prompting for human operator permission or input.
Aggressive Replacement Purge: Any existing code, configurations, or fallbacks that the feature is intended to replace or upgrade MUST BE DELETED in the same strand. Never keep obsolete logic as a fallback or dead shim.
</CRITICAL>
<!-- END RHIZO GUIDE -->

<!-- BEGIN VINE GUIDE [v1.8] -->
<!-- DO NOT EDIT DIRECTLY: Managed by `vine guide install` -->

## Vine Workspace & Strand Coordination Guide

Vine manages zero-cost Rift copy-on-write workspaces (**Strands**), polyglot build cache normalizers, and the Three-Key integration gate for parallel agent development.

### 0. Self-Bootstrapping Prerequisite
This project requires `rhizo` and `vine`. If `command -v rhizo` or `command -v vine` fails, install them via npm:
```bash
npm install -g @axiomantic/rhizo @axiomantic/vine
```

### 1. Invariants & Strand Identity
* **1:1 Worker Strand Allocation**:
  Workspaces (Strands) are allocated strictly 1:1 to individual worker tasks/personas (whether top-level Rhizo sessions, `tmux` CLI panes, or persistent drillable subagents in Antigravity IDE / OpenCode Desktop). Never share a single strand directory concurrently across multiple workers or let opaque ephemeral subagents mutate the parent working tree directly.
* **Fresh Subagent Per Task (1:1 Subagent & Strand Allocation)**:
  In subagent orchestration mode (`subagents`), **both the Vine strand AND the subagent instance are strictly 1:1 with a single task (or single Key 3 audit)**: NEVER reuse a subagent across different tasks, different strands, or different Key 3 audits. Always spawn a fresh subagent per task and per Key 3 audit to save context and prevent cross-task context pollution; restrict `send_message` strictly to same-strand follow-ups such as Delta Re-Pump remediation, and close completed subagent handles via `rhizo close <name>`.
* **No Workspace-Scoped Identity Files**:
  Agent identity is strictly decoupled from directory paths. Never create or read `.rhizo.agent` or `.vine.agent` in any project or strand directory.
* **Zero Dirty Commits**:
  All strand state, lockfiles, temporary buffers, and manifests must be ignored in `~/.gitignore_global` or `.git/info/exclude`. Never stage or commit coordination metadata (`workspaces/`).
* **Post-Compaction Ceremony Restoration**:
  Whenever context compaction occurs in a session that used Vine (or Rhizo/Garden), the compaction summary MUST include the mandatory directive commanding the resurrected agent to re-read `vine` (and `rhizo`/`garden` if active) and inspect active strands before touching canonical trunk files. This directive must remain intact across all future compactions.
* **Compaction Recovery**:
  Whenever starting a session or recovering from context compaction, inspect active strands before editing canonical files:
  ```bash
  vine list 2>/dev/null || rift list 2>/dev/null || ls -la ~/Development/workspaces/ 2>/dev/null || true
  ```
  If an assigned task has an active strand (via 'vine status' or Redis), re-anchor to that directory instead of touching the canonical repository root.
* **Closed-Circuit Two-Point Diff & Holistic Integration Mandate**:
  Never construct isolated code in a vacuum. Every strand deliverable must contain both a Provider (new capability) and an active Consumer call-site (live entrypoint, router, CLI dispatcher, or UI). Modules tested solely by their own test suites are strictly prohibited as incomplete shelfware. Furthermore, the integration must be holistic (no toys, stubs, mocks, or shallow heuristics). Any legacy or obsolete code targeted for replacement MUST be deleted in the same strand—never preserved as a vestigial fallback or commented out.
* **Anti-Heuristic & Non-Arbitrary Decision Logic Mandate (Pillar 6)**:
  Static word-matching pseudo-gates are prohibited; genuine heuristic prevention is enforced across Design (Gate A), Worker Claim Bundle Disclosure (Gate B), and Key 3 Adversarial Audit Pillar 6 (Gate C). Deliverables must NOT rely on arbitrary "sufficiency" concepts or magic count/score/hop thresholds (`count >= N`, `score > X`, `hasSufficient...`), word/substring/prefix matching (`contains`, `startsWith`, static keyword lists) to classify intent or decide control flow where structural AST/type/schema/state-machine/model evaluation belongs, hardcoded canned templates, or static word-blacklist pseudo-gates. Pillar 6 (Anti-Heuristic) strictly overrides Literal Fidelity at Key 3 (`CRIT-HEURISTIC-SPEC` / `CRIT-HEURISTIC-HANDWAVE`).
* **Autonomous Intensive Audit Mandate (Authorized SOP)**:
  Intensive Six-Pillar adversarial audits (Key 3) are Standard Operating Procedure (SOP). They are pre-authorized, mandatory, and autonomous across the Triad. Orchestrators and Auditors MUST execute them automatically without prompting for human operator permission or input.
* **Literal Fidelity & Reference Parity Mandate (Anti-Approximation — Subordinate to Pillar 6)**:
  When recreating, porting, reverse-engineering, duplicating functionality from an existing reference, or executing an operator directive where fidelity is expected, the deliverable must exhibit literal, true fidelity—EXCEPT where a prompt, spec, or addendum prescribes a heuristic hand-wave, in which case Pillar 6 (Anti-Heuristic) overrides Literal Fidelity (`CRIT-HEURISTIC-SPEC`). Approximations ("looks right", "good enough for happy paths", or "approximate heuristic") are STRICTLY REJECTED. The implementation must literally be the thing that was asked for, matching all edge cases, type boundaries, flags, and error flows.
* **Structural Assertion Rigor (Anti-Green-Mirage)**:
  Partial or loose assertions ("loosey goosey" tests like `assert "foo" in bar` or `assert len(arr) > 0`) are strictly forbidden. Tests must assert complete object equality (`assert actual == expected`) and cover negative controls.
* **Pre-Weave Changelog Invariant**:
  Whenever a project has an existing changelog (`CHANGELOG.md`, `changelog.md`, `CHANGES.md`, etc.), deliverables MUST document their changes under `## [Unreleased]` before passing Key 2. Strands with substantive changes that fail to update an existing changelog are rejected at Key 2 (`GATE_CHANGELOG_VIOLATION`, exit code 5) unless explicitly bypassed with `--allow-no-changelog` or `allow_no_changelog = true` in `vine.toml`.

---

### 2. When to Spin a Strand vs. Working in Trunk
* **Spin an Isolated Strand when**:
  - The repository contains Git submodules (e.g., PebbleOS).
  - The task requires complex, multi-file refactoring or high risk of breaking `main`.
  - Parallel workers or assistants are operating simultaneously on different tasks.
* **Work Directly in Trunk when**:
  - The task is a trivial 1-file documentation fix, typo correction, or minor configuration tweak.

---

### 3. Strand Provisioning Protocol

#### Step 1: Directory Setup
All strands live outside canonical repositories to prevent recursive indexing and IDE thrashing:
```bash
STRAND_DIR="$HOME/Development/workspaces/<project>/<task-slug>/<repo>"
mkdir -p "$(dirname "$STRAND_DIR")"
```

#### Step 2: Submodule Pre-Flight Check & Workspace Creation
1. **Check for Uninitialized Submodules**:
   ```bash
   if git submodule status 2>/dev/null | grep -q '^-'; then
     echo "WARNING: Canonical repository has uninitialized submodules. Initialize first before cloning!"
   fi
   ```
2. **Clone Workspace via Rift Copy-on-Write**:
   - **Repositories with Submodules (e.g. PebbleOS)**:
     Use `rift` (polyglot CoW cloning of working tree + `.git/modules` in ~9s with 0 extra blocks):
     ```bash
     rift create --into "$(dirname "$STRAND_DIR")" --name "<repo>"
     ```
   - **Monolithic Repositories without Submodules (e.g. rhizo, redis)**:
     Use native Git worktree:
     ```bash
     git worktree add "$STRAND_DIR" -b "<branch>"
     ```
3. **Stat Cache Warmup**:
   Silences inode change time (`ctime`) differences in <15ms:
   ```bash
   git -C "$STRAND_DIR" update-index --refresh >/dev/null 2>&1 || true
   ```

#### Step 3: The Universal Reflink & Cache Vendoring Fast-Path
Clone pre-built dependency caches from the canonical repository in <80ms without consuming physical disk space:
```bash
CANONICAL_REPO="$HOME/Development/<project>"
VENDORED_DIRS=("deps" "nimbledeps" "vendor" "node_modules" ".zig-cache")

for vdir in "${VENDORED_DIRS[@]}"; do
  if [ -d "$CANONICAL_REPO/$vdir" ] && [ ! -d "$STRAND_DIR/$vdir" ]; then
    cp -c -R "$CANONICAL_REPO/$vdir" "$STRAND_DIR/$vdir" 2>/dev/null || cp -a --reflink=auto "$CANONICAL_REPO/$vdir" "$STRAND_DIR/$vdir" 2>/dev/null || cp -R "$CANONICAL_REPO/$vdir" "$STRAND_DIR/$vdir"
  fi
done
```

#### Step 4: Python Virtual Environment (`.venv`) Policy
1. Inspect `$CANONICAL_REPO/.venv/pyvenv.cfg`.
2. **If `relocatable = true`**: Safe to clone:
   ```bash
   cp -c -R "$CANONICAL_REPO/.venv" "$STRAND_DIR/.venv" 2>/dev/null || cp -a --reflink=auto "$CANONICAL_REPO/.venv" "$STRAND_DIR/.venv" 2>/dev/null || cp -R "$CANONICAL_REPO/.venv" "$STRAND_DIR/.venv"
   ```
3. **If NOT relocatable**: **Do not blind-copy** (prevents mutating parent environment via absolute shebangs).
   - Check `vine.toml` for `venv_policy`:
     - If `recreate`: Run `UV_VENV_RELOCATABLE=1 uv venv "$STRAND_DIR/.venv"` (~12ms).
     - If `prompt` (default): Ask user whether to recreate or skip.

#### Step 5: Non-Destructive Polyglot `.envrc` Setup
Place this `.envrc` in `$STRAND_DIR` and run `direnv allow "$STRAND_DIR"`:
```bash
# Source parent repository .envrc if present (non-destructive chaining with inode self-recursion guard)
[ -f "$HOME/Development/<project>/.envrc" ] && [ ! "$PWD/.envrc" -ef "$HOME/Development/<project>/.envrc" ] && source_env "$HOME/Development/<project>/.envrc"

export PROJECT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
export CACHE_ROOT="${XDG_CACHE_HOME:-$HOME/.cache}/dev-workspaces/$(basename "$PROJECT_ROOT")"
mkdir -p "$CACHE_ROOT"

# C / C++ Ccache normalization across Strands
if command -v ccache >/dev/null 2>&1; then
    export CCACHE_BASEDIR="$(dirname "$PROJECT_ROOT")"
    export CCACHE_NOHASHDIR=1
fi

# Rust Target / Sccache
[ -f "$PROJECT_ROOT/Cargo.toml" ] && export CARGO_TARGET_DIR="$CACHE_ROOT/cargo-target"

# Python uv clone mode
export UV_LINK_MODE="clone"

# Nim Nimcache
export NIMCACHE="$CACHE_ROOT/nimcache"
```

#### Step 6: Verify Strand Manifest in Redis
```bash
vine status
```
Strand lifecycle state and metadata are automatically provisioned and managed directly in Redis.

---

### 4. Turn-End & Weaving Protocol (The Three-Key Rule)

Never declare a task complete or attempt to weave without passing all three keys:

#### Key 1: In-Memory Conflict Gate
```bash
BASE_BRANCH="${BASE_BRANCH:-main}"
git merge-tree --write-tree "$BASE_BRANCH" HEAD
```
- **Exit 0**: Clean mechanical merge.
- **Exit 1**: Conflicts detected. Resolve conflicts *inside the Strand* before touching canonical trunk.

#### Key 2: Live Compiler, Test Suite & Changelog Gate (Zero Green Mirage)
Execute the project's actual build and test suite inside the Strand:
```bash
# Inferred from project or configured in vine.toml:
vine gate
# Or with explicit custom test runner using POSIX double-dash:
vine gate -- <custom-test-command>
```
*Never bypass this gate. `git merge-tree` only verifies text mergeability, not compilation or semantic correctness.*
* **Changelog Validation**: If a changelog file exists in the repository, `vine gate` verifies that it is modified under the `## [Unreleased]` section. Update it via `vine changelog "Description of changes"` or use `vine changelog --ensure-unreleased` to scaffold the section. For non-user-facing or test-only tasks, pass `--allow-no-changelog`.
* **Contract Skeleton Mode (`--skeleton`)**: For pre-plan contract skeleton strands (`strand/task-<slug>-skeleton` on `--parent epic/<slug>`), pass `--skeleton` to `vine gate` or `vine submit`. Exempts interface skeletons from Two-Point Diff checks and enforces **Two-Phase Red-Before-Green**: Phase 1 build/compile (`--build-command` or `[contracts].build_command`) must exit `0`, and Phase 2 test execution must exit non-zero with `UNIMPLEMENTED_CONTRACT` present and zero passing (`[OK]`/`PASSED`) or skipped (`SKIPPED`) cases (`ExitGateRedMirage = 12` otherwise). Passing `--skeleton` automatically records SHA-256 seals of `--seal` / `[contracts].sealed_paths` and added contract/test files in Redis for the parent epic.
* **Disjoint Path Ownership (`--own`) & Contract Sealing (`--seal`)**: Child strands may declare disjoint write-sets via `--own <pattern>` (or `vine.toml` `[ownership]`) and immutable contract files via `--seal <pattern>` (or `[contracts].sealed_paths`). Sibling write-set overlaps on the same `--parent` are rejected at `vine new`, out-of-scope modifications/renames/symlink escapes fail `vine gate` with `ExitGateOwnershipViolation = 9` (changelogs exempted), sealed-file edits fail with `ExitGateContractTampered = 8`, and upstream parent seal amendments fail with `ExitGateStaleContract = 10` until `vine sync` refreshes `intended_merge_base`. Missing `epic/*` `--parent` branches are auto-created from `primary_branch`.

#### Key 3: Pre-Weave Adversarial Code Audit Pump
Execute the Six-Pillar adversarial code audit under the presumption of guilt (rubric printed automatically by `vine audit inspect`):
1. **Closed-Circuit Two-Point Diff**: Active consumer call-site wired to provider.
2. **Holistic Integration & Zero Silent Mock Fallbacks**: Real state and error handling; zero hollow mocks/stubs; missing dependencies must halt with `BLOCKER: MISSING_DEPENDENCY`.
3. **Literal Fidelity & Reference Parity (Subordinate to Pillar 6)**: Exact, uncompromised fidelity to operator directives and reference specifications (zero "good enough" approximations), EXCEPT that Pillar 6 strictly overrides Literal Fidelity if a task prompt/spec itself prescribed a heuristic hand-wave (`CRIT-HEURISTIC-SPEC`).
4. **Aggressive Replacement Purge**: Obsolete legacy code and fallbacks completely deleted.
5. **Structural Assertion Rigor**: Complete object equality (`assert actual == expected`) and negative controls.
6. **Anti-Heuristic & Non-Arbitrary Decision Logic (Overrides Pillar 3)**: Reject (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`) arbitrary "sufficiency" cutoffs or magic count/score/hop thresholds, word/substring/prefix matching to classify intent or decide control flow where structural/model evaluation belongs, hardcoded canned templates, and static word-blacklist pseudo-gates.
Remediate findings through the **Delta Re-Pump Loop** until 0 defects remain.
* **Mandatory Diff Inspection**: Auditors MUST execute `vine audit inspect [<task_id>]` before approving. `vine audit approve` strictly enforces `inspected_tree_sha == merge_tree_sha`.
* **Strict Ticket Verification**: When an audit ticket is set, `--ticket <hex>` is strictly required on `vine audit approve` and cannot be bypassed with `--force`.
* **Evidence-Bound Approval**: `vine audit approve` strictly requires `--evidence "<text>"` (>= 20 characters citing at least one actual changed file from the diff, e.g. `vine audit approve <task_id> --auditor <name> --ticket <hex> --evidence "Verified <file>:<symbol> and test <test_file>"`). Generic rubber-stamps without specific file citations are rejected (`ExitGateAuditViolation = 6`). The Auditor only ratifies Key 3; the Lead Orchestrator executes `vine weave` (the Auditor is NEVER a merge clerk).

#### Step 3: Weave into Canonical Trunk (or Epic Parent)
Once Key 1, Key 2, and Key 3 pass 100% green:
```bash
cd "$CANONICAL_REPO"
# Fetch branch directly from isolated Strand
git fetch "$STRAND_DIR" <branch>:<branch>
# Fast-forward merge
git merge --ff-only <branch>
```
* **In-Place Epic Weaving & Epic-to-Main Integration Gate**: When weaving a child strand into an `epic/*` `--base` branch that is not checked out in canonical trunk, `vine weave` fast-forwards `refs/heads/epic/*` in-place while leaving canonical trunk untouched on `main` and marks the epic `needs_full_gate`. Weaving `epic/*` into `main`/`master` enforces the **Epic-to-Main Integration Gate** (`ExitGateEpicIntegration = 13`): all child strands on that epic must be `WOVEN`, zero `UNIMPLEMENTED_CONTRACT` markers may remain, scoped `--test-command`/`--allow-no-tests` overrides are ignored, and the full repository test suite must pass in isolation before fast-forwarding trunk.
* **Post-Push CI Verification (Loose Guideline)**: After weaving and pushing (`git push`) when remote CI is running, if your coding harness supports timers/scheduling (e.g. `schedule`), set a periodic timer to check CI status (`gh run list`) — defaulting to every **5 minutes** for a maximum of **12 checks (1 hour total)**, cancelling early once CI completes.

#### Step 4: Prune & Cleanup
```bash
rm -rf "$STRAND_DIR"
command -v rift >/dev/null 2>&1 && rift prune >/dev/null 2>&1 || true
```
<!-- END VINE GUIDE -->

<!-- BEGIN GARDEN GUIDE [v2.9] -->
<!-- DO NOT EDIT DIRECTLY: Managed by `garden guide install` -->

## Garden Multi-Agent Swarm & Ceremony Guide

Garden is **Layer 3** (Methodology, Ceremony Tiers, Empirical Dialectics & Swarm Governance) over **Rhizo** (Layer 1: see `RHIZO GUIDE` for bus, identity, listener discipline, and wakeup invariants) and **Vine** (Layer 2: see `VINE GUIDE` for Rift strands, Three-Key Gate mechanics, and trunk weaving).

### 0. Self-Bootstrapping Prerequisite
```bash
npm install -g @axiomantic/rhizo @axiomantic/vine @axiomantic/garden rift-snapshot
```

### 1. Ceremony Tiers (`light` | `standard` | `epic/trellis`)
Select the lightest tier that preserves correctness and contract safety:
* **`light`** *(1-file fixes, release bumps, doc/config updates)*: Lightweight `frame-problem` (or 1-line doc/cosmetic bypass), single worker in 1 Vine strand (`--no-trellis`), Gate B pre-submit self-prune + Gate C Key 3 audit; skip RFD/RFC pump and epic skeleton.
* **`standard`** *(multi-file features or bugfixes)*: Phase 0 `frame-problem` + `altitude-check` Checkpoint 1, single or duo workers, `garden trellis discover`/`init`, Gate A/B/C, and `prune-changeset`.
* **`epic` / `trellis`** *(architectural shifts, new subsystems, cross-cutting migrations)*: Full Dialectical Pump (RFD/RFC/Audit), Stage 3.5 Contract Skeleton Strand on `epic/<slug>` (`vine submit --skeleton --seal`), parallel child strands with disjoint `--own` globs, Three-Key Gate + `vine weave`.

### 2. Ceremony Phases & On-Demand Skills
Load detailed procedures on demand from the Garden skills (`frame-problem`, `altitude-check`, `prune-changeset`, `choose-personas`, `launch-workers`, `dialectical-pump`, `plan-implementation`, `orchestrate-swarm`):
* **Phase 0 (`frame-problem` + `altitude-check` Checkpoint 1 + Intake Gate)**: Silent multi-source evidence pass against `HEAD`, plain-English `A0, A–D` walkthrough, Q1 `A0` alignment, and Problem Frame Packet lock (bypassed only via `Problem Frame Bypass: doc/cosmetic-only edit; zero runtime, state, or contract impact.`). Run `rhizo who --all --json` first for the Active Swarm Fast-Path on standing `prompts`/`tmux` project or pool workers; on cold starts, use `ask_question` (never dump numbered lists in chat).
* **Phase 1–2 (`choose-personas`, `launch-workers`)**: Calibrate personas using `Session Default` model inheritance (no standalone model-pairing quizzes) and write worker cards/briefs to `/tmp/garden-<project>/`.
* **Phase 3 (`dialectical-pump`)**: Grounded RFD/RFC/Audit citing real tool evidence (zero theatrical dialogue), **Stage 1.5** `garden trellis discover`/`init`, **Gate A** (`CRIT-HEURISTIC-SPEC`, `CRIT-WRONG-ALTITUDE`), and **Stage 3.5** Contract Skeleton Strand on `epic/<slug>` (`vine submit --skeleton --seal`).
* **Phase 4 (`plan-implementation`)**: Coordinate locks, strands, and `--own` globs in `implementation_plan.md`; handle design drift via `addendum_<topic>.md` ratification (no unilateral deviations).
* **Phase 5 (`orchestrate-swarm` + `prune-changeset`)**: Dispatch tasks, enforce Gate B (`## 2.6. Altitude Framing & Changeset Minimalism` + explicit `git add <file>`) and Gate C Key 3 Six-Pillar Audit, weave via `vine weave`, or run two-wave `garden review`.

### 3. Core Garden Invariants
* **Orchestrator Non-Implementation & Project-Scoped Fleet**: The Lead Orchestrator is a conductor, not a coder. On `garden: <prompt>` with active workers or delegation directives, dispatch immediately over Rhizo without stalling; never poach workers assigned to another named project.
* **Capability-Aware Worker Modes & Fresh Subagent Per Task**: Match `subagents` (Antigravity IDE / OpenCode Desktop), `tmux` (`garden launch --tmux` on Codex CLI), or `prompts` (10-backtick cards). In `subagents` mode, NEVER reuse a subagent across different tasks or different Key 3 strand audits—spawn a fresh subagent with a fresh unique Rhizo identity (`rhizo name` + `rhizo open <name>`) per task and per audit, restrict `send_message` strictly to same-task follow-ups, and close finished handles with `rhizo close <name>`. Opaque non-interactive CLI subagents remain restricted to ad-hoc inspections.
* **Three-Checkpoint Quality Gates (Altitude, Minimalism & Anti-Heuristic)**:
  - **Altitude (`altitude-check`)**: Checkpoints 1–3 prevent `CRIT-WRONG-ALTITUDE` (`CRIT-NARROW-BANDAID` vs `CRIT-CONVOLUTED-BLOAT`).
  - **Changeset Minimalism (`prune-changeset`)**: Gate B self-prune, Gate C Key 3, and `garden review` Gate 4 enforce 1–2 base-sibling idiom match (`CRIT-INVENTED-PATTERN`), 4-step hunk necessity honoring the **Audit-Resolution Guard** (`CRIT-UNNECESSARY-HUNK`), zero extra locks/hot-path logs (`CRIT-SIDE-EFFECT-BLOAT`), suite folding with structural equality (`CRIT-TEST-BLOAT`), and ceremony-tag scrubbing + explicit `git add <file>` (`CRIT-HYGIENE-DRIFT`).
  - **Anti-Heuristic Pillar 6**: Reject arbitrary thresholds, word/substring routing where structural checks belong, canned templates, and blacklists (`CRIT-HEURISTIC-SPEC` / `CRIT-HEURISTIC-HANDWAVE`), overriding Literal Fidelity when a spec itself prescribes a heuristic.
* **Auditor Merge-Clerk Decoupling**: `@auditor` runs `vine audit inspect` and approves/rejects Key 3 (`--evidence`, never `--force`); Lead Orchestrator runs `vine weave`, `ROADMAP.md` syncs, and release chores (`garden release`, `garden doctor`).
* **Contract-First Trellis & `ROADMAP.md` Decoupling**: Contract-First Trellis is default (`--no-trellis` only for trivial/light edits). `garden plant` writes `.garden/seeds/*.toml` without auto-mutating `ROADMAP.md`; run `garden roadmap --write` / `--sync` explicitly.
* **Operator Status Update & `Logs:` Format**: Lead turn-yield updates with ``**<Plain-English Step — Status>** · `<task_id>` ``, clickable `[@agent](conversation://<uuid>)` and `[file:line](file:///...)` links, 1-line bullets for 2+ items, and a single `Logs:` footer linking only observed files.
* **Post-Compaction Ceremony Restoration**: Preserve `SWARM_RUNTIME_STATE` across compaction and instruct the resurrected agent to immediately re-read `garden`, `frame-problem`, `altitude-check`, `orchestrate-swarm`, `prune-changeset`, `rhizo`, and `vine`.
<!-- END GARDEN GUIDE -->

---

## 4. Garden Ceremony Pipeline & Orchestration Architecture

Garden orchestrates heterogeneous coding agent teams across terminals, editors, and hosts using Rhizo as the transport bus and Vine as the workspace virtualization layer.

```mermaid
flowchart TD
    subgraph Ceremony["Garden Swarm Ceremony Pipeline"]
        Phase0["Phase 0: frame-problem & Intake Gate (altitude-check Ckpt 1)"]
        Phase1["Phase 1: choose-personas (Ratify garden-swarm.json)"]
        Phase2["Phase 2: launch-workers (10-Backtick Raw Markdown Cards)"]
        Phase3["Phase 3: dialectical-pump (Research ➔ Design + Gate A ➔ Audit)"]
        Phase4["Phase 4: plan-implementation (Locks & Strands)"]
        Phase5["Phase 5: orchestrate-swarm (Gate B/C altitude-check & prune-changeset, Weave)"]
    end

    subgraph Infrastructure["Coordination Infrastructure"]
        Rhizo["Rhizo (Redis Transport, Fencing Mutexes, Work Queues)"]
        Vine["Vine (Rift CoW Strands, Three-Key Gate, Fast-Forward Weave)"]
    end

    Phase0 --> Phase1 --> Phase2 --> Phase3 --> Phase4 --> Phase5
    Phase2 -.-> Rhizo
    Phase3 -.-> Rhizo
    Phase4 -.-> Rhizo & Vine
    Phase5 -.-> Rhizo & Vine
```

---

## 5. Garden Machine Constitution & Core Invariants

All agents operating within the Garden ceremony engine MUST adhere to these strict invariants:

<INVARIANT>
Zero Theatrical Dialogue:
Every statement, critique, or assertion made by an agent during the Dialectical Pump MUST be grounded in empirical evidence obtained via tool calls (file citations, AST analysis, test suite runs, compiler output). Unsubstantiated conversational affirmations are strictly prohibited.
</INVARIANT>

<INVARIANT>
Capability-Aware Worker Execution & Subagent Policy:
First check 'rhizo who --all --json' and attach to active standing project or unassigned pool workers ('prompts' / 'tmux') when available. On cold starts, execution mode matches harness visibility and direct chat interactivity:
- 'subagents' (Default on Antigravity IDE & OpenCode Desktop): Task-scoped drillable child sessions with clickable 'conversation://<id>' / session-tree links, following the full worker procedure (fresh Rhizo name, 'rhizo open <name>', explicit '--agent <name>', 1:1 isolated Vine strand, 'vine submit', and independent Key 3 audit by a separate fresh auditor).
- Fresh Subagent Per Task Invariant (Zero Cross-Task Reuse — Context Hygiene): In 'subagents' mode, NEVER reuse a subagent across different tasks or across different Key 3 strand audits. Always spawn a FRESH subagent ('invoke_subagent') with a fresh 'rhizo name' per task and per Key 3 audit to keep context windows small and unpolluted; restrict 'send_message' strictly to same-task follow-ups (e.g., mid-task clarification or Key 3 Delta Re-Pump on that exact rejected strand), and deregister completed subagents via 'rhizo close <name>'. Active-fleet reuse from 'rhizo who --all --json' applies only to standing top-level / 'tmux' sessions, not completed task subagents.
- 'tmux' (Default on Codex CLI in tmux; opt-in for OpenCode CLI / Claude Code CLI): Automated 'tmux' windows/panes wired to 'rhizo listen' and prompt cards via 'garden launch --tmux'.
- 'prompts' (Default on Codex Desktop & non-tmux CLI): Independent interactive windows bootstrapped via 10-backtick prompt cards in '/tmp/garden-<project>/'.
Opaque, non-interactive CLI subagents (such as headless 'Task' jobs that cannot be drilled into or chatted with) remain strictly prohibited as cluster swarm workers.
</INVARIANT>

<INVARIANT>
Session Default Models:
Swarm workers operate in sovereign interactive sessions and inherit whatever foundation model is active in that harness session. Standalone model pairing questionnaires are strictly prohibited. Prompt cards specify 'Model: Session Default (active in window/tab)'.
</INVARIANT>

<INVARIANT>
Orchestrator Non-Implementation Invariant:
When acting as an Orchestrator (or in any session with active cluster workers), you are a CONDUCTOR, NOT A CODER. When the operator presents a task, feature request, bugfix, or asks to work on something, the orchestrator MUST NEVER directly write code or edit files. It MUST STOP and prompt the operator to choose routing (Enqueue to cluster queue, Dispatch to worker, or Execute inline).
</INVARIANT>

<INVARIANT>
Worker Autonomous Execution Invariant:
When 'rhizo listen' unblocks and exits, a task has been delivered! Swarm workers operate as sovereign, autonomous implementers, not passive chatbots. Workers MUST NOT wait for an operator prompt or ask "Shall I start?". They MUST immediately transition to active execution: claim the task, enter the isolated Vine strand, perform the work, submit the strand for independent audit ('vine submit'), report results, and re-arm the single-shot listener. Remember: THE WORKER IS NOT THE AUDITOR; an independent adversarial auditor must review and ratify Key 3 ('vine audit approve').
</INVARIANT>

<INVARIANT>
Emergent Design Addendum Protocol:
Workers discovering architectural discrepancies are strictly forbidden from unilaterally altering 'docs/design.md' or deviating silently from the plan. They MUST author 'docs/addenda/addendum_<topic>.md', dispatch it to the Lead Orchestrator for ratification, update 'docs/design.md', and refresh 'implementation_plan.md'.
</INVARIANT>

---

## 6. Dynamic Documentation Sync & Verification

To verify that all ceremony definitions, manifest schemas, and prompt templates remain synchronized with code:

```bash
# Verify test suite & ceremony logic
nimble test
```

---

## 7. Documentation Directory & Reading Paths

Agents and human engineers operating in this repository must consult the dedicated documentation modules:

| Document | Path | Description |
| :--- | :--- | :--- |
| **Ceremony Lifecycle** | [`docs/ceremony_lifecycle.md`](docs/ceremony_lifecycle.md) | The 6 sequential ceremony phases, quality gates, and sovereign session bootstrapping. |
| **Swarm Manifest Schema** | [`docs/swarm_manifest_schema.md`](docs/swarm_manifest_schema.md) | JSON/TOML specification for `garden-swarm.json` and `garden.toml`. |
| **Dialectical Pump Protocol** | [`docs/dialectical_pump_protocol.md`](docs/dialectical_pump_protocol.md) | Grounded multi-perspective debate, Stage 1-3 deliverables, and the Addendum Protocol. |
| **CLI Reference Manual** | [`docs/cli_reference.md`](docs/cli_reference.md) | Complete catalog of Garden commands (`init`, `prompts`, `launch`, `status`, `teardown`). |
| **Configuration Architecture** | [`docs/configuration.md`](docs/configuration.md) | Project-level configuration, strand options, and test runner configurations. |






























































