# src/journal.nim
# Global JSONL event journal for Garden, Rhizo, and Vine telemetry.

import std/[os, strutils, json, times, algorithm]

type
  JournalContext* = object
    agent*: string
    harness*: string
    conversationId*: string
    transcriptPath*: string

proc isAllDigits(s: string): bool =
  if s.len == 0:
    return false
  for c in s:
    if c notin {'0'..'9'}:
      return false
  return true

proc isSafeIdSegment(s: string): bool =
  if s.len == 0 or s == "." or s == "..":
    return false
  for c in s:
    if c in {'/', '\\', '\0'}:
      return false
  if ".." in s:
    return false
  return true

proc getJournalPath*(): string =
  ## Return the global JSONL journal path, honoring GARDEN_JOURNAL_PATH when set.
  let envPath = getEnv("GARDEN_JOURNAL_PATH", "").strip()
  if envPath.len > 0:
    return envPath
  result = getHomeDir() / ".local" / "share" / "garden" / "journal.jsonl"

proc detectJournalContext*(): JournalContext =
  ## Capture ambient session metadata (Rhizo agent, harness, Antigravity conversation & transcript).
  result.agent = getEnv("RHIZO_AGENT_NAME", "").strip()
  if getEnv("ANTIGRAVITY_APP_DIR", "").len > 0:
    result.harness = "Antigravity IDE"
  elif getEnv("CLAUDE_CODE", "").len > 0:
    result.harness = "Claude Code CLI"
  elif getEnv("OPENCODE_DESKTOP", "").len > 0:
    result.harness = "OpenCode Desktop"
  elif getEnv("OPENCODE_SESSION_ID", "").len > 0:
    result.harness = "OpenCode"
  elif getEnv("CODEX_CLI", "").len > 0:
    result.harness = "Codex CLI"
  elif getEnv("CODEX_SESSION_ID", "").len > 0:
    result.harness = "ChatGPT Desktop / Codex"
  elif getEnv("PI_SESSION_ID", "").len > 0:
    result.harness = "Pi"
  elif getEnv("EEK_SESSION_ID", "").strip().len > 0 or
       getEnv("RHIZO_SESSION_ID", "").strip().toLowerAscii().startsWith("eek:"):
    result.harness = "EEK"
  else:
    result.harness = ""

  let convId = getEnv("ANTIGRAVITY_CONVERSATION_ID", "").strip()
  if isSafeIdSegment(convId):
    result.conversationId = convId
    let candidate = getHomeDir() / ".gemini" / "antigravity" / "brain" / convId / ".system_generated" / "logs" / "transcript.jsonl"
    if fileExists(candidate):
      result.transcriptPath = candidate

proc appendJournalEntry*(
  event, source, project: string;
  taskId = "",
  seedId = "",
  agent = "",
  auditor = "",
  harness = "",
  conversationId = "",
  transcriptPath = "",
  summary = "",
  details: JsonNode = newJNull()
) =
  ## Append a compact 1-line JSONL event record to the global Garden journal.
  when defined(inProcessTest):
    if getEnv("GARDEN_JOURNAL_PATH", "").strip().len == 0 and
       getEnv("GARDEN_JOURNAL_ENABLE", "").strip().toLowerAscii() notin ["1", "true", "yes"]:
      return

  let jPath = getJournalPath()
  if jPath.len == 0:
    return

  let nowTime = getTime()
  let epoch = nowTime.toUnix()
  let ts = nowTime.utc().format("yyyy-MM-dd'T'HH:mm:ss'Z'")
  let srcVal = if source.strip().len > 0: source.strip() else: "garden"
  let detailsNode = if details.isNil: newJNull() else: details

  let entry = %*{
    "ts": ts,
    "epoch": epoch,
    "event": event,
    "source": srcVal,
    "project": project,
    "task_id": taskId,
    "seed_id": seedId,
    "agent": agent,
    "auditor": auditor,
    "harness": harness,
    "conversation_id": conversationId,
    "transcript_path": transcriptPath,
    "summary": summary,
    "details": detailsNode
  }

  try:
    let pDir = jPath.parentDir()
    if pDir.len > 0 and not dirExists(pDir):
      createDir(pDir)
    let f = open(jPath, fmAppend)
    try:
      f.writeLine($entry)
    finally:
      f.close()
  except CatchableError:
    discard

proc stripFractionalSeconds(iso: string): string =
  let dotIdx = iso.find('.')
  if dotIdx < 0:
    return iso
  var endIdx = dotIdx + 1
  while endIdx < iso.len and iso[endIdx] in {'0'..'9'}:
    inc endIdx
  if endIdx == dotIdx + 1:
    return iso
  result = iso[0 ..< dotIdx] & iso[endIdx .. ^1]

proc parseSinceDuration*(raw: string, nowEpoch: int64): int64 =
  ## Parse relative duration (30m, 24h, 7d, 2w), ISO-8601 date (YYYY-MM-DD / RFC3339), or Unix epoch.
  let s = raw.strip()
  if s.len == 0:
    raise newException(ValueError, "Invalid --since value: cannot be empty.")

  if isAllDigits(s):
    try:
      return parseBiggestInt(s).int64
    except CatchableError:
      raise newException(ValueError, "Invalid --since Unix epoch '" & raw & "'.")

  let lower = s.toLowerAscii()
  if lower.len >= 2 and lower[^1] in {'s', 'm', 'h', 'd', 'w'} and isAllDigits(lower[0 ..< ^1]):
    let qty = try:
      parseBiggestInt(lower[0 ..< ^1]).int64
    except CatchableError:
      raise newException(ValueError, "Invalid --since duration '" & raw & "'.")
    let mult: int64 = case lower[^1]
      of 's': 1
      of 'm': 60
      of 'h': 3600
      of 'd': 86400
      of 'w': 604800
      else: 1
    return nowEpoch - (qty * mult)

  if s.len == 10 and s[4] == '-' and s[7] == '-':
    try:
      return parse(s, "yyyy-MM-dd", utc()).toTime().toUnix()
    except CatchableError:
      raise newException(ValueError, "Invalid --since ISO-8601 date '" & raw & "'.")

  var normalized = s
  if normalized.len > 10 and normalized[10] in {'t', 'T', ' '}:
    normalized[10] = 'T'
    if normalized[^1] == 'z':
      normalized[^1] = 'Z'
    normalized = stripFractionalSeconds(normalized)
    if normalized.endsWith("Z"):
      try:
        return parse(normalized, "yyyy-MM-dd'T'HH:mm:ss'Z'", utc()).toTime().toUnix()
      except CatchableError:
        discard
    else:
      try:
        return parse(normalized, "yyyy-MM-dd'T'HH:mm:sszzz").toTime().toUnix()
      except CatchableError:
        discard

  raise newException(
    ValueError,
    "Invalid --since value '" & raw & "': expected duration (30m, 24h, 7d, 2w), ISO-8601 date (YYYY-MM-DD / RFC3339), or Unix epoch."
  )

proc jsonFieldStr(node: JsonNode, key: string): string =
  if node.kind == JObject and node.hasKey(key) and node[key].kind == JString:
    return node[key].getStr()
  return ""

proc jsonFieldEpoch(node: JsonNode): int64 =
  if node.kind != JObject:
    return 0
  if node.hasKey("epoch"):
    case node["epoch"].kind
    of JInt: return node["epoch"].getBiggestInt().int64
    of JFloat: return node["epoch"].getFloat().int64
    of JString:
      let s = node["epoch"].getStr().strip()
      if isAllDigits(s):
        try: return parseBiggestInt(s).int64
        except CatchableError: discard
    else: discard
  let ts = jsonFieldStr(node, "ts")
  if ts.len > 0:
    try: return parseSinceDuration(ts, 0)
    except CatchableError: discard
  return 0

proc readJournalEntries*(
  journalPath: string,
  projectFilter: string = "",
  taskFilter: string = "",
  agentFilter: string = "",
  eventFilter: string = "",
  sinceEpoch: int64 = 0'i64,
  limit: int = 50
): seq[JsonNode] =
  ## Read and filter JSONL journal entries, returning newest-first up to `limit`.
  result = @[]
  if journalPath.len == 0 or not fileExists(journalPath):
    return result

  let pf = projectFilter.strip().toLowerAscii()
  let tf = taskFilter.strip().toLowerAscii()
  let af = agentFilter.strip().toLowerAscii()
  let ef = eventFilter.strip().toLowerAscii()

  var matched: seq[tuple[epoch: int64, idx: int, node: JsonNode]] = @[]
  let content = try: readFile(journalPath) except CatchableError: ""
  var lineIdx = 0
  for rawLine in content.splitLines():
    let trimmed = rawLine.strip()
    if trimmed.len == 0:
      inc lineIdx
      continue
    var parsed: JsonNode
    try:
      parsed = parseJson(trimmed)
    except CatchableError:
      inc lineIdx
      continue
    if parsed.isNil or parsed.kind != JObject:
      inc lineIdx
      continue

    let entryEpoch = jsonFieldEpoch(parsed)
    if sinceEpoch > 0 and entryEpoch < sinceEpoch:
      inc lineIdx
      continue
    if pf.len > 0 and jsonFieldStr(parsed, "project").toLowerAscii() != pf:
      inc lineIdx
      continue
    if tf.len > 0 and jsonFieldStr(parsed, "task_id").toLowerAscii() != tf:
      inc lineIdx
      continue
    if af.len > 0:
      let ag = jsonFieldStr(parsed, "agent").toLowerAscii()
      let au = jsonFieldStr(parsed, "auditor").toLowerAscii()
      if ag != af and au != af:
        inc lineIdx
        continue
    if ef.len > 0 and jsonFieldStr(parsed, "event").toLowerAscii() != ef:
      inc lineIdx
      continue

    matched.add((entryEpoch, lineIdx, parsed))
    inc lineIdx

  matched.sort(proc(a, b: tuple[epoch: int64, idx: int, node: JsonNode]): int =
    result = cmp(b.epoch, a.epoch)
    if result == 0:
      result = cmp(b.idx, a.idx)
  )

  let cap = if limit > 0: min(matched.len, limit) else: matched.len
  for i in 0 ..< cap:
    result.add(matched[i].node)

proc doJournal*(
  projectFilter: string = "",
  taskFilter: string = "",
  agentFilter: string = "",
  eventFilter: string = "",
  sinceRaw: string = "",
  limit: int = 50,
  jsonOutput: bool = false,
  journalPathOverride: string = ""
): int =
  let jPath = if journalPathOverride.len > 0: journalPathOverride else: getJournalPath()
  var sinceEpoch = 0'i64
  if sinceRaw.strip().len > 0:
    try:
      sinceEpoch = parseSinceDuration(sinceRaw, getTime().toUnix())
    except ValueError as e:
      if jsonOutput:
        echo $(%*{"ok": false, "error": e.msg})
      else:
        stderr.writeLine("[garden journal] Error: " & e.msg)
      return 1

  let entries = readJournalEntries(
    journalPath = jPath,
    projectFilter = projectFilter,
    taskFilter = taskFilter,
    agentFilter = agentFilter,
    eventFilter = eventFilter,
    sinceEpoch = sinceEpoch,
    limit = limit
  )

  if jsonOutput:
    var arr = newJArray()
    for e in entries:
      arr.add(e)
    echo pretty(%*{
      "ok": true,
      "journal_path": jPath,
      "count": entries.len,
      "entries": arr
    })
    return 0

  echo "=========================================================="
  echo "  Garden Global Journal (" & $entries.len & " entries)"
  echo "=========================================================="
  echo "Path: " & jPath
  if entries.len == 0:
    echo "\nNo matching journal entries."
    echo "=========================================================="
    return 0

  echo ""
  for e in entries:
    let ts = jsonFieldStr(e, "ts")
    let ev = jsonFieldStr(e, "event")
    let proj = jsonFieldStr(e, "project")
    let taskId = jsonFieldStr(e, "task_id")
    let seedId = jsonFieldStr(e, "seed_id")
    let ag = jsonFieldStr(e, "agent")
    let au = jsonFieldStr(e, "auditor")
    let sum = jsonFieldStr(e, "summary")
    let target = if taskId.len > 0: taskId elif seedId.len > 0: seedId else: "-"
    let actor = if ag.len > 0 and au.len > 0: ag & " / " & au
                elif ag.len > 0: ag
                elif au.len > 0: au
                else: "-"
    echo ts & "  [" & ev & "]  proj=" & (if proj.len > 0: proj else: "-") &
         "  target=" & target & "  agent=" & actor
    if sum.len > 0:
      echo "    " & sum
  echo "=========================================================="
  return 0
