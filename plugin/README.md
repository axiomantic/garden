# Garden

Not a factory: a hands-on software garden. Sow your loose ideas into perfect, clarified designs, and securely use any combination of coding tools across any number of machines to grow and harvest minimal, rigorously developed and tested code. Works with Antigravity, Claude Code, OpenCode, Codex, Gemini CLI, and Pi. Mechanically holds the LLM accountable to strict ceremony with intensive quality gates at every step, and solves the common problems that agents encounter using parallel git worktrees.

## What you get

- Catch bad work before an agent writes a line. Garden checks the ask against the real codebase and git history first, surfacing outdated tickets, already-solved work, band-aid fixes, and over-engineering early.
- Ship parallel features without merge hell or cold rebuilds. Each task runs in its own isolated workspace with warm build caches and clear file boundaries, keeping `main` clean.
- Stop agents from grading their own homework. A branch only merges after it builds cleanly, passes real tests, and clears review from a separate agent checking for unwired code, fake mocks, and shortcut hacks.
- Get diffs that look like your team wrote them. Before merging, Garden compares changes against neighboring files to strip invented wrappers, dead code, extra side effects, and bloated tests.
- Keep context clean on long runs. Every subagent task and code review starts in a fresh session so unrelated chat history stays out of the way.
- Mix tools and models across roles. Plan in one harness, implement in another, and review in a third, across local terminals or remote Linux boxes.
- Watch your roadmap unfold live in Antigravity. Track active agents, branches, queues, and work history in one dashboard, jump straight into session logs or audit reports, and message, stop, or retry stuck work.
- Start with one agent and scale up when needed. Use Garden's pre-build checks, design reviews, and diff pruning on a single branch, or fan out parallel agents against locked interfaces on large refactors.

## How it works under the hood

Garden sits on top of two standalone native CLIs, [Rhizo](https://github.com/axiomantic/rhizo) and [Vine](https://github.com/axiomantic/vine), built around three technical choices:

### Daemonless Redis coordination (Rhizo)
All three CLIs compile to native Nim binaries (`~5 ms` cold startup) and store coordination state in standard Redis or Valkey through 27 atomic Lua scripts. There is no background wrapper server, Python runtime, or API proxy. Idle workers block on Redis (`rhizo listen`) using zero CPU and zero LLM tokens, and agents on different machines share queues, fencing locks, ballots, and leader leases by pointing at the same Redis server (with HMAC-SHA256 signing and optional AES-256 encryption).

### Copy-on-write workspaces with shared caches (Vine)
Vine clones repos using Rift copy-on-write snapshots (cloning `node_modules`, `deps`, and `vendor` in `<80 ms` with almost zero extra disk space) and wires `.envrc` caches for `ccache`, `sccache`, Cargo, `uv`, and `nimcache`. Running `vine collisions` flags overlapping file edits across active workspaces before branches conflict.

### Code-enforced contracts and merge gates (Vine + Trellis)
On multi-part features, `garden trellis` detects the repo's type checker and schema tools, commits public interfaces and failing contract tests onto an epic branch first, and assigns disjoint file globs (`--own`). Vine fails the gate if a worker edits sealed contract files (`--seal`) or touches files outside its glob. Merging requires three verified checks: in-memory `git merge-tree` (Key 1), live build, tests, and changelog hashed into a tree token (Key 2), and approval from a separate auditor citing real files and symbols (Key 3, with self-approval rejected in code and `--force` disabled). Auditors only review; the lead runs `vine weave`. Every lifecycle event appends to a global JSONL audit log (`~/.local/share/garden/journal.jsonl`, CLI: `garden journal`).

## Bundled skills

| Skill | Use it for | Works standalone |
| :--- | :--- | :--- |
| `frame-problem` | Catch outdated specs, duplicate work, and edge cases before coding | Yes |
| `altitude-check` | Avoid band-aid patches and over-engineered abstractions | Yes |
| `dialectical-pump` | Pressure-test designs and code with claims backed by real files, tests, or commits | Yes |
| `prune-changeset` | Shrink diffs to match existing codebase patterns and cut test bloat | Yes |
| `garden` | Pick workflow size (Light, Standard, Epic), track roadmap items, lock contracts, run two-wave reviews | Entrypoint |
| `choose-personas` | Assign architect, implementer, and auditor roles for the repo and harness | Swarm |
| `launch-workers` | Start subagents, `tmux` panes, or prompt cards for external terminals | Swarm |
| `plan-implementation` | Split work across file boundaries, Redis locks, and written design addenda | Swarm |
| `orchestrate-swarm` | Dispatch tasks over Redis, run merge gates, and merge approved branches | Swarm |
| `rhizo` | Direct Redis/Valkey messaging, fencing locks, queues, leader leases, and worker sweeps | Yes |
| `vine` | Copy-on-write workspaces, shared build caches, collision checks, and three-key merge gates | Yes |

## Setup

Targets macOS and Linux (Windows is untested). Requires Node 20 or newer and a running Redis or Valkey server. Install the Antigravity plugin from GitHub and the CLI toolchain (`garden`, `rhizo`, `vine`, and `rift`):

```bash
agy plugin install https://github.com/axiomantic/garden/tree/main/plugin
npm install -g @axiomantic/rhizo @axiomantic/vine @axiomantic/garden rift-snapshot
brew services start redis
```

Open **Garden** from the Antigravity sidebar or side pane `+` menu.
