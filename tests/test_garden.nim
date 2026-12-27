# tests/test_garden.nim
# Comprehensive unit & integration tests for Garden CLI and Guide management engine.

import std/[os, osproc, strutils, sequtils, json, times, unittest]
import ../src/guide
import ../src/seed
import ../src/germinate
import ../src/garden
import ../src/review
import ../src/update
import ../src/journal
import ./test_helpers

proc setupMockRhizo(name, whoJsonStr: string): string =
  let mockDir = getTempDir() / ("garden_mock_rhizo_" & name & "_" & $getCurrentProcessId())
  removeDir(mockDir)
  createDir(mockDir)
  writeFile(mockDir / "who.json", whoJsonStr)
  when defined(windows):
    let script = "@echo off\r\nif \"%~1\"==\"who\" (\r\n  type \"%~dp0who.json\"\r\n  exit /b 0\r\n)\r\nexit /b 0\r\n"
    writeFile(mockDir / "rhizo.cmd", script)
    writeFile(mockDir / "rhizo.bat", script)
  else:
    let script = "#!/bin/sh\nif [ \"$1\" = \"who\" ]; then\n  cat \"$(dirname \"$0\")/who.json\"\n  exit 0\nfi\nexit 0\n"
    let exe = mockDir / "rhizo"
    writeFile(exe, script)
    setFilePermissions(exe, {fpUserRead, fpUserWrite, fpUserExec})
  result = mockDir

suite "Garden Guide Management & Marker Suite":

  test "Guide install creates AGENTS.md if missing":
    let tmpDir = getTempDir() / ("garden_test_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let targetFile = tmpDir / "AGENTS.md"
    let (ok, msg) = installGuide(targetFile)
    check ok == true
    check fileExists(targetFile)
    check readFile(targetFile).contains(BeginMarker)
    check readFile(targetFile).contains(EndMarker)
    check checkGuide(targetFile) == gsInstalled

  test "Guide install is idempotent and updates in-place":
    let tmpDir = getTempDir() / ("garden_test_idempotent_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let targetFile = tmpDir / "AGENTS.md"
    writeFile(targetFile, "# Header\n\nSome custom text before.\n")
    
    # 1. First install
    let (ok1, _) = installGuide(targetFile)
    check ok1 == true
    let firstContent = readFile(targetFile)
    check firstContent.contains("Some custom text before.")
    check firstContent.contains(BeginMarker)

    # 2. Second install (idempotent update)
    let (ok2, msg2) = installGuide(targetFile)
    check ok2 == true
    check msg2.contains("Updated")
    let secondContent = readFile(targetFile)
    check secondContent.count(MarkerPrefix) == 1
    check secondContent.count(EndMarker) == 1
    check secondContent.contains("Some custom text before.")

  test "Guide uninstall removes block cleanly and preserves surrounding text":
    let tmpDir = getTempDir() / ("garden_test_uninstall_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let targetFile = tmpDir / "AGENTS.md"
    writeFile(targetFile, "# Root\n\n" & CanonicalGuideContent.strip() & "\n\n# Postscript\n")
    check checkGuide(targetFile) == gsInstalled

    let (ok, msg) = uninstallGuide(targetFile)
    check ok == true
    check checkGuide(targetFile) == gsNotFound
    let content = readFile(targetFile)
    check not content.contains(MarkerPrefix)
    check not content.contains(EndMarker)
    check content.contains("# Root")
    check content.contains("# Postscript")

  test "Guide malformed markers fail fast to prevent data loss":
    let tmpDir = getTempDir() / ("garden_test_malformed_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let targetFile = tmpDir / "AGENTS.md"
    # Unbalanced: BeginMarker present, EndMarker missing
    writeFile(targetFile, "# Broken\n" & BeginMarker & "\nIncomplete content without end.\n")
    check checkGuide(targetFile) == gsMalformed

    let (ok, msg) = installGuide(targetFile)
    check ok == false
    check msg.contains("Malformed markers")

  test "Guide v2.9 is layer-scoped with Ceremony Tiers and coordinates Garden skills cleanly":
    check GuideVersion == "v2.9"
    check CanonicalGuideContent.contains("<!-- BEGIN GARDEN GUIDE [v2.9] -->")
    check CanonicalGuideContent.contains("Layer 3")
    check CanonicalGuideContent.contains("RHIZO GUIDE")
    check CanonicalGuideContent.contains("VINE GUIDE")
    check CanonicalGuideContent.contains("Ceremony Tiers (`light` | `standard` | `epic/trellis`)")
    check CanonicalGuideContent.contains("`light`")
    check CanonicalGuideContent.contains("`standard`")
    check CanonicalGuideContent.contains("`epic` / `trellis`")
    check CanonicalGuideContent.contains("garden trellis discover")
    check CanonicalGuideContent.contains("--no-trellis")
    check CanonicalGuideContent.contains("vine submit --skeleton --seal")
    check CanonicalGuideContent.contains("Orchestrator Non-Implementation")
    check CanonicalGuideContent.contains("ask_question")
    check CanonicalGuideContent.contains("Fresh Subagent Per Task")
    check CanonicalGuideContent.contains("rhizo close <name>")
    check not CanonicalGuideContent.contains("Drillable Persistent Subagents")
    check not CanonicalGuideContent.contains("Sovereign Sessions & Subagent Prohibition")
    check not CanonicalGuideContent.contains("flight game")
    check not CanonicalGuideContent.contains("ExitGateDefeatDeviceViolation")
    check not CanonicalGuideContent.contains("Never Hijack or Kill Another Session's Active Listener")
    check not CanonicalGuideContent.contains("Unbootstrapped Session Identity Invariant")
    check CanonicalGuideContent.contains("frame-problem")
    check CanonicalGuideContent.contains("altitude-check")
    check CanonicalGuideContent.contains("prune-changeset")
    check CanonicalGuideContent.contains("orchestrate-swarm")
    check CanonicalGuideContent.contains("CRIT-WRONG-ALTITUDE")
    check CanonicalGuideContent.contains("CRIT-NARROW-BANDAID")
    check CanonicalGuideContent.contains("CRIT-CONVOLUTED-BLOAT")
    check CanonicalGuideContent.contains("CRIT-INVENTED-PATTERN")
    check CanonicalGuideContent.contains("CRIT-UNNECESSARY-HUNK")
    check CanonicalGuideContent.contains("CRIT-SIDE-EFFECT-BLOAT")
    check CanonicalGuideContent.contains("CRIT-TEST-BLOAT")
    check CanonicalGuideContent.contains("CRIT-HYGIENE-DRIFT")
    check CanonicalGuideContent.contains("Audit-Resolution Guard")
    check CanonicalGuideContent.contains("CRIT-HEURISTIC-SPEC")
    check CanonicalGuideContent.contains("CRIT-HEURISTIC-HANDWAVE")
    check CanonicalGuideContent.contains("git add <file>")
    check CanonicalGuideContent.contains("without auto-mutating `ROADMAP.md`")
    check CanonicalGuideContent.contains("Operator Status Update & `Logs:` Format")
    check CanonicalGuideContent.contains("[@agent](conversation://<uuid>)")
    check CanonicalGuideContent.contains("[file:line](file:///")
    check readFile(getCurrentDir() / "AGENTS.md").replace("\r\n", "\n").contains(CanonicalGuideContent.strip().replace("\r\n", "\n"))
    check readFile(getCurrentDir() / "skills" / "garden" / "SKILL.md").contains("Ceremony Tiers (`light` | `standard` | `epic/trellis`)")
    check readFile(getCurrentDir() / "SKILL.md") == readFile(getCurrentDir() / "skills" / "garden" / "SKILL.md")

suite "Garden CLI Compilation & Telemetry Suite":

  test "Garden binary compiles and outputs clean --help and --version":
    let (hOut, hCode) = runGardenInProcess(@["--help"])
    check hCode == 0
    check hOut.contains("Usage:")
    check hOut.contains("subcommand")
    check hOut.contains("launch")
    check hOut.contains("status")

    let (vOut, vCode) = runGardenInProcess(@["--version"])
    check vCode == 0
    check vOut.contains("garden v")
    check vOut.contains("0.2.49")

  test "Garden init generates garden.toml and installs guide":
    let tmpDir = getTempDir() / ("garden_test_init_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let (_, initCode) = captureRet(proc (): int = doInit(tmpDir, false))
    check initCode == 0
    check fileExists(tmpDir / "garden.toml")
    check fileExists(tmpDir / "AGENTS.md")
    check dirExists(tmpDir / "docs" / "addenda")
    check readFile(tmpDir / "garden.toml").contains("preferred_terminal")
    check readFile(tmpDir / "AGENTS.md").contains(BeginMarker)

  test "Garden status outputs valid JSON with --json":
    let (sOut, sCode) = captureRet(proc (): int = doStatus(true))
    if sCode != 0:
      checkpoint("status failed with code " & $sCode & ": " & sOut)
    check sCode == 0
    if sCode == 0:
      let j = parseJson(sOut.strip())
      check j.hasKey("project")
      check j.hasKey("rhizo")
      check j.hasKey("vine_strands")
      # When rhizo is active, it must parse as JArray or JObject, not JNull
      if j["rhizo"].kind == JArray:
        check j["rhizo"].len >= 0
        if j["rhizo"].len > 0:
          let first = j["rhizo"][0]
          check first.hasKey("agent") or first.hasKey("name")

  test "Garden prompts generates prompt cards in tmp directory and supports --inline":
    let (pOut, pCode) = captureRet(proc (): int = doPrompts("", "", "", "", false))
    check pCode == 0
    check pOut.contains("GARDEN SWARM BOOTSTRAP")
    check pOut.toLowerAscii.contains("architect")
    check pOut.toLowerAscii.contains("auditor")
    check pOut.toLowerAscii.contains("implement")
    check pOut.contains(".md")

    # Verify temp directory and worker files were created with both unique ID and role-prefixed names
    let tmpGarden = (if dirExists("/tmp"): "/tmp" else: getTempDir()) / "garden-garden"
    check dirExists(tmpGarden)
    check fileExists(tmpGarden / "all-workers.md")

    let (jOut, _) = captureRet(proc (): int = doPrompts("", "", "", "", true))
    let j = parseJson(jOut.strip())
    check j["workers"].len == 3
    for w in j["workers"]:
      let name = w["name"].getStr()
      let slug = w["role_slug"].getStr()
      check fileExists(tmpGarden / (name & ".md"))
      check fileExists(tmpGarden / (slug & "-" & name & ".md"))
      let content = readFile(tmpGarden / (name & ".md"))
      check content.contains("Unique Listener ID (agent_id)")
      check content.contains("Triad Role")
      check content.contains("export RHIZO_AGENT_ID=")
      check content.contains("export RHIZO_AGENT_NAME=")
      check content.contains("rhizo open")
      check content.contains("Continuous Ambient Ear")
      check content.contains("agentapi send-message")

    # Verify --inline flag produces raw 10-backtick fence blocks in stdout
    let (iOut, iCode) = captureRet(proc (): int = doPrompts("", "", "", "", false, inlineOutput = true))
    check iCode == 0
    check iOut.contains("``````````markdown")
    check iOut.contains("SWARM_RUNTIME_STATE")

  test "Garden prompts --worker and --role filter output to target worker":
    let (pOut, pCode) = captureRet(proc (): int = doPrompts("", "", "auditor", "", false))
    check pCode == 0
    check pOut.contains("auditor")
    check pOut.toLowerAscii.contains("auditor")
    check pOut.contains("Verification & Adversarial Auditor")
    check not pOut.contains("Staff Systems Architect")
    check not pOut.contains("DevEx & Implementation Lead")

    let (rOut, rCode) = captureRet(proc (): int = doPrompts("", "", "architect", "", false))
    check rCode == 0
    check rOut.contains("architect")
    check rOut.toLowerAscii.contains("architect")
    check rOut.contains("Staff Systems Architect")
    check not rOut.contains("DevEx & Implementation Lead")

  test "Garden prompts --json outputs structured json telemetry with decoupled roles and unique UIDs":
    let (jOut, jCode) = captureRet(proc (): int = doPrompts("", "", "", "", true))
    check jCode == 0
    let j = parseJson(jOut.strip())
    check j["count"].getInt() == 3
    check j["workers"].len == 3
    check j["workers"][0]["role_slug"].getStr() == "architect"
    check j["workers"][0]["name"].getStr().startsWith("garden-")
    check j["workers"][0]["name"].getStr() != "garden-architect"
    check j.hasKey("temp_dir")
    check j["workers"][0].hasKey("file_path")
    check not j["workers"][0].hasKey("copy_command")
    check fileExists(j["workers"][0]["file_path"].getStr())
    check j["workers"][0].hasKey("role_file_path")
    check fileExists(j["workers"][0]["role_file_path"].getStr())
    check j["workers"][0]["persona"].getStr().len > 0
    check j["workers"][0]["prompt"].getStr().contains(j["workers"][0]["name"].getStr())
    check j["workers"][0]["prompt"].getStr().contains("Unique Listener ID (agent_id)")

  test "Garden prompts --write outputs prompts to file":
    let tmpDir = getTempDir() / ("garden_test_prompts_write_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let outFile = tmpDir / "swarm-cards.md"
    let (_, pCode) = captureRet(proc (): int = doPrompts("", "", "", outFile, false))
    check pCode == 0
    check fileExists(outFile)
    let content = readFile(outFile)
    check content.contains("``````````markdown")
    check content.contains("architect")
    check content.contains("auditor")
    check content.contains("implementer")
    check content.contains("WORKER_READY")
    check content.contains("rhizo send --to")

  test "Garden launch defaults to prompt generation without requiring tmux":
    let (lOut, lCode) = captureRet(proc (): int = doLaunch("", "", "implementer", "", false))
    check lCode == 0
    check lOut.contains("DevEx & Implementation Lead")
    check lOut.contains(".md")
    check lOut.contains("CRITICAL ORCHESTRATOR MANDATE")
    check lOut.contains("rhizo listen")

    let (iOut, iCode) = captureRet(proc (): int = doLaunch("", "", "implementer", "", false, inlineOutput = true))
    check iCode == 0
    check iOut.contains("DevEx & Implementation Lead")
    check iOut.contains("``````````markdown")
    check iOut.contains("WORKER_READY")
    check iOut.contains("CRITICAL ORCHESTRATOR MANDATE")

  test "Garden respects GARDEN_SWARM_FILE and GARDEN_PROJECT_DIR environment variables":
    let tmpDir = getTempDir() / ("garden_test_env_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let customSwarm = tmpDir / "custom-swarm.json"
    let customJson = """{
      "project": "env-proj",
      "target_repo": "/tmp/env-proj",
      "workers": [
        {
          "name": "env-worker",
          "persona": "Custom Env Persona",
          "role": "Environment Validator",
          "harness": "Claude Code",
          "model": "claude-3-5-sonnet",
          "tags": ["env", "test"]
        }
      ]
    }"""
    writeFile(customSwarm, customJson)

    putEnv("GARDEN_SWARM_FILE", customSwarm)
    putEnv("GARDEN_PROJECT_DIR", tmpDir)
    defer:
      delEnv("GARDEN_SWARM_FILE")
      delEnv("GARDEN_PROJECT_DIR")

    let (pOut, pCode) = captureRet(proc (): int = doPrompts("", "", "", "", true))
    check pCode == 0
    let j = parseJson(pOut.strip())
    check j["count"].getInt() == 1
    check j["workers"][0]["name"].getStr() == "env-worker"
    check j["workers"][0]["prompt"].getStr().contains("Custom Env Persona")

  test "Garden auto-detects current harness from environment variables":
    let harnessEnvVars = ["ANTIGRAVITY_APP_DIR", "CLAUDE_CODE", "OPENCODE_DESKTOP", "OPENCODE_SESSION_ID", "CODEX_CLI", "CODEX_SESSION_ID", "PI_SESSION_ID"]
    var savedEnv: seq[tuple[k, v: string, present: bool]] = @[]
    for k in harnessEnvVars:
      savedEnv.add((k, getEnv(k, ""), existsEnv(k)))
      delEnv(k)
    defer:
      for item in savedEnv:
        if item.present: putEnv(item.k, item.v)
        else: delEnv(item.k)

    # 1. Antigravity IDE
    putEnv("ANTIGRAVITY_APP_DIR", "/Applications/Antigravity.app")
    let (pOut1, pCode1) = captureRet(proc (): int = doPrompts("", "", "", "", true))
    check pCode1 == 0
    let j1 = parseJson(pOut1.strip())
    check j1["workers"][0]["harness"].getStr() == "Antigravity IDE"
    delEnv("ANTIGRAVITY_APP_DIR")

    # 2. Claude Code CLI
    putEnv("CLAUDE_CODE", "1")
    let (pOut2, pCode2) = captureRet(proc (): int = doPrompts("", "", "", "", true))
    check pCode2 == 0
    let j2 = parseJson(pOut2.strip())
    check j2["workers"][0]["harness"].getStr() == "Claude Code CLI"
    delEnv("CLAUDE_CODE")

    # 3. OpenCode
    putEnv("OPENCODE_SESSION_ID", "sess_12345")
    let (pOut3, pCode3) = captureRet(proc (): int = doPrompts("", "", "", "", true))
    check pCode3 == 0
    let j3 = parseJson(pOut3.strip())
    check j3["workers"][0]["harness"].getStr() == "OpenCode"
    delEnv("OPENCODE_SESSION_ID")

    # 4. ChatGPT Desktop / Codex
    putEnv("CODEX_SESSION_ID", "codex_67890")
    let (pOut4, pCode4) = captureRet(proc (): int = doPrompts("", "", "", "", true))
    check pCode4 == 0
    let j4 = parseJson(pOut4.strip())
    check j4["workers"][0]["harness"].getStr() == "ChatGPT Desktop / Codex"
    delEnv("CODEX_SESSION_ID")

    # 5. Pi
    putEnv("PI_SESSION_ID", "pi_abcde")
    let (pOut5, pCode5) = captureRet(proc (): int = doPrompts("", "", "", "", true))
    check pCode5 == 0
    let j5 = parseJson(pOut5.strip())
    check j5["workers"][0]["harness"].getStr() == "Pi"
    delEnv("PI_SESSION_ID")

  test "Garden prompts references actual orchestrator without touching Redis aliases":
    let (pOut, pCode) = captureRet(proc (): int = doPrompts("", "", "", "", true, optOrchAgent = "custom-orch-lead"))
    check pCode == 0
    let j = parseJson(pOut.strip())
    check j.hasKey("orchestrator")
    check j["orchestrator"].getStr() == "custom-orch-lead"
    check j.hasKey("orchestrator_agent")
    check j["orchestrator_agent"].getStr() == "custom-orch-lead"

    # Verify generated prompts reference @custom-orch-lead directly, never a fake alias
    check j["workers"].len > 0
    let prompt0 = j["workers"][0]["prompt"].getStr()
    check prompt0.contains("@custom-orch-lead")
    check not prompt0.contains("-orchestrator")

  test "Garden roster-guard validates swarm members and quarantines alien agents":
    let (vOut, vCode) = captureRet(proc (): int = doRosterGuard("garden-architect", jsonOutput = true))
    check vCode == 0
    let vJson = parseJson(vOut.strip())
    check vJson["valid"].getBool() == true
    check vJson["status"].getStr() == "ROSTER_VERIFIED"

    let (aOut, aCode) = captureRet(proc (): int = doRosterGuard("totally-alien-agent", jsonOutput = true))
    check aCode != 0
    let aJson = parseJson(aOut.strip())
    check aJson["valid"].getBool() == false
    check aJson["status"].getStr() == "ALIEN_QUARANTINED"

    # Cluster audit mode
    let (auditOut, _) = captureRet(proc (): int = doRosterGuard("", jsonOutput = true))
    let auditJson = parseJson(auditOut.strip())
    check auditJson.hasKey("audit")
    check auditJson["audit"].getStr() == "ROSTER_AUDIT"
    check auditJson.hasKey("verified_count")
    check auditJson.hasKey("alien_count")

  test "Garden session save, load, and clear lifecycle (zero on-disk JSON)":
    let tmpDir = getTempDir() / ("garden_session_test_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let (_, sCode) = captureRet(proc (): int = doSession("save", agentName = "test-gardener", role = "architect", projectDir = tmpDir))
    check sCode == 0
    check not fileExists(tmpDir / ".garden" / "session.json")

    let (lOut, lCode) = captureRet(proc (): int = doSession("load", projectDir = tmpDir, jsonOutput = true))
    check lCode == 0
    let lJson = parseJson(lOut.strip())
    check lJson["on_disk_json"].getBool() == false

    let (_, cCode) = captureRet(proc (): int = doSession("clear", projectDir = tmpDir))
    check cCode == 0
    check not fileExists(tmpDir / ".garden" / "session.json")

  test "Garden procedural whimsical persona generation":
    var names: seq[string] = @[]
    for role in ["architect", "auditor", "implementer"]:
      for proj in ["garden", "gearmulator", "astro-station", "dragon-vault"]:
        let persona = pickWhimsicalPersona(role, proj)
        check persona.contains("-")
        check persona notin ["Bramblestitch", "Prickle-Thistle", "Moss-Weaver", "Marcus Vance", "Elena Rostova", "Caleb Thorne"]
        names.add(persona)

    var unique: seq[string] = @[]
    for n in names:
      if n notin unique: unique.add(n)
    check unique.len >= 6

  test "Adaptive on-ramp surfaces available idle cluster peers and suggested repurpose commands":
    let (jOut, jCode) = captureRet(proc (): int = doPrompts("", "", "", "", true))
    check jCode == 0
    let j = parseJson(jOut.strip())
    check j.hasKey("fast_path")
    check j.hasKey("already_listening")
    check j.hasKey("idle_cluster_peers")
    check j.hasKey("foreign_project_peers")
    check j.hasKey("busy_cluster_peers")
    check j.hasKey("suggested_repurpose_commands")

  test "Garden repurpose CLI reassigns workers and emits structured JSON":
    let (rOut, rCode) = captureRet(proc (): int =
      doRepurpose(@["test-idle-agent"], projectParam = "test-garden-proj", roleParam = "Staff Systems Architect", tagsParam = "test,systems", jsonOutput = true)
    )
    check rCode == 0
    let rJson = parseJson(rOut.strip())
    check rJson["status"].getStr() == "ok"
    check rJson["action"].getStr() == "repurpose"
    check rJson["project"].getStr() == "test-garden-proj"
    check rJson["repurposed_count"].getInt() == 1
    check rJson["repurposed_workers"][0]["agent"].getStr() == "test-idle-agent"
    check rJson["repurposed_workers"][0]["role"].getStr() == "Staff Systems Architect"
    check rJson["repurposed_workers"][0]["mode"].getStr() == "direct"

  test "Garden repurpose supports --self-tag capability handshake":
    let (sOut, sCode) = captureRet(proc (): int =
      doRepurpose(@["test-handshake-agent"], projectParam = "test-garden-proj", selfTag = true, expectedTagsParam = "nim,qa,audit", jsonOutput = true)
    )
    check sCode == 0
    let sJson = parseJson(sOut.strip())
    check sJson["status"].getStr() == "ok"
    check sJson["action"].getStr() == "repurpose"
    check sJson["repurposed_workers"][0]["mode"].getStr() == "self_tag"

  test "Garden repurpose negative control: busy worker rejected without --force, overrides with --force":
    let pidStr = $getCurrentProcessId()
    let busyAgent = "garden-test-busy-" & pidStr
    let targetProj = "garden-test-proj-" & pidStr
    let whoPayload = $(%*[ %*{
      "agent": busyAgent,
      "project": targetProj,
      "status": "ACTIVE",
      "listener": "LISTENING",
      "state": "BUSY (Hermetic busy test)",
      "tags": [targetProj, "worker"]
    } ])
    let mockDir = setupMockRhizo("busy", whoPayload)
    let origPath = getEnv("PATH", "")
    putEnv("PATH", mockDir & $PathSep & origPath)
    defer:
      putEnv("PATH", origPath)
      removeDir(mockDir)

    # 1. Attempting without --force fails
    let (errOut, errCode) = runGardenInProcess(@["repurpose", busyAgent, "--project", targetProj, "--role", "Staff Systems Architect", "--json"])
    check errCode != 0
    let errJson = parseJson(errOut.strip())
    check errJson["status"].getStr() == "error"
    check errJson["error"].getStr().contains("BUSY")

    # 2. Overriding with --force succeeds
    let (fOut, fCode) = runGardenInProcess(@["repurpose", busyAgent, "--project", targetProj, "--role", "Staff Systems Architect", "--force", "--json"])
    check fCode == 0
    let fJson = parseJson(fOut.strip())
    check fJson["status"].getStr() == "ok"
    check fJson["repurposed_workers"][0]["agent"].getStr() == busyAgent

  test "Garden repurpose negative control: foreign project worker rejected without --allow-cross-project, overrides with flag":
    let pidStr = $getCurrentProcessId()
    let foreignAgent = "garden-test-foreign-" & pidStr
    let originalProj = "garden-foreign-proj-" & pidStr
    let whoPayload = $(%*[ %*{
      "agent": foreignAgent,
      "project": originalProj,
      "status": "ACTIVE",
      "listener": "LISTENING",
      "state": "IDLE",
      "tags": [originalProj, "worker"]
    } ])
    let mockDir = setupMockRhizo("foreign", whoPayload)
    let origPath = getEnv("PATH", "")
    putEnv("PATH", mockDir & $PathSep & origPath)
    defer:
      putEnv("PATH", origPath)
      removeDir(mockDir)

    # 1. Attempting without --allow-cross-project fails with cross-project rejection error
    let (errOut, errCode) = runGardenInProcess(@["repurpose", foreignAgent, "--project", "test-anti-poach-proj", "--role", "Staff Systems Architect", "--json"])
    check errCode != 0
    let errJson = parseJson(errOut.strip())
    check errJson["status"].getStr() == "error"
    check errJson["error"].getStr().contains("Cross-project")

    # 2. Overriding with --allow-cross-project succeeds
    let (fOut, fCode) = runGardenInProcess(@["repurpose", foreignAgent, "--project", "test-anti-poach-proj", "--role", "Staff Systems Architect", "--allow-cross-project", "--json"])
    check fCode == 0
    let fJson = parseJson(fOut.strip())
    check fJson["status"].getStr() == "ok"
    check fJson["repurposed_workers"][0]["agent"].getStr() == foreignAgent

  test "Garden prompts fast-path skips card generation when project active workers >= target":
    let tmpDir = getTempDir() / ("garden_fast_path_test_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)
    
    # Create single-worker standing swarm (prompts / Codex CLI) matching current active worker (garden-botanist)
    let swarmFile = tmpDir / "test-fast-swarm.json"
    writeFile(swarmFile, $(%*{
      "project": "garden",
      "target_repo": tmpDir,
      "orchestrator": "test-orch",
      "execution_mode": "prompts",
      "workers": [
        {
          "name": "garden-botanist",
          "role": "Ceremony & Swarm On-Ramp Lead",
          "harness": "Codex CLI"
        }
      ]
    }))

    # 1. Fast-Path Activated (without --force-prompts) if active garden standing workers exist on cluster
    var hasActiveGardenWorker = false
    try:
      let (whoOut, whoCode) = execShellCmdEx("rhizo who --project garden --json")
      if whoCode == 0 and whoOut.strip().len > 0:
        let parsed = parseJson(whoOut.strip())
        let list = if parsed.kind == JArray: parsed elif parsed.hasKey("agents"): parsed["agents"] else: newJArray()
        for item in list:
          let lis = item.getOrDefault("listener").getStr("").toUpperAscii()
          let name = item.getOrDefault("agent").getStr("")
          if lis == "LISTENING" and name == "garden-botanist":
            hasActiveGardenWorker = true
            break
    except CatchableError:
      hasActiveGardenWorker = false

    if hasActiveGardenWorker:
      let (fpOut, fpCode) = runGardenInProcess(@["prompts", "-f", swarmFile, "--json"])
      check fpCode == 0
      let fpJson = parseJson(fpOut.strip())
      check fpJson["fast_path"].getBool() == true
      check fpJson["active_workers_count"].getInt() >= 1

    # 2. Force Prompts Flag overrides fast-path
    let (forceOut, forceCode) = runGardenInProcess(@["prompts", "-f", swarmFile, "--force-prompts", "--json"])
    check forceCode == 0
    let forceJson = parseJson(forceOut.strip())
    check forceJson["fast_path"].getBool() == false
    check forceJson["count"].getInt() == 1
    check forceJson["workers"].len == 1

    # 3. Deterministic Fast-Path vs Subagent Mode negative controls (without --subagent / --task)
    let mockProj = "test-fp-mode-" & $getCurrentProcessId()
    defer: (try: removeDir(getGardenTempDir(mockProj)) except CatchableError: discard)
    let mockWorker = mockProj & "-standing"
    let standingSwarmFile = tmpDir / "standing-swarm.json"
    writeFile(standingSwarmFile, $(%*{
      "project": mockProj,
      "target_repo": tmpDir,
      "orchestrator": "test-orch",
      "workers": [
        {
          "name": mockWorker,
          "role": "Ceremony & Swarm On-Ramp Lead",
          "role_slug": "implementer"
        }
      ]
    }))
    let mockWho = $(%*[ %*{
      "agent": mockWorker,
      "project": mockProj,
      "status": "ACTIVE",
      "listener": "LISTENING",
      "state": "IDLE",
      "tags": [mockProj, "implementer"]
    } ])
    let mockDir = setupMockRhizo("fastpath_mode", mockWho)
    let origPath = getEnv("PATH", "")
    putEnv("PATH", mockDir & $PathSep & origPath)
    defer:
      putEnv("PATH", origPath)
      removeDir(mockDir)

    # 3a. Standing mode (--mode prompts --harness "Codex CLI") activates fast-path
    let (pFpOut, pFpCode) = runGardenInProcess(@["prompts", "-f", standingSwarmFile, "--mode", "prompts", "--harness", "Codex CLI", "--json"])
    check pFpCode == 0
    let pFpJson = parseJson(pFpOut.strip())
    check pFpJson["fast_path"].getBool() == true
    check pFpJson["execution_mode"].getStr() == "prompts"
    check pFpJson["active_workers_count"].getInt() == 1

    # 3b. --mode subagents (without --subagent or --task) must NEVER fast-path
    let (subModeOut, subModeCode) = runGardenInProcess(@["prompts", "-f", standingSwarmFile, "--mode", "subagents", "--json"])
    check subModeCode == 0
    let subModeJson = parseJson(subModeOut.strip())
    check subModeJson["fast_path"].getBool() == false
    check subModeJson["execution_mode"].getStr() == "subagents"
    check subModeJson["workers"].len == 1
    check subModeJson["workers"][0]["subagent_brief"].getStr().contains("Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene)")

    # 3c. --harness "Antigravity IDE" (auto -> subagents, without --subagent or --task) must NEVER fast-path
    let (agyOut, agyCode) = runGardenInProcess(@["prompts", "-f", standingSwarmFile, "--harness", "Antigravity IDE", "--json"])
    check agyCode == 0
    let agyJson = parseJson(agyOut.strip())
    check agyJson["fast_path"].getBool() == false
    check agyJson["execution_mode"].getStr() == "subagents"
    check agyJson["workers"].len == 1
    check agyJson["workers"][0]["subagent_brief"].getStr().contains("Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene)")

    # 3d. --mode subagents --inline (without --subagent) emits --- SUBAGENT BRIEF blocks and omits standing fast-path banner
    let (inlOut, inlCode) = runGardenInProcess(@["prompts", "-f", standingSwarmFile, "--mode", "subagents", "--inline"])
    check inlCode == 0
    check inlOut.contains("--- SUBAGENT BRIEF: @" & mockWorker & " ---")
    check inlOut.contains("Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene)")
    check not inlOut.contains("ACTIVE & LISTENING WORKERS IN THIS PROJECT")

  test "Negative control: Zero on-disk JSON verification across init, prompts, status, roadmap, review":
    let tmpDir = getTempDir() / ("garden_zero_json_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    # 1. Garden init
    let (_, iCode) = captureRet(proc(): int = doInit(tmpDir, false))
    check iCode == 0
    check not fileExists(tmpDir / "garden-swarm.json")
    check not fileExists(tmpDir / ".garden" / "roadmap.json")
    check not fileExists(tmpDir / ".garden" / "session.json")

    # 2. Plant seed and run roadmap
    let (_, plCode) = captureRet(proc(): int = doPlant("Zero JSON Seed", "v1.0", "", "", "", tmpDir, false, false))
    check plCode == 0
    let (_, rCode) = captureRet(proc(): int = doRoadmap("", tmpDir, false, true))
    check rCode == 0
    check fileExists(tmpDir / "ROADMAP.md")
    check not fileExists(tmpDir / ".garden" / "roadmap.json")
    check not fileExists(tmpDir / "garden-swarm.json")
    check not fileExists(tmpDir / ".garden" / "session.json")

    # 3. Prompts generation
    let (_, pCode) = runGardenInProcess(@["prompts", "--project-dir", tmpDir, "--json"])
    check pCode == 0
    check not fileExists(tmpDir / "garden-swarm.json")
    check not fileExists(tmpDir / ".garden" / "roadmap.json")
    check not fileExists(tmpDir / ".garden" / "session.json")

    # 4. Review generation (audit mode in isolated git repo)
    let gitRepo = tmpDir / "review-repo"
    let revProj = "zero-json-rev-" & $getCurrentProcessId()
    createDir(gitRepo / "src")
    writeFile(gitRepo / "src" / "sample.nim", "proc hello*(): string = \"hi\"\n")
    for gitCmd in [
      "git -C " & quoteShell(gitRepo) & " init -q",
      "git -C " & quoteShell(gitRepo) & " config core.autocrlf false",
      "git -C " & quoteShell(gitRepo) & " config user.email test@example.com",
      "git -C " & quoteShell(gitRepo) & " config user.name Test",
      "git -C " & quoteShell(gitRepo) & " add src/sample.nim",
      "git -C " & quoteShell(gitRepo) & " commit -q -m init"
    ]:
      let (gOut, gInit) = execCmdEx(gitCmd)
      discard gOut
      check gInit == 0
    defer: (try: removeDir(getGardenTempDir(revProj)) except CatchableError: discard)
    let (revOut, revCode) = runGardenInProcess(@["review", "--audit", "--paths", "src", "--project", revProj, "--project-dir", gitRepo, "--json"])
    check revCode == 0
    let revJson = parseJson(revOut.strip())
    let revTmpDir = revJson["temp_dir"].getStr()
    check dirExists(revTmpDir)
    for path in walkDirRec(gitRepo):
      check not path.endsWith(".json")
    for path in walkDirRec(revTmpDir):
      check not path.endsWith(".json")

suite "Role-Aware Bootstrap & Harness Wakeup Suite":

  test "resolveWorkerProfile correctly handles explicit profiles":
    var wImpl = WorkerSpec(name: "worker-1", role: "Custom", profile: "implementation")
    check resolveWorkerProfile(wImpl) == wpImplementation

    var wInvestig = WorkerSpec(name: "worker-2", role: "Custom", profile: "investigation")
    check resolveWorkerProfile(wInvestig) == wpInvestigation

    var wVerif = WorkerSpec(name: "worker-3", role: "Custom", profile: "verification")
    check resolveWorkerProfile(wVerif) == wpVerification

    var wAudit = WorkerSpec(name: "worker-4", role: "Custom", profile: "audit")
    check resolveWorkerProfile(wAudit) == wpAudit

  test "resolveWorkerProfile correctly handles custom role with no 'audit' in name":
    var wSentinel = WorkerSpec(name: "sentinel", role: "Security Arbiter", profile: "audit")
    check resolveWorkerProfile(wSentinel) == wpAudit

    var wReviewer = WorkerSpec(name: "reviewer", role: "Architecture Reviewer", profile: "investigation")
    check resolveWorkerProfile(wReviewer) == wpInvestigation

    var wBench = WorkerSpec(name: "benchmarker", role: "Performance Tester", profile: "verification")
    check resolveWorkerProfile(wBench) == wpVerification

  test "resolveWorkerProfile legacy fallback without explicit profile":
    var wAuditRole = WorkerSpec(name: "worker-a", role: "Verification & Adversarial Auditor")
    check resolveWorkerProfile(wAuditRole) == wpAudit

    var wVerifTags = WorkerSpec(name: "worker-b", role: "Tester", tags: @["qa", "test"])
    check resolveWorkerProfile(wVerifTags) == wpVerification

    var wInvestigRole = WorkerSpec(name: "worker-c", role: "Research & Analysis")
    check resolveWorkerProfile(wInvestigRole) == wpInvestigation

    var wDefault = WorkerSpec(name: "worker-d", role: "General Lead")
    check resolveWorkerProfile(wDefault) == wpImplementation

  test "generateWorkerPrompt for investigator does NOT contain strand creation, changelog, or submit":
    let cfg = SwarmConfig(project: "testproj", targetRepo: "/tmp/testrepo", orchestrator: "orch")
    let w = WorkerSpec(
      name: "analyst",
      persona: "Briar",
      role: "Architecture Investigator",
      harness: "Claude Code CLI",
      tags: @["testproj", "investigation"],
      profile: "investigation",
      systemPrompt: "Investigate contracts."
    )
    let prompt = generateWorkerPrompt(cfg, w)
    check prompt.contains("Profile / Capability**: Investigation & Review (Non-Modifying / Read-Only)")
    check prompt.contains("NON-IMPLEMENTING / READ-ONLY")
    check prompt.contains("You MUST NOT edit application source files")
    check prompt.contains("GATE A (DESIGN & RFC ANTI-HEURISTIC GATE)")
    check prompt.contains("CRIT-HEURISTIC-SPEC")
    check prompt.contains("GATE A ALTITUDE CHECK (`altitude-check` Checkpoints 1–2 & `frame-problem`)")
    check prompt.contains("CRIT-WRONG-ALTITUDE")
    check prompt.contains("CRIT-NARROW-BANDAID")
    check prompt.contains("CRIT-CONVOLUTED-BLOAT")
    check not prompt.contains("vine new")
    check not prompt.contains("vine submit")
    check not prompt.contains("CHANGELOG.md")
    check not prompt.contains("vine changelog")

  test "generateWorkerPrompt for verifier allows running checks, forbids modifying source/tests":
    let cfg = SwarmConfig(project: "testproj", targetRepo: "/tmp/testrepo", orchestrator: "orch")
    let w = WorkerSpec(
      name: "tester",
      persona: "Thistle",
      role: "Performance Verifier",
      harness: "Claude Code CLI",
      tags: @["testproj", "qa"],
      profile: "verification",
      systemPrompt: "Verify test suite."
    )
    let prompt = generateWorkerPrompt(cfg, w)
    check prompt.contains("Profile / Capability**: Verification & Quality Assurance")
    check prompt.contains("VERIFICATION & QA ENGINEER")
    check prompt.contains("Execute test suites, linters, static analyzers")
    check prompt.contains("You must NEVER modify application source code")
    check not prompt.contains("vine submit")
    check not prompt.contains("vine new")
    check not prompt.contains("vine changelog")

  test "generateWorkerPrompt for auditor contains Key 3 Six-Pillar Anti-Heuristic audit and prohibits self-audit":
    let cfg = SwarmConfig(project: "testproj", targetRepo: "/tmp/testrepo", orchestrator: "orch")
    let w = WorkerSpec(
      name: "sentinel", # Notice: NO 'audit' in name!
      persona: "Rowan",
      role: "Integrity Gatekeeper", # Notice: NO 'audit' in role!
      harness: "Claude Code CLI",
      tags: @["testproj", "gate"],
      profile: "audit",
      systemPrompt: "Enforce Key 3."
    )
    let prompt = generateWorkerPrompt(cfg, w)
    check prompt.contains("Profile / Capability**: Adversarial Audit (Key 3 Gate)")
    check prompt.contains("Key 3 Adversarial Auditor Protocol")
    check prompt.contains("Verify the Six Pillars (Gate C)")
    check prompt.contains("CRIT-UNPURGED-LEGACY")
    check prompt.contains("Anti-Heuristic & Non-Arbitrary Decision Logic")
    check prompt.contains("CRIT-HEURISTIC-HANDWAVE")
    check prompt.contains("CRIT-HEURISTIC-SPEC")
    check prompt.contains("Altitude Check (Checkpoint 3 alongside Pillar 6)")
    check prompt.contains("CRIT-WRONG-ALTITUDE")
    check prompt.contains("CRIT-NARROW-BANDAID")
    check prompt.contains("CRIT-CONVOLUTED-BLOAT")
    check prompt.contains("Altitude Framing")
    check prompt.contains("frame-problem")
    check prompt.contains("Changeset Minimalism (`prune-changeset` Checkpoint 2)")
    check prompt.contains("CRIT-INVENTED-PATTERN")
    check prompt.contains("CRIT-UNNECESSARY-HUNK")
    check prompt.contains("CRIT-SIDE-EFFECT-BLOAT")
    check prompt.contains("CRIT-TEST-BLOAT")
    check prompt.contains("CRIT-HYGIENE-DRIFT")
    check prompt.contains("Audit-Resolution Guard")
    check prompt.contains("vine audit reject")
    check prompt.contains("vine audit approve")
    check prompt.contains("--ticket <hex>")
    check prompt.contains("--evidence")
    check prompt.contains("--listen")
    check not prompt.contains("--weave")
    check prompt.contains("MERGE-CLERK DECOUPLING INVARIANT")
    check prompt.contains("SELF-AUDIT IS STRICTLY FORBIDDEN")
    check prompt.contains("ZERO IMPLEMENTATION EDITING")
    check not prompt.contains("vine submit")
    check not prompt.contains("vine new")

  test "generateWorkerPrompt for implementer contains strand, changelog, gate, submit":
    let cfg = SwarmConfig(project: "testproj", targetRepo: "/tmp/testrepo", orchestrator: "orch")
    let w = WorkerSpec(
      name: "builder",
      persona: "Fern",
      role: "DevEx Lead",
      harness: "Claude Code CLI",
      tags: @["testproj", "dev"],
      profile: "implementation",
      systemPrompt: "Implement cleanly."
    )
    let prompt = generateWorkerPrompt(cfg, w)
    check prompt.contains("Profile / Capability**: Implementation & Feature Engineering")
    check prompt.contains("vine new <task_id>")
    check prompt.contains("Vine tracks strand identity in `.git/config`")
    check prompt.contains("zero on-disk `.vine.json` state files")
    check prompt.contains("vine changelog")
    check prompt.contains("--section <Added|Changed|Fixed>")
    check prompt.contains("--local")
    check prompt.contains("vine changelog --list --epic epic/<slug>")
    check prompt.contains("vine changelog --assemble --epic epic/<slug>")
    check prompt.contains("ExitGateEpicIntegration = 13")
    check prompt.contains("vine gate")
    check prompt.contains("vine submit")
    check prompt.contains("Two-Point Diff Mandate")
    check prompt.contains("Gate B (Anti-Heuristic Implementation & Decision-Mechanism Disclosure in Claim Bundle)")
    check prompt.contains("Gate B Altitude Framing Disclosure (`altitude-check` Checkpoint 3)")
    check prompt.contains("Gate B Pre-Submit Self-Prune (`prune-changeset` Checkpoint 1)")
    check prompt.contains("Altitude Framing & Changeset Minimalism")
    check prompt.contains("Replacement Purge")
    check prompt.contains("Audit-Resolution Guard")
    check prompt.contains("git add <path>")
    check prompt.contains("Altitude Framing")
    check prompt.contains("Module Cohesion")
    check prompt.contains("Modularization Opportunities Spotted")
    check prompt.contains("CRIT-NARROW-BANDAID")
    check prompt.contains("CRIT-MONOLITH-ACCRETION")
    check prompt.contains("CRIT-CONVOLUTED-BLOAT")
    check prompt.contains("frame-problem")
    check prompt.contains("YOU ARE NOT THE AUDITOR")

  test "generateWorkerPrompt for Codex uses RHIZO_WAKE, distinguishes payload from wake, and forbids scheduled polling":
    let cfg = SwarmConfig(project: "testproj", targetRepo: "/tmp/testrepo", orchestrator: "orch")
    let w = WorkerSpec(
      name: "builder",
      persona: "Fern",
      role: "DevEx Lead",
      harness: "ChatGPT Desktop / Codex",
      tags: @["testproj", "dev"],
      profile: "implementation",
      systemPrompt: "Implement cleanly."
    )
    let prompt = generateWorkerPrompt(cfg, w)
    check prompt.contains("Codex Native Wakeup Protocol (`RHIZO_WAKE`)")
    check prompt.contains("send_message_to_thread")
    check prompt.contains("Distinguish Payload Transport from Idle Wakeup")
    check prompt.contains("Scheduled Polling & Watchdogs PROHIBITED")
    check not prompt.contains("STEP 1: INSPECT COMPLETED BACKGROUND LISTENER")
    # Verify hook install is commented or optional, not unconditionally executed
    check prompt.contains("# rhizo hook install --codex")

  test "generateWorkerPrompt for OpenCode / Pi does not instruct worker to run blocking listener":
    let cfg = SwarmConfig(project: "testproj", targetRepo: "/tmp/testrepo", orchestrator: "orch")
    let w = WorkerSpec(
      name: "builder",
      persona: "Fern",
      role: "DevEx Lead",
      harness: "OpenCode",
      tags: @["testproj", "dev"],
      profile: "implementation",
      systemPrompt: "Implement cleanly."
    )
    let prompt = generateWorkerPrompt(cfg, w)
    check prompt.contains("Multiplexed Router & In-Process Ear Active")
    check prompt.contains("DO NOT launch a redundant blocking shell listener")
    check prompt.contains("rhizo session register")
    check not prompt.contains("Arm single-shot listener for incoming directives:\nrhizo listen")

  test "generateWorkerPrompt for Antigravity uses continuous ambient ear and lifecycle hooks":
    let cfg = SwarmConfig(
      project: "testproj",
      targetRepo: "/tmp/testproj",
      orchestrator: "lead",
      orchestratorAgent: "lead"
    )
    let w = WorkerSpec(
      name: "agy-coder",
      persona: "Sequoia",
      role: "Systems Architect",
      harness: "Antigravity IDE",
      tags: @["testproj", "systems"],
      profile: "implementation",
      systemPrompt: "Architect cleanly."
    )
    let prompt = generateWorkerPrompt(cfg, w)
    # Section 2 checks
    check prompt.contains("rhizo hook install --antigravity --agent \"agy-coder\"")
    check prompt.contains("Multiplexed Router & Session Registry Active")
    check prompt.contains("Continuous Ambient Ear & Hooks")
    check prompt.contains("agentapi send-message")
    check prompt.contains("rhizo session register")
    check not prompt.contains("Arm single-shot listener for incoming directives:\nrhizo listen")
    # Section 3 checks: no obsolete manual run_command WaitMsBeforeAsync=500 non-yield invariant
    check not prompt.contains("MANDATORY ANTIGRAVITY NON-YIELD INVARIANT")
    check not prompt.contains("run_command(WaitMsBeforeAsync=500)")
    check prompt.contains("MULTIPLEXED ROUTER EXECUTION")
    # Section 4 checks
    check prompt.contains("Multiplexed Router & Session Registry Active")
    check not prompt.contains("Single-Shot Blocking")
    # Section 7 checks
    check prompt.contains("Multiplexed Router")
    check prompt.contains("Continuous Ambient Ear")
    check prompt.contains("rhizo router")

  test "generateWorkerPrompt for Claude Code and Codex retain single-shot blocking listener discipline":
    let cfg = SwarmConfig(
      project: "testproj",
      targetRepo: "/tmp/testproj",
      orchestrator: "lead",
      orchestratorAgent: "lead"
    )
    let wClaude = WorkerSpec(
      name: "claude-coder",
      persona: "Briar",
      role: "Systems Architect",
      harness: "Claude Code CLI",
      tags: @["testproj", "systems"],
      profile: "implementation",
      systemPrompt: "Build cleanly."
    )
    let pClaude = generateWorkerPrompt(cfg, wClaude)
    check pClaude.contains("Arm single-shot listener for incoming directives:\nrhizo listen \"claude-coder\"")
    check pClaude.contains("Single-Shot Blocking")
    check pClaude.contains("rhizo listen")
    check not pClaude.contains("Continuous Ambient Ear")

    let wCodex = WorkerSpec(
      name: "codex-coder",
      persona: "Cedar",
      role: "Systems Architect",
      harness: "ChatGPT Desktop / Codex",
      tags: @["testproj", "systems"],
      profile: "implementation",
      systemPrompt: "Build cleanly."
    )
    let pCodex = generateWorkerPrompt(cfg, wCodex)
    check pCodex.contains("Arm single-shot listener for incoming directives:\nrhizo listen \"codex-coder\"")
    check pCodex.contains("Single-Shot Blocking")
    check pCodex.contains("RHIZO_WAKE")

  test "SKILL.md is reconciled with skills/garden/SKILL.md":
    let rootSkill = readFile(getCurrentDir() / "SKILL.md").replace("\r\n", "\n")
    let pkgSkill = readFile(getCurrentDir() / "skills" / "garden" / "SKILL.md").replace("\r\n", "\n")
    check rootSkill == pkgSkill

  test "hasHelpFlag detects --help, -h, help and respects -- barrier":
    check hasHelpFlag(@["--help"])
    check hasHelpFlag(@["-h"])
    check hasHelpFlag(@["help"])
    check hasHelpFlag(@["some", "--help"])
    check not hasHelpFlag(@["some", "--"])
    check not hasHelpFlag(@["some", "--", "--help"])
    check not hasHelpFlag(@["some", "--other"])

  test "garden binary handles --help on subcommands without executing them":
    let subcmds = @["init", "plant", "roadmap", "germinate", "repurpose", "prompts", "launch", "review", "status", "journal", "doctor", "release", "trellis", "guide", "update"]
    for s in subcmds:
      let (outp, code) = runGardenInProcess(@[s, "--help"])
      check code == 0
      check outp.contains("Usage: garden " & s)

    # Test help <subcmd> syntax
    let (outp2, code2) = runGardenInProcess(@["help", "init"])
    check code2 == 0
    check outp2.contains("Usage: garden init")

  test "parseTomlSwarmConfig extracts worker profile and capability correctly":
    let toml = """
[project]
name = "custom-toml-proj"

[orchestrator]
name = "lead"
agent = "lead-orch"

[[workers]]
name = "reviewer"
persona = "Sage"
role = "Code Reviewer"
profile = "investigation"
harness = "Claude Code CLI"
system_prompt = "Review code carefully."
opposing_priority = "Thoroughness"
tags = ["custom-toml-proj", "reviewer"]

[[workers]]
name = "tester"
persona = "Flint"
role = "Test Verifier"
capability = "verification"
tags = ["custom-toml-proj", "tester"]

[[workers]]
name = "auditor"
persona = "Adversary"
role = "Security Auditor"
profile = "audit"
"""
    let j = parseTomlSwarmConfig(toml)
    check j["project"].getStr() == "custom-toml-proj"
    check j["orchestrator"]["name"].getStr() == "lead"
    check j["workers"].len == 3

    check j["workers"][0]["name"].getStr() == "reviewer"
    check j["workers"][0]["profile"].getStr() == "investigation"
    check j["workers"][0]["role"].getStr() == "Code Reviewer"

    check j["workers"][1]["name"].getStr() == "tester"
    check j["workers"][1]["capability"].getStr() == "verification"

    check j["workers"][2]["name"].getStr() == "auditor"
    check j["workers"][2]["profile"].getStr() == "audit"

  test "loadSwarmConfig parses profile from custom swarm TOML file":
    let tmpDir = getTempDir() / "garden_toml_test_" & $getCurrentProcessId()
    createDir(tmpDir)
    defer: (try: removeDir(tmpDir) except CatchableError: discard)

    let tomlPath = tmpDir / "swarm.toml"
    let tomlContent = """
[project]
name = "toml-swarm-test"

[[workers]]
name = "investigator"
persona = "Sherlock"
role = "Read-Only Inspector"
profile = "investigation"
harness = "Claude Code CLI"

[[workers]]
name = "auditor"
persona = "Judge"
role = "Independent Auditor"
profile = "audit"
"""
    writeFile(tomlPath, tomlContent)

    let cfg = loadSwarmConfig(projectDir = tmpDir, swarmFilePath = tomlPath)
    check cfg.project == "toml-swarm-test"
    check cfg.workers.len == 2
    check cfg.workers[0].name.endsWith("investigator")
    check cfg.workers[0].profile == "investigation"
    check cfg.workers[1].roleSlug == "auditor"
    check cfg.workers[1].profile == "audit"

    # Verify generated prompt for investigator does NOT contain strand creation or commit
    let invPrompt = generateWorkerPrompt(cfg, cfg.workers[0])
    check invPrompt.contains("Profile / Capability**: Investigation & Review (Non-Modifying / Read-Only)")
    check not invPrompt.contains("vine new <task_id>")
    check not invPrompt.contains("vine changelog")

suite "Strict Unknown Flag Rejection & Intuitive Synonyms Suite":

  test "Strict Unknown Flag Rejection (exit code 2) across all subcommands":
    let subcmds = @[
      "plant", "roadmap", "germinate", "repurpose", "prompts",
      "launch", "review", "init", "status", "journal", "doctor", "release", "trellis", "teardown", "roster-guard",
      "session", "guide", "update"
    ]
    for subcmd in subcmds:
      let (outp, code) = runGardenInProcess(@[subcmd, "--bogus"])
      check code == 2
      check outp.contains("Error: Unknown option --bogus for garden " & subcmd)

  test "Fail-Fast Required Arguments (exit code 1) on plant, germinate, and repurpose":
    # 1. plant without title and without --list
    let (pOut, pCode) = runGardenInProcess(@["plant"])
    check pCode == 1
    check pOut.contains("Missing required description for garden plant")

    # 2. germinate without seed_id
    let (gOut, gCode) = runGardenInProcess(@["germinate", "dispatch"])
    check gCode == 1
    check gOut.contains("Missing required <seed_id> for garden germinate dispatch")

    # 3. germinate with nonexistent seed_id
    let (gOut2, gCode2) = runGardenInProcess(@["germinate", "dispatch", "nonexistent-seed-12345"])
    check gCode2 == 1
    check gOut2.contains("Seed not found")

    # 4. repurpose without worker
    let (rOut1, rCode1) = runGardenInProcess(@["repurpose"])
    check rCode1 == 1
    check rOut1.contains("Missing required worker(s)")

    # 5. repurpose without project (when no garden.toml exists)
    let (rOut2, rCode2) = runGardenInProcess(@["repurpose", "test-worker-1"])
    check rCode2 == 1
    check rOut2.contains("Missing required --project")

    # 6. repurpose without role or self-tag
    let (rOut3, rCode3) = runGardenInProcess(@["repurpose", "test-worker-1", "--project", "test-custom-proj"])
    check rCode3 == 1
    check rOut3.contains("Missing required role assignment")

  test "Intuitive Flag Synonyms on garden plant (--title, --description, --prompt, -m, --priority, --milestone, --release)":
    let tmpDir = getTempDir() / ("garden_plant_aliases_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: (try: removeDir(tmpDir) except CatchableError: discard)

    # --title and --priority
    let (out1, code1) = runGardenInProcess(@["plant", "--title", "Feature Alpha", "--priority", "blazing", "--milestone", "v1.0.0", "--project-dir", tmpDir, "--json"])
    check code1 == 0
    let j1 = parseJson(out1.strip())
    check j1["title"].getStr() == "Feature Alpha"
    check j1["sunlight"].getStr() == "blazing"
    check j1["season"].getStr() == "v1.0.0"

    # --description and --release
    let (out2, code2) = runGardenInProcess(@["plant", "--description", "Feature Beta", "--release", "v1.1.0", "--project-dir", tmpDir, "--json"])
    check code2 == 0
    let j2 = parseJson(out2.strip())
    check j2["title"].getStr() == "Feature Beta"
    check j2["season"].getStr() == "v1.1.0"

    # --prompt
    let (out3, code3) = runGardenInProcess(@["plant", "--prompt", "Feature Gamma", "--project-dir", tmpDir, "--json"])
    check code3 == 0
    let j3 = parseJson(out3.strip())
    check j3["title"].getStr() == "Feature Gamma"

    # -m
    let (out4, code4) = runGardenInProcess(@["plant", "-m", "Feature Delta", "--project-dir", tmpDir, "--json"])
    check code4 == 0
    let j4 = parseJson(out4.strip())
    check j4["title"].getStr() == "Feature Delta"

  test "Intuitive Flag Synonyms on garden germinate (--seed, --id, -s)":
    let tmpDir = getTempDir() / ("garden_germ_aliases_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: (try: removeDir(tmpDir) except CatchableError: discard)

    # Sow a seed to germinate
    let (_, pCode) = runGardenInProcess(@["plant", "Germinate Seed Target", "--id", "seed-target-01", "--project-dir", tmpDir])
    check pCode == 0

    # germinate status via --seed
    let (gOut1, gCode1) = runGardenInProcess(@["germinate", "status", "--seed", "seed-target-01", "--project-dir", tmpDir, "--json"])
    check gCode1 == 0
    let j1 = parseJson(gOut1.strip())
    check j1["seed_id"].getStr() == "seed-target-01"

    # germinate status via --id
    let (gOut2, gCode2) = runGardenInProcess(@["germinate", "status", "--id", "seed-target-01", "--project-dir", tmpDir, "--json"])
    check gCode2 == 0
    let j2 = parseJson(gOut2.strip())
    check j2["seed_id"].getStr() == "seed-target-01"

    # germinate status via -s
    let (gOut3, gCode3) = runGardenInProcess(@["germinate", "status", "-s", "seed-target-01", "--project-dir", tmpDir, "--json"])
    check gCode3 == 0
    let j3 = parseJson(gOut3.strip())
    check j3["seed_id"].getStr() == "seed-target-01"

  test "Intuitive Flag Synonyms on garden repurpose (--worker, --workers, --agent, --to)":
    # --workers and --project and --role
    let (rOut1, rCode1) = runGardenInProcess(@["repurpose", "--workers", "test-worker-a,test-worker-b", "--project", "test-synonym-proj", "--role", "Staff Systems Architect", "--json"])
    check rCode1 == 0
    let j1 = parseJson(rOut1.strip())
    check j1["repurposed_count"].getInt() == 2
    check j1["repurposed_workers"][0]["agent"].getStr() == "test-worker-a"
    check j1["repurposed_workers"][1]["agent"].getStr() == "test-worker-b"

    # --agent and --to
    let (rOut2, rCode2) = runGardenInProcess(@["repurpose", "--agent", "test-worker-c", "--to", "test-worker-d", "--project", "test-synonym-proj", "--self-tag", "--json"])
    check rCode2 == 0
    let j2 = parseJson(rOut2.strip())
    check j2["repurposed_count"].getInt() == 2
    check j2["repurposed_workers"][0]["agent"].getStr() == "test-worker-c"
    check j2["repurposed_workers"][1]["agent"].getStr() == "test-worker-d"

  test "Intuitive Flag Synonyms on garden prompts and launch (--workers, --count, --harness, --project, --force)":
    # --count 2 and --harness and --project
    let (pOut1, pCode1) = runGardenInProcess(@["prompts", "--count", "2", "--project", "test-p-proj", "--harness", "Custom Harness", "--force", "--json"])
    check pCode1 == 0
    let j1 = parseJson(pOut1.strip())
    check j1["project"].getStr() == "test-p-proj"
    check j1["workers"].len == 2
    check j1["workers"][0]["harness"].getStr() == "Custom Harness"

    # garden launch with --workers 1 and --force
    let (lOut, lCode) = runGardenInProcess(@["launch", "--workers", "1", "--project", "test-l-proj", "--force", "--json"])
    check lCode == 0
    let j2 = parseJson(lOut.strip())
    check j2["project"].getStr() == "test-l-proj"
    check j2["workers"].len == 1

suite "Capability-Aware Execution Modes, Subagent Briefs & Tmux Suite":

  test "resolveExecutionMode selects drillable subagents, tmux, and prompts by harness capability":
    # 1. Antigravity IDE and OpenCode default to drillable subagents
    check supportsDrillableSubagents("Antigravity IDE") == true
    check supportsDrillableSubagents("OpenCode") == true
    check supportsDrillableSubagents("OpenCode Desktop") == true
    check supportsDrillableSubagents("ChatGPT Desktop / Codex") == false
    check supportsDrillableSubagents("Codex CLI") == false
    check supportsDrillableSubagents("Claude Code CLI") == false

    check resolveExecutionMode("Antigravity IDE", inTmux = false) == "subagents"
    check resolveExecutionMode("OpenCode", inTmux = false) == "subagents"
    check resolveExecutionMode("OpenCode Desktop", inTmux = false) == "subagents"

    # 2. Codex Desktop defaults to prompt cards
    check supportsTmuxFactory("ChatGPT Desktop / Codex") == false
    check supportsTmuxFactory("Antigravity IDE") == false
    check supportsTmuxFactory("Codex CLI") == true
    check supportsTmuxFactory("Claude Code CLI") == true
    check resolveExecutionMode("ChatGPT Desktop / Codex", inTmux = false) == "prompts"

    # 3. Codex CLI / Claude Code CLI select tmux only when inTmux or optTmux; forcePrompts overrides to prompts
    check resolveExecutionMode("Codex CLI", inTmux = true) == "tmux"
    check resolveExecutionMode("Codex CLI", inTmux = false) == "prompts"
    check resolveExecutionMode("Codex CLI", optTmux = true, inTmux = false) == "tmux"
    check resolveExecutionMode("Codex CLI", optSubagent = true, inTmux = false) == "subagents"
    check resolveExecutionMode("Claude Code CLI", inTmux = true) == "tmux"
    check resolveExecutionMode("Claude Code CLI", inTmux = false) == "prompts"
    check resolveExecutionMode("Codex CLI", configuredMode = "subagents", inTmux = false) == "subagents"
    check resolveExecutionMode("Antigravity IDE", configuredMode = "tmux", inTmux = false) == "tmux"
    check resolveExecutionMode("Codex CLI", forcePrompts = true, optTmux = true, inTmux = true) == "prompts"
    check resolveExecutionMode("Antigravity IDE", forcePrompts = true, optSubagent = true) == "prompts"

  test "garden prompts --subagent --task generates structured briefs and subagent execution mode":
    let tmpProj = "test-subagent-proj-" & $getCurrentProcessId()
    defer: (try: removeDir(getGardenTempDir(tmpProj)) except CatchableError: discard)
    let (sOut, sCode) = runGardenInProcess(@["prompts", "--project", tmpProj, "--harness", "Codex CLI", "--subagent", "--task", "task-123", "--force", "--json"])
    check sCode == 0
    let j = parseJson(sOut.strip())
    check j["execution_mode"].getStr() == "subagents"
    check j["supports_drillable_subagents"].getBool() == false
    check j["workers"].len == 3

    var foundArch = false
    var foundImpl = false
    var foundAudit = false
    for w in j["workers"]:
      let roleSlug = w["role_slug"].getStr()
      let brief = w["subagent_brief"].getStr()
      let subPath = w["subagent_file_path"].getStr()
      check fileExists(subPath)
      check readFile(subPath) == brief
      check w["execution_mode"].getStr() == "subagents"
      check brief.contains("--agent \"" & w["name"].getStr() & "\"")
      check brief.contains("task-scoped, drillable subagent worker (1:1 Fresh Subagent Per Task)")
      check not brief.contains("persistent, drillable subagent worker")
      check brief.contains("Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene)")
      check brief.contains("Never reuse or recycle a subagent across different tasks or strands")
      check brief.contains("`send_message` is used ONLY for same-task follow-ups")
      check brief.contains("rhizo close " & w["name"].getStr())
      if roleSlug == "architect":
        foundArch = true
        check brief.contains("rhizo task claim \"task-123\" --no-vine")
        check brief.contains("Gate A (Design & RFC Anti-Heuristic Gate)")
        check brief.contains("CRIT-HEURISTIC-SPEC")
        check brief.contains("CRIT-WRONG-ALTITUDE")
        check brief.contains("CRIT-NARROW-BANDAID")
        check brief.contains("CRIT-CONVOLUTED-BLOAT")
        check brief.contains("frame-problem")
      elif roleSlug == "implementer":
        foundImpl = true
        check brief.contains("vine new \"task-123\"")
        check brief.contains("Gate B (Anti-Heuristic & Altitude Framing Disclosure)")
        check brief.contains("Pre-Submit Changeset Self-Prune (`prune-changeset` Gate B)")
        check brief.contains("Deliverable Claim Bundle")
        check brief.contains("Altitude Framing & Changeset Minimalism")
        check brief.contains("Shared-File Reconciliation")
        check brief.contains("Replacement Purge")
        check brief.contains("Audit-Resolution Guard")
        check brief.contains("git add <path>")
        check brief.contains("Altitude Framing")
        check brief.contains("CRIT-NARROW-BANDAID")
        check brief.contains("CRIT-CONVOLUTED-BLOAT")
        check brief.contains("frame-problem")
        check brief.contains("vine submit")
        check brief.contains("--section <Added|Changed|Fixed>")
        check brief.contains("--local")
        check brief.contains("vine changelog --assemble --epic epic/<slug>")
        check brief.contains("ExitGateEpicIntegration = 13")
        check brief.contains("YOU ARE NOT THE AUDITOR")
      elif roleSlug == "auditor":
        foundAudit = true
        check brief.contains("vine audit inspect \"task-123\"")
        check brief.contains("Verify the Six Pillars (Gate C)")
        check brief.contains("CRIT-UNPURGED-LEGACY")
        check brief.contains("Anti-Heuristic & Non-Arbitrary Decision Logic")
        check brief.contains("CRIT-HEURISTIC-SPEC")
        check brief.contains("Altitude Check (Checkpoint 3 alongside Pillar 6)")
        check brief.contains("Changeset Minimalism (`prune-changeset` Checkpoint 2)")
        check brief.contains("CRIT-INVENTED-PATTERN")
        check brief.contains("CRIT-UNNECESSARY-HUNK")
        check brief.contains("CRIT-SIDE-EFFECT-BLOAT")
        check brief.contains("CRIT-TEST-BLOAT")
        check brief.contains("CRIT-HYGIENE-DRIFT")
        check brief.contains("CRIT-SIBLING-CLOBBER")
        check brief.contains("CRIT-SEMANTIC-CONFLICT")
        check brief.contains("git diff --cc")
        check brief.contains("upstream_commits_since_fork")
        check brief.contains("Audit-Resolution Guard")
        check brief.contains("CRIT-WRONG-ALTITUDE")
        check brief.contains("CRIT-NARROW-BANDAID")
        check brief.contains("CRIT-CONVOLUTED-BLOAT")
        check brief.contains("Altitude Framing")
        check brief.contains("frame-problem")
        check brief.contains("vine audit approve \"task-123\"")
    check foundArch
    check foundImpl
    check foundAudit

    # Direct generateSubagentBrief unit verification
    let directCfg = SwarmConfig(
      project: tmpProj,
      targetRepo: getCurrentDir(),
      orchestrator: "test-orch",
      workers: @[WorkerSpec(
        name: "garden-test-fresh",
        roleSlug: "implementer",
        persona: "Moss-Loom",
        role: "Implementation Lead",
        harness: "Antigravity IDE",
        tags: @[tmpProj, "implementer"]
      )]
    )
    let directBrief = generateSubagentBrief(directCfg, directCfg.workers[0], "task-direct-456")
    check directBrief.contains("task-scoped, drillable subagent worker (1:1 Fresh Subagent Per Task)")
    check not directBrief.contains("persistent, drillable subagent worker")
    check directBrief.contains("Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene)")
    check directBrief.contains("THIS single task (`task-direct-456`) only")
    check directBrief.contains("rhizo close garden-test-fresh")
    check directBrief.contains("REPORT_PATH: <gate_or_audit_report_path_or_none>")
    check directBrief.contains("gate_report_path")
    check directBrief.contains("audit_report_path")
    check directBrief.contains("Logs:")

    # Verify garden prompts --subagent CLI text output enforces Fresh Subagent Per Task
    let (txtOut, txtCode) = runGardenInProcess(@["prompts", "--project", tmpProj, "--harness", "Antigravity IDE", "--subagent", "--task", "task-123", "--force"])
    check txtCode == 0
    check txtOut.contains("Instructions for operator / orchestrator (Drillable Subagent Mode — Fresh Subagent Per Task):")
    check txtOut.contains("Spawn a FRESH drillable subagent session")
    check txtOut.contains("NEVER reuse a subagent across different tasks or strands")
    check txtOut.contains("Use send_message ONLY for same-task follow-ups")
    check txtOut.contains("rhizo close <name>")

    # Negative control: --subagent --task must NOT fast-path even when an active project worker exists
    let fpSwarmDir = getTempDir() / ("garden_subagent_nofp_" & $getCurrentProcessId())
    createDir(fpSwarmDir)
    defer: (try: removeDir(fpSwarmDir) except CatchableError: discard)
    let activeAgent = tmpProj & "-standing"
    let fpSwarmFile = fpSwarmDir / "swarm.json"
    writeFile(fpSwarmFile, $(%*{
      "project": tmpProj,
      "target_repo": fpSwarmDir,
      "orchestrator": "test-orch",
      "workers": [
        { "name": activeAgent, "role": "Implementation Lead", "role_slug": "implementer" }
      ]
    }))
    let mockWho = $(%*[ %*{
      "agent": activeAgent,
      "project": tmpProj,
      "status": "ACTIVE",
      "listener": "LISTENING",
      "state": "IDLE",
      "tags": [tmpProj, "implementer"]
    } ])
    let mockDir = setupMockRhizo("subagent_nofp", mockWho)
    let origPath = getEnv("PATH", "")
    putEnv("PATH", mockDir & $PathSep & origPath)
    defer:
      putEnv("PATH", origPath)
      removeDir(mockDir)
    let (noFpOut, noFpCode) = runGardenInProcess(@["prompts", "-f", fpSwarmFile, "--subagent", "--task", "task-fresh-999", "--json"])
    check noFpCode == 0
    let noFpJson = parseJson(noFpOut.strip())
    check noFpJson["fast_path"].getBool() == false
    check noFpJson["execution_mode"].getStr() == "subagents"
    check noFpJson["workers"].len == 1
    check noFpJson["workers"][0]["subagent_brief"].getStr().contains("Fresh Subagent Per Task (Zero Cross-Task Reuse — Context Hygiene)")

    # Verify generateGerminatePrompt emits Gate A / B / C, Anti-Heuristic, and Altitude Framing mandates
    let s = Seed(id: "seed-ah-1", title: "Structural Router", season: "v0.3.0", sunlight: "high", tags: @["routing"], status: "SOWN")
    let archGerm = generateGerminatePrompt(s, "garden-arch", "Staff Systems Architect", "architect", "garden")
    check archGerm.contains("Gate A (Design & Task-Spec Anti-Heuristic Gate)")
    check archGerm.contains("CRIT-HEURISTIC-SPEC")
    check archGerm.contains("Gate A Altitude Check")
    check archGerm.contains("CRIT-WRONG-ALTITUDE")
    check archGerm.contains("CRIT-NARROW-BANDAID")
    check archGerm.contains("CRIT-MONOLITH-ACCRETION")
    check archGerm.contains("CRIT-CONVOLUTED-BLOAT")
    let implGerm = generateGerminatePrompt(s, "garden-impl", "Implementation Lead", "implementer", "garden")
    check implGerm.contains("Germination Mandate (Gate B)")
    check implGerm.contains("Pre-Submit Self-Prune (`prune-changeset` Gate B)")
    check implGerm.contains("Deliverable Claim Bundle")
    check implGerm.contains("Altitude Framing & Changeset Minimalism")
    check implGerm.contains("Shared-File Reconciliation")
    check implGerm.contains("Replacement Purge")
    check implGerm.contains("Audit-Resolution Guard")
    check implGerm.contains("git add <path>")
    check implGerm.contains("Altitude Framing")
    check implGerm.contains("Module Cohesion")
    check implGerm.contains("Modularization Opportunities Spotted")
    check implGerm.contains("CRIT-NARROW-BANDAID")
    check implGerm.contains("CRIT-MONOLITH-ACCRETION")
    check implGerm.contains("CRIT-CONVOLUTED-BLOAT")
    check implGerm.contains("--section <Added|Changed|Fixed>")
    check implGerm.contains("--local")
    check implGerm.contains("vine changelog --assemble --epic epic/seed-ah-1")
    check implGerm.contains("ExitGateEpicIntegration = 13")
    let auditGerm = generateGerminatePrompt(s, "garden-audit", "Adversarial Auditor", "auditor", "garden")
    check auditGerm.contains("Six Pillars")
    check auditGerm.contains("CRIT-UNPURGED-LEGACY")
    check auditGerm.contains("Anti-Heuristic & Non-Arbitrary Decision Logic")
    check auditGerm.contains("CRIT-HEURISTIC-HANDWAVE")
    check auditGerm.contains("CRIT-HEURISTIC-SPEC")
    check auditGerm.contains("Altitude Check (Checkpoint 3 alongside Pillar 6)")
    check auditGerm.contains("Enforce Changeset Minimalism (`prune-changeset` Gate C)")
    check auditGerm.contains("CRIT-INVENTED-PATTERN")
    check auditGerm.contains("CRIT-UNNECESSARY-HUNK")
    check auditGerm.contains("CRIT-SIDE-EFFECT-BLOAT")
    check auditGerm.contains("CRIT-TEST-BLOAT")
    check auditGerm.contains("CRIT-HYGIENE-DRIFT")
    check auditGerm.contains("CRIT-SIBLING-CLOBBER")
    check auditGerm.contains("CRIT-SEMANTIC-CONFLICT")
    check auditGerm.contains("git diff --cc")
    check auditGerm.contains("upstream_commits_since_fork")
    check auditGerm.contains("Audit-Resolution Guard")
    check auditGerm.contains("CRIT-WRONG-ALTITUDE")
    check auditGerm.contains("CRIT-NARROW-BANDAID")
    check auditGerm.contains("CRIT-MONOLITH-ACCRETION")
    check auditGerm.contains("CRIT-CONVOLUTED-BLOAT")
    check auditGerm.contains("Altitude Framing")
    check auditGerm.contains("Module Cohesion")

    # Negative control: --force-prompts overrides --subagent back to prompts even on Antigravity IDE
    let (fpOut, fpCode) = runGardenInProcess(@["prompts", "--project", tmpProj, "--harness", "Antigravity IDE", "--subagent", "--force-prompts", "--json"])
    check fpCode == 0
    let fpJson = parseJson(fpOut.strip())
    check fpJson["supports_drillable_subagents"].getBool() == true
    check fpJson["execution_mode"].getStr() == "prompts"

  test "garden launch --tmux --dry-run outputs tmux execution mode and worker spawn commands":
    let tmpProj = "test-tmux-proj-" & $getCurrentProcessId()
    defer: (try: removeDir(getGardenTempDir(tmpProj)) except CatchableError: discard)
    let origTmux = getEnv("TMUX", "")
    let origRedis = getEnv("RHIZO_REDIS_URL", "")
    let origProvider = getEnv("GARDEN_PI_PROVIDER", "")
    let origModel = getEnv("GARDEN_PI_MODEL", "")
    let origSkill = getEnv("GARDEN_PI_SKILL_DIR", "")
    defer:
      if origTmux.len > 0: putEnv("TMUX", origTmux) else: delEnv("TMUX")
      if origRedis.len > 0: putEnv("RHIZO_REDIS_URL", origRedis) else: delEnv("RHIZO_REDIS_URL")
      if origProvider.len > 0: putEnv("GARDEN_PI_PROVIDER", origProvider) else: delEnv("GARDEN_PI_PROVIDER")
      if origModel.len > 0: putEnv("GARDEN_PI_MODEL", origModel) else: delEnv("GARDEN_PI_MODEL")
      if origSkill.len > 0: putEnv("GARDEN_PI_SKILL_DIR", origSkill) else: delEnv("GARDEN_PI_SKILL_DIR")

    # 1. Inside $TMUX without --tmux-session: keeps tmux new-window -n ... with env RHIZO_AGENT_NAME
    putEnv("TMUX", "/tmp/tmux-1000/default,123,0")
    delEnv("RHIZO_REDIS_URL")
    let (tOut, tCode) = runGardenInProcess(@["launch", "--project", tmpProj, "--harness", "Codex CLI", "--tmux", "--dry-run", "--force", "--json"])
    check tCode == 0
    let j = parseJson(tOut.strip())
    check j["execution_mode"].getStr() == "tmux"
    check j["supports_tmux"].getBool() == true
    check j["tmux_session"].getStr() == ""
    check j["workers"].len == 3
    for w in j["workers"]:
      let tmuxCmd = w["tmux_command"].getStr()
      let promptPath = w["file_path"].getStr()
      let wName = w["name"].getStr()
      let expectedInner = "env RHIZO_AGENT_NAME=" & quoteShell(wName) & " codex " & quoteShell("Read and execute the bootstrap instructions in " & promptPath)
      let expectedTmux = "tmux new-window -n " & quoteShell(wName) & " -c " & quoteShell(j["target_repo"].getStr()) & " " & quoteShell(expectedInner)
      check tmuxCmd == expectedTmux

    # 2. Outside $TMUX (empty TMUX) with --harness pi: detached new-session + new-window, RHIZO_AGENT_NAME & RHIZO_REDIS_URL before pi, --approve, and env defaults
    delEnv("TMUX")
    putEnv("RHIZO_REDIS_URL", "redis://127.0.0.1:6399")
    putEnv("GARDEN_PI_PROVIDER", "openai")
    putEnv("GARDEN_PI_MODEL", "gpt-5.4")
    putEnv("GARDEN_PI_SKILL_DIR", "/opt/garden/skills")
    let (piEnvOut, piEnvCode) = runGardenInProcess(@["launch", "--project", tmpProj, "--harness", "pi", "--tmux", "--dry-run", "--force", "--json"])
    check piEnvCode == 0
    let jPiEnv = parseJson(piEnvOut.strip())
    let expectedSession = sanitizeTmuxSessionName("garden-" & tmpProj)
    check jPiEnv["execution_mode"].getStr() == "tmux"
    check jPiEnv["tmux_session"].getStr() == expectedSession
    check jPiEnv["one_shot"].getBool() == false
    check jPiEnv["workers"].len == 3
    for idx in 0 ..< jPiEnv["workers"].len:
      let w = jPiEnv["workers"][idx]
      let tmuxCmd = w["tmux_command"].getStr()
      let promptPath = w["file_path"].getStr()
      let wName = w["name"].getStr()
      let expectedPiInner =
        "env RHIZO_AGENT_NAME=" & quoteShell(wName) &
        " RHIZO_REDIS_URL=" & quoteShell("redis://127.0.0.1:6399") &
        " pi --approve --provider openai --model gpt-5.4 --skill /opt/garden/skills" &
        " --append-system-prompt " & quoteShell(promptPath) & " " &
        quoteShell("Please begin your session and check in.")
      let expectedPiTmux =
        if idx == 0:
          "tmux new-session -d -s " & quoteShell(expectedSession) & " -n " & quoteShell(wName) & " -c " & quoteShell(jPiEnv["target_repo"].getStr()) & " " & quoteShell(expectedPiInner)
        else:
          "tmux new-window -d -t " & quoteShell(expectedSession) & " -n " & quoteShell(wName) & " -c " & quoteShell(jPiEnv["target_repo"].getStr()) & " " & quoteShell(expectedPiInner)
      check tmuxCmd == expectedPiTmux
      check not tmuxCmd.contains(" -p ")
      check not tmuxCmd.contains("--no-session")
      check not tmuxCmd.contains("</dev/null")
      check not tmuxCmd.contains("Read and execute")
      let promptBody = w["prompt"].getStr()
      check promptBody.contains("EPHEMERAL TMUX COMPLETION & CLEAN EXIT")
      check promptBody.contains("rhizo close \"" & wName & "\"")

    # 3. Explicit CLI --provider / --model / --tmux-session override env defaults
    let (piCliOut, piCliCode) = runGardenInProcess(@[
      "launch", "--project", tmpProj, "--harness", "pi", "--tmux",
      "--tmux-session", "custom.sess/1", "--provider", "anthropic", "--model", "claude-sonnet-4",
      "--dry-run", "--force", "--json"
    ])
    check piCliCode == 0
    let jPiCli = parseJson(piCliOut.strip())
    check jPiCli["tmux_session"].getStr() == "custom-sess-1"
    check jPiCli["workers"][0]["tmux_command"].getStr().startsWith("tmux new-session -d -s custom-sess-1 ")
    check jPiCli["workers"][0]["tmux_command"].getStr().contains("--provider anthropic")
    check jPiCli["workers"][0]["tmux_command"].getStr().contains("--model claude-sonnet-4")
    check jPiCli["workers"][0]["tmux_command"].getStr().contains("--append-system-prompt " & quoteShell(jPiCli["workers"][0]["file_path"].getStr()))
    check not jPiCli["workers"][0]["tmux_command"].getStr().contains("Read and execute")

    # 4. --one-shot and --prompt on pi emit exact headless command with </dev/null; codex is unaffected
    let customPrompt = "Audit auth.nim and report findings."
    let (piOneShotOut, piOneShotCode) = runGardenInProcess(@[
      "launch", "--project", tmpProj, "--harness", "pi", "--tmux",
      "--one-shot", "--prompt", customPrompt,
      "--dry-run", "--force", "--json"
    ])
    check piOneShotCode == 0
    let jPiOneShot = parseJson(piOneShotOut.strip())
    check jPiOneShot["one_shot"].getBool() == true
    check jPiOneShot["workers"].len == 3
    for idx in 0 ..< jPiOneShot["workers"].len:
      let w = jPiOneShot["workers"][idx]
      let tmuxCmd = w["tmux_command"].getStr()
      let promptPath = w["file_path"].getStr()
      let wName = w["name"].getStr()
      let expectedOneShotInner =
        "env RHIZO_AGENT_NAME=" & quoteShell(wName) &
        " RHIZO_REDIS_URL=" & quoteShell("redis://127.0.0.1:6399") &
        " pi -p --no-session --approve --provider openai --model gpt-5.4 --skill /opt/garden/skills" &
        " --append-system-prompt " & quoteShell(promptPath) & " " &
        quoteShell(customPrompt) & " </dev/null"
      let expectedOneShotTmux =
        if idx == 0:
          "tmux new-session -d -s " & quoteShell(expectedSession) & " -n " & quoteShell(wName) & " -c " & quoteShell(jPiOneShot["target_repo"].getStr()) & " " & quoteShell(expectedOneShotInner)
        else:
          "tmux new-window -d -t " & quoteShell(expectedSession) & " -n " & quoteShell(wName) & " -c " & quoteShell(jPiOneShot["target_repo"].getStr()) & " " & quoteShell(expectedOneShotInner)
      check tmuxCmd == expectedOneShotTmux

    # Negative control: non-pi harness (codex) ignores --one-shot and --prompt
    let (codexOneShotOut, codexOneShotCode) = runGardenInProcess(@[
      "launch", "--project", tmpProj, "--harness", "codex", "--tmux",
      "--one-shot", "--prompt", customPrompt,
      "--dry-run", "--force", "--json"
    ])
    check codexOneShotCode == 0
    let jCodexOneShot = parseJson(codexOneShotOut.strip())
    let codexW0 = jCodexOneShot["workers"][0]
    let expectedCodexInner =
      "env RHIZO_AGENT_NAME=" & quoteShell(codexW0["name"].getStr()) &
      " RHIZO_REDIS_URL=" & quoteShell("redis://127.0.0.1:6399") &
      " codex " & quoteShell("Read and execute the bootstrap instructions in " & codexW0["file_path"].getStr())
    let expectedCodexTmux =
      "tmux new-session -d -s " & quoteShell(expectedSession) & " -n " & quoteShell(codexW0["name"].getStr()) &
      " -c " & quoteShell(jCodexOneShot["target_repo"].getStr()) & " " & quoteShell(expectedCodexInner)
    check codexW0["tmux_command"].getStr() == expectedCodexTmux

    # 4b. --one-shot --workers 1 defaults to implementer; explicit --role overrides; invalid --role exits 1
    let (os1Out, os1Code) = runGardenInProcess(@[
      "launch", "--project", tmpProj, "--harness", "pi", "--tmux",
      "--workers", "1", "--one-shot", "--dry-run", "--force", "--json"
    ])
    check os1Code == 0
    let jOs1 = parseJson(os1Out.strip())
    check jOs1["workers"].len == 1
    check jOs1["workers"][0]["role_slug"].getStr() == "implementer"
    check not jOs1["workers"][0]["prompt"].getStr().contains("YOU MUST NOT edit application source files")
    let os1File = jOs1["workers"][0]["file_path"].getStr()
    check fileExists(os1File)
    check not readFile(os1File).contains("YOU MUST NOT edit application source files")

    for reqRole in ["architect", "implementer", "auditor"]:
      let (rOut, rCode) = runGardenInProcess(@[
        "launch", "--project", tmpProj, "--harness", "pi", "--tmux",
        "--workers", "1", "--one-shot", "--role", reqRole, "--dry-run", "--force", "--json"
      ])
      check rCode == 0
      let jR = parseJson(rOut.strip())
      check jR["workers"].len == 1
      check jR["workers"][0]["role_slug"].getStr() == reqRole

    # Multi-worker --role duplicates with unique codenames
    let (dupOut, dupCode) = runGardenInProcess(@[
      "launch", "--project", tmpProj, "--harness", "pi", "--tmux",
      "--workers", "2", "--role", "implementer", "--dry-run", "--force", "--json"
    ])
    check dupCode == 0
    let jDup = parseJson(dupOut.strip())
    check jDup["workers"].len == 2
    check jDup["workers"][0]["role_slug"].getStr() == "implementer"
    check jDup["workers"][1]["role_slug"].getStr() == "implementer"
    check jDup["workers"][0]["name"].getStr() != jDup["workers"][1]["name"].getStr()

    # Non-one-shot --workers 1 without --role preserves existing default (architect)
    let (nonOsOut, nonOsCode) = runGardenInProcess(@[
      "launch", "--project", tmpProj, "--harness", "pi", "--tmux",
      "--workers", "1", "--dry-run", "--force", "--json"
    ])
    check nonOsCode == 0
    let jNonOs = parseJson(nonOsOut.strip())
    check jNonOs["workers"].len == 1
    check jNonOs["workers"][0]["role_slug"].getStr() == "architect"

    # Negative controls: invalid --role exits 1; missing --role value exits 1
    let (_, badRoleCode) = runGardenInProcess(@[
      "launch", "--project", tmpProj, "--harness", "pi", "--tmux",
      "--workers", "1", "--role", "invalid", "--dry-run", "--force", "--json"
    ])
    check badRoleCode == 1
    let (_, missingRoleCode) = runGardenInProcess(@["launch", "--tmux", "--role"])
    check missingRoleCode == 1

    # 5. runDetachedTmuxCommand does not hang on forked background children and captures stderr on error
    let t0 = epochTime()
    let (bgOut, bgCode) = runDetachedTmuxCommand("sleep 5 &")
    let elapsed = epochTime() - t0
    check bgCode == 0
    check bgOut == ""
    check elapsed < 1.0

    let (errOut, errCode) = runDetachedTmuxCommand("echo 'tmux-boom' >&2; exit 7")
    check errCode == 7
    check errOut.strip() == "tmux-boom"
    var leftoverErrFiles = 0
    for f in walkFiles(getTempDir() / ("garden-tmux-" & $getCurrentProcessId() & "-*.err")):
      inc leftoverErrFiles
    check leftoverErrFiles == 0

    # 5. garden teardown --tmux-session / --kill-tmux --json succeeds cleanly even when tmux session does not exist
    let (tdOut, tdCode) = runGardenInProcess(@["teardown", "--project", tmpProj, "--agent", tmpProj & "-nonexistent", "--tmux-session", "nonexistent-garden-sess", "--kill-tmux", "--json"])
    check tdCode == 0
    let jTd = parseJson(tdOut.strip())
    check jTd["ok"].getBool() == true
    check jTd["tmux_session"].getStr() == "nonexistent-garden-sess"
    check jTd["tmux_pane_pids_terminated"].kind == JArray
    check jTd["closed"].len == 1
    check jTd["closed"][0].getStr() == tmpProj & "-nonexistent"

    # Negative controls: unknown option (exit 2), invalid --mode value (exit 1), missing --mode value (exit 1)
    let (_, badCode) = runGardenInProcess(@["launch", "--tmux", "--bogus-mode-flag"])
    check badCode == 2

    let (badModeOut, badModeCode) = runGardenInProcess(@["launch", "--mode", "bogus"])
    check badModeCode == 1
    check badModeOut.contains("Invalid execution mode 'bogus'")

    let (missingModeOut, missingModeCode) = runGardenInProcess(@["prompts", "--mode"])
    check missingModeCode == 1
    check missingModeOut.contains("Missing required value for --mode")

  test "garden.toml execution_mode parsing and garden init default":
    let tmpDir = getTempDir() / ("garden_exec_mode_test_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: (try: removeDir(tmpDir) except CatchableError: discard)

    let (_, iCode) = captureRet(proc(): int = doInit(tmpDir, false))
    check iCode == 0
    check readFile(tmpDir / "garden.toml").contains("execution_mode = \"auto\"")

    writeFile(tmpDir / "garden.toml", "[project]\nname = \"exec-mode-proj\"\n\n[swarm]\nexecution_mode = \"prompts\"\n")
    let cfg = loadSwarmConfig(projectDir = tmpDir)
    check cfg.project == "exec-mode-proj"
    check cfg.workers.len == 3
    check "exec-mode-proj" in cfg.workers[0].tags
    check cfg.executionMode == "prompts"
    check resolveExecutionMode("Antigravity IDE", cfg.executionMode) == "prompts"

suite "Garden Bin Riders Verification Suite":

  test "bin/*.js riders exist and target @axiomantic packages and rift-snapshot":
    let runJs = getCurrentDir() / "bin" / "run.js"
    check fileExists(runJs)
    check readFile(runJs).contains("garden")

    let expectedRiders = [
      ("bin" / "rhizo.js", "@axiomantic/rhizo"),
      ("bin" / "vine.js", "@axiomantic/vine"),
      ("bin" / "rift.js", "rift-snapshot")
    ]
    for (relPath, pkgName) in expectedRiders:
      let fullPath = getCurrentDir() / relPath
      check fileExists(fullPath)
      let content = readFile(fullPath)
      check content.contains(pkgName)
      check content.startsWith("#!/usr/bin/env node")

    for staleFile in ["test_garden", "test_seed", "test_germinate", "test_roadmap", "test_update", "test_review", "test_riders.js"]:
      check not fileExists(getCurrentDir() / "tests" / staleFile)

suite "Garden frame-problem, altitude-check & prune-changeset Skills & Scrub Suite":

  test "frame-problem, altitude-check, and prune-changeset skills exist with required sections and ecosystem integration":
    let fpPath = getCurrentDir() / "skills" / "frame-problem" / "SKILL.md"
    let acPath = getCurrentDir() / "skills" / "altitude-check" / "SKILL.md"
    let pcPath = getCurrentDir() / "skills" / "prune-changeset" / "SKILL.md"
    check fileExists(fpPath)
    check fileExists(acPath)
    check fileExists(pcPath)

    let fpContent = readFile(fpPath).replace("\r\n", "\n")
    let acContent = readFile(acPath).replace("\r\n", "\n")
    let pcContent = readFile(pcPath).replace("\r\n", "\n")

    check fpContent.startsWith("---\nname: frame-problem\n")
    for requiredFp in [
      "Problem Frame Bypass: doc/cosmetic-only edit; zero runtime, state, or contract impact.",
      "ISO 24495-1:2023",
      ".garden/seeds/*.toml",
      "garden trellis discover --json",
      "Verified Fact",
      "Broken / Stale Premise",
      "Unverified Workflow Assumption",
      "Open Decision / Brainstorming Question",
      "Mandatory 5-Item Semantic Question Checklist",
      "Section `A0`",
      "Section `A`: Five-Sentence Problem Frame Brief",
      "Section `B`: Fact & Failure Matrix",
      "Section `C`: Four-Trap Promise Check",
      "Section `D`: Upfront Question Overview Table",
      "Strongest Counter-Example",
      "Break-It Test Recipe",
      "Mandatory Q1 Alignment on `A0`",
      "# PROBLEM FRAME PACKET",
      "altitude-check",
      "Diagrams are optional and never mandatory by default",
      "<= 8`-node Mermaid diagram"
    ]:
      check fpContent.contains(requiredFp)

    check acContent.startsWith("---\nname: altitude-check\n")
    for requiredAc in [
      "CRIT-WRONG-ALTITUDE",
      "CRIT-NARROW-BANDAID",
      "CRIT-MONOLITH-ACCRETION",
      "CRIT-CONVOLUTED-BLOAT",
      "5 Structural Modularization Criteria",
      "Placement Decision Rule",
      "3-Tier Evolving-Code Rule",
      "Anti-Grab-Bag Rule",
      "Module Cohesion",
      "Modularization Opportunities Spotted",
      "Zoom Out",
      "Zoom In",
      "Balanced Equilibrium",
      "Checkpoint 1",
      "Checkpoint 2",
      "Checkpoint 3",
      "## 2.6. Altitude Framing",
      "prune-changeset",
      "frame-problem"
    ]:
      check acContent.contains(requiredAc)

    check pcContent.startsWith("---\nname: prune-changeset\n")
    for requiredPc in [
      "'prune changeset'",
      "'prune diff'",
      "'prune-changeset'",
      "'minimal changeset'",
      "'review for simplicity'",
      "'trim bloat'",
      "'following repo standards'",
      "'test bloat'",
      "CRIT-INVENTED-PATTERN",
      "CRIT-UNNECESSARY-HUNK",
      "CRIT-SIDE-EFFECT-BLOAT",
      "CRIT-TEST-BLOAT",
      "CRIT-HYGIENE-DRIFT",
      "Core Purpose & Orthogonality to `altitude-check`",
      "Lens 1: Follow Existing Repo & Sibling Idioms Only",
      "Lens 2: The 4-Step Hunk Necessity Check & Audit-Resolution Guard",
      "Audit-Resolution Guard",
      "Lens 3: Zero Pre-Locking, Hot-Path Log Spam & Intermediate State Threading",
      "Lens 4: Structural Test Right-Sizing & Suite Folding",
      "Lens 5: Code/Comment Hygiene, Explicit Path Staging & Sibling-Strand `git merge-tree` Guard",
      "git merge-tree --write-tree",
      "git add <file1> <file2>",
      "Checkpoint 1",
      "Checkpoint 2",
      "Checkpoint 3",
      "## 2.6. Altitude Framing & Changeset Minimalism",
      "Ranked Simplification Opportunities",
      "Before vs. After",
      "gh api"
    ]:
      check pcContent.contains(requiredPc)

    # Structural limits only: verify zero arbitrary numeric line-count thresholds in prune-changeset
    for arbitraryCutoff in ["<= 60 lines", "2x-3x", "300-400 lines", "15-70 lines"]:
      check not pcContent.toLowerAscii().contains(arbitraryCutoff)

    for integratedSkill in [
      getCurrentDir() / "SKILL.md",
      getCurrentDir() / "skills" / "garden" / "SKILL.md",
      getCurrentDir() / "skills" / "dialectical-pump" / "SKILL.md",
      getCurrentDir() / "skills" / "orchestrate-swarm" / "SKILL.md",
      getCurrentDir() / "skills" / "plan-implementation" / "SKILL.md",
      getCurrentDir() / "skills" / "launch-workers" / "SKILL.md"
    ]:
      check fileExists(integratedSkill)
      let body = readFile(integratedSkill)
      check body.contains("prune-changeset")
      check body.contains("CRIT-INVENTED-PATTERN")
      check body.contains("CRIT-UNNECESSARY-HUNK")
      check body.contains("CRIT-SIDE-EFFECT-BLOAT")
      check body.contains("CRIT-TEST-BLOAT")
      check body.contains("CRIT-HYGIENE-DRIFT")
      check body.contains("frame-problem")
      check body.contains("altitude-check")
      check body.contains("CRIT-NARROW-BANDAID")
      check body.contains("CRIT-MONOLITH-ACCRETION")
      check body.contains("CRIT-CONVOLUTED-BLOAT")
      check body.contains("Altitude Framing")
      check body.contains("Module Cohesion")

    for syncedSkill in [
      "altitude-check", "frame-problem", "prune-changeset",
      "dialectical-pump", "plan-implementation", "orchestrate-swarm",
      "launch-workers", "garden"
    ]:
      check readFile(getCurrentDir() / "skills" / syncedSkill / "SKILL.md") ==
            readFile(getCurrentDir() / "plugin" / "skills" / syncedSkill / "SKILL.md")

    check readFile(getCurrentDir() / "SKILL.md") == readFile(getCurrentDir() / "skills" / "garden" / "SKILL.md")
    check readFile(getCurrentDir() / "SKILL.md").contains("Operator Status Update & `Logs:` Format:")
    check readFile(getCurrentDir() / "SKILL.md").contains("[@agent](conversation://<uuid>)")
    let orchSkill = readFile(getCurrentDir() / "skills" / "orchestrate-swarm" / "SKILL.md")
    check orchSkill.contains("## Operator Status Update & `Logs:` Format")
    check orchSkill.contains("**<Plain-English Step — Status>** · `<task_id>`")
    check orchSkill.contains("[@agent](conversation://<uuid>)")
    check orchSkill.contains("[file:line](file:///.../path#L123)")
    check orchSkill.contains("`Logs:` Footer Line")
    check readFile(getCurrentDir() / "skills" / "dialectical-pump" / "SKILL.md").contains("## 2.6. Altitude Framing & Changeset Minimalism")
    check readFile(getCurrentDir() / "skills" / "dialectical-pump" / "SKILL.md").contains("CRIT-SIBLING-CLOBBER")
    check readFile(getCurrentDir() / "skills" / "dialectical-pump" / "SKILL.md").contains("CRIT-SEMANTIC-CONFLICT")
    check readFile(getCurrentDir() / "skills" / "altitude-check" / "SKILL.md").contains("Shared-File Reconciliation")
    check readFile(getCurrentDir() / "skills" / "prune-changeset" / "SKILL.md").contains("Shared-File Reconciliation")
    check readFile(getCurrentDir() / "skills" / "plan-implementation" / "SKILL.md").contains("--shared")
    check readFile(getCurrentDir() / "skills" / "plan-implementation" / "SKILL.md").contains("--depends-on")
    check readFile(getCurrentDir() / "skills" / "orchestrate-swarm" / "SKILL.md").contains("CRIT-SIBLING-CLOBBER")
    check readFile(getCurrentDir() / "skills" / "garden" / "SKILL.md").contains("CRIT-SEMANTIC-CONFLICT")
    for relSkill in [
      "skills/orchestrate-swarm/SKILL.md",
      "skills/orchestrate-swarm/references/sops.md",
      "skills/plan-implementation/SKILL.md",
      "skills/launch-workers/SKILL.md",
      "skills/garden/SKILL.md",
      "SKILL.md"
    ]:
      let body = readFile(getCurrentDir() / relSkill)
      check body.contains("vine changelog --list --epic epic/<slug>")
      check body.contains("vine changelog --assemble --epic epic/<slug>")
      check body.contains("ExitGateEpicIntegration = 13")
      if relSkill.startsWith("skills/"):
        check body == readFile(getCurrentDir() / "plugin" / relSkill)
    check readFile(getCurrentDir() / "SKILL.md") == readFile(getCurrentDir() / "skills" / "garden" / "SKILL.md")
    check readFile(getCurrentDir() / "skills" / "dialectical-pump" / "SKILL.md").contains("Sibling Idioms & Diff Pruning")
    let fpSkill = readFile(getCurrentDir() / "skills" / "frame-problem" / "SKILL.md")
    check fpSkill.contains("Superseded Legacy Inventory")
    check fpSkill.contains("Replacement Disposition")
    check fpSkill.contains("(Recommended) Delete replaced legacy code in the same change")
    check fpSkill.contains("Keep temporarily behind an explicit flag/fallback (requires sowing a sunset seed)")
    check fpSkill.contains("Keep both intentionally as supported modes")
    check readFile(getCurrentDir() / "skills" / "plan-implementation" / "SKILL.md").contains("Replacement Purge")
    for purgeSkill in [
      "skills/altitude-check/SKILL.md",
      "skills/prune-changeset/SKILL.md",
      "skills/dialectical-pump/SKILL.md",
      "skills/dialectical-pump/references/audit_rubric.md",
      "skills/orchestrate-swarm/SKILL.md",
      "skills/garden/SKILL.md",
      "SKILL.md"
    ]:
      let body = readFile(getCurrentDir() / purgeSkill)
      check body.contains("Replacement Purge")
      if purgeSkill.startsWith("skills/"):
        check body == readFile(getCurrentDir() / "plugin" / purgeSkill)
    for critSkill in [
      "skills/frame-problem/SKILL.md",
      "skills/plan-implementation/SKILL.md",
      "skills/dialectical-pump/SKILL.md",
      "skills/dialectical-pump/references/audit_rubric.md",
      "skills/orchestrate-swarm/SKILL.md",
      "skills/garden/SKILL.md",
      "SKILL.md"
    ]:
      check readFile(getCurrentDir() / critSkill).contains("CRIT-UNPURGED-LEGACY")
    check readFile(getCurrentDir() / "README.md").contains("The 8 Core Skills (+ Master Entrypoint)")
    check readFile(getCurrentDir() / "README.md").contains("9 Garden skills")
    check readFile(getCurrentDir() / "docs" / "ceremony_lifecycle.md").contains("prune-changeset")

    # Verify buildReviewPlan integrates prune-changeset across Wave 1 lenses and Wave 2 triage
    let pidStr = $getCurrentProcessId()
    let revRepo = getTempDir() / ("garden_prune_review_test_" & pidStr)
    let revProj = "prune-rev-proj-" & pidStr
    removeDir(revRepo)
    createDir(revRepo)
    defer:
      removeDir(revRepo)
      try: removeDir(getGardenTempDir(revProj)) except CatchableError: discard

    createDir(revRepo / "src")
    createDir(revRepo / "tests")
    writeFile(revRepo / "src" / "alpha.nim", "proc alpha*(): int = 1\n")
    writeFile(revRepo / "tests" / "test_alpha.nim", "import ../src/alpha\nassert alpha() == 1\n")
    for cmd in [
      "git -C " & quoteShell(revRepo) & " init -q -b main",
      "git -C " & quoteShell(revRepo) & " config core.autocrlf false",
      "git -C " & quoteShell(revRepo) & " config user.email reviewer@example.com",
      "git -C " & quoteShell(revRepo) & " config user.name ReviewTester",
      "git -C " & quoteShell(revRepo) & " add .",
      "git -C " & quoteShell(revRepo) & " commit -q -m init",
      "git -C " & quoteShell(revRepo) & " checkout -q -b feat/prune-check"
    ]:
      let (outp, code) = execCmdEx(cmd)
      doAssert code == 0, "git setup failed: " & cmd & "\n" & outp

    writeFile(revRepo / "src" / "alpha.nim", "proc alpha*(): int = 2\n")
    for cmd in [
      "git -C " & quoteShell(revRepo) & " add src/alpha.nim",
      "git -C " & quoteShell(revRepo) & " commit -q -m update-alpha"
    ]:
      let (outp, code) = execCmdEx(cmd)
      doAssert code == 0, "git commit failed: " & cmd & "\n" & outp

    let revPlan = buildReviewPlan(
      projectDir = revRepo,
      optProject = revProj,
      optOrchAgent = "lead",
      mode = rmDiff,
      reviewerCount = 5
    )
    check revPlan.wave1Reviewers.len == 5
    var checkedSystems = false
    var checkedVerification = false
    var checkedApiPurge = false
    for r in revPlan.wave1Reviewers:
      if r.roleSlug == "reviewer-systems":
        checkedSystems = true
        check r.prompt.contains("prune-changeset")
        check r.prompt.contains("CRIT-MONOLITH-ACCRETION")
        check r.prompt.contains("multi-lifecycle monoliths")
        check r.prompt.contains("V1/V2 coexistence")
        check r.prompt.contains("generic grab-bag modules")
        check r.prompt.contains("CRIT-INVENTED-PATTERN")
        check r.prompt.contains("CRIT-UNNECESSARY-HUNK")
        check r.prompt.contains("CRIT-SIDE-EFFECT-BLOAT")
        check r.prompt.contains("Audit-Resolution Guard")
      elif r.roleSlug == "reviewer-verification":
        checkedVerification = true
        check r.prompt.contains("prune-changeset")
        check r.prompt.contains("CRIT-TEST-BLOAT")
        check r.prompt.contains("CRIT-HYGIENE-DRIFT")
        check r.prompt.contains("Audit-Resolution Guard")
      elif r.roleSlug == "reviewer-api-purge":
        checkedApiPurge = true
        check r.prompt.contains("prune-changeset")
        check r.prompt.contains("multi-lifecycle monoliths")
        check r.prompt.contains("V1/V2 coexistence")
        check r.prompt.contains("generic grab-bag modules")
        check r.prompt.contains("CRIT-UNNECESSARY-HUNK")
        check r.prompt.contains("CRIT-INVENTED-PATTERN")
        check r.prompt.contains("CRIT-HYGIENE-DRIFT")
    check checkedSystems
    check checkedVerification
    check checkedApiPurge

    check revPlan.wave2MetaReviewer.prompt.contains("prune-changeset")
    for tok in ["CRIT-MONOLITH-ACCRETION", "CRIT-CONVOLUTED-BLOAT", "CRIT-INVENTED-PATTERN", "CRIT-UNNECESSARY-HUNK", "CRIT-SIDE-EFFECT-BLOAT", "CRIT-TEST-BLOAT", "CRIT-HYGIENE-DRIFT", "Audit-Resolution Guard"]:
      check revPlan.wave2MetaReviewer.prompt.contains(tok)

  test "Negative control: scrubbed skills contain zero forbidden external project, tracker, or personal tokens":
    let forbiddenSubstrings = [
      "good-in", "software factory", "/factory", "--said", "$delivery-plan", "$delivery-work",
      "contract-review", "minimal-changeset-review", "wander-staging", "kinbase", "kindex",
      "adapt_ask", "openwhispr", "open-whispr", "~/work.md", "~/agents.md",
      "elijah", "shawn", "parker", "gipetto", "wookiee", "elwin", "wander",
      "property service", "wanderdb", "propertydb", "guesty", "hostaway",
      "prop-917", "property_beds", "parity_reconciler", "property_reconciler",
      "housepolicy", "unitaddress", "admitinsession", "#team-", "#product-", "#dept-",
      "opus-5-5", "grok-4.7",
      "pg_dump", "jsonb_populate_recordset", "oxlint", "oxfmt", "prisma", "deno", "direnv",
      "ts.transpilemodule", "origin/dev", "canary"
    ]
    let forbiddenExactTokens = ["kb", "pms", "gvr", "bff", "dao", "linear", "slack", "adapt"]

    for skillPath in [
      getCurrentDir() / "skills" / "frame-problem" / "SKILL.md",
      getCurrentDir() / "skills" / "altitude-check" / "SKILL.md",
      getCurrentDir() / "skills" / "prune-changeset" / "SKILL.md"
    ]:
      let lowerBody = readFile(skillPath).toLowerAscii()
      for pat in forbiddenSubstrings:
        check not lowerBody.contains(pat)
      let words = lowerBody.split({' ', '\t', '\n', '\r', '`', '*', '_', '"', '\'', '(', ')', '[', ']', '{', '}', ',', '.', ':', ';', '/', '\\', '-', '|', '<', '>', '!', '?'})
      for tok in forbiddenExactTokens:
        check tok notin words

suite "Garden Doctor, Release, Decoupled Roadmap & Handoff Suite":

  test "garden plant does NOT auto-mutate ROADMAP.md while garden roadmap --write syncs explicitly":
    let tmpDir = getTempDir() / ("garden_decoupled_roadmap_" & $getCurrentProcessId())
    removeDir(tmpDir)
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let origRoadmap = "# Custom Roadmap\n\nKeep intact on plant.\n"
    writeFile(tmpDir / "ROADMAP.md", origRoadmap)

    let (pOut, pCode) = runGardenInProcess(@["plant", "Decoupled Seed Feature", "--season", "v0.4.0", "--sunlight", "high", "--project-dir", tmpDir, "--json"])
    check pCode == 0
    let pj = parseJson(pOut.strip())
    check pj["id"].getStr() == "decoupled-seed-feature"
    check readFile(tmpDir / "ROADMAP.md") == origRoadmap

    let (_, rCode) = runGardenInProcess(@["roadmap", "--write", "--project-dir", tmpDir])
    check rCode == 0
    let synced = readFile(tmpDir / "ROADMAP.md")
    check synced.contains("Decoupled Seed Feature")
    check synced.contains("v0.4.0")

  test "garden status --handoff outputs compact brief and structured JSON":
    let pidStr = $getCurrentProcessId()
    let tmpDir = getTempDir() / ("garden_handoff_repo_" & pidStr)
    let mockBin = getTempDir() / ("garden_handoff_bin_" & pidStr)
    let repoName = "garden_handoff_repo_" & pidStr
    let tmpVineBase = (if dirExists("/tmp"): "/tmp" else: getTempDir()) / ("vine-" & repoName)
    removeDir(tmpDir)
    removeDir(mockBin)
    removeDir(tmpVineBase)
    createDir(tmpDir)
    createDir(mockBin)
    createDir(tmpVineBase / "task-alpha")
    defer:
      removeDir(tmpDir)
      removeDir(mockBin)
      removeDir(tmpVineBase)

    for cmd in [
      "git -C " & quoteShell(tmpDir) & " init -q -b main",
      "git -C " & quoteShell(tmpDir) & " config core.autocrlf false",
      "git -C " & quoteShell(tmpDir) & " config user.email handoff@example.com",
      "git -C " & quoteShell(tmpDir) & " config user.name HandoffTester"
    ]:
      let (_, rc) = execCmdEx(cmd)
      check rc == 0

    let (_, plCode) = runGardenInProcess(@["plant", "Open Handoff Task", "--season", "v0.4.0", "--sunlight", "high", "--project-dir", tmpDir, "--json"])
    check plCode == 0
    writeFile(tmpVineBase / "task-alpha" / "gate-latest.md", "# Gate\n")
    writeFile(tmpVineBase / "task-alpha" / "audit-round-1.md", "# Audit\n")

    writeFile(mockBin / "rhizo", "#!/bin/sh\nif [ \"$1\" = \"leader\" ] && [ \"$2\" = \"status\" ]; then\n  echo '{\"status\":\"active\",\"leader\":\"garden-lead\",\"ttl\":3600}'\n  exit 0\nfi\nexit 0\n")
    writeFile(mockBin / "vine", "#!/bin/sh\nif [ \"$1\" = \"list\" ]; then\n  echo '{\"count\":1,\"strands\":[{\"task_id\":\"task-alpha\",\"lifecycle_state\":\"SUBMITTED\",\"strand_path\":\"/tmp/strand/alpha\"}]}'\n  exit 0\nfi\nexit 0\n")
    setFilePermissions(mockBin / "rhizo", {fpUserRead, fpUserWrite, fpUserExec})
    setFilePermissions(mockBin / "vine", {fpUserRead, fpUserWrite, fpUserExec})

    let origPath = getEnv("PATH")
    putEnv("PATH", mockBin & PathSep & origPath)
    defer: putEnv("PATH", origPath)

    let (hOut, hCode) = runGardenInProcess(@["status", "--handoff", "--project-dir", tmpDir])
    check hCode == 0
    check hOut.contains("# Session Handoff Brief: " & repoName)
    check hOut.contains("@garden-lead")
    check hOut.contains("task-alpha")
    check hOut.contains("open-handoff-task")
    check hOut.contains(tmpVineBase / "task-alpha" / "gate-latest.md")
    check hOut.contains(tmpVineBase / "task-alpha" / "audit-round-1.md")

    let (jOut, jCode) = runGardenInProcess(@["status", "--handoff", "--json", "--project-dir", tmpDir])
    check jCode == 0
    let j = parseJson(jOut.strip())
    check j["project"].getStr() == repoName
    check j["leader"]["leader"].getStr() == "garden-lead"
    check j["active_strands"].len == 1
    check j["active_strands"][0]["task_id"].getStr() == "task-alpha"
    check j["open_seeds"].len == 1
    check j["open_seeds"][0]["id"].getStr() == "open-handoff-task"
    check j["reports"].len == 2

  test "garden doctor --json checks health, supports --fix, and fails closed when Redis is unreachable":
    let pidStr = $getCurrentProcessId()
    let tmpRepo = getTempDir() / ("garden_doctor_repo_" & pidStr)
    let mockBin = getTempDir() / ("garden_doctor_bin_" & pidStr)
    let logFile = mockBin / "invocations.log"
    removeDir(tmpRepo)
    removeDir(mockBin)
    createDir(tmpRepo)
    createDir(mockBin)
    defer:
      removeDir(tmpRepo)
      removeDir(mockBin)

    writeFile(tmpRepo / "garden.toml", "[project]\nname = \"doc-proj\"\n")
    writeFile(tmpRepo / "AGENTS.md", "# AGENTS.md\n\n<!-- BEGIN GARDEN GUIDE [v1.0] -->\nOld guide\n<!-- END GARDEN GUIDE -->\n\n<!-- BEGIN RHIZO GUIDE [v2.0] -->\nok\n<!-- END RHIZO GUIDE -->\n\n<!-- BEGIN VINE GUIDE [v1.8] -->\nok\n<!-- END VINE GUIDE -->\n")

    writeFile(mockBin / "who.json", "[{\"agent\":\"active-w\",\"status\":\"ACTIVE\",\"listener\":\"LISTENING\"},{\"agent\":\"stale-w\",\"status\":\"STALE\",\"listener\":\"NO_LISTENER\"}]")
    writeFile(mockBin / "ping.exit", "0")
    writeFile(mockBin / "rhizo",
      "#!/bin/sh\n" &
      "echo \"rhizo $*\" >> " & quoteShell(logFile) & "\n" &
      "if [ \"$1\" = \"--version\" ]; then echo \"rhizo 0.2.39\"; exit 0; fi\n" &
      "if [ \"$1\" = \"ping\" ]; then\n" &
      "  rc=$(cat " & quoteShell(mockBin / "ping.exit") & ")\n" &
      "  if [ \"$rc\" = \"0\" ]; then echo \"PONG\"; exit 0; else echo \"ERR connection refused\"; exit 1; fi\n" &
      "fi\n" &
      "if [ \"$1\" = \"who\" ]; then cat " & quoteShell(mockBin / "who.json") & "; exit 0; fi\n" &
      "if [ \"$1\" = \"sweep\" ]; then\n" &
      "  echo '[{\"agent\":\"active-w\",\"status\":\"ACTIVE\",\"listener\":\"LISTENING\"}]' > " & quoteShell(mockBin / "who.json") & "\n" &
      "  echo \"Swept 1 stale listener\"\n" &
      "  exit 0\n" &
      "fi\n" &
      "if [ \"$1\" = \"guide\" ]; then echo \"[INSTALLED] Rhizo Guide\"; exit 0; fi\n" &
      "exit 0\n"
    )
    writeFile(mockBin / "vine",
      "#!/bin/sh\n" &
      "if [ \"$1\" = \"--version\" ]; then echo \"vine 0.2.30\"; exit 0; fi\n" &
      "if [ \"$1\" = \"list\" ]; then echo '{\"count\":0,\"strands\":[]}'; exit 0; fi\n" &
      "if [ \"$1\" = \"guide\" ]; then echo \"[INSTALLED] Vine Guide\"; exit 0; fi\n" &
      "exit 0\n"
    )
    writeFile(mockBin / "rift",
      "#!/bin/sh\n" &
      "if [ \"$1\" = \"--version\" ]; then exit 2; fi\n" &
      "if [ \"$1\" = \"--help\" ]; then echo \"Usage: rift\"; exit 0; fi\n" &
      "exit 0\n"
    )
    writeFile(mockBin / "garden",
      "#!/bin/sh\n" &
      "if [ \"$1\" = \"--version\" ]; then echo \"garden v0.2.39\"; exit 0; fi\n" &
      "exit 0\n"
    )
    for b in ["rhizo", "vine", "rift", "garden"]:
      setFilePermissions(mockBin / b, {fpUserRead, fpUserWrite, fpUserExec})

    let origPath = getEnv("PATH")
    putEnv("PATH", mockBin & PathSep & origPath)
    defer: putEnv("PATH", origPath)

    # 1. Read-only check detects outdated Garden Guide + stale Rhizo handle
    let (dOut1, dCode1) = runGardenInProcess(@["doctor", "--dir", tmpRepo, "--json"])
    check dCode1 == 1
    let j1 = parseJson(dOut1.strip())
    check j1["ok"].getBool() == false
    check j1["checks"]["redis"]["status"].getStr() == "ok"
    check j1["checks"]["binaries"]["status"].getStr() == "ok"
    check j1["checks"]["binaries"]["tools"]["rift"]["installed"].getBool() == true
    check j1["checks"]["guides"]["blocks"]["garden"]["status"].getStr() == "fail"
    check j1["checks"]["rhizo_handles"]["status"].getStr() == "warn"
    check j1["checks"]["rhizo_handles"]["stale"].getInt() == 1

    # 2. --fix repairs guide block and runs rhizo sweep
    let (dOut2, dCode2) = runGardenInProcess(@["doctor", "--fix", "--dir", tmpRepo, "--json"])
    check dCode2 == 0
    let j2 = parseJson(dOut2.strip())
    check j2["ok"].getBool() == true
    check j2["status"].getStr() == "ok"
    check j2["checks"]["guides"]["blocks"]["garden"]["in_sync"].getBool() == true
    check j2["checks"]["rhizo_handles"]["stale"].getInt() == 0
    check j2["fixes"].len == 2
    check readFile(logFile).contains("rhizo sweep")

    # 3. Negative control: Redis unreachable fails doctor with exit code 1
    writeFile(mockBin / "ping.exit", "1")
    let (dOut3, dCode3) = runGardenInProcess(@["doctor", "--dir", tmpRepo, "--json"])
    check dCode3 == 1
    let j3 = parseJson(dOut3.strip())
    check j3["ok"].getBool() == false
    check j3["checks"]["redis"]["status"].getStr() == "fail"

  test "garden release --check, atomic version bump, and dirty-tree rejection negative control":
    let pidStr = $getCurrentProcessId()
    let tmpRepo = getTempDir() / ("garden_release_fixture_" & pidStr)
    removeDir(tmpRepo)
    createDir(tmpRepo / "src")
    defer: removeDir(tmpRepo)

    writeFile(tmpRepo / "sample.nimble", "version       = \"0.1.0\"\nauthor = \"Test\"\n")
    writeFile(tmpRepo / "package.json", "{\n  \"name\": \"sample\",\n  \"version\": \"0.1.0\",\n  \"dependencies\": {\n    \"dep\": \"^1.2.3\"\n  }\n}\n")
    writeFile(tmpRepo / "package-lock.json", "{\n  \"name\": \"sample\",\n  \"version\": \"0.1.0\",\n  \"lockfileVersion\": 3,\n  \"packages\": {\n    \"\": {\n      \"name\": \"sample\",\n      \"version\": \"0.1.0\"\n    },\n    \"node_modules/dep\": {\n      \"version\": \"1.2.3\"\n    }\n  }\n}\n")
    writeFile(tmpRepo / "src" / "sample.nim", "const\n  SampleVersion* = \"0.1.0\"\n")
    writeFile(tmpRepo / "src" / "guide.nim", "const\n  GuideVersion* = \"v2.9\"\n")
    writeFile(tmpRepo / "CHANGELOG.md", "# Changelog\n\n## [Unreleased]\n\n### Added\n- Added release command\n\n## [0.1.0] - 2026-10-01\n- Initial\n")

    for cmd in [
      "git -C " & quoteShell(tmpRepo) & " init -q -b main",
      "git -C " & quoteShell(tmpRepo) & " config core.autocrlf false",
      "git -C " & quoteShell(tmpRepo) & " config user.email rel@example.com",
      "git -C " & quoteShell(tmpRepo) & " config user.name ReleaseTester",
      "git -C " & quoteShell(tmpRepo) & " add .",
      "git -C " & quoteShell(tmpRepo) & " commit -q -m init"
    ]:
      let (_, rc) = execCmdEx(cmd)
      check rc == 0

    # 1. --check on clean repo reports mismatch + unreleased entries without mutating
    let (chkOut, chkCode) = runGardenInProcess(@["release", "v0.1.1", "--check", "--dir", tmpRepo, "--json"])
    check chkCode == 0
    let cj = parseJson(chkOut.strip())
    check cj["target_version"].getStr() == "0.1.1"
    check cj["target_tag"].getStr() == "v0.1.1"
    check cj["clean"].getBool() == true
    check cj["all_match_target"].getBool() == false
    check cj["changelog"]["has_unreleased_entries"].getBool() == true
    check cj["files"].len == 5

    # 2. Negative control: dirty tree refuses mutation without --allow-dirty
    writeFile(tmpRepo / "README.md", "dirty\n")
    let (dirtyOut, dirtyCode) = runGardenInProcess(@["release", "0.1.1", "--dir", tmpRepo, "--json"])
    check dirtyCode == 1
    let dj = parseJson(dirtyOut.strip())
    check dj["ok"].getBool() == false
    check dj["clean"].getBool() == false
    check readFile(tmpRepo / "sample.nimble").contains("\"0.1.0\"")
    removeFile(tmpRepo / "README.md")

    # 3. Clean apply bumps all 5 targets atomically, leaves GuideVersion and dep untouched, promotes CHANGELOG
    let (appOut, appCode) = runGardenInProcess(@["release", "v0.1.1", "--dir", tmpRepo, "--json"])
    check appCode == 0
    let aj = parseJson(appOut.strip())
    check aj["ok"].getBool() == true
    check aj["all_match_target"].getBool() == true
    check aj["changelog"]["updated"].getBool() == true

    check readFile(tmpRepo / "sample.nimble").contains("version       = \"0.1.1\"")
    let pkgAfter = parseJson(readFile(tmpRepo / "package.json"))
    check pkgAfter["version"].getStr() == "0.1.1"
    check pkgAfter["dependencies"]["dep"].getStr() == "^1.2.3"
    let lockAfter = parseJson(readFile(tmpRepo / "package-lock.json"))
    check lockAfter["version"].getStr() == "0.1.1"
    check lockAfter["packages"][""]["version"].getStr() == "0.1.1"
    check lockAfter["packages"]["node_modules/dep"]["version"].getStr() == "1.2.3"
    check readFile(tmpRepo / "src" / "sample.nim").contains("SampleVersion* = \"0.1.1\"")
    check readFile(tmpRepo / "src" / "guide.nim").contains("GuideVersion* = \"v2.9\"")
    let clAfter = readFile(tmpRepo / "CHANGELOG.md")
    check clAfter.contains("## [Unreleased]\n\n## [0.1.1] - ")
    check clAfter.contains("- Added release command")

    # 4. Negative control: invalid semver fails with exit 1
    let (_, badVerCode) = runGardenInProcess(@["release", "not-a-semver", "--dir", tmpRepo, "--json"])
    check badVerCode == 1

  test "garden journal CLI filtering, parseSinceDuration, and seed_planted/release_bumped emission":
    let pidStr = $getCurrentProcessId()
    let tmpDir = getTempDir() / ("garden_journal_test_" & pidStr)
    removeDir(tmpDir)
    createDir(tmpDir / "src")
    defer: removeDir(tmpDir)

    let tmpJournal = tmpDir / "journal.jsonl"
    let prevJournalEnv = getEnv("GARDEN_JOURNAL_PATH", "")
    let hadJournalEnv = existsEnv("GARDEN_JOURNAL_PATH")
    let prevEnableEnv = getEnv("GARDEN_JOURNAL_ENABLE", "")
    let hadEnableEnv = existsEnv("GARDEN_JOURNAL_ENABLE")
    defer:
      if hadJournalEnv: putEnv("GARDEN_JOURNAL_PATH", prevJournalEnv)
      else: delEnv("GARDEN_JOURNAL_PATH")
      if hadEnableEnv: putEnv("GARDEN_JOURNAL_ENABLE", prevEnableEnv)
      else: delEnv("GARDEN_JOURNAL_ENABLE")

    # 1. parseSinceDuration positive and negative controls
    let nowEp = 1700000000'i64
    check parseSinceDuration("30m", nowEp) == nowEp - 1800
    check parseSinceDuration("24h", nowEp) == nowEp - 86400
    check parseSinceDuration("7d", nowEp) == nowEp - 604800
    check parseSinceDuration("2w", nowEp) == nowEp - 1209600
    check parseSinceDuration("1699990000", nowEp) == 1699990000'i64
    check parseSinceDuration("2026-12-11", nowEp) > 0'i64
    check parseSinceDuration("2026-12-11T12:00:00Z", nowEp) > 0'i64
    for badSince in @["", "bogus", "-5d", "2026-99-99"]:
      var raised = false
      try:
        discard parseSinceDuration(badSince, nowEp)
      except ValueError:
        raised = true
      check raised

    # 2. Seed and release fixtures write to isolated GARDEN_JOURNAL_PATH
    putEnv("GARDEN_JOURNAL_PATH", tmpJournal)
    check getJournalPath() == tmpJournal

    let (plOut, plCode) = runGardenInProcess(@[
      "plant", "Journaled Feature", "--id", "seed-journal-1",
      "--season", "spring", "--sunlight", "high", "--project-dir", tmpDir, "--json"
    ])
    check plCode == 0
    check parseJson(plOut.strip())["id"].getStr() == "seed-journal-1"

    writeFile(tmpDir / "sample.nimble", "version = \"0.1.0\"\nauthor = \"Test\"\n")
    writeFile(tmpDir / "src" / "sample.nim", "const SampleVersion* = \"0.1.0\"\n")
    writeFile(tmpDir / "CHANGELOG.md", "# Changelog\n\n## [Unreleased]\n\n### Added\n- Item\n")
    for cmd in [
      "git -C " & quoteShell(tmpDir) & " init -q -b main",
      "git -C " & quoteShell(tmpDir) & " config core.autocrlf false",
      "git -C " & quoteShell(tmpDir) & " config user.email j@example.com",
      "git -C " & quoteShell(tmpDir) & " config user.name JournalTester",
      "git -C " & quoteShell(tmpDir) & " add sample.nimble src/sample.nim CHANGELOG.md",
      "git -C " & quoteShell(tmpDir) & " commit -q -m init"
    ]:
      let (_, rc) = execCmdEx(cmd)
      check rc == 0

    # --check must NOT emit release_bumped
    let (_, relChkCode) = runGardenInProcess(@["release", "0.1.1", "--check", "--dir", tmpDir, "--allow-dirty", "--json"])
    check relChkCode == 0
    check readJournalEntries(tmpJournal, eventFilter = "release_bumped").len == 0

    # Clean apply emits release_bumped
    let (_, relAppCode) = runGardenInProcess(@["release", "0.1.1", "--dir", tmpDir, "--allow-dirty", "--json"])
    check relAppCode == 0

    # Append additional synthetic entries + a malformed JSONL line to exercise filtering & sorting
    let f = open(tmpJournal, fmAppend)
    try:
      f.writeLine("{not-valid-json")
      f.writeLine($(%*{
        "ts": "2026-12-10T10:00:00Z", "epoch": 1700000100, "event": "audit_approved",
        "source": "vine", "project": "OtherProj", "task_id": "task-other-1",
        "agent": "worker-alpha", "auditor": "Auditor-One", "summary": "Older approved"
      }))
      f.writeLine($(%*{
        "ts": "2026-12-11T18:00:00Z", "epoch": 1799999999, "event": "strand_woven",
        "source": "vine", "project": "OtherProj", "task_id": "task-other-2",
        "agent": "worker-beta", "auditor": "Auditor-One", "summary": "Newest woven"
      }))
    finally:
      f.close()

    # Verify CLI filters (--project, --task, --agent case-insensitively matching agent or auditor, --event, --since, --limit, --json)
    let (jAllOut, jAllCode) = runGardenInProcess(@["journal", "--json"])
    check jAllCode == 0
    let jAll = parseJson(jAllOut.strip())
    check jAll["ok"].getBool() == true
    check jAll["count"].getInt() == 4
    check jAll["entries"][0]["event"].getStr() == "strand_woven"

    let (jProjOut, jProjCode) = runGardenInProcess(@["journal", "--project", "otherproj", "--limit", "1", "--json"])
    check jProjCode == 0
    let jProj = parseJson(jProjOut.strip())
    check jProj["count"].getInt() == 1
    check jProj["entries"][0]["task_id"].getStr() == "task-other-2"

    let (jTaskOut, jTaskCode) = runGardenInProcess(@["journal", "--task", "TASK-OTHER-1", "--json"])
    check jTaskCode == 0
    let jTask = parseJson(jTaskOut.strip())
    check jTask["count"].getInt() == 1
    check jTask["entries"][0]["event"].getStr() == "audit_approved"

    let (jAudOut, jAudCode) = runGardenInProcess(@["journal", "--agent", "auditor-one", "--since", "1700000200", "--json"])
    check jAudCode == 0
    let jAud = parseJson(jAudOut.strip())
    check jAud["count"].getInt() == 1
    check jAud["entries"][0]["task_id"].getStr() == "task-other-2"

    let (jPlantOut, jPlantCode) = runGardenInProcess(@["journal", "--event", "seed_planted", "--json"])
    check jPlantCode == 0
    let jPlant = parseJson(jPlantOut.strip())
    check jPlant["count"].getInt() == 1
    check jPlant["entries"][0]["seed_id"].getStr() == "seed-journal-1"

    let (jRelOut, jRelCode) = runGardenInProcess(@["journal", "--event", "release_bumped"])
    check jRelCode == 0
    check jRelOut.contains("release_bumped")
    check jRelOut.contains("0.1.1")

    # Negative controls: invalid --since (exit 1), invalid --limit (exit 1), unknown option (exit 2)
    let (_, badSinceCode) = runGardenInProcess(@["journal", "--since", "not-a-duration"])
    check badSinceCode == 1
    let (_, badLimitCode) = runGardenInProcess(@["journal", "--limit", "0"])
    check badLimitCode == 1
    let (_, unkCode) = runGardenInProcess(@["journal", "--unknown-flag"])
    check unkCode == 2

    # 3. detectJournalContext EEK harness detection (EEK_SESSION_ID, RHIZO_SESSION_ID=eek:..., negative control)
    let harnessVars = [
      "ANTIGRAVITY_APP_DIR", "CLAUDE_CODE", "OPENCODE_DESKTOP", "OPENCODE_SESSION_ID",
      "CODEX_CLI", "CODEX_SESSION_ID", "PI_SESSION_ID", "EEK_SESSION_ID", "RHIZO_SESSION_ID"
    ]
    var savedHarnessEnv: seq[tuple[key: string, had: bool, val: string]] = @[]
    for k in harnessVars:
      savedHarnessEnv.add((k, existsEnv(k), getEnv(k, "")))
      delEnv(k)
    defer:
      for item in savedHarnessEnv:
        if item.had: putEnv(item.key, item.val)
        else: delEnv(item.key)

    putEnv("EEK_SESSION_ID", "eek-sess-42")
    check detectJournalContext().harness == "EEK"
    delEnv("EEK_SESSION_ID")

    putEnv("RHIZO_SESSION_ID", "eek:session-99")
    check detectJournalContext().harness == "EEK"

    putEnv("RHIZO_SESSION_ID", "other:session-99")
    check detectJournalContext().harness == ""

    putEnv("PI_SESSION_ID", "pi-1")
    putEnv("EEK_SESSION_ID", "eek-sess-42")
    check detectJournalContext().harness == "Pi"

  test "resolveCanonicalProjectName, doctor remote strands, and teardown host guard":
    let pidStr = $getCurrentProcessId()
    let tmpBase = getTempDir() / ("garden_cluster_p1_" & pidStr)
    let bareRepo = tmpBase / "demo-cluster.git"
    let checkoutA = tmpBase / "alice-app"
    let checkoutB = tmpBase / "bob-worker"
    let mockBin = tmpBase / "mock_bin"
    let closeLog = mockBin / "closed.log"
    removeDir(tmpBase)
    createDir(bareRepo)
    createDir(mockBin)
    defer: removeDir(tmpBase)

    # Save & restore env vars used by canonical project resolution / machine identity
    let savedVars = [
      ("GARDEN_PROJECT", existsEnv("GARDEN_PROJECT"), getEnv("GARDEN_PROJECT", "")),
      ("RHIZO_PROJECT", existsEnv("RHIZO_PROJECT"), getEnv("RHIZO_PROJECT", "")),
      ("GARDEN_MACHINE_ID", existsEnv("GARDEN_MACHINE_ID"), getEnv("GARDEN_MACHINE_ID", "")),
      ("VINE_MACHINE_ID", existsEnv("VINE_MACHINE_ID"), getEnv("VINE_MACHINE_ID", "")),
      ("RHIZO_MACHINE_ID", existsEnv("RHIZO_MACHINE_ID"), getEnv("RHIZO_MACHINE_ID", ""))
    ]
    for (k, _, _) in savedVars: delEnv(k)
    defer:
      for (k, had, val) in savedVars:
        if had: putEnv(k, val) else: delEnv(k)

    # 1. Unified canonical project name priority: garden.toml -> env -> git origin -> lastPathPart
    check normalizeOriginSlug("git@github.com:axiomantic/Demo-Repo.git") == "demo-repo"
    check normalizeOriginSlug("https://github.com/axiomantic/my-app.git/") == "my-app"
    check normalizeOriginSlug("/srv/git/demo-cluster.git") == "demo-cluster"

    check execCmdEx("git init --bare -q " & quoteShell(bareRepo))[1] == 0
    check execCmdEx("git clone -q " & quoteShell(bareRepo) & " " & quoteShell(checkoutA))[1] == 0
    check execCmdEx("git clone -q " & quoteShell(bareRepo) & " " & quoteShell(checkoutB))[1] == 0
    check resolveCanonicalProjectName(checkoutA) == "demo-cluster"
    check resolveCanonicalProjectName(checkoutB) == "demo-cluster"

    putEnv("RHIZO_PROJECT", "env-proj")
    check resolveCanonicalProjectName(checkoutA) == "env-proj"
    putEnv("GARDEN_PROJECT", "garden-env-proj")
    check resolveCanonicalProjectName(checkoutA) == "garden-env-proj"

    writeFile(checkoutA / "garden.toml", "[project]\nname = \"Toml-Proj\"\n")
    check resolveCanonicalProjectName(checkoutA) == "toml-proj"
    delEnv("GARDEN_PROJECT")
    delEnv("RHIZO_PROJECT")

    # 2. doctor classifies remote-host strands as remote (not orphaned) and includes host info on handles
    putEnv("RHIZO_MACHINE_ID", "node-a")
    writeFile(mockBin / "rhizo",
      "#!/bin/sh\n" &
      "if [ \"$1\" = \"--version\" ]; then echo \"rhizo 0.2.43\"; exit 0; fi\n" &
      "if [ \"$1\" = \"ping\" ]; then echo \"PONG\"; exit 0; fi\n" &
      "if [ \"$1\" = \"who\" ]; then echo '[{\"agent\":\"local-w\",\"project\":\"toml-proj\",\"status\":\"ACTIVE\",\"listener\":\"LISTENING\",\"host\":\"host-a\",\"machine_id\":\"node-a\"},{\"agent\":\"remote-w\",\"project\":\"toml-proj\",\"status\":\"ACTIVE\",\"listener\":\"LISTENING\",\"host\":\"host-b\",\"machine_id\":\"node-b\"}]'; exit 0; fi\n" &
      "if [ \"$1\" = \"close\" ]; then echo \"$2\" >> " & quoteShell(closeLog) & "; exit 0; fi\n" &
      "exit 0\n"
    )
    writeFile(mockBin / "vine",
      "#!/bin/sh\n" &
      "if [ \"$1\" = \"--version\" ]; then echo \"vine 0.2.37\"; exit 0; fi\n" &
      "if [ \"$1\" = \"list\" ]; then echo '{\"strands\":[{\"task_id\":\"t-remote\",\"lifecycle_state\":\"WORKING\",\"machine_id\":\"node-b\",\"host\":\"host-b\",\"strand_path\":\"/opt/bob/ws/t-remote\"},{\"task_id\":\"t-orphan\",\"lifecycle_state\":\"WORKING\",\"machine_id\":\"node-a\",\"host\":\"host-a\",\"strand_path\":\"/nonexistent/local/t-orphan\"}]}'; exit 0; fi\n" &
      "exit 0\n"
    )
    writeFile(mockBin / "rift", "#!/bin/sh\nexit 0\n")
    writeFile(mockBin / "garden", "#!/bin/sh\necho \"garden v0.2.49\"; exit 0\n")
    for b in ["rhizo", "vine", "rift", "garden"]:
      setFilePermissions(mockBin / b, {fpUserRead, fpUserWrite, fpUserExec})

    let origPath = getEnv("PATH")
    putEnv("PATH", mockBin & PathSep & origPath)
    defer: putEnv("PATH", origPath)

    let (dOut, _) = runGardenInProcess(@["doctor", "--dir", checkoutA, "--json"])
    let dj = parseJson(dOut.strip())
    check dj["checks"]["strands"]["remote"].getInt() == 1
    check dj["checks"]["strands"]["remote_tasks"][0].getStr() == "t-remote"
    check dj["checks"]["strands"]["orphaned"].getInt() == 1
    check dj["checks"]["strands"]["orphaned_tasks"][0].getStr() == "t-orphan"
    check dj["checks"]["rhizo_handles"]["handles"].len == 2
    check dj["checks"]["rhizo_handles"]["handles"][1]["host"].getStr() == "host-b"

    # 3. doTeardown skips remote-host agents by default, closes them with --all-hosts
    let (tdOut1, tdCode1) = runGardenInProcess(@["teardown", "--project-dir", checkoutA, "--json"])
    check tdCode1 == 0
    let tj1 = parseJson(tdOut1.strip())
    check tj1["project"].getStr() == "toml-proj"
    check "local-w" in tj1["closed"].getElems().mapIt(it.getStr())
    check "remote-w" notin tj1["closed"].getElems().mapIt(it.getStr())
    check "remote-w" in tj1["skipped_remote"].getElems().mapIt(it.getStr())

    let (tdOut2, tdCode2) = runGardenInProcess(@["teardown", "--project-dir", checkoutA, "--all-hosts", "--json"])
    check tdCode2 == 0
    let tj2 = parseJson(tdOut2.strip())
    check "remote-w" in tj2["closed"].getElems().mapIt(it.getStr())
    check tj2["all_hosts"].getBool() == true










