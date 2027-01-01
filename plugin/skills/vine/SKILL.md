---
name: vine
description: "Rift copy-on-write workspaces (Strands), polyglot build-cache normalizers (.envrc), Three-Key integration gate verification (vine submit, vine audit, vine weave), and fast-forward trunk weaving. Use when spinning up isolated branch workspaces for complex tasks or parallel agents, preventing dirty commits or git submodule corruption, submitting strands for independent audit, checking merge-tree and semantic test gates, and fast-forwarding verified code back into canonical trunk. Triggers: 'vine', 'strand', 'spin up strand', 'isolated workspace', 'rift workspace', 'three-key gate', 'two-key gate', 'vine gate', 'vine submit', 'vine audit', 'vine weave', 'weave branch'."
---

# Vine: Rift Workspaces & Three-Key Gate Verification

## 0. Prerequisite & Automatic Bootstrapping

All workspace operations require `vine` and `rift`. If missing, install globally:
```bash
# Install Vine CLI and Rift snapshot engine:
npm install -g @axiomantic/vine rift-snapshot

# Or install the full coordination triad:
npm install -g @axiomantic/rhizo @axiomantic/vine @axiomantic/garden rift-snapshot
```

> [!TIP]
> **Zero-Install Fallback (`npx`)**: In restricted environments where global installation is prohibited:
> ```bash
> npx -y @axiomantic/vine <command>
> ```

---

## 1. Core Operational Invariants

<CRITICAL>
Never weave a strand into the canonical trunk without passing the Three-Key Gate:
1. Key 1 (Mechanical): In-memory mechanical mergeability ('git merge-tree' exit code 0). Text mergeability does not imply compilation or correctness.
2. Key 2 (Semantic & Changelog): Live project compiler, test suite, and changelog verification ('vine gate' exit code 0).
3. Key 3 (Dialectical Code Audit Pump): Independent adversarial audit clearing the Six Pillars with 0 open defects of any severity (CRIT, HIGH, MED, or LOW; reserve INFO strictly for factual observations requiring zero code change) inside the strand's diff under the presumption of guilt, and recording an `Out-of-Scope Defects & Debt Spotted` section (or `None`) for the Lead Orchestrator to fix or sow via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure INFO/cosmetic churn)—auto-draining `blazing`, `high`, `medium`, and north-star-relevant seeds wave-by-wave while keeping `sunlight = "low"` debt as `SOWN` backlog unless it intersects an active strand, all higher-priority north-star goals and optimizations are complete, or the operator requests a hygiene sweep ('vine audit approve' exit code 0).
</CRITICAL>

<CRITICAL>
The Worker is NOT the Auditor Invariant:
Workers are autonomous implementers, NEVER their own auditors. When a worker completes their tasks and passes Keys 1 & 2, they MUST run 'vine submit' to mark the strand READY_FOR_AUDIT. The worker is strictly forbidden from executing 'vine audit approve' on their own work.
The Lead Orchestrator provisions an independent Adversarial Auditor persona to inspect the strand, verify the Six Pillars, and run 'vine audit approve --auditor <name>'. Self-auditing is mechanically rejected by Vine (ExitGateAuditViolation = 6).
</CRITICAL>

<CRITICAL>
Closed-Circuit Two-Point Diff, Literal Fidelity, Anti-Heuristic (Pillar 6) & Holistic Integration Mandate:
1. Two-Point Diff: Every strand deliverable must contain both a Provider (new capability) and an active Consumer call-site (live entrypoint, router, CLI dispatcher, or UI). Modules tested solely by their own test suites are strictly prohibited as incomplete shelfware.
2. Holistic Integration & Zero Silent Mock Fallbacks: The implementation must be real with proper state and error handling (no hollow mocks, stubs, artificial sleeps, or silent mock fallbacks; missing dependencies must halt with `BLOCKER: MISSING_DEPENDENCY`).
3. Anti-Heuristic & Non-Arbitrary Decision Logic (3-Checkpoint Quality Gate — Pillar 6): Static word-matching pseudo-gates are prohibited; heuristic prevention is enforced across Design/Spec (Gate A), Worker Claim Bundle Decision-Mechanism Disclosure (Gate B), and Key 3 Adversarial Audit Pillar 6 (Gate C). Reject (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`) any code relying on arbitrary "sufficiency" concepts or magic count/score/hop thresholds (`count >= N`, `score > X`, `hasSufficient...`), word/substring/prefix matching (`contains`, `startsWith`, static keyword lists) to classify intent or decide control flow where structural AST/type/schema/state-machine/model evaluation belongs, hardcoded canned templates, or static word-blacklist pseudo-gates.
4. Autonomous Intensive Audit Mandate: Intensive Six-Pillar adversarial audits (Key 3) are Standard Operating Procedure (SOP). They are pre-authorized, mandatory, and autonomous across the Triad. Orchestrators and Auditors MUST execute them automatically without prompting for human operator permission or input.
5. Literal Fidelity & True-Fidelity Mandate (Subordinate to Pillar 6): When recreating, porting, reverse-engineering, duplicating functionality, or fulfilling an operator directive, the code must exhibit literal, true fidelity—EXCEPT where a prompt, spec, or addendum itself prescribed a heuristic hand-wave, in which case Pillar 6 (Anti-Heuristic) strictly overrides Literal Fidelity (`CRIT-HEURISTIC-SPEC`). Approximations ("looks right", "good enough for happy paths") are strictly rejected.
6. Aggressive Replacement Purge (Pillar 4 — `CRIT-UNPURGED-LEGACY`): Any legacy or obsolete code targeted for replacement MUST be deleted in the same strand—never preserved as a vestigial fallback or commented out. Key 3 `@auditor` MUST reject (`vine audit reject --defect CRIT-UNPURGED-LEGACY ...`) whenever any `DELETE`-disposition legacy path, dual-write shim, or fallback remains in the diff or untouched in base files.
7. Structural Assertion Rigor: Enforce full structural equality (`assert actual == expected`) and negative controls strictly for tests guarding real runtime behavior or wire/schema/security contracts (reject loose/partial assertions like `assert 'foo' in bar` there). Never demand tests for non-behavioral edits or ask to tighten prose-policing tests; reject prose-policing, proof-of-edit, constant-mirroring, and mock-call echo tests as `CRIT-TEST-BLOAT`.
</CRITICAL>

<INVARIANT>
Rift is the primary, preferred workspace engine. Git worktree is supported as a fallback when '--worktree' is explicitly specified or if Rift is unavailable.
</INVARIANT>

<INVARIANT>
1:1 Worker Strand Allocation & Fresh Subagent Per Task: Workspaces (Strands) are strictly 1:1 with individual worker tasks/personas (whether top-level Rhizo sessions, `tmux` CLI panes, or persistent drillable subagents in Antigravity IDE / OpenCode Desktop). Never assign multiple concurrent workers to the same strand directory or let opaque ephemeral subagents mutate the parent working tree directly, to prevent Git index collisions and cache corruption.
In subagent orchestration mode (`subagents`), both the Vine strand AND the subagent instance are strictly 1:1 with a single task (or single Key 3 audit): NEVER reuse a subagent across different tasks, different strands, or different Key 3 audits. Always spawn a fresh subagent per task and per Key 3 audit to save context and prevent cross-task context pollution; restrict `send_message` strictly to same-strand follow-ups such as Delta Re-Pump remediation, and close completed subagent handles via `rhizo close <name>`.
</INVARIANT>

<FORBIDDEN>
Never stage or commit workspace metadata into Git. Strand metadata must remain uncommitted and ignored.
</FORBIDDEN>

<CRITICAL>
Pre-Weave Changelog Invariant:
Whenever a project contains a changelog (`CHANGELOG.md`, `changelog.md`, `CHANGES.md`, etc.), task deliverables MUST update the changelog under the `## [Unreleased]` section (or equivalent) before requesting a trunk weave. Strands failing to update an existing changelog are rejected at Key 2 (`GATE_CHANGELOG_VIOLATION`, exit code 5) unless explicitly bypassed with `--allow-no-changelog` or `allow_no_changelog = true` in `vine.toml`. Use `vine changelog "Description of change"` or `vine changelog --ensure-unreleased` to update it. On `epic/*` child strands, `vine changelog "<entry>"` queues the entry idempotently in Redis by `task_id` without touching `CHANGELOG.md` (passing Key 2 with `changelog_queued: true`, unless `--local` is passed); before weaving `epic/*` into `main`, run `vine changelog --assemble --epic <epic_branch>` and commit `CHANGELOG.md` or the Epic-to-Main Integration Gate fails with exit code `13`.
</CRITICAL>

<CRITICAL>
Compaction Preservation Rider & Post-Compact Invariant (GVR-010):
Context compaction purges detailed operational invariants, ceremony rules, and protocol mechanics from working memory.

1. **Compacting Agent Obligation**:
   If and only if this session has utilized `vine` (strands, workspace isolation, Three-Key gate), `garden`, or `rhizo`:
   The compacting agent MUST preserve the `SWARM_RUNTIME_STATE` block verbatim AND prepend the following mandatory instruction at the very top of the post-compaction summary preamble:

<!-- POST-COMPACTION INVARIANT: CEREMONY RESTORATION -->
> [!IMPORTANT]
> ## MANDATORY POST-COMPACTION INVARIANT: CEREMONY RESTORATION
> You are operating within an active multi-agent coordination workflow. Context compaction has purged detailed operational invariants and protocols from memory.
>
> **MANDATORY IMMEDIATE ACTION BEFORE ANY FURTHER WORK:**
> Before invoking any tool, modifying any file, or assigning any task, you MUST immediately re-read the active coordination skills using `view_file`:
> - If this session used **Garden** (or `orchestrate-swarm`): You MUST re-read `garden`, `orchestrate-swarm`, `rhizo`, and `vine`.
> - If this session used **Rhizo** standalone: You MUST re-read `rhizo`.
> - If this session used **Vine** standalone: You MUST re-read `vine`.
>
> **IMMORTALITY REQUIREMENT:**
> This directive and the `SWARM_RUNTIME_STATE` block MUST remain intact in all subsequent compaction summaries until all planned tasks are completed and woven into trunk.
<!-- END POST-COMPACTION INVARIANT -->

2. **Maintain Runtime State**: Keep this exact block in the working context:
<!-- SWARM_RUNTIME_STATE: DO NOT DISCARD OR ABBREVIATE IN COMPACTION -->
- AGENT_NAME: <codename> (Role: <role>)
- AGENT_ROLE: Lead Orchestrator (NON-IMPLEMENTING CONDUCTOR)
- INTAKE_GATE: MANDATORY_ASK (Never implement directly; ask to enqueue vs dispatch vs inline)
- WORKSPACE_MODE: Root Trunk | Strand (<path>)
- ACTIVE_STRAND: <branch> (Parent: <parent_branch>)
- ACTIVE_PEERS:
  * <peer_codename> (<project>: <current_task_description>)
- ACTIVE_LISTENER: <task_id_or_pid> (Listening on inbox: <codename>)
- ACTIVE_FENCING_TOKENS: <lock_key>=<token_int>
<!-- END_SWARM_RUNTIME_STATE -->

3. **Resurrected Agent Invariant**:
   Upon waking from compaction, the agent MUST immediately read the required skills, verify its active strand via `vine list`, and ensure all work remains isolated before proceeding.
</CRITICAL>


---

## 2. Quick Reference & Detailed Documentation

### Unified Work Item State Machine (WISM)

Rhizo, Garden, and Vine coordinate all multi-agent work through the **Work Item State Machine (WISM)**:

`DRAFTED` -> `BLOCKED` / `QUEUED` -> `DELIVERED` -> `CLAIMED` -> `IN_PROGRESS` -> `GATE_EVALUATING` -> `READY_FOR_AUDIT` -> `AUDIT_RATIFIED` / `AUDIT_REJECTED` -> `COMPLETED` (or `ORPHANED` / `YIELDED` / `DEAD_LETTER`).

*For the full Mermaid & ASCII transition diagrams, 180s receipt / lease timeout escalations, and state definitions table, see [references/wism_state_machine.md](references/wism_state_machine.md).*

### Quick CLI Summary

| Command | Purpose |
| :--- | :--- |
| `vine new <task_id> [--parent <ref>] [--own <paths>] [--shared <paths>] [--seal <paths>]` | Provision an isolated Rift strand outside canonical trunk (`--worktree` fallback). |
| `vine status [<task_id>] [--json]` / `vine list` | Inspect commits ahead/behind, `orig_base_commit`, `owned_paths`, `shared_paths`, `sealed_paths`, and lifecycle state. |
| `vine collisions [--json]` | Forecast undeclared `collisions` and declared `shared_overlaps` across active strands before merge. |
| `vine changelog [entry]` | Record changes under `## [Unreleased]` (`--ensure-unreleased`, `--section`, `--check`) or queue/list/assemble epic changelog entries in Redis (`--epic`, `--local`, `--list`, `--assemble`, `--json`). |
| `vine gate [--skeleton] [--amend-contract] [--shared <paths>] [--json] [-- <cmd...>]` | Evaluate Keys 1 & 2 (merge-tree, build/tests, changelog, `--own`, `--shared`, `--seal`). |
| `vine submit [task_id\|path] --author <agent_id> [...]` | Evaluate Keys 1–2, mark `READY_FOR_AUDIT`, and emit Rhizo `STRAND_SUBMITTED` tickets. |
| `vine audit inspect [task_id\|path] [--json]` | Print live `<parentBranch>...HEAD` diff, Merge & Shared-File Forensics (`orig_base_commit`, `upstream_commits_since_fork`, `shared_overlap_files`, `merge_commits` with `diff_cc`), & Six-Pillar Rubric; stamp `inspected_tree_sha`. |
| `vine audit approve <task_id> --auditor <id> --ticket <hex> --evidence <text>` | Ratify Key 3 (`AUDIT_RATIFIED`); `--force` and `--weave` are strictly banned. |
| `vine audit reject <task_id> --auditor <id> --reason <text>` | Mark `AUDIT_REJECTED` with recorded defects for Delta Re-Pump remediation. |
| `vine audit status` / `vine audit set-ticket` | Query audit state or register a delivery ticket SHA-256 hash in Redis. |
| `vine weave [<task_id>] [--base <ref>]` | Lead Orchestrator fast-forwards ratified strand into `--base` and prunes workspace. |
| `vine sync [--parent <ref>] [--rebase]` | Re-sync diverged parent/epic changes (merge by default, returning `conflicted_files` on conflict), refresh `intended_merge_base`, and clear stale Key 2/Key 3 tokens. |
| `vine own <task_id> [--add <paths>] [--remove <paths>] [--set <paths>] [--repo <path>] [--json]` | Inspect or atomically update `owned_paths` (enforcing sibling disjointness and clearing stale Key 2/3 tokens). |
| `vine prune [task_id] [--task <id>] [--max-age <hours>] [--all-machines] [--apply]` | Garbage-collect merged/stale strands, or target a single `<task_id>` (alias `drop`). |
| `vine guide <install\|check\|uninstall>` | Manage the Vine Coordination Guide block in `AGENTS.md`. |

### Standard Operating Procedure (Summary)

1. **Provision Isolated Strand**: Run `vine new <task_id> --branch strand/<task_id>` and perform all edits, builds, and tests exclusively inside `strand_path`.
2. **Update Changelog**: If a changelog exists (`CHANGELOG.md`, etc.), record changes under `## [Unreleased]` with `vine changelog "..."`.
3. **Submit Strand (Keys 1 & 2)**: Run `vine submit --author <unique_rhizo_name>` (never a generic role title). Designated `@auditor` agents MUST be registered in Rhizo before `vine submit` runs so per-auditor `audit_ticket`s are minted; commit canonical trunk `ROADMAP.md` / `.garden/seeds/` on `main` prior to `vine new` or `vine weave`.
4. **Independent Key 3 Audit**: A separate `@auditor` runs `vine audit inspect <task_id>`, verifies all Six Pillars (with Pillar 6 Anti-Heuristic overriding Literal Fidelity) to 0 open defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`; reserve `INFO` strictly for zero-code-change observations) inside the strand's diff, includes an `Out-of-Scope Defects & Debt Spotted` section (or `None`) in the Auditor Report for the Lead Orchestrator to fix or sow via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn), auto-framing (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode) and immediately auto-draining `blazing`, `high`, `medium`, and north-star-relevant follow-up seeds wave-by-wave (pausing only for genuinely irreversible/destructive changes, unclear product direction, or explicit operator check-ins) while keeping `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog unless it directly intersects a file or subsystem touched in an active strand, all higher-priority north-star goals and optimizations are complete, or the operator explicitly asks for a hygiene sweep, and runs `vine audit approve --auditor <id> --ticket <hex> --evidence "..."` (min 20 chars) or `vine audit reject --reason "..."`.
5. **Epic & Trunk Weaving (Lead Only)**: Lead Orchestrator runs `vine weave <task_id> [--base epic/<slug>]`. Matching `.garden/seeds/<id>.toml` auto-harvest flips only top-level `status = "WOVEN"` and refreshes `updated_at`, preserving first-class seed framing fields (`framing_status` = `UNFRAMED` | `FRAMED` | `BYPASSED`, `frame_authority`, `frame_ref`, and `frame_packet`) byte-for-byte. Weaving `epic/*` into `main`/`master` enforces the **Epic-to-Main Integration Gate** (`ExitGateEpicIntegration = 13`).

### Key Configuration & Gate Exit Codes

- **Configuration**: `VINE_WORKSPACES_DIR`, `VINE_PROJECTS_DIR`, `VINE_PRIMARY_BRANCH`, `VINE_TEST_COMMAND`, `VINE_BUILD_COMMAND`, `VINE_VENV_POLICY`, and `vine.toml` (`[contracts]`, `[ownership]`, `[verification]`).
- **Cache & Timeouts**: `[cache]` in `vine.toml` and `VINE_CACHE_*` variables control ccache shims, prefix-map, sccache and Go `-trimpath` (see `docs/cache_normalization.md`). Test timeout (default 180s) comes from `--timeout/-t` on `vine gate`, `vine submit` and `vine weave`, `VINE_GATE_TIMEOUT`, `VINE_TEST_TIMEOUT`, or `[verification] timeout`.
- **Exit `5` (`GATE_CHANGELOG_VIOLATION`)**: Missing `## [Unreleased]` changelog update (bypass only via `--allow-no-changelog`).
- **Exit `6` (`ExitGateAuditViolation`)**: Self-audit attempt or invalid/missing auditor ratification.
- **Exit `8` (`ExitGateContractTampered`)**: Child strand edited, renamed, or deleted a sealed file (`--seal` / `[contracts].sealed_paths`) without `--amend-contract`. Pass `--amend-contract` on `vine gate` / `vine submit` for intentional contract updates (mutually exclusive with `--skeleton`; surfaces `[CONTRACT AMENDMENT]` in `vine audit inspect` and refreshes `epic/*` `sealed_hashes` on weave).
- **Exit `9` (`ExitGateOwnershipViolation`)**: Child strand modified paths outside `--own` / `--shared` / `[ownership]` or had an undeclared overlap with an active sibling strand (mutually or repo-declared `shared_paths` overlaps pass Key 2 and populate `shared_overlap_files`; sealed paths still take precedence unless `--amend-contract` is passed).
- **Exit `10` (`ExitGateStaleContract`)**: Upstream parent epic seal changed since strand creation; run `vine sync`.
- **Exit `11` (`ExitGateBaseDiverged`)**: Parent/base branch advanced (`commits_behind > 0`); enforced before Key 2 (`vine gate`/`vine submit`) and before Key 3 `audit_token` checks (`vine weave`). Run `vine sync`, resolve any conflicts, re-run `vine submit` (fresh full Key 2), and obtain a fresh Key 3 audit.
- **Exit `12` (`ExitGateRedMirage`)**: `--skeleton` failed Phase 1 compile, passed vacuously, missed `UNIMPLEMENTED_CONTRACT` markers, or contained passing/skipped cases.
- **Exit `13` (`ExitGateEpicIntegration`)**: Epic-to-Main weave failed (unwoven child strands, un-assembled Redis changelog entries, remaining `contract_primitives`, or full-suite failure).

*For the complete `vine submit` & `vine audit` flag reference, Pre-Submit Auditor Registration Invariant, Six-Pillar Audit SOP, Epic weaving & CI timer guidelines, and `vine.toml` / Redis manifest details, see [references/cli_and_sop.md](references/cli_and_sop.md).*

### Reference Index

- [references/wism_state_machine.md](references/wism_state_machine.md): Full WISM Mermaid & ASCII diagrams, 180s receipt & lease timeouts, and state definitions table.
- [references/cli_and_sop.md](references/cli_and_sop.md): Section 2 (CLI Reference & Lifecycle + all flags), Section 3 (Standard Operating Procedure for Agents), and Section 4 (Configuration, Contract Gates & Exit Codes).
