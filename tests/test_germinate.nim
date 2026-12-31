# tests/test_germinate.nim
# Full test coverage for Garden germinate subcommands (dispatch, prompt, inline, status), invalid seed rejection, and JSON output.

import std/[os, strutils, json, unittest]
import ../src/[seed, germinate, garden]
import ./test_helpers

suite "Garden Germinate Core Engine Suite":

  test "germinateStatus returns lifecycle stage and visual pipeline":
    let tmpDir = getTempDir() / ("garden_germ_status_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let s = plantSeed("Botanical Compiler", projectRoot = tmpDir, season = "spring", sunlight = "high")
    let (ok, _, jNode) = germinateStatus(s.id, tmpDir)
    check ok == true

    check jNode["status"].getStr() == "ok"
    check jNode["action"].getStr() == "status"
    check jNode["seed_id"].getStr() == s.id
    check jNode["lifecycle_stage"].getStr() == "SOWN"
    check jNode["framing_status"].getStr() == "UNFRAMED"
    check jNode["frame_authority"].getStr() == ""
    check jNode["frame_ref"].getStr() == ""
    check jNode["framing_valid"].getBool() == false

  test "germinatePrompt generates prompt cards in tmp directory and supports --inline":
    let tmpDir = getTempDir() / ("garden_germ_prompt_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let s = plantSeed(
      "Gossip Bus",
      projectRoot = tmpDir,
      season = "autumn",
      sunlight = "blazing",
      tags = @["p2p", "bus"],
      framePacket = "# PROBLEM FRAME PACKET\n- Invariant: signed gossip envelopes",
      frameAuthority = "INTERACTIVE"
    )
    let (ok, _, jNode) = germinatePrompt(s.id, targetWorker = "architect", projectRoot = tmpDir)
    defer:
      if jNode.hasKey("temp_dir") and jNode["temp_dir"].getStr().len > 0:
        removeDir(jNode["temp_dir"].getStr())
    check ok == true

    check jNode["action"].getStr() == "prompt"
    check jNode["count"].getInt() == 1
    check jNode["prompts"][0]["prompt"].getStr().contains("``````````markdown")
    check jNode["prompts"][0]["prompt"].getStr().contains("### Locked Problem Frame Packet")
    check jNode["prompts"][0]["prompt"].getStr().contains("signed gossip envelopes")
    check jNode.hasKey("temp_dir")
    check jNode["prompts"][0].hasKey("file_path")
    check fileExists(jNode["prompts"][0]["file_path"].getStr())

    # Verify seed status was transitioned to PROMPTED
    let reloaded = loadSeed(s.id, tmpDir)
    check reloaded.status == "PROMPTED"

    # Test inline mode
    let (iOk, iMsg, _) = germinatePrompt(s.id, targetWorker = "architect", projectRoot = tmpDir, inlineOutput = true)
    check iOk == true
    check iMsg.contains("``````````markdown")
    check iMsg.contains("Swarm Germination Card: Gossip Bus")
    check iMsg.contains("### Locked Problem Frame Packet")

  test "germinateDispatch enqueues task and updates status to DISPATCHED":
    let tmpDir = getTempDir() / ("garden_germ_disp_" & $getCurrentProcessId())
    createDir(tmpDir / "docs" / "frames")
    defer: removeDir(tmpDir)

    let mockDir = tmpDir / "bin"
    createDir(mockDir)
    let mockRhizo = mockDir / "rhizo"
    writeFile(mockRhizo, "#!/bin/sh\necho 'msg-disp-1'\nexit 0\n")
    setFilePermissions(mockRhizo, {fpUserRead, fpUserWrite, fpUserExec})
    let origPath = getEnv("PATH")
    putEnv("PATH", mockDir & PathSep & origPath)
    defer: putEnv("PATH", origPath)

    writeFile(tmpDir / "docs" / "frames" / "queue-dispatch-task.md", "# Frame\n- Owner: queue")
    let s = plantSeed(
      "Queue Dispatch Task",
      projectRoot = tmpDir,
      season = "winter",
      sunlight = "medium",
      frameRef = "docs/frames/queue-dispatch-task.md",
      frameAuthority = "AUTONOMOUS_DEFAULT"
    )
    let (ok, _, jNode) = germinateDispatch(s.id, tmpDir)
    check ok == true

    check jNode["action"].getStr() == "dispatch"
    check jNode["enqueued"].getBool() == true
    check jNode["message"].getStr() == "msg-disp-1"
    check jNode["seed"]["status"].getStr() == "DISPATCHED"
    check jNode["task"]["framing_status"].getStr() == "FRAMED"
    check jNode["task"]["frame_authority"].getStr() == "AUTONOMOUS_DEFAULT"
    check jNode["task"]["frame_ref"].getStr() == "docs/frames/queue-dispatch-task.md"
    check jNode["task"]["frame_packet"].getStr() == "# Frame\n- Owner: queue"

    let reloaded = loadSeed(s.id, tmpDir)
    check reloaded.status == "DISPATCHED"

  test "germinateDispatch fails closed when rhizo enqueue exits non-zero":
    let tmpDir = getTempDir() / ("garden_germ_disp_fail_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let mockDir = tmpDir / "bin"
    createDir(mockDir)
    let mockRhizo = mockDir / "rhizo"
    writeFile(mockRhizo, "#!/bin/sh\necho 'redis connection refused' >&2\nexit 1\n")
    setFilePermissions(mockRhizo, {fpUserRead, fpUserWrite, fpUserExec})
    let origPath = getEnv("PATH")
    putEnv("PATH", mockDir & PathSep & origPath)
    defer: putEnv("PATH", origPath)

    let s = plantSeed("Fail Closed Task", projectRoot = tmpDir, framePacket = "# Frame\n- fail closed")
    let (ok, msg, jNode) = germinateDispatch(s.id, tmpDir)
    check ok == false
    check msg.contains("Failed to enqueue seed")
    check msg.contains("redis connection refused")
    check jNode["status"].getStr() == "dispatch_failed"
    check jNode["action"].getStr() == "dispatch"
    check jNode["seed_id"].getStr() == s.id
    check jNode["enqueued"].getBool() == false
    check jNode["error"].getStr().contains("redis connection refused")
    check loadSeed(s.id, tmpDir).status == "SOWN"

  test "germinateInline runs 3-stage dialectical pump and marks GERMINATED":
    let tmpDir = getTempDir() / ("garden_germ_inline_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let s = plantSeed("Inline Engine", projectRoot = tmpDir, framePacket = "# Frame\n- Inline ok")
    let (ok, _, jNode) = germinateInline(s.id, tmpDir)
    check ok == true

    check jNode["action"].getStr() == "inline"
    check jNode["lifecycle_stage"].getStr() == "GERMINATED"
    check jNode["stages"].len == 3
    check jNode["framing_status"].getStr() == "FRAMED"

    let reloaded = loadSeed(s.id, tmpDir)
    check reloaded.status == "GERMINATED"

  test "Negative controls: unframed gate, broken frame_ref, allowUnframed bypass, and invalid seed rejection":
    let tmpDir = getTempDir() / ("garden_germ_neg_" & $getCurrentProcessId())
    createDir(tmpDir / "docs" / "frames")
    defer: removeDir(tmpDir)

    # Unframed seed fails closed on dispatch, prompt, and inline
    let uf = plantSeed("Unframed Gate Seed", projectRoot = tmpDir)
    let (dOk, dMsg, dJ) = germinateDispatch(uf.id, tmpDir)
    check dOk == false
    check dMsg.contains("UNFRAMED")
    check dJ["status"].getStr() == "unframed"
    check dJ["framing_status"].getStr() == "UNFRAMED"

    let (pOk, _, pJ) = germinatePrompt(uf.id, projectRoot = tmpDir)
    check pOk == false
    check pJ["status"].getStr() == "unframed"

    let (iOk, _, iJ) = germinateInline(uf.id, tmpDir)
    check iOk == false
    check iJ["status"].getStr() == "unframed"

    # Missing frame_ref fails closed even after seed was originally FRAMED, including with allowUnframed=true
    writeFile(tmpDir / "docs" / "frames" / "temp.md", "# Frame\n- temp")
    let br = plantSeed("Broken Ref Seed", projectRoot = tmpDir, frameRef = "docs/frames/temp.md")
    removeFile(tmpDir / "docs" / "frames" / "temp.md")
    let (bOk, bMsg, bJ) = germinateDispatch(br.id, tmpDir)
    check bOk == false
    check bMsg.contains("does not exist")
    check bJ["status"].getStr() == "unframed"
    check bJ["frame_ref"].getStr() == "docs/frames/temp.md"
    let (baOk, baMsg, baJ) = germinateDispatch(br.id, tmpDir, allowUnframed = true)
    check baOk == false
    check baMsg.contains("does not exist")
    check baJ["status"].getStr() == "unframed"
    check baJ["framing_status"].getStr() == "FRAMED"
    let (bpOk, _, _) = germinatePrompt(br.id, projectRoot = tmpDir, allowUnframed = true)
    check bpOk == false
    let (biOk, _, _) = germinateInline(br.id, tmpDir, allowUnframed = true)
    check biOk == false
    check loadSeed(br.id, tmpDir).framingStatus == "FRAMED"

    # Corrupt FRAMED seed with neither frame_ref nor frame_packet fails closed even with allowUnframed=true
    var corrupt = plantSeed("Empty Framed Seed", projectRoot = tmpDir)
    corrupt.framingStatus = "FRAMED"
    corrupt.frameAuthority = "INVALID_AUTH"
    discard saveSeed(corrupt, tmpDir)
    let (cOk, cMsg, cJ) = germinateInline(corrupt.id, tmpDir, allowUnframed = true)
    check cOk == false
    check cMsg.contains("neither a valid frame_ref nor a non-empty frame_packet")
    check cJ["status"].getStr() == "unframed"
    check cJ["framing_status"].getStr() == "FRAMED"

    # allowUnframed succeeds on UNFRAMED and records BYPASSED/BYPASS
    let (aOk, _, aJ) = germinateInline(uf.id, tmpDir, allowUnframed = true)
    check aOk == true
    check aJ["framing_status"].getStr() == "BYPASSED"
    check aJ["frame_authority"].getStr() == "BYPASS"
    check aJ["seed"]["framing_status"].getStr() == "BYPASSED"
    check aJ["seed"]["frame_authority"].getStr() == "BYPASS"

    let (ok1, msg1, _) = germinateStatus("unknown-seed-id", tmpDir)
    check ok1 == false
    check msg1.contains("Seed not found")

    let (ok2, msg2, _) = germinateDispatch("missing-seed", tmpDir)
    check ok2 == false
    check msg2.contains("Seed not found")

    let (ok3, msg3, _) = germinatePrompt("fake-seed", projectRoot = tmpDir)
    check ok3 == false
    check msg3.contains("Seed not found")

    let (ok4, msg4, _) = germinateInline("ghost-seed", tmpDir)
    check ok4 == false
    check msg4.contains("Seed not found")

suite "Garden CLI 'garden germinate' Integration Suite":

  test "CLI garden germinate status outputs formatted text and json":
    let tmpDir = getTempDir() / ("garden_cli_germ_status_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    discard captureRet(proc (): int = doPlant("CLI Status Seed", "", "", "", "", tmpDir, false, false))

    # Formatted status
    let (sOut, sCode) = captureRet(proc (): int =
      doGerminate("status", "cli-status-seed", projectDir = tmpDir)
    )
    check sCode == 0
    check sOut.contains("Framing:  UNFRAMED")

    # JSON status
    let (jOut, jCode) = captureRet(proc (): int =
      doGerminate("status", "cli-status-seed", projectDir = tmpDir, jsonOutput = true)
    )
    check jCode == 0
    let j = parseJson(jOut.strip())
    check j["action"].getStr() == "status"
    check j["seed_id"].getStr() == "cli-status-seed"
    check j["lifecycle_stage"].getStr() == "SOWN"
    check j["framing_status"].getStr() == "UNFRAMED"
    check j["framing_valid"].getBool() == false

  test "CLI garden germinate prompt emits 10-backtick prompt cards":
    let tmpDir = getTempDir() / ("garden_cli_germ_prompt_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    discard captureRet(proc (): int = doPlant("CLI Prompt Seed", "summer", "high", "", "", tmpDir, false, false, framePacket = "# Frame\n- CLI prompt"))

    let (_, pCode) = captureRet(proc (): int =
      doGerminate("prompt", "cli-prompt-seed", targetWorker = "auditor", projectDir = tmpDir)
    )
    check pCode == 0

    # Verify --inline flag
    let (iOut, iCode) = captureRet(proc (): int =
      doGerminate("prompt", "cli-prompt-seed", targetWorker = "auditor", projectDir = tmpDir, inlineOutput = true)
    )
    check iCode == 0
    check iOut.contains("``````````markdown")
    check iOut.contains("CLI Prompt Seed")
    check iOut.contains("### Locked Problem Frame Packet")

    let (jOut, jCode) = captureRet(proc (): int =
      doGerminate("prompt", "cli-prompt-seed", projectDir = tmpDir, jsonOutput = true)
    )
    check jCode == 0
    let j = parseJson(jOut.strip())
    defer:
      if j.hasKey("temp_dir") and j["temp_dir"].getStr().len > 0:
        removeDir(j["temp_dir"].getStr())
    check j["action"].getStr() == "prompt"
    check j["prompts"].len > 0
    check j["prompts"][0].hasKey("file_path")
    check fileExists(j["prompts"][0]["file_path"].getStr())

  test "CLI garden germinate dispatch and inline execution":
    let tmpDir = getTempDir() / ("garden_cli_germ_exec_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let mockDir = tmpDir / "bin"
    createDir(mockDir)
    let mockRhizo = mockDir / "rhizo"
    writeFile(mockRhizo, "#!/bin/sh\necho 'msg-cli-1'\nexit 0\n")
    setFilePermissions(mockRhizo, {fpUserRead, fpUserWrite, fpUserExec})
    let origPath = getEnv("PATH")
    putEnv("PATH", mockDir & PathSep & origPath)
    defer: putEnv("PATH", origPath)

    discard captureRet(proc (): int = doPlant("Execution Target", "", "", "", "", tmpDir, false, false))

    # Unframed rejected via CLI --json with status=unframed
    let (uOut, uCode) = runGardenInProcess(@["germinate", "dispatch", "execution-target", "--project-dir", tmpDir, "--json"])
    check uCode != 0
    let uJson = parseJson(uOut.strip())
    check uJson["status"].getStr() == "unframed"
    check uJson["framing_status"].getStr() == "UNFRAMED"

    # Dispatch with --allow-unframed succeeds and records BYPASSED/BYPASS
    let (dOut, dCode) = runGardenInProcess(@["germinate", "dispatch", "execution-target", "--project-dir", tmpDir, "--allow-unframed", "--json"])
    check dCode == 0
    let dJson = parseJson(dOut.strip())
    check dJson["action"].getStr() == "dispatch"
    check dJson["seed"]["status"].getStr() == "DISPATCHED"
    check dJson["seed"]["framing_status"].getStr() == "BYPASSED"
    check dJson["seed"]["frame_authority"].getStr() == "BYPASS"

    # Inline on BYPASSED seed succeeds without flag
    let (iOut, iCode) = captureRet(proc (): int =
      doGerminate("inline", "execution-target", projectDir = tmpDir, jsonOutput = true)
    )
    check iCode == 0
    let iJson = parseJson(iOut.strip())
    check iJson["action"].getStr() == "inline"
    check iJson["lifecycle_stage"].getStr() == "GERMINATED"
    check iJson["stages"].len == 3

  test "CLI negative controls: missing seed, unknown action, missing seed id":
    let tmpDir = getTempDir() / ("garden_cli_germ_neg_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    # Missing arguments
    let (mOut, mCode) = runGardenInProcess(@["germinate"])
    check mCode != 0
    check mOut.contains("Usage: garden germinate")

    # Missing seed id
    let (sOut, sCode) = runGardenInProcess(@["germinate", "dispatch"])
    check sCode != 0
    check sOut.contains("Usage: garden germinate dispatch")

    # Unknown action
    let (uOut, uCode) = captureRet(proc (): int =
      doGerminate("dance", "some-seed", projectDir = tmpDir)
    )
    check uCode != 0
    check uOut.contains("Unknown germinate action")

    # Non-existent seed rejection
    let (nOut, nCode) = captureRet(proc (): int =
      doGerminate("status", "non-existent-seed", projectDir = tmpDir)
    )
    check nCode != 0
    check nOut.contains("Seed not found")

    # Non-existent seed rejection with --json
    let (njOut, njCode) = captureRet(proc (): int =
      doGerminate("status", "non-existent-seed", projectDir = tmpDir, jsonOutput = true)
    )
    check njCode != 0
    let nj = parseJson(njOut.strip())
    check nj["status"].getStr() == "error"
    check nj["error"].getStr().contains("Seed not found")
