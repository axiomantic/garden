import test from "node:test";
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

import { RedisClient, resolveRedisConfig } from "../plugin/mcp/redis-client.mjs";
import { evaluateStrandPrunable } from "../plugin/mcp/server.mjs";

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
  const homeA = path.join(tmpRoot, "home-a");
  const homeB = path.join(tmpRoot, "home-b");
  const bareRepo = path.join(tmpRoot, "demo-cluster.git");
  const checkoutA = path.join(tmpRoot, "alice-app");
  const checkoutB = path.join(tmpRoot, "bob-worker");
  const wsRootA = path.join(tmpRoot, "workspaces-a");
  const wsRootB = path.join(tmpRoot, "workspaces-b");

  for (const d of [homeA, homeB, wsRootA, wsRootB]) {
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
    RHIZO_MACHINE_ID: "node-b-test",
    VINE_MACHINE_ID: "node-b-test",
    GARDEN_MACHINE_ID: "node-b-test",
    RHIZO_HOSTNAME: "node-b-host",
    VINE_WORKSPACES_DIR: wsRootB,
  };

  const taskB = "task-node-b-live";
  const taskA = "task-node-a-overlap";
  const taskADisjoint = "task-node-a-disjoint";

  try {
    // Seed shared bare origin repo + two mismatched checkout folder names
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
    const strandB = {};
    if (Array.isArray(rawStrandB)) {
      for (let i = 0; i + 1 < rawStrandB.length; i += 2) {
        strandB[String(rawStrandB[i])] = String(rawStrandB[i + 1] ?? "");
      }
    }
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
