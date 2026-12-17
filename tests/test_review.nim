# tests/test_review.nim
# Comprehensive unit and CLI integration tests for Garden two-wave review ceremony (`garden review`).

import std/[os, osproc, strutils, json, sets, tables, unittest]
import ../src/[review, seed, roadmap, garden]
import ./test_helpers

proc initTestGitRepo(dir: string) =
  createDir(dir)
  let cmds = [
    "git -C " & quoteShell(dir) & " init -q -b main",
    "git -C " & quoteShell(dir) & " config core.autocrlf false",
    "git -C " & quoteShell(dir) & " config user.email reviewer@example.com",
    "git -C " & quoteShell(dir) & " config user.name ReviewTester"
  ]
  for c in cmds:
    let (outp, code) = execCmdEx(c)
    doAssert code == 0, "git init command failed: " & c & "\n" & outp

proc gitExec(dir, subcmd: string): string =
  let (outp, code) = execCmdEx("git -C " & quoteShell(dir) & " " & subcmd)
  doAssert code == 0, "git command failed: " & subcmd & "\n" & outp
  result = outp.strip()

suite "Garden Two-Wave Review Ceremony Suite":

  test "Diff mode resolves branch base, extracts 100% hunks, and builds multi-lens Wave 1 + 5-Gate Wave 2":
    let pidStr = $getCurrentProcessId()
    let tmpDir = getTempDir() / ("garden_rev_diff_" & pidStr)
    let proj = "rev-diff-proj-" & pidStr
    removeDir(tmpDir)
    createDir(tmpDir)
    defer:
      removeDir(tmpDir)
      try: removeDir(getGardenTempDir(proj)) except CatchableError: discard

    initTestGitRepo(tmpDir)
    createDir(tmpDir / "src")
    createDir(tmpDir / "tests")
    createDir(tmpDir / "docs")
    createDir(tmpDir / "skills" / "garden")

    writeFile(tmpDir / "src" / "alpha.nim", "proc alpha*(): int =\n  result = 1\n")
    writeFile(tmpDir / "tests" / "test_alpha.nim", "import ../src/alpha\nassert alpha() == 1\n")
    writeFile(tmpDir / "docs" / "legacy.md", "obsolete\n")
    writeFile(tmpDir / "skills" / "garden" / "SKILL.md", "# Skill\n")
    discard gitExec(tmpDir, "add .")
    discard gitExec(tmpDir, "commit -q -m initial")
    let mainSha = gitExec(tmpDir, "rev-parse HEAD")

    discard gitExec(tmpDir, "checkout -q -b feat/review-target")
    writeFile(tmpDir / "src" / "alpha.nim", "proc alpha*(): int =\n  result = 42\n")
    writeFile(tmpDir / "src" / "beta.nim", "proc beta*(): string =\n  \"ok\"\n")
    writeFile(tmpDir / "tests" / "test_beta.nim", "import ../src/beta\nassert beta() == \"ok\"\n")
    removeFile(tmpDir / "docs" / "legacy.md")
    discard gitExec(tmpDir, "add -A")
    discard gitExec(tmpDir, "commit -q -m feat-changes")

    # 1. Direct resolveDiffBase + collectDiffCoverage verification
    let baseRes = resolveDiffBase(tmpDir)
    check baseRes.baseRef == "main"
    check baseRes.headRef == "HEAD"
    check baseRes.mergeBaseSha == mainSha
    check baseRes.resolutionMethod == "default-branch"
    check baseRes.inferredFilterPath == ""

    let units = collectDiffCoverage(tmpDir, baseRes.mergeBaseSha, baseRes.headRef)
    let expectedUnits = @[
      CoverageUnit(
        file: "docs/legacy.md",
        changeKind: "deleted",
        hunkRanges: @["@@ -1 +0,0 @@"],
        addedLines: 0,
        removedLines: 1,
        moduleGroup: "docs",
        pairedTests: @[]
      ),
      CoverageUnit(
        file: "src/alpha.nim",
        changeKind: "modified",
        hunkRanges: @["@@ -2 +2 @@"],
        addedLines: 1,
        removedLines: 1,
        moduleGroup: "alpha",
        pairedTests: @["tests/test_alpha.nim"]
      ),
      CoverageUnit(
        file: "src/beta.nim",
        changeKind: "added",
        hunkRanges: @["@@ -0,0 +1,2 @@"],
        addedLines: 2,
        removedLines: 0,
        moduleGroup: "beta",
        pairedTests: @["tests/test_beta.nim"]
      ),
      CoverageUnit(
        file: "tests/test_beta.nim",
        changeKind: "added",
        hunkRanges: @["@@ -0,0 +1,2 @@"],
        addedLines: 2,
        removedLines: 0,
        moduleGroup: "beta",
        pairedTests: @[]
      )
    ]
    check units == expectedUnits

    # 2. Full CLI execution via garden review --json
    let (rOut, rCode) = runGardenInProcess(@[
      "review", "--project", proj, "--project-dir", tmpDir, "--orchestrator", "orch-lead", "--json"
    ])
    check rCode == 0
    let j = parseJson(rOut.strip())
    check j["project"].getStr() == proj
    check j["orchestrator"].getStr() == "orch-lead"
    check j["mode"].getStr() == "diff"
    check j["strategy"].getStr() == "auto"
    check j["resolved_strategy"].getStr() == "multi-lens"
    check j["base_ref"].getStr() == "main"
    check j["head_ref"].getStr() == "HEAD"
    check j["merge_base_sha"].getStr() == mainSha
    check j["base_resolution_method"].getStr() == "default-branch"
    check j["include_uncommitted"].getBool() == false
    check j["coverage_units"].len == 4

    check j["wave1_reviewers"].len == 3
    let w1 = j["wave1_reviewers"]
    check @[w1[0]["role_slug"].getStr(), w1[1]["role_slug"].getStr(), w1[2]["role_slug"].getStr()] ==
          @["reviewer-systems", "reviewer-runtime", "reviewer-verification"]
    check @[w1[0]["lens"].getStr(), w1[1]["lens"].getStr(), w1[2]["lens"].getStr()] == @[
      "Systems, Contracts & Pillar 6 Anti-Heuristic Lens",
      "Runtime, Concurrency & Failure-Mode Lens",
      "Green-Mirage & Assertion Rigor Verifier Lens"
    ]
    check @[w1[0]["profile"].getStr(), w1[1]["profile"].getStr(), w1[2]["profile"].getStr()] ==
          @["investigation", "investigation", "verification"]

    var seenNames = initHashSet[string]()
    seenNames.incl("orch-lead")
    for r in w1:
      check r["wave"].getInt() == 1
      check r["units"] == j["coverage_units"] # 100% hunk coverage per lens
      let rName = r["name"].getStr()
      check rName notin seenNames
      seenNames.incl(rName)
      check fileExists(r["file_path"].getStr())
      check fileExists(r["subagent_file_path"].getStr())

    let m = j["wave2_meta_reviewer"]
    check m["wave"].getInt() == 2
    check m["role_slug"].getStr() == "meta-reviewer"
    check m["name"].getStr() notin seenNames
    check m["units"] == j["coverage_units"]
    let mPrompt = m["prompt"].getStr()
    for token in [
      "Gate 1", "Gate 2", "Gate 3", "Gate 4", "Gate 5",
      "KEEP_HIGH_VALUE", "REWRITE_FIX", "DROP_FALSE_POSITIVE", "DROP_BLOAT"
    ]:
      check mPrompt.contains(token)

  test "Diff mode supports base..head range target, path filter, and --uncommitted without double-counting":
    let pidStr = $getCurrentProcessId()
    let tmpDir = getTempDir() / ("garden_rev_range_" & pidStr)
    let proj = "rev-range-proj-" & pidStr
    removeDir(tmpDir)
    createDir(tmpDir)
    defer:
      removeDir(tmpDir)
      try: removeDir(getGardenTempDir(proj)) except CatchableError: discard

    initTestGitRepo(tmpDir)
    createDir(tmpDir / "src")
    writeFile(tmpDir / "src" / "one.nim", "let a = 1\nlet b = 2\n")
    writeFile(tmpDir / "src" / "two.nim", "let x = 10\n")
    discard gitExec(tmpDir, "add .")
    discard gitExec(tmpDir, "commit -q -m base-commit")
    let baseSha = gitExec(tmpDir, "rev-parse HEAD")

    discard gitExec(tmpDir, "checkout -q -b feat/range")
    writeFile(tmpDir / "src" / "one.nim", "let a = 100\nlet b = 2\n")
    discard gitExec(tmpDir, "commit -q -am branch-edit")

    # Uncommitted modification overlapping src/one.nim plus new uncommitted edit in src/two.nim
    writeFile(tmpDir / "src" / "one.nim", "let a = 999\nlet b = 2\nlet c = 3\n")
    writeFile(tmpDir / "src" / "two.nim", "let x = 20\n")

    # 1. Explicit range target main..feat/range (without uncommitted)
    let rangeRes = resolveDiffBase(tmpDir, positionalTarget = "main..feat/range")
    check rangeRes.baseRef == "main"
    check rangeRes.headRef == "feat/range"
    check rangeRes.mergeBaseSha == baseSha
    check rangeRes.resolutionMethod == "range-target"

    let branchOnly = collectDiffCoverage(tmpDir, rangeRes.mergeBaseSha, rangeRes.headRef, includeUncommitted = false)
    check branchOnly.len == 1
    check branchOnly[0].file == "src/one.nim"
    check branchOnly[0].addedLines == 1
    check branchOnly[0].removedLines == 1

    # 2. With --uncommitted: src/one.nim appears ONCE with combined net counts (no double-counting!)
    let (uOut, uCode) = runGardenInProcess(@[
      "review", "main..feat/range", "--uncommitted", "--project", proj, "--project-dir", tmpDir, "--json"
    ])
    check uCode == 0
    let uj = parseJson(uOut.strip())
    check uj["base_resolution_method"].getStr() == "range-target"
    check uj["include_uncommitted"].getBool() == true
    check uj["coverage_units"].len == 2
    check uj["coverage_units"][0]["file"].getStr() == "src/one.nim"
    check uj["coverage_units"][0]["added_lines"].getInt() == 2
    check uj["coverage_units"][0]["removed_lines"].getInt() == 1
    check uj["coverage_units"][1]["file"].getStr() == "src/two.nim"

    # 3. Positional directory/file path target resolves cleanly without crashing
    let pathRes = resolveDiffBase(tmpDir, positionalTarget = "src/one.nim")
    check pathRes.inferredFilterPath == "src/one.nim"
    check pathRes.baseRef == "main"

    # 4. Explicit --base flag and triple-dot range target
    let expRes = resolveDiffBase(tmpDir, explicitBase = "main", explicitHead = "feat/range")
    check expRes.baseRef == "main"
    check expRes.headRef == "feat/range"
    check expRes.mergeBaseSha == baseSha
    check expRes.resolutionMethod == "explicit-flag"

    let triRes = resolveDiffBase(tmpDir, positionalTarget = "main...feat/range")
    check triRes.baseRef == "main"
    check triRes.headRef == "feat/range"
    check triRes.mergeBaseSha == baseSha
    check triRes.resolutionMethod == "range-target"

    # 5. Upstream tracking branch resolution (@{upstream})
    discard gitExec(tmpDir, "branch -f track-base main")
    discard gitExec(tmpDir, "branch --set-upstream-to=track-base feat/range")
    let upRes = resolveDiffBase(tmpDir)
    check upRes.baseRef == "track-base"
    check upRes.resolutionMethod == "upstream"
    check upRes.mergeBaseSha == baseSha

  test "Deep Audit mode shards disjoint moduleGroups and pairs tests without magic thresholds":
    let pidStr = $getCurrentProcessId()
    let tmpDir = getTempDir() / ("garden_rev_audit_" & pidStr)
    let proj = "rev-audit-proj-" & pidStr
    removeDir(tmpDir)
    createDir(tmpDir)
    defer:
      removeDir(tmpDir)
      try: removeDir(getGardenTempDir(proj)) except CatchableError: discard

    initTestGitRepo(tmpDir)
    createDir(tmpDir / "src")
    createDir(tmpDir / "tests")
    createDir(tmpDir / "skills" / "garden")
    createDir(tmpDir / "docs")

    writeFile(tmpDir / "src" / "alpha.nim", "proc a1*() = discard\nproc a2*() = discard\n")
    writeFile(tmpDir / "src" / "beta.nim", "proc b1*() = discard\n")
    writeFile(tmpDir / "tests" / "test_alpha.nim", "import ../src/alpha\na1()\n")
    writeFile(tmpDir / "tests" / "test_beta.nim", "import ../src/beta\nb1()\n")
    writeFile(tmpDir / "skills" / "garden" / "SKILL.md", "# Garden\n")
    writeFile(tmpDir / "docs" / "cli.md", "# CLI\n")
    discard gitExec(tmpDir, "add .")
    discard gitExec(tmpDir, "commit -q -m init")

    # Structural strategy resolution ignores size/count thresholds (Pillar 6)
    check resolveReviewStrategy(rmDiff, "auto") == rsMultiLens
    check resolveReviewStrategy(rmAudit, "auto") == rsSharded
    check resolveReviewStrategy(rmDiff, "sharded") == rsSharded
    check resolveReviewStrategy(rmAudit, "multi-lens") == rsMultiLens

    # 1. Full repo audit (-n 3 -> 2 disjoint shard investigators + 1 repo-wide verifier)
    let (aOut, aCode) = runGardenInProcess(@[
      "review", "--audit", "-n", "3", "--project", proj, "--project-dir", tmpDir, "--json"
    ])
    check aCode == 0
    let aj = parseJson(aOut.strip())
    check aj["mode"].getStr() == "audit"
    check aj["resolved_strategy"].getStr() == "sharded"
    check aj["coverage_units"].len == 6

    var groupsByFile = initTable[string, string]()
    var pairedByFile = initTable[string, seq[string]]()
    for cu in aj["coverage_units"]:
      check cu["change_kind"].getStr() == "audited"
      var pts: seq[string] = @[]
      for p in cu["paired_tests"]: pts.add(p.getStr())
      groupsByFile[cu["file"].getStr()] = cu["module_group"].getStr()
      pairedByFile[cu["file"].getStr()] = pts

    check groupsByFile["src/alpha.nim"] == "alpha"
    check groupsByFile["tests/test_alpha.nim"] == "alpha"
    check groupsByFile["src/beta.nim"] == "beta"
    check groupsByFile["tests/test_beta.nim"] == "beta"
    check groupsByFile["skills/garden/SKILL.md"] == "skills/garden"
    check groupsByFile["docs/cli.md"] == "docs"
    check pairedByFile["src/alpha.nim"] == @["tests/test_alpha.nim"]
    check pairedByFile["src/beta.nim"] == @["tests/test_beta.nim"]

    let w1 = aj["wave1_reviewers"]
    check w1.len == 3
    check w1[0]["role_slug"].getStr() == "reviewer-shard-1"
    check w1[0]["profile"].getStr() == "investigation"
    check w1[1]["role_slug"].getStr() == "reviewer-shard-2"
    check w1[1]["profile"].getStr() == "investigation"
    check w1[2]["role_slug"].getStr() == "reviewer-verification"
    check w1[2]["profile"].getStr() == "verification"
    check w1[2]["units"] == aj["coverage_units"]

    var shard0Groups = initHashSet[string]()
    var shard1Groups = initHashSet[string]()
    for u in w1[0]["units"]: shard0Groups.incl(u["module_group"].getStr())
    for u in w1[1]["units"]: shard1Groups.incl(u["module_group"].getStr())
    check (shard0Groups * shard1Groups).len == 0 # Strictly disjoint shards
    check (shard0Groups + shard1Groups) == toHashSet(["alpha", "beta", "skills/garden", "docs"])

    # 2. Scoped audit (--audit --paths src)
    let (sOut, sCode) = runGardenInProcess(@[
      "review", "--audit", "--paths", "src", "--project", proj, "--project-dir", tmpDir, "--json"
    ])
    check sCode == 0
    let sj = parseJson(sOut.strip())
    check sj["filter_paths"].len == 1
    check sj["filter_paths"][0].getStr() == "src"
    check sj["coverage_units"].len == 2
    check sj["coverage_units"][0]["file"].getStr() == "src/alpha.nim"
    check sj["coverage_units"][1]["file"].getStr() == "src/beta.nim"

  test "Subagent mode emits Fresh Subagent Per Task briefs, 5 Gates, 4 buckets, and --inline fences":
    let pidStr = $getCurrentProcessId()
    let tmpDir = getTempDir() / ("garden_rev_subagent_" & pidStr)
    let proj = "rev-sub-proj-" & pidStr
    removeDir(tmpDir)
    createDir(tmpDir)
    defer:
      removeDir(tmpDir)
      try: removeDir(getGardenTempDir(proj)) except CatchableError: discard

    initTestGitRepo(tmpDir)
    createDir(tmpDir / "src")
    writeFile(tmpDir / "src" / "core.nim", "proc core*(): int = 7\n")
    discard gitExec(tmpDir, "add .")
    discard gitExec(tmpDir, "commit -q -m init")

    let (subOut, subCode) = runGardenInProcess(@[
      "review", "--audit", "--subagent", "--harness", "Codex CLI", "--project", proj, "--project-dir", tmpDir, "--json"
    ])
    check subCode == 0
    let j = parseJson(subOut.strip())
    check j["execution_mode"].getStr() == "subagents"
    check j["recommended_execution_mode"].getStr() == "prompts"
    check j["supports_drillable_subagents"].getBool() == false

    for r in j["wave1_reviewers"]:
      let brief = r["subagent_brief"].getStr()
      let bPath = r["subagent_file_path"].getStr()
      check fileExists(bPath)
      check readFile(bPath) == brief
      check brief.contains("Fresh Subagent Per Task")
      check brief.contains("--agent \"" & r["name"].getStr() & "\"")
      check brief.contains("rhizo close " & r["name"].getStr())

    let m = j["wave2_meta_reviewer"]
    let mBrief = m["subagent_brief"].getStr()
    check fileExists(m["subagent_file_path"].getStr())
    check readFile(m["subagent_file_path"].getStr()) == mBrief
    check mBrief.contains("Fresh Subagent Per Task")
    check mBrief.contains("--agent \"" & m["name"].getStr() & "\"")
    check mBrief.contains("rhizo close " & m["name"].getStr())
    for gate in ["Gate 1", "Gate 2", "Gate 3", "Gate 4", "Gate 5",
                 "KEEP_HIGH_VALUE", "REWRITE_FIX", "DROP_FALSE_POSITIVE", "DROP_BLOAT"]:
      check mBrief.contains(gate)

    # Inline subagent output contains 10-backtick cards + SUBAGENT BRIEF blocks
    let (inlOut, inlCode) = runGardenInProcess(@[
      "review", "--audit", "--subagent", "--inline", "--project", proj, "--project-dir", tmpDir
    ])
    check inlCode == 0
    check inlOut.contains("``````````markdown")
    check inlOut.contains("--- SUBAGENT BRIEF:")

    # --force-prompts overrides --subagent back to prompts
    let (fpOut, fpCode) = runGardenInProcess(@[
      "review", "--audit", "--subagent", "--force-prompts", "--harness", "Antigravity IDE", "--project", proj, "--project-dir", tmpDir, "--json"
    ])
    check fpCode == 0
    let fpJson = parseJson(fpOut.strip())
    check fpJson["supports_drillable_subagents"].getBool() == true
    check fpJson["execution_mode"].getStr() == "prompts"

    # --tmux builds exact tmux spawn command without executing it
    let (tmOut, tmCode) = runGardenInProcess(@[
      "review", "--audit", "--tmux", "--harness", "Codex CLI", "--project", proj, "--project-dir", tmpDir, "--json"
    ])
    check tmCode == 0
    let tmJson = parseJson(tmOut.strip())
    check tmJson["execution_mode"].getStr() == "tmux"
    check tmJson["supports_tmux"].getBool() == true
    for r in tmJson["wave1_reviewers"]:
      let rName = r["name"].getStr()
      let redisUrl = getEnv("RHIZO_REDIS_URL", "").strip()
      let redisPart = if redisUrl.len > 0: " RHIZO_REDIS_URL=" & quoteShell(redisUrl) else: ""
      let expectedInner = "env RHIZO_AGENT_NAME=" & quoteShell(rName) & redisPart & " codex " & quoteShell("Read and execute the bootstrap instructions in " & r["file_path"].getStr())
      let expectedTmux = "tmux new-window -n " & quoteShell(rName) & " -c " & quoteShell(tmJson["target_repo"].getStr()) & " " & quoteShell(expectedInner)
      check r["tmux_command"].getStr() == expectedTmux

  test "--write writes Markdown report template and creates ZERO on-disk JSON files":
    let pidStr = $getCurrentProcessId()
    let tmpDir = getTempDir() / ("garden_rev_write_" & pidStr)
    let proj = "rev-write-proj-" & pidStr
    removeDir(tmpDir)
    createDir(tmpDir)
    defer:
      removeDir(tmpDir)
      try: removeDir(getGardenTempDir(proj)) except CatchableError: discard

    initTestGitRepo(tmpDir)
    createDir(tmpDir / "src")
    writeFile(tmpDir / "src" / "main.nim", "echo 1\n")
    discard gitExec(tmpDir, "add .")
    discard gitExec(tmpDir, "commit -q -m init")

    let (wOut, wCode) = runGardenInProcess(@[
      "review", "--audit", "--write", "reports/review-out.md", "--project", proj, "--project-dir", tmpDir, "--json"
    ])
    check wCode == 0
    let j = parseJson(wOut.strip())
    let expectedTmp = getGardenTempDir(proj) / "review"
    check j["temp_dir"].getStr() == expectedTmp
    let writtenPath = j["written_report_path"].getStr()
    let tmplPath = j["report_template_path"].getStr()
    check writtenPath == canonicalizePath(tmpDir) / "reports" / "review-out.md"
    check writtenPath == j["target_repo"].getStr() / "reports" / "review-out.md"
    check writtenPath == normalizedPath(writtenPath)
    check fileExists(writtenPath)
    check fileExists(tmplPath)
    check readFile(writtenPath) == readFile(tmplPath)
    let defaultReport = readFile(writtenPath)
    check j["include_graph"].getBool() == false
    check defaultReport.contains("## Module Group Rollup")
    check defaultReport.find("## Module Group Rollup") < defaultReport.find("## Coverage Matrix")
    check not defaultReport.contains("## Diff Group Graph")
    check defaultReport.contains("## 4-Bucket Disposition Scorecard")

    for p in walkDirRec(tmpDir):
      check not p.endsWith(".json")
    for p in walkDirRec(expectedTmp):
      check not p.endsWith(".json")

  test "--sow plants ratified review findings as seeds standalone and alongside review":
    let pidStr = $getCurrentProcessId()
    let tmpDir = getTempDir() / ("garden_rev_sow_" & pidStr)
    let proj = "rev-sow-proj-" & pidStr
    removeDir(tmpDir)
    createDir(tmpDir)
    defer:
      removeDir(tmpDir)
      try: removeDir(getGardenTempDir(proj)) except CatchableError: discard

    initTestGitRepo(tmpDir)
    writeFile(tmpDir / "ROADMAP.md", "# Roadmap\n")
    createDir(tmpDir / "src")
    writeFile(tmpDir / "src" / "app.nim", "proc run*() = discard\n")
    discard gitExec(tmpDir, "add .")
    discard gitExec(tmpDir, "commit -q -m init")

    # 1. Standalone --sow succeeds on clean repo without failing on empty diff
    let (sOut, sCode) = runGardenInProcess(@[
      "review", "--sow", "Fix lease race condition", "--sow", "Enforce negative controls",
      "--season", "v0.5.0", "--sunlight", "blazing", "--project", proj, "--project-dir", tmpDir, "--json"
    ])
    check sCode == 0
    let sj = parseJson(sOut.strip())
    check sj["sown_seeds"].len == 2
    check sj["sown_seeds"][0]["id"].getStr() == "fix-lease-race-condition"
    check sj["sown_seeds"][1]["id"].getStr() == "enforce-negative-controls"

    let seed1 = loadSeed("fix-lease-race-condition", tmpDir)
    check seed1.title == "Fix lease race condition"
    check seed1.season == "v0.5.0"
    check seed1.sunlight == "blazing"
    check seed1.tags == @[proj, "review", "fix"]
    check seed1.status == "SOWN"
    check readFile(tmpDir / "ROADMAP.md") == "# Roadmap\n"

    # 2. Combined --audit + --sow includes sown_seeds inside the review plan
    let (cOut, cCode) = runGardenInProcess(@[
      "review", "--audit", "--sow", "Audit gap follow-up", "--project", proj, "--project-dir", tmpDir, "--json"
    ])
    check cCode == 0
    let cj = parseJson(cOut.strip())
    check cj["mode"].getStr() == "audit"
    check cj["sown_seeds"].len == 1
    check cj["sown_seeds"][0]["id"].getStr() == "audit-gap-follow-up"
    check fileExists(tmpDir / ".garden" / "seeds" / "audit-gap-follow-up.toml")

  test "Negative controls: unknown flags, empty diff, invalid strategy, empty --sow, mutual exclusion, invalid refs":
    let pidStr = $getCurrentProcessId()
    let tmpDir = getTempDir() / ("garden_rev_neg_" & pidStr)
    let nonGitDir = getTempDir() / ("garden_rev_nongit_" & pidStr)
    removeDir(tmpDir)
    removeDir(nonGitDir)
    createDir(tmpDir)
    createDir(nonGitDir)
    defer:
      removeDir(tmpDir)
      removeDir(nonGitDir)

    initTestGitRepo(tmpDir)
    createDir(tmpDir / "src")
    writeFile(tmpDir / "src" / "clean.nim", "proc x*() = discard\n")
    discard gitExec(tmpDir, "add .")
    discard gitExec(tmpDir, "commit -q -m init")
    discard gitExec(tmpDir, "checkout -q -b feat/clean")

    # 1. Unknown flag -> exit code 2
    let (uOut, uCode) = runGardenInProcess(@["review", "--bogus-flag"])
    check uCode == 2
    check uOut.contains("Error: Unknown option --bogus-flag for garden review")

    # 2. Empty diff on clean branch matching main -> exit code 1 with actionable diagnostic
    let (eOut, eCode) = runGardenInProcess(@["review", "--diff", "--project-dir", tmpDir])
    check eCode == 1
    check eOut.contains("--audit")
    check eOut.contains("--uncommitted")

    # 3. Invalid --strategy -> exit code 1
    let (stOut, stCode) = runGardenInProcess(@["review", "--audit", "--strategy", "heuristic-magic", "--project-dir", tmpDir])
    check stCode == 1
    check stOut.contains("Invalid review strategy 'heuristic-magic'")
    expect(ValueError):
      discard resolveReviewStrategy(rmDiff, "heuristic-magic")

    # 4. --sow with missing or empty value -> exit code 1
    let (_, sow1Code) = runGardenInProcess(@["review", "--sow"])
    check sow1Code == 1
    let (_, sow2Code) = runGardenInProcess(@["review", "--sow", "--json"])
    check sow2Code == 1
    let (_, sow3Code) = runGardenInProcess(@["review", "--sow="])
    check sow3Code == 1

    # 5. --diff and --audit together -> exit code 1
    let (mxOut, mxCode) = runGardenInProcess(@["review", "--diff", "--audit", "--project-dir", tmpDir])
    check mxCode == 1
    check mxOut.contains("mutually exclusive")

    # 6. Invalid reviewer count and invalid mode -> exit code 1
    let (_, n0Code) = runGardenInProcess(@["review", "--audit", "-n", "0", "--project-dir", tmpDir])
    check n0Code == 1
    let (_, nBadCode) = runGardenInProcess(@["review", "--audit", "-n", "abc", "--project-dir", tmpDir])
    check nBadCode == 1
    let (_, mBadCode) = runGardenInProcess(@["review", "--audit", "--mode", "bogus", "--project-dir", tmpDir])
    check mBadCode == 1

    # 7. Invalid ref and non-git directory -> exit code 1
    let (_, refCode) = runGardenInProcess(@["review", "nonexistent-branch-xyz", "--project-dir", tmpDir])
    check refCode == 1
    let (_, ngCode) = runGardenInProcess(@["review", "--diff", "--project-dir", nonGitDir])
    check ngCode == 1

  test "Polyglot classifyModuleGroup, findPairedTests, Module Group Rollup, and opt-in --graph":
    let pidStr = $getCurrentProcessId()
    let tmpDir = getTempDir() / ("garden_rev_poly_" & pidStr)
    let proj = "rev-poly-proj-" & pidStr
    removeDir(tmpDir)
    createDir(tmpDir)
    defer:
      removeDir(tmpDir)
      try: removeDir(getGardenTempDir(proj)) except CatchableError: discard

    initTestGitRepo(tmpDir)
    for d in [
      "src/auth", "lib", "app", "pkg/worker", "cmd",
      "tests/billing", "test", "__tests__"
    ]:
      createDir(tmpDir / d)

    # Nim
    writeFile(tmpDir / "src" / "alpha.nim", "proc alpha*(): int = 1\n")
    writeFile(tmpDir / "tests" / "test_alpha.nim", "import ../src/alpha\nassert alpha() == 1\n")
    writeFile(tmpDir / "tests" / "test_alpha_extra.nim", "import ../src/alpha\nassert alpha() == 1\n")
    writeFile(tmpDir / "tests" / "test_alphabet.nim", "assert true\n")
    # TypeScript / TSX / MJS
    writeFile(tmpDir / "src" / "auth" / "login.ts", "export function login() { return true; }\n")
    writeFile(tmpDir / "src" / "auth" / "login.test.ts", "import { login } from './login';\n")
    writeFile(tmpDir / "src" / "auth.contract.ts", "export interface AuthContract {}\n")
    writeFile(tmpDir / "app" / "routes.tsx", "export const Routes = () => null;\n")
    writeFile(tmpDir / "__tests__" / "routes.spec.tsx", "test('routes', () => {});\n")
    writeFile(tmpDir / "src" / "util.mjs", "export const ok = true;\n")
    writeFile(tmpDir / "tests" / "util.test.mjs", "import { ok } from '../src/util.mjs';\n")
    # Python
    writeFile(tmpDir / "lib" / "parser.py", "def parse():\n    return 1\n")
    writeFile(tmpDir / "tests" / "test_parser.py", "from lib.parser import parse\n")
    writeFile(tmpDir / "app" / "billing.py", "def bill():\n    return 2\n")
    writeFile(tmpDir / "tests" / "billing" / "test_billing.py", "from app.billing import bill\n")
    # Rust & Go
    writeFile(tmpDir / "src" / "engine.rs", "pub fn run() {}\n")
    writeFile(tmpDir / "test" / "engine_test.rs", "#[test] fn t() {}\n")
    writeFile(tmpDir / "pkg" / "worker" / "pool.go", "package worker\n")
    writeFile(tmpDir / "pkg" / "worker" / "pool_test.go", "package worker\n")
    writeFile(tmpDir / "cmd" / "cli.go", "package main\n")
    writeFile(tmpDir / "cmd" / "cli_test.go", "package main\n")

    discard gitExec(tmpDir, "add .")
    discard gitExec(tmpDir, "commit -q -m init")

    check classifyModuleGroup(tmpDir, "src/alpha.nim") == "alpha"
    check classifyModuleGroup(tmpDir, "tests/test_alpha.nim") == "alpha"
    check classifyModuleGroup(tmpDir, "tests/test_alpha_extra.nim") == "alpha"
    check classifyModuleGroup(tmpDir, "tests/test_alphabet.nim") == "alphabet"
    check classifyModuleGroup(tmpDir, "src/auth/login.ts") == "auth"
    check classifyModuleGroup(tmpDir, "src/auth/login.test.ts") == "auth"
    check classifyModuleGroup(tmpDir, "src/auth.contract.ts") == "auth"
    check classifyModuleGroup(tmpDir, "app/routes.tsx") == "routes"
    check classifyModuleGroup(tmpDir, "__tests__/routes.spec.tsx") == "routes"
    check classifyModuleGroup(tmpDir, "src/util.mjs") == "util"
    check classifyModuleGroup(tmpDir, "tests/util.test.mjs") == "util"
    check classifyModuleGroup(tmpDir, "lib/parser.py") == "parser"
    check classifyModuleGroup(tmpDir, "tests/test_parser.py") == "parser"
    check classifyModuleGroup(tmpDir, "app/billing.py") == "billing"
    check classifyModuleGroup(tmpDir, "tests/billing/test_billing.py") == "billing"
    check classifyModuleGroup(tmpDir, "src/engine.rs") == "engine"
    check classifyModuleGroup(tmpDir, "test/engine_test.rs") == "engine"
    check classifyModuleGroup(tmpDir, "pkg/worker/pool.go") == "worker"
    check classifyModuleGroup(tmpDir, "pkg/worker/pool_test.go") == "worker"
    check classifyModuleGroup(tmpDir, "cmd/cli.go") == "cli"
    check classifyModuleGroup(tmpDir, "cmd/cli_test.go") == "cli"

    check findPairedTests(tmpDir, "src/alpha.nim", "alpha") == @["tests/test_alpha.nim", "tests/test_alpha_extra.nim"]
    check findPairedTests(tmpDir, "src/auth/login.ts", "auth") == @["src/auth/login.test.ts"]
    check findPairedTests(tmpDir, "src/auth/login.test.ts", "auth") == newSeq[string]()
    check findPairedTests(tmpDir, "app/routes.tsx", "routes") == @["__tests__/routes.spec.tsx"]
    check findPairedTests(tmpDir, "src/util.mjs", "util") == @["tests/util.test.mjs"]
    check findPairedTests(tmpDir, "lib/parser.py", "parser") == @["tests/test_parser.py"]
    check findPairedTests(tmpDir, "app/billing.py", "billing") == @["tests/billing/test_billing.py"]
    check findPairedTests(tmpDir, "src/engine.rs", "engine") == @["test/engine_test.rs"]
    check findPairedTests(tmpDir, "pkg/worker/pool.go", "worker") == @["pkg/worker/pool_test.go"]
    check findPairedTests(tmpDir, "cmd/cli.go", "cli") == @["cmd/cli_test.go"]

    # Diff branch touching auth + parser + engine + cli
    discard gitExec(tmpDir, "checkout -q -b feat/poly-rollup")
    writeFile(tmpDir / "src" / "auth" / "login.ts", "export function login(u: string) { return u.length > 0; }\n")
    writeFile(tmpDir / "lib" / "parser.py", "def parse(s):\n    return len(s)\n")
    writeFile(tmpDir / "src" / "engine.rs", "pub fn run() -> bool { true }\n")
    discard gitExec(tmpDir, "add src/auth/login.ts lib/parser.py src/engine.rs")
    discard gitExec(tmpDir, "commit -q -m poly-diff")

    let (noGraphOut, noGraphCode) = runGardenInProcess(@[
      "review", "--diff", "--write", "reports/no-graph.md", "--project", proj, "--project-dir", tmpDir, "--json"
    ])
    check noGraphCode == 0
    let ngJson = parseJson(noGraphOut.strip())
    check ngJson["include_graph"].getBool() == false
    let ngMd = readFile(ngJson["written_report_path"].getStr())
    check ngMd.contains("## Module Group Rollup")
    check ngMd.contains("| Module Group | Files | Lines (+Add/-Del) | Paired Tests | Change Kinds |")
    check ngMd.contains("| `auth` | 1 | +1/-1 | 1 (`src/auth/login.test.ts`) | `modified` |")
    check ngMd.contains("| `engine` | 1 | +1/-1 | 1 (`test/engine_test.rs`) | `modified` |")
    check ngMd.contains("| `parser` | 1 | +2/-2 | 1 (`tests/test_parser.py`) | `modified` |")
    check ngMd.find("## Module Group Rollup") < ngMd.find("## Coverage Matrix")
    check not ngMd.contains("## Diff Group Graph")
    check not ngMd.contains("flowchart LR")

    let (graphOut, graphCode) = runGardenInProcess(@[
      "review", "--diff", "--graph", "--write", "reports/with-graph.md", "--project", proj, "--project-dir", tmpDir, "--json"
    ])
    check graphCode == 0
    let gJson = parseJson(graphOut.strip())
    check gJson["include_graph"].getBool() == true
    let gMd = readFile(gJson["written_report_path"].getStr())
    check gMd.contains("## Module Group Rollup")
    check gMd.contains("## Diff Group Graph")
    check gMd.contains("```mermaid\nflowchart LR\n")
    check gMd.contains("G0[\"auth (1 file(s), +1/-1, 1 paired test(s))\"]")
    check gMd.contains("G1[\"engine (1 file(s), +1/-1, 1 paired test(s))\"]")
    check gMd.contains("G2[\"parser (1 file(s), +2/-2, 1 paired test(s))\"]")
    check gMd.find("## Module Group Rollup") < gMd.find("## Diff Group Graph")
    check gMd.find("## Diff Group Graph") < gMd.find("## Coverage Matrix")

    let (helpOut, helpCode) = runGardenInProcess(@["review", "--help"])
    check helpCode == 0
    check helpOut.contains("--graph")

    let auditPlan = buildReviewPlan(
      projectDir = tmpDir,
      optProject = proj,
      optOrchAgent = "lead",
      mode = rmAudit,
      reviewerCount = 2
    )
    check auditPlan.wave1Reviewers.len == 2
    var checkedShard = false
    for r in auditPlan.wave1Reviewers:
      if r.profile == "investigation":
        checkedShard = true
        check r.prompt.contains("multi-lifecycle monoliths")
        check r.prompt.contains("V1/V2 coexistence")
        check r.prompt.contains("generic grab-bag modules")
        check r.prompt.contains("garden plant")
    check checkedShard
    check auditPlan.wave2MetaReviewer.prompt.contains("CRIT-MONOLITH-ACCRETION")
    check auditPlan.wave2MetaReviewer.prompt.contains("CRIT-CONVOLUTED-BLOAT")
    check auditPlan.wave2MetaReviewer.prompt.contains("non-contradiction boundary")
