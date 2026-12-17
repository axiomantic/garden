# tests/test_trellis.nim
# Comprehensive verification of Polyglot Contract-First Trellis Discovery, Scaffolding,
# Default Ceremony Integration, Negative Controls (--no-trellis), and Vine Gate Checks.

import std/[unittest, os, osproc, strutils, json, tables, times, net, streams]
import ../src/[trellis, garden, germinate, seed, roadmap]
import test_helpers

proc cleanEnvPrefixCmd(): string =
  when defined(windows):
    ""
  else:
    "env -u RHIZO_AGENT_NAME -u VINE_AGENT_NAME -u RHIZO_AGENT_ID -u RHIZO_SESSION_ID -u ANTIGRAVITY_CONVERSATION_ID "

proc gitCmd(repo: string, args: string): string =
  let (outp, code) = execCmdEx("git -C " & quoteShell(repo) & " " & args)
  if code != 0:
    raise newException(AssertionDefect, "git failed (" & $code & ") in " & repo & ": git " & args & "\n" & outp)
  return outp.strip()

proc commitTestFile(dir, relPath, content: string, msg: string) =
  let full = dir / relPath
  createDir(full.parentDir())
  writeFile(full, content)
  discard gitCmd(dir, "add " & quoteShell(relPath))
  discard gitCmd(dir, "commit -m " & quoteShell(msg))

proc cleanupRedisPrefix(prefix: string) =
  try:
    let sock = newSocket()
    defer: sock.close()
    sock.connect("127.0.0.1", Port(6379), timeout = 1500)
    proc sendResp(args: seq[string]) =
      var cmd = "*" & $args.len & "\r\n"
      for a in args:
        cmd &= "$" & $a.len & "\r\n" & a & "\r\n"
      sock.send(cmd)
    proc readRespLine(): string =
      result = sock.recvLine(timeout = 1500)
      if result.endsWith("\r"): result = result[0 .. ^2]
    sendResp(@["KEYS", prefix & "*"])
    let header = readRespLine()
    if header.startsWith("*"):
      let count = parseInt(header[1 .. ^1])
      var keys: seq[string] = @[]
      for _ in 0 ..< count:
        let lenLine = readRespLine()
        if lenLine.startsWith("$"):
          let slen = parseInt(lenLine[1 .. ^1])
          if slen >= 0:
            var val = ""
            if slen > 0:
              val = sock.recv(slen, timeout = 1500)
            discard readRespLine()
            keys.add(val)
      if keys.len > 0:
        var delArgs = @["DEL"]
        delArgs.add(keys)
        sendResp(delArgs)
        discard readRespLine()
  except CatchableError:
    discard

proc makeTempRepoDir(tag: string): string =
  result = getTempDir() / ("garden_trellis_test_" & tag & "_" & $getCurrentProcessId() & "_" & $epochTime().int)
  if dirExists(result):
    removeDir(result)
  createDir(result)

suite "Trellis Polyglot Layer 2 Discovery Suite":
  test "Python pyproject.toml (uv + fastapi + pydantic + mypy + pytest)":
    let d = makeTempRepoDir("py_uv")
    defer: removeDir(d)
    writeFile(d / "pyproject.toml", """
[project]
name = "billing-api"
version = "0.1.0"
dependencies = [
  "fastapi>=0.111.0",
  "pydantic>=2.7.0",
]

[dependency-groups]
dev = [
  "mypy>=1.10.0",
  "pytest>=8.2.0",
]

[tool.uv]
package = true
""")
    writeFile(d / "uv.lock", "version = 1\n")

    let caps = discoverContractCapabilities(d)
    check caps.language == "python"
    check caps.framework == "fastapi"
    check caps.typeChecker == "mypy"
    check caps.runtimeContractLib == "pydantic"
    check caps.testRunner == "pytest"
    check caps.buildCommand == "uv run mypy ."
    check caps.testCommand == "uv run pytest"
    check caps.contractPrimitive == "mypy + pydantic + UNIMPLEMENTED_CONTRACT"
    check caps.contractPrimitives == @["UNIMPLEMENTED_CONTRACT"]
    check caps.sealedPaths == @["src/**/contracts*.py", "src/**/protocols*.py", "tests/contract_*.py", "tests/test_contract_*.py"]
    check caps.discoverySource == "manifest"

  test "Python stdlib fallback (requirements.txt only -> typing.Protocol + compileall + unittest)":
    let d = makeTempRepoDir("py_stdlib")
    defer: removeDir(d)
    writeFile(d / "requirements.txt", "requests==2.32.0\n")

    let caps = discoverContractCapabilities(d)
    check caps.language == "python"
    check caps.framework == ""
    check caps.typeChecker == "python3 -m compileall -q ."
    check caps.runtimeContractLib == "typing.Protocol + inspect.signature"
    check caps.testRunner == "python3 -m unittest discover"
    check caps.buildCommand == "python3 -m compileall -q ."
    check caps.testCommand == "python3 -m unittest discover"
    check caps.contractPrimitive == "python3 -m compileall -q . + typing.Protocol + inspect.signature + UNIMPLEMENTED_CONTRACT"
    check caps.contractPrimitives == @["UNIMPLEMENTED_CONTRACT"]
    check caps.discoverySource == "manifest"
    check ("python3" in caps.availableTools) == (findExe("python3").len > 0)

  test "TypeScript package.json (typescript + zod + vitest + express + tsconfig.json) vs JS negative control":
    let tsDir = makeTempRepoDir("ts_zod")
    defer: removeDir(tsDir)
    writeFile(tsDir / "tsconfig.json", "{\"compilerOptions\": {\"strict\": true}}\n")
    writeFile(tsDir / "package.json", """{
  "name": "web-service",
  "dependencies": {
    "express": "^4.19.0",
    "zod": "^3.23.0"
  },
  "devDependencies": {
    "typescript": "^5.5.0",
    "vitest": "^2.0.0"
  }
}
""")
    let tsCaps = discoverContractCapabilities(tsDir)
    check tsCaps.language == "typescript"
    check tsCaps.framework == "express"
    check tsCaps.typeChecker == "tsc --noEmit"
    check tsCaps.runtimeContractLib == "zod"
    check tsCaps.testRunner == "vitest"
    check tsCaps.buildCommand == "npx tsc --noEmit"
    check tsCaps.testCommand == "npx vitest run"
    check tsCaps.contractPrimitive == "tsc --noEmit + zod + UNIMPLEMENTED_CONTRACT"
    check tsCaps.sealedPaths == @["src/**/*.contract.ts", "src/contracts/**", "tests/*.contract.test.ts", "tests/contracts/**"]
    check tsCaps.discoverySource == "manifest"

    # Negative control: plain JavaScript without TypeScript
    let jsDir = makeTempRepoDir("js_plain")
    defer: removeDir(jsDir)
    writeFile(jsDir / "package.json", """{
  "name": "plain-js",
  "scripts": {
    "test": "node --test"
  }
}
""")
    let jsCaps = discoverContractCapabilities(jsDir)
    check jsCaps.language == "javascript"
    check jsCaps.typeChecker == "node --check"
    check jsCaps.runtimeContractLib == "JSDoc + runtime guard"
    check jsCaps.testRunner == "node --test"
    check jsCaps.buildCommand == PlainJsBuildCmd
    check PlainJsBuildCmd[^1] == '"'
    check not PlainJsBuildCmd.contains("`")
    check not PlainJsBuildCmd.contains("$")
    check not PlainJsBuildCmd.contains("</dev/null")
    check jsCaps.testCommand == "node --test"

    # Empirically verify PlainJsBuildCmd: (a) open stdin pipe never hangs,
    # (b) valid JS + broken syntax inside node_modules passes exit 0,
    # (c) broken JS inside src/ exits non-zero cleanly.
    if findExe("node").len > 0:
      createDir(jsDir / "src")
      createDir(jsDir / "node_modules" / "ignored_pkg")
      writeFile(jsDir / "src" / "app.js", "export const ok = (x) => x + 1;\n")
      writeFile(jsDir / "node_modules" / "ignored_pkg" / "bad.js", "const broken = (;\n")

      let pOk = startProcess(jsCaps.buildCommand, workingDir = jsDir, options = {poEvalCommand, poStdErrToStdOut})
      # Deliberately leave inputStream open to test open-stdin non-blocking behavior
      let cOk = pOk.waitForExit(timeout = 5000)
      let outOk = pOk.outputStream.readAll()
      pOk.close()
      check cOk == 0
      check outOk == ""

      writeFile(jsDir / "src" / "broken.js", "function badSyntax( { return 1; }\n")
      let pBad = startProcess(jsCaps.buildCommand, workingDir = jsDir, options = {poEvalCommand, poStdErrToStdOut})
      let cBad = pBad.waitForExit(timeout = 5000)
      let outBad = pBad.outputStream.readAll()
      pBad.close()
      check cBad != 0
      check outBad.contains("SyntaxError")

  test "Nim (*.nimble + config.nims) takes precedence over npm wrapper package.json":
    let d = makeTempRepoDir("nim_wrap")
    defer: removeDir(d)
    writeFile(d / "demo.nimble", "version = \"0.1.0\"\nrequires \"nim >= 2.0.0\", \"prologue >= 0.6.0\"\n")
    writeFile(d / "config.nims", "switch(\"path\", \"src\")\n")
    writeFile(d / "package.json", "{\"name\": \"npm-wrapper\", \"version\": \"0.1.0\"}\n")

    let caps = discoverContractCapabilities(d)
    check caps.language == "nim"
    check caps.framework == "prologue"
    check caps.typeChecker == "nim check"
    check caps.runtimeContractLib == "typeof(proc) + UnimplementedContractError"
    check caps.testRunner == "nimble test"
    check caps.buildCommand == "nimble check"
    check caps.testCommand == "nimble test"
    check caps.contractPrimitive == "nim check + typeof(proc) + UNIMPLEMENTED_CONTRACT"
    check caps.sealedPaths == @["src/*_contract*.nim", "src/contracts/**", "tests/contract_*.nim", "tests/contracts/**"]
    check caps.discoverySource == "manifest"

  test "Rust Cargo.toml (axum + cargo check --tests + trait + serde)":
    let d = makeTempRepoDir("rust_axum")
    defer: removeDir(d)
    writeFile(d / "Cargo.toml", """
[package]
name = "order-engine"
version = "0.1.0"
edition = "2021"

[dependencies]
axum = "0.7"
serde = "1.0"
""")

    let caps = discoverContractCapabilities(d)
    check caps.language == "rust"
    check caps.framework == "axum"
    check caps.typeChecker == "cargo check --tests"
    check caps.runtimeContractLib == "trait + serde"
    check caps.testRunner == "cargo test"
    check caps.buildCommand == "cargo check --tests"
    check caps.testCommand == "cargo test"
    check caps.contractPrimitive == "Rust trait + cargo check --tests + UNIMPLEMENTED_CONTRACT"
    check caps.sealedPaths == @["src/contracts.rs", "src/contracts/**", "tests/contract_*.rs"]
    check caps.discoverySource == "manifest"

  test "Go go.mod (gin + go test -run=^$ ./... + Go interface)":
    let d = makeTempRepoDir("go_gin")
    defer: removeDir(d)
    writeFile(d / "go.mod", """
module example.com/gateway

go 1.22

require (
	github.com/gin-gonic/gin v1.10.0
)
""")

    let caps = discoverContractCapabilities(d)
    check caps.language == "go"
    check caps.framework == "gin"
    check caps.typeChecker == "go test -run=^$ ./..."
    check caps.runtimeContractLib == "Go interface"
    check caps.testRunner == "go test ./..."
    check caps.buildCommand == "go test -run=^$ ./..."
    check caps.testCommand == "go test ./..."
    check caps.contractPrimitive == "Go interface + go test -run=^$ ./... + UNIMPLEMENTED_CONTRACT"
    check caps.sealedPaths == @["*_contract.go", "contracts/**", "*_contract_test.go"]
    check caps.discoverySource == "manifest"

  test "Monorepo package.json workspaces and Cargo.toml [workspace].members resolve member capabilities":
    # 1. Single-member package.json workspaces monorepo (root package.json + packages/api TS+Zod+Express+Vitest)
    let jsMono = makeTempRepoDir("mono_js_single")
    defer: removeDir(jsMono)
    writeFile(jsMono / "package.json", """{
  "name": "mono",
  "private": true,
  "workspaces": ["packages/*"]
}
""")
    createDir(jsMono / "packages" / "api")
    writeFile(jsMono / "packages" / "api" / "tsconfig.json", "{}\n")
    writeFile(jsMono / "packages" / "api" / "package.json", """{
  "name": "@mono/api",
  "dependencies": {"express": "^4.19.0", "zod": "^3.23.0"},
  "devDependencies": {"typescript": "^5.5.0", "vitest": "^2.0.0"}
}
""")
    let jsMonoCaps = discoverContractCapabilities(jsMono)
    check jsMonoCaps.language == "typescript"
    check jsMonoCaps.framework == "express"
    check jsMonoCaps.typeChecker == "tsc --noEmit"
    check jsMonoCaps.runtimeContractLib == "zod"
    check jsMonoCaps.testRunner == "vitest"
    check jsMonoCaps.buildCommand == "(cd packages/api && npx tsc --noEmit)"
    check jsMonoCaps.testCommand == "(cd packages/api && npx vitest run)"
    check jsMonoCaps.contractPrimitive == "tsc --noEmit + zod + UNIMPLEMENTED_CONTRACT"
    check jsMonoCaps.sealedPaths == @[
      "packages/api/src/**/*.contract.ts",
      "packages/api/src/contracts/**",
      "packages/api/tests/*.contract.test.ts",
      "packages/api/tests/contracts/**"
    ]
    check jsMonoCaps.discoverySource == "manifest"

    # 2. Multi-member package.json workspaces aggregates sealed paths & commands deterministically
    createDir(jsMono / "packages" / "web")
    writeFile(jsMono / "packages" / "web" / "tsconfig.json", "{}\n")
    writeFile(jsMono / "packages" / "web" / "package.json", """{
  "name": "@mono/web",
  "dependencies": {"react": "^18.3.0"},
  "devDependencies": {"typescript": "^5.5.0", "vitest": "^2.0.0"}
}
""")
    let jsMultiCaps = discoverContractCapabilities(jsMono)
    check jsMultiCaps.language == "typescript"
    check jsMultiCaps.runtimeContractLib == "zod"
    check jsMultiCaps.buildCommand == "(cd packages/api && npx tsc --noEmit) && (cd packages/web && npx tsc --noEmit)"
    check jsMultiCaps.testCommand == "(cd packages/api && npx vitest run) && (cd packages/web && npx vitest run)"
    check jsMultiCaps.sealedPaths == @[
      "packages/api/src/**/*.contract.ts",
      "packages/api/src/contracts/**",
      "packages/api/tests/*.contract.test.ts",
      "packages/api/tests/contracts/**",
      "packages/web/src/**/*.contract.ts",
      "packages/web/src/contracts/**",
      "packages/web/tests/*.contract.test.ts",
      "packages/web/tests/contracts/**"
    ]

    # 3. Cargo.toml [workspace].members monorepo aggregates member framework & crate sealed paths
    let rustMono = makeTempRepoDir("mono_rust")
    defer: removeDir(rustMono)
    writeFile(rustMono / "Cargo.toml", """
[workspace]
resolver = "2"
members = ["crates/*"]
""")
    createDir(rustMono / "crates" / "core")
    writeFile(rustMono / "crates" / "core" / "Cargo.toml", """
[package]
name = "core"
version = "0.1.0"
edition = "2021"

[dependencies]
serde = "1.0"
""")
    createDir(rustMono / "crates" / "server")
    writeFile(rustMono / "crates" / "server" / "Cargo.toml", """
[package]
name = "server"
version = "0.1.0"
edition = "2021"

[dependencies]
axum = "0.7"
""")
    let rustMonoCaps = discoverContractCapabilities(rustMono)
    check rustMonoCaps.language == "rust"
    check rustMonoCaps.framework == "axum"
    check rustMonoCaps.typeChecker == "cargo check --tests"
    check rustMonoCaps.runtimeContractLib == "trait + serde"
    check rustMonoCaps.testRunner == "cargo test"
    check rustMonoCaps.buildCommand == "cargo check --tests"
    check rustMonoCaps.testCommand == "cargo test"
    check rustMonoCaps.sealedPaths == @[
      "crates/core/src/contracts.rs",
      "crates/core/src/contracts/**",
      "crates/core/tests/contract_*.rs",
      "crates/server/src/contracts.rs",
      "crates/server/src/contracts/**",
      "crates/server/tests/contract_*.rs"
    ]
    check rustMonoCaps.discoverySource == "manifest"

suite "Trellis Precedence, CI Layer 3, Layer 4 & Scaffolding Suite":
  test "Layer 3 GitHub Actions workflow refines fallback Python buildCommand and Layer 4 validates PATH deterministically":
    let d = makeTempRepoDir("layer3_ci")
    defer: removeDir(d)
    writeFile(d / "requirements.txt", "requests==2.32.0\n")
    createDir(d / ".github" / "workflows")
    writeFile(d / ".github" / "workflows" / "ci.yml", """
name: CI
on: [push]
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - run: mypy src/ && pytest -q
""")
    let restrictedBin = makeTempRepoDir("restricted_bin")
    defer: removeDir(restrictedBin)
    when defined(windows):
      writeFile(restrictedBin / "mypy.cmd", "@echo off\r\nexit /b 0\r\n")
    else:
      let fakeMypy = restrictedBin / "mypy"
      writeFile(fakeMypy, "#!/bin/sh\nexit 0\n")
      when defined(posix):
        setFilePermissions(fakeMypy, {fpUserExec, fpUserRead, fpUserWrite})

    let origPath = getEnv("PATH", "")
    try:
      # Subcase A: restricted PATH contains ONLY mypy (python3/vine/rhizo missing)
      putEnv("PATH", restrictedBin)
      let capsWithMypy = discoverContractCapabilities(d)
      check capsWithMypy.language == "python"
      check capsWithMypy.typeChecker == "mypy"
      check capsWithMypy.buildCommand == "mypy src/"
      check capsWithMypy.testCommand == "python3 -m unittest discover"
      check capsWithMypy.contractPrimitive == "mypy + typing.Protocol + inspect.signature + UNIMPLEMENTED_CONTRACT"
      check capsWithMypy.availableTools == @["mypy"]
      check capsWithMypy.warnings == @[
        "Expected toolchain executable 'python3' not found on PATH (referenced by Trellis discovery); install it or override [contracts].build_command / [verification].test_command in vine.toml.",
        "Expected coordination tool 'vine' not found on PATH; install @axiomantic/vine.",
        "Expected coordination tool 'rhizo' not found on PATH; install @axiomantic/rhizo."
      ]

      # Subcase B: empty restricted PATH -> ALL executables missing AND garden trellis check returns BLOCKER: MISSING_DEPENDENCY
      let emptyBin = makeTempRepoDir("empty_bin")
      defer: removeDir(emptyBin)
      putEnv("PATH", emptyBin)
      let capsEmpty = discoverContractCapabilities(d)
      check capsEmpty.availableTools == newSeq[string]()
      check capsEmpty.warnings == @[
        "Expected toolchain executable 'mypy' not found on PATH (referenced by Trellis discovery); install it or override [contracts].build_command / [verification].test_command in vine.toml.",
        "Expected toolchain executable 'python3' not found on PATH (referenced by Trellis discovery); install it or override [contracts].build_command / [verification].test_command in vine.toml.",
        "Expected coordination tool 'vine' not found on PATH; install @axiomantic/vine.",
        "Expected coordination tool 'rhizo' not found on PATH; install @axiomantic/rhizo."
      ]

      let (chkOut, chkCode) = runGardenInProcess(@["trellis", "check", "--dir", d, "--json"])
      check chkCode == 1
      let jChk = parseJson(chkOut)
      check jChk["status"].getStr() == "error"
      check jChk["clean"].getBool() == false
      check jChk["exit_code"].getInt() == 1
      check jChk["error"].getStr() == "BLOCKER: MISSING_DEPENDENCY: 'vine' executable not found on PATH."
    finally:
      putEnv("PATH", origPath)

  test "Layer 1 vine.toml overrides Layer 2 & Layer 3 including multiline sealed_paths and [ownership]":
    let d = makeTempRepoDir("layer1_override")
    defer: removeDir(d)
    writeFile(d / "requirements.txt", "pytest==8.2.0\n")
    writeFile(d / "vine.toml", """
primary_branch = "main"

[verification]
test_command = "pytest -q --tb=short"

[contracts]
build_command = "pyright --warnings"
contract_primitive = "custom pyright + protocols + CUSTOM_STUB"
contract_primitives = ["UNIMPLEMENTED_CONTRACT", "CUSTOM_STUB"]
sealed_paths = [
  "src/core/contracts.py",
  "tests/contracts/**",
]

[ownership]
shared_paths = ["src/shared/**", "CHANGELOG.md"]
task_api = ["src/api/**", "tests/test_api.py"]
task_db = ["src/db/**"]
""")
    let caps = discoverContractCapabilities(d)
    check caps.discoverySource == "vine.toml"
    check caps.language == "python"
    check caps.testCommand == "pytest -q --tb=short"
    check caps.buildCommand == "pyright --warnings"
    check caps.contractPrimitive == "custom pyright + protocols + CUSTOM_STUB"
    check caps.contractPrimitives == @["UNIMPLEMENTED_CONTRACT", "CUSTOM_STUB"]
    check caps.sealedPaths == @["src/core/contracts.py", "tests/contracts/**"]
    check caps.sharedPaths == @["src/shared/**", "CHANGELOG.md"]
    check caps.toJson()["shared_paths"] == %(@["src/shared/**", "CHANGELOG.md"])
    var expectedOwn = initTable[string, seq[string]]()
    expectedOwn["task_api"] = @["src/api/**", "tests/test_api.py"]
    expectedOwn["task_db"] = @["src/db/**"]
    check caps.ownership == expectedOwn

  test "garden trellis init creates vine.toml and updates existing vine.toml in-place preserving custom blocks":
    let d = makeTempRepoDir("trellis_init")
    defer: removeDir(d)
    writeFile(d / "go.mod", "module example.com/svc\n\ngo 1.22\n")

    # 1. Fresh creation via CLI JSON
    let (outCreate, codeCreate) = runGardenInProcess(@["trellis", "init", "--dir", d, "--json"])
    check codeCreate == 0
    check fileExists(d / "vine.toml")
    let jCreate = parseJson(outCreate)
    check jCreate["status"].getStr() == "ok"
    check jCreate["ok"].getBool() == true
    check jCreate["capabilities"]["language"].getStr() == "go"
    check jCreate["capabilities"]["build_command"].getStr() == "go test -run=^$ ./..."

    let postCreate = discoverContractCapabilities(d)
    check postCreate.discoverySource == "vine.toml"
    check postCreate.testCommand == "go test ./..."
    check postCreate.buildCommand == "go test -run=^$ ./..."
    check postCreate.sealedPaths == @["*_contract.go", "contracts/**", "*_contract_test.go"]

    # 2. Pre-existing vine.toml in-place merge preserves [project], [strand], [ownership] and comments
    let dMerge = makeTempRepoDir("trellis_merge")
    defer: removeDir(dMerge)
    writeFile(dMerge / "Cargo.toml", "[package]\nname = \"merged\"\nversion = \"0.1.0\"\n")
    writeFile(dMerge / "vine.toml", """# Custom header comment
[project]
name = "keep-this-project"

[strand]
default_base = "develop"

[ownership]
task_one = ["src/one.rs"]
""")
    let (outMerge, codeMerge) = runGardenInProcess(@["trellis", "init", "--dir", dMerge, "--json"])
    check codeMerge == 0
    let jMerge = parseJson(outMerge)
    check jMerge["ok"].getBool() == true
    let mergedBody = readFile(dMerge / "vine.toml")
    check mergedBody == """# Custom header comment
[project]
name = "keep-this-project"

[strand]
default_base = "develop"

[ownership]
task_one = ["src/one.rs"]

[verification]
test_command = "cargo test"

[contracts]
build_command = "cargo check --tests"
contract_primitive = "Rust trait + cargo check --tests + UNIMPLEMENTED_CONTRACT"
contract_primitives = ["UNIMPLEMENTED_CONTRACT"]
sealed_paths = [
  "src/contracts.rs",
  "src/contracts/**",
  "tests/contract_*.rs",
]
"""

    # 3. Partial [contracts] merge preserves custom build_command & multiline sealed_paths while adding missing fields
    let dPartial = makeTempRepoDir("trellis_partial")
    defer: removeDir(dPartial)
    writeFile(dPartial / "Cargo.toml", "[package]\nname = \"partial\"\nversion = \"0.1.0\"\n")
    writeFile(dPartial / "vine.toml", """[project]
name = "partial-proj"

[contracts]
build_command = "cargo clippy --tests"
sealed_paths = [
  "crates/custom_seal.rs",
]

[ownership]
task_a = ["src/a.rs"]
""")
    let (outPartial, codePartial) = runGardenInProcess(@["trellis", "init", "--dir", dPartial, "--json"])
    check codePartial == 0
    check parseJson(outPartial)["ok"].getBool() == true
    check readFile(dPartial / "vine.toml") == """[project]
name = "partial-proj"

[contracts]
build_command = "cargo clippy --tests"
sealed_paths = [
  "crates/custom_seal.rs",
]
contract_primitive = "Rust trait + cargo check --tests + UNIMPLEMENTED_CONTRACT"
contract_primitives = ["UNIMPLEMENTED_CONTRACT"]

[ownership]
task_a = ["src/a.rs"]

[verification]
test_command = "cargo test"
"""

    # 4. --force overwrite resets vine.toml cleanly with discovered defaults
    let (outForce, codeForce) = runGardenInProcess(@["trellis", "init", "--dir", dPartial, "--force", "--json"])
    check codeForce == 0
    check parseJson(outForce)["ok"].getBool() == true
    check readFile(dPartial / "vine.toml") == """# vine.toml — Vine Three-Key Gate & Trellis Contract Configuration

primary_branch = "main"

[verification]
test_command = "cargo test"

[contracts]
build_command = "cargo check --tests"
contract_primitive = "Rust trait + cargo check --tests + UNIMPLEMENTED_CONTRACT"
contract_primitives = ["UNIMPLEMENTED_CONTRACT"]
sealed_paths = [
  "src/contracts.rs",
  "src/contracts/**",
  "tests/contract_*.rs",
]

[ownership]
task_a = [
  "src/a.rs",
]
"""

  test "garden trellis CLI help & strict unknown option exit 2 negative controls":
    let (hOut, hCode) = runGardenInProcess(@["trellis", "--help"])
    check hCode == 0
    check hOut.contains("garden trellis <discover|init|check|status>")
    let (ghOut, ghCode) = runGardenInProcess(@["help", "trellis"])
    check ghCode == 0
    check ghOut.contains("garden trellis <discover|init|check|status>")

    let (_, badTop) = runGardenInProcess(@["trellis", "--bogus"])
    check badTop == 2
    let (_, badDisc) = runGardenInProcess(@["trellis", "discover", "--bogus"])
    check badDisc == 2
    let (_, badChk) = runGardenInProcess(@["trellis", "check", "--bogus"])
    check badChk == 2
    let (_, badAct) = runGardenInProcess(@["trellis", "nonexistent-sub"])
    check badAct == 1

suite "Contract-First Trellis Default Mode & --no-trellis Negative Controls":
  test "garden init defaults to contract_first = true + vine.toml; --no-trellis disables both":
    let dDefault = makeTempRepoDir("init_default")
    defer: removeDir(dDefault)
    writeFile(dDefault / "requirements.txt", "pytest==8.2.0\n")

    let (initOut, initCode) = runGardenInProcess(@["init", dDefault])
    check initCode == 0
    check initOut.contains("Trellis Discovery (python)")
    check fileExists(dDefault / "garden.toml")
    check fileExists(dDefault / "vine.toml")
    check readFile(dDefault / "garden.toml").contains("contract_first = true")
    check loadSwarmConfig(dDefault).contractFirst == true
    let vineCaps = discoverContractCapabilities(dDefault)
    check vineCaps.discoverySource == "vine.toml"
    check vineCaps.testCommand == "pytest"

    # Negative control: --no-trellis
    let dOptOut = makeTempRepoDir("init_opt_out")
    defer: removeDir(dOptOut)
    writeFile(dOptOut / "requirements.txt", "pytest==8.2.0\n")

    let (noOut, noCode) = runGardenInProcess(@["init", dOptOut, "--no-trellis"])
    check noCode == 0
    check noOut.contains("Contract-First Trellis disabled (--no-trellis)")
    check fileExists(dOptOut / "garden.toml")
    check not fileExists(dOptOut / "vine.toml")
    check readFile(dOptOut / "garden.toml").contains("contract_first = false")
    check loadSwarmConfig(dOptOut).contractFirst == false

  test "garden germinate prompt/dispatch/inline include Trellis by default and omit with --no-trellis":
    let d = makeTempRepoDir("germ_trellis")
    defer: removeDir(d)
    writeFile(d / "sample.nimble", "version = \"0.1.0\"\nrequires \"nim >= 2.0.0\"\n")
    writeFile(d / "garden.toml", "[project]\nname = \"trellis-nim\"\n\n[swarm]\nexecution_mode = \"prompts\"\n")
    discard captureRet(proc (): int = doPlant("Add typed token router", "", "", "", "", d, false, false))
    let sid = "add-typed-token-router"

    # Prompt default ON vs --no-trellis
    let (pDefault, pCode) = runGardenInProcess(@["germinate", "prompt", sid, "--inline", "--project-dir", d])
    check pCode == 0
    check pDefault.contains("Contract-First Trellis Protocol (Default — Active)")
    check pDefault.contains("nim check + typeof(proc) + UNIMPLEMENTED_CONTRACT")
    check pDefault.contains("epic/" & sid)
    check pDefault.contains("vine submit --skeleton --seal")

    let (pNoTrellis, pNoCode) = runGardenInProcess(@["germinate", "prompt", sid, "--inline", "--no-trellis", "--project-dir", d])
    check pNoCode == 0
    check not pNoTrellis.contains("Contract-First Trellis Protocol")

    # Dispatch JSON default ON vs --no-trellis
    let (dDefOut, dDefCode) = runGardenInProcess(@["germinate", "dispatch", sid, "--json", "--project-dir", d])
    check dDefCode == 0
    let jDisp = parseJson(dDefOut)
    check jDisp["contract_first"].getBool() == true
    check jDisp["trellis"]["language"].getStr() == "nim"
    check jDisp["trellis"]["build_command"].getStr() == "nimble check"

    let (dNoOut, dNoCode) = runGardenInProcess(@["germinate", "dispatch", sid, "--no-trellis", "--json", "--project-dir", d])
    check dNoCode == 0
    let jDispNo = parseJson(dNoOut)
    check jDispNo["contract_first"].getBool() == false
    check not jDispNo.hasKey("trellis")

    # Inline JSON default ON (stages len remains 3, trellis.stages carries 1.5 & 3.5) vs --no-trellis
    let (iDefOut, iDefCode) = runGardenInProcess(@["germinate", "inline", sid, "--json", "--project-dir", d])
    check iDefCode == 0
    let jInl = parseJson(iDefOut)
    check jInl["stages"].len == 3
    check jInl["contract_first"].getBool() == true
    check jInl["trellis"]["stages"].len == 2
    check jInl["trellis"]["stages"][0]["stage"].getStr() == "1.5"
    check jInl["trellis"]["stages"][1]["stage"].getStr() == "3.5"

    let (iNoOut, iNoCode) = runGardenInProcess(@["germinate", "inline", sid, "--no-trellis", "--json", "--project-dir", d])
    check iNoCode == 0
    let jInlNo = parseJson(iNoOut)
    check jInlNo["contract_first"].getBool() == false
    check not jInlNo.hasKey("trellis")

    # Config-based opt-out: [swarm].contract_first = false in garden.toml honored across ALL germinate subcommands & status
    writeFile(d / "garden.toml", "[project]\nname = \"trellis-nim\"\n\n[swarm]\nexecution_mode = \"prompts\"\ncontract_first = false\n")
    for sub in ["dispatch", "prompt", "inline", "status"]:
      let (gOut, gCode) = runGardenInProcess(@["germinate", sub, sid, "--json", "--project-dir", d])
      check gCode == 0
      let jSub = parseJson(gOut)
      check jSub["contract_first"].getBool() == false
      check not jSub.hasKey("trellis")

    let origCwd = getCurrentDir()
    try:
      setCurrentDir(d)
      let (stOffOut, stOffCode) = runGardenInProcess(@["status", "--json"])
      check stOffCode == 0
      let jStOff = parseJson(stOffOut)
      check jStOff["contract_first"].getBool() == false
    finally:
      setCurrentDir(origCwd)

  test "garden prompts --subagent --json injects Trellis by default and respects --no-trellis & contract_first=false":
    let d = makeTempRepoDir("prompts_ts")
    defer: removeDir(d)
    writeFile(d / "tsconfig.json", "{}\n")
    writeFile(d / "package.json", """{
  "name": "ts-trellis-proj",
  "dependencies": {"zod": "^3.23.0"},
  "devDependencies": {"typescript": "^5.5.0", "vitest": "^2.0.0"}
}
""")
    writeFile(d / "garden.toml", "[project]\nname = \"ts-trellis-proj\"\n\n[swarm]\nexecution_mode = \"subagents\"\n")

    # Default ON
    let (pOut, pCode) = runGardenInProcess(@["prompts", "--subagent", "--force", "--json", "--project-dir", d])
    check pCode == 0
    let jOn = parseJson(pOut)
    check jOn["contract_first"].getBool() == true
    check jOn["trellis"]["language"].getStr() == "typescript"
    check jOn["trellis"]["runtime_contract_lib"].getStr() == "zod"
    check jOn["workers"].len == 3
    for w in jOn["workers"]:
      let brief = w["subagent_brief"].getStr()
      check brief.contains("Contract-First Trellis Protocol (Default — Active)")
      check brief.contains("tsc --noEmit + zod + UNIMPLEMENTED_CONTRACT")
      if w["name"].getStr().contains("auditor"):
        check not brief.contains("vine new ")
        check not brief.contains("vine submit ")

    # Negative control 1: --no-trellis CLI flag
    let (pOff, pOffCode) = runGardenInProcess(@["prompts", "--subagent", "--force", "--no-trellis", "--json", "--project-dir", d])
    check pOffCode == 0
    let jOff = parseJson(pOff)
    check jOff["contract_first"].getBool() == false
    check not jOff.hasKey("trellis")
    for w in jOff["workers"]:
      check not w["subagent_brief"].getStr().contains("Contract-First Trellis Protocol")

    # Negative control 2: garden.toml contract_first = false honored by both prompts and launch
    writeFile(d / "garden.toml", "[project]\nname = \"ts-trellis-proj\"\n\n[swarm]\nexecution_mode = \"subagents\"\ncontract_first = false\n")
    let (pCfgOff, pCfgCode) = runGardenInProcess(@["prompts", "--subagent", "--force", "--json", "--project-dir", d])
    check pCfgCode == 0
    let jCfgOff = parseJson(pCfgOff)
    check jCfgOff["contract_first"].getBool() == false
    check not jCfgOff.hasKey("trellis")

    let (lCfgOff, lCfgCode) = runGardenInProcess(@["launch", "--subagent", "--force", "--json", "--project-dir", d])
    check lCfgCode == 0
    let jLCfgOff = parseJson(lCfgOff)
    check jLCfgOff["contract_first"].getBool() == false
    check not jLCfgOff.hasKey("trellis")

suite "Trellis End-to-End Vine Integration Suite":
  test "garden trellis check & status catch Red Mirage (exit 12), sibling --own collisions (exit 9), and pass valid skeleton":
    let vineBin = resolveVineExe()
    if vineBin.len == 0:
      skip()
    else:
      let rootTmp = makeTempRepoDir("vine_e2e")
      let wsDir = rootTmp / "workspaces"
      let repo = rootTmp / "repo"
      let prefix = "test_garden_trellis_" & $getCurrentProcessId() & ":"
      createDir(wsDir)
      createDir(repo)

      let origCwd = getCurrentDir()
      let origWs = getEnv("VINE_WORKSPACES_DIR")
      let origVPrefix = getEnv("VINE_REDIS_PREFIX")
      let origRPrefix = getEnv("RHIZO_REDIS_PREFIX")
      let origTestCmd = getEnv("VINE_TEST_COMMAND")
      let origBuildCmd = getEnv("VINE_BUILD_COMMAND")
      const agentEnvKeys = [
        "RHIZO_AGENT_NAME",
        "VINE_AGENT_NAME",
        "RHIZO_AGENT_ID",
        "RHIZO_SESSION_ID",
        "ANTIGRAVITY_CONVERSATION_ID"
      ]
      var origAgentEnv: seq[tuple[key: string, existed: bool, val: string]] = @[]
      for k in agentEnvKeys:
        origAgentEnv.add((k, existsEnv(k), getEnv(k)))

      try:
        putEnv("VINE_WORKSPACES_DIR", wsDir)
        putEnv("VINE_REDIS_PREFIX", prefix)
        putEnv("RHIZO_REDIS_PREFIX", prefix)
        delEnv("VINE_TEST_COMMAND")
        delEnv("VINE_BUILD_COMMAND")
        for k in agentEnvKeys:
          delEnv(k)
        cleanupRedisPrefix(prefix)

        discard gitCmd(repo, "init -b main")
        discard gitCmd(repo, "config user.email " & quoteShell("trellis-test@example.com"))
        discard gitCmd(repo, "config user.name " & quoteShell("Trellis Test"))
        commitTestFile(repo, "requirements.txt", "# stdlib python\n", "add requirements")
        commitTestFile(repo, "CHANGELOG.md", "# Changelog\n\n## [Unreleased]\n\n", "add changelog")
        commitTestFile(repo, "src/contracts.py", "def verify_token(tok: str) -> bool:\n    raise NotImplementedError('placeholder')\n", "add contract stub placeholder")
        commitTestFile(repo, "src/consumer.py", "from contracts import verify_token\n\ndef handle(tok: str) -> bool:\n    return verify_token(tok)\n", "add consumer")
        commitTestFile(repo, "src/shared_reg.py", "ROUTES = []\n", "add shared registry")
        commitTestFile(repo, "tests/__init__.py", "", "add tests package init")
        commitTestFile(repo, "tests/test_contract_api.py", "import unittest\n\nclass PlaceholderTest(unittest.TestCase):\n    def test_ok(self):\n        self.assertTrue(True)\n", "add test placeholder")

        # Initialize Trellis vine.toml (Python compileall + unittest)
        let (tInitOut, tInitCode) = runGardenInProcess(@["trellis", "init", "--dir", repo, "--json"])
        check tInitCode == 0
        let jInit = parseJson(tInitOut)
        check jInit["capabilities"]["language"].getStr() == "python"
        commitTestFile(repo, "vine.toml", readFile(repo / "vine.toml"), "commit trellis vine.toml")

        # Verify garden status --json includes Trellis summary
        setCurrentDir(repo)
        let (gStatOut, gStatCode) = runGardenInProcess(@["status", "--json"])
        check gStatCode == 0
        let jGStat = parseJson(gStatOut)
        check jGStat["contract_first"].getBool() == true
        check jGStat["trellis"]["language"].getStr() == "python"

        # Spawn Skeleton Strand via vine new off epic/demo
        let skelTaskId = "task-trellis-skel-" & $getCurrentProcessId()
        let newCmd = cleanEnvPrefixCmd() & quoteShell(vineBin) & " new " & skelTaskId & " --repo " & quoteShell(repo) &
                     " --parent epic/demo --own " & quoteShell("src/contracts.py,tests/test_contract_api.py,CHANGELOG.md")
        let (vNewOut, vNewCode) = execCmdEx(newCmd)
        check vNewCode == 0
        let jNew = parseJson(vNewOut)
        let skelDir = jNew["strand_path"].getStr()
        check dirExists(skelDir)

        # Case 1a (Negative Control): Vacuous green test passing on stub -> Exit 12 Red Mirage
        commitTestFile(skelDir, "CHANGELOG.md", "# Changelog\n\n## [Unreleased]\n\n- added skeleton contract\n", "update changelog")
        let (vacOut, vacCode) = runGardenInProcess(@[
          "trellis", "check", "--skeleton", "--task", skelTaskId,
          "--dir", skelDir, "--base", "epic/demo", "--json"
        ])
        check vacCode == 12
        let jVac = parseJson(vacOut)
        check jVac["clean"].getBool() == false
        check jVac["status"].getStr() == "red_mirage"

        # Case 1b (Negative Control): Wrong error without UNIMPLEMENTED_CONTRACT -> Exit 12 Red Mirage
        commitTestFile(skelDir, "src/contracts.py", "def verify_token(tok: str) -> bool:\n    raise ValueError('WRONG_ERR')\n", "wrong error stub")
        commitTestFile(skelDir, "tests/test_contract_api.py", """import os, sys, unittest
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'src')))
from contracts import verify_token

class ContractTest(unittest.TestCase):
    def test_verify_token(self):
        self.assertTrue(verify_token("abc"))
""", "wrong error contract test")
        let (badSkelOut, badSkelCode) = runGardenInProcess(@[
          "trellis", "check", "--skeleton", "--task", skelTaskId,
          "--dir", skelDir, "--base", "epic/demo", "--json"
        ])
        check badSkelCode == 12
        let jBadSkel = parseJson(badSkelOut)
        check jBadSkel["clean"].getBool() == false
        check jBadSkel["status"].getStr() == "red_mirage"

        # Case 2 (Positive): Valid Two-Phase Skeleton fails explicitly on UNIMPLEMENTED_CONTRACT -> Exit 0 + vine submit --skeleton passes
        commitTestFile(skelDir, "src/contracts.py", "def verify_token(tok: str) -> bool:\n    raise NotImplementedError('UNIMPLEMENTED_CONTRACT: verify_token')\n", "valid unimplemented contract stub")
        let (okSkelOut, okSkelCode) = runGardenInProcess(@[
          "trellis", "check", "--skeleton", "--task", skelTaskId,
          "--dir", skelDir, "--base", "epic/demo",
          "--seal", "src/contracts.py",
          "--own", "src/contracts.py,tests/test_contract_api.py,CHANGELOG.md",
          "--json"
        ])
        check okSkelCode == 0
        let jOkSkel = parseJson(okSkelOut)
        check jOkSkel["clean"].getBool() == true
        check jOkSkel["has_collisions"].getBool() == false

        let subCmd = cleanEnvPrefixCmd() & quoteShell(vineBin) & " submit " & skelTaskId & " --dir " & quoteShell(skelDir) &
                     " --base epic/demo --author garden-trellis-tester --no-notify --skeleton --seal " & quoteShell("src/contracts.py") & " --json"
        let (subOut, subCode) = execCmdEx(subCmd)
        check subCode == 0
        let jSub = parseJson(subOut)
        check jSub.getOrDefault("gate_token").getStr("").len > 0

        # Case 3: garden trellis status --json surfaces capabilities & active vine strands
        let (tsOut, tsCode) = runGardenInProcess(@["trellis", "status", "--dir", repo, "--json"])
        check tsCode == 0
        let jTs = parseJson(tsOut)
        check jTs["capabilities"]["language"].getStr() == "python"
        check jTs["sealed_paths"] == %(@["src/**/contracts*.py", "src/**/protocols*.py", "tests/contract_*.py", "tests/test_contract_*.py"])
        check jTs["vine_strands"]["strands"].len >= 1

        # Case 4 (Negative Control): Sibling --own collision between two active strands on main -> Exit 9 Ownership Violation
        if dirExists(skelDir):
          removeDir(skelDir)
        let sibA = "task-trellis-sib-a-" & $getCurrentProcessId()
        let sibB = "task-trellis-sib-b-" & $getCurrentProcessId()
        let (newAOut, newACode) = execCmdEx(cleanEnvPrefixCmd() & quoteShell(vineBin) & " new " & sibA & " --repo " & quoteShell(repo) & " --parent main --own " & quoteShell("src/contracts.py") & " --shared " & quoteShell("src/shared_reg.py"))
        check newACode == 0
        let dirA = parseJson(newAOut)["strand_path"].getStr()
        commitTestFile(dirA, "src/contracts.py", "def verify_token(tok: str) -> bool:\n    return tok == 'ok'\n", "sib A edit")
        commitTestFile(dirA, "CHANGELOG.md", "# Changelog\n\n## [Unreleased]\n\n- sib A\n", "sib A changelog")

        let (newBOut, newBCode) = execCmdEx(cleanEnvPrefixCmd() & quoteShell(vineBin) & " new " & sibB & " --repo " & quoteShell(repo) & " --parent main --own " & quoteShell("src/consumer.py"))
        check newBCode == 0
        let dirB = parseJson(newBOut)["strand_path"].getStr()
        commitTestFile(dirB, "src/consumer.py", "from contracts import verify_token\n\ndef handle(tok: str) -> bool:\n    return bool(verify_token(tok))\n", "sib B edit")
        commitTestFile(dirB, "CHANGELOG.md", "# Changelog\n\n## [Unreleased]\n\n- sib B\n", "sib B changelog")

        let (colOut, colCode) = runGardenInProcess(@[
          "trellis", "check", "--task", sibB,
          "--dir", dirB, "--base", "main",
          "--own", "src/*.py,CHANGELOG.md",
          "--json"
        ])
        check colCode == 9
        let jCol = parseJson(colOut)
        check jCol["clean"].getBool() == false
        check jCol["status"].getStr() == "ownership_violation"

        # Case 5a (Negative Control): Out-of-bounds edit without --shared fails exit 9
        commitTestFile(dirA, "src/shared_reg.py", "ROUTES = ['a']\n", "sib A shared edit")
        commitTestFile(dirB, "src/shared_reg.py", "ROUTES = ['b']\n", "sib B shared edit")
        let (oobOut, oobCode) = runGardenInProcess(@[
          "trellis", "check", "--task", sibB,
          "--dir", dirB, "--base", "main",
          "--own", "src/consumer.py",
          "--json"
        ])
        check oobCode == 9
        let jOob = parseJson(oobOut)
        check jOob["clean"].getBool() == false
        check jOob["status"].getStr() == "ownership_violation"

        # Case 5b (Positive Control): CLI --shared and [ownership].shared_paths pass trellis check with non-fatal shared_overlaps
        let (shCliOut, shCliCode) = runGardenInProcess(@[
          "trellis", "check", "--task", sibB,
          "--dir", dirB, "--base", "main",
          "--own", "src/consumer.py",
          "--shared", "src/shared_reg.py,CHANGELOG.md",
          "--json"
        ])
        check shCliCode == 0
        let jShCli = parseJson(shCliOut)
        check jShCli["clean"].getBool() == true
        check jShCli["has_collisions"].getBool() == false
        check jShCli["shared_paths"] == %(@["src/shared_reg.py", "CHANGELOG.md"])
        check jShCli["has_shared_overlaps"].getBool() == true
        var shOvFiles: seq[string] = @[]
        for item in jShCli["shared_overlaps"]:
          shOvFiles.add(item["file"].getStr())
        check "src/shared_reg.py" in shOvFiles
        check "CHANGELOG.md" in shOvFiles

        # Also verify [ownership].shared_paths from vine.toml works without CLI --shared
        let origVineTomlB = readFile(dirB / "vine.toml")
        writeFile(dirB / "vine.toml", origVineTomlB & "\n[ownership]\nshared_paths = [\"src/shared_reg.py\", \"CHANGELOG.md\", \"vine.toml\"]\n")
        let (shTomlOut, shTomlCode) = runGardenInProcess(@[
          "trellis", "check", "--task", sibB,
          "--dir", dirB, "--base", "main",
          "--own", "src/consumer.py",
          "--json"
        ])
        check shTomlCode == 0
        let jShToml = parseJson(shTomlOut)
        check jShToml["clean"].getBool() == true
        check jShToml["has_collisions"].getBool() == false
        check jShToml["shared_paths"] == %(@["src/shared_reg.py", "CHANGELOG.md", "vine.toml"])
        check jShToml["has_shared_overlaps"].getBool() == true
        writeFile(dirB / "vine.toml", origVineTomlB)

        # Case 5c (Negative Control): Sealed path takes precedence over --shared (exit 8 contract_tampered)
        commitTestFile(dirB, "src/contracts.py", "def verify_token(tok: str) -> bool:\n    return True\n", "tamper sealed contract")
        let (sealPrecOut, sealPrecCode) = runGardenInProcess(@[
          "trellis", "check", "--task", sibB,
          "--dir", dirB, "--base", "main",
          "--own", "src/consumer.py",
          "--seal", "src/contracts.py",
          "--shared", "src/contracts.py,src/shared_reg.py,CHANGELOG.md",
          "--json"
        ])
        check sealPrecCode == 8
        let jSealPrec = parseJson(sealPrecOut)
        check jSealPrec["clean"].getBool() == false
        check jSealPrec["status"].getStr() == "contract_tampered"
      finally:
        setCurrentDir(origCwd)
        if origWs.len > 0: putEnv("VINE_WORKSPACES_DIR", origWs) else: delEnv("VINE_WORKSPACES_DIR")
        if origVPrefix.len > 0: putEnv("VINE_REDIS_PREFIX", origVPrefix) else: delEnv("VINE_REDIS_PREFIX")
        if origRPrefix.len > 0: putEnv("RHIZO_REDIS_PREFIX", origRPrefix) else: delEnv("RHIZO_REDIS_PREFIX")
        if origTestCmd.len > 0: putEnv("VINE_TEST_COMMAND", origTestCmd) else: delEnv("VINE_TEST_COMMAND")
        if origBuildCmd.len > 0: putEnv("VINE_BUILD_COMMAND", origBuildCmd) else: delEnv("VINE_BUILD_COMMAND")
        for entry in origAgentEnv:
          if entry.existed: putEnv(entry.key, entry.val) else: delEnv(entry.key)
        cleanupRedisPrefix(prefix)
        try: removeDir(rootTmp) except CatchableError: discard
