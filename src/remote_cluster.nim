# src/remote_cluster.nim
# Portable prompt checkout resolution, host-agent config/authorization/daemon,
# and fail-closed remote host launch/teardown client.

import std/[os, osproc, strutils, json, times, tables, algorithm, uri, random]
import seed, journal

const
  DefaultAllowedHarnesses* = @["pi", "claude", "codex", "opencode", "gemini"]
  DefaultHostHeartbeatTtlSec* = 60
  DefaultRemoteControlTimeoutSec* = 30
  HostControlReplySubject* = "HOST_CONTROL_REPLY"
  HostLaunchSubject* = "HOST_LAUNCH"
  HostTeardownSubject* = "HOST_TEARDOWN"

type
  HostAgentConfig* = object
    allowRemoteLaunch*: bool
    repos*: Table[string, string]
    allowedHarnesses*: seq[string]
    capabilities*: seq[string]
    machineId*: string
    host*: string
    configPath*: string

  HostControlDecision* = object
    ok*: bool
    status*: string        # "ALLOWED" | "CACHED" | "REJECTED"
    verified*: bool        # true ONLY when trusted top-level envelope session_verified == true
    error*: string
    action*: string        # "HOST_LAUNCH" | "HOST_TEARDOWN"
    requestId*: string
    repoId*: string
    localRepoPath*: string
    harness*: string
    cachedReply*: JsonNode

proc normalizeOs*(raw: string): string =
  let low = raw.strip().toLowerAscii()
  case low
  of "macosx", "macos", "darwin":
    "darwin"
  of "linux":
    "linux"
  of "windows", "win32", "win64":
    "windows"
  else:
    low

proc normalizeArch*(raw: string): string =
  let low = raw.strip().toLowerAscii()
  case low
  of "amd64", "x86_64", "x64":
    "x86_64"
  of "arm64", "aarch64":
    "arm64"
  of "i386", "i686", "x86":
    "x86"
  else:
    low

proc normalizeRepoUrl*(raw: string): string =
  ## Normalizes Git remote URLs (SSH SCP-style, ssh://, https://, http://, git://)
  ## to lowercase host[:non-default-port]/path with scheme, userinfo, default ports,
  ## trailing '/', and '.git' stripped (parity with Rhizo).
  var s = raw.strip()
  if s.len == 0:
    return ""

  var scheme = ""
  if "://" in s:
    let parts = s.split("://", 1)
    scheme = parts[0].toLowerAscii()
    if scheme == "file":
      return ""
  else:
    let colonIdx = s.find(':')
    let slashIdx = s.find('/')
    if colonIdx > 0 and (slashIdx < 0 or colonIdx < slashIdx):
      var hostPart = s[0 ..< colonIdx]
      let pathPart = s[colonIdx + 1 .. ^1]
      if hostPart.len == 1 and hostPart[0] in {'A'..'Z', 'a'..'z'}:
        return ""
      let atIdx = hostPart.rfind('@')
      if atIdx >= 0:
        hostPart = hostPart[atIdx + 1 .. ^1]
      s = "ssh://" & hostPart & "/" & pathPart.strip(chars = {'/'})
      scheme = "ssh"
    else:
      return ""

  var u: Uri
  try:
    u = parseUri(s)
  except CatchableError:
    return ""

  var host = u.hostname.toLowerAscii().strip()
  if host.len == 0:
    return ""

  let port = u.port.strip()
  let isDefaultPort = (scheme in ["ssh", "git+ssh"] and port == "22") or
                      (scheme == "https" and port == "443") or
                      (scheme == "http" and port == "80") or
                      (scheme == "git" and port == "9418")
  if port.len > 0 and not isDefaultPort:
    host.add(":" & port)

  var p = u.path.toLowerAscii().strip(chars = {'/'})
  while p.endsWith(".git"):
    p = p[0 ..< p.len - 4].strip(chars = {'/'})
  if p.len == 0:
    return ""

  return host & "/" & p

proc stripTomlComment(line: string): string =
  var quoteChar = '\0'
  var escaped = false
  for c in line:
    if escaped:
      escaped = false
    elif c == '\\' and quoteChar == '"':
      escaped = true
    elif quoteChar == '\0' and (c == '"' or c == '\''):
      quoteChar = c
    elif c == quoteChar:
      quoteChar = '\0'
    elif c == '#' and quoteChar == '\0':
      break
    result.add(c)

proc unquoteTomlValue(raw: string): string =
  let t = raw.strip()
  if t.len >= 2 and ((t.startsWith("\"") and t.endsWith("\"")) or (t.startsWith("'") and t.endsWith("'"))):
    return t[1 .. ^2]
  return t

proc parseTomlStringArray(raw: string): seq[string] =
  result = @[]
  var s = raw.strip()
  if s.startsWith("[") and s.endsWith("]"):
    s = s[1 .. ^2].strip()
  if s.len == 0:
    return result
  for part in s.split(','):
    let clean = unquoteTomlValue(part).strip()
    if clean.len > 0:
      result.add(clean)

proc readTomlRepoId(filePath: string): string =
  if not fileExists(filePath):
    return ""
  let content = try: readFile(filePath) except CatchableError: return ""
  var section = ""
  for rawLine in content.splitLines():
    let line = stripTomlComment(rawLine).strip()
    if line.len == 0: continue
    if line.startsWith("[["):
      section = "array"
      continue
    if line.startsWith("[") and line.endsWith("]"):
      section = line[1 .. ^2].strip().toLowerAscii()
      continue
    let eqIdx = line.find('=')
    if eqIdx <= 0: continue
    let key = line[0 ..< eqIdx].strip().toLowerAscii()
    let val = unquoteTomlValue(line[eqIdx + 1 .. ^1]).strip()
    if key == "repo_id" and section in ["", "project", "repo", "default"] and val.len > 0:
      return val.toLowerAscii()
  return ""

proc resolveRepoId*(repoDir: string): string =
  ## Resolves canonical repository identity in priority order:
  ## 1. explicit `repo_id` in committed garden.toml / .rhizo.toml / vine.toml
  ## 2. normalized `git remote get-url origin`
  ## 3. first sorted root commit SHA (`git rev-list --max-parents=0 HEAD`)
  if repoDir.len == 0 or not dirExists(repoDir):
    return ""

  for fname in ["garden.toml", ".rhizo.toml", "rhizo.toml", "vine.toml"]:
    let explicitId = readTomlRepoId(repoDir / fname)
    if explicitId.len > 0:
      return explicitId

  try:
    let (originOut, originCode) = execCmdEx("git -C " & quoteShell(repoDir) & " config --get remote.origin.url")
    if originCode == 0:
      let norm = normalizeRepoUrl(originOut)
      if norm.len > 0:
        return norm
  except CatchableError:
    discard

  try:
    let (rootOut, rootCode) = execCmdEx("git -C " & quoteShell(repoDir) & " rev-list --max-parents=0 HEAD")
    if rootCode == 0:
      var roots: seq[string] = @[]
      for line in rootOut.splitLines():
        let trimmed = line.strip().toLowerAscii()
        if trimmed.len > 0:
          roots.add(trimmed)
      if roots.len > 0:
        roots.sort()
        return roots[0]
  except CatchableError:
    discard

  return ""

proc formatRepoSetupBlock*(targetRepo, repoId, projectName: string, isLocalSpawn: bool): string =
  ## Emits local `cd "<targetRepo>"` ONLY for same-machine local spawns.
  ## For portable prompt cards and remote dispatches (isLocalSpawn == false),
  ## emits REPO_ID / PROJECT and portable local checkout resolution with zero
  ## orchestrator absolute path.
  if isLocalSpawn:
    return "cd \"" & targetRepo & "\"\n"

  let safeRepoId = if repoId.strip().len > 0: repoId.strip() else: projectName.strip()
  let safeProj = projectName.strip()
  result = "# Portable local checkout resolution\n"
  result &= "# REPO_ID: " & safeRepoId & "\n"
  if safeProj.len > 0:
    result &= "# PROJECT: " & safeProj & "\n"
  result &= "if [ -n \"${GARDEN_REPO_DIR:-}\" ] && [ -d \"$GARDEN_REPO_DIR\" ]; then\n"
  result &= "  cd \"$GARDEN_REPO_DIR\"\n"
  result &= "elif [ -d \"./.git\" ] || [ -f \"./.git\" ]; then\n"
  result &= "  :\n"
  if safeProj.len > 0:
    result &= "elif [ -d \"$HOME/Development/" & safeProj & "\" ]; then\n"
    result &= "  cd \"$HOME/Development/" & safeProj & "\"\n"
  result &= "else\n"
  result &= "  echo \"Error: set GARDEN_REPO_DIR to your local checkout matching REPO_ID=" & safeRepoId & "\" >&2\n"
  result &= "  exit 1\n"
  result &= "fi\n"

proc formatRuntimeStateRepoLine*(targetRepo, repoId, projectName: string, isLocalSpawn: bool): string =
  ## Formats compaction state rider repo reference without leaking orchestrator paths
  ## into portable prompt cards or remote dispatches.
  if isLocalSpawn:
    return "- TARGET_REPO: " & targetRepo & "\n"
  let safeRepoId = if repoId.strip().len > 0: repoId.strip() else: projectName.strip()
  result = "- REPO_ID: " & safeRepoId & "\n"
  if projectName.strip().len > 0:
    result &= "- PROJECT: " & projectName.strip() & "\n"

proc defaultHostConfigPath*(): string =
  let envPath = getEnv("GARDEN_HOST_CONFIG", "").strip()
  if envPath.len > 0:
    return envPath
  return getHomeDir() / ".config" / "garden" / "host.toml"

proc parseHostConfig*(content: string, configPath: string = ""): HostAgentConfig =
  result = HostAgentConfig(
    allowRemoteLaunch: false,
    repos: initTable[string, string](),
    allowedHarnesses: DefaultAllowedHarnesses,
    capabilities: @[],
    machineId: getLocalMachineId(),
    host: getLocalHostName(),
    configPath: configPath
  )

  var section = ""
  for rawLine in content.splitLines():
    let line = stripTomlComment(rawLine).strip()
    if line.len == 0:
      continue
    if line.startsWith("[["):
      section = "array"
      continue
    if line.startsWith("[") and line.endsWith("]"):
      section = line[1 .. ^2].strip().toLowerAscii()
      continue
    let eqIdx = line.find('=')
    if eqIdx <= 0:
      continue
    let rawKey = unquoteTomlValue(line[0 ..< eqIdx].strip()).strip()
    let rawVal = line[eqIdx + 1 .. ^1].strip()
    let keyLow = rawKey.toLowerAscii()

    if section == "repos":
      let localPath = unquoteTomlValue(rawVal).strip()
      if keyLow.len > 0 and localPath.len > 0:
        result.repos[keyLow] = localPath
    elif section in ["", "host", "agent", "host_agent"]:
      case keyLow
      of "allow_remote_launch":
        let vLow = unquoteTomlValue(rawVal).strip().toLowerAscii()
        result.allowRemoteLaunch = (vLow == "true" or vLow == "1" or vLow == "yes")
      of "allowed_harnesses":
        var parsed: seq[string] = @[]
        for item in parseTomlStringArray(rawVal):
          let h = item.toLowerAscii().strip()
          if h.len > 0 and h notin parsed:
            parsed.add(h)
        result.allowedHarnesses = parsed
      of "capabilities":
        if rawVal.startsWith("["):
          var caps: seq[string] = @[]
          for item in parseTomlStringArray(rawVal):
            let c = item.toLowerAscii().strip()
            if c.len > 0 and c notin caps:
              caps.add(c)
          result.capabilities = caps
        else:
          var caps: seq[string] = @[]
          for part in unquoteTomlValue(rawVal).split(','):
            let c = part.toLowerAscii().strip()
            if c.len > 0 and c notin caps:
              caps.add(c)
          result.capabilities = caps
      of "machine_id":
        let mid = unquoteTomlValue(rawVal).strip()
        if mid.len > 0:
          result.machineId = mid
      of "host", "hostname":
        let h = unquoteTomlValue(rawVal).strip()
        if h.len > 0:
          result.host = h
      else:
        discard

proc loadHostConfig*(configPath: string = ""): HostAgentConfig =
  let effPath = if configPath.strip().len > 0: configPath.strip() else: defaultHostConfigPath()
  if fileExists(effPath):
    try:
      return parseHostConfig(readFile(effPath), effPath)
    except CatchableError:
      discard
  result = HostAgentConfig(
    allowRemoteLaunch: false,
    repos: initTable[string, string](),
    allowedHarnesses: DefaultAllowedHarnesses,
    capabilities: @[],
    machineId: getLocalMachineId(),
    host: getLocalHostName(),
    configPath: effPath
  )

proc jsonGetStr(node: JsonNode, key: string, defaultVal: string = ""): string =
  if not node.isNil and node.kind == JObject and node.hasKey(key) and node[key].kind == JString:
    return node[key].getStr()
  return defaultVal

proc normalizeControlAction(raw: string): string =
  let upper = raw.strip().toUpperAscii()
  if upper == HostLaunchSubject or upper == "LAUNCH":
    return HostLaunchSubject
  if upper == HostTeardownSubject or upper == "TEARDOWN":
    return HostTeardownSubject
  return ""

proc evaluateHostControlRequest*(
  cfg: HostAgentConfig,
  msgJson: JsonNode,
  cache: var Table[string, JsonNode]
): HostControlDecision =
  ## Pure authorization + idempotency evaluator for HOST_LAUNCH / HOST_TEARDOWN requests.
  ## Fails closed whenever session_verified is missing/false, allow_remote_launch is false,
  ## repo_id is unmapped, harness is disallowed, or action is unknown.
  result = HostControlDecision(ok: false, status: "REJECTED")
  if msgJson.isNil or msgJson.kind != JObject:
    result.error = "invalid_request: payload must be a JSON object"
    return

  var payload = msgJson
  if msgJson.hasKey("body") and msgJson["body"].kind == JObject:
    payload = msgJson["body"]
  elif msgJson.hasKey("body") and msgJson["body"].kind == JString:
    let bStr = msgJson["body"].getStr().strip()
    if bStr.startsWith("{"):
      try:
        payload = parseJson(bStr)
      except CatchableError:
        result.error = "invalid_request: malformed JSON body"
        return

  let reqId = jsonGetStr(payload, "request_id", jsonGetStr(msgJson, "request_id")).strip()
  result.requestId = reqId

  var action = normalizeControlAction(jsonGetStr(msgJson, "subject"))
  if action.len == 0:
    action = normalizeControlAction(jsonGetStr(msgJson, "action"))
  if action.len == 0:
    action = normalizeControlAction(jsonGetStr(payload, "action"))
  if action.len == 0:
    action = normalizeControlAction(jsonGetStr(payload, "subject"))
  if action.len == 0:
    action = normalizeControlAction(jsonGetStr(payload, "type"))
  result.action = action

  if action.len == 0:
    result.error = "unsupported_action: expected HOST_LAUNCH or HOST_TEARDOWN"
    return

  # Strictly require verified session signature on trusted top-level envelope ONLY
  # (NEVER fall back to sender-controlled body/payload fields).
  let verifiedNode =
    if msgJson.hasKey("session_verified"): msgJson["session_verified"]
    else: nil
  if verifiedNode.isNil or verifiedNode.kind != JBool or not verifiedNode.getBool():
    result.error = "unverified_session: session_verified must be true"
    return
  result.verified = true

  # Idempotency cache: duplicate request_id returns cached reply without re-executing
  if reqId.len > 0 and cache.hasKey(reqId):
    result.ok = true
    result.status = "CACHED"
    result.cachedReply = cache[reqId]
    return

  if not cfg.allowRemoteLaunch:
    result.error = "remote_launch_disabled: allow_remote_launch is false in host config"
    return

  let repoId = jsonGetStr(payload, "repo_id").strip().toLowerAscii()
  result.repoId = repoId
  if repoId.len == 0 or not cfg.repos.hasKey(repoId):
    result.error = "repo_not_allowed: repo_id '" & repoId & "' is not mapped in host config [repos]"
    return
  result.localRepoPath = cfg.repos[repoId]

  if action == HostLaunchSubject:
    let harness = jsonGetStr(payload, "harness", "pi").strip().toLowerAscii()
    result.harness = harness
    var allowed = false
    for h in cfg.allowedHarnesses:
      if h.strip().toLowerAscii() == harness:
        allowed = true
        break
    if harness.len == 0 or not allowed:
      result.error = "harness_not_allowed: harness '" & harness & "' is not in allowed_harnesses"
      return

  result.ok = true
  result.status = "ALLOWED"

proc hostAgentName*(machineId: string): string =
  "host-" & machineId.strip().toLowerAscii()

proc publishHostHeartbeat*(
  cfg: HostAgentConfig,
  agentName: string = "",
  redisCfg: RedisConfig = resolveRedisConfig(),
  ttlSec: int = DefaultHostHeartbeatTtlSec
): bool =
  ## Publishes `{pfx}host_agent:<machine_id>` hash with TTL using existing zero-dep RESP2 helper.
  let mid = if cfg.machineId.strip().len > 0: cfg.machineId.strip() else: getLocalMachineId()
  let effAgent = if agentName.strip().len > 0: agentName.strip() else: hostAgentName(mid)
  let key = redisCfg.prefix & "host_agent:" & mid.toLowerAscii()

  var repoIds: seq[string] = @[]
  for rid in cfg.repos.keys:
    repoIds.add(rid)
  repoIds.sort()
  var reposArr = newJArray()
  for rid in repoIds:
    reposArr.add(%rid)

  let updatedAt = $getTime().toUnix()
  let hsetArgs = @[
    "HSET", key,
    "host", cfg.host,
    "machine_id", mid,
    "os", normalizeOs(hostOS),
    "arch", normalizeArch(hostCPU),
    "capabilities", cfg.capabilities.join(","),
    "repos", $reposArr,
    "allow_remote_launch", (if cfg.allowRemoteLaunch: "true" else: "false"),
    "agent_name", effAgent,
    "updated_at", updatedAt
  ]
  let hRes = redisExecRaw(hsetArgs, cfg = redisCfg, timeoutMs = 1000)
  if not hRes.ok:
    return false
  let eRes = redisExecRaw(["EXPIRE", key, $max(1, ttlSec)], cfg = redisCfg, timeoutMs = 1000)
  return eRes.ok

proc generateRequestId*(): string =
  randomize()
  let ts = getTime().toUnix()
  let rnd = rand(0xFFFFFF)
  result = "req-" & $ts & "-" & toHex(rnd, 6).toLowerAscii()

proc buildControlReply*(
  requestId: string,
  ok: bool,
  status: string,
  session: string = "",
  worker: string = "",
  skipped: JsonNode = nil,
  error: string = ""
): JsonNode =
  result = %*{
    "request_id": requestId,
    "ok": ok,
    "status": status,
    "session": session,
    "worker": worker,
    "skipped": (if skipped.isNil: newJArray() else: skipped),
    "error": error
  }

proc resolveTargetHostAgent*(targetHost: string, redisCfg: RedisConfig = resolveRedisConfig()): tuple[ok: bool, agentName: string, machineId: string, err: string] =
  let needle = targetHost.strip().toLowerAscii()
  if needle.len == 0:
    return (false, "", "", "missing_target_host")

  # 1. Direct Redis host_agent:<machine_id> check
  let directKey = redisCfg.prefix & "host_agent:" & needle
  let directRes = redisExecRaw(["HGET", directKey, "agent_name"], cfg = redisCfg, timeoutMs = 1000)
  if directRes.ok and directRes.value.strip().len > 0:
    return (true, directRes.value.strip(), needle, "")

  # 2. Match hostname or machine_id from `rhizo who --all --json` and verify host_agent heartbeat exists
  if findExe("rhizo").len > 0:
    try:
      let (whoOut, whoCode) = execCmdEx("rhizo who --all --json")
      if whoCode == 0 and whoOut.strip().len > 0:
        let trimmed = whoOut.strip()
        var listNode: JsonNode = nil
        if trimmed.startsWith("["):
          listNode = parseJson(trimmed)
        elif trimmed.startsWith("{"):
          let obj = parseJson(trimmed)
          if obj.hasKey("agents") and obj["agents"].kind == JArray:
            listNode = obj["agents"]
        if not listNode.isNil and listNode.kind == JArray:
          for item in listNode:
            let itemHost = jsonGetStr(item, "host").strip().toLowerAscii()
            let itemMid = jsonGetStr(item, "machine_id").strip().toLowerAscii()
            if itemMid == needle or (itemHost.len > 0 and itemHost == needle):
              let candidateMid = if itemMid.len > 0: itemMid else: needle
              let hbKey = redisCfg.prefix & "host_agent:" & candidateMid
              let hbRes = redisExecRaw(["HGET", hbKey, "agent_name"], cfg = redisCfg, timeoutMs = 1000)
              if hbRes.ok and hbRes.value.strip().len > 0:
                return (true, hbRes.value.strip(), candidateMid, "")
    except CatchableError:
      discard

  return (false, "", "", "HOST_UNREACHABLE: no active host_agent heartbeat found for '" & targetHost & "'")

proc awaitHostControlReply(
  replyAgent: string,
  requestId: string,
  timeoutSec: int
): tuple[ok: bool, reply: JsonNode, timedOut: bool] =
  let deadline = getTime().toUnix() + int64(max(1, timeoutSec))
  while getTime().toUnix() <= deadline:
    let (drainOut, drainCode) = execCmdEx("rhizo drain 10 " & quoteShell(replyAgent) & " --format json")
    if drainCode == 0 and drainOut.strip().len > 0:
      let trimmed = drainOut.strip()
      var msgs: JsonNode = nil
      try:
        if trimmed.startsWith("["):
          msgs = parseJson(trimmed)
        elif trimmed.startsWith("{"):
          let obj = parseJson(trimmed)
          if obj.hasKey("messages") and obj["messages"].kind == JArray:
            msgs = obj["messages"]
          else:
            msgs = %*[obj]
      except CatchableError:
        msgs = nil
      if not msgs.isNil and msgs.kind == JArray:
        for m in msgs:
          var payload = m
          if m.kind == JObject and m.hasKey("body"):
            if m["body"].kind == JObject:
              payload = m["body"]
            elif m["body"].kind == JString:
              try:
                payload = parseJson(m["body"].getStr())
              except CatchableError:
                discard
          if not payload.isNil and payload.kind == JObject and jsonGetStr(payload, "request_id") == requestId:
            let okVal = payload.hasKey("ok") and payload["ok"].kind == JBool and payload["ok"].getBool()
            return (okVal, payload, false)
    sleep(250)
  return (false, nil, true)

proc sendRemoteControlRequest(
  targetHost: string,
  subject: string,
  bodyObj: var JsonNode,
  timeoutSec: int = DefaultRemoteControlTimeoutSec,
  jsonOutput: bool = false
): int =
  let redisCfg = resolveRedisConfig()
  let resolved = resolveTargetHostAgent(targetHost, redisCfg)
  if not resolved.ok:
    let reply = buildControlReply(
      requestId = jsonGetStr(bodyObj, "request_id"),
      ok = false,
      status = "HOST_UNREACHABLE",
      error = resolved.err
    )
    if jsonOutput:
      echo pretty(reply)
    else:
      stderr.writeLine("[garden] Error: " & resolved.err)
    return 1

  let callerEnv = getEnv("RHIZO_AGENT_NAME", "").strip()
  let tempCaller = callerEnv.len == 0
  let replyAgent = if callerEnv.len > 0: callerEnv else: "garden-ctl-" & generateRequestId()
  if tempCaller:
    discard execCmdEx("rhizo open " & quoteShell(replyAgent) & " garden,ctl")
  defer:
    if tempCaller:
      discard execCmdEx("rhizo close " & quoteShell(replyAgent))

  let reqId = jsonGetStr(bodyObj, "request_id")
  bodyObj["reply_to"] = %replyAgent

  let sendCmd = "rhizo send --from " & quoteShell(replyAgent) &
                " --to " & quoteShell(resolved.agentName) &
                " --subject " & quoteShell(subject) &
                " --body " & quoteShell($bodyObj)
  let (sendOut, sendCode) = execCmdEx(sendCmd)
  if sendCode != 0:
    let errMsg = "HOST_UNREACHABLE: failed to send " & subject & " to " & resolved.agentName & ": " & sendOut.strip()
    let reply = buildControlReply(reqId, false, "HOST_UNREACHABLE", error = errMsg)
    if jsonOutput:
      echo pretty(reply)
    else:
      stderr.writeLine("[garden] Error: " & errMsg)
    return 1

  let waitRes = awaitHostControlReply(replyAgent, reqId, timeoutSec)
  if waitRes.timedOut:
    let errMsg = "TIMEOUT: host '" & targetHost & "' (" & resolved.agentName & ") did not respond to " & subject & " within " & $timeoutSec & "s"
    let reply = buildControlReply(reqId, false, "TIMEOUT", error = errMsg)
    if jsonOutput:
      echo pretty(reply)
    else:
      stderr.writeLine("[garden] Error: " & errMsg)
    return 1

  if jsonOutput:
    echo pretty(waitRes.reply)
  elif waitRes.ok:
    echo "[garden] Remote " & subject & " succeeded on " & targetHost & " (request_id: " & reqId & ")"
  else:
    stderr.writeLine("[garden] Remote " & subject & " rejected by " & targetHost & ": " & jsonGetStr(waitRes.reply, "error"))
  return if waitRes.ok: 0 else: 1

proc dispatchRemoteLaunch*(
  targetHost: string,
  repoId: string,
  harness: string,
  role: string = "",
  count: int = 1,
  oneShot: bool = false,
  prompt: string = "",
  extraTags: seq[string] = @[],
  timeoutSec: int = DefaultRemoteControlTimeoutSec,
  jsonOutput: bool = false
): int =
  ## Sends signed HOST_LAUNCH request to remote host-agent and fails closed on unreachable/timeout.
  ## Never silently falls back to local tmux.
  let reqId = generateRequestId()
  var tagsArr = newJArray()
  for t in extraTags:
    if t.strip().len > 0:
      tagsArr.add(%t.strip())
  var body = %*{
    "request_id": reqId,
    "repo_id": repoId.strip().toLowerAscii(),
    "harness": (if harness.strip().len > 0: harness.strip().toLowerAscii() else: "pi"),
    "role": role.strip().toLowerAscii(),
    "count": max(1, count),
    "one_shot": oneShot,
    "prompt": prompt,
    "extra_tags": tagsArr,
    "reply_to": ""
  }
  return sendRemoteControlRequest(targetHost, HostLaunchSubject, body, timeoutSec = timeoutSec, jsonOutput = jsonOutput)

proc dispatchRemoteTeardown*(
  targetHost: string,
  repoId: string,
  project: string,
  workerNames: seq[string] = @[],
  timeoutSec: int = DefaultRemoteControlTimeoutSec,
  jsonOutput: bool = false
): int =
  ## Sends signed HOST_TEARDOWN request to remote host-agent and fails closed on unreachable/timeout.
  let reqId = generateRequestId()
  var workersArr = newJArray()
  for w in workerNames:
    if w.strip().len > 0:
      workersArr.add(%w.strip())
  var body = %*{
    "request_id": reqId,
    "repo_id": repoId.strip().toLowerAscii(),
    "project": project.strip(),
    "worker_names": workersArr,
    "reply_to": ""
  }
  return sendRemoteControlRequest(targetHost, HostTeardownSubject, body, timeoutSec = timeoutSec, jsonOutput = jsonOutput)

proc executeApprovedHostAction(decision: HostControlDecision, msgJson: JsonNode): JsonNode =
  let payload =
    if not msgJson.isNil and msgJson.hasKey("body") and msgJson["body"].kind == JObject:
      msgJson["body"]
    elif not msgJson.isNil and msgJson.hasKey("body") and msgJson["body"].kind == JString:
      try: parseJson(msgJson["body"].getStr()) except CatchableError: newJObject()
    else:
      msgJson

  if decision.action == HostLaunchSubject:
    var cmd = "garden launch --tmux --project-dir " & quoteShell(decision.localRepoPath) &
              " --harness " & quoteShell(decision.harness)
    let role = jsonGetStr(payload, "role").strip()
    if role.len > 0:
      cmd &= " --role " & quoteShell(role)
    if payload.hasKey("count") and payload["count"].kind == JInt and payload["count"].getInt() > 0:
      cmd &= " --workers " & $payload["count"].getInt()
    if payload.hasKey("one_shot") and payload["one_shot"].kind == JBool and payload["one_shot"].getBool():
      cmd &= " --one-shot"
    let promptText = jsonGetStr(payload, "prompt")
    if promptText.len > 0:
      cmd &= " --prompt " & quoteShell(promptText)
    cmd &= " --json"
    let (outp, code) = execCmdEx(cmd)
    if code != 0:
      return buildControlReply(decision.requestId, false, "LAUNCH_FAILED", error = outp.strip())
    var session = ""
    var worker = ""
    try:
      let parsed = parseJson(outp.strip())
      session = jsonGetStr(parsed, "tmux_session")
      if parsed.hasKey("tmux_spawned") and parsed["tmux_spawned"].kind == JArray and parsed["tmux_spawned"].len > 0:
        worker = parsed["tmux_spawned"][0].getStr()
      elif parsed.hasKey("workers") and parsed["workers"].kind == JArray and parsed["workers"].len > 0:
        let w0 = parsed["workers"][0]
        worker = if w0.kind == JObject: jsonGetStr(w0, "name") else: w0.getStr()
    except CatchableError:
      discard
    return buildControlReply(decision.requestId, true, "LAUNCHED", session = session, worker = worker)

  # HOST_TEARDOWN
  var cmd = "garden teardown --project-dir " & quoteShell(decision.localRepoPath)
  let proj = jsonGetStr(payload, "project").strip()
  if proj.len > 0:
    cmd &= " --project " & quoteShell(proj)
  if payload.hasKey("worker_names") and payload["worker_names"].kind == JArray:
    for w in payload["worker_names"]:
      if w.kind == JString and w.getStr().strip().len > 0:
        cmd &= " --agent " & quoteShell(w.getStr().strip())
  cmd &= " --json"
  let (outp, code) = execCmdEx(cmd)
  if code != 0:
    return buildControlReply(decision.requestId, false, "TEARDOWN_FAILED", error = outp.strip())
  var skipped = newJArray()
  try:
    let parsed = parseJson(outp.strip())
    if parsed.hasKey("skipped_remote") and parsed["skipped_remote"].kind == JArray:
      skipped = parsed["skipped_remote"]
  except CatchableError:
    discard
  return buildControlReply(decision.requestId, true, "TORN_DOWN", skipped = skipped)

proc extractReplyTo(msgJson: JsonNode): string =
  if msgJson.isNil or msgJson.kind != JObject:
    return ""
  if msgJson.hasKey("body") and msgJson["body"].kind == JObject:
    let r = jsonGetStr(msgJson["body"], "reply_to").strip()
    if r.len > 0: return r
  elif msgJson.hasKey("body") and msgJson["body"].kind == JString:
    try:
      let b = parseJson(msgJson["body"].getStr())
      let r = jsonGetStr(b, "reply_to").strip()
      if r.len > 0: return r
    except CatchableError:
      discard
  let rt = jsonGetStr(msgJson, "reply_to").strip()
  if rt.len > 0: return rt
  return jsonGetStr(msgJson, "from").strip()

proc sendControlReply(agentName, replyTo: string, reply: JsonNode) =
  if replyTo.len == 0:
    return
  let cmd = "rhizo send --from " & quoteShell(agentName) &
            " --to " & quoteShell(replyTo) &
            " --subject " & quoteShell(HostControlReplySubject) &
            " --body " & quoteShell($reply)
  discard execCmdEx(cmd)

proc extractFencedJsonBlocks(raw: string): seq[string] =
  result = @[]
  var searchFrom = 0
  while searchFrom < raw.len:
    let openIdx = raw.find("```json", searchFrom)
    if openIdx < 0:
      break
    let contentStart = raw.find('\n', openIdx)
    if contentStart < 0:
      break
    let closeIdx = raw.find("\n```", contentStart + 1)
    if closeIdx < 0:
      break
    let blockText = raw[contentStart + 1 ..< closeIdx].strip()
    if blockText.len > 0:
      result.add(blockText)
    searchFrom = closeIdx + 4

proc parseInboundMessages*(raw: string): seq[JsonNode] =
  result = @[]
  let trimmed = raw.strip()
  if trimmed.len == 0:
    return result
  proc parseOneJsonText(text: string, outList: var seq[JsonNode]) =
    let s = text.strip()
    if s.len == 0:
      return
    try:
      if s.startsWith("["):
        let arr = parseJson(s)
        for item in arr:
          if item.kind == JObject:
            outList.add(item)
      elif s.startsWith("{"):
        let obj = parseJson(s)
        if obj.hasKey("messages") and obj["messages"].kind == JArray:
          for item in obj["messages"]:
            if item.kind == JObject:
              outList.add(item)
        else:
          outList.add(obj)
    except CatchableError:
      discard

  proc extractBalancedJson(s: string, startIdx: int): string =
    if startIdx >= s.len or s[startIdx] notin {'[', '{'}:
      return ""
    let openCh = s[startIdx]
    let closeCh = if openCh == '[': ']' else: '}'
    var depth = 0
    var inStr = false
    var escaped = false
    for i in startIdx ..< s.len:
      let ch = s[i]
      if inStr:
        if escaped:
          escaped = false
        elif ch == '\\':
          escaped = true
        elif ch == '"':
          inStr = false
      else:
        if ch == '"':
          inStr = true
        elif ch == openCh:
          inc depth
        elif ch == closeCh:
          dec depth
          if depth == 0:
            return s[startIdx .. i]
    return ""

  if trimmed.startsWith("[") or trimmed.startsWith("{"):
    parseOneJsonText(trimmed, result)
    if result.len > 0:
      return
    let balanced = extractBalancedJson(trimmed, 0)
    if balanced.len > 0:
      parseOneJsonText(balanced, result)
      if result.len > 0:
        return

  for blk in extractFencedJsonBlocks(trimmed):
    parseOneJsonText(blk, result)
  if result.len > 0:
    return

  const backlogMarker = "[PENDING BACKLOG]:"
  var searchFrom = 0
  while searchFrom < trimmed.len:
    let markerIdx = trimmed.find(backlogMarker, searchFrom)
    if markerIdx < 0:
      break
    let atLineStart = markerIdx == 0 or trimmed[markerIdx - 1] == '\n'
    let afterMarker = markerIdx + backlogMarker.len
    let atLineEnd = afterMarker >= trimmed.len or trimmed[afterMarker] in {'\r', '\n'}
    if atLineStart and atLineEnd:
      var startIdx = afterMarker
      while startIdx < trimmed.len and trimmed[startIdx] in {' ', '\t', '\r', '\n'}:
        inc startIdx
      if startIdx < trimmed.len and trimmed[startIdx] in {'[', '{'}:
        let balanced = extractBalancedJson(trimmed, startIdx)
        if balanced.len > 0:
          parseOneJsonText(balanced, result)
          if result.len > 0:
            return
    searchFrom = afterMarker

proc doHostAgent*(
  configPath: string = "",
  machineIdOverride: string = "",
  once: bool = false,
  jsonOutput: bool = false
): int =
  ## Runs the Garden host-agent daemon: registers host-<machine_id>, publishes
  ## `{pfx}host_agent:<machine_id>` heartbeat (60s TTL), validates signed
  ## HOST_LAUNCH / HOST_TEARDOWN messages, caches replies by request_id, and replies.
  var cfg = loadHostConfig(configPath)
  if machineIdOverride.strip().len > 0:
    cfg.machineId = machineIdOverride.strip()

  let agentName = hostAgentName(cfg.machineId)
  let redisCfg = resolveRedisConfig()
  var cache = initTable[string, JsonNode]()

  let (openOut, openCode) = execCmdEx("rhizo open " & quoteShell(agentName) & " garden,host-agent")
  let hbOk = publishHostHeartbeat(cfg, agentName = agentName, redisCfg = redisCfg, ttlSec = DefaultHostHeartbeatTtlSec)

  if not jsonOutput:
    echo "[garden host-agent] Registered @" & agentName & " (machine_id=" & cfg.machineId &
         ", allow_remote_launch=" & $cfg.allowRemoteLaunch &
         ", heartbeat=" & (if hbOk: "ok" else: "failed") & ")"

  proc handleOneMessage(msg: JsonNode): JsonNode =
    let decision = evaluateHostControlRequest(cfg, msg, cache)
    let replyTo = extractReplyTo(msg)
    var reply: JsonNode
    if decision.status == "CACHED":
      reply = decision.cachedReply
    elif not decision.ok:
      reply = buildControlReply(decision.requestId, false, "REJECTED", error = decision.error)
      # Never cache unverified rejections (prevents unauthenticated request_id cache poisoning)
      if decision.verified and decision.requestId.len > 0:
        cache[decision.requestId] = reply
    else:
      reply = executeApprovedHostAction(decision, msg)
      if decision.verified and decision.requestId.len > 0:
        cache[decision.requestId] = reply
    sendControlReply(agentName, replyTo, reply)
    return reply

  var processedCount = 0
  var lastReply: JsonNode = newJNull()

  if openCode == 0 and openOut.contains("[PENDING BACKLOG]:"):
    for msg in parseInboundMessages(openOut):
      lastReply = handleOneMessage(msg)
      inc processedCount

  if not (once and processedCount > 0):
    while true:
      discard publishHostHeartbeat(cfg, agentName = agentName, redisCfg = redisCfg, ttlSec = DefaultHostHeartbeatTtlSec)
      let drainCmd = if once:
                       "rhizo drain 1 " & quoteShell(agentName) & " --format json"
                     else:
                       "rhizo listen " & quoteShell(agentName) & " --timeout 30 --quiet"
      let (rawOut, rawCode) = execCmdEx(drainCmd)
      if rawCode == 0 and rawOut.strip().len > 0:
        for msg in parseInboundMessages(rawOut):
          lastReply = handleOneMessage(msg)
          inc processedCount
      if once:
        break

  if jsonOutput:
    echo pretty(%*{
      "ok": true,
      "agent_name": agentName,
      "machine_id": cfg.machineId,
      "host": cfg.host,
      "allow_remote_launch": cfg.allowRemoteLaunch,
      "heartbeat_ok": hbOk,
      "processed": processedCount,
      "last_reply": lastReply
    })
  return 0
