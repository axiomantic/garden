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
Deterministically transitions a sown seed into active execution via dedicated subcommands (with **Contract-First Trellis active by default**; pass `--no-trellis` only to opt out for trivial single-file tweaks):
```bash
garden germinate <dispatch|prompt|inline|status> <seed_id> [--no-trellis] [--inline] [--json]
```
- `garden germinate dispatch <seed_id>`: Enqueues the seed directly to Rhizo cluster work queues (`queue:<project>:tasks`) for autonomous workers with Stage 1.5/3.5 Trellis context.
- `garden germinate prompt <seed_id>`: Generates copy-pasteable 10-backtick raw markdown prompt cards grounded in discovered Trellis capabilities.
- `garden germinate inline <seed_id>`: Launches the dialectical pump (`Stage 1 -> Stage 1.5 Trellis -> Stage 2 -> Stage 3 -> Stage 3.5 Skeleton`) directly in the active chat session.
- `garden germinate status <seed_id>`: Queries dynamic lifecycle progress (`SOWN` -> `DISPATCHED` -> `GERMINATED` -> `WOVEN`).

### `garden trellis`
Polyglot Contract-First Trellis capability discovery, `vine.toml` scaffolding, and Two-Phase skeleton/ownership gate enforcement:
```bash
garden trellis <discover|init|check|status> [options...]
```
- `garden trellis discover [--dir <path>] [--json]`: Runs 4-layer deterministic discovery (`vine.toml` -> manifests and declared monorepo workspaces (`package.json` `workspaces`, `pnpm-workspace.yaml`, `Cargo.toml` `[workspace].members`, `go.work`) for Nim, Python, TypeScript/JS with non-stdin `.js`/`.mjs`/`.cjs` checking, Rust, Go -> CI/build files -> `os.findExe` toolchain checks) emitting `language`, `framework`, `type_checker`, `runtime_contract_lib`, `test_runner`, `build_command`, `test_command`, `contract_primitive`, `contract_primitives`, `sealed_paths`, `ownership`, `discovery_source`, `available_tools`, and `warnings`.
- `garden trellis init [--dir <path>] [--force] [--json]`: Discovers capabilities and creates or in-place merges `[verification]` and `[contracts]` into `vine.toml` (preserving existing `[project]`, `[strand]`, and `[ownership]` blocks).
- `garden trellis check [--dir <path>] [--task <id>] [--base <ref>] [--seal <globs>] [--own <globs>] [--skeleton] [--json]`: Runs `vine gate` (supporting Two-Phase `--skeleton`, sealed `--seal` tamper checks, and `--own` ownership checks) plus `vine collisions --json`, failing strictly on Red Mirage skeleton violations (exit `12`) or sibling ownership collisions (exit `9`).
- `garden trellis status [--dir <path>] [--json]`: Displays active Trellis capabilities, configured `vine.toml` sealed paths/ownership rules, and active Vine strands.

### `garden init`
Initializes a repository for Garden swarm coordination (Contract-First Trellis enabled by default):
```bash
garden init [dir] [--force] [--orchestrator <name>] [--no-trellis]
```
- Scaffolds canonical `garden.toml` with `[swarm].contract_first = true` (or `false` with `--no-trellis`) and populates `[verification]` + `[contracts]` in `vine.toml` via `garden trellis` unless `--no-trellis` is passed.
- Installs the coordination guide blocks (`RHIZO GUIDE`, `VINE GUIDE`, `GARDEN GUIDE v2.8`) into `AGENTS.md`.
- Ensures `.codex/hooks.json` is initialized for Codex turn-end interlocks.

### `garden prompts`
Generates bootstrap prompt cards and drillable subagent briefs for worker fleet sessions:
```bash
garden prompts [--worker <name>] [--subagent] [--tmux] [--no-trellis] [--inline] [--write <file>] [--json]
```
- Reads `garden.toml` (synthesizes balanced triads dynamically without on-disk JSON).
- Injects discovered Contract-First Trellis capabilities (`language`, `contract_primitive`, `build_command`, `test_command`, `sealed_paths`, `--own`, Stage 1.5/3.5 protocol) by default unless `--no-trellis` or `contract_first = false` is configured.
- By default, writes each prompt card to `/tmp/garden-<project>/<worker-name>.md` and subagent brief to `/tmp/garden-<project>/subagent-<worker-name>.md`.
- Pass `--inline` to output raw 10-backtick markdown blocks directly to stdout.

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
Displays the real-time status of the swarm, active personas, task queues, Two-Key gates, and Contract-First Trellis capabilities:
```bash
garden status [--json]
```
*Output includes:*
- Active worker codenames and elapsed heartbeat times.
- Active Vine Rift strands and uncommitted commit deltas.
- Contract-First Trellis status (`contract_first`, discovered `language`, `build_command`, `test_command`, `contract_primitive`).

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
