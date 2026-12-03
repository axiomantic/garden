# Garden CLI Reference Manual

> **Complete Command-Line Interface Specification**  
> *A comprehensive reference for all commands, subcommands, flags, and options supported by the Garden CLI.*

---

## 1. Global Options

All `garden` commands accept the following global flags:

| Flag | Default | Description |
| :--- | :--- | :--- |
| `-c, --config <path>` | `garden.toml` | Path to project configuration file. |
| `--manifest <path>` | `garden-swarm.json` | Path to swarm manifest file. |
| `--json` | `false` | Emits output in machine-parseable JSON format. |
| `-v, --verbose` | `false` | Emits detailed diagnostic logs to stderr. |

---

## 2. Command Catalog

### `garden plant`
Sows a new roadmap seed or lists active seeds in `.garden/seeds/`.
```bash
garden plant "<description>" [--season <name>] [--sunlight <low|medium|high|blazing>] [--tags <csv>] [--json] [--list]
```
- Creates `.garden/seeds/<id>.toml` with metadata: description, season, sunlight priority, and domain tags.
- `--list`: Formats and displays all currently sown seeds and their dynamic lifecycle status.
- `--json`: Outputs structured JSON for automated pipelines and AI tools.

### `garden germinate`
Deterministically transitions a sown seed into active execution via dedicated subcommands:
```bash
garden germinate <dispatch|prompt|inline|status> <seed_id>
```
- `garden germinate dispatch <seed_id>`: Enqueues the seed directly to Rhizo cluster work queues (`queue:<project>:tasks`) for autonomous workers.
- `garden germinate prompt <seed_id>`: Generates copy-pasteable 10-backtick raw markdown prompt cards to bootstrap dedicated worker sessions for this seed.
- `garden germinate inline <seed_id>`: Launches the 3-stage dialectical pump directly in the active chat session.
- `garden germinate status <seed_id>`: Queries dynamic lifecycle progress (`SOWN` -> `DISPATCHED` -> `GERMINATED` -> `WOVEN`).

### `garden init`
Initializes a repository for Garden swarm coordination.
```bash
garden init [--harness <harness>] [--shape <shape>]
```
- Scaffolds canonical `garden.toml` and baseline `garden-swarm.json`.
- Installs the coordination guide blocks (`RHIZO GUIDE`, `VINE GUIDE`, `GARDEN GUIDE`) into `AGENTS.md`.
- Ensures `.gitignore_global` ignores ephemeral coordination metadata.

### `garden prompts`
Generates bootstrap prompt cards for worker fleet sessions.
```bash
garden prompts [--worker <name>] [--inline] [--write <file>] [--json]
```
- Reads `garden-swarm.json`.
- By default, writes each prompt card to `/tmp/garden-<project>/<worker-name>.md` and a combined roster to `/tmp/garden-<project>/all-workers.md` to prevent flooding chat with raw text.
- Emits clean prompt file paths for direct referencing in new sessions.
- Pass `--inline` to output raw 10-backtick markdown blocks directly to stdout.
- Configures agent identity (`rhizo open <name>`), single-shot listener discipline (`rhizo listen <name>`), and isolated Vine strand directories.

### `garden launch`
Validates cluster health and initiates Lead Orchestrator supervision.
```bash
garden launch
```
- Inspects Redis connectivity and agent registry (`rhizo who --json`).
- Verifies that 100% of defined swarm workers are online and listening.
- Registers orchestrator presence on Rhizo bus.

### `garden review`
Orchestrates a deterministic two-wave adversarial code review & 5-gate meta-triage ceremony.
```bash
garden review [target] [--diff|--audit|--full] [--base <ref>] [--head <ref>] [--uncommitted] [--paths <csv>] [--strategy <auto|multi-lens|sharded>] [-n <count>] [--mode <mode>] [--subagent] [--tmux] [--force-prompts] [--write [file]] [--inline] [--sow <title>] [--season <name>] [--sunlight <level>] [--project <proj>] [--project-dir <dir>] [--harness <h>] [--orchestrator <name>] [--json]
```
- `--diff` (default): Resolves diff base deterministically (`range-target` -> `--base` -> `@{upstream}` -> `refs/remotes/origin/HEAD` -> `origin/main`/`origin/master`/`main`/`master` -> `HEAD~1`), extracts 100% of unified diff hunks, and defaults to `multi-lens` Wave 1 discovery (`Systems/Anti-Heuristic`, `Runtime/Failure-Mode`, `Green-Mirage Verifier`).
- `--audit` / `--full`: Enumerates tracked files via `git ls-files`, groups by structural `moduleGroup` (`src/<stem>.nim` paired with `tests/test_<stem>*.nim`), and defaults to `sharded` Wave 1 discovery with a dedicated repo-wide Green-Mirage Verifier.
- Wave 2 synthesizes a fresh `@meta-reviewer` enforcing Gates 1–5 (`Ground-Truth`, `Live Call-Graph Reachability`, `Realistic Scale`, `Minimal-Fix/Zero-API-Creep`, `First-Do-No-Harm & Pillar 6 Anti-Heuristic`) and 4-bucket triage (`KEEP_HIGH_VALUE`, `REWRITE_FIX`, `DROP_FALSE_POSITIVE`, `DROP_BLOAT`).
- `--sow <title>` (repeatable): Sows ratified findings as `.garden/seeds/*.toml` tagged `<project>,review,fix` and syncs `ROADMAP.md` if present.
- Writes ephemeral Markdown cards/briefs/templates strictly under `/tmp/garden-<project>/review/` (zero on-disk JSON).

### `garden status`
Displays the real-time status of the swarm, active personas, task queues, and Two-Key gates.
```bash
garden status [--json]
```
*Output includes:*
- Active worker codenames and elapsed heartbeat times.
- Current WISM task states (`QUEUED`, `CLAIMED`, `IN_PROGRESS`, `READY_TO_WEAVE`).
- Active Vine Rift strands and uncommitted commit deltas.
- Open distributed lock leases.

### `garden teardown`
Gracefully halts swarm operations and cleans up coordination state.
```bash
garden teardown [--force]
```
- Closes all worker presences (`rhizo close <worker>`).
- Releases lingering distributed mutex locks.
- Prompts to prune merged Vine workspaces (`vine prune`).

### `garden guide install`
Installs or updates the canonical `GARDEN GUIDE` block in the repository's `AGENTS.md`.
```bash
garden guide install [--file <path>]
```
- Preserves custom repository invariants outside the managed guide blocks.
- Ensures cross-harness consistency across all team members.
