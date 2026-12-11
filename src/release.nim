# src/release.nim
# Cross-file release version discovery, parity checking, and atomic version bump engine.

import std/[os, osproc, strutils, json, times, algorithm]
import seed
import update
import journal

type
  ReleaseFileStatus* = object
    relPath*: string
    fullPath*: string
    kind*: string
    field*: string
    currentVersion*: string
    matchesTarget*: bool
    updated*: bool

  ReleaseChangelogStatus* = object
    present*: bool
    relPath*: string
    fullPath*: string
    hasUnreleasedHeader*: bool
    hasUnreleasedEntries*: bool
    unreleasedLines*: int
    targetAlreadyPresent*: bool
    updated*: bool
    releaseDate*: string

  ReleaseReport* = object
    projectDir*: string
    mode*: string
    targetVersion*: string
    targetTag*: string
    clean*: bool
    allowDirty*: bool
    dirtyFiles*: seq[string]
    allMatchTarget*: bool
    files*: seq[ReleaseFileStatus]
    changelog*: ReleaseChangelogStatus
    updatedFiles*: seq[string]
    ok*: bool
    error*: string

proc isAllDigits(s: string): bool =
  if s.len == 0:
    return false
  for c in s:
    if c notin {'0'..'9'}:
      return false
  return true

proc normalizeSemver*(raw: string): tuple[ok: bool, semver: string, tag: string, err: string] =
  ## Normalize `<version>` (`0.2.40` or `v0.2.40`) into strict `semver` and `v`-prefixed `tag`.
  var s = raw.strip()
  if s.startsWith("v") or s.startsWith("V"):
    s = s[1 .. ^1]
  if s.len == 0:
    return (false, "", "", "Version argument cannot be empty.")

  var core = s
  let plusIdx = core.find('+')
  if plusIdx >= 0:
    if plusIdx == core.high:
      return (false, "", "", "Invalid semver build metadata in '" & raw & "'.")
    core = core[0 ..< plusIdx]
  let dashIdx = core.find('-')
  if dashIdx >= 0:
    if dashIdx == core.high:
      return (false, "", "", "Invalid semver prerelease suffix in '" & raw & "'.")
    core = core[0 ..< dashIdx]

  let parts = core.split('.')
  if parts.len != 3 or not (isAllDigits(parts[0]) and isAllDigits(parts[1]) and isAllDigits(parts[2])):
    return (false, "", "", "Invalid semver '" & raw & "' (expected MAJOR.MINOR.PATCH, e.g. 0.2.40 or v0.2.40).")

  return (true, s, "v" & s, "")

proc isValidSemverValue*(s: string): bool =
  let norm = normalizeSemver(s)
  norm.ok and not (s.strip().startsWith("v") or s.strip().startsWith("V"))

proc atomicWriteFile(path, content: string) =
  let tmpPath = path & ".tmp." & $getCurrentProcessId()
  try:
    writeFile(tmpPath, content)
    moveFile(tmpPath, path)
  except CatchableError as e:
    if fileExists(tmpPath):
      try: removeFile(tmpPath) except CatchableError: discard
    raise e

proc inspectGitStatus(root: string): tuple[ok: bool, clean: bool, dirtyFiles: seq[string], err: string] =
  let (outp, code) = execShellCmdEx("git -C " & quoteShell(root) & " status --porcelain")
  if code != 0:
    let msg = outp.strip()
    return (false, false, @[], if msg.len > 0: msg else: "Not a git repository or git status failed (exit " & $code & ")")
  var dirty: seq[string] = @[]
  for rawLine in outp.splitLines():
    if rawLine.strip().len > 0:
      dirty.add(rawLine)
  return (true, dirty.len == 0, dirty, "")

proc parseQuotedString(rhs: string): tuple[ok: bool, val: string, openIdx: int, closeIdx: int] =
  let q1 = rhs.find('"')
  if q1 < 0:
    return (false, "", -1, -1)
  let q2 = rhs.find('"', q1 + 1)
  if q2 < 0:
    return (false, "", -1, -1)
  return (true, rhs[q1 + 1 ..< q2], q1, q2)

proc replaceLineQuotedValue(line: string, newVal: string): tuple[ok: bool, updated: string] =
  let q1 = line.find('"')
  if q1 < 0:
    return (false, line)
  let q2 = line.find('"', q1 + 1)
  if q2 < 0:
    return (false, line)
  return (true, line[0 .. q1] & newVal & line[q2 .. ^1])

proc scanNimbleVersion(path: string): tuple[found: bool, ver: string, lineIdx: int] =
  let lines = readFile(path).splitLines()
  for idx, rawLine in lines:
    let stripped = rawLine.strip()
    if stripped.len == 0 or stripped.startsWith("#"):
      continue
    let eqIdx = stripped.find('=')
    if eqIdx <= 0:
      continue
    let lhs = stripped[0 ..< eqIdx].strip()
    if lhs == "version":
      let q = parseQuotedString(stripped[eqIdx + 1 .. ^1])
      if q.ok:
        return (true, q.val, idx)
  return (false, "", -1)

proc updateNimbleFile(path, targetSemver: string): bool =
  let raw = readFile(path)
  let endsNl = raw.endsWith("\n")
  var lines = raw.splitLines()
  if endsNl and lines.len > 0 and lines[^1] == "":
    lines.setLen(lines.len - 1)
  let found = scanNimbleVersion(path)
  if not found.found:
    return false
  if found.ver == targetSemver:
    return false
  let rep = replaceLineQuotedValue(lines[found.lineIdx], targetSemver)
  if not rep.ok:
    return false
  lines[found.lineIdx] = rep.updated
  atomicWriteFile(path, lines.join("\n") & (if endsNl: "\n" else: ""))
  return true

proc scanNimVersionConsts(path: string): seq[tuple[ident: string, ver: string, lineIdx: int]] =
  result = @[]
  let lines = readFile(path).splitLines()
  for idx, rawLine in lines:
    let stripped = rawLine.strip()
    if stripped.len == 0 or stripped.startsWith("#"):
      continue
    let eqIdx = stripped.find('=')
    if eqIdx <= 0:
      continue
    var lhs = stripped[0 ..< eqIdx].strip()
    if lhs.endsWith("*"):
      lhs = lhs[0 ..< ^1].strip()
    # Match package version constants (e.g. GardenVersion, VineVersion, RhizoVersion, Version)
    # excluding GuideVersion which holds doc block version tags like "v2.9".
    if lhs.len == 0 or lhs == "GuideVersion" or not lhs.endsWith("Version"):
      continue
    var validIdent = lhs[0] in {'A'..'Z', 'a'..'z', '_'}
    for c in lhs:
      if c notin {'A'..'Z', 'a'..'z', '0'..'9', '_'}:
        validIdent = false
        break
    if not validIdent:
      continue
    let rhs = stripped[eqIdx + 1 .. ^1].strip()
    if not rhs.startsWith("\""):
      continue
    let q = parseQuotedString(rhs)
    if q.ok and isValidSemverValue(q.val):
      result.add((lhs, q.val, idx))

proc updateNimVersionConsts(path, targetSemver: string): bool =
  let raw = readFile(path)
  let endsNl = raw.endsWith("\n")
  var lines = raw.splitLines()
  if endsNl and lines.len > 0 and lines[^1] == "":
    lines.setLen(lines.len - 1)
  let matches = scanNimVersionConsts(path)
  var changed = false
  for m in matches:
    if m.ver != targetSemver:
      let rep = replaceLineQuotedValue(lines[m.lineIdx], targetSemver)
      if rep.ok:
        lines[m.lineIdx] = rep.updated
        changed = true
  if changed:
    atomicWriteFile(path, lines.join("\n") & (if endsNl: "\n" else: ""))
  return changed

proc updateJsonVersionLines(raw, targetSemver: string, updatePackagesRoot: bool): tuple[ok: bool, content: string] =
  let endsNl = raw.endsWith("\n")
  var lines = raw.splitLines()
  if endsNl and lines.len > 0 and lines[^1] == "":
    lines.setLen(lines.len - 1)

  var depth = 0
  var inPackages = false
  var packagesDepth = -1
  var inPackagesRoot = false
  var packagesRootDepth = -1
  var updatedRoot = false
  var updatedPkgRoot = false

  for idx, line in lines:
    let trimmed = line.strip()
    # Detect key context before updating depth
    if depth == 1 and trimmed.startsWith("\"version\"") and trimmed.contains(":"):
      let colonIdx = line.find(':')
      if colonIdx >= 0:
        let afterColon = line[colonIdx + 1 .. ^1]
        let rep = replaceLineQuotedValue(afterColon, targetSemver)
        if rep.ok:
          lines[idx] = line[0 .. colonIdx] & rep.updated
          updatedRoot = true
    elif updatePackagesRoot and inPackagesRoot and depth == packagesRootDepth and trimmed.startsWith("\"version\"") and trimmed.contains(":"):
      let colonIdx = line.find(':')
      if colonIdx >= 0:
        let afterColon = line[colonIdx + 1 .. ^1]
        let rep = replaceLineQuotedValue(afterColon, targetSemver)
        if rep.ok:
          lines[idx] = line[0 .. colonIdx] & rep.updated
          updatedPkgRoot = true

    if updatePackagesRoot and depth == 1 and trimmed.startsWith("\"packages\"") and trimmed.contains("{"):
      inPackages = true
      packagesDepth = 2
    elif updatePackagesRoot and inPackages and depth == packagesDepth and trimmed.startsWith("\"\"") and trimmed.contains("{"):
      inPackagesRoot = true
      packagesRootDepth = depth + 1

    # Track braces outside strings
    var inStr = false
    var escaped = false
    for c in line:
      if escaped:
        escaped = false
        continue
      if inStr:
        if c == '\\': escaped = true
        elif c == '"': inStr = false
        continue
      if c == '"':
        inStr = true
      elif c == '{':
        inc depth
      elif c == '}':
        if inPackagesRoot and depth == packagesRootDepth:
          inPackagesRoot = false
          packagesRootDepth = -1
        if inPackages and depth == packagesDepth:
          inPackages = false
          packagesDepth = -1
        dec depth

  if not updatedRoot or (updatePackagesRoot and not updatedPkgRoot):
    return (false, "")
  return (true, lines.join("\n") & (if endsNl: "\n" else: ""))

proc updatePackageJsonFile(path, targetSemver: string): bool =
  let raw = readFile(path)
  let parsed = parseJson(raw)
  if parsed.kind != JObject or not parsed.hasKey("version") or parsed["version"].kind != JString:
    return false
  if parsed["version"].getStr() == targetSemver:
    return false

  let lineAttempt = updateJsonVersionLines(raw, targetSemver, updatePackagesRoot = false)
  var outContent = ""
  if lineAttempt.ok:
    let checkParsed = parseJson(lineAttempt.content)
    if checkParsed["version"].getStr() == targetSemver:
      outContent = lineAttempt.content
  if outContent.len == 0:
    parsed["version"] = %targetSemver
    outContent = pretty(parsed, 2) & "\n"

  atomicWriteFile(path, outContent)
  return true

proc updatePackageLockFile(path, targetSemver: string): bool =
  let raw = readFile(path)
  let parsed = parseJson(raw)
  if parsed.kind != JObject:
    return false

  let hasRootVer = parsed.hasKey("version") and parsed["version"].kind == JString
  let hasPkgRoot = parsed.hasKey("packages") and parsed["packages"].kind == JObject and
                   parsed["packages"].hasKey("") and parsed["packages"][""].kind == JObject and
                   parsed["packages"][""].hasKey("version") and parsed["packages"][""]["version"].kind == JString
  if not hasRootVer and not hasPkgRoot:
    return false

  let rootMatches = (not hasRootVer) or (parsed["version"].getStr() == targetSemver)
  let pkgMatches = (not hasPkgRoot) or (parsed["packages"][""]["version"].getStr() == targetSemver)
  if rootMatches and pkgMatches:
    return false

  let lineAttempt = updateJsonVersionLines(raw, targetSemver, updatePackagesRoot = hasPkgRoot)
  var outContent = ""
  if lineAttempt.ok:
    let checkParsed = parseJson(lineAttempt.content)
    let okRoot = (not hasRootVer) or (checkParsed["version"].getStr() == targetSemver)
    let okPkg = (not hasPkgRoot) or (checkParsed["packages"][""]["version"].getStr() == targetSemver)
    if okRoot and okPkg:
      outContent = lineAttempt.content
  if outContent.len == 0:
    if hasRootVer:
      parsed["version"] = %targetSemver
    if hasPkgRoot:
      parsed["packages"][""]["version"] = %targetSemver
    outContent = pretty(parsed, 2) & "\n"

  atomicWriteFile(path, outContent)
  return true

proc inspectChangelog(path, targetSemver: string): ReleaseChangelogStatus =
  result.relPath = "CHANGELOG.md"
  result.fullPath = path
  if not fileExists(path):
    result.present = false
    return result

  result.present = true
  let lines = readFile(path).splitLines()
  var unreleasedIdx = -1
  for idx, line in lines:
    let t = line.strip()
    if t.toLowerAscii() == "## [unreleased]":
      unreleasedIdx = idx
      result.hasUnreleasedHeader = true
    elif t.startsWith("## [" & targetSemver & "]"):
      result.targetAlreadyPresent = true

  if unreleasedIdx >= 0:
    var i = unreleasedIdx + 1
    while i < lines.len:
      let t = lines[i].strip()
      if t.startsWith("## ["):
        break
      if t.len > 0:
        inc result.unreleasedLines
      inc i
    result.hasUnreleasedEntries = result.unreleasedLines > 0

proc promoteChangelog(path, targetSemver, utcDate: string): bool =
  let raw = readFile(path)
  let endsNl = raw.endsWith("\n")
  var lines = raw.splitLines()
  if endsNl and lines.len > 0 and lines[^1] == "":
    lines.setLen(lines.len - 1)

  var unreleasedIdx = -1
  for idx, line in lines:
    let t = line.strip()
    if t.startsWith("## [" & targetSemver & "]"):
      return false
    if unreleasedIdx < 0 and t.toLowerAscii() == "## [unreleased]":
      unreleasedIdx = idx

  if unreleasedIdx < 0:
    return false

  var newLines: seq[string] = @[]
  for i in 0 ..< unreleasedIdx:
    newLines.add(lines[i])

  newLines.add("## [Unreleased]")
  newLines.add("")
  newLines.add("## [" & targetSemver & "] - " & utcDate)

  let nextIdx = unreleasedIdx + 1
  if nextIdx < lines.len and lines[nextIdx].strip().len > 0:
    newLines.add("")
  for i in nextIdx ..< lines.len:
    newLines.add(lines[i])

  atomicWriteFile(path, newLines.join("\n") & (if endsNl: "\n" else: ""))
  return true

proc discoverVersionFiles(root, targetSemver: string): seq[ReleaseFileStatus] =
  result = @[]

  # 1. *.nimble
  var nimbleFiles: seq[string] = @[]
  for p in walkFiles(root / "*.nimble"):
    nimbleFiles.add(p)
  nimbleFiles.sort()
  for p in nimbleFiles:
    let scan = scanNimbleVersion(p)
    if scan.found:
      let rel = p.extractFilename()
      result.add(ReleaseFileStatus(
        relPath: rel, fullPath: p, kind: "nimble", field: "version",
        currentVersion: scan.ver, matchesTarget: scan.ver == targetSemver
      ))

  # 2. package.json
  let pkgPath = root / "package.json"
  if fileExists(pkgPath):
    try:
      let j = parseJson(readFile(pkgPath))
      if j.kind == JObject and j.hasKey("version") and j["version"].kind == JString:
        let cur = j["version"].getStr()
        result.add(ReleaseFileStatus(
          relPath: "package.json", fullPath: pkgPath, kind: "package_json", field: "version",
          currentVersion: cur, matchesTarget: cur == targetSemver
        ))
    except CatchableError:
      discard

  # 3. package-lock.json
  let lockPath = root / "package-lock.json"
  if fileExists(lockPath):
    try:
      let j = parseJson(readFile(lockPath))
      if j.kind == JObject:
        if j.hasKey("version") and j["version"].kind == JString:
          let cur = j["version"].getStr()
          result.add(ReleaseFileStatus(
            relPath: "package-lock.json", fullPath: lockPath, kind: "package_lock", field: "version",
            currentVersion: cur, matchesTarget: cur == targetSemver
          ))
        if j.hasKey("packages") and j["packages"].kind == JObject and
           j["packages"].hasKey("") and j["packages"][""].kind == JObject and
           j["packages"][""].hasKey("version") and j["packages"][""]["version"].kind == JString:
          let cur = j["packages"][""]["version"].getStr()
          result.add(ReleaseFileStatus(
            relPath: "package-lock.json", fullPath: lockPath, kind: "package_lock", field: "packages[\"\"].version",
            currentVersion: cur, matchesTarget: cur == targetSemver
          ))
    except CatchableError:
      discard

  # 4. src/*.nim version constants
  let srcDir = root / "src"
  if dirExists(srcDir):
    var nimFiles: seq[string] = @[]
    for p in walkFiles(srcDir / "*.nim"):
      nimFiles.add(p)
    nimFiles.sort()
    for p in nimFiles:
      let matches = scanNimVersionConsts(p)
      for m in matches:
        result.add(ReleaseFileStatus(
          relPath: "src" / p.extractFilename(), fullPath: p, kind: "nim_const", field: m.ident,
          currentVersion: m.ver, matchesTarget: m.ver == targetSemver
        ))

proc runRelease*(rawVersion: string, checkOnly: bool = false, allowDirty: bool = false, projectDir: string = ""): ReleaseReport =
  ## Discover repo version files, check parity & git cleanliness, and (unless
  ## `checkOnly` is true) atomically bump versions and promote CHANGELOG.md.
  let root = if projectDir.len > 0: canonicalizePath(projectDir) else: findProjectRoot()
  result.projectDir = root
  result.mode = if checkOnly: "check" else: "apply"
  result.allowDirty = allowDirty
  result.dirtyFiles = @[]
  result.files = @[]
  result.updatedFiles = @[]

  let norm = normalizeSemver(rawVersion)
  if not norm.ok:
    result.ok = false
    result.error = norm.err
    return result

  result.targetVersion = norm.semver
  result.targetTag = norm.tag

  let gitStat = inspectGitStatus(root)
  if not gitStat.ok:
    result.ok = false
    result.error = gitStat.err
    return result
  result.clean = gitStat.clean
  result.dirtyFiles = gitStat.dirtyFiles

  result.files = discoverVersionFiles(root, norm.semver)
  result.changelog = inspectChangelog(root / "CHANGELOG.md", norm.semver)

  if not checkOnly and not result.clean and not allowDirty:
    result.ok = false
    result.error = "Working tree is dirty (" & $result.dirtyFiles.len & " file(s)); commit/stash changes or pass --allow-dirty."
    return result

  if not checkOnly:
    let utcDate = now().utc().format("yyyy-MM-dd")
    var mutatedPaths: seq[string] = @[]

    for idx in 0 ..< result.files.len:
      let f = result.files[idx]
      var changed = false
      case f.kind
      of "nimble":
        changed = updateNimbleFile(f.fullPath, norm.semver)
      of "package_json":
        changed = updatePackageJsonFile(f.fullPath, norm.semver)
      of "package_lock":
        changed = updatePackageLockFile(f.fullPath, norm.semver)
      of "nim_const":
        changed = updateNimVersionConsts(f.fullPath, norm.semver)
      else:
        discard
      if changed and f.relPath notin mutatedPaths:
        mutatedPaths.add(f.relPath)

    if result.changelog.present and result.changelog.hasUnreleasedHeader and not result.changelog.targetAlreadyPresent:
      if promoteChangelog(result.changelog.fullPath, norm.semver, utcDate):
        result.changelog.updated = true
        result.changelog.releaseDate = utcDate
        if "CHANGELOG.md" notin mutatedPaths:
          mutatedPaths.add("CHANGELOG.md")

    # Re-scan post-update state so reported parity reflects on-disk truth
    result.files = discoverVersionFiles(root, norm.semver)
    for idx in 0 ..< result.files.len:
      if result.files[idx].relPath in mutatedPaths:
        result.files[idx].updated = true
    let postCl = inspectChangelog(root / "CHANGELOG.md", norm.semver)
    result.changelog.hasUnreleasedHeader = postCl.hasUnreleasedHeader
    result.changelog.hasUnreleasedEntries = postCl.hasUnreleasedEntries
    result.changelog.unreleasedLines = postCl.unreleasedLines
    result.changelog.targetAlreadyPresent = postCl.targetAlreadyPresent
    result.updatedFiles = mutatedPaths

  result.allMatchTarget = result.files.len > 0
  for f in result.files:
    if not f.matchesTarget:
      result.allMatchTarget = false
      break

  result.ok = true

proc toJson*(rep: ReleaseReport): JsonNode =
  var filesArr = newJArray()
  for f in rep.files:
    filesArr.add(%*{
      "path": f.relPath,
      "kind": f.kind,
      "field": f.field,
      "current_version": f.currentVersion,
      "matches_target": f.matchesTarget,
      "updated": f.updated
    })

  result = %*{
    "ok": rep.ok,
    "mode": rep.mode,
    "project_dir": rep.projectDir,
    "target_version": rep.targetVersion,
    "target_tag": rep.targetTag,
    "clean": rep.clean,
    "allow_dirty": rep.allowDirty,
    "dirty_files": rep.dirtyFiles,
    "all_match_target": rep.allMatchTarget,
    "files": filesArr,
    "changelog": {
      "present": rep.changelog.present,
      "path": rep.changelog.relPath,
      "has_unreleased_header": rep.changelog.hasUnreleasedHeader,
      "has_unreleased_entries": rep.changelog.hasUnreleasedEntries,
      "unreleased_lines": rep.changelog.unreleasedLines,
      "target_already_present": rep.changelog.targetAlreadyPresent,
      "updated": rep.changelog.updated,
      "release_date": rep.changelog.releaseDate
    },
    "updated_files": rep.updatedFiles
  }
  if rep.error.len > 0:
    result["error"] = %rep.error

proc doRelease*(rawVersion: string, checkOnly: bool = false, allowDirty: bool = false, jsonOutput: bool = false, projectDir: string = ""): int =
  let rep = runRelease(rawVersion, checkOnly = checkOnly, allowDirty = allowDirty, projectDir = projectDir)
  if not checkOnly and rep.ok:
    let ctx = detectJournalContext()
    appendJournalEntry(
      event = "release_bumped",
      source = "garden",
      project = rep.projectDir.lastPathPart(),
      agent = ctx.agent,
      harness = ctx.harness,
      conversationId = ctx.conversationId,
      transcriptPath = ctx.transcriptPath,
      summary = "Bumped release to " & rep.targetVersion & " (" & $rep.updatedFiles.len & " file(s))",
      details = %*{
        "target_version": rep.targetVersion,
        "target_tag": rep.targetTag,
        "updated_files": rep.updatedFiles,
        "changelog_updated": rep.changelog.updated
      }
    )
  if jsonOutput:
    echo pretty(rep.toJson())
    return if rep.ok: 0 else: 1

  if not rep.ok:
    stderr.writeLine("[garden release] Error: " & rep.error)
    if rep.dirtyFiles.len > 0:
      for d in rep.dirtyFiles:
        stderr.writeLine("  dirty: " & d)
    return 1

  echo "=========================================================="
  echo "  Garden Release (" & rep.mode & "): " & rep.targetVersion & " (tag: " & rep.targetTag & ")"
  echo "=========================================================="
  echo "Project     : " & rep.projectDir
  echo "Working Tree: " & (if rep.clean: "clean" else: "dirty (" & $rep.dirtyFiles.len & " file(s))")
  if rep.dirtyFiles.len > 0:
    for d in rep.dirtyFiles:
      echo "  " & d

  echo "\nVersion Files (" & $rep.files.len & "):"
  for f in rep.files:
    let state = if f.matchesTarget: "MATCH" else: "MISMATCH"
    let upd = if f.updated: " [UPDATED]" else: ""
    echo "  [" & state & "] " & f.relPath & " (" & f.field & "): " & f.currentVersion & upd

  if rep.changelog.present:
    echo "\nChangelog (CHANGELOG.md):"
    echo "  [Unreleased] header : " & (if rep.changelog.hasUnreleasedHeader: "present" else: "missing")
    echo "  [Unreleased] entries: " & (if rep.changelog.hasUnreleasedEntries: $rep.changelog.unreleasedLines & " line(s)" else: "none")
    if rep.changelog.updated:
      echo "  Promoted section    : ## [" & rep.targetVersion & "] - " & rep.changelog.releaseDate
    elif rep.changelog.targetAlreadyPresent:
      echo "  Target section      : ## [" & rep.targetVersion & "] already present"

  if not checkOnly:
    echo "\nUpdated Files (" & $rep.updatedFiles.len & "): " & (if rep.updatedFiles.len > 0: rep.updatedFiles.join(", ") else: "none")
    echo "Next: review 'git diff', run tests, then commit & tag " & rep.targetTag & " when ready."
  echo "=========================================================="
  return 0
