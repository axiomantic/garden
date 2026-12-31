# tests/test_seed.nim
# Full test coverage for Garden seed data model, TOML storage, CLI plant consumer, and negative controls.

import std/[os, strutils, json, unittest]
import ../src/[seed, garden]
import ./test_helpers

suite "Garden Botanical Seed Data Model & Persistence Suite":

  test "Seed schema creation with default attributes":
    let tmpDir = getTempDir() / ("garden_seed_test_defaults_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let s = plantSeed("Botanical Core Pipeline", projectRoot = tmpDir)
    check s.title == "Botanical Core Pipeline"
    check s.id == "botanical-core-pipeline"
    check s.season == "spring"
    check s.sunlight == "medium"
    check s.status == "SOWN"
    check s.tags.len == 0
    check s.createdAt.len > 0
    check s.updatedAt.len > 0
    check s.filePath == tmpDir / ".garden" / "seeds" / "botanical-core-pipeline.toml"
    check fileExists(s.filePath)

  test "Seed custom attributes, tags, and explicit ID":
    let tmpDir = getTempDir() / ("garden_seed_test_custom_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let s = plantSeed(
      title = "P2P Task Gossip",
      projectRoot = tmpDir,
      season = "autumn",
      sunlight = "blazing",
      tags = @["p2p", "gossip", "rhizo"],
      customId = "custom-gossip-seed"
    )
    check s.title == "P2P Task Gossip"
    check s.id == "custom-gossip-seed"
    check s.season == "autumn"
    check s.sunlight == "blazing"
    check s.status == "SOWN"
    check s.tags == @["p2p", "gossip", "rhizo"]
    check fileExists(tmpDir / ".garden" / "seeds" / "custom-gossip-seed.toml")

  test "TOML serialization and deserialization round-trip":
    let orig = Seed(
      id: "auth-gateway",
      title: "Authentication Gateway & Tokens",
      season: "winter",
      sunlight: "high",
      tags: @["auth", "tokens", "security"],
      status: "SOWN",
      createdAt: "2026-10-15T20:00:00Z",
      updatedAt: "2026-10-15T21:00:00Z",
      filePath: "/tmp/auth-gateway.toml"
    )
    let tomlStr = toToml(orig)
    let parsed = parseTomlSeed(tomlStr, "/tmp/auth-gateway.toml")
    check parsed.id == orig.id
    check parsed.title == orig.title
    check parsed.season == orig.season
    check parsed.sunlight == orig.sunlight
    check parsed.status == orig.status
    check parsed.tags == orig.tags
    check parsed.createdAt == orig.createdAt
    check parsed.updatedAt == orig.updatedAt

  test "TOML control-character escaping round-trips with zero raw control bytes":
    let special = "a\bb\fc\x00d\x07e\x1Ff\x7Fg\\h\"i\nj\rk\tl"
    let orig = Seed(
      id: "ctrl-roundtrip",
      title: special,
      season: "spring",
      sunlight: "medium",
      tags: @[special],
      status: "SOWN",
      createdAt: "2026-12-31T00:00:00Z",
      updatedAt: "2026-12-31T00:00:00Z",
      framePacket: special
    )
    let tomlStr = toToml(orig)
    for line in tomlStr.splitLines():
      for c in line:
        check ord(c) >= 0x20 and ord(c) != 0x7F
    check tomlStr.contains("\\b")
    check tomlStr.contains("\\f")
    check tomlStr.contains("\\u0000")
    check tomlStr.contains("\\u0007")
    check tomlStr.contains("\\u001F")
    check tomlStr.contains("\\u007F")

    let parsed = parseTomlSeed(tomlStr)
    check parsed.title == special
    check parsed.tags == @[special]
    check parsed.framePacket == special

    # Invalid \u escape sequences must not crash
    let invalidU = parseTomlSeed("id = \"bad-u\"\ntitle = \"x\\u12y\\uZZZZz\\uD800\"\n")
    check invalidU.title == "x\\u12y\\uZZZZz\\uD800"

  test "JSON serialization and deserialization":
    let orig = Seed(
      id: "json-seed",
      title: "JSON Output Seed",
      season: "summer",
      sunlight: "low",
      tags: @["json", "api"],
      status: "SOWN",
      createdAt: "2026-10-15T12:00:00Z",
      updatedAt: "2026-10-15T12:00:00Z",
      filePath: "/tmp/json-seed.toml"
    )
    let j = orig.toJson()
    check j["id"].getStr() == "json-seed"
    check j["title"].getStr() == "JSON Output Seed"
    check j["season"].getStr() == "summer"
    check j["sunlight"].getStr() == "low"
    check j["status"].getStr() == "SOWN"
    check j["tags"].len == 2
    check j["tags"][0].getStr() == "json"
    check j["tags"][1].getStr() == "api"
    check j["path"].getStr() == "/tmp/json-seed.toml"

    let fromJ = parseJsonSeed(j)
    check fromJ.id == orig.id
    check fromJ.title == orig.title
    check fromJ.season == orig.season
    check fromJ.sunlight == orig.sunlight
    check fromJ.tags == orig.tags

  test "Seed listing and loading across project root":
    let tmpDir = getTempDir() / ("garden_seed_test_list_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    check listSeeds(tmpDir).len == 0

    discard plantSeed("Seed Alpha", projectRoot = tmpDir, tags = @["a"])
    discard plantSeed("Seed Beta", projectRoot = tmpDir, tags = @["b"])
    discard plantSeed("Seed Gamma", projectRoot = tmpDir, tags = @["c"])

    let seeds = listSeeds(tmpDir)
    check seeds.len == 3
    var ids: seq[string] = @[]
    for s in seeds: ids.add(s.id)
    check "seed-alpha" in ids
    check "seed-beta" in ids
    check "seed-gamma" in ids

    # Test loadSeed via id, via file, and via seed- prefixed ID
    let loaded1 = loadSeed("seed-alpha", tmpDir)
    check loaded1.title == "Seed Alpha"
    let loaded2 = loadSeed(tmpDir / ".garden" / "seeds" / "seed-beta.toml", tmpDir)
    check loaded2.title == "Seed Beta"

  test "Negative controls: empty title, invalid sunlight, and missing seed loading":
    let tmpDir = getTempDir() / ("garden_seed_test_neg_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    expect(ValueError):
      discard plantSeed("", projectRoot = tmpDir)

    expect(ValueError):
      discard plantSeed("Valid Title", projectRoot = tmpDir, sunlight = "ultra-violet")

    expect(ValueError):
      discard plantSeed("Valid Title", projectRoot = tmpDir, sunlight = "darkness")

    expect(IOError):
      discard loadSeed("non-existent-seed-id", tmpDir)

    expect(ValueError):
      discard loadSeed("", tmpDir)

suite "Garden CLI 'garden plant' Integration & Consumer Suite":

  test "CLI garden plant creates seed file and outputs formatted report":
    let tmpDir = getTempDir() / ("garden_cli_plant_text_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let (pOut, pCode) = captureRet(proc (): int =
      doPlant("Roadmap Telemetry", "summer", "high", "telemetry,metrics", "", tmpDir, false, false)
    )
    check pCode == 0
    check pOut.contains("Sowed seed 'Roadmap Telemetry'")
    check pOut.contains("Status:   SOWN")
    check pOut.contains("Season:   summer")
    check pOut.contains("Sunlight: high")
    check pOut.contains("Tags:     telemetry, metrics")

    let expectedFile = tmpDir / ".garden" / "seeds" / "roadmap-telemetry.toml"
    check fileExists(expectedFile)

  test "CLI garden plant --json outputs structured json":
    let tmpDir = getTempDir() / ("garden_cli_plant_json_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    let (jOut, jCode) = captureRet(proc (): int =
      doPlant("Kernel Dispatcher", "winter", "blazing", "kernel,core", "", tmpDir, false, true)
    )
    check jCode == 0

    let j = parseJson(jOut.strip())
    check j["id"].getStr() == "kernel-dispatcher"
    check j["title"].getStr() == "Kernel Dispatcher"
    check j["season"].getStr() == "winter"
    check j["sunlight"].getStr() == "blazing"
    check j["status"].getStr() == "SOWN"
    check j["tags"].len == 2
    check j["tags"][0].getStr() == "kernel"
    check j["tags"][1].getStr() == "core"
    check fileExists(j["path"].getStr())

  test "CLI garden plant --list displays formatted and JSON seed rosters":
    let tmpDir = getTempDir() / ("garden_cli_plant_list_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    # 1. Empty list
    let (eOut, eCode) = captureRet(proc (): int =
      doPlant("", "", "", "", "", tmpDir, true, false)
    )
    check eCode == 0
    check eOut.contains("No seeds sown yet")

    # 2. Plant two seeds
    discard captureRet(proc (): int = doPlant("Seed One", "", "", "", "", tmpDir, false, false))
    discard captureRet(proc (): int = doPlant("Seed Two", "", "", "", "", tmpDir, false, false))

    # 3. Formatted list
    let (lOut, lCode) = captureRet(proc (): int =
      doPlant("", "", "", "", "", tmpDir, true, false)
    )
    check lCode == 0
    check lOut.contains("Garden Sown Seeds (2)")
    check lOut.contains("[UNFRAMED]")
    check lOut.contains("Seed One")
    check lOut.contains("Seed Two")

    # 4. JSON list
    let (jlOut, jlCode) = captureRet(proc (): int =
      doPlant("", "", "", "", "", tmpDir, true, true)
    )
    check jlCode == 0
    let jl = parseJson(jlOut.strip())
    check jl.kind == JArray
    check jl.len == 2

  test "CLI negative controls: missing title, invalid sunlight":
    let tmpDir = getTempDir() / ("garden_cli_plant_err_" & $getCurrentProcessId())
    createDir(tmpDir)
    defer: removeDir(tmpDir)

    # Missing title
    let (mOut, mCode) = captureRet(proc (): int =
      doPlant("", "", "", "", "", tmpDir, false, false)
    )
    check mCode != 0
    check mOut.contains("Usage: garden plant")

    # Invalid sunlight
    let (sOut, sCode) = captureRet(proc (): int =
      doPlant("Invalid Sun", "", "radioactive", "", "", tmpDir, false, false)
    )
    check sCode != 0
    check sOut.contains("Invalid sunlight level 'radioactive'")

  test "Seed framing round-trip, key ordering, legacy defaults, and idempotent frameSeed":
    let tmpDir = getTempDir() / ("garden_seed_framing_" & $getCurrentProcessId())
    createDir(tmpDir / "docs" / "frames")
    defer: removeDir(tmpDir)

    # Legacy seed without framing keys defaults cleanly to UNFRAMED
    let legacyToml = "id = \"legacy-seed\"\ntitle = \"Legacy\"\nseason = \"spring\"\nsunlight = \"medium\"\ntags = []\nstatus = \"SOWN\"\ncreated_at = \"2026-01-01T00:00:00Z\"\nupdated_at = \"2026-01-01T00:00:00Z\"\n"
    let legacy = parseTomlSeed(legacyToml)
    check legacy.framingStatus == "UNFRAMED"
    check legacy.frameAuthority == ""
    check legacy.frameRef == ""
    check legacy.framePacket == ""

    let badUnframed = validateSeedFraming(legacy, tmpDir)
    check badUnframed.valid == false
    check badUnframed.err.contains("UNFRAMED")

    # Plant with embedded multiline frame_packet and AUTONOMOUS_DEFAULT authority
    let embedded = plantSeed(
      "Embedded Frame Seed",
      projectRoot = tmpDir,
      season = "autumn",
      sunlight = "high",
      tags = @["framing", "core"],
      framePacket = "# PROBLEM FRAME PACKET\nLine 2 with \"quotes\"",
      frameAuthority = "AUTONOMOUS_DEFAULT"
    )
    check embedded.framingStatus == "FRAMED"
    check embedded.frameAuthority == "AUTONOMOUS_DEFAULT"
    check embedded.frameRef == ""
    check embedded.framePacket == "# PROBLEM FRAME PACKET\nLine 2 with \"quotes\""

    let rawToml = readFile(embedded.filePath)
    check rawToml.find("status =") < rawToml.find("framing_status =")
    check rawToml.find("created_at =") < rawToml.find("framing_status =")
    check rawToml.find("updated_at =") < rawToml.find("framing_status =")

    let reloaded = loadSeed(embedded.id, tmpDir)
    check reloaded.framingStatus == "FRAMED"
    check reloaded.frameAuthority == "AUTONOMOUS_DEFAULT"
    check reloaded.framePacket == "# PROBLEM FRAME PACKET\nLine 2 with \"quotes\""
    let vj = reloaded.toJson()
    check vj["framing_status"].getStr() == "FRAMED"
    check vj["frame_authority"].getStr() == "AUTONOMOUS_DEFAULT"
    check vj["frame_ref"].getStr() == ""
    check vj["frame_packet"].getStr() == "# PROBLEM FRAME PACKET\nLine 2 with \"quotes\""

    # Idempotent post-sow frameSeed via frame_ref preserves id/title/season/sunlight/tags/status/createdAt
    var unframed = plantSeed("Ref Seed", projectRoot = tmpDir, season = "winter", sunlight = "blazing", tags = @["sec"])
    unframed.status = "SPROUTED"
    discard saveSeed(unframed, tmpDir)
    let origCreated = unframed.createdAt

    let relRef = "docs/frames/ref-seed.md"
    writeFile(tmpDir / relRef, "# PROBLEM FRAME PACKET\n- Target: ref-seed\n")
    let (fOut, fCode) = captureRet(proc (): int =
      doFrame(unframed.id, frameRef = relRef, frameAuthority = "INTERACTIVE", projectDir = tmpDir, jsonOutput = true)
    )
    check fCode == 0
    let fj = parseJson(fOut.strip())
    check fj["id"].getStr() == "ref-seed"
    check fj["title"].getStr() == "Ref Seed"
    check fj["season"].getStr() == "winter"
    check fj["sunlight"].getStr() == "blazing"
    check fj["status"].getStr() == "SPROUTED"
    check fj["created_at"].getStr() == origCreated
    check fj["framing_status"].getStr() == "FRAMED"
    check fj["frame_authority"].getStr() == "INTERACTIVE"
    check fj["frame_ref"].getStr() == relRef
    check fj["tags"].len == 1 and fj["tags"][0].getStr() == "sec"

    let resolved = validateSeedFraming(loadSeed("ref-seed", tmpDir), tmpDir)
    check resolved.valid == true
    check resolved.resolvedPacket == "# PROBLEM FRAME PACKET\n- Target: ref-seed\n"

    # Negative controls: missing, empty, absolute, traversal, symlink escape, sibling prefix-confusion, bogus authority, empty frameSeed
    writeFile(tmpDir / "docs" / "frames" / "empty.md", "   \n\t  ")
    let outsideDir = getTempDir() / ("garden_seed_outside_" & $getCurrentProcessId())
    let evilSiblingDir = tmpDir & "-evil"
    createDir(outsideDir)
    createDir(evilSiblingDir)
    defer:
      removeDir(outsideDir)
      removeDir(evilSiblingDir)
    let outsideFile = outsideDir / "secret.md"
    let evilSiblingFile = evilSiblingDir / "secret.md"
    writeFile(outsideFile, "# outside")
    writeFile(evilSiblingFile, "# evil sibling")
    when not defined(windows):
      createSymlink(outsideFile, tmpDir / "docs" / "frames" / "symlink-outside.md")
      createSymlink(evilSiblingFile, tmpDir / "docs" / "frames" / "symlink-evil-sibling.md")
    expect(ValueError):
      discard frameSeed("ref-seed", frameRef = "docs/frames/missing.md", projectRoot = tmpDir)
    expect(ValueError):
      discard frameSeed("ref-seed", frameRef = "docs/frames/empty.md", projectRoot = tmpDir)
    expect(ValueError):
      discard frameSeed("ref-seed", frameRef = "/etc/passwd", projectRoot = tmpDir)
    expect(ValueError):
      discard frameSeed("ref-seed", frameRef = "../escape.md", projectRoot = tmpDir)
    when not defined(windows):
      expect(ValueError):
        discard frameSeed("ref-seed", frameRef = "docs/frames/symlink-outside.md", projectRoot = tmpDir)
      expect(ValueError):
        discard frameSeed("ref-seed", frameRef = "docs/frames/symlink-evil-sibling.md", projectRoot = tmpDir)
    expect(ValueError):
      discard frameSeed("ref-seed", framePacket = "ok", frameAuthority = "BOGUS", projectRoot = tmpDir)
    expect(ValueError):
      discard frameSeed("ref-seed", projectRoot = tmpDir)

    # Bypass mode clears ref/packet and marks BYPASSED/BYPASS
    let bypassed = frameSeed("ref-seed", bypassFrame = true, projectRoot = tmpDir)
    check bypassed.framingStatus == "BYPASSED"
    check bypassed.frameAuthority == "BYPASS"
    check bypassed.frameRef == ""
    check bypassed.framePacket == ""
    check validateSeedFraming(bypassed, tmpDir).valid == true

    # Plant --list shows framing badges
    let (listOut, listCode) = captureRet(proc (): int =
      doPlant("", "", "", "", "", tmpDir, true, false)
    )
    check listCode == 0
    check listOut.contains("[FRAMED]")
    check listOut.contains("[BYPASSED]")
