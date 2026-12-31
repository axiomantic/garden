# src/doctor.nim
# Read-only health diagnostics (and safe mechanical --fix) for the Garden/Rhizo/Vine triad.

import std/[os, osproc, strutils, json, uri]
import seed
import guide
import update
import journal

type
  DoctorToolCheck* = object
    name*: string
    installed*: bool
    path*: string
    version*: string

  DoctorGuideBlock* = object
    tool*: string
    present*: bool
    malformed*: bool
    version*: string
    expected*: string
    inSync*: bool
    status*: string
    detail*: string

  DoctorReport* = object
    projectDir*: string
    fixApplied*: bool
    redisStatus*: string
    redisMessage*: string
    binariesStatus*: string
    tools*: seq[DoctorToolCheck]
    guidesStatus*: string
    agentsMdPath*: string
    agentsMdExists*: bool
    guideBlocks*: seq[DoctorGuideBlock]
    siblingGuides*: seq[tuple[repo: string, path: string, status: string, detail: string]]
    strandsStatus*: string
    strandsTotal*: int
    strandsActive*: int
    strandsRemote*: int
    strandsDegradedRemote*: int
    strandsOrphaned*: int
    remoteTasks*: seq[string]
    degradedRemoteTasks*: seq[string]
    remoteIssues*: seq[tuple[taskId: string, missingRemoteRef: bool, missingRedisReports: bool, detail: string]]
    orphanedTasks*: seq[string]
    strandsDetail*: string
    gitRemoteStatus*: string
    gitRemoteConfigured*: bool
    gitRemoteName*: string
    gitRemoteUrl*: string
    gitRemoteDetail*: string
    journalStatus*: string
    journalPrefix*: string
    journalStream*: string
    journalReachable*: bool
    journalExists*: bool
    journalLength*: int64
    journalDetail*: string
    handlesStatus*: string
    handlesTotal*: int
    handlesActive*: int
    handlesStale*: int
    staleAgents*: seq[string]
    handlesInfo*: seq[tuple[agent: string, host: string, machineId: string, status: string]]
    handlesDetail*: string
    fixes*: seq[string]
    okCount*: int
    warnCount*: int
    failCount*: int
    overallStatus*: string
    ok*: bool

proc parseJsonOutput(raw: string): JsonNode =
  let trimmed = raw.strip()
  if trimmed.len == 0:
    return nil
  if trimmed.startsWith("{") or trimmed.startsWith("["):
    return parseJson(trimmed)
  for line in trimmed.splitLines():
    let t = line.strip()
    if t.startsWith("{") or t.startsWith("["):
      return parseJson(t)
  return nil

proc firstLineTrimmed(s: string): string =
  for line in s.splitLines():
    let t = line.strip()
    if t.len > 0:
      return t
  return ""

proc checkRedis(): tuple[status: string, message: string] =
  if findExe("rhizo").len == 0:
    return ("fail", "rhizo binary not found on PATH")
  try:
    let (outp, code) = execShellCmdEx("rhizo ping")
    let trimmed = outp.strip()
    if code == 0 and trimmed.toUpperAscii().contains("PONG"):
      return ("ok", "PONG")
    let msg = if trimmed.len > 0: trimmed else: "rhizo ping exited with code " & $code
    return ("fail", msg)
  except CatchableError as e:
    return ("fail", e.msg)

proc checkBinaries(gardenVersion: string): tuple[status: string, tools: seq[DoctorToolCheck]] =
  var tools: seq[DoctorToolCheck] = @[]
  var allInstalled = true
  for name in ["garden", "rhizo", "vine", "rift"]:
    let exePath = findExe(name)
    if exePath.len == 0:
      allInstalled = false
      tools.add(DoctorToolCheck(name: name, installed: false, path: "", version: ""))
      continue

    var ver = ""
    if name == "rift":
      let (vOut, vCode) = try: execShellCmdEx(quoteShell(exePath) & " --version") except CatchableError: ("", 1)
      if vCode == 0 and firstLineTrimmed(vOut).len > 0:
        ver = firstLineTrimmed(vOut)
      else:
        let (_, hCode) = try: execShellCmdEx(quoteShell(exePath) & " --help") except CatchableError: ("", 1)
        ver = if hCode == 0: "installed" else: "installed (help exit " & $hCode & ")"
    else:
      let (vOut, vCode) = try: execShellCmdEx(quoteShell(exePath) & " --version") except CatchableError: ("", 1)
      if vCode == 0 and firstLineTrimmed(vOut).len > 0:
        ver = firstLineTrimmed(vOut)
      elif name == "garden":
        ver = "garden v" & gardenVersion
      else:
        ver = "installed (version exit " & $vCode & ")"

    tools.add(DoctorToolCheck(name: name, installed: true, path: exePath, version: ver))

  let resStatus = if allInstalled: "ok" else: "fail"
  result = (resStatus, tools)

proc parseGuideMarker*(content: string, toolUpper: string): tuple[present: bool, malformed: bool, version: string] =
  let prefix = "<!-- BEGIN " & toolUpper & " GUIDE"
  let endMarker = "<!-- END " & toolUpper & " GUIDE -->"
  let hasBegin = content.contains(prefix)
  let hasEnd = content.contains(endMarker)
  if hasBegin xor hasEnd:
    return (false, true, "")
  if not hasBegin:
    return (false, false, "")
  var ver = ""
  for line in content.splitLines():
    if line.contains(prefix):
      let lb = line.find('[')
      let rb = if lb >= 0: line.find(']', lb + 1) else: -1
      if lb >= 0 and rb > lb:
        ver = line[lb + 1 ..< rb].strip()
      break
  return (true, false, ver)

proc checkAgentsGuides(root: string): tuple[
  status: string,
  agentsPath: string,
  exists: bool,
  blocks: seq[DoctorGuideBlock],
  siblings: seq[tuple[repo: string, path: string, status: string, detail: string]]
] =
  let agentsPath = root / "AGENTS.md"
  let exists = fileExists(agentsPath)
  let hasGardenToml = fileExists(root / "garden.toml")
  var blocks: seq[DoctorGuideBlock] = @[]
  var siblings: seq[tuple[repo: string, path: string, status: string, detail: string]] = @[]

  let content = if exists: readFile(agentsPath) else: ""

  # Garden guide check
  if not exists:
    blocks.add(DoctorGuideBlock(
      tool: "garden",
      present: false,
      malformed: false,
      version: "",
      expected: GuideVersion,
      inSync: false,
      status: if hasGardenToml: "fail" else: "warn",
      detail: "AGENTS.md not found"
    ))
  else:
    let st = checkGuide(agentsPath)
    let gm = parseGuideMarker(content, "GARDEN")
    case st
    of gsMalformed:
      blocks.add(DoctorGuideBlock(
        tool: "garden", present: false, malformed: true, version: gm.version,
        expected: GuideVersion, inSync: false, status: "fail",
        detail: "Malformed GARDEN GUIDE markers"
      ))
    of gsNotFound:
      blocks.add(DoctorGuideBlock(
        tool: "garden", present: false, malformed: false, version: "",
        expected: GuideVersion, inSync: false,
        status: if hasGardenToml: "fail" else: "warn",
        detail: "GARDEN GUIDE block missing"
      ))
    of gsInstalled:
      let matchesCanonical = content.contains(CanonicalGuideContent.strip())
      let verOk = (gm.version == GuideVersion) and matchesCanonical
      blocks.add(DoctorGuideBlock(
        tool: "garden", present: true, malformed: false, version: gm.version,
        expected: GuideVersion, inSync: verOk,
        status: if verOk: "ok" else: "fail",
        detail: if verOk: "in sync (" & GuideVersion & ")"
                else: "outdated or modified (found " & (if gm.version.len > 0: gm.version else: "unknown") & ", expected " & GuideVersion & ")"
      ))
    of gsFileMissing:
      discard

  # Rhizo and Vine guide checks
  for tool in ["rhizo", "vine"]:
    let upper = tool.toUpperAscii()
    if not exists:
      blocks.add(DoctorGuideBlock(
        tool: tool, present: false, malformed: false, version: "",
        expected: "", inSync: false, status: "warn", detail: "AGENTS.md not found"
      ))
      continue

    let m = parseGuideMarker(content, upper)
    if m.malformed:
      blocks.add(DoctorGuideBlock(
        tool: tool, present: false, malformed: true, version: m.version,
        expected: "", inSync: false, status: "fail",
        detail: "Malformed " & upper & " GUIDE markers"
      ))
    elif not m.present:
      blocks.add(DoctorGuideBlock(
        tool: tool, present: false, malformed: false, version: "",
        expected: "", inSync: false, status: "warn",
        detail: upper & " GUIDE block not present"
      ))
    else:
      var inSync = true
      var status = "ok"
      var detail = "present (" & (if m.version.len > 0: m.version else: "unknown") & ")"
      if findExe(tool).len > 0:
        try:
          let (cOut, cCode) = execShellCmdEx(tool & " guide check " & quoteShell(agentsPath))
          let upOut = cOut.toUpperAscii()
          if cCode != 0 or upOut.contains("[OUTDATED]") or upOut.contains("[MALFORMED]") or upOut.contains("[NOT FOUND]"):
            inSync = false
            status = "fail"
            detail = firstLineTrimmed(cOut)
            if detail.len == 0:
              detail = tool & " guide check exited with code " & $cCode
        except CatchableError:
          discard
      blocks.add(DoctorGuideBlock(
        tool: tool, present: true, malformed: false, version: m.version,
        expected: "", inSync: inSync, status: status, detail: detail
      ))

  # Sibling repos guide presence/parity (read-only)
  let parentDir = root.parentDir()
  if parentDir.len > 0 and dirExists(parentDir):
    for sib in ["garden", "rhizo", "vine"]:
      let sibDir = parentDir / sib
      let sibAgents = sibDir / "AGENTS.md"
      if sibDir != root and dirExists(sibDir) and fileExists(sibAgents):
        let sibContent = readFile(sibAgents)
        let gm = parseGuideMarker(sibContent, "GARDEN")
        let rm = parseGuideMarker(sibContent, "RHIZO")
        let vm = parseGuideMarker(sibContent, "VINE")
        if gm.malformed or rm.malformed or vm.malformed:
          siblings.add((sib, sibAgents, "warn", "malformed guide marker(s)"))
        elif not gm.present or not rm.present or not vm.present:
          siblings.add((sib, sibAgents, "warn", "missing one or more triad guide blocks"))
        else:
          let gMatch = gm.version == GuideVersion
          siblings.add((
            sib,
            sibAgents,
            if gMatch: "ok" else: "warn",
            "garden=" & gm.version & ", rhizo=" & rm.version & ", vine=" & vm.version
          ))

  var overall = "ok"
  for b in blocks:
    if b.status == "fail":
      overall = "fail"
      break
    elif b.status == "warn":
      overall = "warn"
  if overall == "ok":
    for s in siblings:
      if s.status == "warn":
        overall = "warn"
        break

  result = (overall, agentsPath, exists, blocks, siblings)

proc sanitizeRemoteUrl(rawUrl: string): string =
  let trimmed = rawUrl.strip()
  if trimmed.len == 0 or not trimmed.contains("://"):
    return trimmed
  try:
    var u = parseUri(trimmed)
    if u.username.len > 0 or u.password.len > 0:
      u.username = ""
      u.password = ""
      return $u
  except CatchableError:
    discard
  return trimmed

proc checkGitRemote(root: string, remoteStrandCount: int): tuple[
  status: string, configured: bool, remoteName: string, url: string, detail: string
] =
  let gitMarker = root / ".git"
  if not dirExists(gitMarker) and not fileExists(gitMarker):
    return ("ok", false, "", "", "not a git repository")
  try:
    let (rOut, rCode) = execShellCmdEx("git -C " & quoteShell(root) & " remote")
    if rCode != 0:
      return ("ok", false, "", "", "unable to inspect git remotes")
    var remotes: seq[string] = @[]
    for line in rOut.splitLines():
      let r = line.strip()
      if r.len > 0:
        remotes.add(r)
    if remotes.len == 0:
      if remoteStrandCount > 0:
        return ("warn", false, "", "", "no git remote configured (required for multi-host strands)")
      return ("ok", false, "", "", "no git remote configured (single-host mode)")
    let chosen = if "origin" in remotes: "origin" else: remotes[0]
    let (uOut, uCode) = execShellCmdEx("git -C " & quoteShell(root) & " config --get " & quoteShell("remote." & chosen & ".url"))
    let cleanUrl = if uCode == 0: sanitizeRemoteUrl(uOut) else: ""
    if cleanUrl.len > 0 and not cleanUrl.contains("://") and not cleanUrl.contains("@"):
      let reachable = dirExists(cleanUrl) or fileExists(cleanUrl)
      if not reachable and remoteStrandCount > 0:
        return ("warn", true, chosen, cleanUrl, chosen & "=" & cleanUrl & " (local remote path missing)")
    return ("ok", true, chosen, cleanUrl, if cleanUrl.len > 0: chosen & "=" & cleanUrl else: chosen & " configured")
  except CatchableError as e:
    return ("warn", false, "", "", e.msg)

proc checkRedisJournal(redisOk: bool, remoteStrandCount: int): tuple[
  status: string, prefix: string, stream: string, reachable: bool,
  exists: bool, length: int64, detail: string
] =
  let cfg = resolveRedisConfig()
  let streamKey = cfg.prefix & "journal"
  let tRes = redisExecRaw(["TYPE", streamKey], cfg = cfg, timeoutMs = 500)
  if not tRes.ok:
    if not redisOk:
      return ("warn", cfg.prefix, streamKey, false, false, 0, "Redis unreachable for " & streamKey)
    if remoteStrandCount > 0:
      return ("warn", cfg.prefix, streamKey, false, false, 0, "cannot reach " & streamKey & " (" & tRes.err & ")")
    return ("ok", cfg.prefix, streamKey, false, false, 0, "stream check skipped (direct Redis socket unavailable)")

  let keyType = tRes.value.strip().toLowerAscii()
  if keyType == "none":
    if remoteStrandCount > 0:
      return ("warn", cfg.prefix, streamKey, true, false, 0, streamKey & " missing while remote strands exist")
    return ("ok", cfg.prefix, streamKey, true, false, 0, streamKey & " not initialized yet")
  if keyType != "stream":
    return ("warn", cfg.prefix, streamKey, true, true, 0, streamKey & " has unexpected Redis type: " & keyType)

  let lenRes = redisExecRaw(["XLEN", streamKey], cfg = cfg, timeoutMs = 500)
  let streamLen = if lenRes.ok: (try: parseBiggestInt(lenRes.value.strip()).int64 except CatchableError: 0'i64) else: 0'i64
  return ("ok", cfg.prefix, streamKey, true, true, streamLen, streamKey & " (" & $streamLen & " entries)")

proc checkStrands(root: string): tuple[
  status: string, total: int, active: int, remote: int, degradedRemote: int, orphaned: int,
  remoteTasks: seq[string], degradedRemoteTasks: seq[string],
  remoteIssues: seq[tuple[taskId: string, missingRemoteRef: bool, missingRedisReports: bool, detail: string]],
  orphanedTasks: seq[string], detail: string
] =
  if findExe("vine").len == 0:
    return ("warn", 0, 0, 0, 0, 0, @[], @[], @[], @[], "vine binary not found on PATH")
  try:
    let (vOut, vCode) = execShellCmdEx("vine list --repo " & quoteShell(root) & " --json")
    if vCode != 0:
      let msg = firstLineTrimmed(vOut)
      return ("warn", 0, 0, 0, 0, 0, @[], @[], @[], @[], if msg.len > 0: msg else: "vine list exited with code " & $vCode)
    let j = parseJsonOutput(vOut)
    if j.isNil:
      return ("warn", 0, 0, 0, 0, 0, @[], @[], @[], @[], "Unable to parse vine list JSON output")

    var strandsArr: JsonNode = nil
    if j.kind == JObject and j.hasKey("strands") and j["strands"].kind == JArray:
      strandsArr = j["strands"]
    elif j.kind == JArray:
      strandsArr = j

    if strandsArr.isNil:
      return ("ok", 0, 0, 0, 0, 0, @[], @[], @[], @[], "0 strands")

    let localMid = getLocalMachineId()
    let localHost = getLocalHostName()
    var total = strandsArr.len
    var active = 0
    var remote = 0
    var degradedRemote = 0
    var orphaned = 0
    var remoteTasks: seq[string] = @[]
    var degradedRemoteTasks: seq[string] = @[]
    var remoteIssues: seq[tuple[taskId: string, missingRemoteRef: bool, missingRedisReports: bool, detail: string]] = @[]
    var orphanedTasks: seq[string] = @[]
    let reportExpectedStates = ["SUBMITTED", "READY_FOR_AUDIT", "AUDIT_RATIFIED", "RATIFIED", "AUDIT_REJECTED", "REJECTED"]
    for s in strandsArr:
      let tid = if s.hasKey("task_id"): s["task_id"].getStr()
                elif s.hasKey("id"): s["id"].getStr()
                else: "unknown"
      let spath = if s.hasKey("strand_path"): s["strand_path"].getStr() else: ""
      let smid = if s.hasKey("machine_id"): s["machine_id"].getStr() else: ""
      let shost = if s.hasKey("host"): s["host"].getStr() else: ""
      let st = if s.hasKey("lifecycle_state"): s["lifecycle_state"].getStr().toUpperAscii()
               elif s.hasKey("status"): s["status"].getStr().toUpperAscii()
               else: ""
      if not isLocalHostRecord(smid, shost, localMid = localMid, localHost = localHost):
        inc remote
        remoteTasks.add(tid)
        if st notin ["WOVEN", "PRUNED", "ARCHIVED", "CLOSED"]:
          let remoteRef = if s.hasKey("remote_ref") and s["remote_ref"].kind == JString: s["remote_ref"].getStr().strip() else: ""
          let hasRedisReports = s.hasKey("redis_reports") and s["redis_reports"].kind == JArray and s["redis_reports"].len > 0
          let missingRef = remoteRef.len == 0
          let missingReps = (st in reportExpectedStates) and not hasRedisReports
          if missingRef or missingReps:
            var parts: seq[string] = @[]
            if missingRef: parts.add("missing remote_ref")
            if missingReps: parts.add("missing redis_reports")
            inc degradedRemote
            degradedRemoteTasks.add(tid)
            remoteIssues.add((tid, missingRef, missingReps, parts.join(", ") & " (Phase 1 / degraded remote state)"))
      elif spath.len > 0 and not dirExists(spath) and st notin ["WOVEN", "PRUNED", "ARCHIVED"]:
        inc orphaned
        orphanedTasks.add(tid)
      else:
        inc active

    let status = if orphaned > 0 or degradedRemote > 0: "warn" else: "ok"
    let detail = if remote > 0:
                   $active & " active, " & $remote & " remote" &
                   (if degradedRemote > 0: " (" & $degradedRemote & " degraded)" else: "") &
                   ", " & $orphaned & " orphaned"
                 else:
                   $active & " active, " & $orphaned & " orphaned"
    return (status, total, active, remote, degradedRemote, orphaned, remoteTasks, degradedRemoteTasks, remoteIssues, orphanedTasks, detail)
  except CatchableError as e:
    return ("warn", 0, 0, 0, 0, 0, @[], @[], @[], @[], e.msg)

proc checkRhizoHandles(): tuple[
  status: string, total: int, active: int, stale: int,
  staleAgents: seq[string],
  handlesInfo: seq[tuple[agent: string, host: string, machineId: string, status: string]],
  detail: string
] =
  if findExe("rhizo").len == 0:
    return ("warn", 0, 0, 0, @[], @[], "rhizo binary not found on PATH")
  try:
    let (wOut, wCode) = execShellCmdEx("rhizo who --all --json")
    if wCode != 0:
      let msg = firstLineTrimmed(wOut)
      return ("warn", 0, 0, 0, @[], @[], if msg.len > 0: msg else: "rhizo who exited with code " & $wCode)
    let j = parseJsonOutput(wOut)
    if j.isNil:
      return ("warn", 0, 0, 0, @[], @[], "Unable to parse rhizo who JSON output")

    var agentsArr: JsonNode = nil
    if j.kind == JArray:
      agentsArr = j
    elif j.kind == JObject and j.hasKey("agents") and j["agents"].kind == JArray:
      agentsArr = j["agents"]

    if agentsArr.isNil:
      return ("ok", 0, 0, 0, @[], @[], "0 handles")

    var active = 0
    var stale = 0
    var staleAgents: seq[string] = @[]
    var handlesInfo: seq[tuple[agent: string, host: string, machineId: string, status: string]] = @[]
    for a in agentsArr:
      let name = if a.hasKey("agent"): a["agent"].getStr()
                 elif a.hasKey("name"): a["name"].getStr()
                 else: "unknown"
      let host = if a.hasKey("host"): a["host"].getStr() else: ""
      let mid = if a.hasKey("machine_id"): a["machine_id"].getStr() else: ""
      let st = if a.hasKey("status"): a["status"].getStr().toUpperAscii() else: "ACTIVE"
      let listener = if a.hasKey("listener"): a["listener"].getStr().toUpperAscii() else: ""
      let isStale = (st == "STALE" or listener == "NO_LISTENER")
      handlesInfo.add((name, host, mid, if isStale: "STALE" else: "ACTIVE"))
      if isStale:
        inc stale
        staleAgents.add(name)
      else:
        inc active

    let status = if stale > 0: "warn" else: "ok"
    let detail = $active & " active, " & $stale & " stale"
    return (status, agentsArr.len, active, stale, staleAgents, handlesInfo, detail)
  except CatchableError as e:
    return ("warn", 0, 0, 0, @[], @[], e.msg)

proc runDoctor*(projectDir: string = "", fix: bool = false, gardenVersion: string = GardenVersion): DoctorReport =
  ## Run read-only health diagnostics across Redis, binaries, AGENTS.md guides,
  ## Vine strands, and Rhizo handles; when `fix` is true, perform safe mechanical
  ## cleanups (guide re-installs and `rhizo sweep` for stale handles).
  let root = if projectDir.len > 0: canonicalizePath(projectDir) else: findProjectRoot()
  result.projectDir = root
  result.fixApplied = fix
  result.fixes = @[]

  let rCheck = checkRedis()
  result.redisStatus = rCheck.status
  result.redisMessage = rCheck.message

  let bCheck = checkBinaries(gardenVersion)
  result.binariesStatus = bCheck.status
  result.tools = bCheck.tools

  var gCheck = checkAgentsGuides(root)
  var hCheck = checkRhizoHandles()

  if fix:
    # Safe mechanical fix 1: re-install guides if AGENTS.md exists or garden.toml exists
    let agentsPath = root / "AGENTS.md"
    if fileExists(agentsPath) or fileExists(root / "garden.toml"):
      for blk in gCheck.blocks:
        if blk.malformed:
          continue
        if blk.tool == "garden" and (not blk.present or not blk.inSync):
          let (ok, msg) = installGuide(agentsPath)
          if ok:
            result.fixes.add("garden guide install: " & msg)
        elif blk.tool in ["rhizo", "vine"] and blk.present and not blk.inSync and findExe(blk.tool).len > 0:
          let (fOut, fCode) = execShellCmdEx(blk.tool & " guide install " & quoteShell(agentsPath))
          if fCode == 0:
            let m = firstLineTrimmed(fOut)
            result.fixes.add(blk.tool & " guide install: " & (if m.len > 0: m else: "updated " & agentsPath))

    # Safe mechanical fix 2: sweep dead listeners if stale handles exist
    if hCheck.stale > 0 and findExe("rhizo").len > 0:
      let (sOut, sCode) = execShellCmdEx("rhizo sweep")
      if sCode == 0:
        let m = firstLineTrimmed(sOut)
        result.fixes.add("rhizo sweep: " & (if m.len > 0: m else: "swept stale listener(s)"))

    if result.fixes.len > 0:
      gCheck = checkAgentsGuides(root)
      hCheck = checkRhizoHandles()

  result.guidesStatus = gCheck.status
  result.agentsMdPath = gCheck.agentsPath
  result.agentsMdExists = gCheck.exists
  result.guideBlocks = gCheck.blocks
  result.siblingGuides = gCheck.siblings

  let sCheck = checkStrands(root)
  result.strandsStatus = sCheck.status
  result.strandsTotal = sCheck.total
  result.strandsActive = sCheck.active
  result.strandsRemote = sCheck.remote
  result.strandsDegradedRemote = sCheck.degradedRemote
  result.strandsOrphaned = sCheck.orphaned
  result.remoteTasks = sCheck.remoteTasks
  result.degradedRemoteTasks = sCheck.degradedRemoteTasks
  result.remoteIssues = sCheck.remoteIssues
  result.orphanedTasks = sCheck.orphanedTasks
  result.strandsDetail = sCheck.detail

  let grCheck = checkGitRemote(root, sCheck.remote)
  result.gitRemoteStatus = grCheck.status
  result.gitRemoteConfigured = grCheck.configured
  result.gitRemoteName = grCheck.remoteName
  result.gitRemoteUrl = grCheck.url
  result.gitRemoteDetail = grCheck.detail

  let jCheck = checkRedisJournal(result.redisStatus == "ok", sCheck.remote)
  result.journalStatus = jCheck.status
  result.journalPrefix = jCheck.prefix
  result.journalStream = jCheck.stream
  result.journalReachable = jCheck.reachable
  result.journalExists = jCheck.exists
  result.journalLength = jCheck.length
  result.journalDetail = jCheck.detail

  result.handlesStatus = hCheck.status
  result.handlesTotal = hCheck.total
  result.handlesActive = hCheck.active
  result.handlesStale = hCheck.stale
  result.staleAgents = hCheck.staleAgents
  result.handlesInfo = hCheck.handlesInfo
  result.handlesDetail = hCheck.detail

  for st in [result.redisStatus, result.binariesStatus, result.guidesStatus, result.strandsStatus, result.gitRemoteStatus, result.journalStatus, result.handlesStatus]:
    case st
    of "ok": inc result.okCount
    of "warn": inc result.warnCount
    else: inc result.failCount

  result.overallStatus = if result.failCount > 0: "fail"
                         elif result.warnCount > 0: "warn"
                         else: "ok"
  result.ok = (result.failCount == 0)

proc toJson*(rep: DoctorReport): JsonNode =
  var toolsObj = newJObject()
  for t in rep.tools:
    toolsObj[t.name] = %*{
      "installed": t.installed,
      "path": t.path,
      "version": t.version
    }

  var blocksObj = newJObject()
  for b in rep.guideBlocks:
    blocksObj[b.tool] = %*{
      "present": b.present,
      "malformed": b.malformed,
      "version": b.version,
      "expected": b.expected,
      "in_sync": b.inSync,
      "status": b.status,
      "detail": b.detail
    }

  var sibArr = newJArray()
  for s in rep.siblingGuides:
    sibArr.add(%*{
      "repo": s.repo,
      "path": s.path,
      "status": s.status,
      "detail": s.detail
    })

  var handlesArr = newJArray()
  for h in rep.handlesInfo:
    handlesArr.add(%*{
      "agent": h.agent,
      "host": h.host,
      "machine_id": h.machineId,
      "status": h.status
    })

  var remoteIssuesArr = newJArray()
  for ri in rep.remoteIssues:
    remoteIssuesArr.add(%*{
      "task_id": ri.taskId,
      "missing_remote_ref": ri.missingRemoteRef,
      "missing_redis_reports": ri.missingRedisReports,
      "detail": ri.detail
    })

  result = %*{
    "ok": rep.ok,
    "status": rep.overallStatus,
    "project_dir": rep.projectDir,
    "fix_applied": rep.fixApplied,
    "summary": {
      "ok": rep.okCount,
      "warn": rep.warnCount,
      "fail": rep.failCount
    },
    "checks": {
      "redis": {
        "status": rep.redisStatus,
        "message": rep.redisMessage
      },
      "binaries": {
        "status": rep.binariesStatus,
        "tools": toolsObj
      },
      "guides": {
        "status": rep.guidesStatus,
        "agents_md": rep.agentsMdPath,
        "exists": rep.agentsMdExists,
        "blocks": blocksObj,
        "siblings": sibArr
      },
      "strands": {
        "status": rep.strandsStatus,
        "total": rep.strandsTotal,
        "active": rep.strandsActive,
        "remote": rep.strandsRemote,
        "degraded_remote": rep.strandsDegradedRemote,
        "orphaned": rep.strandsOrphaned,
        "remote_tasks": rep.remoteTasks,
        "degraded_remote_tasks": rep.degradedRemoteTasks,
        "remote_issues": remoteIssuesArr,
        "orphaned_tasks": rep.orphanedTasks,
        "detail": rep.strandsDetail
      },
      "git_remote": {
        "status": rep.gitRemoteStatus,
        "configured": rep.gitRemoteConfigured,
        "remote": rep.gitRemoteName,
        "url": rep.gitRemoteUrl,
        "detail": rep.gitRemoteDetail
      },
      "journal": {
        "status": rep.journalStatus,
        "prefix": rep.journalPrefix,
        "stream": rep.journalStream,
        "reachable": rep.journalReachable,
        "exists": rep.journalExists,
        "length": rep.journalLength,
        "detail": rep.journalDetail
      },
      "rhizo_handles": {
        "status": rep.handlesStatus,
        "total": rep.handlesTotal,
        "active": rep.handlesActive,
        "stale": rep.handlesStale,
        "stale_agents": rep.staleAgents,
        "handles": handlesArr,
        "detail": rep.handlesDetail
      }
    },
    "fixes": rep.fixes
  }

proc statusTag(st: string): string =
  case st
  of "ok": "[OK]"
  of "warn": "[WARN]"
  else: "[FAIL]"

proc doDoctor*(projectDir: string = "", fix: bool = false, jsonOutput: bool = false, gardenVersion: string = GardenVersion): int =
  let rep = runDoctor(projectDir = projectDir, fix = fix, gardenVersion = gardenVersion)
  if jsonOutput:
    echo pretty(rep.toJson())
  else:
    echo "=========================================================="
    echo "  Garden Doctor: " & rep.projectDir
    echo "=========================================================="
    echo statusTag(rep.redisStatus) & "   Redis          : " & rep.redisMessage

    var binParts: seq[string] = @[]
    for t in rep.tools:
      if t.installed:
        binParts.add(t.name & "=" & t.version)
      else:
        binParts.add(t.name & "=MISSING")
    echo statusTag(rep.binariesStatus) & " Binaries       : " & binParts.join(" | ")

    var guideParts: seq[string] = @[]
    for b in rep.guideBlocks:
      guideParts.add(b.tool & ":" & b.status & " (" & b.detail & ")")
    echo statusTag(rep.guidesStatus) & " AGENTS.md      : " & guideParts.join("; ")
    for s in rep.siblingGuides:
      echo "         Sibling " & s.repo.alignLeft(7) & ": " & statusTag(s.status) & " " & s.detail

    echo statusTag(rep.strandsStatus) & " Vine Strands   : " & rep.strandsDetail
    if rep.remoteTasks.len > 0:
      echo "         Remote         : " & rep.remoteTasks.join(", ")
    for ri in rep.remoteIssues:
      echo "         Degraded       : " & ri.taskId & " — " & ri.detail
    if rep.orphanedTasks.len > 0:
      echo "         Orphaned       : " & rep.orphanedTasks.join(", ")

    echo statusTag(rep.gitRemoteStatus) & "   Git Remote     : " & rep.gitRemoteDetail
    echo statusTag(rep.journalStatus) & "   Redis Journal  : " & rep.journalDetail

    echo statusTag(rep.handlesStatus) & " Rhizo Handles  : " & rep.handlesDetail
    if rep.handlesInfo.len > 0:
      var hostParts: seq[string] = @[]
      for h in rep.handlesInfo:
        let hLabel = if h.host.len > 0: h.host else: (if h.machineId.len > 0: h.machineId else: "unknown")
        hostParts.add(h.agent & " (" & hLabel & ")")
      echo "         Hosts          : " & hostParts.join(", ")
    if rep.staleAgents.len > 0:
      echo "         Stale          : " & rep.staleAgents.join(", ")

    if rep.fixes.len > 0:
      echo "\nFixes Applied (" & $rep.fixes.len & "):"
      for f in rep.fixes:
        echo "  * " & f

    echo "----------------------------------------------------------"
    echo "Summary: " & $rep.okCount & " ok, " & $rep.warnCount & " warn, " & $rep.failCount & " fail (status: " & rep.overallStatus.toUpperAscii() & ")"
    if not rep.ok and not fix:
      echo "Tip: Run 'garden doctor --fix' for safe guide/sweep repairs."
    echo "=========================================================="

  return if rep.ok: 0 else: 1
