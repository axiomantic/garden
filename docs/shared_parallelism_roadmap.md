# Shared-File Parallelism and Merge Reconciliation Roadmap

## Status and scope

This is a proposed cross-repo roadmap for `vine` and `garden`, synthesized via a three-persona Dialectical Pump on 2026-12-11. Nothing is implemented yet; these settled choices, seeds, and non-goals confirm the design before building.

## Settled design choices

- `vine sync` keeps 3-way `git merge --no-edit <baseBranch>` as its default, keeping branch ancestry, `vine audit inspect --since-last-reject`, and native `git diff --cc <merge_commit>` intact.
- Epic child-strand changelog entries queue in Redis and Lua and assemble into `CHANGELOG.md` during `epic/* -> main` weaving. This preserves per-task changelog accountability and eliminates `CHANGELOG.md` write collisions across parallel child strands.
- A three-tier path model (`--seal`, `--own`, `--shared`) pairs with Exit `11` (`ExitGateBaseDiverged`) to enforce `commits_behind == 0` at `vine submit` and `vine weave`. Key 2 always runs against the merged tree, closing both same-file and cross-file Green Mirages.
- Key 3 interference forensics in `vine audit inspect` surfaces `upstream_commits_since_fork`, `shared_overlap_files`, and `git diff --cc` alongside `CRIT-SIBLING-CLOBBER` and `CRIT-SEMANTIC-CONFLICT`.

## Planned seeds (`Season: shared-parallelism`)

| Seed ID | Repo | Verified target | Planned behavior |
|---|---|---|---|
| `shared-paths-and-collision-tiers` | `vine` | `vine/src/config.nim:14-27,339-368,683-688`, `vine/src/strand.nim:90-175,939-1023`, `vine/src/gate.nim:974-1067,1153-1176`, `vine/scripts/strand.lua:438-496` | Add `[shared]` config and `--shared` path tier alongside `--seal` and `--own`; forbid `--seal`/`--shared` and `--own`/`--shared` overlaps while permitting multiple active strands to share declared `--shared` globs. |
| `base-diverged-gate-and-merge-sync` | `vine` | `vine/src/gate.nim:9-21,1676-1811`, `vine/src/strand.nim:603-699,788-937`, `vine/src/weave.nim:260-364`, `vine/scripts/strand.lua:591-694,1581-1633` | Add `ExitGateBaseDiverged* = 11` and fail `vine submit` and `vine weave` when `commits_behind > 0`; keep 3-way `git merge --no-edit` as the default in `vine sync` and record merge sync metadata in Redis. |
| `audit-inspect-overlap-and-merge-forensics` | `vine` | `vine/src/gate.nim:545-554,1813-1926,1944-2320`, `vine/src/strand.nim:939-1023` | Extend `doStrandAuditInspect` to emit `upstream_commits_since_fork`, `shared_overlap_files`, and `git diff --cc` merge conflict/resolution hunks, and add `CRIT-SIBLING-CLOBBER` and `CRIT-SEMANTIC-CONFLICT` to `Key3AuditRubric`. |
| `redis-epic-changelog-queue` | `vine` | `vine/src/gate.nim:44-209,434-439,1280-1314`, `vine/src/weave.nim:89-221,409-417`, `vine/scripts/strand.lua:591-694` | Queue child-strand changelog entries in Redis/Lua on `vine submit` for `epic/*` child strands without mutating `CHANGELOG.md` in child diffs, and assemble queued entries into `CHANGELOG.md` during `epic/* -> main` `vine weave`. |
| `trellis-shared-paths-and-parallel-ceremony` | `garden` | `garden/src/trellis.nim:8-22,1871-1906,2015-2125`, `garden/src/garden.nim:804-819,993-1055,1158-1195`, `garden/skills/plan-implementation/SKILL.md:22,94-134` | Add `sharedPaths` discovery/checking in `ContractCapabilities` and `doTrellisCheck`, fold wave-based concurrency scheduling (`--own`/`--shared` write-sets and `rhizo task create --depends-on` wave grouping) into `plan-implementation`, and update worker and auditor prompts to disclose shared-path writes, run `vine sync` on `ExitGateBaseDiverged`, and audit against `CRIT-SIBLING-CLOBBER` and `CRIT-SEMANTIC-CONFLICT`. |
| `epic-changelog-assembly-ceremony` | `garden` | `garden/src/garden.nim:977-988,1035,1167-1182`, `garden/src/trellis.nim:1871-1906,2015-2125` | Update `garden` worker, auditor, and Trellis guidance for queued child-strand changelog submissions and automatic `CHANGELOG.md` assembly on `epic/* -> main` weaving. |

## Settled non-goals

The following approaches were rejected during the dialectical audit. Do not build any of them:

- `git diff -W` for merge or audit inspection (167x diff blowup and proc misattribution without `.gitattributes` `xfuncname` rules).
- Unscoped `git diff --check` as a gate failure (21.7% false-positive rate on clean commits; check literal conflict markers only).
- Blob-SHA wipe checks (`blob == B0`/`C1`), literal upstream line-deletion diff gates, and `UPSTREAM_TEST_MODIFIED` hard blocks.
- `squash-rebase` inside `vine sync`.
- A new top-level `vine reconcile` verb, new `DRIFT_*` WISM states, or a separate Neutral Integrator agent role.
- A coarse-grained Rhizo weave lock spanning reconcile and audit (`git merge --ff-only` and `git fetch .` are already atomic CAS operations, and `rhizo lock` has no `renew`).
- A `DRIFT_CLEAN` shortcut that skips Key 2 or Key 3 on the merged tree, which creates cross-file Green Mirages.
- Line-range ownership locks or an embedded LLM conflict resolver inside `vine`.
- A separate elastic worker-pool autoscaler daemon (1:1 `subagents` mode already scales workers on demand).
