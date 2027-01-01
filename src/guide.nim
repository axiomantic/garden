# /Users/eek/Development/garden/src/guide.nim
# Manages installable/uninstallable demarcated documentation blocks in AGENTS.md
# for the Garden Multi-Agent Swarm Orchestration Engine.

import std/[os, strutils]

const
  GuideVersion* = "v2.11"
  BeginMarker* = "<!-- BEGIN GARDEN GUIDE [" & GuideVersion & "] -->"
  EndMarker* = "<!-- END GARDEN GUIDE -->"
  MarkerPrefix* = "<!-- BEGIN GARDEN GUIDE"

const CanonicalGuideContent* = """
<!-- BEGIN GARDEN GUIDE [v2.11] -->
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
* **Phase 0 (`frame-problem` + `altitude-check` Checkpoint 1 + Intake Gate)**: Silent multi-source evidence pass against `HEAD`, plain-English `A0, A–D` walkthrough, Q1 `A0` alignment, and Problem Frame Packet lock attached directly to the seed (`garden plant --frame-ref/--frame-packet` or `garden frame <id> [--frame-authority INTERACTIVE|AUTONOMOUS_DEFAULT]`). In autonomous mode, run full Phase 0 framing, lock `(Recommended)` defaults with rationale (`frame_authority = "AUTONOMOUS_DEFAULT"`), and attach before germinating (`garden germinate` fails closed on `UNFRAMED` seeds; bypass strictly via `--allow-unframed`/`--bypass-frame` for doc/cosmetic-only edits). Run `rhizo who --all --json` first for the Active Swarm Fast-Path on standing `prompts`/`tmux` project or pool workers; on cold starts, use `ask_question` (never dump numbered lists in chat).
* **Phase 1–2 (`choose-personas`, `launch-workers`)**: Calibrate personas using `Session Default` model inheritance (no standalone model-pairing quizzes) and write worker cards/briefs to `/tmp/garden-<project>/`.
* **Phase 3 (`dialectical-pump`)**: Grounded RFD/RFC/Audit citing real tool evidence (zero theatrical dialogue), **Stage 1.5** `garden trellis discover`/`init`, **Gate A** (`CRIT-HEURISTIC-SPEC`, `CRIT-WRONG-ALTITUDE`), and **Stage 3.5** Contract Skeleton Strand on `epic/<slug>` (`vine submit --skeleton --seal`).
* **Phase 4 (`plan-implementation`)**: Coordinate locks, strands, and `--own` globs in `implementation_plan.md`; handle design drift via `addendum_<topic>.md` ratification (no unilateral deviations).
* **Phase 5 (`orchestrate-swarm` + `prune-changeset`)**: Dispatch tasks, enforce Gate B (`## 2.6. Altitude Framing & Changeset Minimalism` + explicit `git add <file>`) and Gate C Key 3 Six-Pillar Audit, weave via `vine weave`, or run two-wave `garden review`.

### 3. Core Garden Invariants
* **Orchestrator Non-Implementation & Project-Scoped Fleet**: The Lead Orchestrator is a conductor, not a coder. On `garden: <prompt>` with active workers or delegation directives, dispatch immediately over Rhizo without stalling; never poach workers assigned to another named project.
* **Capability-Aware Worker Modes & Fresh Subagent Per Task**: Match `subagents` (Antigravity IDE / OpenCode Desktop), `tmux` (`garden launch --tmux` on Codex CLI), or `prompts` (10-backtick cards). In `subagents` mode, NEVER reuse a subagent across different tasks or different Key 3 strand audits—spawn a fresh subagent with a fresh unique Rhizo identity (`rhizo name` + `rhizo open <name>`) per task and per audit, restrict `send_message` strictly to same-task follow-ups, and close finished handles with `rhizo close <name>`. Opaque non-interactive CLI subagents remain restricted to ad-hoc inspections.
* **Three-Checkpoint Quality Gates (Altitude, Minimalism & Anti-Heuristic)**:
  - **Altitude (`altitude-check`)**: Checkpoints 1–3 prevent `CRIT-WRONG-ALTITUDE` (`CRIT-NARROW-BANDAID` vs `CRIT-CONVOLUTED-BLOAT`).
  - **Changeset Minimalism (`prune-changeset`)**: Gate B self-prune, Gate C Key 3, and `garden review` Gate 4 enforce 1–2 base-sibling idiom match (`CRIT-INVENTED-PATTERN`), 4-step hunk necessity honoring the **Audit-Resolution Guard** (`CRIT-UNNECESSARY-HUNK`), zero extra locks/hot-path logs (`CRIT-SIDE-EFFECT-BLOAT`), risk-driven suite folding (test behavioral risk, never the diff; reject prose-policing, proof-of-edit, constant-mirroring, and mock-call echo tests as `CRIT-TEST-BLOAT`), and ceremony-tag scrubbing + explicit `git add <file>` (`CRIT-HYGIENE-DRIFT`).
  - **Anti-Heuristic Pillar 6**: Reject arbitrary thresholds, word/substring routing where structural checks belong, canned templates, and blacklists (`CRIT-HEURISTIC-SPEC` / `CRIT-HEURISTIC-HANDWAVE`), overriding Literal Fidelity when a spec itself prescribes a heuristic.
* **Auditor Merge-Clerk Decoupling**: `@auditor` runs `vine audit inspect` and approves/rejects Key 3 (`--evidence`, never `--force`); Lead Orchestrator runs `vine weave`, `ROADMAP.md` syncs, and release chores (`garden release`, `garden doctor`).
* **Contract-First Trellis & `ROADMAP.md` Decoupling**: Contract-First Trellis is default (`--no-trellis` only for trivial/light edits). `garden plant` writes `.garden/seeds/*.toml` without auto-mutating `ROADMAP.md`; run `garden roadmap --write` / `--sync` explicitly.
* **Auto-Drain Follow-Up Seeds (Priority-Tiered)**: Keep Key 3 strict on in-diff defects of any severity (`CRIT`, `HIGH`, `MED`, or `LOW`; reserve `INFO` strictly for zero-code-change observations). Always sow every real out-of-scope bug, failing test, doc drift, monolith, V1/V2 coexistence, or tech debt via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn). Auto-frame (`frame_authority = "AUTONOMOUS_DEFAULT"` in autonomous mode) and immediately auto-drain `blazing`, `high`, `medium`, and north-star-relevant follow-up seeds wave-by-wave (pause only for genuinely irreversible/destructive changes, unclear product direction, or explicit operator check-ins); keep `sunlight = "low"` out-of-scope debt tracked as `SOWN` backlog and do NOT auto-drain it ahead of higher-priority capability or north-star goals unless it directly intersects a file or subsystem touched in an active strand, all higher-priority north-star goals and optimizations are complete, or the operator explicitly asks for a hygiene sweep.
* **Operator Status Update & `Logs:` Format**: Lead turn-yield updates with ``**<Plain-English Step — Status>** · `<task_id>` ``, clickable `[@agent](conversation://<uuid>)` and `[file:line](file:///...)` links, 1-line bullets for 2+ items, and a single `Logs:` footer linking only observed files.
* **Post-Compaction Ceremony Restoration**: Preserve `SWARM_RUNTIME_STATE` across compaction and instruct the resurrected agent to immediately re-read `garden`, `frame-problem`, `altitude-check`, `orchestrate-swarm`, `prune-changeset`, `rhizo`, and `vine`.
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
