# /Users/eek/Development/garden/src/seed.nim
# Botanical Task & Roadmap Seed Sowing Module.

import std/[os, osproc, strutils, json, times, algorithm, nativesockets, unicode]

const
  GardenVersion* = "0.2.55"

when defined(macosx) or defined(macos) or defined(bsd):
  proc sysctlbyname(name: cstring, oldp: pointer, oldlenp: ptr csize_t, newp: pointer, newlen: csize_t): cint {.importc: "sysctlbyname", header: "<sys/sysctl.h>".}

type
  SunlightLevel* = enum
    slLow = "low"
    slMedium = "medium"
    slHigh = "high"
    slBlazing = "blazing"

  SeedStatus* = enum
    ssSown = "SOWN"
    ssGerminated = "GERMINATED"
    ssSprouted = "SPROUTED"
    ssBloomed = "BLOOMED"
    ssHarvested = "HARVESTED"

  Seed* = object
    id*: string
    title*: string
    season*: string
    sunlight*: string
    tags*: seq[string]
    status*: string
    createdAt*: string
    updatedAt*: string
    framingStatus*: string
    frameAuthority*: string
    frameRef*: string
    framePacket*: string
    filePath*: string

proc isValidSunlight*(s: string): bool =
  let norm = s.toLowerAscii().strip()
  norm in ["low", "medium", "high", "blazing"]

proc normalizeSunlight*(s: string): string =
  let norm = s.toLowerAscii().strip()
  if isValidSunlight(norm):
    return norm
  return "medium"

proc isValidFramingStatus*(s: string): bool =
  let norm = s.toUpperAscii().strip()
  norm in ["UNFRAMED", "FRAMED", "BYPASSED"]

proc normalizeFramingStatus*(s: string): string =
  let norm = s.toUpperAscii().strip()
  if norm in ["UNFRAMED", "FRAMED", "BYPASSED"]:
    return norm
  return "UNFRAMED"

proc isValidFrameAuthority*(s: string): bool =
  let norm = s.toUpperAscii().strip()
  norm in ["", "INTERACTIVE", "AUTONOMOUS_DEFAULT", "BYPASS"]

proc normalizeFrameAuthority*(s: string): string =
  let norm = s.toUpperAscii().strip()
  if norm in ["INTERACTIVE", "AUTONOMOUS_DEFAULT", "BYPASS"]:
    return norm
  return ""

proc canonicalizePath*(p: string): string

proc findProjectRoot*(startDir: string = ""): string

proc validateFrameRef*(frameRef: string, projectRoot: string = ""): tuple[valid: bool, err: string, content: string] =
  let cleanRef = frameRef.strip()
  if cleanRef.len == 0:
    return (false, "frame_ref cannot be empty.", "")
  if isAbsolute(cleanRef) or cleanRef.startsWith("/") or cleanRef.startsWith("\\"):
    return (false, "frame_ref must be a relative path inside the project root, got: '" & cleanRef & "'", "")
  let normRef = cleanRef.replace('\\', '/').normalizedPath()
  if normRef == "." or normRef == ".." or normRef.startsWith("../") or normRef.contains("/../"):
    return (false, "frame_ref must stay within project root (path traversal rejected): '" & cleanRef & "'", "")
  let effRoot = canonicalizePath(if projectRoot.len > 0: projectRoot else: findProjectRoot())
  let candidate = effRoot / normRef
  if not fileExists(candidate):
    return (false, "frame_ref file does not exist: '" & cleanRef & "'", "")
  let resolved = canonicalizePath(candidate)
  let rootPrefix = if effRoot.endsWith(DirSep): effRoot else: effRoot & DirSep
  if resolved != effRoot and not resolved.startsWith(rootPrefix):
    return (false, "frame_ref escapes project root: '" & cleanRef & "'", "")
  let content = try:
    readFile(resolved)
  except CatchableError as e:
    return (false, "Failed to read frame_ref '" & cleanRef & "': " & e.msg, "")
  if content.strip().len == 0:
    return (false, "frame_ref file is empty: '" & cleanRef & "'", "")
  return (true, "", content)

proc validateSeedFraming*(s: Seed, projectRoot: string = ""): tuple[valid: bool, err: string, resolvedPacket: string] =
  let normStatus = normalizeFramingStatus(s.framingStatus)
  case normStatus
  of "UNFRAMED":
    return (false, "Seed '" & s.id & "' is UNFRAMED. Run frame-problem first and attach via 'garden frame " & s.id & " --frame-ref <path>' or '--frame-packet <text>' (or pass '--allow-unframed' / '--bypass-frame' strictly for trivial doc/cosmetic edits).", "")
  of "BYPASSED":
    return (true, "", "")
  of "FRAMED":
    if s.frameRef.strip().len > 0:
      let (ok, err, content) = validateFrameRef(s.frameRef, projectRoot)
      if not ok:
        return (false, err, "")
      return (true, "", content)
    elif s.framePacket.strip().len > 0:
      return (true, "", s.framePacket)
    else:
      return (false, "Seed '" & s.id & "' is marked FRAMED but has neither a valid frame_ref nor a non-empty frame_packet.", "")
  else:
    return (false, "Seed '" & s.id & "' has invalid framing_status '" & s.framingStatus & "'.", "")

proc resolveSeedFramingFields(
  frameRef: string,
  framePacket: string,
  frameAuthority: string,
  bypassFrame: bool,
  projectRoot: string,
  requireInput: bool
): tuple[framingStatus, frameAuthority, frameRef, framePacket: string] =
  let cleanRef = frameRef.strip()
  let cleanPacket = framePacket
  let rawAuth = frameAuthority.strip()
  let normAuth = normalizeFrameAuthority(rawAuth)

  if rawAuth.len > 0 and not isValidFrameAuthority(rawAuth):
    raise newException(ValueError, "Invalid frame_authority: '" & frameAuthority & "'. Valid values: INTERACTIVE, AUTONOMOUS_DEFAULT, BYPASS")

  if bypassFrame:
    if rawAuth.len > 0 and normAuth != "BYPASS":
      raise newException(ValueError, "Invalid frame_authority '" & frameAuthority & "' when bypass_frame is set (expected BYPASS).")
    return ("BYPASSED", "BYPASS", "", "")

  if cleanRef.len > 0:
    let (ok, err, _) = validateFrameRef(cleanRef, projectRoot)
    if not ok:
      raise newException(ValueError, err)
    if normAuth == "BYPASS":
      raise newException(ValueError, "frame_authority 'BYPASS' requires --bypass-frame.")
    let effAuth = if normAuth.len > 0: normAuth else: "INTERACTIVE"
    return ("FRAMED", effAuth, cleanRef.replace('\\', '/').normalizedPath(), cleanPacket)

  if cleanPacket.strip().len > 0:
    if normAuth == "BYPASS":
      raise newException(ValueError, "frame_authority 'BYPASS' requires --bypass-frame.")
    let effAuth = if normAuth.len > 0: normAuth else: "INTERACTIVE"
    return ("FRAMED", effAuth, "", cleanPacket)

  if cleanPacket.len > 0 or requireInput:
    raise newException(ValueError, "Framing requires a valid --frame-ref <path>, a non-empty --frame-packet <text>, or --bypass-frame.")

  if rawAuth.len > 0:
    raise newException(ValueError, "frame_authority '" & frameAuthority & "' requires --frame-ref, --frame-packet, or --bypass-frame.")

  return ("UNFRAMED", "", "", "")

proc slugify*(s: string): string =
  var res = ""
  for c in s.toLowerAscii():
    if c in {'a'..'z', '0'..'9'}:
      res.add(c)
    elif c in {' ', '-', '_', '.', '/', '\\', ':', ';', ',', '!', '?'}:
      if res.len > 0 and res[^1] != '-':
        res.add('-')
  while res.endsWith("-"):
    res = res[0..^2]
  while res.startsWith("-"):
    res = res[1..^1]
  if res.len == 0:
    res = "seed"
  return res

proc canonicalizePath*(p: string): string =
  if p.len == 0: return ""
  try:
    if dirExists(p) or fileExists(p):
      return expandFilename(p).normalizedPath
  except CatchableError:
    discard
  return p.normalizedPath

proc findProjectRoot*(startDir: string = ""): string =
  if startDir.len == 0:
    let envDir = getEnv("GARDEN_PROJECT_DIR", "")
    if envDir.len > 0 and dirExists(envDir):
      return canonicalizePath(envDir)
  var dir = if startDir.len > 0: startDir else: getCurrentDir()
  while dir.len > 0:
    let envCfg = getEnv("GARDEN_CONFIG", "")
    if (envCfg.len > 0 and fileExists(envCfg)) or
       fileExists(dir / "garden.toml") or 
       dirExists(dir / ".garden") or 
       dirExists(dir / ".git") or
       fileExists(dir / ".git"):
      return canonicalizePath(dir)
    let parent = dir.parentDir()
    if parent == dir:
      break
    dir = parent
  return canonicalizePath(if startDir.len > 0: startDir else: getCurrentDir())

proc getLocalHostName*(): string =
  let rh = getEnv("RHIZO_HOSTNAME", "").strip()
  if rh.len > 0: return rh
  let eh = getEnv("HOSTNAME", "").strip()
  if eh.len > 0: return eh
  try:
    let h = getHostname().strip()
    if h.len > 0: return h
  except CatchableError:
    discard
  return "localhost"

proc getLocalMachineId*(): string =
  for envKey in ["GARDEN_MACHINE_ID", "VINE_MACHINE_ID", "RHIZO_MACHINE_ID"]:
    let v = getEnv(envKey, "").strip()
    if v.len > 0: return v
  when defined(macosx) or defined(macos) or defined(bsd):
    var buf = newString(64)
    var size: csize_t = 64
    if sysctlbyname("kern.uuid", addr buf[0], addr size, nil, 0) == 0:
      if size > 1:
        let uid = buf[0 ..< int(size - 1)].strip()
        if uid.len > 0: return uid
  for p in ["/etc/machine-id", "/var/lib/dbus/machine-id"]:
    if fileExists(p):
      try:
        let id = readFile(p).strip()
        if id.len > 0: return id
      except CatchableError:
        discard
  return getLocalHostName()

proc isLocalHostRecord*(machineId, host: string; localMid: string = ""; localHost: string = ""): bool =
  let recMid = machineId.strip()
  let recHost = host.strip()
  let effMid = if localMid.len > 0: localMid.strip() else: getLocalMachineId()
  let effHost = if localHost.len > 0: localHost.strip() else: getLocalHostName()
  if recMid.len > 0:
    if effMid.len > 0:
      return recMid.toLowerAscii() == effMid.toLowerAscii()
    if recHost.len > 0 and effHost.len > 0:
      return recHost.toLowerAscii() == effHost.toLowerAscii()
    return false
  if recHost.len > 0:
    if effHost.len > 0:
      return recHost.toLowerAscii() == effHost.toLowerAscii()
    return false
  return true

proc stripInlineTomlComment(line: string): string =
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

proc unquoteSimpleToml(s: string): string =
  let t = s.strip()
  if t.len >= 2 and ((t.startsWith("\"") and t.endsWith("\"")) or (t.startsWith("'") and t.endsWith("'"))):
    return t[1 .. ^2].strip()
  return t

proc readGardenTomlProjectName(root: string): string =
  let cfgPath = root / "garden.toml"
  if not fileExists(cfgPath):
    return ""
  let content = try: readFile(cfgPath) except CatchableError: return ""
  var section = ""
  var topProject = ""
  for rawLine in content.splitLines():
    let line = stripInlineTomlComment(rawLine).strip()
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
    let val = unquoteSimpleToml(line[eqIdx + 1 .. ^1])
    if val.len == 0: continue
    if section == "project" and key in ["name", "project"]:
      return val
    elif section == "" and key == "project" and topProject.len == 0:
      topProject = val
  return topProject

proc normalizeOriginSlug*(rawUrl: string): string =
  var s = rawUrl.strip()
  if s.len == 0:
    return ""
  while s.len > 1 and (s.endsWith("/") or s.endsWith("\\")):
    s = s[0 .. ^2]
  if s.toLowerAscii().endsWith(".git"):
    s = s[0 .. ^5]
  while s.len > 1 and (s.endsWith("/") or s.endsWith("\\")):
    s = s[0 .. ^2]
  var tail = s
  let lastSlash = max(tail.rfind('/'), tail.rfind('\\'))
  if lastSlash >= 0:
    tail = tail[lastSlash + 1 .. ^1]
  if not rawUrl.contains("://"):
    let lastColon = tail.rfind(':')
    if lastColon >= 0:
      tail = tail[lastColon + 1 .. ^1]
  tail = tail.strip().toLowerAscii().replace(" ", "-")
  return tail

proc resolveCanonicalProjectName*(root: string = ""): string =
  ## Unified project identity across mismatched host checkout folder names:
  ## 1. Committed garden.toml ([project].name or top-level project)
  ## 2. Env var (GARDEN_PROJECT, then RHIZO_PROJECT)
  ## 3. Normalized git origin remote repo slug
  ## 4. lastPathPart fallback
  let effRoot = if root.len > 0: root else: findProjectRoot()
  let fromToml = readGardenTomlProjectName(effRoot)
  if fromToml.len > 0:
    return fromToml.toLowerAscii().replace(" ", "-")

  let envProj = getEnv("GARDEN_PROJECT", getEnv("RHIZO_PROJECT", "")).strip()
  if envProj.len > 0:
    return envProj.toLowerAscii().replace(" ", "-")

  if effRoot.len > 0 and dirExists(effRoot):
    try:
      let (outp, code) = execCmdEx("git -C " & quoteShell(effRoot) & " config --get remote.origin.url")
      if code == 0:
        let slug = normalizeOriginSlug(outp)
        if slug.len > 0:
          return slug
    except CatchableError:
      discard

  if effRoot.len > 0 and effRoot != "/":
    let tail = effRoot.lastPathPart.toLowerAscii().replace(" ", "-")
    if tail.len > 0:
      return tail
  return "default"

proc getSeedsDir*(projectRoot: string = ""): string =
  let root = if projectRoot.len > 0: projectRoot else: findProjectRoot()
  result = root / ".garden" / "seeds"

proc seedFilePath*(seedId: string, projectRoot: string = ""): string =
  let sDir = getSeedsDir(projectRoot)
  result = sDir / (seedId & ".toml")

proc escapeTomlString(s: string): string =
  result = "\""
  for c in s:
    case c
    of '\\': result.add("\\\\")
    of '"': result.add("\\\"")
    of '\b': result.add("\\b")
    of '\f': result.add("\\f")
    of '\n': result.add("\\n")
    of '\r': result.add("\\r")
    of '\t': result.add("\\t")
    else:
      if ord(c) < 0x20 or ord(c) == 0x7F:
        result.add("\\u" & toHex(ord(c), 4))
      else:
        result.add(c)
  result.add("\"")

proc unescapeTomlString(s: string): string =
  var str = s.strip()
  if str.startsWith("\"") and str.endsWith("\"") and str.len >= 2:
    str = str[1..^2]
  var res = ""
  var i = 0
  while i < str.len:
    if str[i] == '\\' and i + 1 < str.len:
      inc i
      case str[i]
      of '\\': res.add('\\')
      of '"': res.add('"')
      of 'b': res.add('\b')
      of 'f': res.add('\f')
      of 'n': res.add('\n')
      of 'r': res.add('\r')
      of 't': res.add('\t')
      of 'u':
        var decoded = false
        if i + 4 < str.len:
          let hex = str[i + 1 .. i + 4]
          var allHex = true
          for hc in hex:
            if hc notin HexDigits:
              allHex = false
              break
          if allHex:
            let cp = parseHexInt(hex)
            if cp >= 0 and cp <= 0x10FFFF and not (cp >= 0xD800 and cp <= 0xDFFF):
              res.add(toUTF8(Rune(cp)))
              i += 4
              decoded = true
        if not decoded:
          res.add("\\u")
      else: res.add(str[i])
    else:
      res.add(str[i])
    inc i
  return res

proc toToml*(s: Seed): string =
  result = "id = " & escapeTomlString(s.id) & "\n"
  result &= "title = " & escapeTomlString(s.title) & "\n"
  result &= "season = " & escapeTomlString(s.season) & "\n"
  result &= "sunlight = " & escapeTomlString(s.sunlight) & "\n"
  var tagStrs: seq[string] = @[]
  for t in s.tags:
    tagStrs.add(escapeTomlString(t))
  result &= "tags = [" & tagStrs.join(", ") & "]\n"
  result &= "status = " & escapeTomlString(s.status) & "\n"
  result &= "created_at = " & escapeTomlString(s.createdAt) & "\n"
  result &= "updated_at = " & escapeTomlString(s.updatedAt) & "\n"
  # Framing metadata MUST follow status/created_at/updated_at for mixed-version parser safety
  let normFraming = normalizeFramingStatus(s.framingStatus)
  let normAuth = normalizeFrameAuthority(s.frameAuthority)
  result &= "framing_status = " & escapeTomlString(normFraming) & "\n"
  if normAuth.len > 0:
    result &= "frame_authority = " & escapeTomlString(normAuth) & "\n"
  if s.frameRef.len > 0:
    result &= "frame_ref = " & escapeTomlString(s.frameRef) & "\n"
  if s.framePacket.len > 0:
    result &= "frame_packet = " & escapeTomlString(s.framePacket) & "\n"

proc parseTomlSeed*(content: string, filePath: string = ""): Seed =
  result.status = "SOWN"
  result.season = "spring"
  result.sunlight = "medium"
  result.tags = @[]
  result.framingStatus = "UNFRAMED"
  result.frameAuthority = ""
  result.frameRef = ""
  result.framePacket = ""
  result.filePath = filePath

  for rawLine in content.splitLines():
    let line = rawLine.strip()
    if line.len == 0 or line.startsWith("#"):
      continue
    let eqIdx = line.find('=')
    if eqIdx < 0:
      continue
    let key = line[0 ..< eqIdx].strip().toLowerAscii()
    let val = line[eqIdx + 1 .. ^1].strip()

    case key
    of "id":
      result.id = unescapeTomlString(val)
    of "title":
      result.title = unescapeTomlString(val)
    of "season":
      result.season = unescapeTomlString(val)
    of "sunlight":
      result.sunlight = normalizeSunlight(unescapeTomlString(val))
    of "status":
      result.status = unescapeTomlString(val)
    of "created_at":
      result.createdAt = unescapeTomlString(val)
    of "updated_at":
      result.updatedAt = unescapeTomlString(val)
    of "framing_status":
      result.framingStatus = normalizeFramingStatus(unescapeTomlString(val))
    of "frame_authority":
      result.frameAuthority = normalizeFrameAuthority(unescapeTomlString(val))
    of "frame_ref":
      result.frameRef = unescapeTomlString(val)
    of "frame_packet":
      result.framePacket = unescapeTomlString(val)
    of "tags":
      var rawTags = val
      if rawTags.startsWith("[") and rawTags.endsWith("]"):
        rawTags = rawTags[1..^2].strip()
      result.tags = @[]
      if rawTags.len > 0:
        for t in rawTags.split(','):
          let clean = unescapeTomlString(t.strip())
          if clean.len > 0:
            result.tags.add(clean)
    else:
      discard

  if result.id.len == 0 and result.title.len > 0:
    result.id = slugify(result.title)
  if result.id.len == 0:
    raise newException(ValueError, "Seed must define a non-empty id or title")

proc toJson*(s: Seed): JsonNode =
  result = newJObject()
  result["id"] = %s.id
  result["title"] = %s.title
  result["season"] = %s.season
  result["sunlight"] = %s.sunlight
  var jTags = newJArray()
  for t in s.tags:
    jTags.add(%t)
  result["tags"] = jTags
  result["status"] = %s.status
  result["created_at"] = %s.createdAt
  result["updated_at"] = %s.updatedAt
  result["framing_status"] = %normalizeFramingStatus(s.framingStatus)
  result["frame_authority"] = %normalizeFrameAuthority(s.frameAuthority)
  result["frame_ref"] = %s.frameRef
  result["frame_packet"] = %s.framePacket
  if s.filePath.len > 0:
    result["path"] = %s.filePath

proc parseJsonSeed*(node: JsonNode): Seed =
  result.id = if node.hasKey("id"): node["id"].getStr() else: ""
  result.title = if node.hasKey("title"): node["title"].getStr() else: ""
  result.season = if node.hasKey("season"): node["season"].getStr("spring") else: "spring"
  result.sunlight = if node.hasKey("sunlight"): normalizeSunlight(node["sunlight"].getStr("medium")) else: "medium"
  result.status = if node.hasKey("status"): node["status"].getStr("SOWN") else: "SOWN"
  result.createdAt = if node.hasKey("created_at"): node["created_at"].getStr() else: ""
  result.updatedAt = if node.hasKey("updated_at"): node["updated_at"].getStr() else: ""
  result.framingStatus = if node.hasKey("framing_status"): normalizeFramingStatus(node["framing_status"].getStr("UNFRAMED")) else: "UNFRAMED"
  result.frameAuthority = if node.hasKey("frame_authority"): normalizeFrameAuthority(node["frame_authority"].getStr("")) else: ""
  result.frameRef = if node.hasKey("frame_ref"): node["frame_ref"].getStr("") else: ""
  result.framePacket = if node.hasKey("frame_packet"): node["frame_packet"].getStr("") else: ""
  result.filePath = if node.hasKey("path"): node["path"].getStr() else: ""
  result.tags = @[]
  if node.hasKey("tags") and node["tags"].kind == JArray:
    for t in node["tags"]:
      result.tags.add(t.getStr())

proc saveSeed*(s: var Seed, projectRoot: string = ""): string =
  if s.title.strip().len == 0:
    raise newException(ValueError, "Seed title cannot be empty")
  if not isValidSunlight(s.sunlight):
    raise newException(ValueError, "Invalid sunlight level: '" & s.sunlight & "'. Valid levels: low, medium, high, blazing")
  
  if s.id.len == 0:
    s.id = slugify(s.title)
  if s.id.len == 0 or s.id in [".", ".."] or '/' in s.id or '\\' in s.id or ".." in s.id or '.' in s.id:
    raise newException(ValueError, "Invalid seed id: " & s.id)
  if s.status.len == 0:
    s.status = "SOWN"
  if s.season.len == 0:
    s.season = "spring"
  if s.sunlight.len == 0:
    s.sunlight = "medium"
  else:
    s.sunlight = normalizeSunlight(s.sunlight)
  s.framingStatus = normalizeFramingStatus(s.framingStatus)
  s.frameAuthority = normalizeFrameAuthority(s.frameAuthority)

  let nowIso = now().utc().format("yyyy-MM-dd'T'HH:mm:ss'Z'")
  if s.createdAt.len == 0:
    s.createdAt = nowIso
  s.updatedAt = nowIso

  let sDir = getSeedsDir(projectRoot)
  createDir(sDir)
  let dest = sDir / (s.id & ".toml")
  s.filePath = dest
  let tomlContent = toToml(s)
  writeFile(dest, tomlContent)
  return dest

proc plantSeed*(
  title: string,
  projectRoot: string = "",
  season: string = "spring",
  sunlight: string = "medium",
  tags: seq[string] = @[],
  customId: string = "",
  frameRef: string = "",
  framePacket: string = "",
  frameAuthority: string = "",
  bypassFrame: bool = false
): Seed =
  let cleanTitle = title.strip()
  if cleanTitle.len == 0:
    raise newException(ValueError, "Cannot plant seed with empty title")
  
  let normSunlight = sunlight.toLowerAscii().strip()
  if not isValidSunlight(normSunlight):
    raise newException(ValueError, "Invalid sunlight level: '" & sunlight & "'. Valid levels: low, medium, high, blazing")

  let framing = resolveSeedFramingFields(
    frameRef = frameRef,
    framePacket = framePacket,
    frameAuthority = frameAuthority,
    bypassFrame = bypassFrame,
    projectRoot = projectRoot,
    requireInput = false
  )

  let seedId = if customId.len > 0: customId.strip() else: slugify(cleanTitle)
  
  var seed = Seed(
    id: seedId,
    title: cleanTitle,
    season: if season.len > 0: season.strip() else: "spring",
    sunlight: normSunlight,
    tags: tags,
    status: "SOWN",
    framingStatus: framing.framingStatus,
    frameAuthority: framing.frameAuthority,
    frameRef: framing.frameRef,
    framePacket: framing.framePacket
  )
  discard saveSeed(seed, projectRoot)
  return seed

proc loadSeed*(seedIdentifier: string, projectRoot: string = ""): Seed

proc frameSeed*(
  seedId: string,
  frameRef: string = "",
  framePacket: string = "",
  frameAuthority: string = "",
  bypassFrame: bool = false,
  projectRoot: string = ""
): Seed =
  var seed = loadSeed(seedId, projectRoot)
  let framing = resolveSeedFramingFields(
    frameRef = frameRef,
    framePacket = framePacket,
    frameAuthority = frameAuthority,
    bypassFrame = bypassFrame,
    projectRoot = projectRoot,
    requireInput = true
  )
  seed.framingStatus = framing.framingStatus
  seed.frameAuthority = framing.frameAuthority
  seed.frameRef = framing.frameRef
  seed.framePacket = framing.framePacket
  discard saveSeed(seed, projectRoot)
  return seed

proc loadSeed*(seedIdentifier: string, projectRoot: string = ""): Seed =
  let cleanId = seedIdentifier.strip()
  if cleanId.len == 0:
    raise newException(ValueError, "Seed identifier cannot be empty")

  # 1. Direct path check
  if fileExists(cleanId):
    let content = readFile(cleanId)
    return parseTomlSeed(content, cleanId)

  let sDir = getSeedsDir(projectRoot)
  
  # 2. Check sDir / <cleanId>
  if fileExists(sDir / cleanId):
    let p = sDir / cleanId
    return parseTomlSeed(readFile(p), p)

  # 3. Check sDir / (<cleanId> & ".toml")
  let targetFile = sDir / (cleanId & ".toml")
  if fileExists(targetFile):
    return parseTomlSeed(readFile(targetFile), targetFile)

  # 4. Check if prefixed with "seed-"
  if not cleanId.startsWith("seed-"):
    let prefFile = sDir / ("seed-" & cleanId & ".toml")
    if fileExists(prefFile):
      return parseTomlSeed(readFile(prefFile), prefFile)
  else:
    let stripFile = sDir / (cleanId[5..^1] & ".toml")
    if fileExists(stripFile):
      return parseTomlSeed(readFile(stripFile), stripFile)

  raise newException(IOError, "Seed not found: '" & cleanId & "' in " & sDir)

proc listSeeds*(projectRoot: string = ""): seq[Seed] =
  result = @[]
  let sDir = getSeedsDir(projectRoot)
  if not dirExists(sDir):
    return result
  for kind, path in walkDir(sDir):
    if kind in {pcFile, pcLinkToFile} and path.endsWith(".toml"):
      try:
        let content = readFile(path)
        let s = parseTomlSeed(content, path)
        result.add(s)
      except CatchableError:
        discard
  result.sort(proc(a, b: Seed): int =
    cmp(a.createdAt, b.createdAt)
  )

const FallbackCodenameLexicon* = [
  "sequoia", "kestrel", "falcon", "redwood", "cedar", "alder", "hawk", "osprey",
  "breeze", "sedge", "chiron", "heron", "fox", "badger", "lynx", "otter"
]

proc allocateUniqueCodename*(project: string, roleSlug: string = "", usedNames: var seq[string]): string =
  let cleanProj = if project.len > 0: project.toLowerAscii().replace(" ", "-") else: "garden"
  # 1. Try rhizo name <project> first if rhizo is available
  try:
    let (outp, code) = execCmdEx("rhizo name " & quoteShell(cleanProj))
    if code == 0:
      let cand = outp.strip()
      if cand.len > 0 and cand notin usedNames:
        usedNames.add(cand)
        return cand
  except CatchableError:
    discard
  # 2. Fallback to lexicon
  for lex in FallbackCodenameLexicon:
    let cand = cleanProj & "-" & lex
    if cand notin usedNames:
      usedNames.add(cand)
      return cand
  # 3. If all exhausted, use counter
  var idx = usedNames.len + 1
  while true:
    let cand = cleanProj & "-worker-" & $idx
    if cand notin usedNames:
      usedNames.add(cand)
      return cand
    inc idx

