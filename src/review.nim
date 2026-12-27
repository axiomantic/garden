# src/review.nim
# Two-Wave Adversarial Code Review & Meta-Triage Ceremony Engine.

import std/[os, osproc, strutils, json, times, algorithm, tables]
import seed

const
  ReviewPromptFence10* = "``````````"

var reviewSeqCounter {.threadvar.}: int

type
  ReviewMode* = enum
    rmDiff = "diff"
    rmAudit = "audit"

  ReviewStrategy* = enum
    rsAuto = "auto"
    rsMultiLens = "multi-lens"
    rsSharded = "sharded"

  CoverageUnit* = object
    file*: string
    changeKind*: string       # "modified", "added", "deleted", "audited"
    hunkRanges*: seq[string]
    addedLines*: int
    removedLines*: int
    moduleGroup*: string
    pairedTests*: seq[string]

  ReviewerAssignment* = object
    name*: string
    persona*: string
    role*: string
    roleSlug*: string
    lens*: string
    profile*: string          # "investigation" or "verification"
    wave*: int                # 1 or 2
    units*: seq[CoverageUnit]
    prompt*: string
    subagentBrief*: string
    filePath*: string
    subagentFilePath*: string
    tmuxCommand*: string

  ReviewPlan* = object
    project*: string
    targetRepo*: string
    orchestrator*: string
    reviewId*: string
    mode*: ReviewMode
    strategy*: ReviewStrategy
    resolvedStrategy*: ReviewStrategy
    executionMode*: string
    recommendedExecutionMode*: string
    supportsDrillableSubagents*: bool
    supportsTmux*: bool
    baseRef*: string
    headRef*: string
    mergeBaseSha*: string
    baseResolutionMethod*: string
    includeUncommitted*: bool
    includeGraph*: bool
    filterPaths*: seq[string]
    coverageUnits*: seq[CoverageUnit]
    wave1Reviewers*: seq[ReviewerAssignment]
    wave2MetaReviewer*: ReviewerAssignment
    tempDir*: string
    reportTemplatePath*: string
    writtenReportPath*: string
    sownSeeds*: seq[Seed]

  DiffBaseResolution* = tuple
    baseRef: string
    headRef: string
    mergeBaseSha: string
    resolutionMethod: string
    inferredFilterPath: string

  ReviewHooks* = object
    detectCurrentHarness*: proc(): string
    supportsDrillableSubagents*: proc(harness: string): bool
    supportsTmuxFactory*: proc(harness: string): bool
    isTier1Harness*: proc(harness: string): bool
    resolveExecutionMode*: proc(harness: string, configuredMode: string, forcePrompts: bool, optSubagent: bool, optTmux: bool): string
    pickWhimsicalPersona*: proc(roleKind: string, projName: string): string
    discoverOrchestrator*: proc(project: string, optOrchestratorAgent: string): string
    getGardenTempDir*: proc(projectName: string): string
    buildTmuxCommand*: proc(targetRepo: string, workerName: string, promptFilePath: string, harness: string): string
    loadProjectDefaults*: proc(projectDir: string, optOrchestratorAgent: string, optProject: string): tuple[project, targetRepo, orchestrator, executionMode: string]

proc normalizeRelPath*(p: string): string =
  result = p.replace('\\', '/').strip()
  while result.startsWith("./"):
    result = result[2..^1]
  while result.startsWith("/"):
    result = result[1..^1]
  while result.endsWith("/"):
    result = result[0..^2]

proc runGit*(repoDir: string, args: seq[string]): tuple[output: string, exitCode: int] =
  var cmd = "git -c core.quotepath=false -C " & quoteShell(repoDir)
  for a in args:
    cmd &= " " & quoteShell(a)
  execCmdEx(cmd)

proc verifyGitCommit*(repoDir, refStr: string): string =
  if refStr.strip().len == 0:
    return ""
  let (outp, code) = runGit(repoDir, @["rev-parse", "--verify", "--quiet", refStr & "^{commit}"])
  if code == 0:
    return outp.strip()
  return ""

proc currentGitBranch*(repoDir: string): string =
  let (outp, code) = runGit(repoDir, @["symbolic-ref", "--quiet", "--short", "HEAD"])
  if code == 0:
    return outp.strip()
  return ""

proc ensureGitRepo*(repoDir: string): string =
  let normDir = canonicalizePath(repoDir)
  if normDir.len == 0 or not dirExists(normDir):
    raise newException(ValueError, "Target repository directory does not exist: " & repoDir)
  let (_, gitCode) = runGit(normDir, @["rev-parse", "--git-dir"])
  if gitCode != 0:
    raise newException(ValueError, "Target directory is not a git repository: " & normDir)
  return normDir

proc resolveProvenanceBase(repoDir, headSpec: string): tuple[baseRef, methodName: string] =
  let curBranch = currentGitBranch(repoDir)
  let headSha = verifyGitCommit(repoDir, headSpec)

  # 1. @{upstream}
  let upQuery = (if headSpec == "HEAD": "" else: headSpec) & "@{upstream}"
  let (upOut, upCode) = runGit(repoDir, @["rev-parse", "--abbrev-ref", "--symbolic-full-name", upQuery])
  if upCode == 0 and upOut.strip().len > 0:
    let upRef = upOut.strip()
    let upSha = verifyGitCommit(repoDir, upRef)
    if upSha.len > 0:
      # On a feature branch pushed to its own remote tracking branch at the same SHA,
      # prefer an explicit default branch base if one exists rather than diffing against self.
      let isOwnFeatureRemote = curBranch.len > 0 and curBranch notin ["main", "master"] and
                               upRef == ("origin/" & curBranch) and upSha == headSha
      if not isOwnFeatureRemote:
        return (upRef, "upstream")

  # 2. refs/remotes/origin/HEAD
  let (ohOut, ohCode) = runGit(repoDir, @["symbolic-ref", "--quiet", "--short", "refs/remotes/origin/HEAD"])
  if ohCode == 0 and ohOut.strip().len > 0:
    let ohRef = ohOut.strip()
    if verifyGitCommit(repoDir, ohRef).len > 0:
      return (ohRef, "origin-head")
  elif verifyGitCommit(repoDir, "refs/remotes/origin/HEAD").len > 0:
    return ("refs/remotes/origin/HEAD", "origin-head")

  # 3. origin/main / origin/master / main / master
  for cand in ["origin/main", "origin/master", "main", "master"]:
    if cand in ["main", "master"]:
      if (headSpec == "HEAD" and curBranch == cand) or (headSpec == cand):
        continue
    if verifyGitCommit(repoDir, cand).len > 0:
      return (cand, "default-branch")

  # 4. HEAD~1
  let parentRef = if headSpec == "HEAD": "HEAD~1" else: headSpec & "~1"
  if verifyGitCommit(repoDir, parentRef).len > 0:
    return (parentRef, "parent-commit")

  # 5. Single-commit fallback (empty diff against HEAD unless --uncommitted is active)
  return (headSpec, "head-self")

proc resolveDiffBase*(
  repoDir: string,
  explicitBase: string = "",
  explicitHead: string = "HEAD",
  positionalTarget: string = ""
): DiffBaseResolution =
  let normRepo = ensureGitRepo(repoDir)
  var baseRef = ""
  var headRef = if explicitHead.strip().len > 0: explicitHead.strip() else: "HEAD"
  var resMethod = ""
  var inferredFilter = ""

  let target = positionalTarget.strip()
  if target.len > 0:
    let fsCand = if isAbsolute(target): target else: normRepo / target
    if dirExists(fsCand) or fileExists(fsCand):
      let rel = normalizeRelPath(relativePath(canonicalizePath(fsCand), normRepo))
      if rel.startsWith(".."):
        raise newException(ValueError, "Filter path '" & target & "' is outside repository '" & normRepo & "'")
      inferredFilter = if rel == ".": "" else: rel
    elif "..." in target:
      let idx = target.find("...")
      let left = target[0 ..< idx].strip()
      let right = target[idx + 3 .. ^1].strip()
      if left.len == 0 and right.len == 0:
        raise newException(ValueError, "Invalid empty git range target '" & target & "'")
      baseRef = if left.len > 0: left else: "HEAD"
      headRef = if right.len > 0: right else: "HEAD"
      resMethod = "range-target"
    elif ".." in target:
      let idx = target.find("..")
      let left = target[0 ..< idx].strip()
      let right = target[idx + 2 .. ^1].strip()
      if left.len == 0 and right.len == 0:
        raise newException(ValueError, "Invalid empty git range target '" & target & "'")
      baseRef = if left.len > 0: left else: "HEAD"
      headRef = if right.len > 0: right else: "HEAD"
      resMethod = "range-target"
    elif verifyGitCommit(normRepo, target).len > 0:
      headRef = target
    else:
      let (lsOut, lsCode) = runGit(normRepo, @["ls-files", "--", target])
      if lsCode == 0 and lsOut.strip().len > 0:
        inferredFilter = normalizeRelPath(target)
      else:
        raise newException(ValueError, "Cannot resolve target '" & target & "' as a valid git commit, range, or repository path")

  if resMethod != "range-target":
    if verifyGitCommit(normRepo, headRef).len == 0:
      raise newException(ValueError, "Cannot resolve head ref '" & headRef & "' as a valid commit in " & normRepo)
    if explicitBase.strip().len > 0:
      baseRef = explicitBase.strip()
      resMethod = "explicit-flag"
    else:
      (baseRef, resMethod) = resolveProvenanceBase(normRepo, headRef)

  let baseSha = verifyGitCommit(normRepo, baseRef)
  if baseSha.len == 0:
    raise newException(ValueError, "Cannot resolve base ref '" & baseRef & "' as a valid commit in " & normRepo)
  let headSha = verifyGitCommit(normRepo, headRef)
  if headSha.len == 0:
    raise newException(ValueError, "Cannot resolve head ref '" & headRef & "' as a valid commit in " & normRepo)

  let (mbOut, mbCode) = runGit(normRepo, @["merge-base", baseRef, headRef])
  let mergeBaseSha = if mbCode == 0 and mbOut.strip().len > 0: mbOut.strip() else: baseSha

  result = (
    baseRef: baseRef,
    headRef: headRef,
    mergeBaseSha: mergeBaseSha,
    resolutionMethod: resMethod,
    inferredFilterPath: inferredFilter
  )

const
  SupportedCodeExts = [".nim", ".py", ".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs", ".mts", ".cts", ".rs", ".go"]
  SourceRoots = ["src", "lib", "app", "pkg", "cmd"]
  TestRoots = ["tests", "test", "__tests__"]
  IgnoredWalkDirs = [".git", "node_modules", "__pycache__", ".pytest_cache", "target", "dist", "build", ".venv", "venv"]

proc parseCodeFile(fileName: string): tuple[isCode: bool, rawStem, ext: string] =
  let (_, stem, ext) = splitFile(fileName)
  let lowerExt = ext.toLowerAscii()
  if lowerExt in SupportedCodeExts:
    return (true, stem, lowerExt)
  return (false, stem, lowerExt)

proc stripContractSuffix(stem: string): string =
  if stem.endsWith(".contract") and stem.len > 9:
    return stem[0 ..< stem.len - 9]
  return stem

proc stripTestAffixes(rawStem: string): tuple[isTest: bool, cleanStem: string] =
  var s = rawStem
  var matched = false
  var changed = true
  while changed:
    changed = false
    for suf in [".test", ".spec", "_test", "_spec"]:
      if s.endsWith(suf):
        s = s[0 ..< s.len - suf.len]
        matched = true
        changed = true
        break
  if s.startsWith("test_"):
    s = s[5 .. ^1]
    matched = true
  elif s.startsWith("spec_"):
    s = s[5 .. ^1]
    matched = true
  if matched:
    s = stripContractSuffix(s)
  return (matched, s)

proc collectSourceModules(repoDir: string): seq[string] =
  result = @[]
  for root in SourceRoots:
    let srcDir = repoDir / root
    if not dirExists(srcDir):
      continue
    for kind, path in walkDir(srcDir):
      let entryName = path.extractFilename()
      if kind in {pcDir, pcLinkToDir}:
        if entryName notin TestRoots and entryName notin IgnoredWalkDirs and entryName notin result:
          result.add(entryName)
      elif kind in {pcFile, pcLinkToFile}:
        let (isCode, rawStem, _) = parseCodeFile(entryName)
        if not isCode:
          continue
        let (isTest, _) = stripTestAffixes(rawStem)
        if not isTest:
          let modName = stripContractSuffix(rawStem)
          if modName.len > 0 and modName notin result:
            result.add(modName)

proc matchModuleStem(modules: seq[string], candidate: string): string =
  if candidate.len == 0:
    return ""
  if candidate in modules:
    return candidate
  var best = ""
  for m in modules:
    if candidate == m or candidate.startsWith(m & "_") or candidate.startsWith(m & "-") or candidate.startsWith(m & "."):
      if m.len > best.len:
        best = m
  return best

proc isPairedTestFilename(fname, targetStem: string): bool =
  let (isCode, rawStem, _) = parseCodeFile(fname)
  if not isCode:
    return false
  let (isTest, cleanStem) = stripTestAffixes(rawStem)
  if not isTest or cleanStem.len == 0:
    return false
  return cleanStem == targetStem or
         cleanStem.startsWith(targetStem & "_") or
         cleanStem.startsWith(targetStem & "-")

proc relPathFromRepo(repoDir, fullPath: string): string =
  if fullPath.startsWith(repoDir):
    return normalizeRelPath(fullPath[repoDir.len .. ^1])
  return normalizeRelPath(relativePath(fullPath, repoDir))

proc walkTestTree(repoDir, dirPath, targetStem: string, acc: var seq[string]) =
  if not dirExists(dirPath):
    return
  for kind, path in walkDir(dirPath):
    let name = path.extractFilename()
    if kind in {pcDir, pcLinkToDir}:
      if name notin IgnoredWalkDirs and not name.startsWith("."):
        walkTestTree(repoDir, path, targetStem, acc)
    elif kind in {pcFile, pcLinkToFile}:
      if isPairedTestFilename(name, targetStem):
        let rel = relPathFromRepo(repoDir, path)
        if rel.len > 0 and rel notin acc:
          acc.add(rel)

proc classifyModuleGroup*(repoDir, filePath: string): string =
  let normPath = normalizeRelPath(filePath)
  if normPath.len == 0:
    return "root"

  let parts = normPath.split('/')
  let (isCode, rawStem, _) = parseCodeFile(parts[^1])
  let (isTestName, cleanTestStem) = if isCode: stripTestAffixes(rawStem) else: (false, "")

  if parts.len >= 2 and parts[0] in SourceRoots:
    if parts.len >= 3:
      if parts[1] notin TestRoots:
        return parts[1]
    elif isCode:
      if isTestName:
        let baseStem = stripContractSuffix(cleanTestStem)
        if baseStem.len > 0:
          let modules = collectSourceModules(repoDir)
          let matched = matchModuleStem(modules, baseStem)
          return if matched.len > 0: matched else: baseStem
      else:
        let baseStem = stripContractSuffix(rawStem)
        if baseStem.len > 0:
          return baseStem

  let inTestRoot = parts.len >= 2 and (parts[0] in TestRoots or (parts.len >= 3 and parts[0] in SourceRoots and parts[1] in TestRoots))
  if inTestRoot:
    let modules = collectSourceModules(repoDir)
    if isCode and cleanTestStem.len > 0:
      let matched = matchModuleStem(modules, cleanTestStem)
      if matched.len > 0:
        return matched
      if parts[0] in TestRoots and parts.len >= 3:
        let dirMatched = matchModuleStem(modules, parts[1])
        if dirMatched.len > 0:
          return dirMatched
      if isTestName:
        return cleanTestStem
    elif parts[0] in TestRoots and parts.len >= 3:
      let dirMatched = matchModuleStem(modules, parts[1])
      if dirMatched.len > 0:
        return dirMatched

  if parts.len == 1 and isTestName and cleanTestStem.len > 0:
    let modules = collectSourceModules(repoDir)
    let matched = matchModuleStem(modules, cleanTestStem)
    return if matched.len > 0: matched else: cleanTestStem

  if parts.len >= 3 and parts[0] == "skills":
    return "skills/" & parts[1]

  if parts.len >= 2 and parts[0] == "docs":
    return "docs"

  if parts.len >= 2:
    return parts[0]

  let (_, stem, _) = splitFile(normPath)
  if stem.len > 0:
    return stem
  return normPath

proc findPairedTests*(repoDir, filePath, moduleGroup: string): seq[string] =
  result = @[]
  let normPath = normalizeRelPath(filePath)
  let parts = normPath.split('/')
  if parts.len < 2 or parts[0] notin SourceRoots:
    return result

  let (isCode, rawStem, _) = parseCodeFile(parts[^1])
  if not isCode:
    return result
  let (isTestSelf, _) = stripTestAffixes(rawStem)
  if isTestSelf:
    return result

  let stem = stripContractSuffix(rawStem)
  if stem.len == 0:
    return result

  # 1. Co-located tests in the source file's directory (and <dir>/__tests__)
  let dirRel = parts[0 ..< ^1].join("/")
  for localDir in @[repoDir / dirRel, repoDir / dirRel / "__tests__"]:
    if dirExists(localDir):
      for kind, path in walkDir(localDir):
        if kind in {pcFile, pcLinkToFile}:
          if isPairedTestFilename(path.extractFilename(), stem):
            let rel = relPathFromRepo(repoDir, path)
            if rel.len > 0 and rel notin result:
              result.add(rel)

  # 2. Dedicated test roots (tests/, test/, __tests__/)
  for testRoot in TestRoots:
    walkTestTree(repoDir, repoDir / testRoot, stem, result)

  result.sort()

proc matchesFilterPaths*(filePath: string, filterPaths: seq[string]): bool =
  if filterPaths.len == 0:
    return true
  let normFile = normalizeRelPath(filePath)
  for rawFp in filterPaths:
    let fp = normalizeRelPath(rawFp)
    if fp.len == 0 or fp == ".":
      return true
    if normFile == fp or normFile.startsWith(fp & "/"):
      return true
  return false

proc parseDiffHeaderPaths(line: string): tuple[aPath, bPath: string] =
  # Parses: diff --git a/<path> b/<path>
  if not line.startsWith("diff --git "):
    return ("", "")
  let rest = line[11 .. ^1]
  if rest.startsWith("a/"):
    var pos = 2
    while true:
      let idx = rest.find(" b/", pos)
      if idx < 0:
        break
      let aCand = rest[2 ..< idx]
      let bCand = rest[idx + 3 .. ^1]
      if aCand == bCand:
        return (aCand, bCand)
      pos = idx + 3
    let lastIdx = rest.rfind(" b/")
    if lastIdx >= 2:
      return (rest[2 ..< lastIdx], rest[lastIdx + 3 .. ^1])
  return ("", "")

proc parseUnifiedDiff*(repoDir, diffText: string): seq[CoverageUnit] =
  result = @[]
  var hasCurrent = false
  var curFile = ""
  var curA = ""
  var curB = ""
  var curStatus = "modified"
  var curHunks: seq[string] = @[]
  var curAdded = 0
  var curRemoved = 0
  var inHunk = false

  template flushUnit() =
    if hasCurrent and curFile.len > 0:
      let normF = normalizeRelPath(curFile)
      let mg = classifyModuleGroup(repoDir, normF)
      let pt = findPairedTests(repoDir, normF, mg)
      result.add(CoverageUnit(
        file: normF,
        changeKind: curStatus,
        hunkRanges: curHunks,
        addedLines: curAdded,
        removedLines: curRemoved,
        moduleGroup: mg,
        pairedTests: pt
      ))

  for rawLine in diffText.splitLines():
    let line = rawLine.strip(leading = false, chars = {'\r'})
    if line.startsWith("diff --git "):
      flushUnit()
      hasCurrent = true
      (curA, curB) = parseDiffHeaderPaths(line)
      curFile = if curB.len > 0: curB else: curA
      curStatus = "modified"
      curHunks = @[]
      curAdded = 0
      curRemoved = 0
      inHunk = false
    elif not hasCurrent:
      continue
    elif line.startsWith("@@ "):
      inHunk = true
      let closeIdx = line.find(" @@", 3)
      let hdr = if closeIdx >= 3: line[0 .. closeIdx + 2] else: line
      curHunks.add(hdr)
    elif not inHunk:
      if line.startsWith("new file mode "):
        curStatus = "added"
      elif line.startsWith("deleted file mode "):
        curStatus = "deleted"
      elif line.startsWith("rename to "):
        curFile = line[10 .. ^1].strip()
      elif line.startsWith("--- "):
        let src = line[4 .. ^1].strip()
        if src == "/dev/null":
          curStatus = "added"
        elif src.startsWith("a/"):
          curA = src[2 .. ^1]
      elif line.startsWith("+++ "):
        let dst = line[4 .. ^1].strip()
        if dst == "/dev/null":
          curStatus = "deleted"
          if curA.len > 0:
            curFile = curA
        elif dst.startsWith("b/"):
          curB = dst[2 .. ^1]
          curFile = curB
    else:
      if line.startsWith("+"):
        inc curAdded
      elif line.startsWith("-"):
        inc curRemoved

  flushUnit()

proc hasTrackedUncommittedChanges*(repoDir: string): bool =
  let (outp, code) = runGit(repoDir, @["status", "--porcelain"])
  if code != 0:
    return false
  for rawLine in outp.splitLines():
    let line = rawLine.strip(leading = false, chars = {'\r'})
    if line.len >= 3 and not line.startsWith("??"):
      return true
  return false

proc mergeCoverageUnits(baseUnits, extraUnits: seq[CoverageUnit]): seq[CoverageUnit] =
  var byFile = initOrderedTable[string, CoverageUnit]()
  for u in baseUnits:
    byFile[u.file] = u
  for u in extraUnits:
    if byFile.hasKey(u.file):
      var existing = byFile[u.file]
      for h in u.hunkRanges:
        if h notin existing.hunkRanges:
          existing.hunkRanges.add(h)
          existing.addedLines += u.addedLines
          existing.removedLines += u.removedLines
      if u.changeKind == "deleted" or existing.changeKind == "added":
        discard
      else:
        existing.changeKind = u.changeKind
      byFile[u.file] = existing
    else:
      byFile[u.file] = u
  result = @[]
  for _, v in byFile:
    result.add(v)

proc collectDiffCoverage*(
  repoDir, mergeBaseSha, headRef: string,
  includeUncommitted: bool = false,
  filterPaths: seq[string] = @[]
): seq[CoverageUnit] =
  let normRepo = ensureGitRepo(repoDir)
  let headSha = verifyGitCommit(normRepo, headRef)
  let actualHeadSha = verifyGitCommit(normRepo, "HEAD")
  let trackedDirty = hasTrackedUncommittedChanges(normRepo)
  let effectiveUncommitted = includeUncommitted or
                             (mergeBaseSha == headSha and headSha == actualHeadSha and trackedDirty)

  const diffFlags = @["diff", "--unified=0", "--no-color", "--no-ext-diff", "--src-prefix=a/", "--dst-prefix=b/"]
  var rawUnits: seq[CoverageUnit] = @[]

  if effectiveUncommitted and headSha.len > 0 and headSha == actualHeadSha:
    # Diffing mergeBaseSha directly against working tree avoids double-counting overlapping edits
    let (diffOut, diffCode) = runGit(normRepo, diffFlags & @[mergeBaseSha])
    if diffCode != 0:
      raise newException(ValueError, "git diff failed: " & diffOut.strip())
    rawUnits = parseUnifiedDiff(normRepo, diffOut)
  else:
    let rangeArg = mergeBaseSha & "..." & headRef
    let (diffOut, diffCode) = runGit(normRepo, diffFlags & @[rangeArg])
    if diffCode != 0:
      raise newException(ValueError, "git diff failed for " & rangeArg & ": " & diffOut.strip())
    rawUnits = parseUnifiedDiff(normRepo, diffOut)
    if effectiveUncommitted:
      let (dirtyOut, dirtyCode) = runGit(normRepo, diffFlags & @["HEAD"])
      if dirtyCode != 0:
        raise newException(ValueError, "git diff HEAD failed: " & dirtyOut.strip())
      let dirtyUnits = parseUnifiedDiff(normRepo, dirtyOut)
      rawUnits = mergeCoverageUnits(rawUnits, dirtyUnits)

  result = @[]
  for u in rawUnits:
    if matchesFilterPaths(u.file, filterPaths):
      result.add(u)

  result.sort(proc(a, b: CoverageUnit): int = cmp(a.file, b.file))

proc countTextFileLines*(fullPath: string): tuple[isText: bool, lines: int] =
  if not fileExists(fullPath) or symlinkExists(fullPath):
    return (false, 0)
  try:
    let content = readFile(fullPath)
    if '\0' in content:
      return (false, 0)
    if content.len == 0:
      return (true, 0)
    var lineCount = 0
    for c in content:
      if c == '\n':
        inc lineCount
    if content[^1] != '\n':
      inc lineCount
    return (true, lineCount)
  except CatchableError:
    return (false, 0)

proc collectAuditCoverage*(repoDir: string, filterPaths: seq[string] = @[]): seq[CoverageUnit] =
  let normRepo = ensureGitRepo(repoDir)
  let (lsOut, lsCode) = runGit(normRepo, @["ls-files"])
  if lsCode != 0:
    raise newException(ValueError, "git ls-files failed: " & lsOut.strip())

  result = @[]
  for rawLine in lsOut.splitLines():
    let relPath = normalizeRelPath(rawLine.strip(leading = false, chars = {'\r'}))
    if relPath.len == 0:
      continue
    if not matchesFilterPaths(relPath, filterPaths):
      continue
    let fullPath = normRepo / relPath
    if not fileExists(fullPath):
      continue
    let (isText, lineCount) = countTextFileLines(fullPath)
    let hunks = if isText and lineCount > 0: @["1-" & $lineCount] else: @[]
    let mg = classifyModuleGroup(normRepo, relPath)
    let pt = findPairedTests(normRepo, relPath, mg)
    result.add(CoverageUnit(
      file: relPath,
      changeKind: "audited",
      hunkRanges: hunks,
      addedLines: lineCount,
      removedLines: 0,
      moduleGroup: mg,
      pairedTests: pt
    ))

  result.sort(proc(a, b: CoverageUnit): int = cmp(a.file, b.file))

proc resolveReviewStrategy*(mode: ReviewMode, requestedStrategy: string = "auto"): ReviewStrategy =
  let norm = requestedStrategy.toLowerAscii().strip()
  case norm
  of "", "auto":
    if mode == rmDiff: rsMultiLens else: rsSharded
  of "multi-lens", "multilens", "lens":
    rsMultiLens
  of "sharded", "shard", "modules":
    rsSharded
  else:
    raise newException(ValueError, "Invalid review strategy '" & requestedStrategy & "'. Valid strategies: auto, multi-lens, sharded.")

proc formatUnitsMarkdownList(units: seq[CoverageUnit]): string =
  if units.len == 0:
    return "_No files assigned in this shard._\n"
  result = "| File | Kind | Lines | Module Group | Hunks / Ranges | Paired Tests |\n"
  result &= "| :--- | :--- | :--- | :--- | :--- | :--- |\n"
  for u in units:
    let lineSummary = if u.changeKind == "audited": $u.addedLines & "L"
                      else: "+" & $u.addedLines & "/-" & $u.removedLines
    let hunksStr = if u.hunkRanges.len > 0: u.hunkRanges.join(", ") else: "-"
    let testsStr = if u.pairedTests.len > 0: u.pairedTests.join(", ") else: "-"
    result &= "| `" & u.file & "` | " & u.changeKind & " | " & lineSummary & " | `" & u.moduleGroup & "` | `" & hunksStr & "` | `" & testsStr & "` |\n"

proc buildScopeContextBlock(plan: ReviewPlan): string =
  result = "- **Review ID**: `" & plan.reviewId & "`\n"
  result &= "- **Project**: `" & plan.project & "`\n"
  result &= "- **Target Repo**: `" & plan.targetRepo & "`\n"
  result &= "- **Mode**: `" & $plan.mode & "` (`resolved_strategy`: `" & $plan.resolvedStrategy & "`)\n"
  if plan.mode == rmDiff:
    result &= "- **Base Ref**: `" & plan.baseRef & "` (method: `" & plan.baseResolutionMethod & "`)\n"
    result &= "- **Head Ref**: `" & plan.headRef & "`\n"
    result &= "- **Merge-Base SHA**: `" & plan.mergeBaseSha & "`\n"
    result &= "- **Include Uncommitted**: `" & $plan.includeUncommitted & "`\n"
  if plan.filterPaths.len > 0:
    result &= "- **Filter Paths**: `" & plan.filterPaths.join(", ") & "`\n"

proc buildWave1LensInstructions(r: ReviewerAssignment, plan: ReviewPlan): string =
  result = "### Review Mandate & Focus (" & r.lens & ")\n"
  if r.profile == "verification":
    result &= "- **Profile**: Verification & Quality Assurance (CHECKS ONLY — MUST NOT modify source files or test assertions).\n"
    result &= "- **Green-Mirage & Risk-Driven Structural Assertion Rigor**: Apply assertion rigor strictly to tests guarding real runtime behavior or wire/schema/security contracts; flag loose partial assertions (`contains`, `len > 0` without full equality), mocked/stubbed code paths pretending to test production behavior, and missing negative controls (invalid inputs, missing files, error exit codes, boundary cases). Never demand tests for non-behavioral edits or ask to tighten prose-policing tests.\n"
    result &= "- **Changeset Minimalism & Risk-Driven Testing (`prune-changeset` Checkpoint 3)**: Flag `CRIT-TEST-BLOAT` (prose-policing / tooltip tests, proof-of-edit / change-detector tests, constant-mirroring tests, mock-call echo tests, standalone per-task test files or duplicate copy-pasted harnesses instead of folding into existing `tests/test_*.*` suites, unit tests placed in heavy integration files, re-testing untouched base code, or cartesian permutation matrices replaceable by 1 representative happy + boundary/no-op + negative controls with structural equality) and `CRIT-HYGIENE-DRIFT` (ceremony/rubric/ticket tags in test names/comments), while honoring the Audit-Resolution Guard (never flag negative controls resolving prior defects or contract requirements).\n"
    result &= "- **Empirical Verification**: Execute the project's test suite, compiler checks, and reproduction commands directly inside `" & plan.targetRepo & "`, recording exact commands and outputs.\n"
  else:
    result &= "- **Profile**: Investigation & Review (READ-ONLY — MUST NOT modify source files, create Vine strands, or run `vine submit`/`vine weave`).\n"
    case r.roleSlug
    of "reviewer-systems":
      result &= "- **Systems, Contracts, Pillar 6 Anti-Heuristic, Module Cohesion & `prune-changeset` Focus**: Verify Two-Point Diff completeness (Provider + live Consumer wiring; reject shelfware), holistic integration (no silent mock fallbacks or stubs), aggressive replacement purge (no dead legacy fallbacks), **Pillar 6 Anti-Heuristic & Non-Arbitrary Decision Logic** (zero arbitrary 'sufficiency' thresholds, magic count/score/hop cutoffs, word/substring control-flow branches, canned templates, or static word-blacklist pseudo-gates), **Module Cohesion** (flag `CRIT-MONOLITH-ACCRETION` when new lifecycles are appended onto multi-concern files, and flag multi-lifecycle monoliths mixing 2+ unrelated lifecycles, V1/V2 coexistence where superseded legacy code lives alongside its replacement, and generic grab-bag modules like `utils`/`helpers`/`common`/`misc` as sowable split/cleanup seeds via `garden plant`), and **`prune-changeset` Minimalism Lenses** (compare against 1–2 base siblings for `CRIT-INVENTED-PATTERN`, run the 4-step hunk necessity check honoring the Audit-Resolution Guard for `CRIT-UNNECESSARY-HUNK`, and flag extra pre-locks, hot-path no-op logs, or redundant intermediate wrappers as `CRIT-SIDE-EFFECT-BLOAT`).\n"
    of "reviewer-runtime":
      result &= "- **Runtime, Concurrency & Failure-Mode Focus**: Trace real execution paths for unhandled exceptions, swallowed errors (`catch: discard`), process/shell quoting safety, path traversal or normalization edge cases, cross-platform behavior (macOS/Linux/Windows), resource cleanup, and concurrency/race conditions.\n"
    of "reviewer-security":
      result &= "- **Security, Input Validation & Boundary Focus**: Audit trust boundaries, path canonicalization, CLI/config parsing, shell escaping, empty/zero/max inputs, and fail-fast error codes.\n"
    of "reviewer-api-purge":
      result &= "- **API Surface, Ergonomics, Replacement-Purge, Module Cohesion & `prune-changeset` Focus**: Inspect exported interfaces, documentation parity, CLI help/flag coverage, removal of obsolete code, **Module Cohesion & Structural Cleanup** (flag multi-lifecycle monoliths mixing 2+ unrelated lifecycles, V1/V2 coexistence where superseded legacy code lives alongside its replacement, and generic grab-bag modules like `utils`/`helpers`/`common`/`misc` as sowable split/cleanup seeds via `garden plant`), and **`prune-changeset` Minimalism & Hygiene** (flag speculative flags/exports failing the 4-step hunk necessity check as `CRIT-UNNECESSARY-HUNK`, single-use wrapper/factory abstractions absent from base siblings as `CRIT-INVENTED-PATTERN`, and ceremony/rubric tags or stale descriptions as `CRIT-HYGIENE-DRIFT`, honoring the Audit-Resolution Guard).\n"
    else:
      result &= "- **Module Shard Deep Audit & Cohesion Focus**: Inspect every file and paired test in your assigned disjoint module group(s) for contract correctness, Two-Point Diff wiring, runtime failure modes, dead code carcasses, Green Mirages, **Pillar 6 Anti-Heuristic compliance**, and **Structural Modularization & Cohesion** (explicitly flag multi-lifecycle monoliths mixing 2+ unrelated lifecycles, V1/V2 coexistence where superseded legacy code lives alongside its replacement, and generic grab-bag modules like `utils`/`helpers`/`common`/`misc` as sowable split/cleanup seeds via `garden plant`).\n"

  result &= "\n### Grounding Commands\n```bash\n"
  result &= "cd \"" & plan.targetRepo & "\"\n"
  if plan.mode == rmDiff:
    var fileArgs = ""
    for u in r.units:
      fileArgs &= " " & quoteShell(u.file)
    result &= "git diff " & quoteShell(plan.mergeBaseSha & "..." & plan.headRef) & " --" & fileArgs & "\n"
    if plan.includeUncommitted:
      result &= "git diff HEAD --" & fileArgs & "\n"
  else:
    result &= "git status --short\n"
  result &= "```\n\n"
  result &= "### Assigned Coverage Units (" & $r.units.len & " file(s))\n"
  result &= formatUnitsMarkdownList(r.units) & "\n"
  result &= "### Finding Reporting Schema (Fed to Wave 2 Meta-Reviewer @" & plan.wave2MetaReviewer.name & ")\n"
  result &= "Every finding MUST cite verified tool evidence (no speculative nitpicks):\n"
  result &= "- `FINDING_ID`: e.g. `F-" & r.roleSlug & "-01`\n"
  result &= "- `SEVERITY`: `CRIT | HIGH | MED | LOW`\n"
  result &= "- `LOCATION`: `<file>:<line>` (`<symbol>`)\n"
  result &= "- `EVIDENCE`: Exact quoted code / git diff hunk / observed command output\n"
  result &= "- `REACHABILITY`: Live caller chain from CLI/runtime entrypoint\n"
  result &= "- `PROPOSED_FIX`: Minimal, non-heuristic surgical fix\n"

proc buildWave2Instructions(plan: ReviewPlan): string =
  result = "### Wave 1 Discovery Roster to Triage\n"
  for r in plan.wave1Reviewers:
    result &= "- **@" & r.name & "** (" & r.role & " — `" & r.lens & "`, " & $r.units.len & " file(s))\n"
  result &= "\n### Mandatory 5 Empirical Triage Gates (Adversarial Meta-Review)\n"
  result &= "You MUST evaluate EVERY Wave 1 finding empirically against the live codebase (`read_file`, `git`, test runs) before rendering a disposition:\n"
  result &= "1. **`Gate 1` — Existing-Code Ground-Truth Check (Anti-Hallucination)**: Verify every cited file, line number, symbol signature, and control flow literally exists as claimed. Drop any finding built on misread or hallucinated behavior.\n"
  result &= "2. **`Gate 2` — Live Call-Graph & Reachability Proof (Anti-Dead-Code Hypothetical)**: Trace callers from live entrypoints to verify the alleged defect is actually reachable under real inputs and active execution paths.\n"
  result &= "3. **`Gate 3` — Realistic Scale & Physical Bounds Check (Anti-Sci-Fi Nit)**: Evaluate failure scenarios against real system bounds, cardinality, and operational constraints; reject implausible sci-fi edge cases.\n"
  result &= "4. **`Gate 4` — Minimal-Fix, Zero-API-Creep, Module Cohesion & `prune-changeset` Minimalism Check (Anti-Bloat)**: Reject speculative abstractions, over-engineered wrappers, generic grab-bag modules (`utils`/`helpers`/`common`/`misc` without an existing repo convention), or unrequested public API growth (`CRIT-CONVOLUTED-BLOAT`), and symmetrically reject appending new lifecycles onto multi-concern files (`CRIT-MONOLITH-ACCRETION`; explicit non-contradiction boundary: extracting a cohesive sibling submodule from a multi-lifecycle file is required and never misflagged as `CRIT-CONVOLUTED-BLOAT`). Enforce the smallest surgical fix aligned with the 5 `prune-changeset` Minimalism Lenses (compare 1–2 base siblings for `CRIT-INVENTED-PATTERN`, 4-step hunk necessity for `CRIT-UNNECESSARY-HUNK`, zero extra pre-locks/hot-path logs/intermediate wrappers for `CRIT-SIDE-EFFECT-BLOAT`, Risk-Driven Testing with zero non-behavioral or prose-policing/proof-of-edit/constant-mirroring/mock-call echo tests and existing test-suite folding for `CRIT-TEST-BLOAT`, ceremony-tag/explicit-staging hygiene for `CRIT-HYGIENE-DRIFT`) while strictly honoring the **Audit-Resolution Guard** (inspect prior `vine audit` rejections, `--seal` paths, locked `frame-problem` packets, and PR comments via `gh api` first so fixes and negative controls resolving prior defects are never dropped as bloat).\n"
  result &= "5. **`Gate 5` — First, Do No Harm & Pillar 6 Anti-Heuristic Check (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`)**: Confirm proposed fixes introduce zero regressions, preserve backwards compatibility/invariants, and NEVER introduce arbitrary 'sufficiency' cutoffs, magic count/score/hop thresholds, word/substring control-flow matching, canned templates, or word-blacklist pseudo-gates.\n\n"
  result &= "### Mandatory 4-Bucket Disposition Scorecard\n"
  result &= "Classify every Wave 1 finding into exactly ONE bucket:\n"
  result &= "- `KEEP_HIGH_VALUE` — Passed Gates 1–5 empirically; actionable real defect.\n"
  result &= "- `REWRITE_FIX` — Real defect confirmed by Gates 1–3, but Wave 1 fix violated Gate 4 or Gate 5; rewritten to minimal non-heuristic surgical fix.\n"
  result &= "- `DROP_FALSE_POSITIVE` — Failed Gate 1 or Gate 2 (hallucinated, unreachable, or contradicted by live code/tests).\n"
  result &= "- `DROP_BLOAT` — Failed Gate 3 or Gate 4 (sci-fi nit, stylistic preference, or unnecessary API/abstraction bloat).\n\n"
  result &= "### Sowing Ratified Fixes\n"
  result &= "Emit exact seed commands for every `KEEP_HIGH_VALUE` and `REWRITE_FIX` defect:\n"
  result &= "```bash\n"
  result &= "garden review --sow \"<concise defect title>\" --project-dir \"" & plan.targetRepo & "\"\n"
  result &= "```\n"

proc renderReviewerPrompt(r: ReviewerAssignment, plan: ReviewPlan, harness: string, hooks: ReviewHooks): string =
  let tagsStr = plan.project & ",review," & r.roleSlug
  let isTier1 = if not hooks.isTier1Harness.isNil: hooks.isTier1Harness(harness)
                else: false

  result = "# Garden Review Bootstrap: " & r.persona & " (@" & r.name & ")\n\n"
  result &= "You are **" & r.persona & "**, serving as **" & r.role & "** in **Wave " & $r.wave & "** of review `" & plan.reviewId & "` for project **" & plan.project & "**.\n\n"
  result &= "### 1. Identity & Scope\n"
  result &= "- **Unique Listener ID (agent_id)**: `" & r.name & "`\n"
  result &= "- **Role**: " & r.role & " (routable via `@" & r.roleSlug & "`)\n"
  result &= "- **Wave**: `Wave " & $r.wave & "`\n"
  result &= "- **Lens / Focus**: " & r.lens & "\n"
  result &= "- **Orchestrator**: `@" & plan.orchestrator & "`\n"
  result &= buildScopeContextBlock(plan) & "\n"

  result &= "### 2. Immediate Onboarding Actions (FIRST TURN EXECUTION)\n"
  result &= "```bash\n"
  result &= "cd \"" & plan.targetRepo & "\"\n"
  result &= "export RHIZO_AGENT_ID=\"" & r.name & "\"\n"
  result &= "export RHIZO_AGENT_NAME=\"" & r.name & "\"\n"
  result &= "rhizo open \"" & r.name & "\" \"" & tagsStr & "\"\n"
  result &= "rhizo send --to \"" & plan.orchestrator & "\" --subject \"WORKER_READY\" --body \"Reviewer @" & r.name & " (" & r.role & ") ready for Wave " & $r.wave & " review " & plan.reviewId & ".\"\n"
  if not isTier1:
    result &= "rhizo listen \"" & r.name & "\"\n"
  result &= "```\n\n"

  if r.wave == 1:
    result &= buildWave1LensInstructions(r, plan)
  else:
    result &= buildWave2Instructions(plan)

  result &= "\n### Report Completion\n"
  result &= "Deliver your empirical report to `@" & plan.orchestrator & "` via:\n"
  result &= "```bash\n"
  result &= "rhizo send --from \"" & r.name & "\" --to \"" & plan.orchestrator & "\" --subject \"REVIEW_WAVE" & $r.wave & "_REPORT: " & plan.reviewId & "\" --body \"<structured report>\"\n"
  if not isTier1:
    result &= "rhizo listen \"" & r.name & "\"\n"
  result &= "```\n"

proc renderReviewerSubagentBrief(r: ReviewerAssignment, plan: ReviewPlan): string =
  let tagsStr = plan.project & ",review," & r.roleSlug
  let taskTag = plan.reviewId & "-" & r.roleSlug

  result = "# Subagent Review Brief: " & r.persona & " (@" & r.name & " - " & r.role & ")\n\n"
  result &= "You are **" & r.persona & "**, operating as a task-scoped, drillable subagent reviewer (1:1 Fresh Subagent Per Task) (**" & r.role & "**) in **Wave " & $r.wave & "** for project **" & plan.project & "**.\n\n"
  result &= "### 1. Identity & Fresh Subagent Per Task Discipline\n"
  result &= "- **Agent Name**: `" & r.name & "` (routable via `@" & r.roleSlug & "`)\n"
  result &= "- **Wave**: `Wave " & $r.wave & "` | **Lens**: " & r.lens & "\n"
  result &= "- **Orchestrator**: `@" & plan.orchestrator & "`\n"
  result &= "- **Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene)**: This subagent session is spawned fresh for THIS single review assignment (`" & taskTag & "`) only. Never reuse or recycle a subagent across different tasks, lenses, or reviews. `send_message` is used ONLY for same-task follow-ups. Once your review report is delivered, close this handle with `rhizo close " & r.name & "`.\n"
  result &= buildScopeContextBlock(plan) & "\n"

  result &= "Because subagent shells do not persist environment variables across commands, pass `--agent \"" & r.name & "\"` in subsequent commands:\n"
  result &= "```bash\n"
  result &= "cd \"" & plan.targetRepo & "\"\n"
  result &= "rhizo open \"" & r.name & "\" \"" & tagsStr & "\"\n"
  result &= "```\n\n"

  if r.wave == 1:
    result &= buildWave1LensInstructions(r, plan)
  else:
    result &= buildWave2Instructions(plan)

  result &= "\n### Cleanup & Return Envelope\n"
  result &= "After sending findings to `@" & plan.orchestrator & "` (`rhizo send --from \"" & r.name & "\" --to \"" & plan.orchestrator & "\" ...`), close your session handle:\n"
  result &= "```bash\n"
  result &= "rhizo close " & r.name & "\n"
  result &= "```\n"
  result &= "```text\n"
  result &= "STATUS: COMPLETED\n"
  result &= "AGENT: " & r.name & "\n"
  result &= "REVIEW_ID: " & plan.reviewId & "\n"
  result &= "WAVE: " & $r.wave & "\n"
  if r.wave == 1:
    result &= "LENS: " & r.lens & "\n"
    result &= "FILES_INSPECTED: <comma_separated_list>\n"
    result &= "FINDINGS_COUNT: <int>\n"
  else:
    result &= "KEEP_HIGH_VALUE: <count_and_ids>\n"
    result &= "REWRITE_FIX: <count_and_ids>\n"
    result &= "DROP_FALSE_POSITIVE: <count_and_ids>\n"
    result &= "DROP_BLOAT: <count_and_ids>\n"
    result &= "SOW_COMMANDS: <commands_or_none>\n"
  result &= "VERIFICATION_EVIDENCE: <exact_commands_and_file_line_citations>\n"
  result &= "```\n"

type
  ModuleGroupRollupEntry = object
    group: string
    fileCount: int
    addedLines: int
    removedLines: int
    pairedTests: seq[string]
    changeKinds: seq[string]

proc collectModuleGroupStats(units: seq[CoverageUnit]): seq[ModuleGroupRollupEntry] =
  var byGroup = initTable[string, ModuleGroupRollupEntry]()
  for u in units:
    let g = if u.moduleGroup.len > 0: u.moduleGroup else: "root"
    var entry = if byGroup.hasKey(g): byGroup[g] else: ModuleGroupRollupEntry(group: g)
    inc entry.fileCount
    entry.addedLines += u.addedLines
    entry.removedLines += u.removedLines
    for pt in u.pairedTests:
      if pt.len > 0 and pt notin entry.pairedTests:
        entry.pairedTests.add(pt)
    if u.changeKind.len > 0 and u.changeKind notin entry.changeKinds:
      entry.changeKinds.add(u.changeKind)
    byGroup[g] = entry

  var groupNames: seq[string] = @[]
  for k in byGroup.keys:
    groupNames.add(k)
  groupNames.sort()

  result = @[]
  for g in groupNames:
    var entry = byGroup[g]
    entry.pairedTests.sort()
    entry.changeKinds.sort()
    result.add(entry)

proc formatModuleGroupRollup(units: seq[CoverageUnit]): string =
  let stats = collectModuleGroupStats(units)
  if stats.len == 0:
    return "_No coverage units._\n"
  result = "| Module Group | Files | Lines (+Add/-Del) | Paired Tests | Change Kinds |\n"
  result &= "| :--- | :--- | :--- | :--- | :--- |\n"
  for entry in stats:
    let linesStr = "+" & $entry.addedLines & "/-" & $entry.removedLines
    let testsStr = if entry.pairedTests.len > 0: $entry.pairedTests.len & " (`" & entry.pairedTests.join(", ") & "`)"
                   else: "0"
    let kindsStr = if entry.changeKinds.len > 0: "`" & entry.changeKinds.join(", ") & "`" else: "-"
    result &= "| `" & entry.group & "` | " & $entry.fileCount & " | " & linesStr & " | " & testsStr & " | " & kindsStr & " |\n"

proc formatDiffGroupGraph(plan: ReviewPlan): string =
  let stats = collectModuleGroupStats(plan.coverageUnits)
  let rootLabel = ((if plan.project.len > 0: plan.project else: "review") & " (" & $plan.mode & ")").replace("\"", "'")
  result = "```mermaid\nflowchart LR\n"
  result &= "    Root[\"" & rootLabel & "\"]\n"
  for idx, entry in stats:
    let nodeId = "G" & $idx
    let label = (entry.group & " (" & $entry.fileCount & " file(s), +" & $entry.addedLines & "/-" & $entry.removedLines & ", " & $entry.pairedTests.len & " paired test(s))").replace("\"", "'")
    result &= "    " & nodeId & "[\"" & label & "\"]\n"
    result &= "    Root --> " & nodeId & "\n"
  result &= "```\n"

proc buildReviewReportMarkdown*(plan: ReviewPlan, includeGraph: bool = false): string =
  result = "# Garden Two-Wave Review Report: `" & plan.reviewId & "`\n\n"
  result &= "- **Project**: `" & plan.project & "`\n"
  result &= "- **Target Repo**: `" & plan.targetRepo & "`\n"
  result &= "- **Orchestrator**: `@" & plan.orchestrator & "`\n"
  result &= "- **Mode**: `" & $plan.mode & "`\n"
  result &= "- **Strategy**: `" & $plan.resolvedStrategy & "` (requested: `" & $plan.strategy & "`)\n"
  result &= "- **Execution Mode**: `" & plan.executionMode & "`\n"
  if plan.mode == rmDiff:
    result &= "- **Diff Range**: `" & plan.baseRef & "` .. `" & plan.headRef & "` (merge-base `" & plan.mergeBaseSha & "`, resolution: `" & plan.baseResolutionMethod & "`, uncommitted: `" & $plan.includeUncommitted & "`)\n"
  if plan.filterPaths.len > 0:
    result &= "- **Filter Paths**: `" & plan.filterPaths.join(", ") & "`\n"
  result &= "\n## Module Group Rollup\n\n"
  result &= formatModuleGroupRollup(plan.coverageUnits)
  if plan.includeGraph or includeGraph:
    result &= "\n## Diff Group Graph\n\n"
    result &= formatDiffGroupGraph(plan)
  result &= "\n## Coverage Matrix (" & $plan.coverageUnits.len & " file(s))\n\n"
  result &= formatUnitsMarkdownList(plan.coverageUnits) & "\n"

  result &= "## Wave 1: Discovery Reviewers\n\n"
  for idx, r in plan.wave1Reviewers:
    result &= "### " & $(idx + 1) & ". @" & r.name & " — " & r.role & "\n"
    result &= "- **Persona**: " & r.persona & "\n"
    result &= "- **Role Slug**: `" & r.roleSlug & "` (`profile`: `" & r.profile & "`)\n"
    result &= "- **Lens**: " & r.lens & "\n"
    result &= "- **Assigned Files**: " & $r.units.len & "\n"
    result &= "- **Prompt Card**: `" & r.filePath & "`\n"
    result &= "- **Subagent Brief**: `" & r.subagentFilePath & "`\n\n"

  result &= "## Wave 2: Adversarial Meta-Reviewer (5-Gate Empirical Triage)\n\n"
  let m = plan.wave2MetaReviewer
  result &= "- **Agent**: `@" & m.name & "` (" & m.persona & " — " & m.role & ")\n"
  result &= "- **Prompt Card**: `" & m.filePath & "`\n"
  result &= "- **Subagent Brief**: `" & m.subagentFilePath & "`\n\n"
  result &= "### Empirical Triage Gates\n"
  result &= "- `Gate 1` — Existing-Code Ground-Truth Check (Anti-Hallucination)\n"
  result &= "- `Gate 2` — Live Call-Graph & Reachability Proof (Anti-Dead-Code Hypothetical)\n"
  result &= "- `Gate 3` — Realistic Scale & Physical Bounds Check (Anti-Sci-Fi Nit)\n"
  result &= "- `Gate 4` — Minimal-Fix, Zero-API-Creep, Module Cohesion (`CRIT-MONOLITH-ACCRETION` vs `CRIT-CONVOLUTED-BLOAT`) & `prune-changeset` Minimalism Check (5 Lenses + Audit-Resolution Guard)\n"
  result &= "- `Gate 5` — First, Do No Harm & Pillar 6 Anti-Heuristic Check (`CRIT-HEURISTIC-HANDWAVE` / `CRIT-HEURISTIC-SPEC`)\n\n"

  result &= "## 4-Bucket Disposition Scorecard\n\n"
  result &= "### `KEEP_HIGH_VALUE`\n- _Pending Wave 2 triage._\n\n"
  result &= "### `REWRITE_FIX`\n- _Pending Wave 2 triage._\n\n"
  result &= "### `DROP_FALSE_POSITIVE`\n- _Pending Wave 2 triage._\n\n"
  result &= "### `DROP_BLOAT`\n- _Pending Wave 2 triage._\n\n"

  if plan.sownSeeds.len > 0:
    result &= "## Sown Remediation Seeds\n\n"
    for s in plan.sownSeeds:
      result &= "- `" & s.id & "`: " & s.title & " (season: `" & s.season & "`, sunlight: `" & s.sunlight & "`, tags: `" & s.tags.join(",") & "`)\n"
    result &= "\n"

proc coverageUnitToJson*(u: CoverageUnit): JsonNode =
  result = %*{
    "file": u.file,
    "change_kind": u.changeKind,
    "hunk_ranges": u.hunkRanges,
    "added_lines": u.addedLines,
    "removed_lines": u.removedLines,
    "module_group": u.moduleGroup,
    "paired_tests": u.pairedTests
  }

proc reviewerToJson*(r: ReviewerAssignment): JsonNode =
  var jUnits = newJArray()
  for u in r.units:
    jUnits.add(coverageUnitToJson(u))
  result = %*{
    "name": r.name,
    "persona": r.persona,
    "role": r.role,
    "role_slug": r.roleSlug,
    "lens": r.lens,
    "profile": r.profile,
    "wave": r.wave,
    "units": jUnits,
    "prompt": r.prompt,
    "subagent_brief": r.subagentBrief,
    "subagent_role": r.persona & " - " & r.role & " (@" & r.name & ")",
    "file_path": r.filePath,
    "subagent_file_path": r.subagentFilePath,
    "tmux_command": r.tmuxCommand
  }

proc planToJson*(plan: ReviewPlan): JsonNode =
  var jCov = newJArray()
  for u in plan.coverageUnits:
    jCov.add(coverageUnitToJson(u))
  var jW1 = newJArray()
  for r in plan.wave1Reviewers:
    jW1.add(reviewerToJson(r))
  var jSeeds = newJArray()
  for s in plan.sownSeeds:
    jSeeds.add(s.toJson())

  result = %*{
    "review_id": plan.reviewId,
    "project": plan.project,
    "target_repo": plan.targetRepo,
    "orchestrator": plan.orchestrator,
    "mode": $plan.mode,
    "strategy": $plan.strategy,
    "resolved_strategy": $plan.resolvedStrategy,
    "execution_mode": plan.executionMode,
    "recommended_execution_mode": plan.recommendedExecutionMode,
    "supports_drillable_subagents": plan.supportsDrillableSubagents,
    "supports_tmux": plan.supportsTmux,
    "base_ref": plan.baseRef,
    "head_ref": plan.headRef,
    "merge_base_sha": plan.mergeBaseSha,
    "base_resolution_method": plan.baseResolutionMethod,
    "include_uncommitted": plan.includeUncommitted,
    "include_graph": plan.includeGraph,
    "filter_paths": plan.filterPaths,
    "coverage_units": jCov,
    "wave1_reviewers": jW1,
    "wave2_meta_reviewer": (if plan.wave2MetaReviewer.name.len > 0: reviewerToJson(plan.wave2MetaReviewer) else: newJNull()),
    "temp_dir": plan.tempDir,
    "report_template_path": plan.reportTemplatePath,
    "written_report_path": plan.writtenReportPath,
    "sown_seeds": jSeeds
  }

proc allocateMultiLensReviewers(
  project: string,
  coverageUnits: seq[CoverageUnit],
  reviewerCount: int,
  usedNames: var seq[string],
  hooks: ReviewHooks
): seq[ReviewerAssignment] =
  type LensDef = tuple[role, roleSlug, lens, profile, personaKind: string]
  const
    LensSystems: LensDef = (
      "Systems, Contracts & Anti-Heuristic Reviewer",
      "reviewer-systems",
      "Systems, Contracts & Pillar 6 Anti-Heuristic Lens",
      "investigation",
      "architect"
    )
    LensRuntime: LensDef = (
      "Runtime, Concurrency & Failure-Mode Reviewer",
      "reviewer-runtime",
      "Runtime, Concurrency & Failure-Mode Lens",
      "investigation",
      "investigator"
    )
    LensVerification: LensDef = (
      "Green-Mirage & Assertion Rigor Verifier",
      "reviewer-verification",
      "Green-Mirage & Assertion Rigor Verifier Lens",
      "verification",
      "verifier"
    )
    LensSecurity: LensDef = (
      "Security, Input Validation & Boundary Reviewer",
      "reviewer-security",
      "Security, Input Validation & Boundary Lens",
      "investigation",
      "auditor"
    )
    LensApiPurge: LensDef = (
      "API Surface, Ergonomics & Replacement-Purge Reviewer",
      "reviewer-api-purge",
      "API Surface, Ergonomics & Replacement-Purge Lens",
      "investigation",
      "architect"
    )

  var defs: seq[LensDef] = @[]
  if reviewerCount == 1:
    defs.add(LensSystems)
  elif reviewerCount == 2:
    defs.add(LensSystems)
    defs.add(LensVerification)
  else:
    defs.add(LensSystems)
    defs.add(LensRuntime)
    defs.add(LensVerification)
    let extras = @[LensSecurity, LensApiPurge]
    for i in 3 ..< reviewerCount:
      let baseDef = extras[(i - 3) mod extras.len]
      let suffix = if (i - 3) >= extras.len: "-" & $(i + 1) else: ""
      defs.add((
        baseDef.role,
        baseDef.roleSlug & suffix,
        baseDef.lens,
        baseDef.profile,
        baseDef.personaKind
      ))

  result = @[]
  for d in defs:
    let codename = allocateUniqueCodename(project, d.roleSlug, usedNames)
    let persona = if not hooks.pickWhimsicalPersona.isNil: hooks.pickWhimsicalPersona(d.personaKind, project)
                  else: d.roleSlug
    result.add(ReviewerAssignment(
      name: codename,
      persona: persona,
      role: d.role,
      roleSlug: d.roleSlug,
      lens: d.lens,
      profile: d.profile,
      wave: 1,
      units: coverageUnits
    ))

proc allocateShardedReviewers(
  project: string,
  coverageUnits: seq[CoverageUnit],
  reviewerCount: int,
  usedNames: var seq[string],
  hooks: ReviewHooks
): seq[ReviewerAssignment] =
  var grouped = initOrderedTable[string, seq[CoverageUnit]]()
  var groupWeights = initOrderedTable[string, int]()
  for u in coverageUnits:
    if not grouped.hasKey(u.moduleGroup):
      grouped[u.moduleGroup] = @[]
      groupWeights[u.moduleGroup] = 0
    grouped[u.moduleGroup].add(u)
    groupWeights[u.moduleGroup] = groupWeights[u.moduleGroup] + max(1, u.addedLines + u.removedLines)

  var groupNames: seq[string] = @[]
  for k in grouped.keys:
    groupNames.add(k)

  result = @[]
  if reviewerCount == 1:
    let codename = allocateUniqueCodename(project, "reviewer-shard-1", usedNames)
    let persona = if not hooks.pickWhimsicalPersona.isNil: hooks.pickWhimsicalPersona("architect", project)
                  else: "reviewer-shard-1"
    result.add(ReviewerAssignment(
      name: codename,
      persona: persona,
      role: "Full-Scope Module & Verification Reviewer",
      roleSlug: "reviewer-shard-1",
      lens: "Module Shard (" & groupNames.join(", ") & ") + Test Verification",
      profile: "investigation",
      wave: 1,
      units: coverageUnits
    ))
    return result

  let shardCount = reviewerCount - 1
  var shardUnits = newSeq[seq[CoverageUnit]](shardCount)
  var shardGroups = newSeq[seq[string]](shardCount)
  var shardWeights = newSeq[int](shardCount)

  # Deterministic balanced partitioning across disjoint module groups
  for gName in groupNames:
    var bestIdx = 0
    for sIdx in 1 ..< shardCount:
      if shardWeights[sIdx] < shardWeights[bestIdx]:
        bestIdx = sIdx
    shardGroups[bestIdx].add(gName)
    shardWeights[bestIdx] += groupWeights[gName]
    for u in grouped[gName]:
      shardUnits[bestIdx].add(u)

  for sIdx in 0 ..< shardCount:
    let slug = "reviewer-shard-" & $(sIdx + 1)
    let codename = allocateUniqueCodename(project, slug, usedNames)
    let persona = if not hooks.pickWhimsicalPersona.isNil: hooks.pickWhimsicalPersona("architect", project)
                  else: slug
    let lensDesc = if shardGroups[sIdx].len > 0: "Module Shard (" & shardGroups[sIdx].join(", ") & ")"
                   else: "Module Shard (unassigned / overflow)"
    result.add(ReviewerAssignment(
      name: codename,
      persona: persona,
      role: "Module Shard " & $(sIdx + 1) & " Reviewer",
      roleSlug: slug,
      lens: lensDesc,
      profile: "investigation",
      wave: 1,
      units: shardUnits[sIdx]
    ))

  # Final reviewer is always the repo-wide Green-Mirage & Assertion Rigor Verifier
  let verName = allocateUniqueCodename(project, "reviewer-verification", usedNames)
  let verPersona = if not hooks.pickWhimsicalPersona.isNil: hooks.pickWhimsicalPersona("verifier", project)
                   else: "reviewer-verification"
  result.add(ReviewerAssignment(
    name: verName,
    persona: verPersona,
    role: "Green-Mirage & Assertion Rigor Verifier",
    roleSlug: "reviewer-verification",
    lens: "Green-Mirage & Assertion Rigor Verifier Lens",
    profile: "verification",
    wave: 1,
    units: coverageUnits
  ))

proc buildReviewPlan*(
  projectDir: string = "",
  optProject: string = "",
  optOrchAgent: string = "",
  optHarness: string = "",
  optMode: string = "",
  optSubagent: bool = false,
  optTmux: bool = false,
  forcePrompts: bool = false,
  mode: ReviewMode = rmDiff,
  requestedStrategy: string = "auto",
  reviewerCount: int = 3,
  explicitBase: string = "",
  explicitHead: string = "HEAD",
  positionalTarget: string = "",
  includeUncommitted: bool = false,
  includeGraph: bool = false,
  filterPaths: seq[string] = @[],
  writePath: string = "",
  sownSeeds: seq[Seed] = @[],
  hooks: ReviewHooks = ReviewHooks()
): ReviewPlan =
  if reviewerCount < 1:
    raise newException(ValueError, "Reviewer count must be at least 1 (got " & $reviewerCount & ")")

  let resolvedStrategy = resolveReviewStrategy(mode, requestedStrategy)
  let rawRoot = if projectDir.strip().len > 0: projectDir.strip() else: findProjectRoot()
  let normRoot = ensureGitRepo(rawRoot)

  var defaults = (project: "", targetRepo: normRoot, orchestrator: "", executionMode: "auto")
  if not hooks.loadProjectDefaults.isNil:
    defaults = hooks.loadProjectDefaults(normRoot, optOrchAgent, optProject)

  let projName = if optProject.strip().len > 0: optProject.strip().toLowerAscii().replace(" ", "-")
                 elif defaults.project.len > 0: defaults.project
                 else: normRoot.lastPathPart.toLowerAscii().replace(" ", "-")

  var orch = if optOrchAgent.strip().len > 0: optOrchAgent.strip()
             elif defaults.orchestrator.len > 0: defaults.orchestrator
             else: ""
  if orch.len == 0 and not hooks.discoverOrchestrator.isNil:
    orch = hooks.discoverOrchestrator(projName, optOrchAgent)
  if orch.len == 0:
    orch = "orchestrator"

  let effectiveHarness = if optHarness.strip().len > 0: optHarness.strip()
                         elif not hooks.detectCurrentHarness.isNil: hooks.detectCurrentHarness()
                         else: "Generic CLI"
  let supportsSubagents = if not hooks.supportsDrillableSubagents.isNil: hooks.supportsDrillableSubagents(effectiveHarness)
                          else: false
  let supportsTmux = if not hooks.supportsTmuxFactory.isNil: hooks.supportsTmuxFactory(effectiveHarness)
                     else: false

  let normOptMode = optMode.toLowerAscii().strip()
  if normOptMode.len > 0 and normOptMode notin ["auto", "subagent", "subagents", "tmux", "prompt", "prompts", "cards"]:
    raise newException(ValueError, "Invalid execution mode '" & optMode & "'. Valid modes: auto, subagents, tmux, prompts.")

  let cfgMode = if normOptMode.len > 0: normOptMode else: defaults.executionMode
  let execMode = if not hooks.resolveExecutionMode.isNil:
                   hooks.resolveExecutionMode(effectiveHarness, cfgMode, forcePrompts, optSubagent, optTmux)
                 elif forcePrompts: "prompts"
                 elif optSubagent: "subagents"
                 elif optTmux: "tmux"
                 else: "prompts"
  let recExecMode = if not hooks.resolveExecutionMode.isNil:
                      hooks.resolveExecutionMode(effectiveHarness, defaults.executionMode, false, false, false)
                    else: "prompts"

  var effectiveFilters = filterPaths
  var baseRef = ""
  var headRef = explicitHead
  var mergeBaseSha = ""
  var resMethod = ""
  var coverage: seq[CoverageUnit] = @[]
  var effectiveUncommitted = includeUncommitted

  if mode == rmDiff:
    let baseInfo = resolveDiffBase(normRoot, explicitBase, explicitHead, positionalTarget)
    baseRef = baseInfo.baseRef
    headRef = baseInfo.headRef
    mergeBaseSha = baseInfo.mergeBaseSha
    resMethod = baseInfo.resolutionMethod
    if baseInfo.inferredFilterPath.len > 0 and baseInfo.inferredFilterPath notin effectiveFilters:
      effectiveFilters.add(baseInfo.inferredFilterPath)

    let headSha = verifyGitCommit(normRoot, headRef)
    let actualHeadSha = verifyGitCommit(normRoot, "HEAD")
    effectiveUncommitted = includeUncommitted or
                           (mergeBaseSha == headSha and headSha == actualHeadSha and hasTrackedUncommittedChanges(normRoot))
    coverage = collectDiffCoverage(normRoot, mergeBaseSha, headRef, includeUncommitted, effectiveFilters)
    if coverage.len == 0:
      raise newException(
        ValueError,
        "No diff changes found between '" & baseRef & "' (" & mergeBaseSha & ") and '" & headRef & "'" &
        (if effectiveFilters.len > 0: " matching path filter [" & effectiveFilters.join(", ") & "]" else: "") &
        ". Re-run with '--uncommitted' for working-tree edits or '--audit' for a full codebase audit."
      )
  else:
    if positionalTarget.strip().len > 0:
      let targetRel = normalizeRelPath(positionalTarget)
      if targetRel.len > 0 and targetRel != "." and targetRel notin effectiveFilters:
        effectiveFilters.add(targetRel)
    coverage = collectAuditCoverage(normRoot, effectiveFilters)
    if coverage.len == 0:
      raise newException(
        ValueError,
        "No tracked files found for audit" &
        (if effectiveFilters.len > 0: " matching path filter [" & effectiveFilters.join(", ") & "]" else: "") &
        "."
      )
    resMethod = "audit-ls-files"

  inc reviewSeqCounter
  let reviewId = "rev-" & now().utc().format("yyyyMMdd'T'HHmmss'Z'") & "-" & $getCurrentProcessId() & "-" & $reviewSeqCounter
  var usedNames: seq[string] = @[]
  if orch.len > 0 and orch != "orchestrator":
    usedNames.add(orch)

  let wave1 = case resolvedStrategy
    of rsMultiLens, rsAuto:
      allocateMultiLensReviewers(projName, coverage, reviewerCount, usedNames, hooks)
    of rsSharded:
      allocateShardedReviewers(projName, coverage, reviewerCount, usedNames, hooks)

  let metaCodename = allocateUniqueCodename(projName, "meta-reviewer", usedNames)
  let metaPersona = if not hooks.pickWhimsicalPersona.isNil: hooks.pickWhimsicalPersona("auditor", projName)
                    else: "meta-reviewer"
  let wave2 = ReviewerAssignment(
    name: metaCodename,
    persona: metaPersona,
    role: "Adversarial Meta-Reviewer (5-Gate Empirical Triage)",
    roleSlug: "meta-reviewer",
    lens: "5-Gate Empirical Adversarial Meta-Triage",
    profile: "investigation",
    wave: 2,
    units: coverage
  )

  let baseTmp = if not hooks.getGardenTempDir.isNil: hooks.getGardenTempDir(projName)
                else: (if dirExists("/tmp"): "/tmp" else: getTempDir()) / ("garden-" & projName)
  let reviewTmpDir = baseTmp / "review"
  createDir(reviewTmpDir)

  let normReqStrat = requestedStrategy.toLowerAscii().strip()
  let reqStrategy = if normReqStrat in ["", "auto"]: rsAuto else: resolvedStrategy

  result = ReviewPlan(
    project: projName,
    targetRepo: normRoot,
    orchestrator: orch,
    reviewId: reviewId,
    mode: mode,
    strategy: reqStrategy,
    resolvedStrategy: resolvedStrategy,
    executionMode: execMode,
    recommendedExecutionMode: recExecMode,
    supportsDrillableSubagents: supportsSubagents,
    supportsTmux: supportsTmux,
    baseRef: baseRef,
    headRef: headRef,
    mergeBaseSha: mergeBaseSha,
    baseResolutionMethod: resMethod,
    includeUncommitted: effectiveUncommitted,
    includeGraph: includeGraph,
    filterPaths: effectiveFilters,
    coverageUnits: coverage,
    wave1Reviewers: wave1,
    wave2MetaReviewer: wave2,
    tempDir: reviewTmpDir,
    reportTemplatePath: reviewTmpDir / (reviewId & "-review-report.md"),
    writtenReportPath: "",
    sownSeeds: sownSeeds
  )

  var allCardsBuf = "# Garden Two-Wave Review Prompt Cards: `" & result.reviewId & "`\n\n"
  for i in 0 ..< result.wave1Reviewers.len:
    var r = result.wave1Reviewers[i]
    r.filePath = reviewTmpDir / (reviewId & "-" & r.name & ".md")
    r.subagentFilePath = reviewTmpDir / (reviewId & "-subagent-" & r.name & ".md")
    r.prompt = renderReviewerPrompt(r, result, effectiveHarness, hooks)
    r.subagentBrief = renderReviewerSubagentBrief(r, result)
    r.tmuxCommand = if not hooks.buildTmuxCommand.isNil:
                      hooks.buildTmuxCommand(normRoot, r.name, r.filePath, effectiveHarness)
                    else:
                      "tmux new-window -n " & quoteShell(r.name) & " -c " & quoteShell(normRoot) & " " & quoteShell("codex " & quoteShell("Read and execute " & r.filePath))
    writeFile(r.filePath, r.prompt)
    writeFile(r.subagentFilePath, r.subagentBrief)
    allCardsBuf &= "## Wave 1: @" & r.name & " (" & r.role & ")\n\n"
    allCardsBuf &= ReviewPromptFence10 & "markdown\n" & r.prompt & "\n" & ReviewPromptFence10 & "\n\n"
    result.wave1Reviewers[i] = r

  block:
    var m = result.wave2MetaReviewer
    m.filePath = reviewTmpDir / (reviewId & "-" & m.name & ".md")
    m.subagentFilePath = reviewTmpDir / (reviewId & "-subagent-" & m.name & ".md")
    m.prompt = renderReviewerPrompt(m, result, effectiveHarness, hooks)
    m.subagentBrief = renderReviewerSubagentBrief(m, result)
    m.tmuxCommand = if not hooks.buildTmuxCommand.isNil:
                      hooks.buildTmuxCommand(normRoot, m.name, m.filePath, effectiveHarness)
                    else:
                      "tmux new-window -n " & quoteShell(m.name) & " -c " & quoteShell(normRoot) & " " & quoteShell("codex " & quoteShell("Read and execute " & m.filePath))
    writeFile(m.filePath, m.prompt)
    writeFile(m.subagentFilePath, m.subagentBrief)
    allCardsBuf &= "## Wave 2: @" & m.name & " (" & m.role & ")\n\n"
    allCardsBuf &= ReviewPromptFence10 & "markdown\n" & m.prompt & "\n" & ReviewPromptFence10 & "\n\n"
    result.wave2MetaReviewer = m

  writeFile(reviewTmpDir / (reviewId & "-all-reviewers.md"), allCardsBuf)

  let reportMd = buildReviewReportMarkdown(result)
  writeFile(result.reportTemplatePath, reportMd)

  if writePath.strip().len > 0:
    let rawOut = writePath.strip()
    let outPath = normalizedPath(if isAbsolute(rawOut): rawOut else: normRoot / rawOut)
    let outDir = outPath.parentDir()
    if outDir.len > 0:
      createDir(outDir)
    writeFile(outPath, reportMd)
    result.writtenReportPath = outPath

proc sowReviewFindings(
  titles: seq[string],
  projectRoot: string,
  projectName: string,
  season: string,
  sunlight: string
): seq[Seed] =
  result = @[]
  let effSeason = if season.strip().len > 0: season.strip() else: "spring"
  let effSunlight = if sunlight.strip().len > 0: sunlight.strip() else: "medium"
  if not isValidSunlight(effSunlight):
    raise newException(ValueError, "Invalid sunlight level '" & sunlight & "'. Valid levels: low, medium, high, blazing.")

  for title in titles:
    let s = plantSeed(
      title = title,
      projectRoot = projectRoot,
      season = effSeason,
      sunlight = effSunlight,
      tags = @[projectName, "review", "fix"]
    )
    result.add(s)

proc doReview*(
  projectDir: string = "",
  optProject: string = "",
  optOrchAgent: string = "",
  optHarness: string = "",
  optMode: string = "",
  optSubagent: bool = false,
  optTmux: bool = false,
  forcePrompts: bool = false,
  explicitDiff: bool = false,
  explicitAudit: bool = false,
  requestedStrategy: string = "auto",
  reviewerCount: int = 3,
  explicitBase: string = "",
  explicitHead: string = "HEAD",
  positionalTarget: string = "",
  includeUncommitted: bool = false,
  includeGraph: bool = false,
  filterPaths: seq[string] = @[],
  writePath: string = "",
  inlineOutput: bool = false,
  sowTitles: seq[string] = @[],
  season: string = "",
  sunlight: string = "",
  jsonOutput: bool = false,
  hooks: ReviewHooks = ReviewHooks()
): int =
  template emitError(msg: string): int =
    if jsonOutput:
      echo $(%*{"status": "error", "error": msg})
    else:
      stderr.writeLine("[garden review] Error: " & msg)
    1

  if explicitDiff and explicitAudit:
    return emitError("--diff and --audit/--full are mutually exclusive.")

  if sunlight.strip().len > 0 and not isValidSunlight(sunlight):
    return emitError("Invalid sunlight level '" & sunlight & "'. Valid levels: low, medium, high, blazing.")

  let hasReviewScope = explicitDiff or explicitAudit or positionalTarget.strip().len > 0 or
                       explicitBase.strip().len > 0 or explicitHead != "HEAD" or
                       includeUncommitted or filterPaths.len > 0 or
                       requestedStrategy.toLowerAscii().strip() notin ["", "auto"] or
                       writePath.strip().len > 0 or inlineOutput

  # Standalone --sow without review scope flags: sow findings directly without requiring a git diff
  if sowTitles.len > 0 and not hasReviewScope:
    let rawRoot = if projectDir.strip().len > 0: projectDir.strip() else: findProjectRoot()
    let normRoot = canonicalizePath(rawRoot)
    if normRoot.len == 0 or not dirExists(normRoot):
      return emitError("Target directory does not exist: " & rawRoot)
    var defaults = (project: "", targetRepo: normRoot, orchestrator: "", executionMode: "auto")
    if not hooks.loadProjectDefaults.isNil:
      defaults = hooks.loadProjectDefaults(normRoot, optOrchAgent, optProject)
    let projName = if optProject.strip().len > 0: optProject.strip().toLowerAscii().replace(" ", "-")
                   elif defaults.project.len > 0: defaults.project
                   else: normRoot.lastPathPart.toLowerAscii().replace(" ", "-")
    try:
      let sown = sowReviewFindings(sowTitles, normRoot, projName, season, sunlight)
      if jsonOutput:
        var jSeeds = newJArray()
        for s in sown:
          jSeeds.add(s.toJson())
        echo pretty(%*{
          "status": "ok",
          "review_id": "",
          "project": projName,
          "target_repo": normRoot,
          "orchestrator": defaults.orchestrator,
          "mode": "sow",
          "sown_seeds": jSeeds
        })
      else:
        echo "[garden review] Sowed " & $sown.len & " review remediation seed(s) in " & normRoot / ".garden" / "seeds" & ":"
        for s in sown:
          echo "  - " & s.id & ": " & s.title & " (tags: " & s.tags.join(",") & ")"
      return 0
    except CatchableError as e:
      return emitError(e.msg)

  let mode = if explicitAudit: rmAudit else: rmDiff
  var plan: ReviewPlan
  try:
    plan = buildReviewPlan(
      projectDir = projectDir,
      optProject = optProject,
      optOrchAgent = optOrchAgent,
      optHarness = optHarness,
      optMode = optMode,
      optSubagent = optSubagent,
      optTmux = optTmux,
      forcePrompts = forcePrompts,
      mode = mode,
      requestedStrategy = requestedStrategy,
      reviewerCount = reviewerCount,
      explicitBase = explicitBase,
      explicitHead = explicitHead,
      positionalTarget = positionalTarget,
      includeUncommitted = includeUncommitted,
      includeGraph = includeGraph,
      filterPaths = filterPaths,
      writePath = writePath,
      hooks = hooks
    )
    if sowTitles.len > 0:
      plan.sownSeeds = sowReviewFindings(sowTitles, plan.targetRepo, plan.project, season, sunlight)
      let updatedReport = buildReviewReportMarkdown(plan)
      writeFile(plan.reportTemplatePath, updatedReport)
      if plan.writtenReportPath.len > 0:
        writeFile(plan.writtenReportPath, updatedReport)
  except CatchableError as e:
    return emitError(e.msg)

  if jsonOutput:
    echo pretty(planToJson(plan))
    return 0

  if inlineOutput:
    echo "================================================================================"
    echo "  GARDEN TWO-WAVE REVIEW: " & plan.reviewId & " (" & plan.project & ")"
    echo "================================================================================"
    echo "Mode: " & $plan.mode & " | Strategy: " & $plan.resolvedStrategy & " | Execution Mode: " & plan.executionMode
    if plan.mode == rmDiff:
      echo "Range: " & plan.baseRef & " (" & plan.mergeBaseSha & ") .. " & plan.headRef & " [" & plan.baseResolutionMethod & "]"
    echo "Report Template: " & plan.reportTemplatePath
    if plan.writtenReportPath.len > 0:
      echo "Written Report:  " & plan.writtenReportPath
    echo ""
    for r in plan.wave1Reviewers:
      echo "--- WAVE 1 REVIEWER: @" & r.name & " (@" & r.roleSlug & ") [" & r.lens & "] ---"
      echo ReviewPromptFence10 & "markdown\n" & r.prompt & "\n" & ReviewPromptFence10 & "\n"
      if optSubagent or plan.executionMode == "subagents":
        echo "--- SUBAGENT BRIEF: @" & r.name & " ---"
        echo ReviewPromptFence10 & "markdown\n" & r.subagentBrief & "\n" & ReviewPromptFence10 & "\n"
    let m = plan.wave2MetaReviewer
    echo "--- WAVE 2 META-REVIEWER: @" & m.name & " (@" & m.roleSlug & ") [5-Gate Empirical Triage] ---"
    echo ReviewPromptFence10 & "markdown\n" & m.prompt & "\n" & ReviewPromptFence10 & "\n"
    if optSubagent or plan.executionMode == "subagents":
      echo "--- SUBAGENT BRIEF: @" & m.name & " ---"
      echo ReviewPromptFence10 & "markdown\n" & m.subagentBrief & "\n" & ReviewPromptFence10 & "\n"
  else:
    echo "================================================================================"
    echo "  GARDEN TWO-WAVE REVIEW: " & plan.project & " (" & plan.reviewId & ")"
    echo "================================================================================"
    echo "Mode: " & $plan.mode & " | Strategy: " & $plan.resolvedStrategy & " | Execution Mode: " & plan.executionMode & " (default: " & plan.recommendedExecutionMode & ")"
    if plan.mode == rmDiff:
      echo "Base: " & plan.baseRef & " (merge-base: " & plan.mergeBaseSha & ", method: " & plan.baseResolutionMethod & ") -> Head: " & plan.headRef & " (uncommitted: " & $plan.includeUncommitted & ")"
    if plan.filterPaths.len > 0:
      echo "Filter Paths: " & plan.filterPaths.join(", ")
    echo "Coverage: " & $plan.coverageUnits.len & " file(s) under " & plan.targetRepo
    echo "Artifacts: " & plan.tempDir & "/"
    echo "Report Template: " & plan.reportTemplatePath
    if plan.writtenReportPath.len > 0:
      echo "Written Report:  " & plan.writtenReportPath
    echo ""
    echo "Wave 1 Discovery Reviewers (" & $plan.wave1Reviewers.len & "):"
    for idx, r in plan.wave1Reviewers:
      echo "  " & $(idx + 1) & ". @" & r.name & " (@" & r.roleSlug & ") — " & r.persona & " (" & r.role & ")"
      echo "     Lens:           " & r.lens & " | Files: " & $r.units.len
      echo "     Prompt File:    " & r.filePath
      echo "     Subagent Brief: " & r.subagentFilePath
      if plan.supportsTmux or plan.executionMode == "tmux":
        echo "     Tmux Command:   " & r.tmuxCommand
    echo ""
    let m = plan.wave2MetaReviewer
    echo "Wave 2 Adversarial Meta-Reviewer (5-Gate Triage):"
    echo "  * @" & m.name & " (@" & m.roleSlug & ") — " & m.persona & " (" & m.role & ")"
    echo "    Prompt File:    " & m.filePath
    echo "    Subagent Brief: " & m.subagentFilePath
    if plan.supportsTmux or plan.executionMode == "tmux":
      echo "    Tmux Command:   " & m.tmuxCommand
    echo ""
    if plan.sownSeeds.len > 0:
      echo "Sown Remediation Seeds (" & $plan.sownSeeds.len & "):"
      for s in plan.sownSeeds:
        echo "  - " & s.id & ": " & s.title & " (tags: " & s.tags.join(",") & ")"
      echo ""
    echo "Ceremony Flow:"
    echo "  1. Dispatch Wave 1 reviewers in parallel to inspect assigned hunks/shards."
    echo "  2. Feed Wave 1 findings into Wave 2 Meta-Reviewer @" & m.name & " (Gates 1-5 -> KEEP_HIGH_VALUE / REWRITE_FIX / DROP_FALSE_POSITIVE / DROP_BLOAT)."
    echo "  3. Sow ratified findings as seeds: garden review --sow \"<finding_title>\""
    echo "================================================================================"
  return 0
