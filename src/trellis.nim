# src/trellis.nim
# Polyglot Contract Capability Discovery, vine.toml Scaffolding & Trellis Ceremony Engine.

import std/[os, osproc, strutils, json, tables, algorithm]
import seed

type
  ContractCapabilities* = object
    language*: string
    framework*: string
    typeChecker*: string
    runtimeContractLib*: string
    testRunner*: string
    buildCommand*: string
    testCommand*: string
    contractPrimitive*: string
    contractPrimitives*: seq[string]
    sealedPaths*: seq[string]
    sharedPaths*: seq[string]
    ownership*: Table[string, seq[string]]
    discoverySource*: string
    availableTools*: seq[string]
    warnings*: seq[string]

  TomlValKind = enum
    tvString, tvArray, tvTable

  TomlVal = object
    kind: TomlValKind
    strVal: string
    arrVal: seq[string]
    tableVal: Table[string, string]

proc toJson*(caps: ContractCapabilities): JsonNode =
  result = newJObject()
  result["language"] = %caps.language
  result["framework"] = %caps.framework
  result["type_checker"] = %caps.typeChecker
  result["runtime_contract_lib"] = %caps.runtimeContractLib
  result["test_runner"] = %caps.testRunner
  result["build_command"] = %caps.buildCommand
  result["test_command"] = %caps.testCommand
  result["contract_primitive"] = %caps.contractPrimitive
  result["contract_primitives"] = %caps.contractPrimitives
  result["sealed_paths"] = %caps.sealedPaths
  result["shared_paths"] = %caps.sharedPaths

  var ownObj = newJObject()
  var ownKeys: seq[string] = @[]
  for k in caps.ownership.keys:
    ownKeys.add(k)
  ownKeys.sort()
  for k in ownKeys:
    ownObj[k] = %caps.ownership[k]
  result["ownership"] = ownObj

  result["discovery_source"] = %caps.discoverySource
  result["available_tools"] = %caps.availableTools
  result["warnings"] = %caps.warnings

# --- Deterministic Structural TOML Parser ---

proc stripInlineTomlComment(line: string): string =
  var quoteChar = '\0'
  var tripleQuote = false
  var escaped = false
  var i = 0
  while i < line.len:
    let c = line[i]
    if escaped:
      result.add(c)
      escaped = false
      inc i
      continue
    if quoteChar == '"' and not tripleQuote and c == '\\':
      result.add(c)
      escaped = true
      inc i
      continue
    if quoteChar == '\0':
      if i + 2 < line.len and ((line[i .. i + 2] == "\"\"\"") or (line[i .. i + 2] == "'''")):
        quoteChar = c
        tripleQuote = true
        result.add(line[i .. i + 2])
        i += 3
        continue
      elif c == '"' or c == '\'':
        quoteChar = c
      elif c == '#':
        break
    else:
      if tripleQuote:
        if i + 2 < line.len and line[i .. i + 2] == repeat(quoteChar, 3):
          quoteChar = '\0'
          tripleQuote = false
          result.add(line[i .. i + 2])
          i += 3
          continue
      elif c == quoteChar:
        quoteChar = '\0'
    result.add(c)
    inc i
  result = result.strip()

proc unescapeTomlScalar(raw: string): string =
  let s = raw.strip()
  if s.len >= 6 and ((s.startsWith("\"\"\"") and s.endsWith("\"\"\"")) or (s.startsWith("'''") and s.endsWith("'''"))):
    var body = s[3 .. ^4]
    if body.startsWith("\r\n"): body = body[2 .. ^1]
    elif body.startsWith("\n"): body = body[1 .. ^1]
    if s.startsWith("'''"):
      return body
    var res = ""
    var i = 0
    while i < body.len:
      if body[i] == '\\' and i + 1 < body.len:
        inc i
        case body[i]
        of '\\': res.add('\\')
        of '"': res.add('"')
        of 'n': res.add('\n')
        of 'r': res.add('\r')
        of 't': res.add('\t')
        else: res.add(body[i])
      else:
        res.add(body[i])
      inc i
    return res
  if s.len >= 2 and s.startsWith("'") and s.endsWith("'"):
    return s[1 .. ^2]
  if s.len >= 2 and s.startsWith("\"") and s.endsWith("\""):
    let inner = s[1 .. ^2]
    var i = 0
    while i < inner.len:
      if inner[i] == '\\' and i + 1 < inner.len:
        inc i
        case inner[i]
        of '\\': result.add('\\')
        of '"': result.add('"')
        of 'n': result.add('\n')
        of 'r': result.add('\r')
        of 't': result.add('\t')
        else: result.add(inner[i])
      else:
        result.add(inner[i])
      inc i
    return result
  return s

proc bracketBalanceDelta(s: string): tuple[delimitersBalanced: bool, depth: int] =
  var quoteChar = '\0'
  var escaped = false
  var depth = 0
  var braceDepth = 0
  for c in s:
    if escaped:
      escaped = false
      continue
    if quoteChar == '"' and c == '\\':
      escaped = true
      continue
    if quoteChar == '\0':
      if c == '"' or c == '\'':
        quoteChar = c
      elif c == '[':
        inc depth
      elif c == ']':
        dec depth
      elif c == '{':
        inc braceDepth
      elif c == '}':
        dec braceDepth
    elif c == quoteChar:
      quoteChar = '\0'
  return (quoteChar == '\0' and depth <= 0 and braceDepth <= 0, max(depth, braceDepth))

proc splitTopLevelCommaItems(inner: string): seq[string] =
  var cur = ""
  var quoteChar = '\0'
  var escaped = false
  var depth = 0
  var braceDepth = 0
  for c in inner:
    if escaped:
      cur.add(c)
      escaped = false
      continue
    if quoteChar == '"' and c == '\\':
      cur.add(c)
      escaped = true
      continue
    if quoteChar == '\0':
      if c == '"' or c == '\'':
        quoteChar = c
        cur.add(c)
      elif c == '[':
        inc depth
        cur.add(c)
      elif c == ']':
        dec depth
        cur.add(c)
      elif c == '{':
        inc braceDepth
        cur.add(c)
      elif c == '}':
        dec braceDepth
        cur.add(c)
      elif c == ',' and depth == 0 and braceDepth == 0:
        let trimmed = cur.strip()
        if trimmed.len > 0:
          result.add(trimmed)
        cur = ""
      else:
        cur.add(c)
    else:
      if c == quoteChar:
        quoteChar = '\0'
      cur.add(c)
  let trimmed = cur.strip()
  if trimmed.len > 0:
    result.add(trimmed)

proc parseTomlValue(rawVal: string): TomlVal =
  let s = rawVal.strip()
  if s.startsWith("[") and s.endsWith("]"):
    let inner = s[1 .. ^2].strip()
    var arr: seq[string] = @[]
    if inner.len > 0:
      for item in splitTopLevelCommaItems(inner):
        if item.startsWith("{") and item.endsWith("}"):
          continue
        let clean = unescapeTomlScalar(item)
        if clean.len > 0:
          arr.add(clean)
    return TomlVal(kind: tvArray, arrVal: arr)
  elif s.startsWith("{") and s.endsWith("}"):
    let inner = s[1 .. ^2].strip()
    var tbl = initTable[string, string]()
    if inner.len > 0:
      for item in splitTopLevelCommaItems(inner):
        let eqIdx = item.find('=')
        if eqIdx > 0:
          let k = unescapeTomlScalar(item[0 ..< eqIdx]).toLowerAscii()
          let v = unescapeTomlScalar(item[eqIdx + 1 .. ^1])
          tbl[k] = v
    return TomlVal(kind: tvTable, tableVal: tbl)
  else:
    return TomlVal(kind: tvString, strVal: unescapeTomlScalar(s))

proc parseTomlSections(content: string): Table[string, Table[string, TomlVal]] =
  result = initTable[string, Table[string, TomlVal]]()
  result[""] = initTable[string, TomlVal]()
  var curSection = ""
  var pendingKey = ""
  var pendingVal = ""

  for rawLine in content.splitLines():
    let cleanLine = stripInlineTomlComment(rawLine)
    if cleanLine.len == 0:
      continue

    if pendingKey.len > 0:
      if pendingVal.len > 0:
        pendingVal.add(" ")
      pendingVal.add(cleanLine)
      let bal = bracketBalanceDelta(pendingVal)
      if bal.delimitersBalanced:
        if not result.hasKey(curSection):
          result[curSection] = initTable[string, TomlVal]()
        result[curSection][pendingKey] = parseTomlValue(pendingVal)
        pendingKey = ""
        pendingVal = ""
      continue

    if cleanLine.startsWith("[[") and cleanLine.endsWith("]]"):
      let sec = cleanLine[2 .. ^3].strip().toLowerAscii()
      curSection = sec
      if not result.hasKey(curSection):
        result[curSection] = initTable[string, TomlVal]()
      continue

    if cleanLine.startsWith("[") and cleanLine.endsWith("]"):
      let rawSec = cleanLine[1 .. ^2].strip()
      var segs: seq[string] = @[]
      var curSeg = ""
      var qChar = '\0'
      for c in rawSec:
        if qChar == '\0' and (c == '"' or c == '\''):
          qChar = c
        elif qChar == c:
          qChar = '\0'
        elif qChar == '\0' and c == '.':
          segs.add(curSeg.strip().toLowerAscii())
          curSeg = ""
          continue
        curSeg.add(c)
      if curSeg.strip().len > 0:
        segs.add(curSeg.strip().toLowerAscii())
      curSection = segs.join(".")
      if not result.hasKey(curSection):
        result[curSection] = initTable[string, TomlVal]()
      continue

    # Find '=' outside quotes
    var eqIdx = -1
    var qChar = '\0'
    var escaped = false
    for idx, c in cleanLine:
      if escaped:
        escaped = false
        continue
      if qChar == '"' and c == '\\':
        escaped = true
        continue
      if qChar == '\0':
        if c == '"' or c == '\'':
          qChar = c
        elif c == '=':
          eqIdx = idx
          break
      elif c == qChar:
        qChar = '\0'

    if eqIdx > 0:
      let key = unescapeTomlScalar(cleanLine[0 ..< eqIdx]).toLowerAscii()
      let rawVal = cleanLine[eqIdx + 1 .. ^1].strip()
      if rawVal.startsWith("[") or rawVal.startsWith("{"):
        let bal = bracketBalanceDelta(rawVal)
        if not bal.delimitersBalanced:
          pendingKey = key
          pendingVal = rawVal
          continue
      if not result.hasKey(curSection):
        result[curSection] = initTable[string, TomlVal]()
      result[curSection][key] = parseTomlValue(rawVal)

proc tomlValAsList(v: TomlVal): seq[string] =
  case v.kind
  of tvArray:
    for item in v.arrVal:
      let clean = item.strip()
      if clean.len > 0 and clean notin result:
        result.add(clean)
  of tvString:
    for part in v.strVal.split(','):
      let clean = unescapeTomlScalar(part).strip()
      if clean.len > 0 and clean notin result:
        result.add(clean)
  of tvTable:
    discard

const PlainJsBuildCmd* = "node -e \"const fs=require('fs'),p=require('path'),cp=require('child_process'),skip=new Set(['node_modules','dist','build']);let bad=0;const walk=d=>{for(const e of fs.readdirSync(d,{withFileTypes:true})){if(e.name.startsWith('.')||skip.has(e.name))continue;const f=p.join(d,e.name);if(e.isDirectory())walk(f);else if(['.js','.mjs','.cjs'].some(x=>e.name.endsWith(x))){const r=cp.spawnSync(process.execPath,['--unhandled-rejections=strict','--check',f],{stdio:['ignore','pipe','pipe']});if(r.status!==0||(r.stderr&&r.stderr.length>0)){if(r.stderr)process.stderr.write(r.stderr);bad=1;}}}};walk('.');process.exit(bad)\""

proc resolveGardenContractFirst*(projectDir: string = "", optNoTrellis: bool = false): bool =
  ## Shared config resolution for Contract-First Trellis mode.
  ## Explicit `--no-trellis` overrides everything (`false`); otherwise inspects
  ## `[swarm]` / `[project]` `contract_first` in `garden.toml`, defaulting to `true`.
  if optNoTrellis:
    return false
  let root = if projectDir.strip().len > 0: projectDir.strip() else: findProjectRoot()
  let cfgPath = root / "garden.toml"
  if fileExists(cfgPath):
    try:
      let secs = parseTomlSections(readFile(cfgPath))
      for secName in ["swarm", "project", ""]:
        if secs.hasKey(secName):
          let tbl = secs[secName]
          for key in ["contract_first", "contractfirst"]:
            if tbl.hasKey(key) and tbl[key].kind == tvString:
              let lowVal = tbl[key].strVal.toLowerAscii().strip()
              if lowVal in ["false", "0", "no", "off"]:
                return false
              elif lowVal in ["true", "1", "yes", "on"]:
                return true
    except CatchableError:
      discard
  return true

# --- Layer 1: vine.toml / .vine.toml ---

proc findVineTomlPath*(repoDir: string): string =
  for candidate in ["vine.toml", ".vine.toml"]:
    let p = repoDir / candidate
    if fileExists(p):
      return p
  return ""

proc parseLayer1VineToml(repoDir: string, caps: var ContractCapabilities): tuple[present: bool, hasBuildCommand: bool] =
  let vinePath = findVineTomlPath(repoDir)
  if vinePath.len == 0:
    return (false, false)

  caps.discoverySource = "vine.toml"
  var hasBuildCmd = false

  try:
    let sections = parseTomlSections(readFile(vinePath))
    # Root section fallbacks (matching vine/src/config.nim)
    if sections.hasKey(""):
      for k, v in sections[""]:
        let normK = k.replace("-", "_")
        if normK in ["test_command", "testcommand"] and v.kind == tvString and v.strVal.len > 0:
          caps.testCommand = v.strVal
        elif normK in ["build_command", "buildcommand"] and v.kind == tvString and v.strVal.len > 0:
          caps.buildCommand = v.strVal
          hasBuildCmd = true

    if sections.hasKey("verification"):
      for k, v in sections["verification"]:
        let normK = k.replace("-", "_")
        if normK in ["test_command", "testcommand"] and v.kind == tvString and v.strVal.len > 0:
          caps.testCommand = v.strVal

    if sections.hasKey("contracts"):
      for k, v in sections["contracts"]:
        let normK = k.replace("-", "_")
        case normK
        of "build_command", "buildcommand":
          if v.kind == tvString and v.strVal.len > 0:
            caps.buildCommand = v.strVal
            hasBuildCmd = true
        of "contract_primitive", "contractprimitive":
          if v.kind == tvString and v.strVal.len > 0:
            caps.contractPrimitive = v.strVal
        of "contract_primitives", "contractprimitives", "primitives", "markers":
          let list = tomlValAsList(v)
          if list.len > 0:
            caps.contractPrimitives = list
        of "sealed_paths", "sealedpaths", "sealed":
          let list = tomlValAsList(v)
          if list.len > 0:
            caps.sealedPaths = list
        else:
          discard

    if sections.hasKey("ownership"):
      for k, v in sections["ownership"]:
        let list = tomlValAsList(v)
        if list.len > 0:
          let normK = k.toLowerAscii().replace("-", "_")
          if normK in ["shared_paths", "sharedpaths"]:
            caps.sharedPaths = list
          else:
            caps.ownership[k.toLowerAscii()] = list
  except CatchableError as e:
    caps.warnings.add("Failed to parse " & vinePath & ": " & e.msg)

  return (true, hasBuildCmd)

# --- Layer 2: Polyglot Manifest & Dependency Discovery ---

proc normalizePyDepName(raw: string): string =
  var s = raw.strip()
  if s.len == 0 or s.startsWith("#") or s.startsWith("-"):
    return ""
  # Strip inline comment
  var q = '\0'
  var noComment = ""
  for c in s:
    if q == '\0' and (c == '"' or c == '\''):
      q = c
    elif q == c:
      q = '\0'
    elif q == '\0' and c == '#':
      break
    noComment.add(c)
  s = noComment.strip()
  if s.len == 0:
    return ""
  var namePart = ""
  for c in s:
    if c in {'a'..'z', 'A'..'Z', '0'..'9', '-', '_', '.'}:
      namePart.add(c)
    else:
      break
  result = namePart.toLowerAscii().replace("-", "_").replace(".", "_")

proc extractQuotedStringsFromText(content: string): seq[string] =
  ## Lexical scan extracting string literals cleanly from Python setup.py / Nimble files.
  var i = 0
  while i < content.len:
    let c = content[i]
    if c == '#':
      while i < content.len and content[i] != '\n':
        inc i
    elif c == '"' or c == '\'':
      let q = c
      inc i
      var buf = ""
      while i < content.len:
        if content[i] == '\\' and i + 1 < content.len:
          inc i
          buf.add(content[i])
        elif content[i] == q:
          inc i
          break
        else:
          buf.add(content[i])
        inc i
      if buf.len > 0:
        result.add(buf)
    else:
      inc i

proc hasNimFiles(dir: string): bool =
  for kind, p in walkDir(dir):
    if kind in {pcFile, pcLinkToFile} and p.endsWith(".nim"):
      return true
  for sub in ["src", "tests", "test", "lib", "app"]:
    let subDir = dir / sub
    if dirExists(subDir):
      for p in walkDirRec(subDir):
        if p.endsWith(".nim"):
          return true
  return false

proc findNimbleFiles(dir: string): seq[string] =
  for kind, p in walkDir(dir):
    if kind in {pcFile, pcLinkToFile} and p.endsWith(".nimble"):
      result.add(p)
  result.sort()

proc discoverNimPackage(pkgDir: string): tuple[matched: bool, caps: ContractCapabilities] =
  let nimbleFiles = findNimbleFiles(pkgDir)
  let hasNimCfg = fileExists(pkgDir / "config.nims") or fileExists(pkgDir / "nim.cfg")
  if nimbleFiles.len == 0 and not (hasNimCfg and hasNimFiles(pkgDir)):
    return (false, ContractCapabilities())

  var caps = ContractCapabilities(
    language: "nim",
    typeChecker: "nim check",
    runtimeContractLib: "typeof(proc) + UnimplementedContractError",
    testRunner: "nimble test",
    buildCommand: "nimble check",
    testCommand: "nimble test",
    contractPrimitive: "nim check + typeof(proc) + UNIMPLEMENTED_CONTRACT",
    contractPrimitives: @["UNIMPLEMENTED_CONTRACT"],
    sealedPaths: @["src/*_contract*.nim", "src/contracts/**", "tests/contract_*.nim", "tests/contracts/**"],
    ownership: initTable[string, seq[string]](),
    discoverySource: "manifest"
  )

  var nimbleDeps: seq[string] = @[]
  for nf in nimbleFiles:
    try:
      for line in readFile(nf).splitLines():
        let t = line.strip()
        if t.startsWith("requires"):
          for strLit in extractQuotedStringsFromText(t):
            for part in strLit.split(','):
              let pkg = normalizePyDepName(part)
              if pkg.len > 0 and pkg notin nimbleDeps:
                nimbleDeps.add(pkg)
    except CatchableError:
      discard

  for fw in ["prologue", "jester", "mummy", "happyx", "karax", "cligen"]:
    if fw in nimbleDeps:
      caps.framework = fw
      break

  return (true, caps)

proc discoverRustPackage(pkgDir: string): tuple[matched: bool, caps: ContractCapabilities] =
  let cargoPath = pkgDir / "Cargo.toml"
  if not fileExists(cargoPath):
    return (false, ContractCapabilities())

  var caps = ContractCapabilities(
    language: "rust",
    typeChecker: "cargo check --tests",
    runtimeContractLib: "trait + serde",
    testRunner: "cargo test",
    buildCommand: "cargo check --tests",
    testCommand: "cargo test",
    contractPrimitive: "Rust trait + cargo check --tests + UNIMPLEMENTED_CONTRACT",
    contractPrimitives: @["UNIMPLEMENTED_CONTRACT"],
    sealedPaths: @["src/contracts.rs", "src/contracts/**", "tests/contract_*.rs"],
    ownership: initTable[string, seq[string]](),
    discoverySource: "manifest"
  )

  var deps: seq[string] = @[]
  try:
    let sections = parseTomlSections(readFile(cargoPath))
    for secName, tbl in sections:
      if secName in ["dependencies", "dev-dependencies", "build-dependencies", "workspace.dependencies"]:
        for k, _ in tbl:
          deps.add(k.toLowerAscii())
      elif secName.startsWith("dependencies.") or secName.startsWith("dev-dependencies."):
        let parts = secName.split('.')
        if parts.len >= 2:
          deps.add(parts[1].toLowerAscii())
  except CatchableError:
    discard

  for fw in ["axum", "actix-web", "rocket", "tonic", "poem", "warp", "clap"]:
    if fw in deps:
      caps.framework = fw
      break

  return (true, caps)

proc discoverGoPackage(pkgDir: string): tuple[matched: bool, caps: ContractCapabilities] =
  let goModPath = pkgDir / "go.mod"
  if not fileExists(goModPath):
    return (false, ContractCapabilities())

  var caps = ContractCapabilities(
    language: "go",
    typeChecker: "go test -run=^$ ./...",
    runtimeContractLib: "Go interface",
    testRunner: "go test ./...",
    buildCommand: "go test -run=^$ ./...",
    testCommand: "go test ./...",
    contractPrimitive: "Go interface + go test -run=^$ ./... + UNIMPLEMENTED_CONTRACT",
    contractPrimitives: @["UNIMPLEMENTED_CONTRACT"],
    sealedPaths: @["*_contract.go", "contracts/**", "*_contract_test.go"],
    ownership: initTable[string, seq[string]](),
    discoverySource: "manifest"
  )

  var mods: seq[string] = @[]
  try:
    var inRequireBlock = false
    for rawLine in readFile(goModPath).splitLines():
      let line = rawLine.split("//")[0].strip()
      if line.len == 0:
        continue
      if line.startsWith("require ("):
        inRequireBlock = true
        continue
      if inRequireBlock:
        if line == ")":
          inRequireBlock = false
          continue
        let parts = line.splitWhitespace()
        if parts.len >= 1:
          mods.add(parts[0].toLowerAscii())
      elif line.startsWith("require "):
        let parts = line[8 .. ^1].strip().splitWhitespace()
        if parts.len >= 1:
          mods.add(parts[0].toLowerAscii())
  except CatchableError:
    discard

  const goFrameworks = [
    ("github.com/gin-gonic/gin", "gin"),
    ("github.com/labstack/echo", "echo"),
    ("github.com/gofiber/fiber", "fiber"),
    ("github.com/go-chi/chi", "chi"),
    ("github.com/spf13/cobra", "cobra")
  ]
  for (modPrefix, fwName) in goFrameworks:
    for m in mods:
      if m == modPrefix or m.startsWith(modPrefix & "/"):
        caps.framework = fwName
        break
    if caps.framework.len > 0:
      break

  return (true, caps)

proc findPythonRequirementsFiles(pkgDir: string): seq[string] =
  for kind, p in walkDir(pkgDir):
    if kind in {pcFile, pcLinkToFile}:
      let fn = extractFilename(p).toLowerAscii()
      if fn.startsWith("requirements") and fn.endsWith(".txt"):
        result.add(p)
  result.sort()

proc discoverPythonPackage(pkgDir: string): tuple[matched: bool, caps: ContractCapabilities] =
  let pyprojectPath = pkgDir / "pyproject.toml"
  let reqFiles = findPythonRequirementsFiles(pkgDir)
  let setupPyPath = pkgDir / "setup.py"
  let mypyIni = fileExists(pkgDir / "mypy.ini") or fileExists(pkgDir / ".mypy.ini")
  let pyrightCfg = fileExists(pkgDir / "pyrightconfig.json")
  let pytestIni = fileExists(pkgDir / "pytest.ini")

  if not fileExists(pyprojectPath) and reqFiles.len == 0 and not fileExists(setupPyPath) and not mypyIni and not pyrightCfg:
    return (false, ContractCapabilities())

  var deps: seq[string] = @[]
  var hasUvTool = fileExists(pkgDir / "uv.lock")
  var hasPoetryLock = fileExists(pkgDir / "poetry.lock")
  var hasMypyConfig = mypyIni
  var hasPyrightConfig = pyrightCfg
  var hasPytestConfig = pytestIni or fileExists(pkgDir / "conftest.py") or fileExists(pkgDir / "tests" / "conftest.py")

  proc addDep(raw: string) =
    let norm = normalizePyDepName(raw)
    if norm.len > 0 and norm notin deps:
      deps.add(norm)

  if fileExists(pyprojectPath):
    try:
      let sections = parseTomlSections(readFile(pyprojectPath))
      if sections.hasKey("tool.uv"):
        hasUvTool = true
      if sections.hasKey("tool.mypy"):
        hasMypyConfig = true
      if sections.hasKey("tool.pyright"):
        hasPyrightConfig = true
      if sections.hasKey("tool.pytest") or sections.hasKey("tool.pytest.ini_options"):
        hasPytestConfig = true

      if sections.hasKey("project") and sections["project"].hasKey("dependencies"):
        for item in tomlValAsList(sections["project"]["dependencies"]):
          addDep(item)

      for secName, tbl in sections:
        if secName == "project.optional-dependencies" or secName == "dependency-groups":
          for _, v in tbl:
            for item in tomlValAsList(v):
              addDep(item)
        elif secName == "tool.uv":
          for k, v in tbl:
            if k in ["dev_dependencies", "dev-dependencies"]:
              for item in tomlValAsList(v):
                addDep(item)
        elif secName in ["tool.poetry.dependencies", "tool.poetry.dev-dependencies"] or
             (secName.startsWith("tool.poetry.group.") and secName.endsWith(".dependencies")):
          for k, _ in tbl:
            let normK = normalizePyDepName(k)
            if normK.len > 0 and normK != "python" and normK notin deps:
              deps.add(normK)
    except CatchableError:
      discard

  for rf in reqFiles:
    try:
      for rawLine in readFile(rf).splitLines():
        addDep(rawLine)
    except CatchableError:
      discard

  if fileExists(setupPyPath):
    try:
      for lit in extractQuotedStringsFromText(readFile(setupPyPath)):
        addDep(lit)
    except CatchableError:
      discard

  let prefix = if hasUvTool: "uv run "
               elif hasPoetryLock: "poetry run "
               else: ""

  var runtimeLib = "typing.Protocol + inspect.signature"
  for candidate in ["pydantic", "msgspec", "attrs", "marshmallow", "beartype"]:
    if candidate in deps:
      runtimeLib = candidate
      break

  var framework = ""
  for fw in ["fastapi", "litestar", "django", "flask", "starlette", "aiohttp", "typer", "click"]:
    if fw in deps:
      framework = fw
      break

  var typeChecker = "python3 -m compileall -q ."
  var buildCmd = "python3 -m compileall -q ."
  if ("mypy" in deps) or hasMypyConfig:
    typeChecker = "mypy"
    buildCmd = prefix & "mypy ."
  elif ("pyright" in deps) or hasPyrightConfig:
    typeChecker = "pyright"
    buildCmd = prefix & "pyright"

  var testRunner = "python3 -m unittest discover"
  var testCmd = "python3 -m unittest discover"
  if ("pytest" in deps) or hasPytestConfig:
    testRunner = "pytest"
    testCmd = prefix & "pytest"

  let caps = ContractCapabilities(
    language: "python",
    framework: framework,
    typeChecker: typeChecker,
    runtimeContractLib: runtimeLib,
    testRunner: testRunner,
    buildCommand: buildCmd,
    testCommand: testCmd,
    contractPrimitive: typeChecker & " + " & runtimeLib & " + UNIMPLEMENTED_CONTRACT",
    contractPrimitives: @["UNIMPLEMENTED_CONTRACT"],
    sealedPaths: @["src/**/contracts*.py", "src/**/protocols*.py", "tests/contract_*.py", "tests/test_contract_*.py"],
    ownership: initTable[string, seq[string]](),
    discoverySource: "manifest"
  )
  return (true, caps)

proc discoverJsTsPackage(pkgDir: string): tuple[matched: bool, caps: ContractCapabilities] =
  let pkgJsonPath = pkgDir / "package.json"
  let tsconfigPath = pkgDir / "tsconfig.json"
  if not fileExists(pkgJsonPath) and not fileExists(tsconfigPath):
    return (false, ContractCapabilities())

  var deps: seq[string] = @[]
  var scripts = initTable[string, string]()

  if fileExists(pkgJsonPath):
    try:
      let j = parseJson(readFile(pkgJsonPath))
      if j.kind == JObject:
        for depSection in ["dependencies", "devDependencies", "peerDependencies", "optionalDependencies"]:
          if j.hasKey(depSection) and j[depSection].kind == JObject:
            for k, _ in j[depSection]:
              let low = k.toLowerAscii()
              if low notin deps:
                deps.add(low)
        if j.hasKey("scripts") and j["scripts"].kind == JObject:
          for k, v in j["scripts"]:
            if v.kind == JString:
              scripts[k] = v.getStr().strip()
    except CatchableError:
      discard

  let isTs = ("typescript" in deps) or fileExists(tsconfigPath)
  let lang = if isTs: "typescript" else: "javascript"

  var runtimeLib = if isTs: "TypeScript interface + runtime guard" else: "JSDoc + runtime guard"
  for (depKey, libName) in [
    ("zod", "zod"),
    ("valibot", "valibot"),
    ("@sinclair/typebox", "typebox"),
    ("typebox", "typebox"),
    ("io-ts", "io-ts"),
    ("arktype", "arktype")
  ]:
    if depKey in deps:
      runtimeLib = libName
      break

  var framework = ""
  for (depKey, fwName) in [
    ("next", "next"),
    ("@nestjs/core", "nestjs"),
    ("fastify", "fastify"),
    ("express", "express"),
    ("hono", "hono"),
    ("elysia", "elysia"),
    ("svelte", "svelte"),
    ("vue", "vue"),
    ("react", "react")
  ]:
    if depKey in deps:
      framework = fwName
      break

  let usePnpm = fileExists(pkgDir / "pnpm-lock.yaml")
  var typeChecker = if isTs: "tsc --noEmit" else: "node --check"
  var buildCmd = if isTs:
                   if scripts.hasKey("typecheck") and scripts["typecheck"].len > 0:
                     if usePnpm: "pnpm run typecheck" else: "npm run typecheck"
                   else:
                     "npx tsc --noEmit"
                 else:
                   if scripts.hasKey("typecheck") and scripts["typecheck"].len > 0:
                     if usePnpm: "pnpm run typecheck" else: "npm run typecheck"
                   else:
                     PlainJsBuildCmd

  let rawTestScript = scripts.getOrDefault("test", "")
  let hasRealTestScript = rawTestScript.len > 0 and not rawTestScript.contains("no test specified")

  var testRunner = "node --test"
  var testCmd = "node --test"
  if "vitest" in deps or fileExists(pkgDir / "vitest.config.ts") or fileExists(pkgDir / "vitest.config.js"):
    testRunner = "vitest"
    testCmd = if hasRealTestScript: "npm test" else: "npx vitest run"
  elif "jest" in deps or fileExists(pkgDir / "jest.config.ts") or fileExists(pkgDir / "jest.config.js"):
    testRunner = "jest"
    testCmd = if hasRealTestScript: "npm test" else: "npx jest"
  elif hasRealTestScript and rawTestScript.contains("node --test"):
    testRunner = "node --test"
    testCmd = "node --test"
  elif hasRealTestScript:
    testRunner = "npm test"
    testCmd = "npm test"

  let sealed = if isTs:
                 @["src/**/*.contract.ts", "src/contracts/**", "tests/*.contract.test.ts", "tests/contracts/**"]
               else:
                 @["src/**/*.contract.js", "src/contracts/**", "tests/*.contract.test.js", "tests/contracts/**"]

  let caps = ContractCapabilities(
    language: lang,
    framework: framework,
    typeChecker: typeChecker,
    runtimeContractLib: runtimeLib,
    testRunner: testRunner,
    buildCommand: buildCmd,
    testCommand: testCmd,
    contractPrimitive: typeChecker & " + " & runtimeLib & " + UNIMPLEMENTED_CONTRACT",
    contractPrimitives: @["UNIMPLEMENTED_CONTRACT"],
    sealedPaths: sealed,
    ownership: initTable[string, seq[string]](),
    discoverySource: "manifest"
  )
  return (true, caps)

proc discoverSinglePackageDir(pkgDir: string): tuple[matched: bool, caps: ContractCapabilities] =
  # Ordered to keep primary language manifests ahead of npm wrapper package.json (e.g. Nim/Rust/Go/Python repos).
  let rNim = discoverNimPackage(pkgDir)
  if rNim.matched: return rNim
  let rRust = discoverRustPackage(pkgDir)
  if rRust.matched: return rRust
  let rGo = discoverGoPackage(pkgDir)
  if rGo.matched: return rGo
  let rPy = discoverPythonPackage(pkgDir)
  if rPy.matched: return rPy
  let rJsTs = discoverJsTsPackage(pkgDir)
  if rJsTs.matched: return rJsTs
  return (false, ContractCapabilities())

proc qualifySubpackageCaps(subRel: string, caps: var ContractCapabilities) =
  let cleanSub = subRel.strip(chars = {'/', '\\'}).replace('\\', '/')
  if cleanSub.len == 0:
    return
  if caps.buildCommand.len > 0:
    caps.buildCommand = "(cd " & quoteShell(cleanSub) & " && " & caps.buildCommand & ")"
  if caps.testCommand.len > 0:
    caps.testCommand = "(cd " & quoteShell(cleanSub) & " && " & caps.testCommand & ")"
  var prefixed: seq[string] = @[]
  for sp in caps.sealedPaths:
    prefixed.add(cleanSub & "/" & sp)
  caps.sealedPaths = prefixed

proc isCargoWorkspaceRoot(repoDir: string): bool =
  let cargoPath = repoDir / "Cargo.toml"
  if not fileExists(cargoPath):
    return false
  try:
    let secs = parseTomlSections(readFile(cargoPath))
    return secs.hasKey("workspace") and
           (secs["workspace"].hasKey("members") or secs["workspace"].hasKey("default-members"))
  except CatchableError:
    return false

proc hasCargoPackageSection(repoDir: string): bool =
  let cargoPath = repoDir / "Cargo.toml"
  if not fileExists(cargoPath):
    return false
  try:
    let secs = parseTomlSections(readFile(cargoPath))
    return secs.hasKey("package")
  except CatchableError:
    return false

proc isJsWorkspaceRoot(repoDir: string): bool =
  if fileExists(repoDir / "pnpm-workspace.yaml"):
    return true
  let pkgJsonPath = repoDir / "package.json"
  if not fileExists(pkgJsonPath):
    return false
  try:
    let j = parseJson(readFile(pkgJsonPath))
    if j.kind == JObject and j.hasKey("workspaces"):
      let ws = j["workspaces"]
      if ws.kind == JArray and ws.len > 0:
        return true
      if ws.kind == JObject and ws.hasKey("packages") and ws["packages"].kind == JArray and ws["packages"].len > 0:
        return true
  except CatchableError:
    discard
  return false

proc listDeclaredWorkspaceMembers(repoDir: string): seq[string] =
  ## Collects explicitly declared monorepo member directories without heuristic recursion.
  var candidates: seq[string] = @[]
  proc addMemberPattern(rawPat: string) =
    var pat = rawPat.strip().replace('\\', '/')
    while pat.startsWith("./"): pat = pat[2 .. ^1]
    while pat.endsWith("/") and pat.len > 1: pat = pat[0 .. ^2]
    if pat.len == 0 or pat.startsWith("!"): return
    if pat.endsWith("/*"):
      let baseRel = pat[0 .. ^3].strip(chars = {'/'})
      let base = if baseRel.len > 0: repoDir / baseRel else: repoDir
      if dirExists(base):
        var children: seq[string] = @[]
        for kind, p in walkDir(base):
          if kind == pcDir:
            let fn = extractFilename(p)
            if fn.startsWith(".") or fn in ["node_modules", "target"]:
              continue
            let rel = if baseRel.len > 0: baseRel & "/" & fn else: fn
            children.add(rel)
        children.sort()
        for c in children:
          if c notin candidates: candidates.add(c)
    elif dirExists(repoDir / pat):
      if pat notin candidates: candidates.add(pat)

  let pkgJsonPath = repoDir / "package.json"
  if fileExists(pkgJsonPath):
    try:
      let j = parseJson(readFile(pkgJsonPath))
      if j.kind == JObject and j.hasKey("workspaces"):
        let ws = j["workspaces"]
        if ws.kind == JArray:
          for item in ws:
            if item.kind == JString: addMemberPattern(item.getStr())
        elif ws.kind == JObject and ws.hasKey("packages") and ws["packages"].kind == JArray:
          for item in ws["packages"]:
            if item.kind == JString: addMemberPattern(item.getStr())
    except CatchableError:
      discard

  let pnpmWsPath = repoDir / "pnpm-workspace.yaml"
  if fileExists(pnpmWsPath):
    try:
      var inPackages = false
      for rawLine in readFile(pnpmWsPath).splitLines():
        let trimmed = rawLine.strip()
        if trimmed.len == 0 or trimmed.startsWith("#"):
          continue
        if trimmed == "packages:":
          inPackages = true
          continue
        if inPackages:
          if not rawLine.startsWith(" ") and not rawLine.startsWith("\t") and not trimmed.startsWith("-"):
            inPackages = false
          elif trimmed.startsWith("-"):
            let item = unescapeTomlScalar(trimmed[1 .. ^1].split("#")[0].strip())
            addMemberPattern(item)
    except CatchableError:
      discard

  let cargoPath = repoDir / "Cargo.toml"
  if fileExists(cargoPath):
    try:
      let secs = parseTomlSections(readFile(cargoPath))
      if secs.hasKey("workspace") and secs["workspace"].hasKey("members"):
        for m in tomlValAsList(secs["workspace"]["members"]):
          addMemberPattern(m)
    except CatchableError:
      discard

  let goWorkPath = repoDir / "go.work"
  if fileExists(goWorkPath):
    try:
      var inUse = false
      for rawLine in readFile(goWorkPath).splitLines():
        let line = rawLine.split("//")[0].strip()
        if line == "use (": inUse = true; continue
        if inUse:
          if line == ")": inUse = false; continue
          addMemberPattern(line)
        elif line.startsWith("use "):
          addMemberPattern(line[4 .. ^1])
    except CatchableError:
      discard

  return candidates

proc isFallbackTypeChecker(tc: string): bool =
  tc in ["", "python3 -m compileall -q .", "node --check"]

proc isGenericRuntimeLib(lib: string): bool =
  lib in ["", "TypeScript interface + runtime guard", "JSDoc + runtime guard", "typing.Protocol + inspect.signature"]

proc isFallbackTestRunner(tr: string): bool =
  tr in ["", "node --test", "python3 -m unittest discover"]

proc readRootJsScripts(repoDir: string): tuple[typecheckCmd: string, testCmd: string, usePnpm: bool] =
  result.usePnpm = fileExists(repoDir / "pnpm-lock.yaml") or fileExists(repoDir / "pnpm-workspace.yaml")
  let pkgPath = repoDir / "package.json"
  if not fileExists(pkgPath):
    return
  try:
    let j = parseJson(readFile(pkgPath))
    if j.kind == JObject and j.hasKey("scripts") and j["scripts"].kind == JObject:
      let scripts = j["scripts"]
      if scripts.hasKey("typecheck") and scripts["typecheck"].kind == JString and scripts["typecheck"].getStr().strip().len > 0:
        result.typecheckCmd = if result.usePnpm: "pnpm run typecheck" else: "npm run typecheck"
      if scripts.hasKey("test") and scripts["test"].kind == JString:
        let rawT = scripts["test"].getStr().strip()
        if rawT.len > 0 and not rawT.contains("no test specified"):
          result.testCmd = if result.usePnpm: "pnpm test" else: "npm test"
  except CatchableError:
    discard

proc aggregateWorkspaceCapabilities(
  repoDir: string,
  rootHit: tuple[matched: bool, caps: ContractCapabilities],
  memberHits: seq[tuple[rel: string, caps: ContractCapabilities]],
  cargoWs: bool,
  jsWs: bool
): ContractCapabilities =
  result = ContractCapabilities(
    ownership: initTable[string, seq[string]](),
    contractPrimitives: @["UNIMPLEMENTED_CONTRACT"],
    sealedPaths: @[],
    discoverySource: "manifest"
  )

  # Language priority: static/primary workspace languages take precedence over plain JS wrapper
  var allCaps: seq[ContractCapabilities] = @[]
  for m in memberHits:
    allCaps.add(m.caps)
  if rootHit.matched:
    allCaps.add(rootHit.caps)

  const langPriority = ["nim", "rust", "go", "python", "typescript", "javascript"]
  for lp in langPriority:
    for c in allCaps:
      if c.language == lp:
        result.language = lp
        break
    if result.language.len > 0:
      break
  if result.language.len == 0 and allCaps.len > 0:
    result.language = allCaps[0].language

  # Inspect members in deterministic order for framework, type checker, runtime lib, and test runner
  for c in allCaps:
    if result.framework.len == 0 and c.framework.len > 0:
      result.framework = c.framework
    if result.typeChecker.len == 0 or (isFallbackTypeChecker(result.typeChecker) and not isFallbackTypeChecker(c.typeChecker)):
      result.typeChecker = c.typeChecker
    if result.runtimeContractLib.len == 0 or (isGenericRuntimeLib(result.runtimeContractLib) and not isGenericRuntimeLib(c.runtimeContractLib)):
      result.runtimeContractLib = c.runtimeContractLib
    if result.testRunner.len == 0 or (isFallbackTestRunner(result.testRunner) and not isFallbackTestRunner(c.testRunner)):
      result.testRunner = c.testRunner

  # Sealed paths: include root package sealed paths if root is a hybrid Cargo [package]+[workspace] or non-JS root, plus prefixed member paths
  if cargoWs and hasCargoPackageSection(repoDir) and rootHit.matched:
    for sp in rootHit.caps.sealedPaths:
      if sp notin result.sealedPaths:
        result.sealedPaths.add(sp)
  for m in memberHits:
    let cleanSub = m.rel.strip(chars = {'/', '\\'}).replace('\\', '/')
    for sp in m.caps.sealedPaths:
      let qualified = cleanSub & "/" & sp
      if qualified notin result.sealedPaths:
        result.sealedPaths.add(qualified)

  # Build & test commands tailored to workspace runner semantics
  if cargoWs and result.language == "rust":
    result.buildCommand = "cargo check --tests"
    result.testCommand = "cargo test"
    result.contractPrimitive = "Rust trait + cargo check --tests + UNIMPLEMENTED_CONTRACT"
  else:
    var buildParts: seq[string] = @[]
    var testParts: seq[string] = @[]
    for m in memberHits:
      var qCaps = m.caps
      qualifySubpackageCaps(m.rel, qCaps)
      if qCaps.buildCommand.len > 0 and qCaps.buildCommand notin buildParts:
        buildParts.add(qCaps.buildCommand)
      if qCaps.testCommand.len > 0 and qCaps.testCommand notin testParts:
        testParts.add(qCaps.testCommand)

    if jsWs:
      let rootScripts = readRootJsScripts(repoDir)
      result.buildCommand = if rootScripts.typecheckCmd.len > 0: rootScripts.typecheckCmd else: buildParts.join(" && ")
      result.testCommand = if rootScripts.testCmd.len > 0: rootScripts.testCmd else: testParts.join(" && ")
    else:
      result.buildCommand = buildParts.join(" && ")
      result.testCommand = testParts.join(" && ")

    if result.language == "go":
      result.contractPrimitive = "Go interface + go test -run=^$ ./... + UNIMPLEMENTED_CONTRACT"
    else:
      result.contractPrimitive = result.typeChecker & " + " & result.runtimeContractLib & " + UNIMPLEMENTED_CONTRACT"

proc discoverFromLayer2(repoDir: string): tuple[matched: bool, caps: ContractCapabilities] =
  let declaredMembers = listDeclaredWorkspaceMembers(repoDir)
  let cargoWs = isCargoWorkspaceRoot(repoDir)
  let jsWs = isJsWorkspaceRoot(repoDir)
  let goWs = fileExists(repoDir / "go.work")

  if (cargoWs or jsWs or goWs) and declaredMembers.len > 0:
    var memberHits: seq[tuple[rel: string, caps: ContractCapabilities]] = @[]
    for subRel in declaredMembers:
      let subDir = repoDir / subRel
      if not dirExists(subDir):
        continue
      let subHit = discoverSinglePackageDir(subDir)
      if subHit.matched:
        memberHits.add((subRel, subHit.caps))
    if memberHits.len > 0:
      let rootHit = discoverSinglePackageDir(repoDir)
      return (true, aggregateWorkspaceCapabilities(repoDir, rootHit, memberHits, cargoWs, jsWs))

  let rootHit = discoverSinglePackageDir(repoDir)
  if rootHit.matched:
    return rootHit

  var directChildren: seq[string] = @[]
  for kind, p in walkDir(repoDir):
    if kind == pcDir:
      let name = extractFilename(p)
      if name.startsWith(".") or name in ["node_modules", "target", "deps", "nimbledeps", "vendor", "workspaces", "dist", "build"]:
        continue
      if name notin declaredMembers:
        directChildren.add(name)
  directChildren.sort()

  var subCandidates = declaredMembers
  for dc in directChildren:
    subCandidates.add(dc)

  for subRel in subCandidates:
    let subDir = repoDir / subRel
    if not dirExists(subDir): continue
    var subHit = discoverSinglePackageDir(subDir)
    if subHit.matched:
      qualifySubpackageCaps(subRel, subHit.caps)
      return subHit

  return (false, ContractCapabilities())

# --- Layer 3: CI Workflow & Build Script Extraction ---

proc splitShellTokens(cmd: string): seq[string] =
  var cur = ""
  var qChar = '\0'
  var escaped = false
  var hadToken = false
  for c in cmd:
    if escaped:
      cur.add(c)
      escaped = false
      hadToken = true
      continue
    if qChar != '\'' and c == '\\':
      escaped = true
      hadToken = true
      continue
    if qChar == '\0':
      if c == '"' or c == '\'':
        qChar = c
        hadToken = true
      elif c in {' ', '\t'}:
        if hadToken or cur.len > 0:
          result.add(cur)
          cur = ""
          hadToken = false
      else:
        cur.add(c)
        hadToken = true
    else:
      if c == qChar:
        qChar = '\0'
      else:
        cur.add(c)
  if hadToken or cur.len > 0:
    result.add(cur)

proc splitShellSubcommands(script: string): seq[string] =
  ## Splits multi-line or chained shell scripts on newline, &&, ||, ;, | outside quotes.
  var cur = ""
  var qChar = '\0'
  var escaped = false
  var i = 0
  while i < script.len:
    let c = script[i]
    if escaped:
      cur.add(c)
      escaped = false
      inc i
      continue
    if qChar != '\'' and c == '\\':
      if i + 1 < script.len and script[i + 1] == '\n':
        # Line continuation
        i += 2
        cur.add(' ')
        continue
      cur.add(c)
      escaped = true
      inc i
      continue
    if qChar == '\0':
      if c == '"' or c == '\'':
        qChar = c
        cur.add(c)
      elif c == '#':
        while i < script.len and script[i] != '\n':
          inc i
        continue
      elif c in {'\n', ';', '|'}:
        if i + 1 < script.len and c == '|' and script[i + 1] == '|':
          inc i
        let s = cur.strip()
        if s.len > 0: result.add(s)
        cur = ""
      elif c == '&' and i + 1 < script.len and script[i + 1] == '&':
        inc i
        let s = cur.strip()
        if s.len > 0: result.add(s)
        cur = ""
      else:
        cur.add(c)
    else:
      if c == qChar:
        qChar = '\0'
      cur.add(c)
    inc i
  let tail = cur.strip()
  if tail.len > 0:
    result.add(tail)

proc normalizeCiCommandCandidate(rawSubcmd: string): tuple[matched: bool, cleanCmd: string, toolName: string, language: string] =
  var s = rawSubcmd.strip()
  while s.startsWith("(") or s.startsWith("@") or s.startsWith("-"):
    if s.startsWith("("):
      s = s[1 .. ^1].strip()
    elif s.startsWith("@") or (s.startsWith("-") and s.len > 1 and s[1] != '-'):
      s = s[1 .. ^1].strip()
    else:
      break
  while s.endsWith(")"):
    s = s[0 .. ^2].strip()
  if s.len == 0:
    return (false, "", "", "")

  let rawTokens = splitShellTokens(s)
  var tokens: seq[string] = @[]
  var skipNext = false
  for tok in rawTokens:
    if skipNext:
      skipNext = false
      continue
    if tok in [">", ">>", "2>", "2>>", "<", "1>", "&>"]:
      skipNext = true
      continue
    if tok.startsWith("2>&") or tok.startsWith("1>&") or tok.startsWith(">") or tok.startsWith("2>") or tok.startsWith("&>"):
      continue
    tokens.add(tok)

  if tokens.len == 0:
    return (false, "", "", "")

  var idx = 0
  # Skip leading env / var=val assignments
  while idx < tokens.len:
    if tokens[idx] == "env":
      inc idx
    elif '=' in tokens[idx] and not tokens[idx].startsWith("-"):
      inc idx
    else:
      break

  if idx >= tokens.len:
    return (false, "", "", "")

  var prefixTokens: seq[string] = @[]
  if idx + 1 < tokens.len and tokens[idx] in ["uv", "poetry"] and tokens[idx + 1] == "run":
    prefixTokens = @[tokens[idx], "run"]
    idx += 2
  elif idx + 1 < tokens.len and tokens[idx] == "pnpm" and tokens[idx + 1] == "exec":
    prefixTokens = @["pnpm", "exec"]
    idx += 2
  elif tokens[idx] in ["npx", "bunx"]:
    prefixTokens = @[tokens[idx]]
    inc idx

  if idx >= tokens.len:
    return (false, "", "", "")

  let exe = extractFilename(tokens[idx]).toLowerAscii()
  let args = if idx + 1 < tokens.len: tokens[idx + 1 .. ^1] else: @[]
  let cmdClean = (prefixTokens & tokens[idx .. ^1]).join(" ")

  if exe == "mypy":
    return (true, cmdClean, "mypy", "python")
  if exe == "pyright":
    return (true, cmdClean, "pyright", "python")
  if exe == "tsc":
    var hasNoEmit = false
    for a in args:
      if a.toLowerAscii() == "--noemit":
        hasNoEmit = true
        break
    if hasNoEmit:
      return (true, cmdClean, "tsc --noEmit", "typescript")
  if exe == "cargo" and args.len >= 1 and args[0] == "check":
    return (true, cmdClean, "cargo check --tests", "rust")
  if exe == "nim" and args.len >= 1 and args[0] == "check":
    return (true, cmdClean, "nim check", "nim")
  if exe == "nimble" and args.len >= 1 and args[0] == "check":
    return (true, cmdClean, "nimble check", "nim")
  if exe == "go" and args.len >= 1:
    if args[0] == "vet":
      return (true, cmdClean, "go vet", "go")
    if args[0] == "test" and ("-run=^$" in args or ("-run" in args and "^$" in args)):
      return (true, cmdClean, "go test -run=^$ ./...", "go")

  return (false, "", "", "")

proc extractYamlRunCommands(content: string, isGitlab: bool): seq[string] =
  var lines = content.splitLines()
  var i = 0
  while i < lines.len:
    let raw = lines[i]
    let stripped = raw.strip()
    if stripped.len == 0 or stripped.startsWith("#"):
      inc i
      continue
    let indent = raw.len - raw.strip(leading = true, trailing = false).len

    if not isGitlab:
      # Match "run:" or "- run:"
      var afterRun = ""
      var matchedRun = false
      if stripped.startsWith("run:"):
        afterRun = stripped[4 .. ^1].strip()
        matchedRun = true
      elif stripped.startsWith("- run:"):
        afterRun = stripped[6 .. ^1].strip()
        matchedRun = true

      if matchedRun:
        if afterRun in ["|", "|-", "|+", ">", ">-", ">+"]:
          inc i
          var blockLines: seq[string] = @[]
          while i < lines.len:
            let cur = lines[i]
            let curTrim = cur.strip()
            if curTrim.len == 0:
              blockLines.add("")
              inc i
              continue
            let curIndent = cur.len - cur.strip(leading = true, trailing = false).len
            if curIndent <= indent:
              break
            blockLines.add(curTrim)
            inc i
          for sub in splitShellSubcommands(blockLines.join("\n")):
            result.add(sub)
          continue
        else:
          for sub in splitShellSubcommands(unescapeTomlScalar(afterRun)):
            result.add(sub)
    else:
      if stripped in ["script:", "before_script:"]:
        inc i
        while i < lines.len:
          let cur = lines[i]
          let curTrim = cur.strip()
          if curTrim.len == 0 or curTrim.startsWith("#"):
            inc i
            continue
          let curIndent = cur.len - cur.strip(leading = true, trailing = false).len
          if curIndent < indent or (curIndent == indent and not curTrim.startsWith("- ")):
            break
          if curTrim.startsWith("- "):
            let itemVal = curTrim[2 .. ^1].strip()
            if itemVal in ["|", "|-", "|+", ">", ">-", ">+"]:
              let itemIndent = curIndent
              inc i
              var blockLines: seq[string] = @[]
              while i < lines.len:
                let bLine = lines[i]
                let bTrim = bLine.strip()
                if bTrim.len == 0:
                  blockLines.add("")
                  inc i
                  continue
                let bIndent = bLine.len - bLine.strip(leading = true, trailing = false).len
                if bIndent <= itemIndent:
                  break
                blockLines.add(bTrim)
                inc i
              for sub in splitShellSubcommands(blockLines.join("\n")):
                result.add(sub)
              continue
            else:
              for sub in splitShellSubcommands(unescapeTomlScalar(itemVal)):
                result.add(sub)
          inc i
        continue
    inc i

proc extractRecipeCommands(content: string): seq[string] =
  var inRecipe = false
  var buf = ""
  for rawLine in content.splitLines():
    if rawLine.len == 0:
      if buf.len > 0:
        for sub in splitShellSubcommands(buf): result.add(sub)
        buf = ""
      inRecipe = false
      continue
    if rawLine[0] in {' ', '\t'}:
      if inRecipe:
        let t = rawLine.strip()
        if t.endsWith("\\"):
          buf.add(t[0 .. ^2] & " ")
        else:
          buf.add(t)
          for sub in splitShellSubcommands(buf): result.add(sub)
          buf = ""
    else:
      if buf.len > 0:
        for sub in splitShellSubcommands(buf): result.add(sub)
        buf = ""
      let stripped = rawLine.strip()
      if not stripped.startsWith("#") and ':' in stripped:
        inRecipe = true
      else:
        inRecipe = false
  if buf.len > 0:
    for sub in splitShellSubcommands(buf): result.add(sub)

proc discoverFromLayer3(repoDir: string): tuple[matched: bool, cleanCmd: string, toolName: string, language: string] =
  var ciScripts: seq[tuple[content: string, kind: string]] = @[]

  let wfDir = repoDir / ".github" / "workflows"
  if dirExists(wfDir):
    var wfFiles: seq[string] = @[]
    for kind, p in walkDir(wfDir):
      if kind in {pcFile, pcLinkToFile} and (p.endsWith(".yml") or p.endsWith(".yaml")):
        wfFiles.add(p)
    wfFiles.sort()
    for wf in wfFiles:
      try: ciScripts.add((readFile(wf), "gha"))
      except CatchableError: discard

  let gitlabPath = repoDir / ".gitlab-ci.yml"
  if fileExists(gitlabPath):
    try: ciScripts.add((readFile(gitlabPath), "gitlab"))
    except CatchableError: discard

  for recipeFile in ["Makefile", "justfile"]:
    let rp = repoDir / recipeFile
    if fileExists(rp):
      try: ciScripts.add((readFile(rp), "recipe"))
      except CatchableError: discard

  for item in ciScripts:
    let subcmds = case item.kind
      of "gha": extractYamlRunCommands(item.content, isGitlab = false)
      of "gitlab": extractYamlRunCommands(item.content, isGitlab = true)
      else: extractRecipeCommands(item.content)
    for sc in subcmds:
      let hit = normalizeCiCommandCandidate(sc)
      if hit.matched:
        return hit

  return (false, "", "", "")

# --- Layer 4: Local Toolchain Verification via os.findExe ---

proc collectReferencedExecutables(caps: ContractCapabilities): seq[string] =
  proc addExecFromCmd(cmd: string, dest: var seq[string]) =
    for part in splitShellSubcommands(cmd):
      var s = part.strip()
      while s.startsWith("("): s = s[1 .. ^1].strip()
      while s.endsWith(")"): s = s[0 .. ^2].strip()
      let toks = splitShellTokens(s)
      var idx = 0
      while idx < toks.len and (toks[idx] == "env" or ('=' in toks[idx] and not toks[idx].startsWith("-"))):
        inc idx
      if idx >= toks.len: continue
      let exe = extractFilename(toks[idx])
      if exe.len > 0 and exe notin ["cd", "sh", "bash", "zsh", "cmd"] and exe notin dest:
        dest.add(exe)
      if exe in ["uv", "poetry"] and idx + 2 < toks.len and toks[idx + 1] == "run":
        let inner = extractFilename(toks[idx + 2])
        if inner.len > 0 and inner notin dest:
          dest.add(inner)
      elif exe in ["npx", "bunx"] and idx + 1 < toks.len:
        let inner = extractFilename(toks[idx + 1])
        if inner.len > 0 and inner notin dest:
          dest.add(inner)
      elif exe == "pnpm" and idx + 2 < toks.len and toks[idx + 1] == "exec":
        let inner = extractFilename(toks[idx + 2])
        if inner.len > 0 and inner notin dest:
          dest.add(inner)

  addExecFromCmd(caps.typeChecker, result)
  addExecFromCmd(caps.buildCommand, result)
  addExecFromCmd(caps.testCommand, result)
  for coordTool in ["vine", "rhizo"]:
    if coordTool notin result:
      result.add(coordTool)

proc isLocalProjectToolAvailable(repoDir, toolName: string): bool =
  when defined(windows):
    let venvBin = repoDir / ".venv" / "Scripts" / (toolName & ".exe")
    let nmBin = repoDir / "node_modules" / ".bin" / (toolName & ".cmd")
  else:
    let venvBin = repoDir / ".venv" / "bin" / toolName
    let nmBin = repoDir / "node_modules" / ".bin" / toolName
  return fileExists(venvBin) or fileExists(nmBin)

proc resolveVineExe*(): string =
  ## Resolves the host `vine` binary from PATH, preferring native/global installs
  ## over local `node_modules/.bin/vine` npm shims that may wrap older releases
  ## when Garden or its tests run inside `npm test`.
  let exts = when defined(windows): @[".exe", ".cmd", ".bat"] else: @[""]
  let rawPath = getEnv("PATH", "")
  for dir in rawPath.split(PathSep):
    let cleanDir = dir.strip()
    if cleanDir.len == 0:
      continue
    let normDir = cleanDir.replace('\\', '/')
    if normDir.endsWith("/node_modules/.bin") or normDir.contains("/node_modules/"):
      continue
    for ext in exts:
      let cand = cleanDir / ("vine" & ext)
      if fileExists(cand):
        when defined(posix):
          try:
            if fpUserExec in getFilePermissions(cand) or fpGroupExec in getFilePermissions(cand) or fpOthersExec in getFilePermissions(cand):
              return cand
          except CatchableError:
            discard
        else:
          return cand
  return findExe("vine")

proc verifyLocalToolchain(repoDir: string, caps: var ContractCapabilities) =
  let referenced = collectReferencedExecutables(caps)
  for tool in referenced:
    let found = if tool == "vine": resolveVineExe().len > 0 else: findExe(tool).len > 0
    if found or isLocalProjectToolAvailable(repoDir, tool):
      if tool notin caps.availableTools:
        caps.availableTools.add(tool)
    else:
      let msg = if tool in ["vine", "rhizo"]:
                  "Expected coordination tool '" & tool & "' not found on PATH; install @axiomantic/" & tool & "."
                else:
                  "Expected toolchain executable '" & tool & "' not found on PATH (referenced by Trellis discovery); install it or override [contracts].build_command / [verification].test_command in vine.toml."
      if msg notin caps.warnings:
        caps.warnings.add(msg)

# --- Unified 4-Layer Discovery Entrypoint ---

proc discoverContractCapabilities*(repoDir: string, ignoreLayer1Overrides: bool = false): ContractCapabilities =
  let targetDir = if repoDir.strip().len > 0: canonicalizePath(repoDir.strip()) else: findProjectRoot()
  result = ContractCapabilities(
    ownership: initTable[string, seq[string]](),
    contractPrimitives: @[],
    sealedPaths: @[],
    availableTools: @[],
    warnings: @[]
  )

  if not dirExists(targetDir):
    result.discoverySource = "none"
    result.warnings.add("Target directory does not exist: " & targetDir)
    return result

  # Layer 1: vine.toml / .vine.toml highest-precedence overrides (skip stale build/contract overrides on --force init while preserving ownership)
  var l1 = (present: false, hasBuildCommand: false)
  if ignoreLayer1Overrides:
    var tmpL1 = ContractCapabilities(ownership: initTable[string, seq[string]]())
    discard parseLayer1VineToml(targetDir, tmpL1)
    result.ownership = tmpL1.ownership
    result.sharedPaths = tmpL1.sharedPaths
  else:
    l1 = parseLayer1VineToml(targetDir, result)

  # Layer 2: Polyglot manifest & dependency parsing
  let l2 = discoverFromLayer2(targetDir)
  if l2.matched:
    if result.language.len == 0: result.language = l2.caps.language
    if result.framework.len == 0: result.framework = l2.caps.framework
    if result.typeChecker.len == 0: result.typeChecker = l2.caps.typeChecker
    if result.runtimeContractLib.len == 0: result.runtimeContractLib = l2.caps.runtimeContractLib
    if result.testRunner.len == 0: result.testRunner = l2.caps.testRunner
    if result.buildCommand.len == 0: result.buildCommand = l2.caps.buildCommand
    if result.testCommand.len == 0: result.testCommand = l2.caps.testCommand
    if result.contractPrimitive.len == 0: result.contractPrimitive = l2.caps.contractPrimitive
    if result.contractPrimitives.len == 0: result.contractPrimitives = l2.caps.contractPrimitives
    if result.sealedPaths.len == 0: result.sealedPaths = l2.caps.sealedPaths
    if result.discoverySource.len == 0: result.discoverySource = l2.caps.discoverySource

  # Layer 3: CI workflow & build script extraction (when Layer 1 did not specify build_command)
  if not l1.hasBuildCommand:
    let l3 = discoverFromLayer3(targetDir)
    if l3.matched:
      let wasFallbackOrSameLang =
        result.buildCommand.len == 0 or
        result.typeChecker in ["python3 -m compileall -q .", "node --check"] or
        (result.language.len > 0 and result.language == l3.language)
      if wasFallbackOrSameLang:
        result.buildCommand = l3.cleanCmd
        if result.typeChecker.len == 0 or result.typeChecker in ["python3 -m compileall -q .", "node --check"]:
          result.typeChecker = l3.toolName
        if result.language.len == 0:
          result.language = l3.language
        if result.discoverySource.len == 0:
          result.discoverySource = "ci"
        if result.contractPrimitive.len == 0 or (l2.matched and result.contractPrimitive == l2.caps.contractPrimitive):
          let rt = if result.runtimeContractLib.len > 0: result.runtimeContractLib else: "interface contract"
          result.contractPrimitive = result.typeChecker & " + " & rt & " + UNIMPLEMENTED_CONTRACT"

  if result.contractPrimitives.len == 0:
    result.contractPrimitives = @["UNIMPLEMENTED_CONTRACT"]
  if result.contractPrimitive.len == 0 and result.contractPrimitives.len > 0:
    result.contractPrimitive = result.contractPrimitives.join(" + ")
  if result.discoverySource.len == 0:
    result.discoverySource = "none"

  # Layer 4: Local toolchain verification via os.findExe
  verifyLocalToolchain(targetDir, result)

# --- vine.toml Scaffolding & In-Place Merge ---

proc formatTomlString(s: string): string =
  result = "\""
  for c in s:
    case c
    of '\\': result.add("\\\\")
    of '"': result.add("\\\"")
    of '\n': result.add("\\n")
    of '\r': result.add("\\r")
    of '\t': result.add("\\t")
    else: result.add(c)
  result.add("\"")

proc formatTomlStringArray(items: seq[string], multiline: bool = false): string =
  if items.len == 0:
    return "[]"
  if not multiline:
    var parts: seq[string] = @[]
    for item in items:
      parts.add(formatTomlString(item))
    return "[" & parts.join(", ") & "]"
  var buf = "[\n"
  for item in items:
    buf &= "  " & formatTomlString(item) & ",\n"
  buf &= "]"
  return buf

proc renderFreshVineToml(caps: ContractCapabilities): string =
  var lines: seq[string] = @[
    "# vine.toml — Vine Three-Key Gate & Trellis Contract Configuration",
    "",
    "primary_branch = \"main\"",
    "",
    "[verification]"
  ]
  if caps.testCommand.len > 0:
    lines.add("test_command = " & formatTomlString(caps.testCommand))
  lines.add("")
  lines.add("[contracts]")
  if caps.buildCommand.len > 0:
    lines.add("build_command = " & formatTomlString(caps.buildCommand))
  if caps.contractPrimitive.len > 0:
    lines.add("contract_primitive = " & formatTomlString(caps.contractPrimitive))
  let prims = if caps.contractPrimitives.len > 0: caps.contractPrimitives else: @["UNIMPLEMENTED_CONTRACT"]
  lines.add("contract_primitives = " & formatTomlStringArray(prims, multiline = false))
  if caps.sealedPaths.len > 0:
    lines.add("sealed_paths = " & formatTomlStringArray(caps.sealedPaths, multiline = true))

  if caps.ownership.len > 0 or caps.sharedPaths.len > 0:
    lines.add("")
    lines.add("[ownership]")
    if caps.sharedPaths.len > 0:
      lines.add("shared_paths = " & formatTomlStringArray(caps.sharedPaths, multiline = true))
    var keys: seq[string] = @[]
    for k in caps.ownership.keys: keys.add(k)
    keys.sort()
    for k in keys:
      lines.add(k & " = " & formatTomlStringArray(caps.ownership[k], multiline = true))

  return lines.join("\n") & "\n"

proc mergeExistingVineToml(existingContent: string, caps: ContractCapabilities): tuple[updated: string, addedFields: seq[string]] =
  let parsed = parseTomlSections(existingContent)
  var addedFields: seq[string] = @[]

  var verAdditions: seq[string] = @[]
  let hasRootTest = parsed.hasKey("") and (parsed[""].hasKey("test_command") or parsed[""].hasKey("testcommand"))
  let hasSecTest = parsed.hasKey("verification") and (parsed["verification"].hasKey("test_command") or parsed["verification"].hasKey("testcommand"))
  if caps.testCommand.len > 0 and not hasRootTest and not hasSecTest:
    verAdditions.add("test_command = " & formatTomlString(caps.testCommand))
    addedFields.add("verification.test_command")

  var contractAdditions: seq[string] = @[]
  let cSec = if parsed.hasKey("contracts"): parsed["contracts"] else: initTable[string, TomlVal]()
  let hasBuild = cSec.hasKey("build_command") or cSec.hasKey("buildcommand") or
                 (parsed.hasKey("") and (parsed[""].hasKey("build_command") or parsed[""].hasKey("buildcommand")))
  let hasPrim = cSec.hasKey("contract_primitive") or cSec.hasKey("contractprimitive")
  let hasPrims = cSec.hasKey("contract_primitives") or cSec.hasKey("contractprimitives") or cSec.hasKey("primitives") or cSec.hasKey("markers")
  let hasSealed = cSec.hasKey("sealed_paths") or cSec.hasKey("sealedpaths") or cSec.hasKey("sealed")

  if caps.buildCommand.len > 0 and not hasBuild:
    contractAdditions.add("build_command = " & formatTomlString(caps.buildCommand))
    addedFields.add("contracts.build_command")
  if caps.contractPrimitive.len > 0 and not hasPrim:
    contractAdditions.add("contract_primitive = " & formatTomlString(caps.contractPrimitive))
    addedFields.add("contracts.contract_primitive")
  let prims = if caps.contractPrimitives.len > 0: caps.contractPrimitives else: @["UNIMPLEMENTED_CONTRACT"]
  if not hasPrims:
    contractAdditions.add("contract_primitives = " & formatTomlStringArray(prims, multiline = false))
    addedFields.add("contracts.contract_primitives")
  if caps.sealedPaths.len > 0 and not hasSealed:
    contractAdditions.add("sealed_paths = " & formatTomlStringArray(caps.sealedPaths, multiline = true))
    addedFields.add("contracts.sealed_paths")

  if verAdditions.len == 0 and contractAdditions.len == 0:
    return (existingContent, @[])

  # Insert additions cleanly inside existing [verification] / [contracts] sections or append missing sections
  var lines = existingContent.splitLines()
  var outLines: seq[string] = @[]
  var curSec = ""
  var insertedVer = false
  var insertedContracts = false

  proc flushPendingForSection(sec: string, dest: var seq[string]) =
    if sec == "verification" and verAdditions.len > 0 and not insertedVer:
      for a in verAdditions: dest.add(a)
      insertedVer = true
    elif sec == "contracts" and contractAdditions.len > 0 and not insertedContracts:
      for a in contractAdditions: dest.add(a)
      insertedContracts = true

  for line in lines:
    let clean = stripInlineTomlComment(line)
    if clean.startsWith("[") and clean.endsWith("]") and not clean.startsWith("[["):
      if curSec in ["verification", "contracts"]:
        # Insert before trailing blank lines preceding the next section header
        var trailingBlanks: seq[string] = @[]
        while outLines.len > 0 and outLines[^1].strip().len == 0:
          trailingBlanks.add(outLines.pop())
        flushPendingForSection(curSec, outLines)
        for _ in 0 ..< trailingBlanks.len:
          outLines.add("")
      curSec = clean[1 .. ^2].strip().toLowerAscii()
    elif clean.startsWith("[[") and clean.endsWith("]]"):
      if curSec in ["verification", "contracts"]:
        flushPendingForSection(curSec, outLines)
      curSec = clean[2 .. ^3].strip().toLowerAscii()
    outLines.add(line)

  if curSec in ["verification", "contracts"]:
    while outLines.len > 0 and outLines[^1].strip().len == 0:
      discard outLines.pop()
    flushPendingForSection(curSec, outLines)

  while outLines.len > 0 and outLines[^1].strip().len == 0:
    discard outLines.pop()

  if verAdditions.len > 0 and not insertedVer:
    if outLines.len > 0: outLines.add("")
    outLines.add("[verification]")
    for a in verAdditions: outLines.add(a)

  if contractAdditions.len > 0 and not insertedContracts:
    if outLines.len > 0: outLines.add("")
    outLines.add("[contracts]")
    for a in contractAdditions: outLines.add(a)

  return (outLines.join("\n") & "\n", addedFields)

proc initTrellisVineConfig*(repoDir: string, caps: ContractCapabilities, force: bool = false): tuple[ok: bool, path: string, message: string] =
  let targetDir = if repoDir.strip().len > 0: canonicalizePath(repoDir.strip()) else: findProjectRoot()
  try:
    createDir(targetDir)
  except CatchableError as e:
    return (false, targetDir / "vine.toml", "Failed to create directory " & targetDir & ": " & e.msg)

  let existingPath = findVineTomlPath(targetDir)
  let targetPath = if existingPath.len > 0: existingPath else: targetDir / "vine.toml"

  try:
    if existingPath.len > 0 and not force:
      let existingContent = readFile(existingPath)
      let (merged, added) = mergeExistingVineToml(existingContent, caps)
      if added.len == 0:
        return (true, targetPath, "Verified existing " & extractFilename(targetPath) & " (all Trellis fields present; existing config preserved).")
      writeFile(targetPath, merged)
      return (true, targetPath, "Updated " & extractFilename(targetPath) & " in-place (populated: " & added.join(", ") & ").")
    else:
      let content = renderFreshVineToml(caps)
      writeFile(targetPath, content)
      let verb = if existingPath.len > 0: "Overwrote" else: "Created"
      return (true, targetPath, verb & " " & targetPath & " with discovered Trellis contract defaults.")
  except CatchableError as e:
    return (false, targetPath, "Failed to write " & targetPath & ": " & e.msg)

# --- Shared Prompt / Brief Rendering Helper ---

proc formatTrellisGuidanceSection*(caps: ContractCapabilities, scopeRole: string = "implementer", epicHint: string = "epic/<slug>"): string =
  let langStr = if caps.language.len > 0: caps.language else: "auto-discover via garden trellis discover"
  let primStr = if caps.contractPrimitive.len > 0: caps.contractPrimitive else: "UNIMPLEMENTED_CONTRACT"
  let buildStr = if caps.buildCommand.len > 0: caps.buildCommand else: "garden trellis check"
  let testStr = if caps.testCommand.len > 0: caps.testCommand else: "vine gate"
  let sealedStr = if caps.sealedPaths.len > 0: caps.sealedPaths.join(", ") else: "configure via garden trellis init"

  result = "### Contract-First Trellis Protocol (Default — Active)\n"
  result &= "- **Target Epic Integration Branch**: `" & epicHint & "`\n"
  result &= "- **Language / Toolchain**: `" & langStr & "`"
  if caps.framework.len > 0:
    result &= " (framework: `" & caps.framework & "`)"
  result &= "\n"
  result &= "- **Contract Primitive**: `" & primStr & "`\n"
  result &= "- **Build / Type-Check Command**: `" & buildStr & "`\n"
  result &= "- **Test Command**: `" & testStr & "`\n"
  result &= "- **Sealed Contract Paths**: `" & sealedStr & "`\n"
  if caps.sharedPaths.len > 0:
    result &= "- **Shared Paths**: `" & caps.sharedPaths.join(", ") & "`\n"

  case scopeRole
  of "architect", "investigation":
    result &= "- **Stage 1.5 & Stage 3.5 Contract Design Discipline**:\n"
    result &= "  1. Run `garden trellis discover --json` to ground Stage 1.5 capability discovery.\n"
    result &= "  2. In Stage 3.5, design idiomatic public contracts, `UNIMPLEMENTED_CONTRACT` stubs, red contract tests, `--skeleton --seal \"" & sealedStr & "\"` targets, and disjoint `--own \"<owned_paths>\"` write-set partitions in `vine.toml` (`garden trellis init`) targeting `" & epicHint & "`.\n"
  of "auditor", "audit":
    result &= "- **Key 3 Trellis Contract Verification Discipline**:\n"
    result &= "  1. For Stage 1.5 & Stage 3.5 skeleton strands (`--skeleton --seal \"" & sealedStr & "\"`), confirm Two-Phase Red-Before-Green (`" & buildStr & "` exits 0 and contract tests fail explicitly on `UNIMPLEMENTED_CONTRACT` with zero vacuous `[OK]`/`PASSED`/`SKIPPED` cases) and disjoint `--own \"<owned_paths>\"` paths (`garden trellis status --json`).\n"
    result &= "  2. For child strands off `" & epicHint & "`, verify Contract Immutability (zero unauthorized edits to sealed paths) and zero sibling ownership overlap.\n"
  of "verification":
    result &= "- **Trellis Verification Discipline**:\n"
    result &= "  1. Verify Stage 1.5 & Stage 3.5 type-checking (`" & buildStr & "`), contract test execution (`" & testStr & "`), `--skeleton --seal` Two-Phase Red-Before-Green diagnostics, and disjoint `--own` ownership checks via `garden trellis check --json`.\n"
  else:
    result &= "- **Stage 1.5 / Stage 3.5 & Disjoint Ownership Discipline**:\n"
    result &= "  1. Stage 1.5: Inspect contract defaults with `garden trellis discover --json` (and `garden trellis init` if `vine.toml` lacks `[contracts]`).\n"
    result &= "  2. Stage 3.5 Skeleton Strands: Branch off `--parent " & epicHint & "`, commit typed contracts + `UNIMPLEMENTED_CONTRACT` stubs + red contract tests, and verify with `vine submit --skeleton --seal \"" & sealedStr & "\"` (or `garden trellis check --skeleton`).\n"
    result &= "  3. Child Strands: Branch off `--parent " & epicHint & "` with disjoint `--own \"<owned_paths>\"` globs, verify via `garden trellis check --json` / `vine gate`, and NEVER mutate sealed contract paths without a ratified `[DESIGN ADDENDUM]`.\n"

# --- CLI Execution: garden trellis <discover|init|check|status> ---

proc printTrellisHelp*() =
  echo "Usage: garden trellis <discover|init|check|status> [options...]"
  echo ""
  echo "Subcommands:"
  echo "  discover [--dir <path>] [--json]"
  echo "      Discover polyglot contract capabilities across vine.toml, manifests, CI, and PATH"
  echo "  init [--dir <path>] [--force] [--json]"
  echo "      Populate or merge Trellis [verification] & [contracts] into vine.toml"
  echo "  check [--dir <path>] [--task <id>] [--base <ref>] [--seal <globs>] [--own <globs>] [--shared <globs>] [--skeleton] [--json]"
  echo "      Run vine gate (--skeleton / --seal / --own / --shared) + strict vine collisions check"
  echo "  status [--dir <path>] [--json]"
  echo "      Show Trellis capabilities, vine.toml sealed/ownership summary, and active vine strands"

proc resolveRepoRootForCollisions(targetDir: string): string =
  let (cdOut, cdCode) = execCmdEx("git -C " & quoteShell(targetDir) & " rev-parse --git-common-dir")
  if cdCode == 0 and cdOut.strip().len > 0:
    let rawCommon = cdOut.strip()
    let absCommon = if isAbsolute(rawCommon): rawCommon.normalizedPath else: (targetDir / rawCommon).normalizedPath
    if extractFilename(absCommon) == ".git":
      let pDir = absCommon.parentDir()
      if dirExists(pDir):
        return canonicalizePath(pDir)
  return targetDir

proc appendCsvList(dest: var seq[string], raw: string) =
  for part in raw.split(','):
    let clean = part.strip()
    if clean.len > 0 and clean notin dest:
      dest.add(clean)

proc trellisUnknownOpt(sub, opt, validOpts, usage: string): int =
  stderr.writeLine("Error: Unknown option " & opt & " for garden trellis" & (if sub.len > 0: " " & sub else: ""))
  if validOpts.len > 0:
    stderr.writeLine("Valid options: " & validOpts)
  if usage.len > 0:
    stderr.writeLine("Usage: " & usage)
  return 2

proc doTrellisDiscover(dirArg: string, jsonOutput: bool): int =
  let targetDir = if dirArg.len > 0: canonicalizePath(dirArg) else: findProjectRoot()
  let caps = discoverContractCapabilities(targetDir)
  if jsonOutput:
    var obj = caps.toJson()
    obj["status"] = %"ok"
    obj["dir"] = %targetDir
    echo pretty(obj)
  else:
    echo "=========================================================="
    echo "  Garden Trellis Capability Discovery"
    echo "=========================================================="
    echo "Directory        : " & targetDir
    echo "Discovery Source : " & caps.discoverySource
    echo "Language         : " & (if caps.language.len > 0: caps.language else: "(unknown)")
    if caps.framework.len > 0:
      echo "Framework        : " & caps.framework
    echo "Type Checker     : " & (if caps.typeChecker.len > 0: caps.typeChecker else: "(none)")
    echo "Runtime Contract : " & (if caps.runtimeContractLib.len > 0: caps.runtimeContractLib else: "(none)")
    echo "Test Runner      : " & (if caps.testRunner.len > 0: caps.testRunner else: "(none)")
    echo "Build Command    : " & (if caps.buildCommand.len > 0: caps.buildCommand else: "(none)")
    echo "Test Command     : " & (if caps.testCommand.len > 0: caps.testCommand else: "(none)")
    echo "Contract Prim    : " & caps.contractPrimitive
    echo "Sealed Paths     : " & (if caps.sealedPaths.len > 0: caps.sealedPaths.join(", ") else: "(none)")
    if caps.sharedPaths.len > 0:
      echo "Shared Paths     : " & caps.sharedPaths.join(", ")
    if caps.ownership.len > 0:
      echo "Ownership Rules  : " & $caps.ownership.len & " task(s)"
    echo "Available Tools  : " & (if caps.availableTools.len > 0: caps.availableTools.join(", ") else: "(none)")
    if caps.warnings.len > 0:
      echo "Warnings:"
      for w in caps.warnings:
        echo "  - " & w
    echo "=========================================================="
  return 0

proc doTrellisInit(dirArg: string, force: bool, jsonOutput: bool): int =
  let targetDir = if dirArg.len > 0: canonicalizePath(dirArg) else: findProjectRoot()
  let caps = discoverContractCapabilities(targetDir, ignoreLayer1Overrides = force)
  let initRes = initTrellisVineConfig(targetDir, caps, force)
  if jsonOutput:
    let obj = %*{
      "status": (if initRes.ok: "ok" else: "error"),
      "ok": initRes.ok,
      "dir": targetDir,
      "path": initRes.path,
      "message": initRes.message,
      "capabilities": caps.toJson()
    }
    echo pretty(obj)
  else:
    if initRes.ok:
      echo "[garden trellis] " & initRes.message
      echo "  Language     : " & (if caps.language.len > 0: caps.language else: "(generic)")
      echo "  Build Command: " & (if caps.buildCommand.len > 0: caps.buildCommand else: "(none)")
      echo "  Test Command : " & (if caps.testCommand.len > 0: caps.testCommand else: "(none)")
      echo "  Sealed Paths : " & (if caps.sealedPaths.len > 0: caps.sealedPaths.join(", ") else: "(none)")
    else:
      stderr.writeLine("[garden trellis] Error: " & initRes.message)
  return if initRes.ok: 0 else: 1

proc normalizeRelGlobPath(raw: string): string =
  result = raw.strip().replace('\\', '/')
  while result.startsWith("./"):
    result = result[2 .. ^1]
  while result.endsWith("/") and result.len > 1:
    result = result[0 .. ^2]

proc matchesPathGlob*(pattern, relPath: string): bool =
  let pat = normalizeRelGlobPath(pattern)
  let path = normalizeRelGlobPath(relPath)
  if pat.len == 0 or path.len == 0:
    return false
  if pat == path:
    return true

  let pSegs = pat.split('/')
  let sSegs = path.split('/')

  proc matchSegment(pSeg, sSeg: string): bool =
    var pi = 0
    var si = 0
    var starIdx = -1
    var matchIdx = 0
    while si < sSeg.len:
      if pi < pSeg.len and (pSeg[pi] == '?' or pSeg[pi] == sSeg[si]):
        inc pi
        inc si
      elif pi < pSeg.len and pSeg[pi] == '*':
        starIdx = pi
        matchIdx = si
        inc pi
      elif starIdx != -1:
        pi = starIdx + 1
        inc matchIdx
        si = matchIdx
      else:
        return false
    while pi < pSeg.len and pSeg[pi] == '*':
      inc pi
    return pi == pSeg.len

  # DP over path segments (handles ** across zero or more directories cleanly)
  var dp = newSeq[seq[bool]](pSegs.len + 1)
  for i in 0 .. pSegs.len:
    dp[i] = newSeq[bool](sSegs.len + 1)
  dp[0][0] = true
  for i in 1 .. pSegs.len:
    if pSegs[i - 1] == "**":
      dp[i][0] = dp[i - 1][0]
  for i in 1 .. pSegs.len:
    for j in 1 .. sSegs.len:
      if pSegs[i - 1] == "**":
        dp[i][j] = dp[i - 1][j] or dp[i][j - 1]
      elif matchSegment(pSegs[i - 1], sSegs[j - 1]):
        dp[i][j] = dp[i - 1][j - 1]
  return dp[pSegs.len][sSegs.len]

proc matchesAnyPathGlob*(patterns: seq[string], relPath: string): bool =
  for pat in patterns:
    if matchesPathGlob(pat, relPath):
      return true
  return false

proc vineGateSupportsShared(vineBin: string): bool =
  let (helpOut, _) = execCmdEx(quoteShell(vineBin) & " gate --help")
  return helpOut.contains("--shared")

proc parseJsonOrRaw(raw: string): JsonNode =
  let trimmed = raw.strip()
  if trimmed.len > 0 and (trimmed.startsWith("{") or trimmed.startsWith("[")):
    try:
      return parseJson(trimmed)
    except CatchableError:
      discard
  return %trimmed

proc doTrellisCheck(
  dirArg: string,
  taskId: string,
  baseRef: string,
  sealGlobs: seq[string],
  ownGlobs: seq[string],
  sharedGlobs: seq[string],
  skeleton: bool,
  jsonOutput: bool
): int =
  let targetDir = if dirArg.len > 0: canonicalizePath(dirArg) else: findProjectRoot()
  let caps = discoverContractCapabilities(targetDir)
  let vineBin = resolveVineExe()

  var effectiveSharedPaths: seq[string] = @[]
  for sp in caps.sharedPaths:
    if sp.len > 0 and sp notin effectiveSharedPaths:
      effectiveSharedPaths.add(sp)
  for sp in sharedGlobs:
    if sp.len > 0 and sp notin effectiveSharedPaths:
      effectiveSharedPaths.add(sp)

  var effectiveSealedPaths: seq[string] = @[]
  for sp in sealGlobs:
    if sp.len > 0 and sp notin effectiveSealedPaths:
      effectiveSealedPaths.add(sp)
  for sp in caps.sealedPaths:
    if sp.len > 0 and sp notin effectiveSealedPaths:
      effectiveSealedPaths.add(sp)

  if vineBin.len == 0:
    let errMsg = "BLOCKER: MISSING_DEPENDENCY: 'vine' executable not found on PATH."
    if jsonOutput:
      echo pretty(%*{
        "status": "error",
        "clean": false,
        "exit_code": 1,
        "dir": targetDir,
        "error": errMsg,
        "shared_paths": effectiveSharedPaths,
        "capabilities": caps.toJson()
      })
    else:
      stderr.writeLine("[garden trellis check] Error: " & errMsg)
    return 1

  let nativeSharedSupport = (effectiveSharedPaths.len > 0) and vineGateSupportsShared(vineBin)

  var gateArgs: seq[string] = @[quoteShell(vineBin), "gate"]
  if taskId.len > 0:
    gateArgs.add("--task")
    gateArgs.add(quoteShell(taskId))
  gateArgs.add("--dir")
  gateArgs.add(quoteShell(targetDir))
  if baseRef.len > 0:
    gateArgs.add("--base")
    gateArgs.add(quoteShell(baseRef))
  if skeleton:
    gateArgs.add("--skeleton")
  for s in sealGlobs:
    gateArgs.add("--seal")
    gateArgs.add(quoteShell(s))
  for o in ownGlobs:
    gateArgs.add("--own")
    gateArgs.add(quoteShell(o))
  if effectiveSharedPaths.len > 0 and nativeSharedSupport:
    for sh in effectiveSharedPaths:
      gateArgs.add("--shared")
      gateArgs.add(quoteShell(sh))
  gateArgs.add("--json")

  var (gateOut, gateCode) = execCmdEx(gateArgs.join(" "))
  var gateJson = parseJsonOrRaw(gateOut)

  # Compatibility shim for vine binaries without native --shared support:
  # Check 1 (Contract Tampering / sealed_paths) already ran before Check 3 (out_of_scope_files).
  # If vine gate failed solely because modified files matched declared non-sealed shared_paths,
  # run the project's test command so semantic verification still executes with zero Green Mirage.
  if (not nativeSharedSupport) and gateCode == 9 and effectiveSharedPaths.len > 0 and
     gateJson.kind == JObject and gateJson.getOrDefault("status").getStr("") == "ownership_violation" and
     gateJson.hasKey("out_of_scope_files") and gateJson["out_of_scope_files"].kind == JArray and
     gateJson["out_of_scope_files"].len > 0:
    var allOutOfScopeAreShared = true
    for item in gateJson["out_of_scope_files"]:
      let p = item.getStr("")
      if p.len == 0 or not matchesAnyPathGlob(effectiveSharedPaths, p) or
         (not skeleton and matchesAnyPathGlob(effectiveSealedPaths, p)):
        allOutOfScopeAreShared = false
        break
    if allOutOfScopeAreShared:
      if caps.testCommand.len > 0:
        let (tOut, tCode) = execCmdEx(caps.testCommand, workingDir = targetDir)
        if tCode == 0:
          gateCode = 0
          gateJson["status"] = %"ok"
          gateJson["clean"] = %true
          gateJson["ownership_gate"] = %"PASS"
          gateJson["shared_paths"] = %effectiveSharedPaths
        else:
          gateCode = tCode
          gateJson["status"] = %"test_failed"
          gateJson["clean"] = %false
          gateJson["error"] = %("Test suite failed during shared_paths check: " & tOut.strip())
      else:
        gateCode = 0
        gateJson["status"] = %"ok"
        gateJson["clean"] = %true
        gateJson["ownership_gate"] = %"PASS"
        gateJson["shared_paths"] = %effectiveSharedPaths

  let repoRoot = resolveRepoRootForCollisions(targetDir)
  let colCmd = quoteShell(vineBin) & " collisions --repo " & quoteShell(repoRoot) & " --json"
  let (colOut, colCode) = execCmdEx(colCmd)
  let colJson = parseJsonOrRaw(colOut)

  var undeclaredCollisions = newJArray()
  var sharedOverlaps = newJArray()
  var seenSharedFiles: seq[string] = @[]

  if colJson.kind == JObject:
    if colJson.hasKey("shared_overlaps") and colJson["shared_overlaps"].kind == JArray:
      for item in colJson["shared_overlaps"]:
        let f = item.getOrDefault("file").getStr("")
        if f.len > 0 and f notin seenSharedFiles:
          seenSharedFiles.add(f)
          sharedOverlaps.add(item)
    if colJson.hasKey("collisions") and colJson["collisions"].kind == JArray:
      for item in colJson["collisions"]:
        let f = item.getOrDefault("file").getStr("")
        let isDeclaredShared =
          f.len > 0 and
          effectiveSharedPaths.len > 0 and
          matchesAnyPathGlob(effectiveSharedPaths, f) and
          (skeleton or not matchesAnyPathGlob(effectiveSealedPaths, f))
        if isDeclaredShared:
          if f notin seenSharedFiles:
            seenSharedFiles.add(f)
            sharedOverlaps.add(item)
        else:
          undeclaredCollisions.add(item)

  let hasCollisions =
    if colJson.kind == JObject and colJson.hasKey("collisions") and colJson["collisions"].kind == JArray:
      undeclaredCollisions.len > 0
    else:
      (colJson.kind == JObject) and
      (colJson.getOrDefault("has_collisions").getBool(false) or colJson.getOrDefault("collision_count").getInt(0) > 0)
  let hasSharedOverlaps = sharedOverlaps.len > 0

  var finalCode = 0
  var statusStr = "ok"
  var errDetail = ""

  if gateCode != 0:
    finalCode = gateCode
    if gateJson.kind == JObject:
      statusStr = gateJson.getOrDefault("status").getStr("error")
      for key in ["red_mirage_error", "ownership_error", "contract_error", "stale_contract_error", "two_point_diff_error", "changelog_error", "error", "compiler_output"]:
        if gateJson.hasKey(key) and gateJson[key].kind == JString and gateJson[key].getStr().len > 0:
          errDetail = gateJson[key].getStr()
          break
    else:
      statusStr = "error"
      errDetail = gateOut.strip()
  elif hasCollisions:
    finalCode = 9
    statusStr = "ownership_violation"
    let cnt = if undeclaredCollisions.len > 0: undeclaredCollisions.len else: colJson.getOrDefault("collision_count").getInt(0)
    errDetail = "Ownership Collision Violation: vine collisions detected " & $cnt & " undeclared active strand file collision(s)."
  elif colCode != 0:
    finalCode = colCode
    statusStr = "error"
    errDetail = colOut.strip()

  var resObj = %*{
    "status": statusStr,
    "clean": (finalCode == 0),
    "exit_code": finalCode,
    "dir": targetDir,
    "repo_root": repoRoot,
    "skeleton": skeleton,
    "has_collisions": hasCollisions,
    "collision_count": undeclaredCollisions.len,
    "shared_paths": effectiveSharedPaths,
    "has_shared_overlaps": hasSharedOverlaps,
    "shared_overlap_count": sharedOverlaps.len,
    "shared_overlaps": sharedOverlaps,
    "capabilities": caps.toJson(),
    "vine_gate": gateJson,
    "vine_collisions": colJson
  }
  if errDetail.len > 0:
    resObj["error"] = %errDetail

  if jsonOutput:
    echo pretty(resObj)
  else:
    if finalCode == 0:
      echo "[garden trellis check] PASS: Vine gate and strict collision checks succeeded."
      echo "  Directory : " & targetDir
      echo "  Language  : " & (if caps.language.len > 0: caps.language else: "(generic)")
      echo "  Collisions: 0"
      if effectiveSharedPaths.len > 0:
        echo "  Shared    : " & effectiveSharedPaths.join(", ")
      if hasSharedOverlaps:
        echo "  Shared Ov : " & $sharedOverlaps.len & " declared non-fatal overlap(s)"
    else:
      stderr.writeLine("[garden trellis check] FAIL (exit " & $finalCode & "): " & (if errDetail.len > 0: errDetail else: statusStr))

  return finalCode

proc doTrellisStatus(dirArg: string, jsonOutput: bool): int =
  let targetDir = if dirArg.len > 0: canonicalizePath(dirArg) else: findProjectRoot()
  let caps = discoverContractCapabilities(targetDir)
  let vinePath = findVineTomlPath(targetDir)
  let repoRoot = resolveRepoRootForCollisions(targetDir)

  var vineStrands: JsonNode = newJNull()
  let vineBin = resolveVineExe()
  if vineBin.len > 0:
    let (vOut, vCode) = execCmdEx(quoteShell(vineBin) & " list --repo " & quoteShell(repoRoot) & " --json")
    if vCode == 0:
      let parsed = parseJsonOrRaw(vOut)
      if parsed.kind in {JObject, JArray}:
        vineStrands = parsed

  var ownObj = newJObject()
  var ownKeys: seq[string] = @[]
  for k in caps.ownership.keys: ownKeys.add(k)
  ownKeys.sort()
  for k in ownKeys: ownObj[k] = %caps.ownership[k]

  let obj = %*{
    "status": "ok",
    "dir": targetDir,
    "repo_root": repoRoot,
    "vine_config_path": vinePath,
    "capabilities": caps.toJson(),
    "sealed_paths": caps.sealedPaths,
    "shared_paths": caps.sharedPaths,
    "ownership": ownObj,
    "vine_strands": vineStrands
  }

  if jsonOutput:
    echo pretty(obj)
  else:
    echo "=========================================================="
    echo "  Garden Trellis Status"
    echo "=========================================================="
    echo "Directory    : " & targetDir
    echo "vine.toml    : " & (if vinePath.len > 0: vinePath else: "(not created)")
    echo "Language     : " & (if caps.language.len > 0: caps.language else: "(unknown)") & " [" & caps.discoverySource & "]"
    echo "Build Command: " & (if caps.buildCommand.len > 0: caps.buildCommand else: "(none)")
    echo "Test Command : " & (if caps.testCommand.len > 0: caps.testCommand else: "(none)")
    echo "Sealed Paths : " & (if caps.sealedPaths.len > 0: caps.sealedPaths.join(", ") else: "(none)")
    if caps.sharedPaths.len > 0:
      echo "Shared Paths : " & caps.sharedPaths.join(", ")
    if ownKeys.len > 0:
      echo "Ownership:"
      for k in ownKeys:
        echo "  " & k & ": " & caps.ownership[k].join(", ")
    if vineStrands.kind == JObject and vineStrands.hasKey("strands"):
      let strands = vineStrands["strands"]
      echo "Active Vine Strands (" & $strands.len & "):"
      for s in strands:
        let tid = s.getOrDefault("task_id").getStr(s.getOrDefault("id").getStr(""))
        let st = s.getOrDefault("lifecycle_state").getStr(s.getOrDefault("status").getStr(""))
        echo "  - " & tid & " [" & st & "]"
    if caps.warnings.len > 0:
      echo "Warnings:"
      for w in caps.warnings:
        echo "  - " & w
    echo "=========================================================="
  return 0

proc doTrellis*(args: seq[string]): int =
  const topValidOpts = "--help, -h"
  const topUsage = "garden trellis <discover|init|check|status> [options...]"
  if args.len == 0 or args[0] in ["--help", "-h", "help"]:
    printTrellisHelp()
    return 0
  if args[0].startsWith("-"):
    return trellisUnknownOpt("", args[0], topValidOpts, topUsage)

  let action = args[0].toLowerAscii().strip()
  let rest = args[1 .. ^1]

  for a in rest:
    if a == "--": break
    if a in ["--help", "-h", "help"]:
      printTrellisHelp()
      return 0

  var dirArg = ""
  var jsonOutput = false
  var force = false
  var taskId = ""
  var baseRef = ""
  var sealGlobs: seq[string] = @[]
  var ownGlobs: seq[string] = @[]
  var sharedGlobs: seq[string] = @[]
  var skeleton = false

  case action
  of "discover":
    const validOpts = "--dir, -d, --project-dir, -p, --json, -j"
    const usage = "garden trellis discover [--dir <path>] [--json]"
    var i = 0
    while i < rest.len:
      let a = rest[i]
      if a in ["--json", "-j"]:
        jsonOutput = true
      elif (a in ["--dir", "-d", "--project-dir", "-p"]) and i + 1 < rest.len:
        inc i; dirArg = rest[i]
      elif a.startsWith("--dir="): dirArg = a[6 .. ^1]
      elif a.startsWith("-d="): dirArg = a[3 .. ^1]
      elif a.startsWith("--project-dir="): dirArg = a[14 .. ^1]
      elif a in ["--dir", "-d", "--project-dir", "-p"]:
        stderr.writeLine("[garden trellis discover] Error: Missing value for " & a)
        return 1
      elif a.startsWith("-"):
        return trellisUnknownOpt("discover", a, validOpts, usage)
      elif dirArg.len == 0:
        dirArg = a
      inc i
    return doTrellisDiscover(dirArg, jsonOutput)

  of "init":
    const validOpts = "--dir, -d, --project-dir, -p, --force, -f, --json, -j"
    const usage = "garden trellis init [--dir <path>] [--force] [--json]"
    var i = 0
    while i < rest.len:
      let a = rest[i]
      if a in ["--json", "-j"]:
        jsonOutput = true
      elif a in ["--force", "-f"]:
        force = true
      elif (a in ["--dir", "-d", "--project-dir", "-p"]) and i + 1 < rest.len:
        inc i; dirArg = rest[i]
      elif a.startsWith("--dir="): dirArg = a[6 .. ^1]
      elif a.startsWith("-d="): dirArg = a[3 .. ^1]
      elif a.startsWith("--project-dir="): dirArg = a[14 .. ^1]
      elif a in ["--dir", "-d", "--project-dir", "-p"]:
        stderr.writeLine("[garden trellis init] Error: Missing value for " & a)
        return 1
      elif a.startsWith("-"):
        return trellisUnknownOpt("init", a, validOpts, usage)
      elif dirArg.len == 0:
        dirArg = a
      inc i
    return doTrellisInit(dirArg, force, jsonOutput)

  of "check":
    const validOpts = "--dir, -d, --project-dir, -p, --task, --base, --parent, -b, --seal, --own, --shared, --skeleton, --json, -j"
    const usage = "garden trellis check [--dir <path>] [--task <id>] [--base <ref>] [--seal <globs>] [--own <globs>] [--shared <globs>] [--skeleton] [--json]"
    var i = 0
    while i < rest.len:
      let a = rest[i]
      if a in ["--json", "-j"]:
        jsonOutput = true
      elif a == "--skeleton":
        skeleton = true
      elif (a in ["--dir", "-d", "--project-dir", "-p"]) and i + 1 < rest.len:
        inc i; dirArg = rest[i]
      elif a.startsWith("--dir="): dirArg = a[6 .. ^1]
      elif a.startsWith("-d="): dirArg = a[3 .. ^1]
      elif a.startsWith("--project-dir="): dirArg = a[14 .. ^1]
      elif (a in ["--task", "--task-id"]) and i + 1 < rest.len:
        inc i; taskId = rest[i]
      elif a.startsWith("--task="): taskId = a[7 .. ^1]
      elif a.startsWith("--task-id="): taskId = a[10 .. ^1]
      elif (a in ["--base", "--parent", "-b"]) and i + 1 < rest.len:
        inc i; baseRef = rest[i]
      elif a.startsWith("--base="): baseRef = a[7 .. ^1]
      elif a.startsWith("--parent="): baseRef = a[9 .. ^1]
      elif a == "--seal" and i + 1 < rest.len:
        inc i; appendCsvList(sealGlobs, rest[i])
      elif a.startsWith("--seal="): appendCsvList(sealGlobs, a[7 .. ^1])
      elif a == "--own" and i + 1 < rest.len:
        inc i; appendCsvList(ownGlobs, rest[i])
      elif a.startsWith("--own="): appendCsvList(ownGlobs, a[6 .. ^1])
      elif a == "--shared" and i + 1 < rest.len:
        inc i; appendCsvList(sharedGlobs, rest[i])
      elif a.startsWith("--shared="): appendCsvList(sharedGlobs, a[9 .. ^1])
      elif a in ["--dir", "-d", "--project-dir", "-p", "--task", "--task-id", "--base", "--parent", "-b", "--seal", "--own", "--shared"]:
        stderr.writeLine("[garden trellis check] Error: Missing value for " & a)
        return 1
      elif a.startsWith("-"):
        return trellisUnknownOpt("check", a, validOpts, usage)
      elif taskId.len == 0:
        taskId = a
      inc i
    return doTrellisCheck(dirArg, taskId, baseRef, sealGlobs, ownGlobs, sharedGlobs, skeleton, jsonOutput)

  of "status":
    const validOpts = "--dir, -d, --project-dir, -p, --json, -j"
    const usage = "garden trellis status [--dir <path>] [--json]"
    var i = 0
    while i < rest.len:
      let a = rest[i]
      if a in ["--json", "-j"]:
        jsonOutput = true
      elif (a in ["--dir", "-d", "--project-dir", "-p"]) and i + 1 < rest.len:
        inc i; dirArg = rest[i]
      elif a.startsWith("--dir="): dirArg = a[6 .. ^1]
      elif a.startsWith("-d="): dirArg = a[3 .. ^1]
      elif a.startsWith("--project-dir="): dirArg = a[14 .. ^1]
      elif a in ["--dir", "-d", "--project-dir", "-p"]:
        stderr.writeLine("[garden trellis status] Error: Missing value for " & a)
        return 1
      elif a.startsWith("-"):
        return trellisUnknownOpt("status", a, validOpts, usage)
      elif dirArg.len == 0:
        dirArg = a
      inc i
    return doTrellisStatus(dirArg, jsonOutput)

  else:
    stderr.writeLine("[garden trellis] Error: Unknown trellis action '" & action & "'. Valid actions: discover, init, check, status.")
    return 1
