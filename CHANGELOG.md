# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.56] - 2027-01-01

### Changed
- **Version Bump (`0.2.55` → `0.2.56`)**: Bumped `@axiomantic/garden` to `0.2.56` across `garden.nimble`, `package.json`, `package-lock.json`, `plugin/mcp/dashboard.html`, `plugin/mcp/server.mjs`, `plugin/plugin.json`, and `src/seed.nim`.
- Make Auto-Drain Follow-Up Rule priority-tiered across Garden Guide v2.11, AGENTS.md, prompt templates, and bundled skills (keep Key 3 strict on in-diff CRIT/HIGH/MED/LOW defects, always sow out-of-scope debt with --sunlight, auto-drain blazing/high/medium and north-star seeds wave-by-wave, and keep sunlight=low as SOWN backlog unless intersecting active work or higher-priority goals are complete).

## [0.2.55] - 2026-12-31

### Changed
- **Version Bump (`0.2.54` → `0.2.55`)**: Bumped `@axiomantic/garden` to `0.2.55` across `garden.nimble`, `package.json`, `package-lock.json`, `plugin/mcp/dashboard.html`, `plugin/mcp/server.mjs`, `plugin/plugin.json`, and `src/seed.nim`.

### Fixed
- Remove duplicate rhizo, vine, and rift npm bin riders and unused package dependencies so @axiomantic/garden installs cleanly alongside standalone packages.

## [0.2.54] - 2026-12-31

### Changed
- **Version Bump (`0.2.53` → `0.2.54`)**: Bumped `@axiomantic/garden` to `0.2.54` across `garden.nimble`, `package.json`, `package-lock.json`, `plugin/mcp/dashboard.html`, `plugin/mcp/server.mjs`, `plugin/plugin.json`, and `src/seed.nim`.

### Fixed
- Fix Garden debt wave: fail-closed germinateDispatch (remove simulated_dispatch), normalize root SKILL.md links with disk verification, canonical project name in doPlant journal, single-source GardenVersion in seed.nim, sanitize/guard _live_sec_ tokens in sync_plugin_skills.sh and sync Wave 1 rhizo/vine skills, deduplicate Gate A/B/C policy constants in garden.nim, update vine audit reject example flags, escape/unescape TOML control bytes in seed.nim, and wire Node MCP tests into npm test, justfile, and vine.toml.
- Stub rhizo CLI in test_trellis.nim germinate dispatch test for CI environments without rhizo

## [0.2.53] - 2026-12-31

### Added
- **First-Class Seed Framing, Autonomous Framing & Auto-Drain (`src/seed.nim`, `src/germinate.nim`, `src/roadmap.nim`, `src/garden.nim`, `src/guide.nim`, `plugin/mcp/agent-tools.mjs`, `skills/`, `plugin/skills/`, `SKILL.md`, `AGENTS.md`)**:
  - Extended `Seed` with `framing_status` (`UNFRAMED` | `FRAMED` | `BYPASSED`, default `UNFRAMED`), `frame_authority` (`INTERACTIVE` | `AUTONOMOUS_DEFAULT` | `BYPASS`), `frame_ref`, and `frame_packet` serialized after `status`/`created_at`/`updated_at` for mixed-version parser safety, with relative path-traversal/existence/non-empty validation via `validateFrameRef` and `validateSeedFraming`.
  - Added `--frame-ref`, `--frame-packet`, `--frame-authority`, and `--bypass-frame` to `garden plant` (and matching MCP `garden_plant` parameters), added idempotent `garden frame <seed_id>` preserving `id`/`title`/`season`/`sunlight`/`tags`/`status`/`created_at`, and surfaced framing metadata in `garden plant --list`, `garden roadmap` (Markdown & JSON), and `garden germinate status`.
  - Gated `garden germinate <dispatch|prompt|inline>` to fail closed on `UNFRAMED` seeds or broken `frame_ref` paths (`status: "unframed"`), supporting explicit `--allow-unframed` / `--bypass-frame` (recording `BYPASSED`/`BYPASS`), and injected locked `frame_packet` content into dispatch payloads and worker prompt cards (`### Locked Problem Frame Packet`).
  - Bumped Garden Guide to `v2.10` (`src/guide.nim`, `AGENTS.md`) and updated all Garden skills/mirrors to mandate full Phase 0 Autonomous Framing (`frame_authority = "AUTONOMOUS_DEFAULT"`) and the Auto-Drain Follow-Up Rule (sow, auto-frame, and drain real out-of-scope defects/debt wave-by-wave without parking).

### Changed
- **Version Bump (`0.2.52` → `0.2.53`)**: Bumped `@axiomantic/garden` to `0.2.53` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, and `plugin/mcp/dashboard.html`.

## [0.2.52] - 2026-12-30

### Changed
- **Version Bump (`0.2.51` → `0.2.52`)**: Bumped `@axiomantic/garden` to `0.2.52` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, and `plugin/mcp/dashboard.html`.
- **Key 3 LOW-Defect Blocking & Mandatory Out-of-Scope Disposition (`skills/`, `plugin/skills/`, `SKILL.md`, `src/garden.nim`, `src/germinate.nim`)**:
  - Updated Key 3 exit condition from `0 CRIT/HIGH/MED` to `0 open defects of any severity (CRIT, HIGH, MED, or LOW)` for anything inside the strand's diff (unused imports, lock bugs, edge cases, stale comments MUST trigger `vine audit reject` and get fixed before weave), reserving `INFO` strictly for factual observations requiring zero code change.
  - Replaced optional `Modularization Opportunities Spotted` with a required `Out-of-Scope Defects & Debt Spotted` section in Claim Bundles (`## 2.6`) and Auditor Reports (write `None` only when zero were observed), requiring the Lead Orchestrator to immediately fix or sow via `garden plant` every real out-of-scope bug, failing test, monolith, V1/V2 coexistence, or tech debt before moving to the next wave.
  - Synced `vine own` and targeted `vine prune [task_id]` CLI documentation rows in `plugin/skills/vine/SKILL.md` and `plugin/skills/vine/references/cli_and_sop.md`.

## [0.2.51] - 2026-12-29

### Added
- **Cluster Phase 3: Portable Prompts, Remote Host-Agent & Affinity Observability (`src/remote_cluster.nim`, `src/garden.nim`, `src/germinate.nim`, `plugin/mcp/remote-host.mjs`, `plugin/mcp/monitor.lua`, `plugin/mcp/server.mjs`, `plugin/mcp/agent-tools.mjs`, `plugin/mcp/dashboard.html`)**:
  - Added cohesive `src/remote_cluster.nim` implementing canonical `resolveRepoId` / `normalizeRepoUrl`, portable checkout setup blocks (`formatRepoSetupBlock` / `formatRuntimeStateRepoLine` omitting orchestrator absolute paths on prompt cards and remote dispatches while keeping literal `cd` for same-machine local spawns), host-agent config/authorization/idempotency (`~/.config/garden/host.toml` / `GARDEN_HOST_CONFIG`, `evaluateHostControlRequest` failing closed on missing/false `session_verified`, disabled `allow_remote_launch`, unmapped `repo_id`, or disallowed harness, and caching duplicate `request_id` replies), `garden host-agent [--config <path>] [--machine-id <id>] [--once]`, and fail-closed `dispatchRemoteLaunch` / `dispatchRemoteTeardown` (`HOST_UNREACHABLE` / `TIMEOUT`, zero local `tmux` fallback).
  - Wired `os`, `arch`, `repo_id`, and `capabilities` into `queryClusterAgents` and `doRepurpose`, `--host <host|id>` onto `garden launch` and `garden teardown`, and `--require <spec>` onto `garden germinate dispatch`.
  - Added cohesive `plugin/mcp/remote-host.mjs` forwarding `targetHost` as `--host <targetHost>` for `garden_launch` and `garden_teardown` while keeping `worker-reaper.mjs` strictly local-only.
  - Updated `plugin/mcp/monitor.lua`, `plugin/mcp/server.mjs`, and `plugin/mcp/dashboard.html` to project worker `os`/`arch`/`repo_id`/`capabilities`, queue `affinity_pending`/`unmatched_affinity` (stripping trailing `:affinity` during queue discovery), and prefix-isolated `host_agents`, with `Platform`, `Capabilities`, and `UNMATCHABLE`/affinity columns/badges and `"Unmatchable"` queue filter while keeping zero `innerHTML`, zero `localStorage`, and zero `Approve`/`Weave` actions.
  - Extended `tests/cluster_local_e2e.test.mjs` with Phase 3 cross-machine E2E covering heterogeneous capability registration, 3-task affinity claim matrix, portable prompts, remote-safe teardown (`skipped_remote`), signed/idempotent `garden host-agent` round-trip and negative controls, `hostDaemon` process group reaping in `finally`, and direct `RHIZO_HOSTNAME` override assertions.

- **Cluster Phase 2: Redis Reports, Shared Journal Stream & Multi-Host Doctor (`plugin/mcp/reports.mjs`, `plugin/mcp/journal.mjs`, `plugin/mcp/monitor.lua`, `plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`, `src/journal.nim`, `src/doctor.nim`)**:
  - Added cohesive `plugin/mcp/reports.mjs` supporting Redis-backed report reads (`{pfx}strand_report:<task_id>:<name>` across configured, `vine:`, and `rhizo:` prefixes), strict `taskId`/`name` validation, `ui://garden/report?source=redis&...` URIs, truncation metadata passthrough, and zero silent fallback to stale local `/tmp/vine-*` reports for remote strands (`remote_report_unavailable`).
  - Added cohesive `plugin/mcp/journal.mjs` reading and deduplicating `{pfx}journal` streams via `XREVRANGE` across `vine:`/`rhizo:`/configured prefixes, falling back to local `journal.jsonl` only when Redis is unavailable (`source: "local_fallback"` with warning).
  - Updated `plugin/mcp/monitor.lua` to project `head_commit`, `merge_tree_sha`, `remote_name`, `remote_ref`, `remote_round_ref`, `submit_round`, `audit_round`, and `redis_reports` (`SMEMBERS {pfx}strand_reports:<sid>`).
  - Wired `server.mjs` and `dashboard.html` to render Redis-backed and local reports (with truncation indicators and `ui://garden/report` / `garden_read_report` routing) and host attribution on journal entries while removing replaced local-only remote report/journal fallback paths.
  - Added zero-dependency RESP2 best-effort dual-write to `{pfx}journal` (`XADD MAXLEN ~ 5000 * payload <jsonLine>`) and `host`/`machine_id` attribution in `src/journal.nim`.
  - Added non-destructive `git_remote` (with credential sanitization), `journal` stream health, and degraded Phase 1 remote strand checks (`missing remote_ref` / `missing redis_reports`) to `src/doctor.nim`.
  - Extended `tests/cluster_local_e2e.test.mjs` with isolated `TMPDIR`/`GARDEN_JOURNAL_PATH` cross-machine Phase 2 lifecycle E2E (`submit` -> `audit inspect`/`reject` -> `sync --rebase` -> resubmit -> `inspect --since-last-reject`/`approve` -> `weave --push` -> Redis reports/journal MCP reads) and `remote_ref_mismatch` / `remote_report_unavailable` negative controls.

### Changed
- **Version Bump (`0.2.50` → `0.2.51`)**: Bumped `@axiomantic/garden` to `0.2.51` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, and `plugin/mcp/dashboard.html`.

### Fixed
- **`garden host-agent` pending backlog handling (`src/remote_cluster.nim`)**: Captured `rhizo open` stdout and parsed `[PENDING BACKLOG]:` JSON payloads in `parseInboundMessages` so re-attached host-agents process popped inbox messages (including under `--once`) instead of discarding them.
- **`garden host-agent` `rhizo listen` JSON parsing (`src/remote_cluster.nim`)**: Passed `--quiet` to `rhizo listen` in daemon mode and reused `extractBalancedJson(trimmed, 0)` in `parseInboundMessages` so raw unfenced JSON objects with trailing lifecycle banners are parsed instead of silently dropped.

## [0.2.50] - 2026-12-27

### Added
- **Multi-Host Safe Foundation & Two-Tier Cluster E2E Harness (`plugin/mcp/*`, `src/*`, `tests/cluster_local_e2e.test.mjs`, `tests/e2e_cluster/*`, `justfile`)**:
  - Added `rediss://`, `valkeys://`, `valkey://`, and ACL `AUTH <username> <password>` support to `plugin/mcp/redis-client.mjs` via `node:tls` (`RHIZO_REDIS_TLS_CA` / `GARDEN_REDIS_TLS_CA`, `RHIZO_REDIS_TLS_INSECURE` / `GARDEN_REDIS_TLS_INSECURE`), with SNI `servername` omitted for IP literals.
  - Emitted `host`, `machine_id`, and `repo_id` on strands (and `machine_id` on agents) in `plugin/mcp/monitor.lua`.
  - Updated `plugin/mcp/server.mjs` and `plugin/mcp/dashboard.html` for host-safe pruning (`evaluateStrandPrunable` returns `{ prunable: false, reason: "remote_active" }` without local `fs.existsSync` / `fs.rmSync`), remote worker `isRemote` detection disabling local `conversation://` clicks and transcript checks, `Host` column on Strands, and auto-shown `Host` column on Workers when multiple hosts exist.
  - Centralized `resolveCanonicalProjectName`, `normalizeOriginSlug`, `getLocalHostName`, `getLocalMachineId`, and `isLocalHostRecord` in `src/seed.nim` and wired `src/garden.nim` (`loadSwarmConfig`, `hookLoadProjectDefaults`, `buildHandoffTelemetry`, `doRepurpose`, `doInit`, `doStatus`, and `main`), `src/germinate.nim`, and `src/roadmap.nim`.
  - Updated `src/doctor.nim` to classify cross-machine strands as `remote` (not `orphaned`) and include handle `host` metadata, and updated `garden teardown` with `--all-hosts` and remote-host agent skip protection.
  - Added Tier 1 local subprocess E2E (`tests/cluster_local_e2e.test.mjs`, `just test-cluster-local`) and Tier 2 3-container TLS+ACL Docker Compose E2E (`tests/e2e_cluster/`, `just test-cluster-e2e`).

### Changed
- **Version Bump (`0.2.49` → `0.2.50`)**: Bumped `@axiomantic/garden` to `0.2.50` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, and `plugin/mcp/dashboard.html`.
- **Bundled Vine Skill Mirrors (`plugin/skills/vine/SKILL.md`, `plugin/skills/vine/references/cli_and_sop.md`)**: Synced bundled Vine skill docs with upstream (risk-driven testing, epic changelog queues, `--shared`, `--amend-contract`, `ExitGateBaseDiverged`, cache & timeout options).
- **Risk-Driven Testing Protocol (`skills/prune-changeset/SKILL.md`, `skills/dialectical-pump/SKILL.md`, `skills/dialectical-pump/references/audit_rubric.md`, `skills/orchestrate-swarm/SKILL.md`, `skills/garden/SKILL.md`, `plugin/skills/*`, `SKILL.md`, `src/garden.nim`, `src/germinate.nim`, `src/review.nim`, `src/guide.nim`, `AGENTS.md`)**:
  - Updated `CRIT-TEST-BLOAT` and Pillar 5 across skills, mirrored plugin/root skill files, guide text, and prompt/rubric generators to enforce the 3-part rent test (test behavioral risk rather than the diff; zero new tests for non-behavioral edits), ban prose-policing, proof-of-edit, constant-mirroring, and mock-call echo tests, and prohibit demanding tests for non-behavioral changes or stricter prose-policing assertions.
- **Test Suite Pruning (`tests/test_garden.nim`, `plugin/mcp/server.test.mjs`, `tests/test_review.nim`, `tests/test_trellis.nim`, `tests/test_roadmap.nim`, `tests/test_update.nim`, `tests/test_germinate.nim`, `tests/test_seed.nim`)**:
  - Removed 791 lines (net `-766` across 8 test files) of prose-policing, duplicate, constant-mirroring, tautological, hardcoded-version, and non-rent-paying assertions while keeping all behavioral, security, routing, wire-schema, listener, `AGENTS.md` sync, and skill mirror parity checks intact.

### Fixed
- **Tier 1 Cluster E2E Env Isolation (`tests/cluster_local_e2e.test.mjs`)**: Stripped `RHIZO_SESSION_ID`, `RHIZO_AGENT_NAME`, and `ANTIGRAVITY_*` / `OPENCODE_*` / `PI_*` variables from `baseEnv` before constructing `envA` and `envB` so parent session variables cannot leak into hermetic `rhizo open` / `inbox` runs.

## [0.2.49] - 2026-12-23

### Changed
- **Version Bump (`0.2.48` → `0.2.49`)**: Bumped `@axiomantic/garden` to `0.2.49` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`, and `tests/test_garden.nim`.

### Fixed
- **MCP Dashboard Read-Only `resources/read` Endpoints & Cancel Guard (`plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`, `plugin/mcp/server.test.mjs`)**:
  - Added read-only JSON resource handlers (`ui://garden/state`, `ui://garden/events`, and path-jailed `ui://garden/report`) to `resources/read` sharing the existing snapshot, event-waiter, and report-reader internals while keeping all `tools/call` handlers unchanged.
  - Updated `dashboard.html` to prefer `resources/read` when the host advertises `serverResources` (eliminating Open WebUI `tools/call` confirmation modal spam during live polling), fall back to `tools/call` otherwise, and stop the live event loop when a call is cancelled.

## [0.2.48] - 2026-12-18

### Added
- **Worker Role Selection & One-Shot Implementer Default (`src/garden.nim`, `plugin/mcp/agent-tools.mjs`)**:
  - Added validated `--role <implementer|architect|auditor>` support to `garden launch` and `garden prompts` (and `role` on the `garden_launch` MCP tool), applying role selection before `--workers` slicing, duplicating matched roles with unique Rhizo codenames when `--workers > 1`, and synthesizing standard persona templates when custom configs omit the requested role.
  - Defaulted single-worker one-shot launches (`--one-shot --workers 1` without `--role` or `--worker`) to the `implementer` persona instead of the read-only `architect` slot, while preserving existing defaults for non-one-shot and multi-worker launches.

### Changed
- **Version Bump (`0.2.47` → `0.2.48`)**: Bumped `@axiomantic/garden` to `0.2.48` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`, and `tests/test_garden.nim`.

## [0.2.47] - 2026-12-18

### Added
- **One-Shot Pi Launch Mode (`src/garden.nim`, `plugin/mcp/agent-tools.mjs`)**:
  - Added `--one-shot` and `--prompt <text>` flags to `garden launch` (and `oneShot` / `prompt` parameters on the `garden_launch` MCP tool), emitting `pi -p --no-session --approve ... --append-system-prompt <file> <prompt> </dev/null` for `pi` workers so headless one-shot workers exit cleanly and close their tmux windows upon completion, while leaving non-`pi` harnesses unchanged and exposing `one_shot` in `--json` output.
- **MCP Automatic Idle / TTL Worker Reaper (`plugin/mcp/worker-reaper.mjs`, `plugin/mcp/server.mjs`, `plugin/mcp/agent-tools.mjs`)**:
  - Added a cohesive `createWorkerReaper` lifecycle module wired into `createDashboardRuntime` and `garden_launch` / `garden_teardown` (with `idleTtlMinutes` per-launch override and `GARDEN_WORKER_IDLE_TTL_MINUTES` default of 30 minutes, `0` to disable), automatically reaping exited workers after boot grace or idle workers past TTL via `garden teardown --kill-tmux` while preserving active (`BUSY`/`WORKING`/`IN_PROGRESS`) workers and tolerating transient `rhizo who` failures.

### Changed
- **Version Bump (`0.2.46` → `0.2.47`)**: Bumped `@axiomantic/garden` to `0.2.47` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`, and `tests/test_garden.nim`.

## [0.2.46] - 2026-12-17

### Changed
- **Version Bump (`0.2.45` → `0.2.46`)**: Bumped `@axiomantic/garden` to `0.2.46` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`, and `tests/test_garden.nim`.

### Fixed
- **Pi Initial User Prompt Wording (`src/garden.nim`, `tests/test_garden.nim`)**:
  - Updated `buildTmuxSpawnCommand` for `pi` workers (`htPi`) to use `"Please begin your session and check in."` as the initial user turn instead of `"Execute your onboarding instructions now: register with Rhizo, announce WORKER_READY, and await tasks."`, preventing prompt-injection guards from flagging `"Execute your ... instructions now"`.

## [0.2.45] - 2026-12-17

### Changed
- **Version Bump (`0.2.44` → `0.2.45`)**: Bumped `@axiomantic/garden` to `0.2.45` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`, and `tests/test_garden.nim`.

### Fixed
- **Detached Tmux FD Inheritance Hang & `pi` System-Prompt Onboarding (`src/garden.nim`, `tests/test_garden.nim`)**:
  - Added `runDetachedTmuxCommand` in `src/garden.nim` to execute detached `tmux` spawn commands with stdin/stdout redirected to `/dev/null` and stderr captured via a temporary file (cleaned up in `finally:`), preventing newly forked `tmux` server daemons from inheriting open stdout/stderr pipe FDs and hanging `garden launch --tmux --json` or `garden_launch` MCP calls.
  - Updated `buildTmuxSpawnCommand` for `pi` workers (`htPi`) to pass the bootstrap prompt via `--append-system-prompt <promptFilePath>` with a clean onboarding user turn (`"Execute your onboarding instructions now: register with Rhizo, announce WORKER_READY, and await tasks."`), keeping bootstrap directives in the system prompt instead of tool-read output while leaving non-`pi` harnesses unchanged.

## [0.2.44] - 2026-12-17

### Added
- **Host-Side `garden_launch` & `garden_teardown` MCP Tools (`plugin/mcp/agent-tools.mjs`, `plugin/mcp/server.test.mjs`, `README.md`)**:
  - Added two model-visible MCP tools (`garden_launch` and `garden_teardown`) invoking `garden launch --tmux ... --json` and `garden teardown ... --json` strictly via `execFile` with `RHIZO_REDIS_URL` passthrough, harness allowlisting (`pi`, `claude`, `codex`, `opencode`, `generic`), bounded `workers` (`1..8`), and NUL/leading-`-` option-injection rejection.
- **Autonomous Pi Launch Options & Tmux Teardown Cleanup (`src/garden.nim`, `tests/test_garden.nim`)**:
  - Added `--tmux-session <name>`, `--provider <p>`, `--model <m>`, and `--skill <dir>` flags on `garden launch` (with `GARDEN_PI_PROVIDER`, `GARDEN_PI_MODEL`, and `GARDEN_PI_SKILL_DIR` env defaults), passing `--approve`, forwarding configured flags to `pi` tmux workers, and instructing ephemeral tmux `pi` workers to report completion, run `rhizo close`, and exit cleanly.
  - Added `--agent`/`--agents`, `--tmux-session`, `--kill-tmux`, and `--json` support to `garden teardown` so closing workers also terminates tmux pane process trees (`tmux list-panes` + `pkill -TERM -P` / `kill -TERM`) before `tmux kill-session` with zero orphaned `pi`/`rhizo` processes and without failing when tmux is not running.

### Changed
- **Version Bump (`0.2.43` → `0.2.44`)**: Bumped `@axiomantic/garden` to `0.2.44` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`, and `tests/test_garden.nim`.

### Fixed
- **Detached Tmux Session & Pre-Launch Worker Environment for `garden launch --tmux` (`src/garden.nim`, `tests/test_garden.nim`)**:
  - Fixed `garden launch --tmux` failing with `no server running` when invoked outside `$TMUX` (e.g., from host `garden-mcp` or Open WebUI) by creating a detached named session (`tmux new-session -d -s <session> ...` for the first worker, `tmux new-window -d -t <session> ...` for subsequent workers or existing sessions), executing live tmux launches before returning `--json`, and surfacing `tmux_session` in JSON output.
  - Prepended `env RHIZO_AGENT_NAME=<worker>` (and `RHIZO_REDIS_URL=<url>` when set) before the worker binary in tmux spawn commands so `pi` (`rhizo-ear.ts`) and other CLI workers bind to their assigned Rhizo handle at startup.

## [0.2.43] - 2026-12-17

### Added
- **Replacement-Disposition Gate & `CRIT-UNPURGED-LEGACY` Pillar 4 Enforcement (`skills/**`, `plugin/skills/**`, `SKILL.md`, `src/garden.nim`, `src/germinate.nim`, `tests/test_garden.nim`)**:
  - Added a **Superseded Legacy Inventory** requirement in Phase 0 Step 1, a mandatory plain-English **Replacement Disposition** question in Section `D` and Step 3 (defaulting to deleting replaced legacy code in the same change vs. temporary retention behind an explicit flag with a sown sunset seed vs. keeping both intentionally), and a locked `Replacement Disposition` field in the `PROBLEM FRAME PACKET` template in `skills/frame-problem/SKILL.md`.
  - Required a **Replacement Purge** checklist item in `implementation_plan.md` (`skills/plan-implementation/SKILL.md`) and a `Replacement Purge` bullet in Claim Bundle `## 2.6` across `skills/altitude-check/SKILL.md`, `skills/prune-changeset/SKILL.md`, `skills/dialectical-pump/SKILL.md`, `skills/dialectical-pump/references/audit_rubric.md`, `skills/orchestrate-swarm/SKILL.md`, `skills/garden/SKILL.md`, `SKILL.md`, `src/garden.nim`, and `src/germinate.nim`.
  - Formalized `CRIT-UNPURGED-LEGACY` under Gate C Pillar 4 (`vine audit reject --defect CRIT-UNPURGED-LEGACY ...`) whenever any `DELETE`-disposition legacy path, dual-write shim, or fallback remains in the diff or untouched in base files, synced all modified skills into `plugin/skills/**` and root `SKILL.md`, and folded prompt/skill assertions into `tests/test_garden.nim`.
- **Epic Changelog Queue & Assembly Ceremony (`src/garden.nim`, `src/germinate.nim`, `skills/**`, `plugin/skills/**`, `SKILL.md`, `tests/test_garden.nim`)**:
  - Updated worker, subagent, and germinate prompt templates (`generateWorkerPrompt`, `generateSubagentBrief`, `generateGerminatePrompt`) to instruct epic child-strand workers (`--parent epic/<slug>`) to record changelog entries via `vine changelog "<entry>" [--section <Added|Changed|Fixed>]` (auto-queueing to Redis without editing `CHANGELOG.md` on disk unless `--local` is explicitly directed) and instruct Lead Orchestrators to run `vine changelog --list --epic epic/<slug>`, `vine changelog --assemble --epic epic/<slug>`, and commit `CHANGELOG.md` before weaving `epic/<slug>` into `main` (enforced by `ExitGateEpicIntegration = 13`).
  - Documented the epic changelog queue and pre-weave assembly ceremony across `skills/orchestrate-swarm/SKILL.md`, `skills/orchestrate-swarm/references/sops.md`, `skills/plan-implementation/SKILL.md`, `skills/launch-workers/SKILL.md`, `skills/garden/SKILL.md`, byte-identical root `SKILL.md`, and synced `plugin/skills/**` copies, with prompt and skill parity assertions folded into `tests/test_garden.nim`.
- **Trellis `shared_paths`, Wave-Based Concurrency Scheduling & Merge-Reconciliation Audit Gates (`src/trellis.nim`, `src/garden.nim`, `src/germinate.nim`, `skills/**`, `plugin/skills/**`, `SKILL.md`)**:
  - Parsed `[ownership].shared_paths` from `vine.toml` / `.vine.toml` and added `--shared <globs>` to `garden trellis check`, permitting modified files matching declared `shared_paths` alongside `owned_paths` (preserving sealed-path precedence) and reporting declared `shared_paths` and non-fatal `shared_overlaps` in JSON/CLI output while failing on undeclared overlaps or out-of-bounds edits.
  - Folded wave-based concurrency scheduling (`--own` / `--shared` for parallel waves, `--depends-on` for serialized dependencies, and mandatory `vine sync` + Key 3 `git diff --cc` reconciliation on shared files) into `skills/plan-implementation/SKILL.md`.
  - Added the 3-line `Shared-File Reconciliation` disclosure inside Claim Bundle `## 2.6` and added `CRIT-SIBLING-CLOBBER` and `CRIT-SEMANTIC-CONFLICT` merge-reconciliation defect codes (verified via `vine audit inspect` `git diff --cc` and `upstream_commits_since_fork`) across Gate B/C prompts (`src/garden.nim`, `src/germinate.nim`) and synchronized skills (`skills/**`, `plugin/skills/**`, `SKILL.md`).

### Changed
- **Version Bump (`0.2.42` → `0.2.43`)**: Bumped `@axiomantic/garden` to `0.2.43` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`, and `tests/test_garden.nim`.

## [0.2.42] - 2026-12-17

### Added
- **Streamable HTTP MCP Transport & Rhizo/Garden/Vine Agent Tools (`plugin/mcp/http-transport.mjs`, `plugin/mcp/agent-tools.mjs`, `plugin/mcp/server.mjs`, `bin/garden-mcp.js`, `package.json`)**:
  - Added zero-dependency `node:http` Streamable HTTP MCP 2025-03-26 transport (`plugin/mcp/http-transport.mjs`) serving `/healthz` (unauthenticated), `POST /mcp` (JSON-RPC 2.0 single/batch, JSON and SSE `text/event-stream`, `202` notifications, `Mcp-Session-Id`, 1 MiB body limit), `DELETE /mcp` (`204`), `GET /mcp` (`405`), and optional constant-time Bearer token auth (`GARDEN_MCP_AUTH_TOKEN` / `MCP_AUTH_TOKEN` / `--auth-token`).
  - Added 14 model-visible MCP tools in `plugin/mcp/agent-tools.mjs` covering Rhizo (`rhizo_who`, `rhizo_send`, `rhizo_inbox`, `rhizo_enqueue`, `rhizo_status`, `rhizo_blackboard_get`, `rhizo_blackboard_set`), Garden (`garden_status`, `garden_plant`, `garden_roadmap`, `garden_germinate_status`, `garden_doctor`), and read-only Vine (`vine_status`, `vine_audit_inspect`) using strict `execFile` invocation and option-injection validation.
  - Added `bin/garden-mcp.js` (`garden-mcp` bin entry in `package.json`) and packaged MCP server modules under `files` for direct `npx -y -p @axiomantic/garden garden-mcp --http --port 3100` execution while keeping `stdio` as the default transport.
- **Structural Modularization & Cohesion Gates (`skills/**`, `plugin/skills/**`, `src/review.nim`, `src/garden.nim`, `src/germinate.nim`)**:
  - Added the 5 Structural Modularization Criteria, Placement Decision Rule, 3-Tier Evolving-Code Rule, Anti-Grab-Bag Rule, and symmetric `CRIT-MONOLITH-ACCRETION` defect code (paired with `CRIT-NARROW-BANDAID` and `CRIT-CONVOLUTED-BLOAT`, including the explicit non-contradiction boundary for cohesive sibling extraction) across `altitude-check`, `frame-problem`, `prune-changeset`, `dialectical-pump`, `plan-implementation`, `orchestrate-swarm`, `launch-workers`, `garden` (`SKILL.md`), and bundled `plugin/skills/` copies.
  - Added `Module Cohesion` and optional `Modularization Opportunities Spotted` disclosures to Claim Bundle Section 2.6 and worker/auditor prompt templates in `src/garden.nim` and `src/germinate.nim`.
  - Extended `src/review.nim` Wave 1 prompts (`reviewer-systems`, `reviewer-api-purge`, and `--audit` module shards) to flag multi-lifecycle monoliths, V1/V2 coexistence, and generic grab-bag modules (`utils`/`helpers`/`common`/`misc`) as sowable `garden plant` seeds, and updated Wave 2 triage checks with `CRIT-MONOLITH-ACCRETION` and the non-contradiction boundary.

### Changed
- **Polyform Template Upgrade (`v0.8.1` → `v0.9.0`)**: Switched dependency version updates to Renovate-only (`.github/renovate.json` with `rangeStrategy: "update-lockfile"` and grouped `**/*.nimble`, `github-actions`, and dev dependency rules), removed `.github/dependabot.yml` and `.github/workflows/dependabot-verify.yml`, and added `.github/workflows/renovate-verify.yml`.
- **Version Bump (`0.2.41` → `0.2.42`)**: Bumped `@axiomantic/garden` to `0.2.42` across `package.json`, `package-lock.json`, `garden.nimble`, `src/garden.nim`, `src/doctor.nim`, `plugin/plugin.json`, `plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`, and `tests/test_garden.nim`, and updated `@axiomantic/vine` dependency to `^0.2.35`.

## [0.2.41] - 2026-12-13

### Added
- **EEK Harness Detection & Localhost-Allowlisted Trace Links (`src/journal.nim`, `plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`)**:
  - Updated `detectJournalContext` in `src/journal.nim` to recognize `EEK_SESSION_ID` and `RHIZO_SESSION_ID` prefixed with `eek:` as harness `"EEK"`.
  - Added strict `validateLocalhostTraceUrl` allowlist (`http://127.0.0.1[:port]` and `http://localhost[:port]` only, rejecting credentials and non-localhost/non-HTTP schemes) in `plugin/mcp/server.mjs` and `plugin/mcp/dashboard.html`, surfacing validated `details.trace_url` values as `traceUrl` and rendering a `Trace` link button in the Garden Dashboard Journal tab while guarding `openExternalLink` to `http:`/`https:`.
- **Cross-Repo Integration & Shared-Parallelism Roadmaps (`docs/eek_integration_roadmap.md`, `docs/shared_parallelism_roadmap.md`, `ROADMAP.md`)**:
  - Added the EEK cross-repo integration roadmap (`docs/eek_integration_roadmap.md`) and shared-file parallelism & merge reconciliation roadmap (`docs/shared_parallelism_roadmap.md`, incorporating wave-based concurrency planning), and synchronized `ROADMAP.md` seed status (including marking EEK Wave A seeds `WOVEN` and cleaning up stale seeds).

### Changed
- **Polyform Template Upgrade (`v0.2.2` → `v0.8.1`)**: Adopted bounded Nim test suite execution (`garden.nimble` + `scripts/bounded_run.nim` + `just test-fast`), cross-workspace compiler caching and prefix-map normalization (`config.nims`, `.envrc`, `tests/config.nims`), Nimony strict check recipe (`just check-nimony`), branch protection ruleset tooling (`.github/rulesets/main-protection.json`, `scripts/protect_repo.py`), onboarding/template-update automation (`scripts/onboard.py`, `just finish-onboarding`, `just update-template`), and explicit-opt-in `.gitignore` hygiene while preserving all Garden customizations.
- **Logo Alignment & GitHub Plugin Install Docs (`plugin/assets/logo.svg`, `README.md`, `plugin/README.md`)**: Adjusted the `plugin/assets/logo.svg` stem (`M64 41V88`, `stroke-linecap="butt"`) to end flush at `y=88`, placed the logo above `# Garden` in `README.md`, and added `agy plugin install https://github.com/axiomantic/garden/tree/main/plugin` instructions to `README.md` and `plugin/README.md`.

### Tests
- Extended `tests/test_garden.nim` and `plugin/mcp/server.test.mjs` covering `EEK_SESSION_ID` / `eek:` harness detection in `detectJournalContext` and `validateLocalhostTraceUrl` / `traceUrl` rendering & scheme-guard behavior.

## [0.2.40] - 2026-12-11

### Added
- **Garden Dashboard Write Actions & Queue/DLQ Inspection (`plugin/mcp/monitor.lua`, `plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`)**:
  - Extended `plugin/mcp/monitor.lua` with bounded `SCAN` over `{pfx}queue:*` and `{pfx}leases:*` inspecting pending, inflight, and DLQ structures (`LLEN`, `ZCARD`, `LRANGE`) and returning `queues` (`{ queue, pending, inflight, dlq, dlq_items }`), surfaced with `queueItemCount` in `collectDashboardSnapshot` and conditional `Queues:` summary lines.
  - Added four app-only (`_meta.ui.visibility = ["app"]`) MCP write tools in `plugin/mcp/server.mjs`: `garden_close_worker`, `garden_send_message`, `garden_prune_strand` (refusing `SUBMITTED`, `AUDIT_RATIFIED`, `RATIFIED`, `READY_FOR_AUDIT`, and active on-disk strands), and atomic Lua-backed `garden_dlq_action` (`requeue` / `drop`).
  - Added quiet flat UI controls in `plugin/mcp/dashboard.html`: Worker `Send` inline message bar (with `@<project>` toggle) and 2-click `Close` confirmation, Strand `Prune` button (prunable/orphaned strands only; zero `Approve` or `Weave` actions), conditional `Queues (N)` tab with `Requeue` and 2-click `Drop` controls, and a dismissible inline feedback banner.
- **Global Event Journal & `garden journal` CLI (`src/journal.nim`, `src/garden.nim`, `src/release.nim`)**:
  - Added global JSONL journal module (`getJournalPath`, `appendJournalEntry`, `parseSinceDuration`, `readJournalEntries`) storing compact 1-line records at `GARDEN_JOURNAL_PATH` or `~/.local/share/garden/journal.jsonl` (guarded under `inProcessTest` unless `GARDEN_JOURNAL_PATH` or `GARDEN_JOURNAL_ENABLE` is set).
  - Added `garden journal [--project <p>] [--task <id>] [--agent <name>] [--event <type>] [--since <dur>] [--limit <n>] [--json]` with human-readable and JSON output, relative/ISO-8601/epoch `--since` parsing, and strict unknown-option exit `2`.
  - Emitted `seed_planted` in `doPlant` (`src/garden.nim`) and `release_bumped` in `doRelease` (`src/release.nim`, when applied cleanly).
- **Garden Dashboard Journal Tab (`plugin/mcp/server.mjs`, `plugin/mcp/dashboard.html`)**:
  - Exported `readJournalEntries` in `plugin/mcp/server.mjs` (tolerant JSONL parsing, newest-first up to 500 entries, URI enrichment for `transcriptUri`, `reportUri`, and `seedFileUri`), included `journal` and `journalCount` in `collectDashboardSnapshot` and `Journal: N entries` in text summaries, and updated `isAllowedReportPath` for journal and Antigravity transcript paths.
  - Added flat `Journal (N)` tab in `plugin/mcp/dashboard.html` with search/Project/Event filters, 8 toggleable sortable columns (`Time`, `Event`, `Project`, `Task`, `Agent`, `Auditor`, `Summary`, `Links`), and click-to-open links via `com.google.antigravity/toggle-aux-pane` with `garden_read_report` fallback.
- **Direct Redis TCP Client, Atomic `monitor.lua`, & Pub/Sub Event Waiter (`plugin/mcp/redis-client.mjs`, `plugin/mcp/monitor.lua`, `plugin/mcp/server.mjs`)**:
  - Added pure-Node (`node:net`, `node:crypto`) RESP2 TCP client and `PSUBSCRIBE` subscriber resolving Rhizo Redis URL/prefix precedence with `EVALSHA`/`NOSCRIPT`->`EVAL` fallback and bounded reconnect backoff.
  - Added atomic `plugin/mcp/monitor.lua` returning live Rhizo agents and Vine strands in a single Redis round-trip without spawning subprocesses.
  - Added `garden_wait_event` long-poll tool backed by Redis Pub/Sub (`events:monitor`, `notify:*`, `task_events`, `leader:*`), worker `agentType`/`conversationUri`/`transcriptUri` enrichment, strand/report/seed transcript correlation, project doc links (`ROADMAP.md`, `CHANGELOG.md`, `AGENTS.md`), and fixed `openSeedCount` excluding `WOVEN`, `HARVESTED`, `BLOOMED`, `COMPLETED`, and `DONE` seeds.
- **Antigravity Plugin & SEP-1865 MCP App Dashboard (`plugin/`, `scripts/sync_plugin_skills.sh`, `.github/workflows/ci.yml`)**:
  - Added marketplace-ready Antigravity plugin (`plugin/plugin.json`, `plugin/assets/logo.svg`, `plugin/README.md`, `plugin/mcp_config.json`) configuring the `garden` server via `${PLUGIN_ROOT}/mcp/server.mjs`.
  - Added zero-dependency Node ESM MCP App server (`plugin/mcp/server.mjs`) implementing stdio JSON-RPC 2.0 (`garden_dashboard` with `aux_pane`/`global` entrypoints, app-only `garden_refresh_state`, and path-jailed `garden_read_report` under `/tmp/vine-*` and `/tmp/garden-*`) and serving `ui://garden/dashboard.html` (`text/html;profile=mcp-app`).
  - Added self-contained SEP-1865 dashboard UI (`plugin/mcp/dashboard.html`) with theme-adaptive host CSS variables, XSS-safe DOM rendering, live refresh/auto-refresh toggle, Strands/Workers/Seeds/Reports views, and an inline Markdown report viewer drawer.
  - Added `scripts/sync_plugin_skills.sh` and bundled dereferenced Triad skills (`plugin/skills/` covering all Garden skills plus `rhizo` and `vine`).
  - Added `plugin/mcp/server.test.mjs` (`node --test`) and wired Node.js setup + `node --test plugin/mcp/server.test.mjs` into `.github/workflows/ci.yml`.
- **Triad Diagnostics (`garden doctor`, `src/doctor.nim`, `src/garden.nim`)**:
  - Added read-only health diagnostics across Redis connectivity (`rhizo ping`), installed binary versions (`garden`, `rhizo`, `vine`, `rift`), `AGENTS.md` guide blocks and version parity, active/orphaned Vine strands (`vine list --json`), and active/stale Rhizo handles (`rhizo who --all --json`), plus safe `--fix` repairs (guide re-installs and `rhizo sweep`) and `--json` output.
- **Cross-File Release Parity & Version Bump (`garden release`, `src/release.nim`, `src/garden.nim`)**:
  - Added `garden release <version> [--check] [--allow-dirty] [--dir <path>] [--json]` normalizing `X.Y.Z` / `vX.Y.Z`, enforcing clean git working tree checks, dynamically discovering `*.nimble`, `package.json`, `package-lock.json`, `src/*.nim` package version constants (excluding `GuideVersion`), and `CHANGELOG.md`, and atomically bumping versions while promoting `## [Unreleased]` to `## [<version>] - YYYY-MM-DD` (UTC).
- **Session Handoff Brief (`garden status --handoff`, `src/garden.nim`)**:
  - Added `--handoff` (with `--project-dir` and `--json` support) to `doStatus` emitting a compact handoff brief with canonical root, orchestrator leader lease (`rhizo leader status`), active strands (`vine list --json`), open seeds (`.garden/seeds`), and discovered `/tmp/vine-<project>/*/` gate/audit report paths.

### Changed
- **Marketplace Plugin Copy, Metadata, and Search Keywords (`plugin/plugin.json`, `plugin/README.md`, `package.json`)**:
  - Updated `plugin/plugin.json` metadata (`author` object, `homepage`, Marketplace `description`, and concise `suggestedPrompts`), rewrote `plugin/README.md` with Marketplace feature/architecture/skill documentation, and expanded `package.json` `keywords` for multi-agent orchestration and supported coding harnesses.
- **Modularized Oversized Skill References (`SKILL.md`, `skills/garden/`, `skills/orchestrate-swarm/`, `skills/dialectical-pump/`, `plugin/skills/`, `scripts/sync_plugin_skills.sh`)**:
  - Split `skills/garden/SKILL.md` (and identical root `SKILL.md`), `skills/orchestrate-swarm/SKILL.md`, and `skills/dialectical-pump/SKILL.md` into concise `< 22,000`-byte `SKILL.md` entrypoints backed by `references/` documents (`ceremony_phases.md`, `wism_and_invariants.md`, `configuration.md`; `wism.md`, `sops.md`; `stage_templates.md`, `audit_rubric.md`) with zero lost content.
  - Updated `scripts/sync_plugin_skills.sh` summary output and synced updated Garden, `rhizo`, and `vine` skills plus `references/` into `plugin/skills/` so `agy plugin validate plugin --strict` passes with zero warnings or errors.
  - Excluded Vine strands whose `canonical_repo` or `strand_path` resides in OS temp directories (`/var/folders/`, `/private/var/folders/`, `/tmp/`, `/private/tmp/`, `os.tmpdir()`) from `garden_dashboard` snapshots via `isTempWorkspacePath`, emitted `canonical_repo` in `plugin/mcp/monitor.lua`, and sorted remaining strands newest `updated_at` / `created_at` descending (`plugin/mcp/server.mjs`, `plugin/mcp/server.test.mjs`).
  - Replaced card-grid layout and auto-refresh polling in `plugin/mcp/dashboard.html` with a flat hairline-bordered **Garden Dashboard** UI (`Workers`, `Strands`, `Seeds`, `Reports` tabs), per-instance in-memory filter/sort/column-toggle state, `garden_wait_event` live updates, `ui/open-link` repo links, and `com.google.antigravity/toggle-aux-pane` click-to-open transcript/report/seed integration.
- **Cross-Repo Guide Sync (`AGENTS.md`)**: Synced embedded Rhizo (`v2.1`) and Vine (`v1.9`) guide blocks via `rhizo guide install`, `vine guide install`, and `garden guide install`.
- **Decoupled `ROADMAP.md` Auto-Mutation (`src/garden.nim`, `src/review.nim`, `skills/garden/SKILL.md`, `SKILL.md`)**:
  - Removed automatic `ROADMAP.md` disk rewrites from `doPlant` (`garden plant`) and `sowReviewFindings` (`garden review --sow`); `garden roadmap --write` / `--sync` remains the explicit generator.
- **Layer-Scoped `AGENTS.md` Guide & Ceremony Tiers (`src/guide.nim`, `AGENTS.md`, `skills/garden/SKILL.md`, `SKILL.md`)**:
  - Bumped `GuideVersion*` from `v2.8` to `v2.9`, tightened `CanonicalGuideContent*` to Layer 3 invariants without duplicating Rhizo/Vine rules, and documented explicit Ceremony Tiers (`light`, `standard`, `epic/trellis`).
- **CI/Release Platform Scope (`.github/workflows/ci.yml`, `.github/workflows/release.yml`, `README.md`)**:
  - Removed `windows-latest` / `build-windows` jobs from CI and Release workflows and documented macOS/Linux CI-tested status in `README.md`.
- **Phase 0 Walkthrough Cadence (`skills/frame-problem/SKILL.md`, `plugin/skills/frame-problem/SKILL.md`)**:
  - Required a standalone walkthrough turn before invoking `ask_question` during Phase 0 problem framing.

### Tests
- Extended `tests/test_garden.nim` and `plugin/mcp/server.test.mjs` covering `garden doctor --json` (`--fix` and Redis failure negative control), `garden release` (`--check`, atomic fixture bump, dirty-tree rejection, invalid semver), `garden journal` CLI filtering/`parseSinceDuration`/`seed_planted`/`release_bumped`, `readJournalEntries` URI enrichment and Dashboard `Journal` tab checks, decoupled `ROADMAP.md` on `garden plant` and `garden review --sow`, `garden status --handoff`, Guide `v2.9` Ceremony Tiers, and `monitor.lua` queue/DLQ discovery, write-action validation/strand protection, and live Redis `garden_dlq_action` / `garden_prune_strand` flows.

## [0.2.39] - 2026-12-11

### Added
- **Operator Turn-Yield Status & `Logs:` Format (`skills/orchestrate-swarm/SKILL.md`, `SKILL.md`, `skills/garden/SKILL.md`, `src/guide.nim`, `AGENTS.md`, `src/garden.nim`)**:
  - Added the `Operator Status Update & \`Logs:\` Format` specification across `skills/orchestrate-swarm/SKILL.md`, `SKILL.md` / `skills/garden/SKILL.md`, `CanonicalGuideContent` (`src/guide.nim`), and `AGENTS.md` (clickable `[@agent](conversation://<uuid>)` and `[file:line](file:///...)` links, 1-line bulleted findings/tasks, and a single `Logs:` footer linking observed report/log/transcript files).
  - Added `REPORT_PATH: <gate_or_audit_report_path_or_none>` to `generateSubagentBrief` (`src/garden.nim`) referencing persistent Markdown `gate_report_path` / `audit_report_path` outputs.
- **Polyglot Review Grouping, `Module Group Rollup` & Opt-In `--graph` (`src/review.nim`, `src/garden.nim`, `skills/frame-problem/SKILL.md`)**:
  - Generalized `classifyModuleGroup` and `findPairedTests` (`src/review.nim`) across `.nim`, `.py`, `.ts`, `.tsx`, `.js`, `.jsx`, `.mjs`, `.cjs`, `.mts`, `.cts`, `.rs`, and `.go` under `src/`, `lib/`, `app/`, `pkg/`, `cmd/`, co-located test files, and `tests/` / `test/` / `__tests__/`.
  - Added `## Module Group Rollup` before `## Coverage Matrix` in `buildReviewReportMarkdown`, plus opt-in `includeGraph` / `--graph` emitting a deterministic Mermaid `flowchart LR` under `## Diff Group Graph` (omitted by default).
  - Added the optional `<= 8`-node Mermaid diagram rule to `skills/frame-problem/SKILL.md` Section `B`.
- **Post-Seam Changeset Minimalism & Hygiene Gate (`skills/prune-changeset/SKILL.md`)**:
  - Added `skills/prune-changeset/SKILL.md` defining the post-seam minimalism gate orthogonal to `altitude-check` across 5 structural lenses (`CRIT-INVENTED-PATTERN` base-sibling idiom conformity, `CRIT-UNNECESSARY-HUNK` 4-step hunk necessity with the **Audit-Resolution Guard**, `CRIT-SIDE-EFFECT-BLOAT` zero pre-locking/hot-path log spam/redundant wrapper state, `CRIT-TEST-BLOAT` existing test-suite folding & structural equality without cartesian matrices, and `CRIT-HYGIENE-DRIFT` ceremony-tag scrubbing, sibling `git merge-tree --write-tree` guard, and explicit `git add <file>` staging) enforced at Gate B pre-submit self-prune, Gate C Key 3 audit, and `garden review` Wave 1 / Wave 2 `Gate 4` (plus standalone `Ranked Simplification Opportunities` + `Before vs. After` summaries).
- **Phase 0 Pre-Build Problem Framing (`skills/frame-problem/SKILL.md`) & Three-Checkpoint Altitude Gate (`skills/altitude-check/SKILL.md`)**:
  - Added `skills/frame-problem/SKILL.md` implementing Phase 0 pre-build premise auditing against `HEAD` via repository-native evidence sources (`.garden/seeds/*.toml`, `ROADMAP.md`, `docs/`, AST/call-chain traces, `git log`/`git blame` provenance, `garden trellis discover`), ISO 24495-1:2023 plain-English briefs, the 5-Item Semantic Question Checklist, `A0, A–D` walkthrough (including the 5-row Fact & Failure Matrix and 4-Trap Promise Check), 1-question-at-a-time Q1 `A0` alignment, and Problem Frame Packet binding into downstream gates (with an explicit 1-line doc/cosmetic bypass).
  - Added `skills/altitude-check/SKILL.md` defining the Zoom Out -> Zoom In -> Balanced Equilibrium framing gate across Checkpoint 1 (`frame-problem` Phase 0), Checkpoint 2 (`Gate A` design/spec/addendum review via `CRIT-WRONG-ALTITUDE`: `CRIT-NARROW-BANDAID` | `CRIT-CONVOLUTED-BLOAT`), and Checkpoint 3 (`Gate B` Claim Bundle `Altitude Framing` disclosure + `Gate C` Key 3 adversarial audit alongside Pillar 6).

### Changed
- **Integrated `prune-changeset` Across Garden Skills, Guide, Prompts, `garden review` & Tests (`skills/*/SKILL.md`, `SKILL.md`, `src/guide.nim`, `AGENTS.md`, `src/garden.nim`, `src/germinate.nim`, `src/review.nim`, `README.md`, `docs/ceremony_lifecycle.md`, `tests/test_garden.nim`)**:
  - Integrated `prune-changeset` across `skills/garden/SKILL.md` (synced byte-identical to root `SKILL.md`), `skills/dialectical-pump/SKILL.md` (`## 2.6. Altitude Framing & Changeset Minimalism` + Pre-Submit Checklist + Gate C Pillar 6 check), `skills/orchestrate-swarm/SKILL.md`, `skills/plan-implementation/SKILL.md`, `skills/launch-workers/SKILL.md`, `skills/altitude-check/SKILL.md`, `README.md` (`The 8 Core Skills (+ Master Entrypoint)` / `9 Garden skills`), and `docs/ceremony_lifecycle.md`.
  - Updated `CanonicalGuideContent` in `src/guide.nim` (re-synced into `AGENTS.md`), `loadSwarmConfig` / `generateWorkerPrompt` / `generateSubagentBrief` (`src/garden.nim`), `generateGerminatePrompt` (`src/germinate.nim`), and Wave 1 / Wave 2 `Gate 4` instructions (`src/review.nim`) to enforce the 5 Minimalism Lenses, explicit `git add <file>` staging, and the Audit-Resolution Guard.
  - Extended `tests/test_garden.nim` to verify `skills/prune-changeset/SKILL.md` structure, cross-skill/guide/prompt/`garden review` integration, and zero leaked external tokens (including expanded negative-control tokens).
- **Integrated `frame-problem` & `altitude-check` Across Garden Skills, Guide, Prompts & Tests (`skills/*/SKILL.md`, `SKILL.md`, `src/guide.nim`, `AGENTS.md`, `src/germinate.nim`, `src/garden.nim`, `README.md`, `docs/ceremony_lifecycle.md`, `tests/test_garden.nim`)**:
  - Integrated Phase 0 `frame-problem` and Checkpoints 1–3 `altitude-check` across `skills/garden/SKILL.md` (synced byte-identical to root `SKILL.md`), `skills/dialectical-pump/SKILL.md`, `skills/orchestrate-swarm/SKILL.md`, `skills/plan-implementation/SKILL.md`, `skills/launch-workers/SKILL.md`, `README.md`, and `docs/ceremony_lifecycle.md`.
  - Updated `CanonicalGuideContent` in `src/guide.nim` (re-synced into `AGENTS.md` via `garden guide install`), `generateGerminatePrompt` (`src/germinate.nim`), and `loadSwarmConfig` / `generateWorkerPrompt` / `generateSubagentBrief` (`src/garden.nim`) so Gate A (`CRIT-WRONG-ALTITUDE`), Gate B (`Altitude Framing` Claim Bundle disclosure), and Gate C (`CRIT-NARROW-BANDAID` / `CRIT-CONVOLUTED-BLOAT`) propagate automatically to all workers and auditors.
  - Added unit and scrub-verification coverage in `tests/test_garden.nim` verifying skill structure, downstream skill/guide/prompt integration, and zero leaked external project/tracker tokens.
- **Release Bump to `0.2.39` (`garden.nimble`, `package.json`, `package-lock.json`, `src/garden.nim`, `tests/test_garden.nim`)**:
  - Bumped `@axiomantic/garden` release version to `0.2.39`.

## [0.2.38] - 2026-12-10

### Fixed
- **Windows Trellis CI Portability (`src/trellis.nim`, `tests/test_trellis.nim`)**:
  - Updated `PlainJsBuildCmd*` (`src/trellis.nim`) to wrap the `node -e` script in outer double quotes (`"..."`) with single-quoted JS string literals (`'...'`), removing backticks, `$`, and `</dev/null` so plain JavaScript syntax checking executes identically under POSIX `/bin/sh -c` and Windows `cmd.exe /c` (`poEvalCommand`).
  - Updated `cleanEnvPrefixCmd()` in `tests/test_trellis.nim` to return `""` when `defined(windows)` and added explicit `try`/`finally` save, `delEnv`, and restore handling for `RHIZO_AGENT_NAME`, `VINE_AGENT_NAME`, `RHIZO_AGENT_ID`, `RHIZO_SESSION_ID`, and `ANTIGRAVITY_CONVERSATION_ID` inside the Trellis end-to-end integration test so Windows never invokes `env -u`.
  - Updated the restricted-`PATH` test in `tests/test_trellis.nim` to emit `mypy.cmd` (`@echo off\r\nexit /b 0\r\n`) on Windows so `os.findExe("mypy")` resolves via `PATHEXT`, while retaining executable `mypy` on POSIX.
  - Replaced single-quoted `git config` arguments in `tests/test_trellis.nim` with `quoteShell(...)` so `git config user.email` and `git config user.name` succeed under Windows `cmd.exe`.

### Changed
- **Release Bump to `0.2.38` (`garden.nimble`, `package.json`, `package-lock.json`, `src/garden.nim`, `tests/test_garden.nim`)**:
  - Bumped `@axiomantic/garden` release version to `0.2.38`.

## [0.2.37] - 2026-12-10

### Added
- **Polyglot Contract-First Trellis Capability Discovery & Verification (`src/trellis.nim`, `garden trellis`, `tests/test_trellis.nim`)**:
  - Added `src/trellis.nim` exporting `ContractCapabilities`, `toJson`, `discoverContractCapabilities`, `initTrellisVineConfig`, `formatTrellisGuidanceSection`, `resolveGardenContractFirst`, `resolveVineExe`, `PlainJsBuildCmd`, and `doTrellis` supporting `garden trellis discover`, `garden trellis init`, `garden trellis check`, and `garden trellis status` (with `--dir`, `--force`, `--task`, `--base`, `--seal`, `--own`, `--skeleton`, `--json`, `--help`, and strict unknown-flag exit `2`).
  - Implemented deterministic 4-layer capability discovery across `vine.toml` / `.vine.toml` overrides (Layer 1), polyglot manifests, lockfiles, and declared monorepo workspaces (`package.json` `workspaces`, `pnpm-workspace.yaml`, `Cargo.toml` `[workspace].members`, `go.work`) for Nim, Python (`uv`/`poetry`/`pip`, `pydantic`/`msgspec`/`attrs`/`marshmallow`/`beartype`/`typing.Protocol`, `mypy`/`pyright`/`compileall`, `pytest`/`unittest`), TypeScript/JavaScript (`typescript`/`tsconfig.json` and non-stdin recursive `node --check` on `.js`/`.mjs`/`.cjs` files, `zod`/`valibot`/`typebox`/`io-ts`/`arktype`, `vitest`/`jest`/`node --test`), Rust, and Go (Layer 2), CI/build script extraction (Layer 3), and local toolchain binary resolution via `os.findExe` / `resolveVineExe` (Layer 4).
  - Implemented `initTrellisVineConfig` to scaffold new `vine.toml` files or merge missing `[verification]` / `[contracts]` settings in-place while preserving existing `[project]`, `[strand]`, and `[ownership]` sections, and wired `garden trellis check` into `vine gate` (`--skeleton` / `--seal` / `--own`) and `vine collisions --json`.
  - Added `tests/test_trellis.nim` and registered it in `garden.nimble` covering all 6 polyglot stacks, declared monorepo workspaces, plain-JS non-stdin syntax verification, Layer 1+3+4 precedence with deterministic restricted-`PATH` controls, exact `vine.toml` merge & `--force` overwrite, `[swarm].contract_first = false` / `--no-trellis` negative controls across `init`/`germinate`/`prompts`/`launch`/`status`, and end-to-end `vine submit --skeleton` Red Mirage (`exit 12`) & sibling `--own` collision (`exit 9`) checks against real isolated Git + Vine repositories.

### Changed
- **Contract-First Trellis Default Mode Across Ceremonies, Prompts, Guides & Skills (`src/garden.nim`, `src/germinate.nim`, `src/guide.nim`, `AGENTS.md`, `skills/*/SKILL.md`, `SKILL.md`, `docs/cli_reference.md`, `tests/test_garden.nim`)**:
  - Enabled Contract-First Trellis by default (`contract_first = true`, opt-out via `--no-trellis` or `[swarm] contract_first = false` for trivial single-file tweaks) across `garden init`, `garden germinate <dispatch|prompt|inline|status>`, `garden prompts`, `garden launch`, and `garden status`.
  - Bumped `GuideVersion` from `v2.7` to `v2.8`, synced `AGENTS.md` via `garden guide install AGENTS.md`, and updated `skills/garden/SKILL.md` (with byte-identical root `SKILL.md`), `skills/dialectical-pump/SKILL.md`, `skills/plan-implementation/SKILL.md`, `skills/orchestrate-swarm/SKILL.md`, and `docs/cli_reference.md` to mandate Stage 1.5 capability discovery, Stage 3.5 Contract Skeleton Strands on `epic/<slug>` (`vine submit --skeleton --seal`), disjoint `--own` ownership globs, and Contract Immutability.
- **Release Alignment & Guide Sync (`AGENTS.md`, `garden.nimble`, `package.json`, `package-lock.json`, `src/garden.nim`, `tests/test_garden.nim`)**:
  - Synced cross-installed guide blocks in `AGENTS.md` (`VINE GUIDE [v1.8]` updated; `RHIZO GUIDE [v2.0]` and `GARDEN GUIDE [v2.8]` verified).
  - Bumped release version to `0.2.37` across `garden.nimble`, `package.json`, `package-lock.json`, `src/garden.nim`, and `tests/test_garden.nim`.

## [0.2.36] - 2026-12-03

### Fixed
- **Windows `garden review` Git Process Invocation, Path Normalization & Test Initialization (`src/review.nim`, `tests/test_garden.nim`, `tests/test_review.nim`)**:
  - Replaced `execShellCmdEx(cmd)` with `execCmdEx(cmd)` in `runGit*` (`src/review.nim`) so Windows invokes `git` directly via `CreateProcessW` instead of `cmd.exe /c`, preventing `cmd.exe` from stripping `^` from `HEAD^{commit}` or expanding `%` tokens.
  - Applied `normalizedPath` to `outPath` in `buildReviewPlan*` (`src/review.nim`) so `--write` relative paths (e.g., `reports/review-out.md`) canonicalize directory separators cleanly without mixed `/` and `\` on Windows.
  - Replaced the `&&`-chained `execCmdEx(...)` call in `tests/test_garden.nim` with a sequential loop over discrete `git -C` commands (plus `core.autocrlf false`), added `core.autocrlf false` to `initTestGitRepo` (`tests/test_review.nim`), and added a `normalizedPath(writtenPath)` invariant check in `--write` tests (`tests/test_review.nim`).

### Changed
- **Release Bump to `0.2.36` (`src/garden.nim`, `garden.nimble`, `package.json`, `package-lock.json`, `tests/test_garden.nim`)**:
  - Updated `GardenVersion` and package manifests to `0.2.36`.

## [0.2.35] - 2026-12-03

### Added
- **Two-Wave Adversarial Review & 5-Gate Meta-Triage Ceremony (`garden review`, `src/review.nim`, `src/garden.nim`, `src/guide.nim`, `AGENTS.md`, `skills/garden/SKILL.md`, `SKILL.md`, `skills/orchestrate-swarm/SKILL.md`, `docs/cli_reference.md`, `garden.nimble`, `tests/test_garden.nim`, `tests/test_review.nim`)**:
  - Added `src/review.nim` (`ReviewMode`, `ReviewStrategy`, `CoverageUnit`, `ReviewerAssignment`, `ReviewPlan`, `resolveDiffBase`, `collectDiffCoverage`, `collectAuditCoverage`, `resolveReviewStrategy`, `buildReviewPlan`, `doReview`) and wired `garden review` into `src/garden.nim` with full `--help`, `--json`, `--subagent`, `--tmux`, `--force-prompts`, `--inline`, `--write`, and `--sow` support.
  - Implemented deterministic base resolution (`range-target` -> `--base` -> `@{upstream}` -> `refs/remotes/origin/HEAD` -> `origin/main` / `origin/master` / `main` / `master` -> `HEAD~1`), unified diff hunk extraction (with non-double-counting `--uncommitted` merging), and `git ls-files` audit coverage paired with `tests/test_<stem>*.nim`.
  - Enforced Pillar 6 Anti-Heuristic structural strategy dispatch (`rmDiff` defaults to `rsMultiLens` across 100% of hunks; `rmAudit` defaults to `rsSharded` across disjoint `moduleGroup`s + repo-wide Green-Mirage verifier) with zero magic line/file count thresholds.
  - Synthesized Wave 2 `@meta-reviewer` enforcing all 5 Empirical Triage Gates (`Gate 1` Ground-Truth, `Gate 2` Live Call-Graph Reachability, `Gate 3` Realistic Scale, `Gate 4` Minimal-Fix/Zero-API-Creep, `Gate 5` First-Do-No-Harm & Pillar 6 Anti-Heuristic) and 4-bucket disposition scorecard (`KEEP_HIGH_VALUE`, `REWRITE_FIX`, `DROP_FALSE_POSITIVE`, `DROP_BLOAT`), writing Markdown-only artifacts under `/tmp/garden-<project>/review/` (zero on-disk JSON).

### Changed
- **Test Script Alignment (`package.json`, `garden.nimble`)**:
  - Updated `package.json` `"test"` script to `"nimble test"` (removing the obsolete `tests/test_riders.js` invocation) and added `tests/test_review.nim` to `garden.nimble`.

## [0.2.34] - 2026-11-30

### Changed
- **Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene) (`src/garden.nim`, `src/guide.nim`, `AGENTS.md`, `skills/*/SKILL.md`, `SKILL.md`, `README.md`, `docs/ceremony_lifecycle.md`, `docs/rfc_orchestrator_handoff_and_subagent_workers.md`, `tests/test_garden.nim`)**:
  - Enforced the **Fresh Subagent Per Task** policy in `subagents` orchestration mode: never reuse a subagent across different tasks or different Key 3 strand audits; always spawn a fresh drillable subagent (`invoke_subagent`) with a fresh `rhizo name` per task and per Key 3 audit to keep context small and unpolluted.
  - Restricted `send_message` strictly to same-task follow-ups (e.g., mid-task clarification or Key 3 Delta Re-Pump on that exact rejected strand) and required closing completed subagent handles via `rhizo close <name>`.
  - Clarified across `CanonicalGuideContent` (`Task-Scoped Drillable Subagents`), `AGENTS.md`, skills, `README.md`, `docs/ceremony_lifecycle.md`, and `docs/rfc_orchestrator_handoff_and_subagent_workers.md` that `rhizo who --all --json` active-fleet reuse / fast-path applies only to standing top-level/`tmux` sessions (`prompts`/`tmux` mode), and updated `doPrompts` so `resolvedMode == "subagents"` (as well as `--subagent`/`--task`) never triggers fast-path and always emits `--- SUBAGENT BRIEF` blocks in `--inline` mode.
- **Release Alignment & Guide Sync (`AGENTS.md`, `garden.nimble`, `package.json`, `package-lock.json`, `src/garden.nim`, `tests/test_garden.nim`)**:
  - Synced cross-installed Rhizo (`[v2.0]`), Vine (`[v1.8]`), and Garden (`[v2.7]`) guide blocks in `AGENTS.md`.
  - Bumped release version to `0.2.34` across `garden.nimble`, `package.json`, `package-lock.json`, `src/garden.nim`, and `tests/test_garden.nim`.

## [0.2.33] - 2026-11-30

### Changed
- **3-Checkpoint Anti-Heuristic Quality Gate & Six-Pillar Audit (`src/garden.nim`, `src/germinate.nim`, `src/guide.nim`, `skills/*/SKILL.md`, `SKILL.md`, `AGENTS.md`, `tests/test_garden.nim`)**:
  - Replaced static word-matching defeat-device rules with the **3-Checkpoint Anti-Heuristic Quality Gate**: **Gate A** (Design/Task-Spec/Addendum Anti-Heuristic Gate, `CRIT-HEURISTIC-SPEC`), **Gate B** (Worker Decision-Mechanism Disclosure in Claim Bundle Section 2.5), and **Gate C** (Key 3 **Pillar 6: Anti-Heuristic & Non-Arbitrary Decision Logic**, strictly overriding Pillar 3 Literal Fidelity via `CRIT-HEURISTIC-SPEC` / `CRIT-HEURISTIC-HANDWAVE`).
  - Updated `synthesizeSwarmConfig`, `generateWorkerPrompt`, `generateSubagentBrief` (`src/garden.nim`), `generateGerminatePrompt` (`src/germinate.nim`), `CanonicalGuideContent` (`src/guide.nim`), `AGENTS.md`, `skills/garden/SKILL.md`, `SKILL.md`, `skills/dialectical-pump/SKILL.md`, `skills/plan-implementation/SKILL.md`, `skills/orchestrate-swarm/SKILL.md`, `skills/launch-workers/SKILL.md`, and `tests/test_garden.nim`.

## [0.2.32] - 2026-11-28

### Changed
- **Pre-Submit Auditor Registration & Canonical Trunk `ROADMAP.md` SOP (`skills/garden/SKILL.md`, `SKILL.md`, `skills/orchestrate-swarm/SKILL.md`)**:
  - Documented the **Pre-Submit Auditor Registration Invariant** and **Zero-`--force` Late-Auditor Recovery** across Phase 2 bootstrap and SOP 1/SOP 3: `@auditor` must register via `rhizo open <auditor_id> --tags "<project>,auditor"` before workers run `vine submit` so per-auditor `audit_ticket_hash:<agent_id>` tickets mint on `STRAND_SUBMITTED` delivery (manual `rhizo send` does not mint tickets; late registration recovers by re-running `vine submit` or dispatching an updated post-registration `STRAND_SUBMITTED` ticket, never `--force`).
  - Documented the **Canonical Trunk `ROADMAP.md` Handling Rule** under `garden plant` and SOP 1/SOP 3: both `garden plant` and `rhizo task create` (`autoSowGardenTask`) auto-mutate `ROADMAP.md` and `.garden/seeds/<id>.toml`, so the Lead Orchestrator must commit updated `ROADMAP.md` (and tracked seeds) on `main` before `vine new` or `vine weave` and harvest post-weave `ROADMAP.md` updates exclusively in the Lead Orchestrator (never delegated to `@auditor`).

## [0.2.31] - 2026-11-18

### Added
- **Capability-Aware Harness Execution Defaults (`src/garden.nim`, `src/guide.nim`, `skills/`, `SKILL.md`, `docs/`, `tests/test_garden.nim`)**:
  - Replaced the blanket subagent and tmux prohibition with capability-aware harness execution resolution (`execution_mode = "auto"`, `"subagents"`, `"tmux"`, `"prompts"`):
    - **Antigravity IDE & OpenCode Desktop**: Default to persistent drillable subagents (`subagents`) via `garden prompts --subagent --task <id> --json` and `/tmp/garden-<project>/subagent-<worker>.md` briefs, preserving unique Rhizo identity, explicit `--agent <name>`, 1:1 Vine strand isolation (`vine new`), `vine submit`, and independent Key 3 adversarial audit.
    - **Codex CLI (`tmux`) & opt-in CLI harnesses**: Support automated `tmux` window spawning via `garden launch --tmux` (with `--dry-run` inspection) pointing each pane at `/tmp/garden-<project>/<worker>.md`.
    - **Codex Desktop & non-`tmux` CLI**: Default to 10-backtick Prompt Cards (`prompts`) in `/tmp/garden-<project>/`.
  - Added `--mode`, `--subagent`/`--subagents`, `--tmux`, `--task`, and `--dry-run` flags to `garden prompts` and `garden launch`, `execution_mode = "auto"` scaffolding in `garden init` (`garden.toml`), and unit/integration tests in `tests/test_garden.nim`.

### Changed
- **100% In-Process Nim Test Migration (`tests/config.nims`, `tests/test_helpers.nim`, `tests/*.nim`, `src/garden.nim`, `src/update.nim`, `justfile`)**:
  - Parameterized `main*(customParams, useCustomParams)` and introduced `-d:inProcessTest` `CliExitError`/`testQuit` with split stdout/stderr capture (`captureIo*`, `captureRet*`, `runGardenInProcess*`), migrating all CLI and npm bin rider checks (`tests/test_riders.js` removed) into native Nim suites executed via `nimble test`.

### Fixed
- **Deep Code-Review Hardening (`src/garden.nim`, `src/seed.nim`, `src/roadmap.nim`, `src/germinate.nim`)**:
  - Updated `garden repurpose` to require exact agent/role matching, tightened `seed` ID sanitization against path traversal, and hardened `roadmap` season ordering and corrupted TOML/JSON resilience.
- **Role Tags and File Paths in Prompts Summary (`src/garden.nim`, `garden.nimble`, `tests/test_garden.nim`)**:
  - Emitted `(@<roleSlug>)` and role prompt card file paths (`Role File: .../<roleSlug>-<name>.md`) in `garden prompts` and `garden launch` summary output, restoring role visibility and fixing CI prompt filter assertions across all OSes.
  - Added `tests/test_roadmap.nim` execution to `nimble test` in `garden.nimble` for full test suite parity with `npm test`.

## [0.2.30] - 2026-11-11

### Added
- **Decouple Triad Roles from Unique Listener IDs (`src/garden.nim`, `src/seed.nim`, `src/germinate.nim`, `skills/`, `SKILL.md`, `docs/`, `tests/test_garden.nim`)**:
  - Decoupled Triad roles (`architect`, `auditor`, `implementer`) from unique session listener IDs (`agent_id` / `name`).
  - Added atomic allocation of unique collision-free listener codenames via `rhizo name <project>` (with deterministic lexicon fallback), keeping Triad titles strictly as `role`, `role_slug`, and capability tags (`--tags "<project>,<role>,..."`) for semantic routing (`@architect`, `@auditor`, `@implementer`).
  - Updated `garden prompts` and `garden launch` to accept `--role <role>` / `-r <role>` in addition to `--worker <name>`, matching either unique agent ID, role slug, role title, or tags.
  - Generated prompt card files with both naming formats (`/tmp/garden-<project>/<role>-<agent_id>.md` and `/tmp/garden-<project>/<agent_id>.md`) for flexible retrieval.
  - Enhanced 10-backtick worker prompt cards to clearly separate `- **Unique Listener ID (agent_id)**: <unique_id>` from `- **Triad Role**: <role> (routable via @<roleSlug> tag)`, and emit both `export RHIZO_AGENT_ID="<unique_id>"` and `export RHIZO_AGENT_NAME="<unique_id>"`.
  - Updated all Garden skills (`choose-personas`, `garden`, `launch-workers`, `orchestrate-swarm`, `plan-implementation`), root `SKILL.md`, and documentation to eliminate legacy static role names as unique listener IDs.
  - Added full test coverage in `tests/test_garden.nim` asserting unique codename allocation, dual-file generation, `--role` filtering, and telemetry validation.
- **Strict Unknown Flag Rejection & Intuitive CLI Synonyms Across All Subcommands (`src/garden.nim`, `src/germinate.nim`, `src/update.nim`, `tests/test_garden.nim`, `tests/test_germinate.nim`)**:
  - Implemented strict unknown option rejection (exit code 2) with valid options list and usage examples across all Garden subcommands (`plant`, `roadmap`, `germinate`, `repurpose`, `prompts`, `launch`, `init`, `status`, `teardown`, `roster-guard`, `session`, `guide`, `update`), eliminating silent option discarding.
  - Added fail-fast validation (exit code 1) for required arguments:
    - `garden plant`: fails fast with exit code 1 if description is omitted when not in `--list` mode.
    - `garden germinate`: requires explicit action (`dispatch`, `prompt`, `inline`, `status`) and `<seed_id>`, listing all available seeds on stderr with ID, title, and status if seed is omitted or not found.
    - `garden repurpose`: requires at least one worker, requires `--project <project>` (rejecting silent `"default"` repurposing when no `garden.toml` exists), and requires either `--role <role>` or `--self-tag` (preventing silent blank role assignment).
  - Added intuitive flag synonyms and argument expansions:
    - `garden plant`: accepts title via `--title`, `--description`, `--prompt`, `-m` or positional words; accepts `--priority` as an alias for `--sunlight`, and `--milestone` / `--release` as aliases for `--season`.
    - `garden germinate`: accepts `<seed_id>` positionally or via `--seed <id>`, `--id <id>`, `-s <id>`.
    - `garden repurpose`: accepts worker names positionally or via `--worker <csv>`, `--workers <csv>`, `--agent <csv>`, `--to <csv>`.
    - `garden prompts` / `garden launch`: accepts `--workers <n>` / `--count <n>`, `--harness <h>`, `--project <p>`, and `--force` / `--force-prompts`.
  - Added comprehensive test suites in `tests/test_garden.nim` covering strict unknown option rejection across all 13 subcommands, fail-fast required argument checks, and intuitive synonym expansions.
- **Multiplexed Router Service & Session Registry Support (`src/garden.nim`, `src/guide.nim`, `skills/`, `SKILL.md`, `AGENTS.md`, `tests/test_garden.nim`)**:
  - Updated worker bootstrap prompt card generation and orchestrator guidance in `src/garden.nim` for Tier 1 harnesses (Google Antigravity, OpenCode, Pi) to register identity, conversation ID, and token/address mappings via `rhizo open <name>` / `rhizo session register <name>`.
  - Documented that a single host Multiplexed Router Service (`rhizo router`) manages all message listening and routing on the host, while hooks and CLI commands automatically refresh token and address registry entries (`rhizo:agent:<name>`, `rhizo:agy_host:<machine_id>`), eliminating redundant per-turn blocking `rhizo listen` subprocesses for Tier 1 sessions.
  - Preserved single-shot blocking listener discipline (`rhizo listen <name>` with zero-timeout infinite wait) specifically for Tier 2/3 CLI subprocess harnesses (Claude Code CLI, OpenAI Codex CLI).
  - Updated `src/guide.nim` and all Garden skills (`garden`, `orchestrate-swarm`, `launch-workers`, `dialectical-pump`, `plan-implementation`, `choose-personas`) to codify the two listener modes across Listener Discipline, Orchestrator Turn-End Listener Invariant (GVR-014), First-Turn Quiescence, and Worker Autonomous Execution.
  - Reconciled root `SKILL.md` and updated unit/integration tests in `tests/test_garden.nim` with assertions for Multiplexed Router guidance, `session register`, and `rhizo open`.

## [0.2.29] - 2026-11-11

### Added
- **Auditor Merge-Clerk Decoupling, Single-Strand Audit Isolation & Evidence-Bound Approval (`src/garden.nim`, `src/guide.nim`, `skills/`, `SKILL.md`, `README.md`, `AGENTS.md`)**:
  - Decoupled the Adversarial Auditor from merge, release, conflict resolution, and roadmap clerical duties. The Auditor exclusively inspects (`vine audit inspect`) and ratifies/rejects Key 3 (`vine audit approve/reject`). Trunk weaving (`vine weave`) is performed exclusively by the Lead Orchestrator.
  - Removed `--weave` from all Auditor command examples across Garden skills, documentation, and prompt cards.
  - Enforced **Single-Strand Audit Isolation (Anti-Batching Invariant)**: Orchestrators MUST dispatch at most ONE strand per Key 3 audit request; batching multiple strands into a single audit message is strictly forbidden to prevent attention collapse and rubber-stamping.
  - Inverted the approval vs rejection effort gradient: Rejection (`vine audit reject --reason "..."`) is the low-friction fast path whenever any doubt, green mirage, or defect exists; approval (`vine audit approve --evidence "..."`) is evidence-bound and strictly requires citing specific changed file basenames, provider->consumer call-sites, and negative control assertions from the diff.
- **Pre-Plan Contract Skeleton Ceremony & Contract Immutability (`src/guide.nim`, `skills/`, `SKILL.md`, `AGENTS.md`)**:
  - Implemented the Option B flow (`RFD -> RFC -> Contract Skeleton Strand on epic/<slug> -> Implementation Plan -> Parallel Strands`).
  - **Stage 1 (RFD / `understanding.md`)**: Mandated the `Existing Codebase Idioms, Type Conventions & Test Patterns` section to extract the target codebase's exact naming conventions, error-handling styles, header/type layout, and test harness patterns.
  - **Stage 2 (RFC / `design.md`)**: Specified exact public types, headers/interfaces, exported function signatures, and contract test cases matching the discovered idioms.
  - **Stage 3.5 (Pre-Plan Contract Skeleton Strand)**: Established the contract skeleton strand ceremony (`vine new task-<slug>-skeleton --parent epic/<slug>`) committing idiomatic types, callable stubs (`UNIMPLEMENTED_CONTRACT`), and red contract test suites onto the feature integration branch `epic/<slug>` via `vine submit --skeleton` and Key 3 audit prior to implementation planning.
  - **Stage 4 (`plan-implementation`)**: Anchored master implementation plans directly to committed skeleton files, symbol line ranges, and test commands on `epic/<slug>`, with parallel implementation strands branching off `--parent epic/<slug>`.
  - **Contract Immutability**: Mandated that workers branching off `--parent epic/<slug>` MUST NOT alter exported contract signatures or weaken contract tests without an approved `[DESIGN ADDENDUM]` (`docs/addenda/addendum_<topic>.md`).
  - **Anti-Mock-Fallback Mandate**: Strictly banned inventing silent mock fallbacks (e.g. `lesMockFallback`, synthetic mock questionnaires, or hardcoded dummy success paths); workers encountering unavailable dependencies must halt immediately with `BLOCKER: MISSING_DEPENDENCY`.
  - **Key 3 Auditor Discipline**: Mandated `vine audit inspect <task_id>` before approval, strictly prohibited `--force` on audit approvals, and strictly forbade auditors from acting as release or merge clerks (auditors never edit `ROADMAP.md` or resolve `CHANGELOG.md` merge conflicts on behalf of workers).

### Changed
- **Deprioritize / Discourage Orchestrator Inline Execution (`src/guide.nim`, `skills/`, `SKILL.md`, `AGENTS.md`, `docs/ceremony_lifecycle.md`)**:
  - Clarified across Phase 0 Intake and Orchestrator Invariants that the Lead Orchestrator context window must remain dedicated to high-level planning, architectural analysis, and governance.
  - Established that even for small or single-file changes, **Single-Worker Direct Dispatch** (`rhizo send` to 1 worker in a dedicated Vine strand) is strongly preferred over Orchestrator Inline Execution.
  - Deprioritized Option 3 (Inline Execution) in intake triage modals and guidelines, restricting inline execution to high-level planning, analysis, design discussions, and non-code scratch inspection.

## [0.2.28] - 2026-11-09

### Added
- **Unified Work Item State Machine (WISM) Modernization & Delivery Ticket Verification (`src/garden.nim`, `SKILL.md`, `skills/`, `README.md`, `AGENTS.md`, `tests/test_garden.nim`)**:
  - Collapsed intermediate `DELIVERED` and `CLAIMED` states into `IN_PROGRESS`: task claims (`rhizo claim`, `rhizo task claim`) and task delivery atomically acquire monotonic fencing leases and transition directly into `IN_PROGRESS`.
  - Added cryptographic Delivery Ticket (`gate_token`) verification to Key 3 adversarial audit commands: `vine audit approve <task_id> --auditor <name> --ticket <hex> --weave --listen` and `vine audit reject <task_id> --auditor <name> --ticket <hex> --reason "..." --listen`.
  - Documented automated DAG dependency cascading in `vine weave`: fast-forward trunk merges automatically execute `rhizo task complete <task_id>` to promote downstream dependent child tasks from `BLOCKED` to `QUEUED`.
  - Documented that Vine tracks strand identity directly in `.git/config` (`vine.taskId`, `vine.project`) and authoritative state in Redis, completely eliminating on-disk `.vine.json` state files in working trees.
- **Tier 1 Continuous Ambient Ear & Lifecycle Hooks for Google Antigravity (`src/garden.nim`, `src/guide.nim`, `skills/`, `tests/test_garden.nim`)**:
  - Upgraded generated Antigravity worker prompt cards to leverage Rhizo's native Tier 1 continuous ambient ear (`--agy-ear`) and lifecycle hooks (`rhizo hook install --antigravity`).
  - Streamlined Section 2 onboarding: includes `rhizo hook install --antigravity` and marks Antigravity with the ambient ear notice, removing redundant blocking `rhizo listen` invocations.
  - Eradicated obsolete manual mid-turn `run_command(WaitMsBeforeAsync=500)` non-yield listener re-arming instructions from Section 3.
  - Grouped Antigravity alongside OpenCode and Pi in Section 4 listener discipline, while preserving single-shot blocking listener discipline for Claude Code, Codex, and generic shells.
  - Updated Section 7 to document the continuous ambient ear streaming via `agentapi send-message` and automatic hook lease management.
  - Aligned `src/guide.nim` and skills documentation to reflect Tier 1 continuous ear support.

### Removed
- **Clipboard Helper Command Output (`src/garden.nim`, `src/germinate.nim`, `SKILL.md`, `skills/launch-workers/SKILL.md`)**:
  - Removed `getCopyCommand` and `copy_command` / `Copy Command:` outputs (`pbcopy < ...`, `clip < ...`, `xclip < ...`) from bootstrap and germination prompt outputs.
  - Simplified prompt presentation to cleanly display prompt card file paths without clipboard wrapper noise.

## [0.2.27] - 2026-10-29

### Added
- **Role-Aware Worker Bootstrap Profiles (`src/garden.nim`, `tests/test_garden.nim`)**:
  - Introduced explicit `WorkerProfile` (`wpImplementation`, `wpInvestigation`, `wpVerification`, `wpAudit`) and `resolveWorkerProfile` to decouple worker capabilities from persona names.
  - Tailored bootstrap prompt cards to strictly assigned capabilities:
    - **Investigation / Review**: Strictly read-only; prohibited from editing application code, creating Vine strands, writing changelog entries, or submitting code.
    - **Verification / QA**: Authorized to execute test suites, linters, and static analyzers; forbidden from modifying production source or application tests.
    - **Adversarial Audit**: Directed to conduct Five-Pillar Key 3 adversarial reviews and issue ratification decisions (`vine audit approve/reject`); strictly forbidden from self-audit or writing implementation code.
    - **Implementation**: Retains full strand provisioning, gate execution, changelog upkeep, and submission responsibilities.
- **Harness-Aware Wakeup Guidance & Idle Protocol Alignment (`src/garden.nim`, `tests/test_garden.nim`)**:
  - Aligned generated prompt cards with the official `RHIZO_WAKE` protocol for Codex sessions (`send_message_to_thread`), clearly distinguishing payload transport from idle chat wakeup.
  - Prohibited periodic scheduled polling/watchdog loops as a substitute for event-driven wakeup.
  - Removed unconditional Codex hook installation commands from generated onboarding blocks.
  - Added in-process ear capability detection for OpenCode and Pi harnesses, eliminating redundant blocking shell listeners.
- **Native TOML Swarm Configuration Support (`src/garden.nim`, `tests/test_garden.nim`)**:
  - Added `parseTomlSwarmConfig` to support TOML-based swarm configurations natively (`[[workers]]`, `[workers.<name>]`, `[orchestrator]`, `[project]`).
  - Automatically parses and preserves `profile` and `capability` fields into `WorkerSpec.profile` without requiring an intermediate JSON conversion.
  - Automatically discovers and loads custom worker definitions directly from `garden.toml` when present in the project root.
- **Canonical Path Resolution for Symlinks and Windows Drive Letters (`src/garden.nim`, `src/seed.nim`)**:
  - Added `canonicalizePath` (`expandFilename`) across project root discovery and path comparisons, resolving symlinked development trees and Windows drive-letter casing discrepancies.

### Fixed
- **Subcommand `--help` Interception & Execution Guard (`src/garden.nim`, `tests/test_garden.nim`)**:
  - Added `hasHelpFlag` and `printSubcommandHelp` to intercept `--help` and `-h` across all subcommands (`init`, `plant`, `prompts`, `germinate`, `repurpose`, `status`, etc.) early with exit code 0.
  - Prevented operational commands (such as `garden init --help`) from creating files or executing tasks when help flags are passed.
  - Expanded `printHelp()` to exhaustively document options for `init` and `guide`.

## [0.2.26] - 2026-10-28

### Added
- **Cross-Project Worker Poaching Protection & Tenancy Guard (`src/garden.nim`, `src/guide.nim`)**:
  - `queryClusterAgents` isolates active listeners belonging to other named projects into `foreignProjectPeers`, preventing them from being placed in `availableIdlePeers`.
  - Added `--allow-cross-project` flag to `garden repurpose` and enforced a strict rejection guard (exit code 1) when attempting to repurpose a worker currently assigned to another project without explicit authorization.
  - Upgraded `doPrompts` to surface `foreign_project_peers` in JSON telemetry and notify operators when foreign workers are protected against cross-project hijacking.
  - Bumped embedded guide to `v2.7` replacing the global Fleet-First Mandate with the Project-Scoped Fleet Mandate & Anti-Hijacking Invariant.

## [0.2.25] - 2026-10-25

### Added
- **Dynamic Redis Swarm Roster Guard & Project Tenancy Alignment (`src/garden.nim`)**:
  - Upgraded `doRosterGuard` and `validateRosterSender` to support pure Redis dynamic cluster agent verification via `rhizo who --all --json`.
  - Added support for `--project, -P <proj>` flag and environment variable `RHIZO_PROJECT` / `GARDEN_PROJECT` to prevent working-directory project mismatches in multi-project and test environments.
  - Enforced authorized role validation across active swarm roles (`orchestrator`, `lead`, `worker`, `implementer`, `architect`, `auditor`, `reviewer`, `dev`, `engineer`), automatically quarantining unauthorized or alien infiltrators.
- **Pure Redis Swarm Discovery, In-Memory Roadmap & Zero-JSON Purge (`src/garden.nim`, `src/roadmap.nim`, `src/seed.nim`, `src/germinate.nim`, `package.json`, `tests/test_roadmap.nim`, `tests/test_garden.nim`, `tests/test_germinate.nim`)**:
  - **Complete Elimination of On-Disk JSON**: Completely removed all code paths reading or writing `garden-swarm.json`, `.garden/roadmap.json`, and `.garden/session.json`. Purged legacy manifest and cache files from disk upon discovery.
  - **Dynamic Redis Swarm Discovery**: Replaced static manifest inspection with pure Redis cluster discovery via `queryClusterAgents` and `rhizo who --all --json`. Swarm status, teardown, and on-ramp dynamically discover active workers, capability tags, and in-flight busy states directly from Redis.
  - **In-Memory Botanical Roadmap Compilation**: Compiles project roadmaps dynamically on demand directly in memory from `.garden/seeds/*.toml` Single Source of Truth (SSOT). `garden roadmap --json` emits structured JSON to stdout without disk persistence; `garden roadmap --write` writes directly to `ROADMAP.md` with zero intermediary JSON caching.
  - **Queue Alignment for `garden germinate dispatch`**: Direct germination dispatch enqueues tasks to `queue:<project>:tasks` using structured JSON contracts containing `task_id`, `seed_id`, `title`, `season`, `sunlight`, `tags`, and explicit instructions. Added `--queue, -q <name>` override flag to `garden germinate dispatch`.
  - **Negative Controls & Test Verification**: Added negative controls in `tests/test_garden.nim` and `tests/test_roadmap.nim` asserting zero creation of `garden-swarm.json`, `.garden/roadmap.json`, or `.garden/session.json` across `init`, `prompts`, `status`, and `roadmap` workflows. Added `test_roadmap.nim` to `package.json` test harness.

## [0.2.24] - 2026-10-24

### Added
- **Autonomous Dispatch & Fleet-First Swarm Discipline (Garden Guide v2.6, `src/guide.nim`, `tests/test_garden.nim`, `AGENTS.md`, `SKILL.md`)**:
  - **Pre-Authorized Directives & Autonomous Dispatch**: Upgraded the Intelligent Concierge Protocol and Orchestrator Non-Implementation Invariant. When the operator instructs to "work on this with your workers" (or similar delegation phrases), or whenever active cluster workers already exist on the Rhizo cluster (`rhizo who`), the Orchestrator MUST NOT stop to ask routing questions. It is fully pre-authorized to act: immediately break down work, provision isolated Vine strands (`vine new <task>`), and dispatch directly over Rhizo (`rhizo send`) or enqueue to work queues (`rhizo enqueue`).
  - **Mandatory `ask_question` Tool Discipline**: If operator routing input is genuinely required (true cold start with 0 cluster workers online and no explicit delegation directive), the orchestrator MUST invoke the interactive `ask_question` tool. Dumping numbered multiple-choice lists (1, 2, 3) or raw option text in chat is STRICTLY PROHIBITED.
  - **Fleet-First Mandate**: When online workers exist anywhere in the cluster, orchestrators must NEVER output copy-paste prompt cards to the human operator. Dispatch tasks or repurpose existing workers over Rhizo (`rhizo send` / `garden repurpose`).
  - **Garden Guide [v2.6]**: Bumped canonical guide version to `v2.6` and refreshed demarcated guide blocks across `src/guide.nim` and `AGENTS.md`.
- **Dynamic Swarm Synthesis & Direct Leader Addressing (`src/garden.nim`, `tests/test_garden.nim`)**:
  - **Dynamic Swarm On-The-Fly Synthesis**: Deprecated and eliminated the requirement for on-disk `garden-swarm.json` manifests. Swarm prompt cards and role allocations are synthesized dynamically on the fly from project root context and active botanical seeds in `.garden/seeds/`.
  - **Eradication of Fake Orchestrator Aliases**: Completely purged `registerOrchestratorAlias` and all `rhizo alias set` invocations. Prompt cards and session configurations now resolve and reference the actual active orchestrator agent (e.g. `@rhizo-garden-vine-1` or leader discovered via `rhizo leader status orchestrator:<project>`) directly, rather than relying on fake `<project>-orchestrator` alias redirections.
  - **Clean Prompt Verification Testing**: Replaced the live alias registration test in `tests/test_garden.nim` with direct verification of prompt generation referencing the actual orchestrator agent without mutating Redis alias tables.
- **Adaptive Swarm On-Ramp & Dynamic Worker Repurposing (`src/garden.nim`, `tests/test_garden.nim`, `skills/garden/SKILL.md`, `skills/choose-personas/SKILL.md`, `skills/orchestrate-swarm/SKILL.md`)**:
  - **Dynamic Cluster Listener Triage**: Enhanced `queryClusterAgents` to classify all active cluster listeners into `projectActive` (listeners on current project), `availableIdlePeers` (idle listeners on other projects available for reassignment), and `busyClusterPeers` (active on in-flight tasks).
  - **Fast-Path On-Ramp & Dual Pathway Dispatch**: In `garden prompts` and `garden launch`, activates the Fast-Path when target project active workers meet or exceed the target worker count, avoiding redundant prompt card generation while supporting `--force-prompts` bypass. When workers are needed and idle peers exist in the cluster, surfaces Pathway A (Dynamic Repurposing via `garden repurpose`) alongside Pathway B (Bootstrap Prompts in `/tmp/garden-<project>/`).
  - **First-Class `garden repurpose` Subcommand**: Reassigns idle cluster workers into the target project via `rhizo reassign` and authenticated control directives (`--project`, `--role`, `--tags`, `--force`, `--json`).
  - **Self-Tagging Capability Handshake (`--self-tag`)**: Dispatches a `SWARM_REPURPOSE_OFFER` directive payload containing candidate roles and expected tags, allowing heterogenous worker nodes to inspect local toolchains and self-select matching specializations.
  - **Negative Controls & Safety Invariants**: Rejects attempts to repurpose `BUSY` workers without `--force`; requires explicit `--force` override to reassign active workers.

## [0.2.23] - 2026-10-22

### Added
- **Mutual Arrival Handshake & Swarm Cold-Start Protocol (`src/garden.nim`, `tests/test_garden.nim`, `skills/launch-workers/SKILL.md`)**:
  - Added the mandatory Mutual Arrival Handshake (`rhizo send --to <orchestrator> --subject WORKER_READY`) to Turn 1 execution of all worker prompt cards.
  - Workers now proactively announce presence to the Orchestrator upon session opening, waking the orchestrator's background listener to eliminate prompt-pasting deadlocks.
  - Added active cluster listener discovery to `garden prompts` and `garden launch`, surfacing already active project workers (bypassing redundant prompt pasting) and available idle cluster peers for dynamic repurposing.
  - Added unmissable Orchestrator Arm-Now Mandate banner to prompt generation output, instructing orchestrators to run `rhizo listen <orchestrator>` before yielding to chat.
- **Botanical Project Roadmap & Re-entrant Markdown (`src/roadmap.nim`, `src/garden.nim`, `tests/test_roadmap.nim`)**:
  - Implemented `garden roadmap` command with `--season`, `--json`, `--markdown`, `--write`, and `--sync` options.
  - Automatically compiles task seeds from `.garden/seeds/` and `.garden/roadmap.json` into structured JSON and re-entrant Markdown with interactive checkboxes (`- [x]`, `- [ ]`), milestone progress metrics, and version history.
  - Added pre-commit synchronization capability (`garden roadmap --sync`) and automated seed updates.
- **Procedural Non-Human Persona Generation (`src/garden.nim`, `skills/choose-personas/SKILL.md`)**:
  - Replaced static 12-item persona table with dynamic procedural generator combining themed descriptors and craft archetypes with randomized salt.
  - Completely eradicated faux-human example names from prompts and skills to eliminate token priming and repetition.
  - Added dedicated Adversarial Auditor persona (`@<project>-auditor`) for independent Three-Key Gate audit ratification.
- **Anti-Defeat-Device & Autonomous Intensive Audit Mandates (`src/guide.nim`, `skills/dialectical-pump/SKILL.md`, `skills/orchestrate-swarm/SKILL.md`)**:
  - Upgraded Pillar 2 in the Dialectical Pump and Three-Key Gate with the Anti-Defeat-Device & Anti-Theatrical Interceptor Mandate: strictly rejects prompt keyword interceptors (e.g. `if 'flight game' in q`) and theatrical mock questionnaires in generic runtimes as critical defects (`CRIT-DEFEAT-DEVICE`).
  - Codified the Autonomous Intensive Audit Mandate: intensive Five-Pillar adversarial audits are Standard Operating Procedure (SOP), pre-authorized, and autonomous across the Triad without requiring operator confirmation.

## [0.2.22] - 2026-10-19

### Added
- **All-in-One Swarm Toolchain Bin Riders (`package.json`, `bin/rhizo.js`, `bin/vine.js`, `bin/rift.js`, `tests/test_riders.js`)**:
  - Added first-class binary riders for `rhizo`, `vine`, and `rift` directly into `@axiomantic/garden`.
  - Installing `@axiomantic/garden` via `npm install -g @axiomantic/garden` now automatically links all 4 CLI executables (`garden`, `rhizo`, `vine`, and `rift`) into the user's global `$PATH`.
  - Bundled `@axiomantic/rhizo@^0.2.23`, `@axiomantic/vine@^0.2.12`, and `rift-snapshot@^0.0.13` as dependencies with clean stdio-inheriting delegation runners.

## [0.2.21] - 2026-10-18

### Added
- **Unbootstrapped Session Identity & Active Listener Hijacking Guardrails (`src/guide.nim`, `skills/garden/SKILL.md`)**:
  - Bumped Garden Guide to `v2.5` with the `Unbootstrapped Session Identity Invariant` and `Never Hijack or Kill Another Session's Active Listener` rule.
  - Clarified in `skills/garden/SKILL.md` that the Active Swarm Fast-Path applies exclusively to sessions designated as Lead Orchestrator, prohibiting fresh unbootstrapped sessions from adopting `<project>-orchestrator`.

### Fixed
- **Cross-Platform CI & Windows Path Handling (`src/update.nim`, `tests/test_update.nim`)**:
  - Replaced `which` shell command with cross-platform `findExe` in `detectInstallKind` to properly locate executables on Windows.
  - Normalized path separators with `replace('\\', '/')` and `std/os.PathSep` in tests and mock executable runners.

## [0.2.20] - 2026-10-18

### Added
- **Pre-Weave Changelog Discipline & Prompt Card Integration (`src/garden.nim`, `src/guide.nim`)**:
  - Embedded automatic changelog updating step (`vine changelog "Description of changes"`) into Section 5 of worker prompt cards generated by `garden prompts` and `garden launch`.
  - Added Changelog Gate verification to Key 2 and Five-Pillar adversarial code audit checklist in Garden Guide v2.4.
  - Updated autonomous worker loop instructions across swarm coordination skills (`garden`, `orchestrate-swarm`, `dialectical-pump`, `launch-workers`).
- **Garden Guide v2.4 (`src/guide.nim`)**:
  - Codified the Pre-Weave Changelog Invariant in Section 2 and Section 3 of the canonical guide.

## [0.2.19] - 2026-10-17

### Added
- **Intelligent Concierge Protocol for `garden: <prompt>` (Garden Guide v2.3)**:
  - Formally codified the intake concierge protocol in `src/guide.nim`, `skills/garden/SKILL.md`, and `skills/orchestrate-swarm/SKILL.md`.
  - When an operator prompts `garden: <prompt>`, the orchestrator evaluates the request's scope and presents an interactive `ask_question` triage modal with 3 structured options:
    - **Option 1 (Full Ceremony - RFE ➔ RFD ➔ RFC ➔ Swarm)**: For architectural shifts, new subsystems, major refactors, or cross-cutting migrations. Sows the idea as a persistent roadmap seed (`garden plant`), authors the Research/RFD, System Architecture/RFC, and Adversarial Audit documents, schedules monotonic locks and isolated Vine strands, and writes worker prompts to `/tmp/garden-<project>/`.
    - **Option 2 (Direct Swarm Dispatch)**: For well-defined, self-contained features. Bypasses long design ceremonies and enqueues tasks straight to cluster queues (`rhizo enqueue`) or dispatches to active workers (`rhizo send`).
    - **Option 3 (Inline Execution)**: For trivial 1-file fixes, documentation, or quick scratch tweaks executed directly in the main session.

## [0.2.18] - 2026-10-17

### Added
- **Three-Key Gate & Pre-Weave Adversarial Code Audit Pump (Garden Guide v2.2, `dialectical-pump`)**:
  - Expanded Two-Key Gate into the **Three-Key Gate**: Key 1 Mechanical Mergeability (`git merge-tree`), Key 2 Semantic Test Suite (`vine gate`), and Key 3 Adversarial Code Audit Pump.
  - Codified Stage 4 in `skills/dialectical-pump/SKILL.md` under the presumption of guilt across 5 pillars: Closed-Circuit Two-Point Diff, Holistic Integration, Literal Fidelity & Reference Parity, Aggressive Replacement Purge, and Structural Assertion Rigor.
  - Iterative **Delta Re-Pump Loop**: audits `git diff` deltas until 0 open defects remain before weaving.
- **Literal Fidelity & Reference Parity Mandate (Anti-Approximation)**:
  - Strict requirement rejecting "looks right" or "heuristic for happy paths" approximations. Enforces exact fidelity to operator specifications, characterization tests, and edge-case parity.
- **Structural Assertion Rigor (Anti-Green-Mirage)**:
  - Strictly prohibits loose assertions (`assert "foo" in bar`); mandates full structural equality (`assert actual == expected`) and negative controls.
- **Triad Update Subsystem & Shared Cadence Cache (`src/update.nim`, `garden update`)**:
  - Automatically queries registry updates for all three Axiomantic Triad packages (`garden`, `rhizo`, `vine`) on a 24-hour cadence.
  - Shares a single unified cache file (`~/.config/axiomantic/updates.json`) across the triad to prevent redundant network requests and duplicate update notices.
  - Configurable settings via CLI:
    - `garden update`: Check update status across the triad.
    - `garden update --apply`: Automatically run detected upgrade commands.
    - `garden update --skip <pkg@version>`: Suppress notifications for a specific release.
    - `garden update --disable`: Silence update check riders permanently.
    - `garden update --enable`: Re-enable daily update notifications.
    - `garden update --json`: Machine-readable telemetry of versions, install mechanisms, and available deltas.
- **Smart Installation Mechanism Auto-Detection**:
  - Dynamically inspects binary execution paths and symlinks (`expandSymlink`) to tailor upgrade commands to the exact environment:
    - `dev_source`: Dev repo checkout (`git pull && nimble build`) instead of destructive global npm overwrites.
    - `local_npm`: Project `./node_modules` (`npm/pnpm/yarn/bun update`).
    - `global_pnpm` / `global_yarn` / `global_bun` / `global_npm`.
    - `homebrew`: Homebrew Cellar (`brew upgrade`).
    - `standalone_binary`: Precompiled binary in `~/.local/bin`.
- **Autonomous Mode Suppression & AI Prompt Rider**:
  - Injects actionable `<!-- TRIAD_UPDATE_RIDER -->` block into `garden status` directing interactive AI assistants to prompt the operator with the auto-detected update command.
  - Automatically suppresses prompt riders when **Autonomous Mode** is active (`AUTONOMOUS_MODE=1` or `.autonomous` present in workspace) to guarantee zero interruptions during unattended execution.

## [0.2.17] - 2026-10-17

### Added
- **Prompt Card Tmp File Delivery (`src/garden.nim`, `src/germinate.nim`)**:
  - `garden prompts`, `garden launch`, and `garden germinate prompt` now automatically write prompt cards to temporary files (`/tmp/garden-<project>/<worker-name>.md` and a combined roster in `/tmp/garden-<project>/all-workers.md`) instead of dumping thousands of lines of raw text inline into chat.
  - Prevents token budget exhaustion, UI scrolling fatigue, and chat markdown rendering corruption across coding harnesses.
- **OS-Calibrated Clipboard Copy Commands**:
  - CLI output automatically emits ready-to-run copy commands tailored to the host platform (`pbcopy < ...` on macOS, `xclip ...` on Linux, `clip < ...` on Windows).
- **Optional `--inline, -i` Flag**:
  - Added `--inline` to `garden prompts`, `garden launch`, and `garden germinate prompt` for scripts and operators who explicitly request raw 10-backtick output in stdout.
- **Updated Orchestration Protocols & Skills**:
  - Updated `skills/launch-workers/SKILL.md`, `skills/garden/SKILL.md`, and `src/guide.nim` with the **Temp File Delivery Invariant (Zero Chat Flooding)**, directing orchestrator agents to output concise lists with file links and copy commands rather than inline prompt walls.

## [0.2.16] - 2026-10-15

### Added
- **Macro-Lifecycle Sowing (`garden plant`, `src/seed.nim`)**:
  - Added `garden plant "<description>"` to capture roadmap ideas, features, and technical debt items as persistent **Seeds** stored in `.garden/seeds/<id>.toml`.
  - Supports `--season <name>` (e.g. `v0.3.0`), `--sunlight <low|medium|high|blazing>`, `--tags <csv>`, `--json`, and `--list` catalog views.
- **Deterministic Germination Subcommands (`garden germinate`, `src/germinate.nim`)**:
  - Implemented explicit, dedicated subcommands to guarantee reliable LLM tool-calling:
    - `garden germinate dispatch <seed_id>`: Enqueues the seed directly to Rhizo cluster work queues (`queue:<project>:tasks`) with dialectical pump specifications.
    - `garden germinate prompt <seed_id>`: Emits copy-pasteable 10-backtick raw markdown prompt cards for bootstrapping dedicated worker sessions.
    - `garden germinate inline <seed_id>`: Initiates the 3-stage dialectical pump within the active session.
    - `garden germinate status <seed_id>`: Reports dynamic lifecycle progression (`SOWN` -> `DISPATCHED` -> `GERMINATED` -> `WOVEN`).
- **Master Umbrella Conductor Invariant (`skills/garden/SKILL.md`)**:
  - Codified the principle that Garden is the sovereign high-level entrypoint of the Axiomantic Triad. Invoking Garden automatically obligates reading `garden`, `rhizo`, and `vine` skills without requiring manual recitation from the human operator.
- **Rift CoW Terminology Normalization**:
  - Modernized all APFS copy-on-write references across guides and prompt templates to generic, polyglot Rift CoW snapshotting (`rift-snapshot`).

## [0.2.15] - 2026-10-14

### Added
- **Antigravity Non-Yield Invariant in Worker Prompts (`src/garden.nim`, `garden prompts`)**:
  - Embedded explicit instructions in Section 3 warning workers against passive turn yields when launching background listeners in Google Antigravity. When the harness prompts `A) proceed to other relevant work or B) simply update the user... DO NOTHING ELSE`, workers are strictly mandated to always choose (A) and continue implementation.
  - Added strict anti-premature-yield rule in Section 4 forbidding `--listen` on initial CLAIM or ACK replies.

## [0.2.14] - 2026-10-14

### Added
- **Worker Bootstrap Prompt Cards (`src/garden.nim`, `garden prompts`)**:
  - Added Section 2/3 mandates for immediate task ACK/claim and immediate background listener re-arming upon receipt in Tier 2 async harnesses (Antigravity) so workers remain reachable during multi-file edits and test runs.
  - Added periodic in-flight progress telemetry guidelines (`rhizo task progress <id> \"Step X/Y: ...\"`) for operations taking >2 minutes.
- **In-Flight Task Liveness Probe & Watchdog Protocol (`skills/orchestrate-swarm/SKILL.md`)**:
  - Added one-shot conditional watchdog timer guidelines (`schedule(DurationSeconds=300, TimerCondition="any")` + `rhizo probe <worker>`) allowing orchestrators to detect deadlocks without blocking indefinitely.
- **Post-Push CI Verification Timer Guideline (`src/guide.nim`, `skills/garden/SKILL.md`)**:
  - Embedded loose guidelines to schedule periodic CI status checks (default every 5m, max 1hr) after weaving and pushing to remote trunk.
- **Nomenclature Cleanup**:
  - Renamed remaining `Locutus` references across prompt templates, configuration docs, and `.gitignore`.

## [0.2.13] - 2026-10-14

### Added
- **Closed-Circuit Two-Point Diff Mandate (Garden Guide v2.1)**:
  - Codified the invariant that every task deliverable must exhibit a Two-Point Diff: the Provider (new capability) and an active Consumer call-site in live entrypoints, routers, CLI dispatchers, or UI. Hermetic modules tested solely by their own test suites are strictly rejected as incomplete shelfware.
- **Holistic Production Integration (Anti-Stub / Anti-Toy)**:
  - Producer and consumer must actually holistically integrate with the system, handling real application state, live events, and production errors.
- **Aggressive Replacement Purge (Zero Dead Code)**:
  - Obsolete code, deprecated functions, and vestigial fallbacks targeted for replacement MUST be deleted in the same strand diff.
- **Pre-Weave Closed-Circuit Audit**:
  - Lead Orchestrator (`orchestrate-swarm`) audits the strand git diff for the active consumer call-site and replacement deletion before executing `vine weave`.
- **Worker Prompt Card Invariant**:
  - Injected Section 6 into `garden prompts` so all bootstrapped sessions receive this invariant on turn 1.

## [0.2.12] - 2026-10-13

### Added
- **Procedural Whimsical Persona Generator (`src/garden.nim`)**:
  - Replaced static faux-human placeholder names with a deterministic, project-hash-seeded procedural persona generator across 4 thematic palettes: *Botanical Spirits* (`Bramblestitch`, `Prickle-Thistle`, `Moss-Weaver`), *Clockwork Automatons* (`Cogswell Pendulum`, `Grumblewick Snark`, `Sprocket-Hop`), *Mythical Cryptids* (`Mothman-Prime`, `Chupacabra-Zero`, `Jackalope-Swift`), and *Deep Sea Cephalopods* (`Architeuthis-Rex`, `Nautilus-Vex`, `Cuttlefish-Lux`).
- **Anti-Anchoring Persona Synthesis Invariant (`choose-personas`, `launch-workers`, `plan-implementation`)**:
  - Codified strict anti-anchoring rules prohibiting LLMs from verbatim copying example persona names from skill templates and requiring fresh thematic persona generation per project.
- **Swarm Roster Guard & Alien Agent Quarantine (`garden roster-guard`)**:
  - Implemented `garden roster-guard [--fix] [--json]` to audit active Redis cluster agents against `garden-swarm.json`, identifying unauthorized or cross-project agents and automatically closing/quarantining them when `--fix` is passed.
- **Compaction-Immune Session State Mirroring (`garden session`)**:
  - Implemented `garden session save`, `garden session load`, and `garden session clear` to persist and recover `SWARM_RUNTIME_STATE` metadata on disk (`.garden/session.json`) across context window compactions.
- **Comprehensive Dual-Onboarding Documentation Suite (`AGENTS.md`, `README.md`, `docs/`)**:
  - Authored `docs/ceremony_lifecycle.md` (Phase 0–5 workflow & gates), `docs/dialectical_pump_protocol.md` (3-stage empirical deliberation & fact-check gates), `docs/swarm_manifest_schema.md` (`garden-swarm.json` & `garden.toml` schema reference), and `docs/cli_reference.md` (complete CLI command taxonomy).
  - Updated `AGENTS.md` and `README.md` with structured onboarding maps for both human developers and LLM agents.
- **Test Suite Expansion (`tests/test_garden.nim`)**:
  - Added tests for `garden roster-guard`, `garden session` save/load/clear lifecycle, and procedural whimsical persona generation.

## [0.2.11] - 2026-10-10

### Added
- **Human Operator Absolute Override & "ARM NOW" Mandate (Garden Guide v2.0)**:
  - Upgraded `src/guide.nim` to `v2.0` and updated worker prompt card generation in `src/garden.nim` to enforce that human operator prompts and slash commands in the interactive chat window take immediate, absolute precedence over in-flight cluster tasks.
  - Codified Turn-1 Quiescence: newly bootstrapped worker sessions must execute `rhizo open` and `rhizo listen` as their immediate first tool call before any conversational greeting or planning.
  - Established the "ARM NOW" invariant forbidding workers from deferring listener arming when instructed by the operator.

## [0.2.10] - 2026-10-09

### Added
- **Active Swarm Fast-Path (Garden Guide v1.8)**:
  - Added First-Look Invariant to Phase 0 intake: inspects `rhizo who --json` before presenting any questions; automatically latches onto existing active cluster workers without re-asking team setup questions.
- **Elimination of Standalone Model Pairing Quiz**:
  - Removed disconnected "Foundation Model Pairing" question from `garden` and `choose-personas` skills.
  - Set default worker model across `garden.nim` and generated prompt cards to `Session Default (active in window/tab)`, inheriting native models from the active coding session.
  - Unified cold-start setup into at most two concise questions combining team shape with target harness environment.
  - Bumped `GuideVersion` to `v1.8`.

## [0.2.9] - 2026-10-09

### Added
- **Sovereign Dedicated Sessions & Universal Subagent Prohibition (Garden Guide v1.7)**:
  - Formally established the Sovereign Session Invariant across all coding harnesses (Claude Code CLI, OpenCode, Antigravity, Pi, Cursor): swarm workers are strictly independent sessions bootstrapped via 10-backtick prompt cards.
  - Harness-internal subagents (Antigravity `invoke_subagent`, Claude Code `Task`, OpenCode subtasks, Cursor sub-composers) are strictly prohibited from acting as swarm workers.
  - Updated Phase 0 interactive intake interview (`garden`, `choose-personas`) to forbid offering "subagents" as a worker execution option and require dedicated tabs/windows.
  - Added explicit sovereign session notice into worker bootstrap prompts generated by `garden prompts`.
  - Bumped `GuideVersion` to `v1.7`.

## [0.2.8] - 2026-10-07

### Changed
- **Watchdog Timer Protocol Clarification (Exempting Antigravity & OpenCode)**:
  - Updated Section 6 of generated worker prompt cards (`garden prompts`), `launch-workers`, `garden`, and `orchestrate-swarm` skills to explicitly designate scheduled health checks as strictly for OpenAI Codex / ChatGPT CLI.
  - Formally exempted Google Antigravity (where native background listener processes reactively wake the session on message receipt) and OpenCode (using background ear) from setting scheduled timers.

## [0.2.7] - 2026-10-07

### Added
- **Project-Scoped Swarm Naming & Suffix Matching**:
  - Updated `loadSwarmConfig` and `initDefaultSwarmConfig` in `src/garden.nim` to synthesize default orchestrator and workers with project prefixes (`<project>-orchestrator`, `<project>-architect`, `<project>-auditor`, `<project>-implementer`).
  - Added prefix/suffix matching in `garden prompts --worker <worker>` (e.g. `--worker architect` resolves to `<project>-architect`).
  - Updated all swarm ceremony skills (`garden`, `choose-personas`, `launch-workers`, `plan-implementation`, `orchestrate-swarm`) to enforce project-scoped naming and prevent multi-project cluster collisions.

## [0.2.6] - 2026-10-07

### Added
- **Unified Work Item State Machine (WISM) Integration (Module 18)**:
  - Embedded the full 10-state lifecycle specification into `garden`, `orchestrate-swarm`, and `launch-workers` skills.
  - Included both high-fidelity Mermaid diagrams and structured ASCII transition flowcharts for zero-loss LLM reasoning and visual frontend rendering.
  - Documented automated DAG dependency resolution (`BLOCKED` $\rightarrow$ `QUEUED`), transport delivery receipts, and Two-Key integration gates.

## [0.2.5] - 2026-10-07

### Added
- **Worker Autonomous Execution Prompt Cards (GVR-017)**:
  - Updated `generateWorkerPrompt` in `src/garden.nim` and `skills/launch-workers/SKILL.md` with the Worker Autonomous Execution Invariant: workers must never remain passive chatbots upon receiving a task, but immediately claim, execute in an isolated Vine strand, verify the Two-Key Gate, and re-arm listeners.
  - Added auto-installation instructions for native Codex turn-end lifecycle hooks (`rhizo hook install --codex`).
- **4-Step Scheduled Watchdog & Health Check Protocol (GVR-017)**:
  - Upgraded scheduled listener health check prompt template to mandate:
    1. Inspecting completed background subagent tasks first to extract and act upon any delivered task payloads sitting unprocessed in task logs.
    2. Inspecting active harness tasks to ensure a single-shot `rhizo listen` is running; rearming if absent.
    3. Probing Redis listener and inbox state via `rhizo probe` and draining backlog.
    4. Staying quiet only when an active listener is running AND zero unprocessed task outputs exist.
- **Codex Turn-End Hook Auto-Scaffolding**:
  - `garden init` now automatically scaffolds `.codex/hooks.json` with the `Stop` event interlock.
- **Garden Coordination Guide v1.6**:
  - Codified the Worker Autonomous Execution Invariant in Section 2 of `src/guide.nim` and synchronized `AGENTS.md` across repositories.

## [0.2.4] - 2026-10-07

### Added
- **Watchdog Stepped Backoff & 4-Strike Cap Protocol (GVR-015)**:
  - Documented stepped backoff schedule (Base 15m $\rightarrow$ 30m $\rightarrow$ 60m $\rightarrow$ 120m $\rightarrow$ Stand Down) and 4-strike cap in `garden` and `orchestrate-swarm` skills.
  - Codified stand-down invariant: after 4 quiescent checks where the listener remains continuously healthy and zero tasks arrive, the orchestrator stands down without scheduling further timers while remaining reactive on Redis `BRPOP`.
  - Enforced immediate streak and cadence reset upon activity, unread inbox messages, or listener rearming.
- **Orchestrator Intake Gate & Non-Implementation Invariant (GVR-016)**:
  - Codified the mandatory intake gate in `orchestrate-swarm` and `garden` skills: when presented with a task, the Lead Orchestrator must prompt via `ask_question` with options to enqueue to cluster queue, dispatch to worker, or run inline.
  - Upgraded Garden Coordination Guide to `[v1.5]` with Orchestrator Non-Implementation Invariant in `src/guide.nim` and `AGENTS.md` across repositories.
  - Updated `SWARM_RUNTIME_STATE` template to explicitly encode `AGENT_ROLE: Lead Orchestrator (NON-IMPLEMENTING CONDUCTOR)` and `INTAKE_GATE: MANDATORY_ASK`.

## [0.2.3] - 2026-10-07

### Added
- **Delegation Precedence Invariant**:
  - Codified cluster worker priority in Section 3 and `orchestrate-swarm`: orchestrators must dispatch work to active workers via Rhizo rather than spawning harness-internal subagents unless explicitly requested by name.
- **Post-Compaction Ceremony Restoration Invariant (GVR-010)**:
  - Codified mandatory post-compaction ceremony restoration instruction requiring resurrected agents to re-read coordination skills (`garden`, `orchestrate-swarm`, `rhizo`, `vine`) before running tools.
- **Garden Coordination Guide v1.4**:
  - Upgraded canonical guide in `src/guide.nim` and `AGENTS.md` across repositories to include delegation precedence (v1.3) and post-compaction restoration (v1.4).

## [0.2.2] - 2026-10-06

### Added
- **Phase 0 Interactive Intake Interview**: Codified the 4-question interactive interview (`ask_question`) into Garden's entrypoint, allowing operators to calibrate team topology (Triad vs Duo vs Custom), coding harnesses, and model pairings/fallbacks without guessing.
- **Numbered Operator Setup Guidance**: Formatted prompt generator output with explicit, numbered terminal tab instructions (Tab 1, Tab 2, Tab 3) and reiterated harness-agnostic flexibility.
- **Automatic Multi-Agent Activation in Develop**: Updated `/develop` gate in ISO standard plain English to offer "Coordinated Multi-Agent Team (Garden + Rhizo + Vine)" on any code development request, detailing what it is, what it means, and what it entails.
- **Garden Coordination Guide v1.2**: Updated the canonical guide in `src/guide.nim` and `AGENTS.md` across projects to reflect the intake interview and prompt-bootstrapped sessions.

### Changed
- **Lead Orchestrator Terminology**: Replaced all occurrences of "Supreme Orchestrator" with "Lead Orchestrator" across all guides, READMEs, and skills for professional, ISO standard plain English alignment.
- **Skill Instruction Cleanliness**: Removed human-facing quickstart callouts from skill files to optimize LLM prompt contexts, preserving them exclusively in project READMEs.

## [0.2.1] - 2026-10-06

### Added
- **Environment Variable Overrides & Precedence**:
  - Added support for `GARDEN_SWARM_FILE` to override local `garden-swarm.json` discovery.
  - Added support for `GARDEN_CONFIG` to specify custom paths to `garden.toml`.
  - Added support for `GARDEN_PROJECT_DIR` to override git/root project directory resolution.
  - Added support for `GARDEN_TERMINAL_APP` to specify the default terminal application viewer.
- **Comprehensive Configuration & Manifest Documentation**:
  - Authored `docs/configuration.md`: Comprehensive reference table for all `GARDEN_*` environment variables, `garden.toml` schema, and `garden-swarm.json` full JSON Schema specification with WorkerSpec details.
- **Enhanced Test Coverage**:
  - Added test in `tests/test_garden.nim` verifying `GARDEN_SWARM_FILE` and `GARDEN_PROJECT_DIR` environment variable overrides during prompt generation.

## [0.2.0] - 2026-10-06

### Added
- **Prompt-Based Swarm Bootstrapping Mode**: Replaced automated tmux session and pane spawning with human-in-the-loop prompt generation (`garden prompts` / `garden launch`).
- **10-Backtick Raw Markdown Block Fencing**: All emitted prompt cards are wrapped in exactly 10 backticks, ensuring that nested markdown formatting and bash code fences remain unrendered raw text inside preformatted copy blocks.
- **Self-Contained Worker Prompt Cards**: Generated prompt cards provide complete session onboarding: codename identity, persona name, role, opposing cognitive priorities, target repo navigation, `RHIZO_AGENT_NAME` environment setup, `rhizo open` registration, single-shot listener discipline (`rhizo listen`), task queue claiming, fencing mutex locks, Vine strand isolation, Two-Key gate verification (`vine gate`), and context compaction state riders (`SWARM_RUNTIME_STATE`).
- **Garden Coordination Guide v1.1**: Upgraded the canonical guide in `src/guide.nim` and `AGENTS.md` to formalize interactive session coordination and single-shot listener discipline over tmux process multiplexing.
- **CLI Subcommand `prompts`**: Introduced `garden prompts` with `--worker <name>`, `--write [file]`, and `--json` options for flexible prompt inspection, file persistence, and programmatic consumption.

### Changed
- **Default `garden launch` Behavior**: `garden launch` now defaults to spitting out 10-backtick-fenced worker prompt cards for direct clipboard copying into new sessions (Claude Code, OpenCode, Antigravity, Pi, Cursor), with `--tmux` preserved as an optional legacy fallback.
- **Skill Harmonization**: Updated `launch-workers`, `garden`, and `orchestrate-swarm` across repository and global configuration directories to reflect prompt-based session coordination, `rhizo probe` diagnostics, and `garden teardown`.

## [0.1.6] - 2026-09-30

### Fixed
- **Cross-Platform Test Execution**: Resolved binary executable naming conventions (`ExeExt`) across Windows, macOS, and Linux test runners.
- **Resilient Swarm Status**: Added robust error handling in `doStatus` to gracefully handle corrupted or empty worker metadata files.

## [0.1.5] - 2026-09-30

### Changed
- **Swarm Invariants Formalization**: Embedded strict XML invariants (`<CRITICAL>`, `<INVARIANT>`) into the coordination guide and skill documentation enforcing the Lead Orchestrator Invariant, Zero Theatrical Dialogue (requiring empirical verification via tool calls for all dialectical claims), and Multiplexer Discipline for tmux workers.
- **Rift Workspace Integration**: Aligned swarm task planning and execution workflows with Rift copy-on-write strand virtualization and Two-Key Gate verification.
- **Swarm Ceremony Streamlining**: Harmonized the 5-phase swarm ceremony across `choose-personas`, `launch-workers`, `dialectical-pump`, `plan-implementation`, and `orchestrate-swarm`.
- **Version Alignment**: Synchronized `GardenVersion = "0.1.5"` across `src/garden.nim`, `garden.nimble`, and `package.json`.

## [0.1.4] - 2026-09-29

### Added
- **Fat-Package Pre-Bundled Native Binaries**: Npm package now pre-bundles native compiled binaries for all 5 major platforms (`darwin-arm64`, `darwin-x64`, `linux-x64`, `linux-arm64`, `win32-x64.exe`) inside `bin/binaries/`.
- **Zero-Latency Offline Execution**: Invocations immediately execute the matching bundled native binary with zero network requests, zero `curl`/`powershell` execution, and complete air-gap/corporate-proxy support.
- **Supply-Chain Security Hardening**: Completely eliminated runtime unverified binary downloads, external shell executions, and supply-chain scanner red flags.

## [0.1.3] - 2026-09-29

### Added
- **Architecture-Aware Binary Bootstrapping**: `bin/run.js` verifies binary compatibility and automatically downloads pre-built binaries from GitHub Releases into `~/.cache/garden/bin/`.
- **SKILL.md Self-Bootstrapping Section 0**: Added clear instructions for agents encountering a missing `garden` CLI to run `npm install -g @axiomantic/garden`.
- **GitHub Actions CI & Release Workflows**: Added automated cross-platform builds and release workflows.

### Fixed
- **Pure Universal NPM Package**: Excluded host binaries from npm package, publishing universal runner with automatic release provisioning.
