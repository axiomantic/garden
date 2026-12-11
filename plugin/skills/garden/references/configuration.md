# Garden Configuration, Architecture & Macro-Lifecycle Reference

> Reference companion to [`../SKILL.md`](../SKILL.md). Contains the Triad architecture diagram, detailed macro-lifecycle CLI examples (`garden plant`, `garden germinate`, `garden trellis`, `garden review`), and the Configuration & Architecture Reference.

## Architecture & Layering Diagram

Garden directs multi-agent swarms using Rhizo for transport and Vine for workspace virtualization:

```mermaid
flowchart TD
    subgraph Garden["Garden Layer (Methodology & Ceremonies)"]
        Phase0["Phase 0: frame-problem & Intake Gate (altitude-check Checkpoint 1)"]
        Phase1["Phase 1: choose-personas (Synthesize Swarm Roles)"]
        Phase2["Phase 2: launch-workers (10-Backtick Prompt Cards & Sessions)"]
        Phase3["Phase 3: dialectical-pump (Research ➔ Design ➔ Audit + Gate A altitude-check)"]
        Phase4["Phase 4: plan-implementation (Locking & Strands)"]
        Phase5["Phase 5: orchestrate-swarm (Dispatch, Gate B/C altitude-check & prune-changeset, Weave)"]
    end

    subgraph Infrastructure["Coordination Infrastructure"]
        Rhizo["Rhizo (Redis Bus, Fencing Mutexes, Work Queues)"]
        Vine["Vine (Rift Strands, Three-Key Gate, Weaving)"]
    end

    Phase0 --> Phase1 --> Phase2 --> Phase3 --> Phase4 --> Phase5
    Phase2 -.-> Rhizo
    Phase3 -.-> Rhizo
    Phase4 -.-> Rhizo & Vine
    Phase5 -.-> Rhizo & Vine
```

---

## Macro-Lifecycle: Sowing (`garden plant`) & Germination (`garden germinate`)

Before launching multi-agent ceremonies, features and roadmap items are captured organically as **Seeds** organized into roadmap **Seasons**:

### A. Sowing Seeds (`garden plant`)
Add new roadmap items or feature requests to `.garden/seeds/<id>.toml`:
```bash
garden plant "Real-time SSE event stream for cluster telemetry" \
  --season "v0.3.0" \
  --sunlight high \
  --tags "telemetry,sse,web"
```
Options:
- `--season <name>`: Target roadmap release or milestone (e.g. `v0.3.0`).
- `--sunlight <low|medium|high|blazing>`: Priority level.
- `--tags <csv>`: Domain classification tags.
- `--json`: Structured machine-parseable JSON output.
- `--list`: Displays all sown seeds and their dynamic lifecycle status.

> [!IMPORTANT]
> **Canonical Trunk `ROADMAP.md` Handling Rule**:
> `garden plant` writes `.garden/seeds/<id>.toml` without auto-rewriting `ROADMAP.md` on disk. Use `garden roadmap --write` / `--sync` explicitly on canonical trunk `main` when regenerating `ROADMAP.md` (and commit updated `.garden/seeds/` / `ROADMAP.md` before `vine new` or `vine weave` so strands never hit merge conflicts). Never delegate `ROADMAP.md` updates to `@auditor`.

### B. Deterministic Germination (`garden germinate <subcommand> <seed>`)
To prevent LLM tool-calling omissions, germination uses dedicated positional subcommands (with **Contract-First Trellis active by default**; pass `--no-trellis` only to opt out for trivial single-file tweaks):
1. **`garden germinate dispatch <seed>`**: Enqueues the seed directly to Rhizo cluster work queues (`queue:<project>:tasks`) with Contract-First Trellis Stage 1.5/3.5 and dialectical pump specifications.
2. **`garden germinate prompt <seed>`**: Emits copy-pasteable **10-backtick raw markdown prompt cards** grounded in discovered Trellis build/test/contract primitives.
3. **`garden germinate inline <seed>`**: Runs the dialectical pump (`Stage 1 -> Stage 1.5 Trellis -> Stage 2 -> Stage 3 -> Stage 3.5 Skeleton`) within the active chat session.
4. **`garden germinate status <seed>`**: Inspects dynamic lifecycle progress (`SOWN` ➔ `DISPATCHED` ➔ `GERMINATED` ➔ `WOVEN`).

### C. Contract-First Trellis Capability Discovery & Verification (`garden trellis`)
Contract-First Trellis is **ON by default** across `garden init`, `garden germinate`, `garden prompts`, `garden launch`, and `garden status` (opt out only via `--no-trellis` or `[swarm] contract_first = false` for trivial single-file tweaks):
```bash
# Discover repo language, framework, type checker, runtime contract lib, build/test commands & sealed paths:
garden trellis discover [--dir <path>] [--json]

# Scaffold or merge [contracts] and [verification] into vine.toml (preserves existing [project], [strand], [ownership]):
garden trellis init [--dir <path>] [--force] [--json]

# Enforce vine gate (--skeleton / --seal / --own) + strict sibling ownership collision detection:
garden trellis check [--dir <path>] [--task <id>] [--base <ref>] [--seal <globs>] [--own <globs>] [--skeleton] [--json]

# Inspect active Trellis capabilities, sealed paths, ownership table, and Vine strands:
garden trellis status [--dir <path>] [--json]
```
Discovery resolves across 4 deterministic layers (zero arbitrary heuristics):
1. **`vine.toml` / `.vine.toml`**: `[verification].test_command`, `[contracts]` (`build_command`, `contract_primitive`, `contract_primitives`, `sealed_paths`), and `[ownership]` take highest precedence.
2. **Polyglot Manifest & Lockfile Parsing**: Nim (`*.nimble`, `config.nims`, `nim.cfg`), Rust (`Cargo.toml` incl. `[workspace].members`), Go (`go.mod`, `go.work`), Python (`pyproject.toml`, `requirements*.txt`, `setup.py`, `mypy.ini`, `pyrightconfig.json`), TypeScript/JavaScript (`package.json` incl. `workspaces`, `pnpm-workspace.yaml`, `tsconfig.json`, and recursive non-stdin `node --check` for plain JS).
3. **CI Workflows & Build Scripts**: `.github/workflows/*.yml`, `.gitlab-ci.yml`, `Makefile`, `justfile`.
4. **Local Toolchain Verification (`os.findExe`)**: Confirms resolved executables exist on PATH / local `.venv` / `node_modules/.bin` and surfaces actionable warnings when absent.

### D. Two-Wave Adversarial Review & Meta-Triage (`garden review`)
Orchestrates two-wave empirical code reviews for branch diffs or full repository audits without on-disk JSON:
```bash
# Branch / PR diff review (default: multi-lens Wave 1 across 100% of hunks + Wave 2 5-Gate Meta-Reviewer):
garden review [--diff] [--base <ref>] [--uncommitted] [--subagent|--tmux|--force-prompts] [--json]

# Deep repository or scoped audit (default: sharded Wave 1 by structural moduleGroup + Green-Mirage verifier):
garden review --audit [--paths src,tests] [-n 4] [--write review-report.md] [--json]

# Sow ratified findings (KEEP_HIGH_VALUE / REWRITE_FIX) directly as botanical seeds:
garden review --sow "Fix race condition in lease renewal" --season v0.3.0 --sunlight high
```
- **Wave 1 (Discovery)**: `rmDiff` defaults to `multi-lens` (Systems/Anti-Heuristic, Runtime/Failure-Mode, Green-Mirage Verifier across 100% of diff hunks); `rmAudit` defaults to `sharded` (disjoint structural `moduleGroup` shards + repo-wide Green-Mirage Verifier; zero magic line/file count thresholds).
- **Wave 2 (Adversarial Meta-Reviewer)**: Fresh 1:1 `@meta-reviewer` enforcing all 5 Empirical Triage Gates (`Gate 1` Ground-Truth, `Gate 2` Live Call-Graph Reachability, `Gate 3` Realistic Scale, `Gate 4` Minimal-Fix / Zero-API-Creep + [`prune-changeset`](../../prune-changeset/SKILL.md) 5 Minimalism Lenses & Audit-Resolution Guard, `Gate 5` First-Do-No-Harm & Pillar 6 Anti-Heuristic) and classifying findings into `KEEP_HIGH_VALUE`, `REWRITE_FIX`, `DROP_FALSE_POSITIVE`, and `DROP_BLOAT`.
- Ephemeral prompt cards, subagent briefs, and report templates are written strictly as Markdown under `/tmp/garden-<project>/review/`.

---

## Configuration & Architecture Reference

See [`docs/configuration.md`](../../../docs/configuration.md) for full details on:
- **Environment Variables**: `GARDEN_CONFIG`, `GARDEN_PROJECT_DIR`, and `GARDEN_TERMINAL_APP`.
- **`garden.toml`**: Project-level defaults (`name`, `preferred_terminal`, `session_prefix`, `default_triad`, `contract_first = true` default for Contract-First Trellis).
- **`vine.toml`**: Vine gate & contract enforcement (`[verification].test_command`, `[contracts]` `build_command`, `contract_primitive`, `contract_primitives`, `sealed_paths`, and `[ownership]`).
- **Dynamic Swarm Synthesis**: Swarm specification schema (`project`, `target_repo`, `orchestrator`, `shared_workspace`, `workers` array: `name`, `persona`, `role`, `harness`, `model`, `tags`, `system_prompt`, `opposing_priority`) generated dynamically in-memory without on-disk JSON artifacts.
- **The 10-Backtick Protocol**: Clean raw markdown formatting for copy-paste worker bootstrap prompts.
