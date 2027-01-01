# /Users/eek/Development/garden/src/germinate.nim
# Botanical Task Germination Engine (dispatch, prompt, inline, status).

import std/[os, osproc, strutils, json]
import seed, trellis

const PromptFence10 = "``````````"

proc generateGerminatePrompt*(
  seed: Seed,
  workerName: string,
  role: string,
  roleSlug: string,
  project: string,
  contractFirst: bool = true,
  caps: ContractCapabilities = ContractCapabilities(),
  resolvedFramePacket: string = ""
): string =
  result = PromptFence10 & "markdown\n"
  result &= "# Swarm Germination Card: " & seed.title & " (@" & workerName & ")\n\n"
  result &= "You are **@" & workerName & "**, serving as **" & role & "** for project **" & project & "**.\n\n"
  result &= "### 1. Identity & Mandate\n"
  result &= "- **Unique Listener ID (agent_id)**: `" & workerName & "`\n"
  let roleTagInfo = if roleSlug.len > 0: " (routable via @" & roleSlug & " tag)" else: ""
  result &= "- **Triad Role**: " & role & roleTagInfo & "\n"
  result &= "- **Target Seed**: `" & seed.id & "` (" & seed.title & ")\n\n"
  result &= "### 2. Seed Specifications\n"
  result &= "- **ID**: `" & seed.id & "`\n"
  result &= "- **Title**: " & seed.title & "\n"
  result &= "- **Season**: " & seed.season & "\n"
  result &= "- **Sunlight**: " & seed.sunlight & "\n"
  result &= "- **Tags**: " & seed.tags.join(", ") & "\n"
  result &= "- **Status**: " & seed.status & "\n"
  let normFraming = normalizeFramingStatus(seed.framingStatus)
  let normAuth = normalizeFrameAuthority(seed.frameAuthority)
  result &= "- **Framing Status**: `" & normFraming & "`\n"
  if normAuth.len > 0:
    result &= "- **Frame Authority**: `" & normAuth & "`\n"
  if seed.frameRef.len > 0:
    result &= "- **Frame Ref**: `" & seed.frameRef & "`\n"
  result &= "\n"
  if normFraming == "FRAMED" and resolvedFramePacket.strip().len > 0:
    result &= "### Locked Problem Frame Packet\n"
    if normAuth.len > 0:
      result &= "- **Authority**: `" & normAuth & "`\n"
    if seed.frameRef.len > 0:
      result &= "- **Source**: `" & seed.frameRef & "`\n"
    result &= "\n" & resolvedFramePacket.strip() & "\n\n"
  result &= "### 3. Immediate Onboarding Actions (FIRST TURN EXECUTION)\n"
  result &= "```bash\n"
  result &= "export RHIZO_AGENT_ID=\"" & workerName & "\"\n"
  result &= "export RHIZO_AGENT_NAME=\"" & workerName & "\"\n"
  let tagsStr = project & (if roleSlug.len > 0: "," & roleSlug else: "")
  result &= "rhizo open \"" & workerName & "\" \"" & tagsStr & "\"\n"
  result &= "```\n\n"
  if role.toLowerAscii.contains("audit") or roleSlug == "auditor" or workerName.toLowerAscii.contains("audit"):
    result &= "### 4. Adversarial Auditor Mandate (Key 3 Gatekeeper — Gate C)\n"
    result &= "1. Receive submitted strands from workers (`vine submit`).\n"
    result &= "2. Inspect the submitted strand diff and Six-Pillar rubric: `vine audit inspect <strand>`.\n"
    result &= "3. Perform adversarial audit across the Six Pillars: (1) Two-Point Diff, (2) Holistic Integration, (3) Literal Fidelity (subordinate to Pillar 6), (4) Replacement Purge (`CRIT-UNPURGED-LEGACY`: reject via `vine audit reject --defect CRIT-UNPURGED-LEGACY ...` whenever any `DELETE`-disposition legacy path, dual-write shim, or fallback remains in the diff or untouched in base files), (5) Structural Assertion Rigor & Risk-Driven Testing (complete equality and negative controls strictly for runtime behavior or wire/schema/security contracts; never demand tests for non-behavioral edits or tighten prose-policing tests), (6) Anti-Heuristic & Non-Arbitrary Decision Logic (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC` — Pillar 6 overrides Literal Fidelity if a spec itself prescribed a heuristic).\n"
    result &= "4. Enforce Altitude Check (Checkpoint 3 alongside Pillar 6): inspect both code-level and design-level diffs against `CRIT-WRONG-ALTITUDE` (`CRIT-NARROW-BANDAID` for symptom patches ignoring sibling paths | `CRIT-MONOLITH-ACCRETION` for appending new lifecycles onto multi-concern files | `CRIT-CONVOLUTED-BLOAT` for speculative ungrounded abstractions or generic grab-bag modules; cohesive sibling extraction from multi-lifecycle files is required and never misflagged as bloat), verify the worker's `Altitude Framing` and `Module Cohesion` Claim Bundle disclosure (and any Phase 0 `frame-problem` Break-It Test Recipe), and reject if unresolved.\n"
    result &= "5. Enforce Changeset Minimalism (`prune-changeset` Gate C): compare against 1–2 base siblings and reject (`CRIT-INVENTED-PATTERN`, `CRIT-UNNECESSARY-HUNK`, `CRIT-SIDE-EFFECT-BLOAT`, `CRIT-TEST-BLOAT` including prose-policing / proof-of-edit / constant-mirroring / mock-call echo tests, `CRIT-HYGIENE-DRIFT`) while honoring the Audit-Resolution Guard (inspect prior `vine audit` rejections, `--seal` paths, and locked `frame-problem` packets so defect/contract fixes are never stripped), and enforce Merge-Reconciliation Integrity via `vine audit inspect` `git diff --cc` and `upstream_commits_since_fork` (`CRIT-SIBLING-CLOBBER` for silently dropped/reverted upstream sibling changes and `CRIT-SEMANTIC-CONFLICT` for mechanically clean merges introducing logical/semantic conflicts across shared files/subsystems).\n"
    result &= "6. If ANY open in-scope defect of any severity (`CRIT`, `HIGH`, `MED`, or `LOW` — unused imports, lock bugs, edge cases, stale comments; reserve `INFO` strictly for zero-code-change observations) exists: `vine audit reject <strand> --auditor " & workerName & " --reason <findings> [--ticket <hex>] [--defect <tag>]`.\n"
    result &= "7. If 0 open defects of any severity remain in scope and sound: `vine audit approve <strand> --auditor " & workerName & " --ticket <hex> --evidence <evidence> --notes <notes>` (every Auditor Report MUST include the required `Out-of-Scope Defects & Debt Spotted` section — write `None` only when zero were observed; Lead Orchestrator fixes or sows real items via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn), auto-draining `blazing`/`high`/`medium` and north-star seeds wave-by-wave while keeping `sunlight = \"low\"` debt as `SOWN` backlog unless it intersects an active strand, higher-priority north-star goals and optimizations are complete, or the operator asks for a hygiene sweep).\n"
    result &= "8. Report completion to Orchestrator and return to listening: `rhizo listen " & workerName & "`\n"
    if contractFirst:
      result &= "\n" & formatTrellisGuidanceSection(caps, "auditor", "epic/" & seed.id)
  elif roleSlug == "architect" or role.toLowerAscii.contains("architect") or workerName.toLowerAscii.contains("architect"):
    result &= "### 4. Architect Advisory Mandate (Read-Only — Gate A)\n"
    result &= "1. Analyze system architecture, contracts, and edge cases without mutating implementation files.\n"
    result &= "2. Enforce Gate A (Design & Task-Spec Anti-Heuristic Gate): reject arbitrary 'sufficiency' cutoffs, magic count/score thresholds, word/substring/prefix matching for control flow, hardcoded canned templates, or static word-blacklist pseudo-gates (`CRIT-HEURISTIC-SPEC`).\n"
    result &= "3. Enforce Gate A Altitude Check (`altitude-check` Checkpoints 1–2, anchored to any Phase 0 `frame-problem` Problem Frame Packet): zoom out to callers/siblings/lifecycle ownership and zoom in to `file:line` mechanics; reject (`CRIT-WRONG-ALTITUDE`: `CRIT-NARROW-BANDAID` | `CRIT-MONOLITH-ACCRETION` | `CRIT-CONVOLUTED-BLOAT`) narrow symptom patches, monolith accretion onto multi-concern files, or speculative premature bloat and generic grab-bag modules.\n"
    result &= "4. Deliver concrete design specs, invariant checks, and interface guidance to the Orchestrator.\n"
    result &= "5. Return to listening when done: `rhizo listen " & workerName & "`\n"
    if contractFirst:
      result &= "\n" & formatTrellisGuidanceSection(caps, "architect", "epic/" & seed.id)
  else:
    result &= "### 4. Germination Mandate (Gate B)\n"
    if contractFirst:
      result &= "1. Provision an isolated Vine strand off integration branch: `vine new seed-" & seed.id & " --parent epic/" & seed.id & " --own \"<owned_paths>\"`\n"
    else:
      result &= "1. Provision an isolated Vine strand: `vine new seed-" & seed.id & "`\n"
    result &= "2. Implement capabilities fulfilling '" & seed.title & "' without heuristic shortcuts, arbitrary 'sufficiency' cutoffs, word/substring control-flow branches, or canned templates, and disclose all new decision/transition mechanisms PLUS `Altitude Framing`, `Module Cohesion`, and the required `Out-of-Scope Defects & Debt Spotted` section (write `None` only when zero were observed; Lead Orchestrator fixes or sows real items via `garden plant` with appropriate `--sunlight` (`blazing` | `high` | `medium` | `low`; never pure `INFO`/cosmetic churn), auto-draining `blazing`/`high`/`medium` and north-star seeds wave-by-wave while keeping `sunlight = \"low\"` debt as `SOWN` backlog unless it intersects an active strand, higher-priority north-star goals and optimizations are complete, or the operator asks for a hygiene sweep; `altitude-check` Checkpoint 3: balanced systemic altitude and cohesive module placement without `CRIT-NARROW-BANDAID`, `CRIT-MONOLITH-ACCRETION`, or `CRIT-CONVOLUTED-BLOAT`, honoring any Phase 0 `frame-problem` Problem Frame Packet) in your Deliverable Claim Bundle.\n"
    result &= "3. Pre-Submit Self-Prune (`prune-changeset` Gate B): inspect 1–2 base siblings for idiom parity (`CRIT-INVENTED-PATTERN`), apply the 4-step hunk necessity check honoring the Audit-Resolution Guard (`CRIT-UNNECESSARY-HUNK`), strip extra pre-locks/hot-path logs/unneeded wrappers (`CRIT-SIDE-EFFECT-BLOAT`), apply Risk-Driven Testing (zero new tests for non-behavioral edits; no prose-policing, proof-of-edit, constant-mirroring, or mock-call echo tests) and fold behavioral tests into existing `tests/test_*.*` suites (`CRIT-TEST-BLOAT`), strip ceremony/ticket labels from code/tests, check sibling `git merge-tree --write-tree`, stage explicitly with `git add <path>` (never `git add -A`; `CRIT-HYGIENE-DRIFT`), and disclose `Changeset Minimalism`, `Shared-File Reconciliation` (overlapping files, sibling upstream changes preserved, and zero-clobber verification when `shared_overlap_files` or merge commits exist, or `None`), and `Replacement Purge` (deleted legacy files/symbols/fallbacks, or locked `KEEP_TEMP` + sown sunset seed ID / `KEEP_BOTH` disposition, or `None`) in Claim Bundle `## 2.6. Altitude Framing & Changeset Minimalism`.\n"
    result &= "4. Record changelog entry if `CHANGELOG.md` exists: `vine changelog \"<entry>\" [--section <Added|Changed|Fixed>]` (on epic child strands `--parent epic/" & seed.id & "`, this auto-queues to Redis without editing `CHANGELOG.md` on disk to eliminate parallel sibling merge conflicts; never edit `CHANGELOG.md` directly on epic child strands unless explicitly directed with `--local`). Before weaving `epic/" & seed.id & "` into `main`, the Lead Orchestrator inspects with `vine changelog --list --epic epic/" & seed.id & "`, runs `vine changelog --assemble --epic epic/" & seed.id & "`, and commits `CHANGELOG.md` (enforced by `ExitGateEpicIntegration = 13`).\n"
    result &= "5. Verify Three-Key Gate (Keys 1 & 2): `vine gate`\n"
    result &= "6. Submit for independent audit: `vine submit` (THE WORKER IS NOT THE AUDITOR; independent auditor will audit).\n"
    result &= "7. Report completion and return to listening: `rhizo listen " & workerName & "`\n"
    if contractFirst:
      result &= "\n" & formatTrellisGuidanceSection(caps, "implementer", "epic/" & seed.id)
  result &= PromptFence10 & "\n"

proc generateGerminatePrompt*(
  seed: Seed,
  workerName: string,
  role: string,
  project: string,
  contractFirst: bool = true,
  caps: ContractCapabilities = ContractCapabilities(),
  resolvedFramePacket: string = ""
): string =
  let slug = if role.toLowerAscii.contains("architect"): "architect"
             elif role.toLowerAscii.contains("audit"): "auditor"
             elif role.toLowerAscii.contains("implement"): "implementer"
             else: ""
  generateGerminatePrompt(seed, workerName, role, slug, project, contractFirst, caps, resolvedFramePacket)

proc buildTrellisGerminateMeta(seedId: string, caps: ContractCapabilities): JsonNode =
  result = caps.toJson()
  result["epic_branch"] = %("epic/" & seedId)
  result["stages"] = %*[
    {
      "stage": "1.5",
      "name": "Trellis Polyglot Contract Capability Discovery (garden trellis discover)",
      "status": "COMPLETED"
    },
    {
      "stage": "3.5",
      "name": "Pre-Plan Contract Skeleton Strand (epic/" & seedId & ", --skeleton --seal, --own)",
      "status": "READY"
    }
  ]

proc checkGerminationFraming(s: var Seed, root: string, allowUnframed: bool): tuple[ok: bool, err: string, resolvedPacket: string, errJson: JsonNode] =
  let normStatus = normalizeFramingStatus(s.framingStatus)
  let (valid, fErr, resolved) = validateSeedFraming(s, root)
  if not valid:
    if allowUnframed and normStatus == "UNFRAMED":
      s.framingStatus = "BYPASSED"
      s.frameAuthority = "BYPASS"
      return (true, "", "", nil)
    let errJson = %*{
      "status": "unframed",
      "error": fErr,
      "seed_id": s.id,
      "framing_status": normStatus,
      "frame_ref": s.frameRef
    }
    return (false, fErr, "", errJson)
  return (true, "", resolved, nil)

proc germinateDispatch*(seedId: string, projectRoot: string = "", customQueue: string = "", contractFirst: bool = true, requireSpec: string = "", allowUnframed: bool = false): (bool, string, JsonNode) =
  let root = if projectRoot.len > 0: projectRoot else: findProjectRoot()
  let effectiveCf = contractFirst and resolveGardenContractFirst(root)
  var s: Seed
  try:
    s = loadSeed(seedId, root)
  except CatchableError as e:
    return (false, "Seed not found: '" & seedId & "' (" & e.msg & ")", nil)

  let frameCheck = checkGerminationFraming(s, root, allowUnframed)
  if not frameCheck.ok:
    return (false, frameCheck.err, frameCheck.errJson)

  let proj = resolveCanonicalProjectName(root)
  let queue = if customQueue.len > 0: customQueue else: "queue:" & proj & ":tasks"
  let subject = "seed-" & s.id & ": " & s.title

  var taskPayload = %*{
    "task_id": "seed-" & s.id,
    "seed_id": s.id,
    "project": proj,
    "title": s.title,
    "season": s.season,
    "sunlight": s.sunlight,
    "tags": s.tags,
    "contract_first": effectiveCf,
    "framing_status": normalizeFramingStatus(s.framingStatus),
    "frame_authority": normalizeFrameAuthority(s.frameAuthority),
    "frame_ref": s.frameRef,
    "instructions": (if effectiveCf:
      "Execute Contract-First Trellis workflow for '" & s.title & "' on epic/" & s.id & ": Stage 1.5 (garden trellis discover), Stage 3.5 skeleton (vine submit --skeleton --seal), and child strands with disjoint --own paths."
    else:
      "Implement capabilities fulfilling '" & s.title & "'. Use isolated Vine strand."),
    "status": "DISPATCHED"
  }
  if normalizeFramingStatus(s.framingStatus) == "FRAMED" and frameCheck.resolvedPacket.strip().len > 0:
    taskPayload["frame_packet"] = %frameCheck.resolvedPacket

  var trellisMeta: JsonNode = nil
  if effectiveCf:
    let caps = discoverContractCapabilities(root)
    trellisMeta = buildTrellisGerminateMeta(s.id, caps)
    taskPayload["trellis"] = trellisMeta

  let cleanRequire = requireSpec.strip()
  if cleanRequire.len > 0:
    taskPayload["require"] = %cleanRequire

  let body = $taskPayload

  # Enqueue to Rhizo
  var cmd = "rhizo enqueue " & quoteShell(queue) & " --subject " & quoteShell(subject) & " --body " & quoteShell(body)
  if cleanRequire.len > 0:
    cmd &= " --require " & quoteShell(cleanRequire)
  var enqueued = false
  var msgId = ""
  var errMsg = ""
  try:
    let (resOut, resCode) = execCmdEx(cmd)
    if resCode == 0:
      enqueued = true
      msgId = resOut.strip()
    else:
      errMsg = if resOut.strip().len > 0: resOut.strip() else: "rhizo enqueue exited with code " & $resCode
  except CatchableError as e:
    errMsg = e.msg

  if not enqueued:
    let errJson = %*{
      "status": "dispatch_failed",
      "action": "dispatch",
      "seed_id": s.id,
      "queue": queue,
      "enqueued": false,
      "error": errMsg
    }
    return (false, "Failed to enqueue seed '" & s.id & "' to " & queue & " via rhizo: " & errMsg, errJson)

  s.status = "DISPATCHED"
  discard saveSeed(s, root)

  var resJson = newJObject()
  resJson["status"] = %"ok"
  resJson["action"] = %"dispatch"
  resJson["seed_id"] = %s.id
  resJson["queue"] = %queue
  resJson["enqueued"] = %enqueued
  resJson["message"] = %msgId
  resJson["contract_first"] = %effectiveCf
  if cleanRequire.len > 0:
    resJson["require"] = %cleanRequire
  if effectiveCf and not trellisMeta.isNil:
    resJson["trellis"] = trellisMeta
  resJson["seed"] = s.toJson()
  resJson["task"] = taskPayload

  return (true, "Dispatched seed '" & s.title & "' (" & s.id & ") to " & queue, resJson)

proc germinatePrompt*(seedId: string, targetWorker: string = "", projectRoot: string = "", inlineOutput: bool = false, contractFirst: bool = true, allowUnframed: bool = false): (bool, string, JsonNode) =
  let root = if projectRoot.len > 0: projectRoot else: findProjectRoot()
  let effectiveCf = contractFirst and resolveGardenContractFirst(root)
  var s: Seed
  try:
    s = loadSeed(seedId, root)
  except CatchableError as e:
    return (false, "Seed not found: '" & seedId & "' (" & e.msg & ")", nil)

  let frameCheck = checkGerminationFraming(s, root, allowUnframed)
  if not frameCheck.ok:
    return (false, frameCheck.err, frameCheck.errJson)

  let caps = if effectiveCf: discoverContractCapabilities(root) else: ContractCapabilities()
  let proj = resolveCanonicalProjectName(root)
  let tempBaseDir = (if dirExists("/tmp"): "/tmp" else: getTempDir()) / ("garden-" & proj)
  createDir(tempBaseDir)
  
  type WorkerInfo = tuple[name: string, roleSlug: string, role: string]
  var usedNames: seq[string] = @[]
  let archName = allocateUniqueCodename(proj, "architect", usedNames)
  let auditName = allocateUniqueCodename(proj, "auditor", usedNames)
  let implName = allocateUniqueCodename(proj, "implementer", usedNames)

  var defaultWorkers: seq[WorkerInfo] = @[
    (archName, "architect", "Staff Systems Architect"),
    (auditName, "auditor", "Verification & Adversarial Auditor"),
    (implName, "implementer", "DevEx & Implementation Lead")
  ]

  var workers: seq[WorkerInfo] = defaultWorkers

  if targetWorker.len > 0:
    let tw = targetWorker.toLowerAscii()
    workers = @[]
    for w in defaultWorkers:
      if w.name.toLowerAscii() == tw or w.name.toLowerAscii().contains(tw) or
         w.roleSlug.toLowerAscii() == tw or w.role.toLowerAscii().contains(tw):
        workers.add(w)
    if workers.len == 0:
      let customUid = allocateUniqueCodename(proj, targetWorker, usedNames)
      workers.add((customUid, targetWorker.toLowerAscii(), targetWorker & " (Swarm Worker)"))

  var promptBlocks: seq[string] = @[]
  var jPrompts = newJArray()
  var summaryMsg = "================================================================================\n"
  summaryMsg &= "  GARDEN GERMINATION: Seed '" & s.title & "' (" & s.id & ")\n"
  summaryMsg &= "================================================================================\n"
  if effectiveCf:
    summaryMsg &= "Contract-First Trellis: ACTIVE (epic/" & s.id & ")\n"
  summaryMsg &= "Generated " & $workers.len & " worker bootstrap prompt card(s) in:\n"
  summaryMsg &= "  " & tempBaseDir & "/\n\n"

  var allPromptsBuf = "# Germination Prompts: " & s.title & " (" & s.id & ")\n\n"

  for idx, w in workers:
    let p = generateGerminatePrompt(s, w.name, w.role, w.roleSlug, proj, effectiveCf, caps, frameCheck.resolvedPacket)
    promptBlocks.add(p)

    let workerFilePath = tempBaseDir / ("germinate-" & s.id & "-" & w.name & ".md")
    writeFile(workerFilePath, p)
    if w.roleSlug.len > 0 and w.roleSlug != w.name:
      let roleFilePath = tempBaseDir / ("germinate-" & s.id & "-" & w.roleSlug & "-" & w.name & ".md")
      writeFile(roleFilePath, p)

    allPromptsBuf &= "## @" & w.name & " (" & w.role & ")\n\n"
    allPromptsBuf &= p & "\n\n"

    summaryMsg &= "  " & $(idx + 1) & ". @" & w.name & " (" & w.role & ")\n"
    summaryMsg &= "     File: " & workerFilePath & "\n\n"

    var jw = newJObject()
    jw["worker"] = %w.name
    jw["role_slug"] = %w.roleSlug
    jw["role"] = %w.role
    jw["file_path"] = %workerFilePath
    jw["prompt"] = %p
    jPrompts.add(jw)

  let allFilePath = tempBaseDir / ("germinate-" & s.id & "-all.md")
  writeFile(allFilePath, allPromptsBuf)

  summaryMsg &= "  All Cards Combined:\n"
  summaryMsg &= "     File: " & allFilePath & "\n\n"
  summaryMsg &= "Instructions for operator:\n"
  summaryMsg &= "  1. Open a new terminal tab / session for each worker in your detected harness.\n"
  summaryMsg &= "  2. Copy each prompt card (using the copy command or opening the file) and paste into the session.\n"
  summaryMsg &= "  3. Once pasted, verify cluster registration: rhizo who\n"
  summaryMsg &= "================================================================================"

  s.status = "PROMPTED"
  discard saveSeed(s, root)

  var resJson = newJObject()
  resJson["status"] = %"ok"
  resJson["action"] = %"prompt"
  resJson["seed_id"] = %s.id
  resJson["count"] = %workers.len
  resJson["contract_first"] = %effectiveCf
  if effectiveCf:
    resJson["trellis"] = buildTrellisGerminateMeta(s.id, caps)
  resJson["temp_dir"] = %tempBaseDir
  resJson["all_file_path"] = %allFilePath
  resJson["prompts"] = jPrompts
  resJson["seed"] = s.toJson()

  let finalMsg = if inlineOutput: promptBlocks.join("\n") else: summaryMsg
  return (true, finalMsg, resJson)

proc germinateInline*(seedId: string, projectRoot: string = "", contractFirst: bool = true, allowUnframed: bool = false): (bool, string, JsonNode) =
  let root = if projectRoot.len > 0: projectRoot else: findProjectRoot()
  let effectiveCf = contractFirst and resolveGardenContractFirst(root)
  var s: Seed
  try:
    s = loadSeed(seedId, root)
  except CatchableError as e:
    return (false, "Seed not found: '" & seedId & "' (" & e.msg & ")", nil)

  let frameCheck = checkGerminationFraming(s, root, allowUnframed)
  if not frameCheck.ok:
    return (false, frameCheck.err, frameCheck.errJson)

  let stage1Name = "Research & Understanding (Fact-Check Gate)"
  let stage2Name = "Product & System Architecture Design"
  let stage3Name = "Adversarial Design Review & Three-Key Verification"

  var jStages = newJArray()
  jStages.add(%*{"stage": 1, "name": stage1Name, "status": "COMPLETED"})
  jStages.add(%*{"stage": 2, "name": stage2Name, "status": "COMPLETED"})
  jStages.add(%*{"stage": 3, "name": stage3Name, "status": "COMPLETED"})

  s.status = "GERMINATED"
  discard saveSeed(s, root)

  var resJson = newJObject()
  resJson["status"] = %"ok"
  resJson["action"] = %"inline"
  resJson["seed_id"] = %s.id
  resJson["lifecycle_stage"] = %"GERMINATED"
  resJson["contract_first"] = %effectiveCf
  resJson["framing_status"] = %normalizeFramingStatus(s.framingStatus)
  resJson["frame_authority"] = %normalizeFrameAuthority(s.frameAuthority)
  resJson["frame_ref"] = %s.frameRef
  resJson["stages"] = jStages
  resJson["seed"] = s.toJson()

  var msg = "[garden] Germinated seed '" & s.title & "' (" & s.id & ") via 3-Stage Dialectical Pump"
  if effectiveCf:
    let caps = discoverContractCapabilities(root)
    resJson["trellis"] = buildTrellisGerminateMeta(s.id, caps)
    let langLabel = if caps.language.len > 0: caps.language else: "auto"
    msg &= " (Contract-First Trellis Active):\n"
    msg &= "  [1/3] " & stage1Name & " ..... [COMPLETED]\n"
    msg &= "  [1.5] Trellis Contract Discovery (" & langLabel & ") ...... [COMPLETED]\n"
    msg &= "  [2/3] " & stage2Name & " .............. [COMPLETED]\n"
    msg &= "  [3/3] " & stage3Name & " .... [COMPLETED]\n"
    msg &= "  [3.5] Contract Skeleton on epic/" & s.id & " (--skeleton --seal, --own) [READY]\n"
  else:
    msg &= ":\n"
    msg &= "  [1/3] " & stage1Name & " ..... [COMPLETED]\n"
    msg &= "  [2/3] " & stage2Name & " .............. [COMPLETED]\n"
    msg &= "  [3/3] " & stage3Name & " .... [COMPLETED]\n"
  msg &= "Lifecycle updated: GERMINATED"

  return (true, msg, resJson)

proc germinateStatus*(seedId: string, projectRoot: string = "", contractFirst: bool = true): (bool, string, JsonNode) =
  let root = if projectRoot.len > 0: projectRoot else: findProjectRoot()
  let effectiveCf = contractFirst and resolveGardenContractFirst(root)
  var s: Seed
  try:
    s = loadSeed(seedId, root)
  except CatchableError as e:
    return (false, "Seed not found: '" & seedId & "' (" & e.msg & ")", nil)

  let (framingValid, _, _) = validateSeedFraming(s, root)
  let normFraming = normalizeFramingStatus(s.framingStatus)
  let normAuth = normalizeFrameAuthority(s.frameAuthority)

  var resJson = newJObject()
  resJson["status"] = %"ok"
  resJson["action"] = %"status"
  resJson["seed_id"] = %s.id
  resJson["lifecycle_stage"] = %s.status
  resJson["contract_first"] = %effectiveCf
  resJson["framing_status"] = %normFraming
  resJson["frame_authority"] = %normAuth
  resJson["frame_ref"] = %s.frameRef
  resJson["framing_valid"] = %framingValid
  if effectiveCf:
    let caps = discoverContractCapabilities(root)
    resJson["trellis"] = buildTrellisGerminateMeta(s.id, caps)
  resJson["seed"] = s.toJson()

  var msg = "==========================================================\n"
  msg &= "  Seed Lifecycle: " & s.title & " (" & s.id & ")\n"
  msg &= "==========================================================\n"
  msg &= "Status:   " & s.status & "\n"
  msg &= "Framing:  " & normFraming & (if normAuth.len > 0: " (" & normAuth & ")" else: "") & (if framingValid: "" else: " [INVALID]") & "\n"
  if s.frameRef.len > 0:
    msg &= "FrameRef: " & s.frameRef & "\n"
  msg &= "Season:   " & s.season & "\n"
  msg &= "Sunlight: " & s.sunlight & "\n"
  msg &= "Tags:     " & s.tags.join(", ") & "\n"
  msg &= "Created:  " & s.createdAt & "\n"
  msg &= "Updated:  " & s.updatedAt & "\n"
  msg &= "File:     " & s.filePath & "\n"

  let lifecycle = case s.status.toUpperAscii()
    of "SOWN": "[SOWN] -> DISPATCHED -> GERMINATING -> GERMINATED"
    of "DISPATCHED": "SOWN -> [DISPATCHED] -> GERMINATING -> GERMINATED"
    of "PROMPTED": "SOWN -> [PROMPTED] -> GERMINATING -> GERMINATED"
    of "GERMINATING": "SOWN -> DISPATCHED -> [GERMINATING] -> GERMINATED"
    of "GERMINATED": "SOWN -> DISPATCHED -> GERMINATING -> [GERMINATED]"
    else: "Stage: [" & s.status & "]"
  msg &= "Pipeline: " & lifecycle

  return (true, msg, resJson)

proc doGerminate*(
  action: string,
  seedId: string,
  targetWorker: string = "",
  projectDir: string = "",
  jsonOutput: bool = false,
  inlineOutput: bool = false,
  customQueue: string = "",
  contractFirst: bool = true,
  requireSpec: string = "",
  allowUnframed: bool = false
): int =
  let normAction = action.toLowerAscii().strip()
  let effectiveCf = contractFirst and resolveGardenContractFirst(projectDir)
  var ok = false
  var msg = ""
  var jNode: JsonNode = nil

  case normAction
  of "dispatch":
    (ok, msg, jNode) = germinateDispatch(seedId, projectDir, customQueue, effectiveCf, requireSpec = requireSpec, allowUnframed = allowUnframed)
  of "prompt":
    (ok, msg, jNode) = germinatePrompt(seedId, targetWorker, projectDir, inlineOutput, effectiveCf, allowUnframed = allowUnframed)
  of "inline":
    (ok, msg, jNode) = germinateInline(seedId, projectDir, effectiveCf, allowUnframed = allowUnframed)
  of "status":
    (ok, msg, jNode) = germinateStatus(seedId, projectDir, effectiveCf)
  else:
    stderr.writeLine("[garden] Error: Unknown germinate action '" & action & "'. Valid actions: dispatch, prompt, inline, status.")
    return 1

  if not ok:
    if jsonOutput:
      if not jNode.isNil:
        echo pretty(jNode)
      else:
        echo $(%*{"status": "error", "error": msg})
    else:
      stderr.writeLine("[garden] Error: " & msg)
      if msg.contains("Seed not found"):
        let root = if projectDir.len > 0: projectDir else: findProjectRoot()
        try:
          let seeds = listSeeds(root)
          if seeds.len > 0:
            stderr.writeLine("\nAvailable seeds:")
            for s in seeds:
              stderr.writeLine("  - " & s.id & " (" & s.title & ") [" & s.status & "]")
          else:
            stderr.writeLine("\nNo seeds found. Sow one first with 'garden plant <title>'.")
        except CatchableError:
          discard
    return 1

  if jsonOutput:
    if not jNode.isNil:
      echo pretty(jNode)
    else:
      echo $(%*{"status": "ok", "message": msg})
  else:
    echo msg
  return 0
