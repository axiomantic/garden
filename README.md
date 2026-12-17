<div align="center">

<img src="https://raw.githubusercontent.com/axiomantic/garden/main/plugin/assets/logo.svg" alt="Garden logo" width="96" height="96" />

# Garden

**Multi-Agent Swarm Orchestration, Empirical Dialectics & Ceremonies on top of Rhizo & Vine**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Rhizo](https://img.shields.io/badge/Rhizo-0.2.14%2B-red.svg)](https://github.com/axiomantic/rhizo)
[![Vine](https://img.shields.io/badge/Vine-0.2.4%2B-purple.svg)](https://github.com/axiomantic/vine)
[![Swarm](https://img.shields.io/badge/Swarm-Prompt--Bootstrapped-brightgreen.svg)](README.md)
[![Platform](https://img.shields.io/badge/Platform-macOS%20%7C%20Linux-blue.svg)](README.md)

*Where `rhizo` provides inter-agent transport and `vine` provides workspace virtualization, `garden` provides the institutional intellect, empirical deliberation, and synchronized swarm execution.*

</div>

---

## What is Garden?

**Garden** is an agentic engineering framework and skill library for orchestrating heterogeneous teams of AI coding assistants (Claude Code, OpenCode, Antigravity, Cursor, Codex).

> [!NOTE]
> ### Quick Note: Using Garden as your High-Level Swarm Wrapper
> **Garden is the sovereign high-level multi-agent wrapper for all your engineering projects.**  
> After installing `@axiomantic/garden`, `@axiomantic/rhizo`, and `@axiomantic/vine`, you don't need complex shell scripts, background daemon managers, or brittle terminal multiplexers. Whenever you start a session in your favorite coding harness (Antigravity, Claude Code, OpenCode, Cursor), simply tell the assistant:
> ```text
> "garden: I want to build [feature/system/project]"
> ```
> The session automatically acts as the **Lead Orchestrator**. It auto-detects your coding harness and conducts a single-question intake interview to calibrate your desired team shape and session-default models. It then configures your project (`garden.toml` & `garden-swarm.json`) and writes prompt cards to files for you to manually assign to new or existing chat sessions. Garden coordinates the entire swarm over Rhizo (local Redis message bus) and Vine (isolated Rift copy-on-write workspaces)!

Instead of treating AI agents as isolated single-turn chatbots, Garden provisions **prompt-bootstrapped worker swarms** across your favorite AI coding harnesses (Claude Code, OpenCode, Antigravity, Pi, Cursor), balances specialized personas with designated foundation models, drives **empirically grounded dialectical deliberation**, schedules distributed fencing mutexes, and integrates code through isolated Rift copy-on-write strands verified by Vine's Three-Key Gate.

```mermaid
flowchart TD
    subgraph Layer3["Layer 3: Garden (Methodology, Ceremonies & Swarms)"]
        direction TB
        GardenSkill["garden (Master Entrypoint)"]
        P0["frame-problem (Phase 0 Premise Audit & Alignment)"]
        P1["choose-personas (Team & Models)"]
        P2["launch-workers (Prompt-Based Session Bootstrapping)"]
        P3["dialectical-pump (Research ➔ Design ➔ Audit + Gate A altitude-check)"]
        P4["plan-implementation (Locks & Strands)"]
        P5["orchestrate-swarm (Dispatch, Gate B/C altitude-check, prune-changeset & Weave)"]
        GardenSkill --> P0 --> P1 --> P2 --> P3 --> P4 --> P5
    end

    subgraph Layer2["Layer 2: Vine (Workstream Integrator)"]
        Strands["Rift Strands (Zero-cost copy-on-write workspaces)"]
        TwoKey["Three-Key Gate (Mechanical + Semantic + Independent Audit)"]
        Weave["Trunk Weaving (Fast-forward verified branches)"]
    end

    subgraph Layer1["Layer 1: Rhizo (Inter-Agent Transport)"]
        Bus["Redis Message Bus (O2O, Multicast, RPC)"]
        Locks["Distributed Mutexes & Monotonic Fencing Tokens"]
        Queues["Worker Queues with Leases & Dead-Letter Escalation"]
    end

    Layer3 --> Layer2
    Layer3 --> Layer1
    Layer2 -.-> Layer1
```

---

## The 8 Core Skills (+ Master Entrypoint)

Garden is organized into a clean, batteries-included catalog of self-explanatory skills:

| Skill | Role | Description |
| :--- | :--- | :--- |
| **[`garden`](skills/garden/SKILL.md)** | **Master Entrypoint** | The sovereign ceremony director. Guides orchestrator and operator step-by-step across all phases from initial task to woven code. |
| **[`frame-problem`](skills/frame-problem/SKILL.md)** | **Phase 0 Premise Audit** | Silent multi-source codebase/git/seed evidence pass, `A0, A–D` plain-English walkthrough, Q1 `A0` alignment, and Problem Frame Packet lock before planning or swarming. |
| **[`altitude-check`](skills/altitude-check/SKILL.md)** | **3-Checkpoint Framing Gate** | Macro-invariant vs. micro-mechanism equilibrium gate enforcing Checkpoints 1–3 across Phase 0, Gate A, Gate B, and Gate C (`CRIT-NARROW-BANDAID` / `CRIT-CONVOLUTED-BLOAT`). |
| **[`prune-changeset`](skills/prune-changeset/SKILL.md)** | **Changeset Minimalism Gate** | Post-seam sibling idiom conformity, 4-step hunk necessity (with Audit-Resolution Guard), side-effect trimming, test-suite folding, and explicit staging gate across Gate B, Gate C, and `garden review` (`CRIT-INVENTED-PATTERN`, `CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`, `CRIT-TEST-BLOAT`, `CRIT-HYGIENE-DRIFT`). |
| **[`choose-personas`](skills/choose-personas/SKILL.md)** | **Team Calibration** | Formulates a balanced triad of specialized personas (e.g. Architect, Auditor, DevEx Lead) with explicitly recommended **coding harnesses** and **model tiers**, confirmed interactively with the operator. |
| **[`launch-workers`](skills/launch-workers/SKILL.md)** | **Session Bootstrapping** | Generates self-contained, 10-backtick raw markdown prompt cards for pasting into separate terminal sessions (Claude Code, OpenCode, Antigravity, Pi). Configures environment variables, registers identities via `rhizo open`, and arms single-shot listeners. |
| **[`dialectical-pump`](skills/dialectical-pump/SKILL.md)** | **Empirical Deliberation** | Drives multi-perspective thesis/antithesis/synthesis debates. Strictly prohibits theatrical roleplay: every turn requires tool execution (reading files, running tests, checking ASTs). Produces `understanding.md`, `design.md`, and `audit_report.md`. |
| **[`plan-implementation`](skills/plan-implementation/SKILL.md)** | **Master Scheduling** | Authors `implementation_plan.md` defining task assignment matrices, `rhizo` distributed fencing locks, `vine` strand workflows, dynamic markdown checkboxes, harness To-Do integration, and emergent design addenda. |
| **[`orchestrate-swarm`](skills/orchestrate-swarm/SKILL.md)** | **Main-Chat Governor** | Governs execution from the primary chat session: dispatches tasks over Redis, tracks heartbeats, ratifies emergent design addenda, verifies Three-Key gate passes, and triggers `vine weave`. |

---

## Documentation for Humans & AI Agents

Garden provides comprehensive ceremony, manifest, and protocol specifications:

### Ceremonies & Methodology
* **[Ceremony Lifecycle Specification](docs/ceremony_lifecycle.md)**: The 6 sequential ceremony phases, quality gates, and sovereign session bootstrapping.
* **[Swarm Manifest Schema](docs/swarm_manifest_schema.md)**: JSON/TOML specification for `garden-swarm.json` and `garden.toml`.
* **[Dialectical Pump Protocol](docs/dialectical_pump_protocol.md)**: Grounded multi-perspective debate, Stage 1-3 deliverables, and the Emergent Design Addendum Protocol.
* **[CLI Reference Manual](docs/cli_reference.md)**: Complete catalog of Garden commands (`init`, `prompts`, `launch`, `status`, `teardown`).
* **[Configuration Architecture](docs/configuration.md)**: Project-level configuration, strand options, and test runner configurations.
* **[Agent Constitution & Invariants (AGENTS.md)](AGENTS.md)**: Coordination invariants, sovereign session rules, and listener discipline.

---


## Installation

### 1. For AI Coding Assistants (Recommended)

Install the skills globally (`-g`) across all your coding assistants (Claude Code, Antigravity, Cursor, Codex, OpenCode, etc.):

```bash
# Recommended: Install the complete multi-agent triad globally
npx skills add -g axiomantic/rhizo
npx skills add -g axiomantic/vine
npx skills add -g axiomantic/garden
```

*(Each skill automatically self-bootstraps its native CLI binary if it is not already installed on your system).*

To install only Garden (includes the 9 Garden skills):
```bash
npx skills add -g axiomantic/garden
```

### 2. Standalone CLI Installation

Install the compiled CLI tools directly onto your `$PATH`:

```bash
# Recommended: Install Garden (automatically carries rhizo, vine, and rift bin riders):
npm install -g @axiomantic/garden

# Or install individual components explicitly if desired:
npm install -g @axiomantic/rhizo @axiomantic/vine @axiomantic/garden rift-snapshot
```

> [!TIP]
> **All-In-One Toolchain**: `@axiomantic/garden` carries first-class bin riders for `garden`, `rhizo`, `vine`, and `rift`. Installing `@axiomantic/garden` makes all four commands immediately accessible in your `$PATH`.
>
> In restricted or containerized environments where global installation is unavailable, you can run any command directly without installing:
> ```bash
> npx -y @axiomantic/garden <command>
> ```

### 3. Repository Coordination Guide

Install the Garden multi-agent swarm coordination protocol directly into any project's `AGENTS.md`:
```bash
garden guide install
```

### 4. Antigravity Plugin

Install the Garden Antigravity plugin directly from GitHub:
```bash
agy plugin install https://github.com/axiomantic/garden/tree/main/plugin
```

### 5. Streamable HTTP MCP Server (Open WebUI / Docker)

Garden also ships a standalone `garden-mcp` binary exposing 16 model-visible Rhizo, Garden (including `garden_launch` and `garden_teardown` for ephemeral detached tmux workers), and read-only Vine tools over MCP Streamable HTTP (`2025-03-26`) or `stdio` (default):

```bash
# Run locally or in Docker without installing globally
npx -y -p @axiomantic/garden garden-mcp --http --host 0.0.0.0 --port 3100
```

Set `GARDEN_MCP_AUTH_TOKEN` (or `MCP_AUTH_TOKEN` / `--auth-token`) to require `Authorization: Bearer <token>` on `/mcp`, while `/healthz` remains open for container health checks. Pass `RHIZO_REDIS_URL` (or `REDIS_URL`) and `GARDEN_PROJECT_DIR` to point the server at your Redis bus and project checkout, and optionally set `GARDEN_PI_PROVIDER`, `GARDEN_PI_MODEL`, and `GARDEN_PI_SKILL_DIR` as defaults for `pi` workers launched via `garden launch --harness pi --tmux` or `garden_launch`.

> [!NOTE]
> **Platform Support**: Garden is CI-tested on **macOS** and **Linux**. Windows is untested / best-effort.

---

## System Prerequisites

1. **`rhizo`** (Coordination Engine):
   ```bash
   npm install -g @axiomantic/rhizo
   ```
2. **`vine`** (Workspace Virtualization Engine):
   ```bash
   npm install -g @axiomantic/vine rift-snapshot
   ```
3. **Redis or Valkey** (local or remote):
   ```bash
   brew install redis && brew services start redis
   ```

---

## 30-Second Quickstart

### 1. Launch Garden on Any Task
In your primary AI coding assistant (Antigravity, Claude Code, OpenCode):

```text
User: "garden: Implement high-throughput batch claim leases with Redis pipeline support"
```

### 2. Phase 0 Premise Audit (`frame-problem`) & Project Intake Calibration

Before swarming or planning non-trivial work, Garden runs **[`frame-problem`](skills/frame-problem/SKILL.md)** (and [`altitude-check`](skills/altitude-check/SKILL.md) Checkpoint 1) to verify premises against `HEAD`, present the plain-English `A0, A–D` walkthrough, confirm `A0` disposition one question at a time, and lock a Problem Frame Packet (bypassed only for pure doc/cosmetic 1-line edits).

Garden also utilizes the **Active Swarm Fast-Path (First-Look Invariant)**:
- **Existing Cluster Online**: Before asking intake questions, Garden runs `rhizo who --all --json`. If active, healthy standing top-level/`tmux` workers already exist on the cluster (`prompts` / `tmux` mode), Garden skips setup questions and prompt cards, automatically attaching to the active standing workers to proceed straight to task planning or execution! (In `subagents` mode, completed task subagents are NEVER recycled across tasks — Garden always spawns a fresh subagent per task and per Key 3 audit.)
- **Cold Start (Zero Active Workers)**: If no workers are online, the Orchestrator auto-detects the active coding harness (`ANTIGRAVITY_APP_DIR`, `CLAUDE_CODE`, `OPENCODE_SESSION_ID`, `CODEX_SESSION_ID`, `PI_SESSION_ID`) and conducts a **single-question intake interview**:
  1. **Execution Mode & Swarm Shape in <Detected Harness>**: Multi-Agent Swarm (Balanced Triad or Focused Duo in the detected harness) vs Single-Agent Inline.

> [!IMPORTANT]
> **Capability-Aware Execution Modes & Model Inheritance**:
> - **Adaptive Worker Modes (`execution_mode = "auto"`)**: First checks `rhizo who --all --json` to attach to existing standing project/pool workers (`prompts` / `tmux` mode). On cold starts (or per task in `subagents` mode), Antigravity IDE and OpenCode Desktop default to **fresh task-scoped drillable subagents** (`subagents`, with clickable `conversation://<id>` / session-tree chat drill-down); Codex CLI defaults to automated **`tmux` panes** (`garden launch --tmux`); and Codex Desktop / non-`tmux` CLI defaults to **10-backtick Prompt Cards** (`prompts`). **Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene)**: never reuse a subagent across different tasks or Key 3 audits; restrict `send_message` strictly to same-task follow-ups (e.g., Delta Re-Pump on that exact rejected strand), and close finished handles via `rhizo close <name>`. Opaque, non-interactive CLI subagents remain prohibited as swarm workers.
> - **Session-Native Model Inheritance**: Swarm workers inherit whatever foundation model is active in that harness window (`Session Default (active in window/tab)`). Disconnected model pairing quizzes are eliminated.

### 3. Capability-Aware Swarm Bootstrapping (`launch-workers`)
Garden runs `garden prompts` (or `garden launch --tmux` / `garden prompts --subagent --task <id> --json`) to write prompt cards (`/tmp/garden-<project>/<worker>.md`) and subagent briefs (`/tmp/garden-<project>/subagent-<worker>.md`) directly to temporary files rather than flooding the chat window with thousands of lines of raw text:
- **In `subagents` mode (Antigravity IDE & OpenCode Desktop default)**: The orchestrator spawns a **fresh** task-scoped drillable subagent per task and per Key 3 audit (`invoke_subagent` with a fresh `rhizo name` — zero cross-task reuse; `send_message` only for same-task follow-ups / Delta Re-Pump; `rhizo close <name>` on completion) and prints clickable session links (`conversation://<id>`) directly in chat.
- **In `tmux` mode (Codex CLI default / CLI `--tmux`)**: `garden launch --tmux` opens one `tmux` window per worker pointing at `/tmp/garden-<project>/<worker>.md`.
- **In `prompts` mode (Codex Desktop & non-`tmux` CLI default)**: The Orchestrator displays concise session assignments with clickable file links:
  1. Open **Tab 1 / Window 1**: Reference Prompt 1 (`/tmp/garden-<project>/<worker-1>.md`)
  2. Open **Tab 2 / Window 2**: Reference Prompt 2 (`/tmp/garden-<project>/<worker-2>.md`)
  3. Open **Tab 3 / Window 3**: Reference Prompt 3 (`/tmp/garden-<project>/<worker-3>.md`)
- Each worker registers on the Redis bus (`rhizo open`), claims its task (`rhizo task claim`), isolates work 1:1 in a Vine strand (`vine new`), submits for independent Key 3 audit (`vine submit`), and (in CLI harnesses) arms its single-shot listener (`rhizo listen`).
- The Orchestrator confirms all workers are live via `rhizo who --json` before dispatching tasks!

### 4. The Dialectical Pump (`dialectical-pump`)
The personas deliberate across three empirical stages:
1. **Research**: Workers read code and run tests $\to$ synthesize `understanding.md` $\to$ verify against automated **Fact-Check Gate**.
2. **Architecture**: Triad debates trade-offs $\to$ produces ratified `design.md`.
3. **Audit**: Auditor generates `audit_report.md` $\to$ triad resolves every finding before coding begins.

### 5. Ceremonial Planning (`plan-implementation`)
Garden authors `implementation_plan.md`:
- Schedules distributed fencing locks (`rhizo lock file:<path> --fencing`).
- Assigns tasks and provisions isolated Rift strands (`vine new <task_id>`).
- Sets up dynamic progress checkboxes and harness To-Do tracking.

### 6. Live Orchestration & Trunk Weaving (`orchestrate-swarm`)
The main chat orchestrator dispatches work over Redis. Workers code in isolated strands (where Vine tracks identity in `.git/config` and state in Redis with zero on-disk manifests), run [`prune-changeset`](skills/prune-changeset/SKILL.md) pre-submit self-prune (`Gate B`: 1–2 base siblings, 4-step hunk necessity with Audit-Resolution Guard, test-suite folding, explicit `git add <file>`, and `## 2.6. Altitude Framing & Changeset Minimalism` disclosure), run unit tests, and verify Keys 1 & 2 via `vine submit` (which generates a cryptographic delivery ticket). An independent adversarial auditor reviews and ratifies Key 3 (`Gate C`, including Pillar 6, `altitude-check`, and `prune-changeset`, via `vine audit approve <task_id> --auditor <name> --ticket <hex> --evidence "<files, call-sites, negative controls>" --listen`). When ratified, the Lead Orchestrator runs `vine weave` to fast-forward verified code into `main` with zero merge conflicts, automatically calling `rhizo task complete` and promoting downstream DAG child tasks! Standalone diffs and audits can also run two-wave review (`garden review`) enforcing `prune-changeset` in Wave 1 lenses and Wave 2 `Gate 4`.

---

## CLI Reference

| Command | Arguments | Description |
| :--- | :--- | :--- |
| `garden plant` | `"<description>" [--season <name>] [--sunlight <level>] [--tags <csv>] [--list] [--json]` | Sow a roadmap seed to `.garden/seeds/<id>.toml` or list sown seeds. |
| `garden germinate` | `<dispatch|prompt|inline|status> <seed_id>` | Deterministically germinate a seed via Rhizo work queues, prompt cards, inline pump, or status query. |
| `garden prompts` | `[--worker <name>] [--inline] [--write [file]] [--json] [--project-dir <dir>] [--swarm-file <file>]` | Generate bootstrap prompt cards (written to /tmp/garden-<project>/ by default; pass --inline for stdout). |
| `garden launch` | `[--worker <name>] [--inline] [--write [file]] [--json] [--project-dir <dir>] [--swarm-file <file>]` | Bootstrap swarm worker sessions (writes prompt cards to /tmp/garden-<project>/). |
| `garden status` | `[--handoff] [--project-dir <dir>] [--json]` | Telemetry query across active Rhizo agents, listener status, Vine strands, or copy-pasteable `--handoff` brief. |
| `garden doctor` | `[--fix] [--dir <path>] [--json]` | Read-only health checks across Redis, triad binaries, `AGENTS.md` guides, strands, and Rhizo handles (`--fix` for safe repairs). |
| `garden release` | `<version> [--check] [--allow-dirty] [--dir <path>] [--json]` | Discover version files dynamically, check parity, and atomically bump versions + promote `CHANGELOG.md`. |
| `garden init` | `[<target_dir>] [--force]` | Initialize `garden.toml`, docs scaffold, and install guide in `AGENTS.md`. |
| `garden teardown`| `[--swarm-file <file>]` | Gracefully close registered swarm agents on the Redis bus. |
| `garden guide` | `<install|check|uninstall> [path]` | Install or manage Garden Multi-Agent Swarm Guide in `AGENTS.md`. |

---

## Configuration & Swarm Manifest Reference

> [!TIP]
> For the complete specification of `garden.toml`, `garden-swarm.json` schemas, and environment variables, see the [Garden Configuration & Swarm Manifest Reference](docs/configuration.md).

### Environment Variables

| Variable | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `GARDEN_SWARM_FILE` | Path | `garden-swarm.json` | Explicit path to swarm manifest JSON file. |
| `GARDEN_CONFIG` | Path | `garden.toml` | Explicit path to project `garden.toml`. |
| `GARDEN_PROJECT_DIR`| Path | *Auto-detected* | Target repository root directory. |

### Example `garden-swarm.json`

```json
{
  "project": "myproject",
  "target_repo": "/Users/developer/Development/myproject",
  "orchestrator": "orchestrator",
  "workers": [
    {
      "name": "architect",
      "persona": "Bramblestitch (Systems Architect)",
      "role": "Systems Architect & Formal Invariant Specifier",
      "harness": "Claude Code",
      "model": "claude-3-5-sonnet",
      "tags": ["design", "spec"],
      "opposing_priority": "Formal mathematical correctness and zero architectural drift."
    },
    {
      "name": "auditor",
      "persona": "Prickle-Thistle (Adversarial Quality Auditor)",
      "role": "Adversarial Code Reviewer & Security Auditor",
      "harness": "OpenCode",
      "model": "gemini-3.8-flash",
      "tags": ["audit", "testing"],
      "opposing_priority": "Aggressive edge-case fault injection and invariant verification."
    },
    {
      "name": "implementer",
      "persona": "Moss-Weaver (Lead Implementation Engineer)",
      "role": "Polyglot Systems & Performance Engineer",
      "harness": "Antigravity",
      "model": "claude-3-5-sonnet",
      "tags": ["implementation", "perf"],
      "opposing_priority": "Rapid implementation velocity and minimal dependency footprint."
    }
  ]
}
```

---

## Core Invariants

1. **The Lead Orchestrator Invariant**:
   The main chat session coordinates, reviews, and integrates. Intensive multi-file edits are executed by the worker fleet in isolated strands.
2. **Empirical Grounding Protocol (Zero Theatrical Dialogue)**:
   Dialectical deliberations must cite hard evidence from real tool calls (line citations, test outputs, compiler errors). Theatrical roleplay is strictly banned.
3. **Three-Key Gate Verification & Auditor Decoupling**:
   No code is merged into the trunk without passing Key 1 (in-memory `git merge-tree` mechanical check), Key 2 (live semantic compiler and test suite run), and Key 3 (independent adversarial audit ratification via `vine audit approve <task_id> --auditor <name> --ticket <hex> --evidence "..." --listen`). Workers submit strands with `vine submit` (which generates a delivery ticket) and CANNOT audit their own work. The Adversarial Auditor ONLY inspects and ratifies Key 3; the Lead Orchestrator executes `vine weave`, which automatically invokes `rhizo task complete` and unblocks downstream DAG child tasks.
4. **Zero Dirty Commits**:
   All agent identity files, session state, and temporary lockfiles are strictly ignored in `.gitignore`.

---

## License

MIT © Axiomantic / Garden Contributors
