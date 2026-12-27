import test from "node:test";
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

import { RedisClient, resolveRedisConfig } from "../plugin/mcp/redis-client.mjs";
import { evaluateStrandPrunable, handleJsonRpcMessage } from "../plugin/mcp/server.mjs";
import { resolveUnifiedReportRead } from "../plugin/mcp/reports.mjs";
import { readRedisJournal } from "../plugin/mcp/journal.mjs";

function findBinary(name, envKey) {
  const explicit = String(process.env[envKey] || "").trim();
  if (explicit && fs.existsSync(explicit)) {
    return explicit;
  }
  const probe = spawnSync("which", [name], { encoding: "utf8" });
  if (probe.status === 0 && probe.stdout.trim()) {
    return probe.stdout.trim().split(/\r?\n/)[0].trim();
  }
  const localCandidate = path.join(os.homedir(), ".local", "bin", name);
  if (fs.existsSync(localCandidate)) {
    return localCandidate;
  }
  return "";
}

function runCmd(bin, args, opts = {}) {
  const res = spawnSync(bin, args, {
    cwd: opts.cwd,
    env: opts.env,
    encoding: "utf8",
    timeout: opts.timeout ?? 15000,
  });
  return {
    status: res.status ?? -1,
    stdout: String(res.stdout || ""),
    stderr: String(res.stderr || ""),
    combined: `${res.stdout || ""}\n${res.stderr || ""}`,
  };
}

function tryParseJson(raw) {
  const trimmed = String(raw || "").trim();
  if (!trimmed) return null;
  try {
    return JSON.parse(trimmed);
  } catch {
    for (const line of trimmed.split(/\r?\n/)) {
      const t = line.trim();
      if (t.startsWith("{") || t.startsWith("[")) {
        try {
          return JSON.parse(t);
        } catch {
          // continue
        }
      }
    }
  }
  return null;
}

async function cleanupRedisPrefix(client, prefix) {
  let cursor = "0";
  let iters = 0;
  do {
    iters += 1;
    const res = await client.command("SCAN", cursor, "MATCH", `${prefix}*`, "COUNT", "200");
    cursor = String(res?.[0] ?? "0");
    const keys = Array.isArray(res?.[1]) ? res[1] : [];
    if (keys.length > 0) {
      await client.command("DEL", ...keys);
    }
  } while (cursor !== "0" && iters < 200);
}

function readHashFromFlatArray(raw) {
  const obj = {};
  if (Array.isArray(raw)) {
    for (let i = 0; i + 1 < raw.length; i += 2) {
      obj[String(raw[i])] = String(raw[i + 1] ?? "");
    }
  }
  return obj;
}

function readJsonlFile(filePath) {
  if (!fs.existsSync(filePath)) return [];
  return fs
    .readFileSync(filePath, "utf8")
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter(Boolean)
    .map((line) => JSON.parse(line));
}

function createClusterEnv(redisUrl, prefix, tmpRoot) {
  const homeA = path.join(tmpRoot, "home-a");
  const homeB = path.join(tmpRoot, "home-b");
  const tmpA = path.join(tmpRoot, "tmp-a");
  const tmpB = path.join(tmpRoot, "tmp-b");
  const journalA = path.join(tmpRoot, "journal-a", "journal.jsonl");
  const journalB = path.join(tmpRoot, "journal-b", "journal.jsonl");
  const bareRepo = path.join(tmpRoot, "demo-cluster.git");
  const checkoutA = path.join(tmpRoot, "alice-app");
  const checkoutB = path.join(tmpRoot, "bob-worker");
  const wsRootA = path.join(tmpRoot, "workspaces-a");
  const wsRootB = path.join(tmpRoot, "workspaces-b");

  for (const d of [homeA, homeB, tmpA, tmpB, path.dirname(journalA), path.dirname(journalB), wsRootA, wsRootB]) {
    fs.mkdirSync(d, { recursive: true });
  }

  const baseEnv = {
    ...process.env,
    RHIZO_REDIS_URL: redisUrl,
    VINE_REDIS_URL: redisUrl,
    REDIS_URL: redisUrl,
    RHIZO_REDIS_PREFIX: prefix,
    VINE_REDIS_PREFIX: prefix,
  };
  delete baseEnv.GARDEN_PROJECT;
  delete baseEnv.RHIZO_PROJECT;
  delete baseEnv.RHIZO_SECRET;
  delete baseEnv.RHIZO_SECRET_FILE;
  delete baseEnv.RHIZO_SESSION_ID;
  delete baseEnv.RHIZO_AGENT_NAME;
  delete baseEnv.GARDEN_JOURNAL_PATH;
  delete baseEnv.TMPDIR;
  for (const key of Object.keys(baseEnv)) {
    if (
      key.startsWith("ANTIGRAVITY_") ||
      key.startsWith("OPENCODE_") ||
      key.startsWith("PI_")
    ) {
      delete baseEnv[key];
    }
  }

  const envA = {
    ...baseEnv,
    HOME: homeA,
    XDG_CONFIG_HOME: path.join(homeA, ".config"),
    TMPDIR: tmpA,
    GARDEN_JOURNAL_PATH: journalA,
    RHIZO_MACHINE_ID: "node-a-test",
    VINE_MACHINE_ID: "node-a-test",
    GARDEN_MACHINE_ID: "node-a-test",
    RHIZO_HOSTNAME: "node-a-host",
    VINE_WORKSPACES_DIR: wsRootA,
  };

  const envB = {
    ...baseEnv,
    HOME: homeB,
    XDG_CONFIG_HOME: path.join(homeB, ".config"),
    TMPDIR: tmpB,
    GARDEN_JOURNAL_PATH: journalB,
    RHIZO_MACHINE_ID: "node-b-test",
    VINE_MACHINE_ID: "node-b-test",
    GARDEN_MACHINE_ID: "node-b-test",
    RHIZO_HOSTNAME: "node-b-host",
    VINE_WORKSPACES_DIR: wsRootB,
  };

  return {
    homeA,
    homeB,
    tmpA,
    tmpB,
    journalA,
    journalB,
    bareRepo,
    checkoutA,
    checkoutB,
    wsRootA,
    wsRootB,
    envA,
    envB,
  };
}

function seedDemoClusterRepo(bareRepo, checkoutA, checkoutB) {
  execFileSync("git", ["init", "--bare", "-q", "-b", "main", bareRepo]);
  execFileSync("git", ["clone", "-q", bareRepo, checkoutA]);
  fs.mkdirSync(path.join(checkoutA, "src"), { recursive: true });
  fs.writeFileSync(path.join(checkoutA, "README.md"), "# Demo Cluster\n", "utf8");
  fs.writeFileSync(path.join(checkoutA, "src", "app.txt"), "hello cluster\n", "utf8");
  fs.writeFileSync(path.join(checkoutA, "src", "other.txt"), "other\n", "utf8");
  execFileSync("git", ["-C", checkoutA, "config", "user.email", "alice@example.com"]);
  execFileSync("git", ["-C", checkoutA, "config", "user.name", "Alice"]);
  execFileSync("git", ["-C", checkoutA, "add", "README.md", "src/app.txt", "src/other.txt"]);
  execFileSync("git", ["-C", checkoutA, "commit", "-q", "-m", "init"]);
  execFileSync("git", ["-C", checkoutA, "push", "-q", "-u", "origin", "main"]);

  execFileSync("git", ["clone", "-q", bareRepo, checkoutB]);
  execFileSync("git", ["-C", checkoutB, "config", "user.email", "bob@example.com"]);
  execFileSync("git", ["-C", checkoutB, "config", "user.name", "Bob"]);
}

test("Tier 1 local multi-machine Phase 1 E2E (isolated HOMEs, mismatched folder names, shared Redis)", async (t) => {
  const rhizoBin = findBinary("rhizo", "RHIZO_BIN");
  const vineBin = findBinary("vine", "VINE_BIN");
  const gardenBin = findBinary("garden", "GARDEN_BIN");
  if (!rhizoBin || !vineBin || !gardenBin) {
    t.skip(
      `Missing triad binaries (rhizo=${Boolean(rhizoBin)}, vine=${Boolean(vineBin)}, garden=${Boolean(gardenBin)})`
    );
    return;
  }

  const { redisUrl } = resolveRedisConfig();
  const prefix = `test_cluster_e2e_${process.pid}_${Date.now()}:`;
  const redis = new RedisClient({ redisUrl, prefix, connectTimeoutMs: 1500, commandTimeoutMs: 2500 });
  try {
    assert.equal(await redis.ping(), "PONG");
  } catch (err) {
    redis.close();
    t.skip(`Redis unreachable at ${redisUrl}: ${err.message}`);
    return;
  }

  const tmpRoot = fs.mkdtempSync(path.join(os.tmpdir(), "garden-cluster-e2e-"));
  const { bareRepo, checkoutA, checkoutB, envA, envB } = createClusterEnv(redisUrl, prefix, tmpRoot);

  const taskB = "task-node-b-live";
  const taskA = "task-node-a-overlap";
  const taskADisjoint = "task-node-a-disjoint";

  try {
    // Seed shared bare origin repo + two mismatched checkout folder names
    seedDemoClusterRepo(bareRepo, checkoutA, checkoutB);

    // 1. HMAC key_id mismatch diagnostic -> secret export/import -> signed message delivery
    const secretHelp = runCmd(rhizoBin, ["secret", "--help"], { cwd: checkoutA, env: envA });
    const hasSecretCmd = !secretHelp.combined.includes("Unknown subcommand: secret");

    const openA = runCmd(rhizoBin, ["open", "node-a-worker", "demo-cluster,worker"], { cwd: checkoutA, env: envA });
    const openB = runCmd(rhizoBin, ["open", "node-b-worker", "demo-cluster,worker"], { cwd: checkoutB, env: envB });
    assert.equal(openA.status, 0, `node-a rhizo open failed: ${openA.combined}`);
    assert.equal(openB.status, 0, `node-b rhizo open failed: ${openB.combined}`);

    if (hasSecretCmd) {
      const sendMismatch = runCmd(
        rhizoBin,
        ["send", "--from", "node-a-worker", "--to", "node-b-worker", "--subject", "mismatch-test", "--body", "hi"],
        { cwd: checkoutA, env: envA }
      );
      assert.equal(sendMismatch.status, 0, `send mismatch failed: ${sendMismatch.combined}`);

      const inboxMismatch = runCmd(
        rhizoBin,
        ["inbox", "node-b-worker", "--drain", "--json"],
        { cwd: checkoutB, env: envB }
      );
      assert.ok(
        /key_id|hmac|signature/i.test(inboxMismatch.combined) || inboxMismatch.status !== 0,
        `Expected HMAC key_id mismatch diagnostic, got: ${inboxMismatch.combined}`
      );

      const exported = runCmd(rhizoBin, ["secret", "export"], { cwd: checkoutA, env: envA });
      assert.equal(exported.status, 0, `rhizo secret export failed: ${exported.combined}`);
      const secretVal = exported.stdout.trim();
      assert.ok(secretVal.length > 0, "Expected non-empty exported secret");

      const imported = runCmd(rhizoBin, ["secret", "import", secretVal], { cwd: checkoutB, env: envB });
      assert.equal(imported.status, 0, `rhizo secret import failed: ${imported.combined}`);

      const sendOk = runCmd(
        rhizoBin,
        ["send", "--from", "node-a-worker", "--to", "node-b-worker", "--subject", "signed-ok", "--body", "hello-node-b"],
        { cwd: checkoutA, env: envA }
      );
      assert.equal(sendOk.status, 0, `signed send failed: ${sendOk.combined}`);

      const inboxOk = runCmd(
        rhizoBin,
        ["inbox", "node-b-worker", "--drain", "--json"],
        { cwd: checkoutB, env: envB }
      );
      assert.equal(inboxOk.status, 0, `signed inbox failed: ${inboxOk.combined}`);
      assert.ok(inboxOk.combined.includes("hello-node-b"), `Expected delivered body, got: ${inboxOk.combined}`);
    } else {
      t.diagnostic("Skipping HMAC secret export/import check: installed rhizo binary lacks 'rhizo secret'.");
    }

    // 2. Canonical project name matches across mismatched folder names (alice-app vs bob-worker)
    const handoffA = runCmd(gardenBin, ["status", "--handoff", "--project-dir", checkoutA, "--json"], {
      cwd: checkoutA,
      env: envA,
    });
    const handoffB = runCmd(gardenBin, ["status", "--handoff", "--project-dir", checkoutB, "--json"], {
      cwd: checkoutB,
      env: envB,
    });
    assert.equal(handoffA.status, 0, `garden handoff A failed: ${handoffA.combined}`);
    assert.equal(handoffB.status, 0, `garden handoff B failed: ${handoffB.combined}`);
    const projA = tryParseJson(handoffA.stdout)?.project;
    const projB = tryParseJson(handoffB.stdout)?.project;
    assert.equal(projA, "demo-cluster");
    assert.equal(projB, "demo-cluster");

    // 3. vine new on node-b creates strand; check repo_id & remote guards
    const newB = runCmd(
      vineBin,
      ["new", taskB, "--repo", checkoutB, "--own", "src/app.txt", "--worktree"],
      { cwd: checkoutB, env: envB }
    );
    assert.equal(newB.status, 0, `vine new on node-b failed: ${newB.combined}`);

    const rawStrandB = await redis.command("HGETALL", `${prefix}strand:${taskB}`);
    const strandB = readHashFromFlatArray(rawStrandB);
    const hasRepoId = Boolean(strandB.repo_id);

    if (hasRepoId) {
      // Overlapping --own from node-a must be rejected via repo_id despite mismatched canonical_repo paths
      const overlapA = runCmd(
        vineBin,
        ["new", taskA, "--repo", checkoutA, "--own", "src/app.txt", "--worktree"],
        { cwd: checkoutA, env: envA }
      );
      assert.notEqual(overlapA.status, 0, `Expected overlapping --own rejection across nodes, got: ${overlapA.combined}`);
    } else {
      t.diagnostic("Skipping cross-node repo_id overlap check: installed vine binary does not yet emit repo_id.");
    }

    // 4. vine new (disjoint) on node-a must NOT ghost-prune node-b's live strand
    const newADisjoint = runCmd(
      vineBin,
      ["new", taskADisjoint, "--repo", checkoutA, "--own", "src/other.txt", "--worktree"],
      { cwd: checkoutA, env: envA }
    );
    assert.equal(newADisjoint.status, 0, `vine new disjoint on node-a failed: ${newADisjoint.combined}`);
    assert.equal(
      await redis.command("EXISTS", `${prefix}strand:${taskB}`),
      1,
      "node-b's live strand must NOT be ghost-pruned by node-a's vine new"
    );

    // 5. vine prune --apply on node-a skips node-b's live strand
    const pruneA = runCmd(vineBin, ["prune", "--repo", checkoutA, "--apply"], { cwd: checkoutA, env: envA });
    assert.equal(pruneA.status, 0, `vine prune on node-a failed: ${pruneA.combined}`);
    assert.equal(
      await redis.command("EXISTS", `${prefix}strand:${taskB}`),
      1,
      "node-b's live strand must NOT be pruned by node-a"
    );

    // 6. vine audit inspect / weave / status on node-a fail closed on remote strand
    if (hasRepoId) {
      const statusRemote = runCmd(vineBin, ["status", taskB, "--json"], { cwd: checkoutA, env: envA });
      const statusJson = tryParseJson(statusRemote.stdout);
      assert.ok(
        statusJson?.remote === true || /remote_strand_owner|remote/i.test(statusRemote.combined),
        `Expected remote strand marker from vine status, got: ${statusRemote.combined}`
      );

      const inspectRemote = runCmd(vineBin, ["audit", "inspect", taskB, "--json"], { cwd: checkoutA, env: envA });
      assert.notEqual(inspectRemote.status, 0, `Expected audit inspect to fail closed on remote strand`);
      assert.ok(
        /remote_strand_owner|remote/i.test(inspectRemote.combined),
        `Expected remote_strand_owner error from audit inspect, got: ${inspectRemote.combined}`
      );

      const weaveRemote = runCmd(vineBin, ["weave", taskB], { cwd: checkoutA, env: envA });
      assert.notEqual(weaveRemote.status, 0, `Expected weave to fail closed on remote strand`);
      assert.ok(
        /remote_strand_owner|remote/i.test(weaveRemote.combined),
        `Expected remote_strand_owner error from weave, got: ${weaveRemote.combined}`
      );
    } else {
      t.diagnostic("Skipping remote_strand_owner fail-closed check: installed vine binary lacks Phase 1 remote guards.");
    }

    // 7. Garden MCP evaluateStrandPrunable returns prunable: false for node-b's active strand
    const mcpPruneCheck = evaluateStrandPrunable(
      { ...strandB, task_id: taskB, machine_id: strandB.machine_id || "node-b-test" },
      { localMachineId: "node-a-test", localHost: "node-a-host" }
    );
    assert.equal(mcpPruneCheck.prunable, false);
    assert.equal(mcpPruneCheck.isRemote, true);
    assert.equal(mcpPruneCheck.reason, "remote_active");
  } finally {
    try {
      await cleanupRedisPrefix(redis, prefix);
    } catch {
      // ignore cleanup failures
    } finally {
      redis.close();
    }
    fs.rmSync(tmpRoot, { recursive: true, force: true });
  }
});

test("Tier 1 local multi-machine Phase 2 cross-machine lifecycle & negative controls E2E", async (t) => {
  const rhizoBin = findBinary("rhizo", "RHIZO_BIN");
  const vineBin = findBinary("vine", "VINE_BIN");
  const gardenBin = findBinary("garden", "GARDEN_BIN");
  if (!rhizoBin || !vineBin || !gardenBin) {
    t.skip(
      `Missing triad binaries (rhizo=${Boolean(rhizoBin)}, vine=${Boolean(vineBin)}, garden=${Boolean(gardenBin)})`
    );
    return;
  }

  const { redisUrl } = resolveRedisConfig();
  const prefix = `test_cluster_p2_${process.pid}_${Date.now()}:`;
  const redis = new RedisClient({ redisUrl, prefix, connectTimeoutMs: 1500, commandTimeoutMs: 2500 });
  try {
    assert.equal(await redis.ping(), "PONG");
  } catch (err) {
    redis.close();
    t.skip(`Redis unreachable at ${redisUrl}: ${err.message}`);
    return;
  }

  const tmpRoot = fs.mkdtempSync(path.join(os.tmpdir(), "garden-cluster-p2-"));
  const {
    homeA,
    tmpA,
    journalA,
    journalB,
    bareRepo,
    checkoutA,
    checkoutB,
    envA,
    envB,
  } = createClusterEnv(redisUrl, prefix, tmpRoot);

  const taskB = "task-node-b-p2";
  const taskMissing = "task-node-b-missing-rep";
  const authorId = "node-b-sequoia";
  const auditorId = "node-a-kestrel";

  try {
    seedDemoClusterRepo(bareRepo, checkoutA, checkoutB);

    // Register actors & synchronize HMAC secret between Machine A and Machine B
    const openA = runCmd(rhizoBin, ["open", auditorId, "demo-cluster,auditor"], { cwd: checkoutA, env: envA });
    const openB = runCmd(rhizoBin, ["open", authorId, "demo-cluster,implementer"], { cwd: checkoutB, env: envB });
    assert.equal(openA.status, 0, `node-a rhizo open failed: ${openA.combined}`);
    assert.equal(openB.status, 0, `node-b rhizo open failed: ${openB.combined}`);

    const exported = runCmd(rhizoBin, ["secret", "export"], { cwd: checkoutA, env: envA });
    assert.equal(exported.status, 0, `rhizo secret export failed: ${exported.combined}`);
    const imported = runCmd(rhizoBin, ["secret", "import", exported.stdout.trim()], { cwd: checkoutB, env: envB });
    assert.equal(imported.status, 0, `rhizo secret import failed: ${imported.combined}`);

    // Machine B creates strand, commits change, and submits (round 1)
    const newB = runCmd(
      vineBin,
      ["new", taskB, "--repo", checkoutB, "--own", "src/app.txt", "--worktree"],
      { cwd: checkoutB, env: envB }
    );
    assert.equal(newB.status, 0, `vine new on node-b failed: ${newB.combined}`);
    const newBJson = tryParseJson(newB.stdout);
    const strandDirB = newBJson?.strand_path || path.join(envB.VINE_WORKSPACES_DIR, "demo-cluster", taskB, "bob-worker");
    assert.ok(fs.existsSync(strandDirB), `Expected strand directory at ${strandDirB}`);

    fs.writeFileSync(path.join(strandDirB, "src", "app.txt"), "hello phase2 v1\n", "utf8");
    execFileSync("git", ["-C", strandDirB, "add", "src/app.txt"]);
    execFileSync("git", ["-C", strandDirB, "commit", "-q", "-m", "feat: phase2 v1"]);
    const headR1 = execFileSync("git", ["-C", strandDirB, "rev-parse", "HEAD"], { encoding: "utf8" }).trim();

    const submitR1 = runCmd(
      vineBin,
      ["submit", taskB, "--author", authorId, "--allow-no-tests", "--allow-no-changelog", "--json"],
      { cwd: checkoutB, env: envB, timeout: 30000 }
    );
    assert.equal(submitR1.status, 0, `vine submit r1 failed: ${submitR1.combined}`);

    // Verify bare remote has immutable r1 and latest sibling refs pointing to headR1
    const remoteR1 = execFileSync(
      "git",
      ["--git-dir", bareRepo, "rev-parse", `refs/vine/strands/${taskB}/r1`],
      { encoding: "utf8" }
    ).trim();
    const remoteLatest1 = execFileSync(
      "git",
      ["--git-dir", bareRepo, "rev-parse", `refs/vine/strands/${taskB}/latest`],
      { encoding: "utf8" }
    ).trim();
    assert.equal(remoteR1, headR1, "bare remote r1 ref must match round 1 HEAD");
    assert.equal(remoteLatest1, headR1, "bare remote latest ref must match round 1 HEAD");

    // Verify gate-latest.md was written to Redis and tmpA has no entries/report files for taskB.
    // Note: Vine prefers /tmp over TMPDIR on macOS and writes <base>/vine-<project>/<task>/gate-latest.md.
    const gateRepR1 = readHashFromFlatArray(
      await redis.command("HGETALL", `${prefix}strand_report:${taskB}:gate-latest.md`)
    );
    assert.ok(gateRepR1.content && gateRepR1.content.length > 0, "Expected gate-latest.md content in Redis after r1 submit");
    const tmpAEntriesForTaskB = fs
      .readdirSync(tmpA, { recursive: true })
      .map(String)
      .filter((rel) => rel.includes(taskB));
    assert.deepEqual(tmpAEntriesForTaskB, [], `Expected no taskB report files in tmpA, got: ${tmpAEntriesForTaskB.join(", ")}`);

    // Bind delivery ticket for round 1 reject on Machine A
    const ticketR1 = "a1b2c3d4e5f60718";
    const setTicketR1 = runCmd(
      vineBin,
      ["audit", "set-ticket", taskB, ticketR1, "--auditor", auditorId],
      { cwd: checkoutA, env: envA }
    );
    assert.equal(setTicketR1.status, 0, `vine audit set-ticket r1 failed: ${setTicketR1.combined}`);

    // Machine A (zero access to tmpB / journalB) runs vine audit inspect (auto-fetches from bare remote)
    const inspectR1 = runCmd(
      vineBin,
      ["audit", "inspect", taskB, "--json"],
      { cwd: checkoutA, env: envA, timeout: 30000 }
    );
    assert.equal(inspectR1.status, 0, `remote vine audit inspect r1 failed: ${inspectR1.combined}`);
    const trackedLatest1 = execFileSync(
      "git",
      ["-C", checkoutA, "rev-parse", `refs/vine/remote/${taskB}/latest`],
      { encoding: "utf8" }
    ).trim();
    assert.equal(trackedLatest1, headR1, "Machine A must auto-fetch refs/vine/remote/<task>/latest");

    // Machine A rejects round 1 (allocates round 1 atomically in Redis, writes audit-round-1.md & audit-latest.md)
    const rejectR1 = runCmd(
      vineBin,
      [
        "audit", "reject", taskB,
        "--auditor", auditorId,
        "--ticket", ticketR1,
        "--reason", "Replace v1 placeholder with v2 fix",
        "--json",
      ],
      { cwd: checkoutA, env: envA, timeout: 30000 }
    );
    assert.equal(rejectR1.status, 0, `remote vine audit reject r1 failed: ${rejectR1.combined}`);
    const rejectR1Json = tryParseJson(rejectR1.stdout);
    assert.equal(rejectR1Json?.audit_round, 1, `Expected audit_round=1 on first reject, got: ${rejectR1.combined}`);

    const auditRound1Hash = readHashFromFlatArray(
      await redis.command("HGETALL", `${prefix}strand_report:${taskB}:audit-round-1.md`)
    );
    const auditLatest1Hash = readHashFromFlatArray(
      await redis.command("HGETALL", `${prefix}strand_report:${taskB}:audit-latest.md`)
    );
    assert.ok(auditRound1Hash.content && auditRound1Hash.content.includes("Replace v1 placeholder"), "Expected audit-round-1.md in Redis");
    assert.ok(auditLatest1Hash.content && auditLatest1Hash.content.includes("Replace v1 placeholder"), "Expected audit-latest.md in Redis");

    // Advance main on bare remote (simulate another commit pushed to main)
    fs.writeFileSync(path.join(checkoutA, "src", "other.txt"), "upstream advance\n", "utf8");
    execFileSync("git", ["-C", checkoutA, "add", "src/other.txt"]);
    execFileSync("git", ["-C", checkoutA, "commit", "-q", "-m", "chore: advance main"]);
    execFileSync("git", ["-C", checkoutA, "push", "-q", "origin", "main"]);
    const advancedMainSha = execFileSync("git", ["-C", checkoutA, "rev-parse", "main"], { encoding: "utf8" }).trim();

    // Machine B runs vine sync --rebase, fixes finding, commits, and resubmits (round 2)
    const syncB = runCmd(
      vineBin,
      ["sync", "--dir", strandDirB, "--rebase"],
      { cwd: strandDirB, env: envB, timeout: 30000 }
    );
    assert.equal(syncB.status, 0, `vine sync --rebase on node-b failed: ${syncB.combined}`);

    fs.writeFileSync(path.join(strandDirB, "src", "app.txt"), "hello phase2 v2\n", "utf8");
    execFileSync("git", ["-C", strandDirB, "add", "src/app.txt"]);
    execFileSync("git", ["-C", strandDirB, "commit", "-q", "-m", "fix: phase2 v2"]);
    const headR2 = execFileSync("git", ["-C", strandDirB, "rev-parse", "HEAD"], { encoding: "utf8" }).trim();
    assert.notEqual(headR2, headR1);

    const submitR2 = runCmd(
      vineBin,
      ["submit", taskB, "--author", authorId, "--allow-no-tests", "--allow-no-changelog", "--json"],
      { cwd: checkoutB, env: envB, timeout: 30000 }
    );
    assert.equal(submitR2.status, 0, `vine submit r2 failed: ${submitR2.combined}`);

    // Confirm r1 is immutable and r2 + latest point to headR2
    const remoteR1After = execFileSync(
      "git",
      ["--git-dir", bareRepo, "rev-parse", `refs/vine/strands/${taskB}/r1`],
      { encoding: "utf8" }
    ).trim();
    const remoteR2 = execFileSync(
      "git",
      ["--git-dir", bareRepo, "rev-parse", `refs/vine/strands/${taskB}/r2`],
      { encoding: "utf8" }
    ).trim();
    const remoteLatest2 = execFileSync(
      "git",
      ["--git-dir", bareRepo, "rev-parse", `refs/vine/strands/${taskB}/latest`],
      { encoding: "utf8" }
    ).trim();
    assert.equal(remoteR1After, headR1, "r1 ref must remain immutable after r2 resubmit");
    assert.equal(remoteR2, headR2, "r2 ref must point to round 2 HEAD");
    assert.equal(remoteLatest2, headR2, "latest ref must advance to round 2 HEAD");

    // Bind delivery ticket for round 2 approval on Machine A
    const ticketR2 = "deadbeefcafebabe";
    const setTicketR2 = runCmd(
      vineBin,
      ["audit", "set-ticket", taskB, ticketR2, "--auditor", auditorId],
      { cwd: checkoutA, env: envA }
    );
    assert.equal(setTicketR2.status, 0, `vine audit set-ticket r2 failed: ${setTicketR2.combined}`);

    // Machine A runs vine audit inspect --since-last-reject + approve (round 2)
    const inspectR2 = runCmd(
      vineBin,
      ["audit", "inspect", "--since-last-reject", taskB, "--json"],
      { cwd: checkoutA, env: envA, timeout: 30000 }
    );
    assert.equal(inspectR2.status, 0, `remote vine audit inspect --since-last-reject failed: ${inspectR2.combined}`);
    assert.ok(
      inspectR2.combined.includes("phase2 v2"),
      `Expected delta diff to include 'phase2 v2', got: ${inspectR2.combined}`
    );

    const approveR2 = runCmd(
      vineBin,
      [
        "audit", "approve", taskB,
        "--auditor", auditorId,
        "--ticket", ticketR2,
        "--evidence", "Verified src/app.txt updated to 'hello phase2 v2' after rebase onto main.",
        "--json",
      ],
      { cwd: checkoutA, env: envA, timeout: 30000 }
    );
    assert.equal(approveR2.status, 0, `remote vine audit approve r2 failed: ${approveR2.combined}`);
    const approveR2Json = tryParseJson(approveR2.stdout);
    assert.equal(approveR2Json?.audit_round, 2, `Expected audit_round=2 on approval, got: ${approveR2.combined}`);

    const auditRound2Hash = readHashFromFlatArray(
      await redis.command("HGETALL", `${prefix}strand_report:${taskB}:audit-round-2.md`)
    );
    const auditLatest2Hash = readHashFromFlatArray(
      await redis.command("HGETALL", `${prefix}strand_report:${taskB}:audit-latest.md`)
    );
    assert.ok(auditRound2Hash.content && auditRound2Hash.content.includes("hello phase2 v2"), "Expected audit-round-2.md in Redis");
    assert.ok(auditLatest2Hash.content && auditLatest2Hash.content.includes("hello phase2 v2"), "Expected audit-latest.md updated to round 2 in Redis");
    assert.equal(
      rejectR1Json?.last_rejected_ref,
      `refs/vine/strands/${taskB}/r1`,
      `Expected reject round 1 to record immutable r1 ref, got: ${rejectR1.combined}`
    );

    // Machine A runs vine weave <taskB> --push (fast-forwards and pushes updated main, marks WOVEN, applies 30d TTL)
    const weaveRes = runCmd(
      vineBin,
      ["weave", taskB, "--push", "--allow-no-tests", "--allow-no-changelog", "--json"],
      { cwd: checkoutA, env: envA, timeout: 30000 }
    );
    assert.equal(weaveRes.status, 0, `remote vine weave --push failed: ${weaveRes.combined}`);

    const bareMainAfter = execFileSync(
      "git",
      ["--git-dir", bareRepo, "rev-parse", "main"],
      { encoding: "utf8" }
    ).trim();
    assert.equal(bareMainAfter, headR2, "bare remote main must fast-forward to headR2");
    assert.notEqual(bareMainAfter, advancedMainSha);

    const wovenStrand = readHashFromFlatArray(await redis.command("HGETALL", `${prefix}strand:${taskB}`));
    assert.equal(String(wovenStrand.state || wovenStrand.lifecycle_state || "").toUpperCase(), "WOVEN");

    for (const repName of ["gate-latest.md", "audit-round-1.md", "audit-round-2.md", "audit-latest.md"]) {
      const ttl = Number(await redis.command("TTL", `${prefix}strand_report:${taskB}:${repName}`));
      assert.ok(ttl > 0 && ttl <= 30 * 86400 + 60, `Expected positive <=30d TTL on ${repName}, got ${ttl}`);
    }

    // Garden MCP (server.mjs / reports.mjs / journal.mjs) running with Machine A's HOME, TMPDIR, GARDEN_JOURNAL_PATH
    const mcpDepsA = {
      projectDir: checkoutA,
      homeDir: homeA,
      tmpDir: tmpA,
      journalPath: journalA,
      redisClient: redis,
      prefix,
      localMachineId: "node-a-test",
      localHost: "node-a-host",
    };

    for (const [idx, repName, expectedSubstr] of [
      [1, "gate-latest.md", taskB],
      [2, "audit-round-1.md", "Replace v1 placeholder"],
      [3, "audit-round-2.md", "hello phase2 v2"],
    ]) {
      const rpcRes = await handleJsonRpcMessage(
        {
          jsonrpc: "2.0",
          id: idx,
          method: "tools/call",
          params: {
            name: "garden_read_report",
            arguments: { source: "redis", taskId: taskB, name: repName, projectDir: checkoutA },
          },
        },
        mcpDepsA
      );
      assert.equal(rpcRes?.result?.isError, undefined, `MCP garden_read_report(${repName}) failed: ${JSON.stringify(rpcRes)}`);
      const sc = rpcRes?.result?.structuredContent;
      assert.equal(sc?.source, "redis", `Expected source=redis for ${repName}`);
      assert.ok(String(sc?.content || "").includes(expectedSubstr), `Expected ${repName} content to include '${expectedSubstr}'`);
    }

    const journalRes = await readRedisJournal(redis, {
      limit: 500,
      prefixes: prefix,
    });
    assert.equal(journalRes.source, "redis", "Expected journal source=redis");

    const localJournalB = readJsonlFile(journalB);
    const localJournalA = readJsonlFile(journalA);
    const machineBEventsInB = localJournalB.filter((e) => e.task_id === taskB && e.agent === authorId);
    assert.ok(
      machineBEventsInB.length > 0,
      `Expected Machine B events for ${taskB} (agent=${authorId}) in journalB, got: ${JSON.stringify(localJournalB)}`
    );
    const machineBEventTypes = new Set(machineBEventsInB.map((e) => e.event));
    assert.ok(
      journalRes.entries.some((e) => e.task_id === taskB && e.agent === authorId && machineBEventTypes.has(e.event)),
      `Expected Machine B events (${[...machineBEventTypes].join(", ")}) for ${taskB} in Redis journal stream`
    );

    const machineBEventsInA = localJournalA.filter(
      (e) => e.task_id === taskB && machineBEventTypes.has(e.event)
    );
    assert.deepEqual(
      machineBEventsInA,
      [],
      `Machine A local journalA must not contain Machine B event types: ${JSON.stringify(machineBEventsInA)}`
    );
    const machineAEventsInA = localJournalA.filter((e) => e.task_id === taskB && e.auditor === auditorId);
    assert.ok(
      machineAEventsInA.length > 0,
      `Expected Machine A audit events for ${taskB} (auditor=${auditorId}) in journalA, got: ${JSON.stringify(localJournalA)}`
    );
    const machineAEventTypes = new Set(machineAEventsInA.map((e) => e.event));
    const machineAEventsInB = localJournalB.filter(
      (e) => e.task_id === taskB && machineAEventTypes.has(e.event)
    );
    assert.deepEqual(
      machineAEventsInB,
      [],
      `Machine B local journalB must not contain Machine A event types: ${JSON.stringify(machineAEventsInB)}`
    );
    assert.notEqual(journalA, journalB);

    // Negative control 1: mismatched head_commit in Redis causes remote vine audit inspect to fail closed
    const taskMismatch = "task-node-b-mismatch";
    const newMismatch = runCmd(
      vineBin,
      ["new", taskMismatch, "--repo", checkoutB, "--own", "src/other.txt", "--worktree"],
      { cwd: checkoutB, env: envB }
    );
    assert.equal(newMismatch.status, 0, `vine new mismatch failed: ${newMismatch.combined}`);
    const strandMismatchDir =
      tryParseJson(newMismatch.stdout)?.strand_path ||
      path.join(envB.VINE_WORKSPACES_DIR, "demo-cluster", taskMismatch, "bob-worker");
    fs.writeFileSync(path.join(strandMismatchDir, "src", "other.txt"), "mismatch test\n", "utf8");
    execFileSync("git", ["-C", strandMismatchDir, "add", "src/other.txt"]);
    execFileSync("git", ["-C", strandMismatchDir, "commit", "-q", "-m", "test: mismatch"]);
    const submitMismatch = runCmd(
      vineBin,
      ["submit", taskMismatch, "--author", authorId, "--allow-no-tests", "--allow-no-changelog", "--no-notify", "--json"],
      { cwd: checkoutB, env: envB, timeout: 30000 }
    );
    assert.equal(submitMismatch.status, 0, `vine submit mismatch failed: ${submitMismatch.combined}`);

    await redis.command("HSET", `${prefix}strand:${taskMismatch}`, "head_commit", "0".repeat(40));
    const inspectMismatch = runCmd(
      vineBin,
      ["audit", "inspect", taskMismatch, "--json"],
      { cwd: checkoutA, env: envA, timeout: 30000 }
    );
    assert.notEqual(inspectMismatch.status, 0, "Expected remote audit inspect to fail closed on mismatched head_commit");
    assert.ok(
      /remote_ref_mismatch/i.test(inspectMismatch.combined),
      `Expected remote_ref_mismatch diagnostic, got: ${inspectMismatch.combined}`
    );

    // Negative control 2: remote strand missing its Redis report returns remote_report_unavailable
    // even when a stale local <base>/vine-<project>/<task>/gate-latest.md exists in tmpA
    const staleLocalFile = path.join(tmpA, "vine-demo-cluster", taskMissing, "gate-latest.md");
    fs.mkdirSync(path.dirname(staleLocalFile), { recursive: true });
    fs.writeFileSync(staleLocalFile, "STALE LOCAL REPORT MUST NOT LEAK\n", "utf8");

    const missingRemoteRead = await resolveUnifiedReportRead(
      { source: "local", path: staleLocalFile, isRemote: true },
      checkoutA,
      {
        tmpDir: tmpA,
        homeDir: homeA,
        journalPath: journalA,
        redisClient: redis,
        prefix,
        readLocalReport: () => ({ ok: true, content: "STALE LOCAL REPORT MUST NOT LEAK", name: path.basename(staleLocalFile) }),
      }
    );
    assert.equal(missingRemoteRead.ok, false);
    assert.equal(missingRemoteRead.code, "remote_report_unavailable");

    const missingRedisRead = await resolveUnifiedReportRead(
      { source: "redis", taskId: taskMissing, name: "gate-latest.md" },
      checkoutA,
      {
        tmpDir: tmpA,
        homeDir: homeA,
        journalPath: journalA,
        redisClient: redis,
        prefix,
      }
    );
    assert.equal(missingRedisRead.ok, false);
    assert.equal(missingRedisRead.code, "remote_report_unavailable");
  } finally {
    try {
      await cleanupRedisPrefix(redis, prefix);
    } catch {
      // ignore cleanup failures
    } finally {
      redis.close();
    }
    fs.rmSync(tmpRoot, { recursive: true, force: true });
  }
});
