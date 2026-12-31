import test from "node:test";
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import readline from "node:readline";
import { fileURLToPath, pathToFileURL } from "node:url";

import {
  RedisClient,
  RedisError,
  RedisSubscriber,
  Resp2Parser,
  encodeCommand,
  parseRedisUrl,
  resolveRedisConfig,
} from "./redis-client.mjs";
import {
  APP_MIME_TYPE,
  APP_RESOURCE_URI,
  SERVER_VERSION,
  TOOL_DEFINITIONS,
  collectDashboardSnapshot,
  createDashboardRuntime,
  enrichWorker,
  evaluateStrandPrunable,
  handleJsonRpcMessage,
  isAllowedReportPath,
  isTempWorkspacePath,
  readJournalEntries,
  validateLocalhostTraceUrl,
} from "./server.mjs";
import { AGENT_TOOL_DEFINITIONS, handleAgentToolCall, resolveCliCommand } from "./agent-tools.mjs";
import { validateTargetHost } from "./remote-host.mjs";
import { parseCliOptions, startHttpServer, verifyBearerToken } from "./http-transport.mjs";
import {
  DEFAULT_WORKER_IDLE_TTL_MINUTES,
  createWorkerReaper,
  parseIdleTtlMinutes,
} from "./worker-reaper.mjs";
import {
  buildCandidatePrefixes,
  buildRedisReportUri,
  discoverRedisReportsForStrand,
  isValidRedisReportParam,
  readRedisReport,
  resolveUnifiedReportRead,
} from "./reports.mjs";
import { readRedisJournal } from "./journal.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const PLUGIN_DIR = path.resolve(HERE, "..");
const REPO_ROOT = path.resolve(PLUGIN_DIR, "..");
const SERVER_PATH = path.join(HERE, "server.mjs");
const MONITOR_LUA = fs.readFileSync(path.join(HERE, "monitor.lua"), "utf8");

class StdioJsonRpcClient {
  constructor(child) {
    this.child = child;
    this.nextId = 1;
    this.pending = new Map();
    this.rl = readline.createInterface({ input: child.stdout });
    this.rl.on("line", (line) => {
      const trimmed = line.trim();
      if (!trimmed) return;
      const msg = JSON.parse(trimmed);
      if (msg.id !== undefined && this.pending.has(msg.id)) {
        const { resolve } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        resolve(msg);
      }
    });
  }

  request(method, params = {}) {
    const id = this.nextId++;
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        this.pending.delete(id);
        reject(new Error(`Timed out waiting for RPC response to ${method} (id=${id})`));
      }, 8000);
      this.pending.set(id, {
        resolve: (msg) => {
          clearTimeout(timer);
          resolve(msg);
        },
      });
      this.child.stdin.write(`${JSON.stringify({ jsonrpc: "2.0", id, method, params })}\n`);
    });
  }

  notify(method, params = {}) {
    this.child.stdin.write(`${JSON.stringify({ jsonrpc: "2.0", method, params })}\n`);
  }

  async close() {
    this.rl.close();
    this.child.stdin.end();
    return new Promise((resolve) => {
      this.child.once("exit", (code) => resolve(code));
    });
  }
}

test("Resp2Parser handles split TCP chunks, multi-frames, UTF-8 byte lengths, nulls, errors, and nested arrays", () => {
  const parser = new Resp2Parser();

  // Multi-frame chunk: +OK, :42, $-1, *-1, -ERR bad
  const multi = Buffer.from("+OK\r\n:42\r\n$-1\r\n*-1\r\n-ERR bad\r\n", "utf8");
  const frames1 = parser.push(multi);
  assert.equal(frames1.length, 5);
  assert.equal(frames1[0], "OK");
  assert.equal(frames1[1], 42);
  assert.equal(frames1[2], null);
  assert.equal(frames1[3], null);
  assert.ok(frames1[4] instanceof RedisError);
  assert.equal(frames1[4].message, "ERR bad");

  // Split multi-byte UTF-8 bulk string and nested array across arbitrary byte boundaries
  const utf8Text = "héllo 🌍!";
  const utf8Bytes = Buffer.byteLength(utf8Text, "utf8");
  const nested = Buffer.concat([
    Buffer.from(`*2\r\n*2\r\n$${utf8Bytes}\r\n`),
    Buffer.from(utf8Text, "utf8"),
    Buffer.from("\r\n:7\r\n$-1\r\n"),
  ]);

  const collected = [];
  for (const splitAt of [3, 9, 14, 19, nested.length]) {
    const start = splitAt === 3 ? 0 : [3, 9, 14, 19][([3, 9, 14, 19, nested.length].indexOf(splitAt)) - 1];
    collected.push(...parser.push(nested.subarray(start, splitAt)));
  }
  assert.deepEqual(collected, [[[utf8Text, 7], null]]);

  const encoded = encodeCommand(["SET", "k", utf8Text]);
  assert.deepEqual(new Resp2Parser().push(encoded), [["SET", "k", utf8Text]]);
});

test("parseRedisUrl and resolveRedisConfig enforce Rhizo URL and TOML precedence", () => {
  assert.deepEqual(parseRedisUrl("redis://:secret@10.0.0.5:6380/2"), {
    host: "10.0.0.5",
    port: 6380,
    username: "",
    password: "secret",
    db: 2,
    tls: false,
  });
  assert.deepEqual(parseRedisUrl("rediss://clusteruser:clusterpass@hub.internal:6380/1"), {
    host: "hub.internal",
    port: 6380,
    username: "clusteruser",
    password: "clusterpass",
    db: 1,
    tls: true,
  });
  assert.deepEqual(parseRedisUrl("valkeys://alice:p%40ss@valkey.internal/3"), {
    host: "valkey.internal",
    port: 6379,
    username: "alice",
    password: "p@ss",
    db: 3,
    tls: true,
  });
  assert.deepEqual(parseRedisUrl("valkey://127.0.0.1:6379"), {
    host: "127.0.0.1",
    port: 6379,
    username: "",
    password: "",
    db: 0,
    tls: false,
  });
  assert.throws(() => parseRedisUrl("http://127.0.0.1:6379"), /Unsupported Redis protocol/);

  const tmpRoot = fs.mkdtempSync(path.join(os.tmpdir(), "rhizo-cfg-"));
  const homeDir = path.join(tmpRoot, "home");
  const projDir = path.join(tmpRoot, "proj");
  fs.mkdirSync(path.join(homeDir, ".config", "rhizo"), { recursive: true });
  fs.mkdirSync(projDir, { recursive: true });

  fs.writeFileSync(
    path.join(homeDir, ".config", "rhizo", "config.toml"),
    '[redis]\nurl = "redis://127.0.0.1:6390"\nprefix = "user:"\n',
    "utf8"
  );
  fs.writeFileSync(
    path.join(projDir, ".rhizo.toml"),
    'redis_url = "redis://127.0.0.1:6391"\nprefix = "proj:"\n',
    "utf8"
  );
  fs.writeFileSync(
    path.join(projDir, ".rhizo.local.toml"),
    'redis_url = "redis://127.0.0.1:6392"\n',
    "utf8"
  );

  try {
    const fromToml = resolveRedisConfig({ projectDir: projDir, homeDir, env: {} });
    assert.equal(fromToml.redisUrl, "redis://127.0.0.1:6392");
    assert.equal(fromToml.prefix, "proj:");

    const fromEnv = resolveRedisConfig({
      projectDir: projDir,
      homeDir,
      env: { RHIZO_REDIS_URL: "redis://127.0.0.1:6399", RHIZO_REDIS_PREFIX: "env:" },
    });
    assert.equal(fromEnv.redisUrl, "redis://127.0.0.1:6399");
    assert.equal(fromEnv.prefix, "env:");
  } finally {
    fs.rmSync(tmpRoot, { recursive: true, force: true });
  }
});

test("live Redis EVALSHA monitor.lua, NOSCRIPT fallback, Pub/Sub PSUBSCRIBE wakeup, and enrichment", async (t) => {
  const probe = new RedisClient({ commandTimeoutMs: 1200, connectTimeoutMs: 1200 });
  try {
    const pong = await probe.ping();
    assert.equal(pong, "PONG");
  } catch (err) {
    probe.close();
    t.skip(`Local Redis not reachable on ${probe.redisUrl}: ${err.message}`);
    return;
  }

  const pfx = `test_garden_mcp_${process.pid}_${Date.now()}:`;
  const tmpHome = fs.mkdtempSync(path.join(os.tmpdir(), "garden-home-"));
  const projDir = fs.mkdtempSync(path.join(os.tmpdir(), "garden-proj-"));
  const tmpScope = `/tmp/vine-test-live-${process.pid}`;
  const taskDir = path.join(tmpScope, "task-live-1");
  fs.mkdirSync(taskDir, { recursive: true });
  fs.writeFileSync(path.join(taskDir, "gate-latest.md"), "# Gate\n\nGreen\n", "utf8");

  const convId = "11111111-2222-3333-4444-555555555555";
  const transcriptDir = path.join(tmpHome, ".gemini", "antigravity", "brain", convId, ".system_generated", "logs");
  fs.mkdirSync(transcriptDir, { recursive: true });
  const transcriptFile = path.join(transcriptDir, "transcript.jsonl");
  fs.writeFileSync(transcriptFile, '{"type":"init"}\n', "utf8");

  fs.mkdirSync(path.join(projDir, ".garden", "seeds"), { recursive: true });
  fs.writeFileSync(path.join(projDir, "ROADMAP.md"), "# Roadmap\n", "utf8");
  fs.writeFileSync(path.join(projDir, "CHANGELOG.md"), "# Changelog\n", "utf8");

  const seedSpecs = [
    ["open-sown", "Open Sown", "SOWN"],
    ["open-germ", "Open Germinated", "GERMINATED"],
    ["closed-woven", "Closed Woven", "WOVEN"],
    ["closed-harvested", "Closed Harvested", "HARVESTED"],
    ["closed-completed", "Closed Completed", "COMPLETED"],
    ["closed-bloomed", "Closed Bloomed", "BLOOMED"],
    ["closed-done", "Closed Done", "DONE"],
  ];
  for (const [id, title, status] of seedSpecs) {
    fs.writeFileSync(
      path.join(projDir, ".garden", "seeds", `${id}.toml`),
      `id = "${id}"\ntitle = "${title}"\nseason = "spring"\nsunlight = "high"\ntags = ["ui"]\nstatus = "${status}"\ncreated_at = "2026-12-11T00:00:00Z"\nupdated_at = "2026-12-11T01:00:00Z"\n`,
      "utf8"
    );
  }

  const subscriber = new RedisSubscriber({
    redisUrl: probe.redisUrl,
    prefix: pfx,
  });
  const runtime = createDashboardRuntime({
    projectDir: projDir,
    redisClient: probe,
    subscriber,
    homeDir: tmpHome,
    tmpDirs: ["/tmp"],
    redisConfig: { redisUrl: probe.redisUrl, prefix: pfx },
  });

  try {
    // Verify NOSCRIPT -> EVAL fallback using a unique one-off script
    const echoRes = await probe.evalScript(`-- unique-${pfx}\nreturn ARGV[1]`, [], ["ok-eval"]);
    assert.equal(echoRes, "ok-eval");

    const nowSec = Math.floor(Date.now() / 1000);
    await probe.command("SADD", `${pfx}agents`, "worker-agy", "worker-stale");
    await probe.command(
      "HSET",
      `${pfx}agent:worker-agy`,
      "project",
      "garden",
      "role",
      "implementer",
      "state",
      "busy",
      "activity",
      "Implementing Redis UI",
      "tags",
      "garden,worker",
      "session_id",
      `agy:${convId}`,
      "agy_conversation_id",
      convId,
      "host",
      os.hostname(),
      "cwd",
      projDir,
      "last_seen",
      String(nowSec),
      "updated_at",
      String(nowSec),
      "heartbeat_ttl",
      "150"
    );
    await probe.command("SET", `${pfx}listener:worker-agy`, '{"pid":123}');
    await probe.command(
      "HSET",
      `${pfx}agent:worker-stale`,
      "project",
      "garden",
      "harness",
      "codex",
      "last_seen",
      String(nowSec - 600),
      "heartbeat_ttl",
      "150"
    );
    await probe.command(
      "SADD",
      `${pfx}strands`,
      "task-live-1",
      "task-live-older",
      "task-tmp-canonical",
      "task-tmp-private-var"
    );
    const liveStrandPath = path.join(REPO_ROOT, "..", "workspaces", "garden", "task-live-1", "garden");
    const olderStrandPath = path.join(REPO_ROOT, "..", "workspaces", "garden", "task-live-older", "garden");
    await probe.command(
      "HSET",
      `${pfx}strand:task-live-1`,
      "id",
      "task-live-1",
      "task_id",
      "task-live-1",
      "project",
      "garden",
      "state",
      "REJECTED",
      "branch",
      "strand/task-live-1",
      "parent_branch",
      "main",
      "author",
      "worker-agy",
      "auditor",
      "worker-stale",
      "seed_id",
      "open-sown",
      "last_rejected_commit",
      "deadbeef",
      "last_rejection_reason",
      "Missing test",
      "strand_path",
      liveStrandPath,
      "canonical_repo",
      REPO_ROOT,
      "created_at",
      String(nowSec - 10),
      "updated_at",
      String(nowSec)
    );
    await probe.command(
      "HSET",
      `${pfx}strand:task-live-older`,
      "id",
      "task-live-older",
      "task_id",
      "task-live-older",
      "project",
      "garden",
      "state",
      "SUBMITTED",
      "strand_path",
      olderStrandPath,
      "canonical_repo",
      REPO_ROOT,
      "created_at",
      String(nowSec - 50),
      "updated_at",
      String(nowSec - 20)
    );
    await probe.command(
      "HSET",
      `${pfx}strand:task-tmp-canonical`,
      "id",
      "task-tmp-canonical",
      "task_id",
      "task-tmp-canonical",
      "project",
      "vine-tmp",
      "state",
      "WOVEN",
      "strand_path",
      "/Users/example/workspaces/vine/task-tmp-canonical",
      "canonical_repo",
      "/var/folders/xx/fixture/T/vine-test-repo",
      "created_at",
      String(nowSec + 100),
      "updated_at",
      String(nowSec + 100)
    );
    await probe.command(
      "HSET",
      `${pfx}strand:task-tmp-private-var`,
      "id",
      "task-tmp-private-var",
      "task_id",
      "task-tmp-private-var",
      "project",
      "vine-tmp",
      "state",
      "WOVEN",
      "strand_path",
      "/private/tmp/vine-fixture/task-tmp-private-var",
      "canonical_repo",
      "/private/var/folders/yy/fixture/T/vine-test-repo",
      "created_at",
      String(nowSec + 200),
      "updated_at",
      String(nowSec + 200)
    );

    // Direct monitor.lua EVALSHA verification
    const luaJson = JSON.parse(await probe.evalScript(MONITOR_LUA, [], [pfx]));
    assert.equal(luaJson.agents.length, 2);
    const agyRaw = luaJson.agents.find((a) => a.agent === "worker-agy");
    const staleRaw = luaJson.agents.find((a) => a.agent === "worker-stale");
    assert.equal(agyRaw.status, "ACTIVE");
    assert.equal(agyRaw.listener, "LISTENING");
    assert.deepEqual(agyRaw.tags, ["garden", "worker"]);
    assert.equal(staleRaw.status, "STALE");
    assert.equal(staleRaw.listener, "NO_LISTENER");
    const liveLuaStrand = luaJson.strands.find((s) => s.task_id === "task-live-1");
    assert.equal(liveLuaStrand.last_rejected_commit, "deadbeef");
    assert.equal(liveLuaStrand.last_rejection_reason, "Missing test");
    assert.equal(liveLuaStrand.canonical_repo, REPO_ROOT);
    assert.deepEqual(luaJson.queues, []);

    // Queue & DLQ inspection + garden_dlq_action live Redis verification
    const qName = "garden:tasks";
    const pendingKey = `${pfx}queue:{${qName}}`;
    const leasesKey = `${pfx}leases:{${qName}}`;
    const dlqKey = `${pfx}queue:dlq:{${qName}}`;
    const dlqItem1 = JSON.stringify({ id: "t-dlq-1", subject: "Fix build", body: "Retry failed" });
    const dlqItem2 = JSON.stringify({ task_id: "t-dlq-2", title: "Lint issue" });
    await probe.command("LPUSH", pendingKey, JSON.stringify({ id: "t-pend-1", subject: "Pending task" }));
    await probe.command("ZADD", leasesKey, String(nowSec + 120), "t-inflight-1");
    await probe.command("LPUSH", dlqKey, dlqItem1, dlqItem2);

    const qSnap = await runtime.getSnapshot({ projectDir: projDir });
    assert.equal(qSnap.queueItemCount, 4);
    assert.equal(qSnap.queues.length, 1);
    assert.equal(qSnap.queues[0].queue, qName);
    assert.equal(qSnap.queues[0].pending, 1);
    assert.equal(qSnap.queues[0].inflight, 1);
    assert.equal(qSnap.queues[0].dlq, 2);
    assert.equal(qSnap.queues[0].dlq_items.length, 2);
    assert.ok(qSnap.queues[0].dlq_items.some((i) => i.task_id === "t-dlq-1" && i.payload_preview.includes("Fix build")));
    assert.ok(qSnap.queues[0].dlq_items.some((i) => i.task_id === "t-dlq-2" && i.payload_preview.includes("Lint issue")));

    // Requeue t-dlq-1 -> moves from DLQ to pending list
    const requeueRes = await handleJsonRpcMessage(
      {
        jsonrpc: "2.0",
        id: 101,
        method: "tools/call",
        params: { name: "garden_dlq_action", arguments: { queue: qName, taskId: "t-dlq-1", action: "requeue" } },
      },
      { projectDir: projDir, runtime, redisConfig: { redisUrl: probe.redisUrl, prefix: pfx } }
    );
    assert.equal(requeueRes.result.isError, undefined);
    assert.equal(requeueRes.result.structuredContent.ok, true);
    assert.equal(requeueRes.result.structuredContent.remainingDlq, 1);
    assert.equal(await probe.command("LLEN", pendingKey), 2);
    assert.equal(await probe.command("LLEN", dlqKey), 1);

    // Drop t-dlq-2 -> removes from DLQ without requeuing
    const dropRes = await handleJsonRpcMessage(
      {
        jsonrpc: "2.0",
        id: 102,
        method: "tools/call",
        params: { name: "garden_dlq_action", arguments: { queue: qName, taskId: "t-dlq-2", action: "drop" } },
      },
      { projectDir: projDir, runtime, redisConfig: { redisUrl: probe.redisUrl, prefix: pfx } }
    );
    assert.equal(dropRes.result.isError, undefined);
    assert.equal(dropRes.result.structuredContent.remainingDlq, 0);
    assert.equal(await probe.command("LLEN", pendingKey), 2);

    // Missing DLQ item negative control
    const missingDlqRes = await handleJsonRpcMessage(
      {
        jsonrpc: "2.0",
        id: 103,
        method: "tools/call",
        params: { name: "garden_dlq_action", arguments: { queue: qName, taskId: "nonexistent", action: "drop" } },
      },
      { projectDir: projDir, runtime, redisConfig: { redisUrl: probe.redisUrl, prefix: pfx } }
    );
    assert.equal(missingDlqRes.result.isError, true);

    // Prune REJECTED strand in live Redis; refuse SUBMITTED strand
    const pruneSubmittedRes = await handleJsonRpcMessage(
      {
        jsonrpc: "2.0",
        id: 104,
        method: "tools/call",
        params: { name: "garden_prune_strand", arguments: { taskId: "task-live-older", projectDir: projDir } },
      },
      { projectDir: projDir, runtime, redisConfig: { redisUrl: probe.redisUrl, prefix: pfx } }
    );
    assert.equal(pruneSubmittedRes.result.isError, true);

    const pruneRejectedRes = await handleJsonRpcMessage(
      {
        jsonrpc: "2.0",
        id: 105,
        method: "tools/call",
        params: { name: "garden_prune_strand", arguments: { taskId: "task-live-1", projectDir: projDir } },
      },
      { projectDir: projDir, runtime, redisConfig: { redisUrl: probe.redisUrl, prefix: pfx } }
    );
    assert.equal(pruneRejectedRes.result.isError, undefined);
    assert.equal(pruneRejectedRes.result.structuredContent.ok, true);
    assert.equal(await probe.command("EXISTS", `${pfx}strand:task-live-1`), 0);
    // Clean queue keys before continuing
    await probe.command("DEL", pendingKey, leasesKey, dlqKey);
    // Re-seed task-live-1 for downstream snapshot enrichment assertions below
    await probe.command("SADD", `${pfx}strands`, "task-live-1");
    await probe.command(
      "HSET",
      `${pfx}strand:task-live-1`,
      "id", "task-live-1", "task_id", "task-live-1", "project", "garden",
      "state", "REJECTED", "branch", "strand/task-live-1", "parent_branch", "main",
      "author", "worker-agy", "auditor", "worker-stale", "seed_id", "open-sown",
      "last_rejected_commit", "deadbeef", "last_rejection_reason", "Missing test",
      "strand_path", liveStrandPath, "canonical_repo", REPO_ROOT,
      "created_at", String(nowSec - 10), "updated_at", String(nowSec)
    );

    // Snapshot enrichment, temp-path filtering, newest-first sorting, & open seed count verification
    const snap = await runtime.getSnapshot({ projectDir: projDir });
    assert.equal(snap.redisConnected, true);
    assert.equal(snap.summary.workerCount, 2);
    assert.equal(snap.summary.activeWorkerCount, 1);
    assert.equal(snap.summary.seedCount, 7);
    assert.equal(snap.summary.openSeedCount, 2);
    assert.deepEqual(snap.strands.map((s) => s.task_id), ["task-live-1", "task-live-older"]);
    assert.ok(snap.docs.some((d) => d.name === "ROADMAP.md" && d.uri.startsWith("file://")));
    assert.ok(snap.docs.some((d) => d.name === "CHANGELOG.md" && d.uri.startsWith("file://")));

    const agyWorker = snap.workers.find((w) => w.agent === "worker-agy");
    assert.equal(agyWorker.agentType, "antigravity");
    assert.equal(agyWorker.conversationId, convId);
    assert.equal(agyWorker.conversationUri, `conversation://${convId}`);
    assert.equal(agyWorker.transcriptUri, pathToFileURL(transcriptFile).href);

    const staleWorker = snap.workers.find((w) => w.agent === "worker-stale");
    assert.equal(staleWorker.agentType, "codex");
    assert.equal(staleWorker.transcriptUri, "");

    const linkedStrand = snap.strands[0];
    assert.equal(linkedStrand.authorTranscriptUri, pathToFileURL(transcriptFile).href);
    assert.equal(linkedStrand.reports.length, 1);

    const linkedSeed = snap.seeds.find((s) => s.id === "open-sown");
    assert.equal(linkedSeed.strandId, "task-live-1");
    assert.equal(linkedSeed.transcriptUri, pathToFileURL(transcriptFile).href);
    assert.ok(linkedSeed.seedFileUri.startsWith("file://"));

    const linkedReport = snap.reports.find((r) => r.taskId === "task-live-1");
    assert.equal(linkedReport.author, "worker-agy");
    assert.equal(linkedReport.authorTranscriptUri, pathToFileURL(transcriptFile).href);

    // Wait for subscriber to finish PSUBSCRIBE handshake, then verify instant Pub/Sub wakeup
    if (!subscriber.subscribed) {
      await new Promise((resolve) => subscriber.once("connected", resolve));
      await new Promise((resolve) => setTimeout(resolve, 60));
    }

    const curSeq = runtime.eventSeq;
    const waitPromise = runtime.waitForEvent({ sinceSeq: curSeq, projectDir: projDir, timeoutMs: 5000 });
    setTimeout(() => {
      probe.command("PUBLISH", `${pfx}events:monitor`, "refresh").catch(() => {});
    }, 50);

    const wakeRes = await waitPromise;
    assert.equal(wakeRes.changed, true);
    assert.ok(wakeRes.eventSeq > curSeq);
    assert.equal(wakeRes.snapshot.redisConnected, true);

    // Keepalive timeout returns changed=false cleanly
    const timeoutRes = await runtime.waitForEvent({
      sinceSeq: runtime.eventSeq,
      projectDir: projDir,
      timeoutMs: 80,
    });
    assert.equal(timeoutRes.changed, false);
    assert.equal(timeoutRes.eventSeq, runtime.eventSeq);
  } finally {
    runtime.close();
    const cleaner = new RedisClient({ redisUrl: probe.redisUrl, prefix: pfx });
    try {
      await cleaner.command(
        "DEL",
        `${pfx}agents`,
        `${pfx}agent:worker-agy`,
        `${pfx}agent:worker-stale`,
        `${pfx}listener:worker-agy`,
        `${pfx}strands`,
        `${pfx}strand:task-live-1`,
        `${pfx}strand:task-live-older`,
        `${pfx}strand:task-tmp-canonical`,
        `${pfx}strand:task-tmp-private-var`
      );
    } catch {
      // Ignore cleanup errors.
    } finally {
      cleaner.close();
    }
    fs.rmSync(tmpHome, { recursive: true, force: true });
    fs.rmSync(projDir, { recursive: true, force: true });
    fs.rmSync(tmpScope, { recursive: true, force: true });
  }
});

test("collectDashboardSnapshot degrades gracefully when Redis is unreachable and filters/sorts strands", async () => {
  assert.equal(isTempWorkspacePath(os.tmpdir()), true);
  assert.equal(isTempWorkspacePath("/var/folders/aa/bb/T/vine-repo"), true);
  assert.equal(isTempWorkspacePath("/private/var/folders/aa/bb/T/vine-repo"), true);
  assert.equal(isTempWorkspacePath("/tmp/vine-repo"), true);
  assert.equal(isTempWorkspacePath("/private/tmp/vine-repo"), true);
  assert.equal(isTempWorkspacePath("/tmp-real-repo/garden"), false);
  assert.equal(isTempWorkspacePath(REPO_ROOT), false);
  assert.equal(isTempWorkspacePath(""), false);

  const mockClient = {
    evalScript: async () =>
      JSON.stringify({
        now: 1700000500,
        agents: [],
        strands: [
          {
            id: "tmp-var-folders",
            task_id: "tmp-var-folders",
            canonical_repo: "/var/folders/xx/123/T/vine-fixture",
            strand_path: "/Users/example/workspaces/vine/tmp-var-folders",
            state: "WOVEN",
            created_at: 999,
            updated_at: 999,
          },
          {
            id: "tmp-private-tmp",
            task_id: "tmp-private-tmp",
            canonical_repo: "/Users/example/Development/vine",
            strand_path: "/private/tmp/vine-strand",
            state: "ACTIVE",
            created_at: 998,
            updated_at: 998,
          },
          {
            id: "tmp-os-tmpdir",
            task_id: "tmp-os-tmpdir",
            canonical_repo: path.join(os.tmpdir(), "vine-unit-test-repo"),
            strand_path: "",
            state: "WOVEN",
            created_at: 997,
            updated_at: 997,
          },
          {
            id: "task-oldest",
            task_id: "task-oldest",
            canonical_repo: REPO_ROOT,
            strand_path: path.join(REPO_ROOT, "..", "workspaces", "garden", "task-oldest", "garden"),
            state: "ACTIVE",
            created_at: 50,
            updated_at: 150,
          },
          {
            id: "task-created-only",
            task_id: "task-created-only",
            canonical_repo: REPO_ROOT,
            strand_path: path.join(REPO_ROOT, "..", "workspaces", "garden", "task-created-only", "garden"),
            state: "SUBMITTED",
            created_at: 200,
            updated_at: 0,
          },
          {
            id: "task-newest",
            task_id: "task-newest",
            canonical_repo: REPO_ROOT,
            strand_path: path.join(REPO_ROOT, "..", "workspaces", "garden", "task-newest", "garden"),
            state: "WOVEN",
            created_at: 100,
            updated_at: 300,
          },
        ],
      }),
  };

  const filteredSnap = await collectDashboardSnapshot({
    projectDir: REPO_ROOT,
    redisClient: mockClient,
  });
  assert.equal(filteredSnap.redisConnected, true);
  assert.deepEqual(
    filteredSnap.strands.map((s) => s.task_id),
    ["task-newest", "task-created-only", "task-oldest"]
  );
  assert.equal(filteredSnap.summary.strandCount, 3);
  assert.equal(filteredSnap.summary.activeStrandCount, 2);

  const failingClient = new RedisClient({
    redisUrl: "redis://127.0.0.1:65432",
    connectTimeoutMs: 300,
    commandTimeoutMs: 300,
  });
  try {
    const snap = await collectDashboardSnapshot({
      projectDir: REPO_ROOT,
      redisClient: failingClient,
    });
    assert.equal(snap.redisConnected, false);
    assert.equal(snap.warnings.length, 1);
    assert.ok(snap.warnings[0].includes("Redis unavailable"));
    assert.deepEqual(snap.workers, []);
    assert.deepEqual(snap.strands, []);
  } finally {
    failingClient.close();
  }
});

test("live stdio JSON-RPC lifecycle, SEP-1865 metadata, dashboard invariants, and path-jailed reader", async () => {
  const pid = process.pid;
  const fixtureScope = `/tmp/vine-test-${pid}`;
  const fixtureTaskDir = path.join(fixtureScope, "task-alpha");
  const fixtureGatePath = path.join(fixtureTaskDir, "gate-latest.md");
  const fixtureEscapeLink = path.join(fixtureTaskDir, "escape.md");
  const projDir = fs.mkdtempSync(path.join(os.tmpdir(), "garden-rpc-proj-"));
  fs.mkdirSync(fixtureTaskDir, { recursive: true });
  fs.writeFileSync(fixtureGatePath, "# Gate Report\n\nAll checks passed.\n", "utf8");
  fs.symlinkSync("/etc/passwd", fixtureEscapeLink);

  fs.mkdirSync(path.join(projDir, ".garden", "seeds"), { recursive: true });
  const seedPath = path.join(projDir, ".garden", "seeds", "s1.toml");
  fs.writeFileSync(seedPath, 'id = "s1"\ntitle = "S1"\nstatus = "SOWN"\n', "utf8");
  const roadmapPath = path.join(projDir, "ROADMAP.md");
  fs.writeFileSync(roadmapPath, "# Roadmap\n", "utf8");
  const oversizedPath = path.join(fixtureTaskDir, "audit-round-99.md");
  fs.writeFileSync(oversizedPath, "x".repeat(2 * 1024 * 1024 + 64), "utf8");

  const child = spawn(process.execPath, [SERVER_PATH], {
    cwd: REPO_ROOT,
    env: { ...process.env, RHIZO_REDIS_URL: "redis://127.0.0.1:65432" },
    stdio: ["pipe", "pipe", "pipe"],
  });
  let stderr = "";
  child.stderr.on("data", (chunk) => {
    stderr += chunk.toString("utf8");
  });

  const client = new StdioJsonRpcClient(child);

  try {
    const initRes = await client.request("initialize", {
      protocolVersion: "2025-11-25",
      capabilities: {},
      clientInfo: { name: "test-client", version: "1.0.0" },
    });
    assert.deepEqual(initRes.result, {
      protocolVersion: "2025-11-25",
      capabilities: { tools: {}, resources: {} },
      serverInfo: { name: "garden", version: SERVER_VERSION },
    });

    client.notify("notifications/initialized", {});
    const pingRes = await client.request("ping");
    assert.deepEqual(pingRes.result, {});

    const toolsRes = await client.request("tools/list");
    assert.equal(toolsRes.result.tools.length, 8 + AGENT_TOOL_DEFINITIONS.length);
    const byName = Object.fromEntries(toolsRes.result.tools.map((t) => [t.name, t]));

    assert.equal(byName.garden_dashboard.title, "Garden Dashboard");
    assert.deepEqual(byName.garden_dashboard._meta, {
      ui: { resourceUri: APP_RESOURCE_URI },
      "com.google.antigravity/ui": {
        entrypoints: [
          { type: "aux_pane", title: "Garden" },
          { type: "global", title: "Garden" },
        ],
      },
    });
    for (const appTool of [
      "garden_refresh_state",
      "garden_wait_event",
      "garden_read_report",
      "garden_close_worker",
      "garden_send_message",
      "garden_prune_strand",
      "garden_dlq_action",
    ]) {
      assert.deepEqual(byName[appTool]._meta, { ui: { visibility: ["app"] } });
    }

    const resList = await client.request("resources/list");
    assert.equal(resList.result.resources[0].name, "Garden Dashboard");

    const resRead = await client.request("resources/read", { uri: APP_RESOURCE_URI });
    const htmlEntry = resRead.result.contents[0];
    assert.equal(htmlEntry.uri, APP_RESOURCE_URI);
    assert.equal(htmlEntry.mimeType, APP_MIME_TYPE);
    assert.ok(htmlEntry.text.includes("Garden Dashboard"));
    assert.equal(htmlEntry.text.includes("Garden Triad"), false);
    assert.equal(htmlEntry.text.includes("Auto-refresh"), false);
    assert.equal(htmlEntry.text.includes("innerHTML"), false);
    assert.equal(htmlEntry.text.includes("localStorage"), false);
    assert.equal(htmlEntry.text.includes("vine_approve"), false);
    assert.equal(htmlEntry.text.includes("vine_weave"), false);
    assert.equal(htmlEntry.text.includes("garden_approve"), false);
    assert.equal(htmlEntry.text.includes("garden_weave"), false);
    assert.equal(/>(\s*)(Approve|Weave)(\s*)</.test(htmlEntry.text), false);

    const dashRes = await client.request("tools/call", {
      name: "garden_dashboard",
      arguments: { projectDir: projDir },
    });
    assert.equal(dashRes.result.isError, undefined);
    assert.equal(dashRes.result.structuredContent.redisConnected, false);
    assert.equal(dashRes.result.structuredContent.queueItemCount, 0);
    assert.deepEqual(dashRes.result.structuredContent.queues, []);
    assert.equal(dashRes.result.structuredContent.summary.openSeedCount, 1);
    assert.ok(Array.isArray(dashRes.result.structuredContent.journal));
    assert.equal(typeof dashRes.result.structuredContent.journalCount, "number");

    const waitRes = await client.request("tools/call", {
      name: "garden_wait_event",
      arguments: { sinceSeq: 999999, projectDir: projDir, timeoutMs: 20 },
    });
    assert.equal(waitRes.result.isError, undefined);
    assert.equal(waitRes.result.structuredContent.changed, false);

    // Positive controls for garden_read_report
    for (const okPath of [fixtureGatePath, seedPath, roadmapPath]) {
      const okRes = await client.request("tools/call", {
        name: "garden_read_report",
        arguments: { path: okPath, projectDir: projDir },
      });
      assert.equal(okRes.result.isError, undefined, `Expected read ok for ${okPath}`);
    }

    // Negative controls: outside path, traversal path, symlink escape, missing file, non-doc project file, > 2 MiB file
    for (const badPath of [
      "/etc/passwd",
      `/tmp/vine-test-${pid}/../secret.md`,
      fixtureEscapeLink,
      path.join(fixtureTaskDir, "missing.md"),
      path.join(projDir, "package.json"),
      oversizedPath,
    ]) {
      const badRes = await client.request("tools/call", {
        name: "garden_read_report",
        arguments: { path: badPath, projectDir: projDir },
      });
      assert.equal(badRes.result.isError, true, `Expected isError=true for ${badPath}`);
    }

    // Read-only JSON resources/read endpoints mirror tools/call structured payloads
    const stateUri = `ui://garden/state?${new URLSearchParams({ projectDir: projDir }).toString()}`;
    const stateRes = await client.request("resources/read", { uri: stateUri });
    assert.equal(stateRes.error, undefined);
    assert.equal(stateRes.result.contents[0].uri, stateUri);
    assert.equal(stateRes.result.contents[0].mimeType, "application/json");
    const stateJson = JSON.parse(stateRes.result.contents[0].text);
    assert.equal(stateJson.redisConnected, false);
    assert.equal(stateJson.projectDir, dashRes.result.structuredContent.projectDir);
    assert.equal(stateJson.summary.openSeedCount, dashRes.result.structuredContent.summary.openSeedCount);

    const eventsUri = `ui://garden/events?${new URLSearchParams({
      sinceSeq: "999999",
      timeoutMs: "20",
      projectDir: projDir,
    }).toString()}`;
    const eventsRes = await client.request("resources/read", { uri: eventsUri });
    assert.equal(eventsRes.error, undefined);
    assert.equal(eventsRes.result.contents[0].uri, eventsUri);
    assert.equal(eventsRes.result.contents[0].mimeType, "application/json");
    assert.deepEqual(JSON.parse(eventsRes.result.contents[0].text), waitRes.result.structuredContent);

    const reportUri = `ui://garden/report?${new URLSearchParams({
      path: fixtureGatePath,
      projectDir: projDir,
    }).toString()}`;
    const reportRes = await client.request("resources/read", { uri: reportUri });
    assert.equal(reportRes.error, undefined);
    assert.equal(reportRes.result.contents[0].uri, reportUri);
    assert.equal(reportRes.result.contents[0].mimeType, "application/json");
    const reportJson = JSON.parse(reportRes.result.contents[0].text);
    assert.equal(reportJson.name, "gate-latest.md");
    assert.equal(reportJson.content, "# Gate Report\n\nAll checks passed.\n");

    // Negative controls for resources/read
    const unknownRes = await client.request("resources/read", { uri: "ui://garden/unknown" });
    assert.equal(unknownRes.error.code, -32002);

    const wrongHostRes = await client.request("resources/read", { uri: "ui://other/state" });
    assert.equal(wrongHostRes.error.code, -32002);

    const jailRes = await client.request("resources/read", {
      uri: `ui://garden/report?${new URLSearchParams({ path: "/etc/passwd", projectDir: projDir }).toString()}`,
    });
    assert.equal(jailRes.error.code, -32002);

    const missingPathRes = await client.request("resources/read", { uri: "ui://garden/report" });
    assert.equal(missingPathRes.error.code, -32602);

    // Verify ui://garden/events clamps timeoutMs to 0..7500 (default 7500) without affecting tools/call
    const waitCalls = [];
    const spyRuntime = {
      waitForEvent: async (opts) => {
        waitCalls.push(opts);
        return { changed: false, eventSeq: opts.sinceSeq };
      },
    };
    const clampedRes = await handleJsonRpcMessage(
      { jsonrpc: "2.0", id: 201, method: "resources/read", params: { uri: "ui://garden/events?sinceSeq=5&timeoutMs=20000" } },
      { runtime: spyRuntime }
    );
    assert.equal(clampedRes.error, undefined);
    assert.equal(waitCalls[0].sinceSeq, 5);
    assert.equal(waitCalls[0].timeoutMs, 7500);

    const defaultRes = await handleJsonRpcMessage(
      { jsonrpc: "2.0", id: 202, method: "resources/read", params: { uri: "ui://garden/events?sinceSeq=7" } },
      { runtime: spyRuntime }
    );
    assert.equal(defaultRes.error, undefined);
    assert.equal(waitCalls[1].timeoutMs, 7500);

    const zeroRes = await handleJsonRpcMessage(
      { jsonrpc: "2.0", id: 203, method: "resources/read", params: { uri: "ui://garden/events?sinceSeq=0&timeoutMs=0" } },
      { runtime: spyRuntime }
    );
    assert.equal(zeroRes.error, undefined);
    assert.equal(waitCalls[2].timeoutMs, 0);

    const toolWaitRes = await handleJsonRpcMessage(
      { jsonrpc: "2.0", id: 204, method: "tools/call", params: { name: "garden_wait_event", arguments: { sinceSeq: 0, timeoutMs: 20000 } } },
      { runtime: spyRuntime }
    );
    assert.equal(toolWaitRes.error, undefined);
    assert.equal(waitCalls[3].timeoutMs, 20000);
  } finally {
    const exitCode = await client.close();
    fs.rmSync(fixtureScope, { recursive: true, force: true });
    fs.rmSync(projDir, { recursive: true, force: true });
    assert.equal(exitCode, 0, `Unexpected stderr: ${stderr}`);
  }
});

test("isAllowedReportPath enforces canonical /tmp/vine-*, /tmp/garden-*, and projectDoc/seed jails", () => {
  assert.equal(isAllowedReportPath("/tmp/vine-garden/task-1/gate-latest.md"), true);
  assert.equal(isAllowedReportPath("/tmp/garden-proj/audit-round-1.md"), true);
  assert.equal(isAllowedReportPath("/tmp/vine-garden/../secret.md"), false);
  assert.equal(isAllowedReportPath("/etc/passwd"), false);
  assert.equal(isAllowedReportPath("relative/gate-latest.md"), false);
  assert.equal(isAllowedReportPath("/tmp/other-dir/gate-latest.md"), false);
  assert.equal(isAllowedReportPath("/tmp/vine-"), false);
  assert.equal(isAllowedReportPath(""), false);
});

test("handleJsonRpcMessage ignores notifications and returns -32601 on unknown methods", async () => {
  const notif = await handleJsonRpcMessage({ jsonrpc: "2.0", method: "notifications/initialized" });
  assert.equal(notif, null);

  const unknown = await handleJsonRpcMessage({ jsonrpc: "2.0", id: 9, method: "nope/unknown" });
  assert.deepEqual(unknown, {
    jsonrpc: "2.0",
    id: 9,
    error: { code: -32601, message: "Method not found: nope/unknown" },
  });
});

test("plugin manifest, MCP config, SVG logo, and bundled skills match Antigravity contract", () => {
  const pkg = JSON.parse(fs.readFileSync(path.join(REPO_ROOT, "package.json"), "utf8"));
  assert.deepEqual(pkg.bin, { garden: "bin/run.js", "garden-mcp": "bin/garden-mcp.js" });
  assert.equal(pkg.dependencies, undefined);
  const manifest = JSON.parse(fs.readFileSync(path.join(PLUGIN_DIR, "plugin.json"), "utf8"));
  const allowedKeys = new Set([
    "name",
    "displayName",
    "description",
    "version",
    "author",
    "homepage",
    "repository",
    "logo",
    "suggestedPrompts",
    "disabled",
  ]);
  for (const key of Object.keys(manifest)) {
    assert.ok(allowedKeys.has(key), `Unexpected plugin.json top-level field: ${key}`);
  }
  assert.equal(manifest.name, "garden");
  assert.equal(manifest.displayName, "Garden");
  assert.equal(manifest.version, pkg.version);
  assert.equal(manifest.logo, "assets/logo.svg");
  assert.equal(manifest.suggestedPrompts.length, 3);

  const svg = fs.readFileSync(path.join(PLUGIN_DIR, manifest.logo), "utf8");
  assert.ok(svg.includes('viewBox="0 0 128 128"'));

  const mcpConfig = JSON.parse(fs.readFileSync(path.join(PLUGIN_DIR, "mcp_config.json"), "utf8"));
  assert.deepEqual(mcpConfig, {
    mcpServers: {
      garden: {
        command: "node",
        args: ["${PLUGIN_ROOT}/mcp/server.mjs"],
      },
    },
  });

  assert.equal(TOOL_DEFINITIONS.length, 8 + AGENT_TOOL_DEFINITIONS.length);
  const skillsRoot = path.join(PLUGIN_DIR, "skills");
  for (const requiredSkill of ["garden", "frame-problem", "altitude-check", "prune-changeset", "rhizo", "vine"]) {
    const skillMd = path.join(skillsRoot, requiredSkill, "SKILL.md");
    assert.ok(fs.existsSync(skillMd), `Missing bundled skill: ${skillMd}`);
    assert.equal(fs.lstatSync(skillMd).isSymbolicLink(), false);
  }
});

test("readJournalEntries parses JSONL newest-first, tolerates malformed lines, enriches URIs, and surfaces in snapshot", async () => {
  const tmpRoot = fs.mkdtempSync(path.join(os.tmpdir(), "garden-journal-mcp-"));
  const homeDir = path.join(tmpRoot, "home");
  const projDir = path.join(tmpRoot, "proj");
  const tmpScope = `/tmp/vine-journal-test-${process.pid}`;
  const gateReport = path.join(tmpScope, "task-j2", "gate-latest.md");
  fs.mkdirSync(path.dirname(gateReport), { recursive: true });
  fs.writeFileSync(gateReport, "# Gate OK\n", "utf8");

  const convId = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
  const brainTranscript = path.join(homeDir, ".gemini", "antigravity", "brain", convId, ".system_generated", "logs", "transcript.jsonl");
  fs.mkdirSync(path.dirname(brainTranscript), { recursive: true });
  fs.writeFileSync(brainTranscript, '{"ok":true}\n', "utf8");

  const directTranscript = path.join(tmpRoot, "direct-transcript.jsonl");
  fs.writeFileSync(directTranscript, '{"direct":true}\n', "utf8");

  fs.mkdirSync(path.join(projDir, ".garden", "seeds"), { recursive: true });
  const seedFile = path.join(projDir, ".garden", "seeds", "seed-j1.toml");
  fs.writeFileSync(seedFile, 'id = "seed-j1"\ntitle = "Seed J1"\nstatus = "SOWN"\n', "utf8");

  const journalPath = path.join(tmpRoot, "journal.jsonl");
  assert.deepEqual(readJournalEntries({ journalPath, projectDir: projDir, homeDir }), []);

  const rows = [
    JSON.stringify({
      ts: "2026-12-10T01:00:00Z",
      epoch: 1700000010,
      event: "seed_planted",
      source: "garden",
      project: "garden",
      seed_id: "seed-j1",
      agent: "garden-a",
      conversation_id: convId,
      summary: "Planted seed-j1",
    }),
    "{malformed json line",
    JSON.stringify([1, 2, 3]),
    JSON.stringify({
      ts: "2026-12-11T02:00:00Z",
      epoch: 1700000200,
      event: "gate_passed",
      source: "vine",
      project: "garden",
      task_id: "task-j2",
      agent: "garden-b",
      auditor: "garden-aud",
      transcript_path: directTranscript,
      summary: "Gate passed",
      details: {
        gate_report_path: gateReport,
        trace_url: "http://127.0.0.1:8080/session/abc",
      },
    }),
    JSON.stringify({
      ts: "2026-12-11T02:00:00Z",
      epoch: 1700000200,
      event: "audit_approved",
      source: "vine",
      project: "garden",
      task_id: "task-j2",
      agent: "garden-b",
      auditor: "garden-aud",
      summary: "Approved same-second tie-break",
      details: {
        audit_report_path: "/nonexistent/missing-audit.md",
        trace_url: "javascript:alert(1)",
      },
    }),
  ];
  fs.writeFileSync(journalPath, `${rows.join("\n")}\n`, "utf8");

  try {
    const entries = readJournalEntries({ journalPath, projectDir: projDir, homeDir });
    assert.equal(entries.length, 3);
    assert.deepEqual(
      entries.map((e) => e.event),
      ["audit_approved", "gate_passed", "seed_planted"]
    );

    const [auditEntry, gateEntry, plantEntry] = entries;
    assert.equal(auditEntry.reportUri, "");
    assert.equal(auditEntry.traceUrl, "");
    assert.equal(gateEntry.transcriptUri, pathToFileURL(fs.realpathSync(directTranscript)).href);
    assert.equal(gateEntry.reportUri, pathToFileURL(fs.realpathSync(gateReport)).href);
    assert.equal(gateEntry.traceUrl, "http://127.0.0.1:8080/session/abc");
    assert.equal(plantEntry.transcriptUri, pathToFileURL(fs.realpathSync(brainTranscript)).href);
    assert.equal(plantEntry.seedFileUri, pathToFileURL(fs.realpathSync(seedFile)).href);
    assert.equal(plantEntry.traceUrl, "");

    // Strict localhost-only trace_url allowlist positive & negative controls
    assert.equal(
      validateLocalhostTraceUrl("http://127.0.0.1:8080/session/abc"),
      "http://127.0.0.1:8080/session/abc"
    );
    assert.equal(
      validateLocalhostTraceUrl("http://localhost:3000/trace"),
      "http://localhost:3000/trace"
    );
    assert.equal(
      validateLocalhostTraceUrl("http://127.0.0.1/trace"),
      "http://127.0.0.1/trace"
    );
    for (const badTraceUrl of [
      "",
      "not-a-url",
      "javascript:alert(1)",
      "https://evil.com/trace",
      "https://127.0.0.1:8080/trace",
      "http://127.0.0.1.evil.com/x",
      "http://0.0.0.0:8080/x",
      "http://user:pass@127.0.0.1:8080/x",
      "file:///etc/passwd",
      "data:text/html,<script>alert(1)</script>",
      "http://127.0.0.1:0/trace",
    ]) {
      assert.equal(validateLocalhostTraceUrl(badTraceUrl), "", `Expected rejection for '${badTraceUrl}'`);
    }

    const capped = readJournalEntries({ journalPath, projectDir: projDir, homeDir, limit: 2 });
    assert.equal(capped.length, 2);

    assert.equal(isAllowedReportPath(journalPath, { journalPath, homeDir }), true);
    assert.equal(isAllowedReportPath(brainTranscript, { journalPath, homeDir }), true);

    const snap = await collectDashboardSnapshot({
      projectDir: projDir,
      homeDir,
      journalPath,
      redisClient: { evalScript: async () => JSON.stringify({ now: 1700000300, agents: [], strands: [] }) },
    });
    assert.equal(snap.journalCount, 3);
    assert.equal(snap.summary.journalCount, 3);
    assert.equal(snap.journal.length, 3);
  } finally {
    fs.rmSync(tmpRoot, { recursive: true, force: true });
    fs.rmSync(tmpScope, { recursive: true, force: true });
  }
});

test("write action tools enforce strict validation, strand protection, execFile invocation, and queue summary", async () => {
  const execCalls = [];
  const stubExecFile = async (cmd, args) => {
    execCalls.push({ cmd, args });
    return { stdout: "ok", stderr: "" };
  };

  // 1. garden_close_worker validation & execution
  for (const badAgent of ["", "-bad", "bad agent", "a;rm -rf", "x".repeat(129)]) {
    const res = await handleJsonRpcMessage(
      { jsonrpc: "2.0", id: 1, method: "tools/call", params: { name: "garden_close_worker", arguments: { agent: badAgent } } },
      { execFile: stubExecFile }
    );
    assert.equal(res.result.isError, true, `Expected error for agent '${badAgent}'`);
  }
  const closeOk = await handleJsonRpcMessage(
    { jsonrpc: "2.0", id: 2, method: "tools/call", params: { name: "garden_close_worker", arguments: { agent: "garden-oak" } } },
    { execFile: stubExecFile }
  );
  assert.equal(closeOk.result.isError, undefined);
  assert.deepEqual(closeOk.result.structuredContent, { ok: true, agent: "garden-oak", output: "ok" });
  assert.deepEqual(execCalls[0], { cmd: "rhizo", args: ["close", "garden-oak"] });

  // 2. garden_send_message validation & execution
  for (const badArgs of [
    { target: "", body: "hi" },
    { target: "@bad space", body: "hi" },
    { target: "garden-oak", body: "   " },
    { target: "garden-oak", body: "x".repeat(4001) },
    { target: "garden-oak", subject: "x".repeat(201), body: "hi" },
  ]) {
    const res = await handleJsonRpcMessage(
      { jsonrpc: "2.0", id: 3, method: "tools/call", params: { name: "garden_send_message", arguments: badArgs } },
      { execFile: stubExecFile }
    );
    assert.equal(res.result.isError, true);
  }
  const sendOk = await handleJsonRpcMessage(
    {
      jsonrpc: "2.0",
      id: 4,
      method: "tools/call",
      params: { name: "garden_send_message", arguments: { target: "@garden", body: "Status check" } },
    },
    { execFile: stubExecFile }
  );
  assert.equal(sendOk.result.isError, undefined);
  assert.equal(sendOk.result.structuredContent.ok, true);
  assert.equal(execCalls[1].cmd, "rhizo");
  assert.deepEqual(execCalls[1].args.slice(0, 7), [
    "send", "--to", "@garden", "--subject", "Dashboard Message", "--body", "Status check",
  ]);

  // 3. garden_prune_strand refuses SUBMITTED / AUDIT_RATIFIED / active-on-disk, allows orphaned
  const activeDir = fs.mkdtempSync(path.join(os.tmpdir(), "garden-active-strand-"));
  const mockStrands = [
    { id: "t-sub", task_id: "t-sub", state: "SUBMITTED", strand_path: "/nonexistent/sub", canonical_repo: REPO_ROOT },
    { id: "t-rat", task_id: "t-rat", state: "RATIFIED", status: "AUDIT_RATIFIED", strand_path: "/nonexistent/rat", canonical_repo: REPO_ROOT },
    { id: "t-act", task_id: "t-act", state: "PROVISIONED", strand_path: activeDir, canonical_repo: REPO_ROOT },
    { id: "t-orp", task_id: "t-orp", state: "PROVISIONED", strand_path: "/nonexistent/orp", canonical_repo: REPO_ROOT },
  ];
  const mockRedis = {
    evalScript: async (lua) => {
      if (lua.includes("prune_for_prefix")) {
        return JSON.stringify({ ok: true, status: "OK", id: "t-orp", action: "pruned" });
      }
      return JSON.stringify({
        now: 1700000000,
        agents: [],
        strands: mockStrands,
        queues: [{ queue: "garden:tasks", pending: 2, inflight: 1, dlq: 0, dlq_items: [] }],
      });
    },
  };
  try {
    for (const blockedId of ["t-sub", "t-rat", "t-act"]) {
      const res = await handleJsonRpcMessage(
        { jsonrpc: "2.0", id: 5, method: "tools/call", params: { name: "garden_prune_strand", arguments: { taskId: blockedId } } },
        { projectDir: REPO_ROOT, redisClient: mockRedis }
      );
      assert.equal(res.result.isError, true, `Expected prune refusal for ${blockedId}`);
    }
    const pruneOrphan = await handleJsonRpcMessage(
      { jsonrpc: "2.0", id: 6, method: "tools/call", params: { name: "garden_prune_strand", arguments: { taskId: "t-orp" } } },
      { projectDir: REPO_ROOT, redisClient: mockRedis }
    );
    assert.equal(pruneOrphan.result.isError, undefined);
    assert.equal(pruneOrphan.result.structuredContent.ok, true);

    // 4. garden_dlq_action validation & garden_dashboard Queues summary line when queueItemCount > 0
    const badDlq = await handleJsonRpcMessage(
      { jsonrpc: "2.0", id: 7, method: "tools/call", params: { name: "garden_dlq_action", arguments: { queue: "bad queue", taskId: "1", action: "nuke" } } },
      { projectDir: REPO_ROOT, redisClient: mockRedis }
    );
    assert.equal(badDlq.result.isError, true);

    const qDash = await handleJsonRpcMessage(
      { jsonrpc: "2.0", id: 8, method: "tools/call", params: { name: "garden_dashboard", arguments: { projectDir: REPO_ROOT } } },
      { projectDir: REPO_ROOT, redisClient: mockRedis }
    );
    assert.equal(qDash.result.structuredContent.queueItemCount, 3);
    assert.ok(qDash.result.content[0].text.includes("Queues:  3 items (1 queues)"));
  } finally {
    fs.rmSync(activeDir, { recursive: true, force: true });
  }
});

test("agent MCP tools expose 16 model-visible Rhizo/Garden/Vine tools, validate inputs, and invoke exact CLI flags", async () => {
  const expectedTools = [
    "rhizo_who",
    "rhizo_send",
    "rhizo_inbox",
    "rhizo_enqueue",
    "rhizo_status",
    "rhizo_blackboard_get",
    "rhizo_blackboard_set",
    "garden_status",
    "garden_plant",
    "garden_roadmap",
    "garden_germinate_status",
    "garden_doctor",
    "garden_launch",
    "garden_teardown",
    "vine_status",
    "vine_audit_inspect",
  ];
  assert.equal(AGENT_TOOL_DEFINITIONS.length, 16);
  const byName = Object.fromEntries(AGENT_TOOL_DEFINITIONS.map((t) => [t.name, t]));
  for (const name of expectedTools) {
    assert.ok(byName[name], `Missing agent tool definition: ${name}`);
    assert.equal(byName[name]._meta?.ui?.visibility, undefined, `${name} must be model-visible`);
  }
  for (const forbidden of ["nuke", "reset", "weave", "prune"]) {
    assert.equal(
      AGENT_TOOL_DEFINITIONS.some((t) => t.name.includes(forbidden)),
      false,
      `Forbidden destructive tool pattern found: ${forbidden}`
    );
  }

  // Verify bundled script vs PATH fallback resolution
  const bundledGarden = resolveCliCommand("garden", ["status", "--json"]);
  assert.equal(bundledGarden.command, process.execPath);
  assert.ok(bundledGarden.args[0].endsWith(path.join("bin", "run.js")));
  assert.deepEqual(bundledGarden.args.slice(1), ["status", "--json"]);

  const fallbackVine = resolveCliCommand("vine", ["list", "--json"], { existsSync: () => false });
  assert.equal(fallbackVine.command, "vine");
  assert.deepEqual(fallbackVine.args, ["list", "--json"]);

  // Mocked CLI invocation checks across all 14 tools
  const calls = [];
  const mockExecCli = async (cli, args, opts) => {
    calls.push({ cli, args, opts });
    if (cli === "rhizo" && args[0] === "ping") {
      return { stdout: '{"status":"ok","reply":"PONG"}', stderr: "" };
    }
    if (cli === "rhizo" && args[0] === "who") {
      return { stdout: '[{"agent":"garden-tern","status":"ACTIVE"}]', stderr: "" };
    }
    if (cli === "rhizo" && args[0] === "inbox") {
      return { stdout: '[{"id":"m1","subject":"hi"}]', stderr: "" };
    }
    if (cli === "rhizo" && args[0] === "blackboard" && args[1] === "get") {
      return { stdout: '{"phase":"green"}', stderr: "" };
    }
    if (cli === "garden" || cli === "vine") {
      return { stdout: '{"ok":true}', stderr: "" };
    }
    return { stdout: "OK", stderr: "" };
  };

  const env = {
    ...process.env,
    RHIZO_REDIS_URL: "redis://10.0.0.2:6379",
    REDIS_URL: "redis://10.0.0.2:6379",
    RHIZO_REDIS_PREFIX: "custom:",
    GARDEN_MCP_AGENT_NAME: "openwebui-bridge",
  };
  const deps = { execCli: mockExecCli, env, projectDir: REPO_ROOT };
  const callTool = (name, args = {}) =>
    handleJsonRpcMessage(
      { jsonrpc: "2.0", id: 1, method: "tools/call", params: { name, arguments: args } },
      deps
    );

  // Rhizo tools
  const whoRes = await callTool("rhizo_who", { all: true, project: "garden" });
  assert.equal(whoRes.result.isError, undefined);
  assert.deepEqual(calls.at(-1).args, ["who", "--all", "--project", "garden", "--json"]);
  assert.equal(calls.at(-1).opts.env.RHIZO_REDIS_URL, "redis://10.0.0.2:6379");
  assert.equal(calls.at(-1).opts.env.RHIZO_REDIS_PREFIX, "custom:");

  const sendRes = await callTool("rhizo_send", {
    to: "@garden",
    subject: "Hello",
    body: "Status check",
    type: "query",
  });
  assert.equal(sendRes.result.structuredContent.from, "openwebui-bridge");
  assert.deepEqual(calls.at(-1).args, [
    "send",
    "--from",
    "openwebui-bridge",
    "--to",
    "@garden",
    "--type",
    "query",
    "--subject",
    "Hello",
    "--body",
    "Status check",
  ]);

  await callTool("rhizo_inbox", { agent: "garden-tern", limit: 5 });
  assert.deepEqual(calls.at(-1).args, ["inbox", "garden-tern", "--peek", "--json", "--limit", "5"]);

  await callTool("rhizo_inbox", { agent: "garden-tern", drain: true });
  assert.deepEqual(calls.at(-1).args, ["inbox", "garden-tern", "--drain", "--json"]);

  await callTool("rhizo_enqueue", {
    queue: "queue:garden:tasks",
    payload: "Build HTTP transport\nDetails here",
    tags: "mcp,http",
  });
  assert.deepEqual(calls.at(-1).args, [
    "enqueue",
    "queue:garden:tasks",
    "--from",
    "openwebui-bridge",
    "--subject",
    "Build HTTP transport",
    "--body",
    "Build HTTP transport\nDetails here",
    "--tags",
    "mcp,http",
  ]);

  const statusRes = await callTool("rhizo_status", {});
  assert.equal(statusRes.result.structuredContent.ok, true);
  assert.equal(statusRes.result.structuredContent.workerCount, 1);
  assert.equal(statusRes.result.structuredContent.ping.reply, "PONG");

  const bbGet = await callTool("rhizo_blackboard_get", { room: "sprint", key: "status" });
  assert.deepEqual(calls.at(-1).args, ["blackboard", "get", "sprint", "status"]);
  assert.deepEqual(bbGet.result.structuredContent.value, { phase: "green" });

  await callTool("rhizo_blackboard_set", { key: "status", value: '{"phase":"done"}' });
  assert.deepEqual(calls.at(-1).args, ["blackboard", "set", "default", "status", '{"phase":"done"}']);

  // Garden tools
  await callTool("garden_status", {});
  assert.deepEqual(calls.at(-1).args, ["status", "--project-dir", REPO_ROOT, "--json"]);

  await callTool("garden_plant", {
    description: "Add MCP HTTP bridge",
    season: "v0.3.0",
    sunlight: "high",
    tags: "mcp,openwebui",
    frameRef: "docs/frames/mcp-http.md",
    framePacket: "# Frame\n- Bridge",
    frameAuthority: "AUTONOMOUS_DEFAULT",
  });
  assert.deepEqual(calls.at(-1).args, [
    "plant",
    "--title",
    "Add MCP HTTP bridge",
    "--season",
    "v0.3.0",
    "--sunlight",
    "high",
    "--tags",
    "mcp,openwebui",
    "--frame-ref",
    "docs/frames/mcp-http.md",
    "--frame-packet=# Frame\n- Bridge",
    "--frame-authority",
    "AUTONOMOUS_DEFAULT",
    "--project-dir",
    REPO_ROOT,
    "--json",
  ]);

  await callTool("garden_plant", {
    description: "Bullet list packet seed",
    framePacket: "- Target: bullets\n- Invariant: keep leading dash",
  });
  assert.deepEqual(calls.at(-1).args, [
    "plant",
    "--title",
    "Bullet list packet seed",
    "--frame-packet=- Target: bullets\n- Invariant: keep leading dash",
    "--project-dir",
    REPO_ROOT,
    "--json",
  ]);

  await callTool("garden_plant", {
    description: "Doc typo fix",
    bypassFrame: true,
  });
  assert.deepEqual(calls.at(-1).args, [
    "plant",
    "--title",
    "Doc typo fix",
    "--bypass-frame",
    "--project-dir",
    REPO_ROOT,
    "--json",
  ]);

  await callTool("garden_roadmap", {});
  assert.deepEqual(calls.at(-1).args, ["plant", "--list", "--project-dir", REPO_ROOT, "--json"]);

  await callTool("garden_germinate_status", { seed: "seed-123" });
  assert.deepEqual(calls.at(-1).args, ["germinate", "status", "seed-123", "--project-dir", REPO_ROOT, "--json"]);

  await callTool("garden_doctor", {});
  assert.deepEqual(calls.at(-1).args, ["doctor", "--dir", REPO_ROOT, "--json"]);

  await callTool("garden_launch", {});
  assert.equal(calls.at(-1).cli, "garden");
  assert.deepEqual(calls.at(-1).args, ["launch", "--tmux", "--harness", "pi", "--project-dir", REPO_ROOT, "--json"]);
  assert.equal(calls.at(-1).opts.env.RHIZO_REDIS_URL, "redis://10.0.0.2:6379");

  await callTool("garden_launch", {
    harness: "pi",
    workers: 2,
    role: "implementer",
    taskId: "task-demo-1",
    provider: "anthropic",
    model: "claude-sonnet-4",
    tmuxSession: "garden-demo",
    oneShot: true,
    prompt: "Fix unit tests and exit.",
    idleTtlMinutes: 15,
    dryRun: true,
  });
  assert.deepEqual(calls.at(-1).args, [
    "launch",
    "--tmux",
    "--harness",
    "pi",
    "--workers",
    "2",
    "--role",
    "implementer",
    "--task",
    "task-demo-1",
    "--provider",
    "anthropic",
    "--model",
    "claude-sonnet-4",
    "--tmux-session",
    "garden-demo",
    "--one-shot",
    "--prompt",
    "Fix unit tests and exit.",
    "--dry-run",
    "--project-dir",
    REPO_ROOT,
    "--json",
  ]);
  assert.equal(calls.at(-1).opts.env.RHIZO_REDIS_URL, "redis://10.0.0.2:6379");

  await callTool("garden_launch", {
    workers: 1,
    role: "auditor",
    oneShot: true,
    dryRun: true,
  });
  assert.deepEqual(calls.at(-1).args, [
    "launch",
    "--tmux",
    "--harness",
    "pi",
    "--workers",
    "1",
    "--role",
    "auditor",
    "--one-shot",
    "--dry-run",
    "--project-dir",
    REPO_ROOT,
    "--json",
  ]);

  await callTool("garden_teardown", {
    agents: ["garden-worker-1", "garden-worker-2"],
    tmuxSession: "garden-demo",
    killTmux: true,
  });
  assert.equal(calls.at(-1).cli, "garden");
  assert.deepEqual(calls.at(-1).args, [
    "teardown",
    "--project-dir",
    REPO_ROOT,
    "--agent",
    "garden-worker-1",
    "--agent",
    "garden-worker-2",
    "--tmux-session",
    "garden-demo",
    "--kill-tmux",
    "--json",
  ]);
  assert.equal(calls.at(-1).opts.env.RHIZO_REDIS_URL, "redis://10.0.0.2:6379");

  await callTool("garden_teardown", { tmuxSession: "garden-demo" });
  assert.deepEqual(calls.at(-1).args, [
    "teardown",
    "--project-dir",
    REPO_ROOT,
    "--tmux-session",
    "garden-demo",
    "--json",
  ]);

  // Vine tools (read-only)
  await callTool("vine_status", {});
  assert.deepEqual(calls.at(-1).args, ["list", "--repo", REPO_ROOT, "--json"]);

  await callTool("vine_status", { taskId: "task-garden-openwebui-mcp" });
  assert.deepEqual(calls.at(-1).args, ["status", "task-garden-openwebui-mcp", "--json"]);

  await callTool("vine_audit_inspect", { taskId: "task-garden-openwebui-mcp", sinceLastReject: true });
  assert.deepEqual(calls.at(-1).args, [
    "audit",
    "inspect",
    "task-garden-openwebui-mcp",
    "--since-last-reject",
    "--json",
  ]);

  // Negative controls: option injection, NUL bytes, empty required args, invalid enums
  const callsBeforeInvalid = calls.length;
  const invalidCases = [
    ["rhizo_who", { project: "--all" }],
    ["rhizo_send", { to: "--help", subject: "x", body: "y" }],
    ["rhizo_send", { to: "worker", from: "-f", subject: "x", body: "y" }],
    ["rhizo_send", { to: "worker", subject: "bad\0subj", body: "y" }],
    ["rhizo_send", { to: "worker", subject: "ok", body: "   " }],
    ["rhizo_inbox", { agent: "--drain" }],
    ["rhizo_inbox", { agent: "worker", limit: 0 }],
    ["rhizo_enqueue", { queue: "-q", payload: "hello" }],
    ["rhizo_enqueue", { queue: "q1", payload: "" }],
    ["rhizo_blackboard_get", { key: "--delete" }],
    ["rhizo_blackboard_set", { room: "-r", key: "k", value: "v" }],
    ["garden_plant", { description: "  " }],
    ["garden_plant", { description: "ok", sunlight: "nuclear" }],
    ["garden_plant", { description: "ok", frameAuthority: "INVALID" }],
    ["garden_plant", { description: "ok", frameRef: "--inject" }],
    ["garden_plant", { description: "ok", bypassFrame: "yes" }],
    ["garden_germinate_status", { seed: "--force" }],
    ["garden_launch", { harness: "bash" }],
    ["garden_launch", { workers: 0 }],
    ["garden_launch", { workers: 9 }],
    ["garden_launch", { workers: 2.5 }],
    ["garden_launch", { role: "admin" }],
    ["garden_launch", { role: 42 }],
    ["garden_launch", { taskId: "--inject" }],
    ["garden_launch", { provider: "--provider" }],
    ["garden_launch", { model: "-m" }],
    ["garden_launch", { model: "bad\0model" }],
    ["garden_launch", { tmuxSession: "-s" }],
    ["garden_launch", { oneShot: "yes" }],
    ["garden_launch", { prompt: "   " }],
    ["garden_launch", { prompt: "bad\0prompt" }],
    ["garden_launch", { idleTtlMinutes: -1 }],
    ["garden_launch", { idleTtlMinutes: 1441 }],
    ["garden_launch", { idleTtlMinutes: 12.5 }],
    ["garden_launch", { idleTtlMinutes: "15" }],
    ["garden_launch", { dryRun: "yes" }],
    ["garden_teardown", { agents: ["--all"] }],
    ["garden_teardown", { tmuxSession: "--kill" }],
    ["garden_teardown", { killTmux: "true" }],
    ["vine_status", { taskId: "--prune" }],
    ["vine_audit_inspect", { taskId: "-x" }],
    ["garden_status", { projectDir: "/tmp/bad\0dir" }],
  ];
  for (const [name, badArgs] of invalidCases) {
    const res = await callTool(name, badArgs);
    assert.equal(res.result.isError, true, `Expected validation failure for ${name}(${JSON.stringify(badArgs)})`);
  }
  assert.equal(calls.length, callsBeforeInvalid, "Invalid inputs must never invoke CLI");
});

test("Streamable HTTP MCP transport handles /healthz, /mcp JSON & SSE, notifications, DELETE, GET 405, Bearer auth, 413, and 400", async () => {
  // CLI option parsing checks
  const defaults = parseCliOptions([], {});
  assert.deepEqual(defaults, {
    transport: "stdio",
    host: "127.0.0.1",
    port: 3100,
    authToken: "",
  });
  const fromEnv = parseCliOptions([], {
    GARDEN_MCP_TRANSPORT: "http",
    GARDEN_MCP_HOST: "0.0.0.0",
    PORT: "4123",
    MCP_AUTH_TOKEN: "env-secret",
  });
  assert.deepEqual(fromEnv, {
    transport: "http",
    host: "0.0.0.0",
    port: 4123,
    authToken: "env-secret",
  });
  const fromFlags = parseCliOptions(["--http", "--host", "127.0.0.1", "--port=4500", "--auth-token", "cli-secret"], {});
  assert.deepEqual(fromFlags, {
    transport: "http",
    host: "127.0.0.1",
    port: 4500,
    authToken: "cli-secret",
  });

  // Bearer token constant-time verification
  assert.equal(verifyBearerToken("Bearer top-secret", "top-secret"), true);
  assert.equal(verifyBearerToken("Bearer wrong-secret", "top-secret"), false);
  assert.equal(verifyBearerToken("Basic dXNlcjpwYXNz", "top-secret"), false);
  assert.equal(verifyBearerToken(undefined, "top-secret"), false);
  assert.equal(verifyBearerToken(undefined, ""), true);

  const authToken = "test-bearer-token-12345";
  const handle = await startHttpServer({
    handleRequest: (msg) => handleJsonRpcMessage(msg, {}),
    version: SERVER_VERSION,
    host: "127.0.0.1",
    port: 0,
    authToken,
    maxBodyBytes: 2048,
  });

  const baseUrl = `http://127.0.0.1:${handle.port}`;
  const authHeaders = {
    Authorization: `Bearer ${authToken}`,
    "Content-Type": "application/json",
  };

  try {
    // 1. GET /healthz is unauthenticated 200 OK
    const healthRes = await fetch(`${baseUrl}/healthz`);
    assert.equal(healthRes.status, 200);
    assert.deepEqual(await healthRes.json(), {
      status: "ok",
      server: "garden-mcp",
      version: SERVER_VERSION,
      transport: "streamable-http",
    });

    // 2. Bearer auth rejects missing/wrong token on /mcp
    const unauthRes = await fetch(`${baseUrl}/mcp`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ jsonrpc: "2.0", id: 1, method: "ping" }),
    });
    assert.equal(unauthRes.status, 401);

    const wrongAuthRes = await fetch(`${baseUrl}/mcp`, {
      method: "POST",
      headers: { Authorization: "Bearer nope", "Content-Type": "application/json" },
      body: JSON.stringify({ jsonrpc: "2.0", id: 1, method: "ping" }),
    });
    assert.equal(wrongAuthRes.status, 401);

    // 3. POST /mcp JSON single request + generated Mcp-Session-Id + tools/list
    const initRes = await fetch(`${baseUrl}/mcp`, {
      method: "POST",
      headers: authHeaders,
      body: JSON.stringify({
        jsonrpc: "2.0",
        id: 1,
        method: "initialize",
        params: { protocolVersion: "2025-03-26" },
      }),
    });
    assert.equal(initRes.status, 200);
    const sessionId = initRes.headers.get("mcp-session-id");
    assert.ok(sessionId && sessionId.length >= 16);
    const initJson = await initRes.json();
    assert.equal(initJson.result.serverInfo.name, "garden");

    // 4. POST /mcp batch array + echoed Mcp-Session-Id
    const batchRes = await fetch(`${baseUrl}/mcp`, {
      method: "POST",
      headers: { ...authHeaders, "Mcp-Session-Id": sessionId },
      body: JSON.stringify([
        { jsonrpc: "2.0", id: 2, method: "ping" },
        { jsonrpc: "2.0", id: 3, method: "tools/list" },
      ]),
    });
    assert.equal(batchRes.status, 200);
    assert.equal(batchRes.headers.get("mcp-session-id"), sessionId);
    const batchJson = await batchRes.json();
    assert.equal(Array.isArray(batchJson), true);
    assert.equal(batchJson.length, 2);
    assert.equal(batchJson[1].result.tools.length, 8 + AGENT_TOOL_DEFINITIONS.length);

    // 5. POST /mcp with Accept: text/event-stream returns SSE
    const sseRes = await fetch(`${baseUrl}/mcp`, {
      method: "POST",
      headers: { ...authHeaders, Accept: "text/event-stream" },
      body: JSON.stringify({ jsonrpc: "2.0", id: 4, method: "ping" }),
    });
    assert.equal(sseRes.status, 200);
    assert.ok(sseRes.headers.get("content-type")?.startsWith("text/event-stream"));
    const sseText = await sseRes.text();
    assert.ok(sseText.startsWith("event: message\ndata: "));
    assert.ok(sseText.endsWith("\n\n"));
    const dataLine = sseText.split("\n").find((l) => l.startsWith("data: "));
    assert.deepEqual(JSON.parse(dataLine.slice("data: ".length)), {
      jsonrpc: "2.0",
      id: 4,
      result: {},
    });

    // 6. POST /mcp notification returns 202 Accepted
    const notifRes = await fetch(`${baseUrl}/mcp`, {
      method: "POST",
      headers: authHeaders,
      body: JSON.stringify({ jsonrpc: "2.0", method: "notifications/initialized", params: {} }),
    });
    assert.equal(notifRes.status, 202);
    assert.equal(await notifRes.text(), "");

    // 7. DELETE /mcp returns 204 No Content
    const delRes = await fetch(`${baseUrl}/mcp`, {
      method: "DELETE",
      headers: { Authorization: `Bearer ${authToken}`, "Mcp-Session-Id": sessionId },
    });
    assert.equal(delRes.status, 204);
    assert.equal(delRes.headers.get("mcp-session-id"), sessionId);

    // 8. GET /mcp returns 405 Method Not Allowed with Allow: POST, DELETE
    const getRes = await fetch(`${baseUrl}/mcp`, {
      method: "GET",
      headers: { Authorization: `Bearer ${authToken}` },
    });
    assert.equal(getRes.status, 405);
    assert.equal(getRes.headers.get("allow"), "POST, DELETE");

    // 9. Bad JSON -> 400 Bad Request
    const badJsonRes = await fetch(`${baseUrl}/mcp`, {
      method: "POST",
      headers: authHeaders,
      body: "{not-json",
    });
    assert.equal(badJsonRes.status, 400);

    // 10. Empty batch -> 400 Bad Request
    const emptyBatchRes = await fetch(`${baseUrl}/mcp`, {
      method: "POST",
      headers: authHeaders,
      body: "[]",
    });
    assert.equal(emptyBatchRes.status, 400);

    // 11. Oversized body -> 413 Payload Too Large
    const bigRes = await fetch(`${baseUrl}/mcp`, {
      method: "POST",
      headers: authHeaders,
      body: JSON.stringify({ jsonrpc: "2.0", id: 9, method: "ping", params: { pad: "x".repeat(3000) } }),
    });
    assert.equal(bigRes.status, 413);
  } finally {
    await handle.close();
  }
});

test("workerReaper reaps idle/exited sessions, respects busy/grace/TTL=0/who-failure, and wires with garden_launch & garden_teardown", async () => {
  // 1. parseIdleTtlMinutes edge cases
  assert.equal(parseIdleTtlMinutes(undefined), DEFAULT_WORKER_IDLE_TTL_MINUTES);
  assert.equal(parseIdleTtlMinutes(""), DEFAULT_WORKER_IDLE_TTL_MINUTES);
  assert.equal(parseIdleTtlMinutes("0"), 0);
  assert.equal(parseIdleTtlMinutes(0), 0);
  assert.equal(parseIdleTtlMinutes("15"), 15);
  assert.equal(parseIdleTtlMinutes("-5"), DEFAULT_WORKER_IDLE_TTL_MINUTES);
  assert.equal(parseIdleTtlMinutes("not-a-number"), DEFAULT_WORKER_IDLE_TTL_MINUTES);

  // 2. Idle worker reaped after ttlMs; busy worker refreshes activity; bootGraceMs protects exited workers; TTL=0 disables TTL reaping; failed rhizo who does not falsely mark exited
  let now = 1_000_000;
  const cliLog = [];
  const logs = [];
  let whoBehavior = () => ({ stdout: "[]" });

  const reaper = createWorkerReaper({
    env: { GARDEN_WORKER_IDLE_TTL_MINUTES: "10" },
    nowFn: () => now,
    bootGraceMs: 60_000,
    logger: (line) => logs.push(line),
    runCli: async (cli, args, opts) => {
      cliLog.push({ cli, args, opts });
      if (cli === "rhizo" && args[0] === "who") {
        return whoBehavior();
      }
      return { stdout: JSON.stringify({ ok: true }) };
    },
  });

  // Empty sweep must not invoke any CLI commands
  const emptySweep = await reaper.sweep();
  assert.deepEqual(emptySweep, { checked: 0, reaped: [] });
  assert.equal(cliLog.length, 0);

  // Case A: Idle worker reaped after ttlMs (10 min = 600_000ms)
  reaper.registerLaunch({
    tmuxSession: "garden-idle",
    projectDir: "/repo/idle",
    workers: ["worker-idle-1"],
    harness: "pi",
  });
  whoBehavior = () => ({
    stdout: JSON.stringify([{ agent: "worker-idle-1", status: "IDLE" }]),
  });
  now += 599_999;
  assert.deepEqual(await reaper.sweep(), { checked: 1, reaped: [] });
  now += 1;
  const idleRes = await reaper.sweep();
  assert.deepEqual(idleRes, {
    checked: 1,
    reaped: [{ tmuxSession: "garden-idle", reason: "idle_ttl" }],
  });
  assert.equal(reaper.getTrackedSessions().length, 0);
  const idleTeardown = cliLog.find((c) => c.cli === "garden" && c.args[0] === "teardown");
  assert.deepEqual(idleTeardown.args, [
    "teardown",
    "--project-dir",
    "/repo/idle",
    "--tmux-session",
    "garden-idle",
    "--kill-tmux",
    "--agent",
    "worker-idle-1",
    "--json",
  ]);
  assert.match(logs.at(-1), /Reaped worker session garden-idle \(reason: idle_ttl\)/);

  // Case B (Negative control): Busy worker refreshes lastActivityAtMs and is NOT reaped at ttlMs
  // Tests live rhizo who --all --json shape with BOTH status ("ACTIVE") and state ("BUSY" / "BUSY (MSG_123)")
  reaper.registerLaunch({
    tmuxSession: "garden-busy",
    projectDir: "/repo/busy",
    workers: ["worker-busy-1"],
    harness: "pi",
    idleTtlMinutes: 5,
  });
  whoBehavior = () => ({
    stdout: JSON.stringify([{ agent: "worker-busy-1", status: "ACTIVE", state: "BUSY" }]),
  });
  now += 300_000; // exactly 5 min, but state=BUSY refreshes lastActivityAtMs to `now`
  assert.deepEqual(await reaper.sweep(), { checked: 1, reaped: [] });
  assert.equal(reaper.getTrackedSessions().length, 1);
  // Also verify "BUSY (MSG_123)" token parsing
  whoBehavior = () => ({
    stdout: JSON.stringify([{ agent: "worker-busy-1", status: "ACTIVE", state: "BUSY (MSG_123)" }]),
  });
  now += 300_000;
  assert.deepEqual(await reaper.sweep(), { checked: 1, reaped: [] });
  assert.equal(reaper.getTrackedSessions().length, 1);
  // Switch to IDLE: still not reaped until another 5 min elapse
  whoBehavior = () => ({
    stdout: JSON.stringify([{ agent: "worker-busy-1", status: "ACTIVE", state: "IDLE" }]),
  });
  now += 299_999;
  assert.deepEqual(await reaper.sweep(), { checked: 1, reaped: [] });
  now += 1;
  assert.deepEqual(await reaper.sweep(), {
    checked: 1,
    reaped: [{ tmuxSession: "garden-busy", reason: "idle_ttl" }],
  });

  // Case C: Exited/missing workers NOT reaped during bootGraceMs (negative control), ARE reaped after bootGraceMs
  reaper.registerLaunch({
    tmuxSession: "garden-exited",
    projectDir: "/repo/exited",
    workers: ["worker-exit-1"],
    harness: "pi",
  });
  whoBehavior = () => ({ stdout: "[]" });
  now += 59_999;
  assert.deepEqual(await reaper.sweep(), { checked: 1, reaped: [] });
  now += 1;
  assert.deepEqual(await reaper.sweep(), {
    checked: 1,
    reaped: [{ tmuxSession: "garden-exited", reason: "workers_exited" }],
  });

  // Case D (Negative control): GARDEN_WORKER_IDLE_TTL_MINUTES=0 disables TTL reaping
  const zeroTtlReaper = createWorkerReaper({
    env: { GARDEN_WORKER_IDLE_TTL_MINUTES: "0" },
    nowFn: () => now,
    bootGraceMs: 60_000,
    logger: () => {},
    runCli: async (cli) =>
      cli === "rhizo"
        ? { stdout: JSON.stringify([{ agent: "worker-forever", status: "IDLE" }]) }
        : { stdout: "{}" },
  });
  zeroTtlReaper.registerLaunch({
    tmuxSession: "garden-forever",
    projectDir: "/repo/forever",
    workers: ["worker-forever"],
  });
  now += 24 * 60 * 60 * 1000;
  assert.deepEqual(await zeroTtlReaper.sweep(), { checked: 1, reaped: [] });
  assert.equal(zeroTtlReaper.getTrackedSessions().length, 1);

  // Case E (Negative control): Failed rhizo who does NOT falsely mark workers as exited
  reaper.registerLaunch({
    tmuxSession: "garden-who-fail",
    projectDir: "/repo/whofail",
    workers: ["worker-wf-1"],
    idleTtlMinutes: 30,
  });
  whoBehavior = () => {
    throw new Error("redis unavailable");
  };
  now += 120_000; // past bootGraceMs, well under 30 min TTL
  assert.deepEqual(await reaper.sweep(), { checked: 1, reaped: [] });
  assert.equal(reaper.getTrackedSessions().length, 1);

  // 3. MCP wiring: garden_launch registers non-dryRun launches (not dryRun), garden_teardown unregisters
  const wiredReaper = createWorkerReaper({
    env: { GARDEN_WORKER_IDLE_TTL_MINUTES: "20" },
    nowFn: () => now,
    logger: () => {},
    runCli: async () => ({ stdout: "{}" }),
  });
  const mcpDeps = {
    projectDir: REPO_ROOT,
    workerReaper: wiredReaper,
    execCli: async (cli, args) => {
      if (cli === "garden" && args[0] === "launch") {
        return {
          stdout: JSON.stringify({
            tmux_session: "garden-wired",
            tmux_spawned: ["garden-w1", "garden-w2"],
            one_shot: args.includes("--one-shot"),
          }),
          stderr: "",
        };
      }
      return { stdout: JSON.stringify({ ok: true }), stderr: "" };
    },
  };

  // dryRun: true must NOT register with workerReaper
  await handleJsonRpcMessage(
    {
      jsonrpc: "2.0",
      id: 101,
      method: "tools/call",
      params: { name: "garden_launch", arguments: { tmuxSession: "garden-wired", dryRun: true } },
    },
    mcpDeps
  );
  assert.equal(wiredReaper.getTrackedSessions().length, 0);

  // Live launch registers and surfaces idle_ttl_minutes
  const liveLaunch = await handleJsonRpcMessage(
    {
      jsonrpc: "2.0",
      id: 102,
      method: "tools/call",
      params: {
        name: "garden_launch",
        arguments: { tmuxSession: "garden-wired", oneShot: true, idleTtlMinutes: 12 },
      },
    },
    mcpDeps
  );
  assert.equal(liveLaunch.result.structuredContent.idle_ttl_minutes, 12);
  assert.equal(wiredReaper.getTrackedSessions().length, 1);
  assert.deepEqual(wiredReaper.getTrackedSessions()[0].workers, ["garden-w1", "garden-w2"]);

  // garden_teardown unregisters
  await handleJsonRpcMessage(
    {
      jsonrpc: "2.0",
      id: 103,
      method: "tools/call",
      params: { name: "garden_teardown", arguments: { tmuxSession: "garden-wired", killTmux: true } },
    },
    mcpDeps
  );
  assert.equal(wiredReaper.getTrackedSessions().length, 0);
});

test("multi-host safety: evaluateStrandPrunable, enrichWorker, ACL AUTH, and dashboard Host UI", async () => {
  const tmpHome = fs.mkdtempSync(path.join(os.tmpdir(), "garden-multihost-home-"));
  const convId = "99999999-8888-7777-6666-555555555555";
  const txDir = path.join(tmpHome, ".gemini", "antigravity", "brain", convId, ".system_generated", "logs");
  fs.mkdirSync(txDir, { recursive: true });
  const txFile = path.join(txDir, "transcript.jsonl");
  fs.writeFileSync(txFile, '{"ok":true}\n', "utf8");

  try {
    // 1. evaluateStrandPrunable must NEVER call existsSync for remote strands
    let existsCalls = 0;
    const spyExists = () => {
      existsCalls += 1;
      return false;
    };

    const remoteActive = evaluateStrandPrunable(
      { task_id: "t-rem-act", state: "WORKING", machine_id: "node-b", host: "node-b", strand_path: "/opt/bob/ws/t-rem-act" },
      { localMachineId: "node-a", localHost: "node-a", existsSync: spyExists }
    );
    assert.equal(remoteActive.prunable, false);
    assert.equal(remoteActive.isRemote, true);
    assert.equal(remoteActive.reason, "remote_active");
    assert.equal(existsCalls, 0);

    const remoteProtected = evaluateStrandPrunable(
      { task_id: "t-rem-sub", state: "SUBMITTED", machine_id: "node-b", strand_path: "/opt/bob/ws/t-rem-sub" },
      { localMachineId: "node-a", localHost: "node-a", existsSync: spyExists }
    );
    assert.equal(remoteProtected.prunable, false);
    assert.equal(remoteProtected.isRemote, true);
    assert.equal(existsCalls, 0);

    const remoteWoven = evaluateStrandPrunable(
      { task_id: "t-rem-wov", state: "WOVEN", machine_id: "node-b", strand_path: "/opt/bob/ws/t-rem-wov" },
      { localMachineId: "node-a", localHost: "node-a", existsSync: spyExists }
    );
    assert.equal(remoteWoven.prunable, true);
    assert.equal(remoteWoven.isRemote, true);
    assert.equal(existsCalls, 0);

    const localMissing = evaluateStrandPrunable(
      { task_id: "t-loc-miss", state: "PROVISIONED", machine_id: "node-a", strand_path: "/nonexistent/local" },
      { localMachineId: "node-a", localHost: "node-a", existsSync: spyExists }
    );
    assert.equal(localMissing.prunable, true);
    assert.equal(localMissing.isRemote, false);
    assert.equal(existsCalls, 1);

    // 2. handlePruneStrand refuses active remote strand and never removes a local path matching a remote strand's path
    let remoteExistsChecks = 0;
    const mockRedis = {
      evalScript: async (lua) => {
        if (lua.includes("prune_for_prefix")) {
          return JSON.stringify({ ok: true, status: "OK", id: "t-rem-woven-decoy", action: "pruned" });
        }
        return JSON.stringify({ now: 1700000000, agents: [], strands: [] });
      },
      command: async (cmd, key) => {
        if (cmd === "HGETALL" && String(key).endsWith("strand:t-rem-woven-decoy")) {
          return [
            "id", "t-rem-woven-decoy",
            "task_id", "t-rem-woven-decoy",
            "state", "WOVEN",
            "machine_id", "node-b",
            "host", "node-b",
            "strand_path", os.homedir(),
            "canonical_repo", REPO_ROOT,
          ];
        }
        return [];
      },
    };
    const pruneRes = await handleJsonRpcMessage(
      {
        jsonrpc: "2.0",
        id: 501,
        method: "tools/call",
        params: { name: "garden_prune_strand", arguments: { taskId: "t-rem-woven-decoy" } },
      },
      {
        projectDir: REPO_ROOT,
        redisClient: mockRedis,
        localMachineId: "node-a",
        localHost: "node-a",
        existsSync: () => {
          remoteExistsChecks += 1;
          return true;
        },
      }
    );
    assert.equal(pruneRes.result.isError, undefined);
    assert.equal(pruneRes.result.structuredContent.removedDir, false);
    assert.equal(remoteExistsChecks, 0);

    // 3. enrichWorker disables conversationUri & local transcript for remote workers
    const localW = enrichWorker(
      { agent: "w-local", harness: "antigravity", agy_conversation_id: convId, host: "node-a", machine_id: "node-a" },
      { homeDir: tmpHome, localMachineId: "node-a", localHost: "node-a" }
    );
    assert.equal(localW.isRemote, false);
    assert.equal(localW.conversationUri, `conversation://${convId}`);
    assert.equal(localW.transcriptUri, pathToFileURL(txFile).href);

    const remoteW = enrichWorker(
      { agent: "w-remote", harness: "antigravity", agy_conversation_id: convId, host: "node-b", machine_id: "node-b" },
      { homeDir: tmpHome, localMachineId: "node-a", localHost: "node-a" }
    );
    assert.equal(remoteW.isRemote, true);
    assert.equal(remoteW.conversationUri, "");
    assert.equal(remoteW.transcriptUri, "");

    // 4. ACL AUTH username password sent by both RedisClient and RedisSubscriber
    const { createServer } = await import("node:net");
    const tlsMod = await import("node:tls");
    const { execFileSync } = await import("node:child_process");
    const seenCmds = [];
    const activeSockets = new Set();
    const attachMockRedis = (sock) => {
      activeSockets.add(sock);
      sock.on("error", () => {});
      sock.once("close", () => activeSockets.delete(sock));
      const parser = new Resp2Parser();
      sock.on("data", (chunk) => {
        for (const frame of parser.push(chunk)) {
          seenCmds.push(frame);
          if (Array.isArray(frame) && frame[0] === "AUTH") {
            sock.write("+OK\r\n");
          } else if (Array.isArray(frame) && frame[0] === "PING") {
            sock.write("+PONG\r\n");
          } else if (Array.isArray(frame) && frame[0] === "PSUBSCRIBE") {
            sock.write(`*3\r\n$10\r\npsubscribe\r\n$${frame[1].length}\r\n${frame[1]}\r\n:1\r\n`);
          }
        }
      });
    };
    const srv = createServer(attachMockRedis);
    await new Promise((resolve) => srv.listen(0, "127.0.0.1", resolve));
    const port = srv.address().port;
    const aclUrl = `redis://clusteruser:clusterpass@127.0.0.1:${port}/0`;
    const cli = new RedisClient({ redisUrl: aclUrl });
    const sub = new RedisSubscriber({ redisUrl: aclUrl, patterns: ["rhizo:events:*"] });
    try {
      assert.equal(await cli.ping(), "PONG");
      await new Promise((resolve, reject) => {
        const t = setTimeout(() => reject(new Error("subscriber connect timeout")), 2000);
        sub.once("connected", () => {
          clearTimeout(t);
          resolve();
        });
        sub.once("error", (err) => {
          clearTimeout(t);
          reject(err);
        });
        sub.start();
      });
      const authCalls = seenCmds.filter((c) => Array.isArray(c) && c[0] === "AUTH");
      assert.equal(authCalls.length, 2);
      assert.deepEqual(authCalls[0], ["AUTH", "clusteruser", "clusterpass"]);
      assert.deepEqual(authCalls[1], ["AUTH", "clusteruser", "clusterpass"]);
    } finally {
      sub.close();
      cli.close();
      for (const s of activeSockets) s.destroy();
      await new Promise((resolve) => srv.close(resolve));
    }

    // 4b. rediss:// TLS handshake: untrusted cert rejected by default, CA & GARDEN_REDIS_TLS_INSECURE=1 succeed
    const certDir = fs.mkdtempSync(path.join(os.tmpdir(), "garden-tls-test-"));
    const tlsSockets = new Set();
    let tlsSrv = null;
    try {
      execFileSync("bash", [path.join(REPO_ROOT, "tests", "e2e_cluster", "gen-certs.sh"), certDir]);
      tlsSrv = tlsMod.createServer(
        {
          key: fs.readFileSync(path.join(certDir, "server.key")),
          cert: fs.readFileSync(path.join(certDir, "server.crt")),
        },
        (sock) => {
          tlsSockets.add(sock);
          sock.on("error", () => {});
          sock.once("close", () => tlsSockets.delete(sock));
          const parser = new Resp2Parser();
          sock.on("data", (chunk) => {
            for (const frame of parser.push(chunk)) {
              if (Array.isArray(frame) && frame[0] === "AUTH") sock.write("+OK\r\n");
              else if (Array.isArray(frame) && frame[0] === "PING") sock.write("+PONG\r\n");
            }
          });
        }
      );
      tlsSrv.on("tlsClientError", () => {});
      await new Promise((resolve) => tlsSrv.listen(0, "127.0.0.1", resolve));
      const tlsPort = tlsSrv.address().port;
      const tlsIpUrl = `rediss://clusteruser:clusterpass@127.0.0.1:${tlsPort}/0`;

      // Default rejectUnauthorized: true MUST reject self-signed cert
      const untrustedCli = new RedisClient({ redisUrl: tlsIpUrl, env: {} });
      try {
        await assert.rejects(() => untrustedCli.ping());
      } finally {
        untrustedCli.close();
      }

      // Trusted CA via GARDEN_REDIS_TLS_CA succeeds (IP literal -> no invalid SNI)
      const caCli = new RedisClient({
        redisUrl: tlsIpUrl,
        env: { GARDEN_REDIS_TLS_CA: path.join(certDir, "ca.crt") },
      });
      try {
        assert.equal(await caCli.ping(), "PONG");
      } finally {
        caCli.close();
      }

      // GARDEN_REDIS_TLS_INSECURE=1 parity succeeds without CA
      const insecureCli = new RedisClient({
        redisUrl: tlsIpUrl,
        env: { GARDEN_REDIS_TLS_INSECURE: "1" },
      });
      try {
        assert.equal(await insecureCli.ping(), "PONG");
      } finally {
        insecureCli.close();
      }
    } finally {
      for (const s of tlsSockets) s.destroy();
      if (tlsSrv) await new Promise((resolve) => tlsSrv.close(resolve));
      fs.rmSync(certDir, { recursive: true, force: true });
    }

    // 5. monitor.lua emits multi-host fields
    assert.ok(MONITOR_LUA.includes("machine_id = h[\"machine_id\"] or \"\""));
    assert.ok(MONITOR_LUA.includes("repo_id = h[\"repo_id\"] or \"\""));
    assert.ok(MONITOR_LUA.includes("host = h[\"host\"] or \"\""));
  } finally {
    fs.rmSync(tmpHome, { recursive: true, force: true });
  }
});

test("reports.mjs: Redis report reads, truncation metadata, param validation, and zero remote /tmp fallback", async () => {
  // 1. Parameter validation rejects traversal, slashes, whitespace, dot, empty
  for (const valid of ["task-alpha", "gate-latest.md", "audit-round-2.md", "t_1.2"]) {
    assert.equal(isValidRedisReportParam(valid), true);
  }
  for (const bad of ["", ".", "..", "../etc", "a/b", "a\\b", "has space", "a\tb", "a\0b", null, 123]) {
    assert.equal(isValidRedisReportParam(bad), false, `expected invalid for ${String(bad)}`);
  }
  assert.equal(
    buildRedisReportUri("task-1", "gate-latest.md"),
    "ui://garden/report?source=redis&taskId=task-1&name=gate-latest.md"
  );
  assert.equal(buildRedisReportUri("../bad", "gate-latest.md"), "");

  // 2. Valid Redis report read with truncation metadata across vine:/rhizo: prefixes
  const seenKeys = [];
  const mockRedis = {
    command: async (cmd, key) => {
      if (cmd !== "HGETALL") return null;
      seenKeys.push(key);
      if (key === "vine:strand_report:task-rem-1:audit-latest.md") {
        return [
          "content", "# Audit Report\nTruncated body",
          "sha256", "abc123",
          "bytes", "29",
          "orig_bytes", "4096",
          "truncated", "true",
          "head_commit", "deadbeef",
          "merge_tree_sha", "cafebabe",
          "audit_round", "2",
          "machine_id", "node-b",
          "written_at", "2026-12-27T10:00:00Z",
        ];
      }
      return [];
    },
  };
  const okRep = await readRedisReport(mockRedis, "task-rem-1", "audit-latest.md", ["rhizo:", "vine:"]);
  assert.equal(okRep.ok, true);
  assert.equal(okRep.source, "redis");
  assert.equal(okRep.truncated, true);
  assert.equal(okRep.bytes, 29);
  assert.equal(okRep.origBytes, 4096);
  assert.equal(okRep.sha256, "abc123");
  assert.equal(okRep.headCommit, "deadbeef");
  assert.equal(okRep.mergeTreeSha, "cafebabe");
  assert.equal(okRep.auditRound, "2");
  assert.equal(okRep.machineId, "node-b");
  assert.equal(okRep.writtenAt, "2026-12-27T10:00:00Z");
  assert.equal(okRep.reportUri, "ui://garden/report?source=redis&taskId=task-rem-1&name=audit-latest.md");
  assert.ok(seenKeys.includes("rhizo:strand_report:task-rem-1:audit-latest.md"));
  assert.ok(seenKeys.includes("vine:strand_report:task-rem-1:audit-latest.md"));

  // 2b. Prefix isolation: custom prefixes must NOT expand to vine: or rhizo:
  assert.deepEqual(buildCandidatePrefixes("isolated:"), ["isolated:"]);
  assert.deepEqual(buildCandidatePrefixes("rhizo:"), ["rhizo:", "vine:"]);
  assert.deepEqual(buildCandidatePrefixes("vine:"), ["vine:", "rhizo:"]);
  assert.deepEqual(buildCandidatePrefixes(undefined), ["vine:", "rhizo:"]);

  const isolatedReportKeys = [];
  const isolatedRes = await readRedisReport(
    {
      command: async (cmd, key) => {
        if (cmd === "HGETALL") isolatedReportKeys.push(key);
        return [];
      },
    },
    "task-iso",
    "gate-latest.md",
    "isolated:"
  );
  assert.equal(isolatedRes.ok, false);
  assert.equal(isolatedRes.code, "remote_report_unavailable");
  assert.deepEqual(isolatedReportKeys, ["isolated:strand_report:task-iso:gate-latest.md"]);

  // 3. Invalid params rejected via readRedisReport, tools/call, and resources/read
  const badParamRes = await readRedisReport(mockRedis, "../etc", "gate-latest.md", ["vine:"]);
  assert.equal(badParamRes.ok, false);
  assert.equal(badParamRes.code, "invalid_report_param");

  const rpcBad = await handleJsonRpcMessage(
    {
      jsonrpc: "2.0",
      id: 701,
      method: "resources/read",
      params: { uri: "ui://garden/report?source=redis&taskId=a%2Fb&name=gate-latest.md" },
    },
    { redisClient: mockRedis }
  );
  assert.equal(rpcBad.error.code, -32602);
  assert.equal(rpcBad.error.data.code, "invalid_report_param");

  // 4. Remote strand missing Redis report returns remote_report_unavailable and NEVER reads stale local /tmp/vine-*
  const staleScope = `/tmp/vine-stale-remote-${process.pid}`;
  const staleFile = path.join(staleScope, "task-rem-miss", "gate-latest.md");
  fs.mkdirSync(path.dirname(staleFile), { recursive: true });
  fs.writeFileSync(staleFile, "# STALE LOCAL REPORT", "utf8");
  try {
    const missRes = await resolveUnifiedReportRead(
      { source: "redis", taskId: "task-rem-miss", name: "gate-latest.md", path: staleFile },
      REPO_ROOT,
      { redisClient: mockRedis, readLocalReport: () => { throw new Error("must not touch local disk"); } }
    );
    assert.equal(missRes.ok, false);
    assert.equal(missRes.code, "remote_report_unavailable");

    const refuseLocalRes = await resolveUnifiedReportRead(
      { source: "local", path: staleFile, isRemote: true },
      REPO_ROOT,
      { readLocalReport: () => { throw new Error("must not touch local disk"); } }
    );
    assert.equal(refuseLocalRes.ok, false);
    assert.equal(refuseLocalRes.code, "remote_report_unavailable");

    // Snapshot never links local /tmp/vine-* onto a remote strand
    const snap = await collectDashboardSnapshot({
      projectDir: REPO_ROOT,
      localMachineId: "node-a",
      localHost: "node-a",
      tmpDirs: ["/tmp"],
      redisClient: {
        evalScript: async () => JSON.stringify({
          now: 1700000000,
          agents: [],
          strands: [{
            id: "task-rem-miss",
            task_id: "task-rem-miss",
            project: "garden",
            state: "SUBMITTED",
            host: "node-b",
            machine_id: "node-b",
            head_commit: "112233",
            remote_ref: "refs/remotes/origin/strand/task-rem-miss",
            audit_round: 1,
            redis_reports: ["audit-latest.md"],
          }],
        }),
        command: async () => [],
      },
    });
    assert.equal(snap.strands.length, 1);
    assert.equal(snap.strands[0].reports.length, 1);
    assert.equal(snap.strands[0].reports[0].source, "redis");
    assert.equal(snap.strands[0].reports[0].name, "audit-latest.md");
    assert.equal(snap.reports.some((r) => r.path === staleFile), false);

    // discoverRedisReportsForStrand skips invalid names
    const descs = discoverRedisReportsForStrand({
      task_id: "task-rem-1",
      project: "garden",
      redis_reports: ["gate-latest.md", "../bad", "audit-round-1.md", "gate-latest.md"],
      isRemote: true,
    });
    assert.deepEqual(descs.map((d) => d.name), ["audit-round-1.md", "gate-latest.md"]);
  } finally {
    fs.rmSync(staleScope, { recursive: true, force: true });
  }
});

test("journal.mjs: merges vine:journal and rhizo:journal with deduplication and offline-only local fallback", async () => {
  const shared = JSON.stringify({
    ts: "2026-12-27T09:00:00Z",
    epoch: 1700000100,
    event: "gate_passed",
    source: "vine",
    project: "garden",
    task_id: "t-dup",
    host: "node-b",
    summary: "Shared entry",
  });
  const vineOnly = JSON.stringify({
    ts: "2026-12-27T10:00:00Z",
    epoch: 1700000200,
    event: "audit_approved",
    source: "vine",
    project: "garden",
    task_id: "t-new",
    host: "node-b",
    summary: "Vine only",
  });
  const rhizoOnly = JSON.stringify({
    ts: "2026-12-27T08:00:00Z",
    epoch: 1700000050,
    event: "seed_planted",
    source: "garden",
    project: "garden",
    seed_id: "s-1",
    host: "node-a",
    summary: "Rhizo only",
  });

  const mergedClient = {
    command: async (cmd, key) => {
      if (cmd !== "XREVRANGE") return [];
      if (key === "vine:journal") {
        return [
          ["1700000200000-0", ["payload", vineOnly]],
          ["1700000100000-0", ["payload", shared]],
        ];
      }
      if (key === "rhizo:journal") {
        return [
          ["1700000100000-1", ["payload", shared]],
          ["1700000050000-0", ["payload", rhizoOnly]],
        ];
      }
      return [];
    },
  };

  let fallbackCalls = 0;
  const merged = await readRedisJournal(mergedClient, {
    prefixes: ["vine:", "rhizo:"],
    localFallbackFn: () => {
      fallbackCalls += 1;
      return [{ event: "local_only" }];
    },
  });
  assert.equal(merged.source, "redis");
  assert.equal(fallbackCalls, 0);
  assert.deepEqual(merged.entries.map((e) => e.event), ["audit_approved", "gate_passed", "seed_planted"]);

  // Empty Redis streams when Redis IS reachable must NOT fall back to local journal.jsonl
  const emptyClient = { command: async () => [] };
  const emptyRes = await readRedisJournal(emptyClient, {
    prefixes: ["vine:", "rhizo:"],
    localFallbackFn: () => {
      fallbackCalls += 1;
      return [{ event: "local_only" }];
    },
  });
  assert.equal(emptyRes.source, "redis");
  assert.equal(emptyRes.entries.length, 0);
  assert.equal(fallbackCalls, 0);

  // Offline / failing Redis DOES fall back with warning
  const downClient = { command: async () => { throw new Error("ECONNREFUSED"); } };
  const downRes = await readRedisJournal(downClient, {
    prefixes: ["vine:", "rhizo:"],
    localFallbackFn: () => {
      fallbackCalls += 1;
      return [{ event: "local_only" }];
    },
  });
  assert.equal(downRes.source, "local_fallback");
  assert.equal(fallbackCalls, 1);
  assert.equal(downRes.entries[0].event, "local_only");
  assert.match(downRes.warning || "", /fallback/i);

  // Prefix isolation: custom prefix must NOT query vine:journal or rhizo:journal
  const isoJournalKeys = [];
  const isoJournalRes = await readRedisJournal(
    {
      command: async (cmd, key) => {
        if (cmd === "XREVRANGE") isoJournalKeys.push(key);
        return [];
      },
    },
    { prefixes: "isolated:" }
  );
  assert.equal(isoJournalRes.source, "redis");
  assert.deepEqual(isoJournalKeys, ["isolated:journal"]);
});

test("monitor.lua projects Phase 2 strand report and git-ref fields", () => {
  for (const field of [
    "head_commit",
    "merge_tree_sha",
    "remote_name",
    "remote_ref",
    "remote_round_ref",
    "submit_round",
    "audit_round",
    "redis_reports",
    "strand_reports:",
  ]) {
    assert.ok(MONITOR_LUA.includes(field), `monitor.lua missing ${field}`);
  }
});

test("monitor.lua projects worker platform/capabilities, queue affinity/unmatched, host_agents, and isolates custom prefixes", async (t) => {
  const probe = new RedisClient({ redisUrl: "redis://127.0.0.1:6379", connectTimeoutMs: 500 });
  try {
    await probe.ping();
  } catch {
    probe.close();
    t.skip("Local Redis unavailable");
    return;
  }

  const pfx = `test_g_p3_${process.pid}_${Date.now()}:`;
  const leakPfx = `test_g_p3_leak_${process.pid}_${Date.now()}:`;
  const nowSec = Math.floor(Date.now() / 1000);
  try {
    await probe.command("SADD", `${pfx}active_agents`, "worker-a");
    await probe.command(
      "HSET",
      `${pfx}agent:worker-a`,
      "project",
      "garden",
      "state",
      "idle",
      "host",
      "mac-studio",
      "machine_id",
      "mid-mac",
      "os",
      "darwin",
      "arch",
      "arm64",
      "repo_id",
      "github.com/org/garden",
      "capabilities",
      "nim,node,metal",
      "tags",
      "garden,implementer",
      "last_seen",
      String(nowSec),
      "updated_at",
      String(nowSec)
    );
    await probe.command("SET", `${pfx}heartbeat:worker-a`, "1", "EX", "60");

    // Matching affinity item + unmatchable affinity item (real Rhizo envelope key: "requires")
    await probe.command(
      "RPUSH",
      `${pfx}queue:{garden:tasks}:affinity`,
      JSON.stringify({ id: "t-match", requires: { os: "darwin", capabilities: ["metal"] } }),
      JSON.stringify({ id: "t-unmatch", requires: { os: "linux", capabilities: ["cuda"] } })
    );

    // Host agent under isolated prefix
    await probe.command(
      "HSET",
      `${pfx}host_agent:mid-mac`,
      "host",
      "mac-studio",
      "machine_id",
      "mid-mac",
      "os",
      "darwin",
      "arch",
      "arm64",
      "capabilities",
      "nim,metal",
      "repos",
      JSON.stringify(["github.com/org/garden"]),
      "allow_remote_launch",
      "true",
      "agent_name",
      "host-mid-mac",
      "updated_at",
      String(nowSec)
    );

    // Canary host_agent under different prefix MUST NOT leak
    await probe.command(
      "HSET",
      `${leakPfx}host_agent:mid-leak`,
      "host",
      "leak-box",
      "machine_id",
      "mid-leak",
      "allow_remote_launch",
      "true",
      "agent_name",
      "host-mid-leak",
      "updated_at",
      String(nowSec)
    );

    const parsed = JSON.parse(await probe.evalScript(MONITOR_LUA, [], [pfx]));
    assert.equal(parsed.agents.length, 1);
    assert.equal(parsed.agents[0].os, "darwin");
    assert.equal(parsed.agents[0].arch, "arm64");
    assert.equal(parsed.agents[0].repo_id, "github.com/org/garden");
    assert.deepEqual(parsed.agents[0].capabilities, ["nim", "node", "metal"]);

    assert.equal(parsed.queues.length, 1);
    assert.equal(parsed.queues[0].queue, "garden:tasks");
    assert.equal(parsed.queues[0].affinity_pending, 2);
    assert.equal(parsed.queues[0].unmatched_affinity, 1);

    assert.equal(parsed.host_agents.length, 1);
    assert.equal(parsed.host_agents[0].machine_id, "mid-mac");
    assert.equal(parsed.host_agents[0].allow_remote_launch, true);
    assert.deepEqual(parsed.host_agents[0].repos, ["github.com/org/garden"]);
    assert.deepEqual(parsed.host_agents[0].capabilities, ["nim", "metal"]);

    const snap = await collectDashboardSnapshot({
      redisClient: probe,
      redisConfig: { prefix: pfx },
      readSeeds: () => [],
      readJournal: () => [],
    });
    assert.equal(snap.summary.hostAgentCount, 1);
    assert.equal(snap.summary.unmatchedAffinityCount, 1);
    assert.deepEqual(snap.workers[0].capabilities, ["nim", "node", "metal"]);
    assert.equal(snap.workers[0].os, "darwin");
    assert.equal(snap.workers[0].arch, "arm64");
  } finally {
    const keys = await probe.command("KEYS", `${pfx}*`);
    const leakKeys = await probe.command("KEYS", `${leakPfx}*`);
    const all = [...(Array.isArray(keys) ? keys : []), ...(Array.isArray(leakKeys) ? leakKeys : [])];
    if (all.length > 0) {
      await probe.command("DEL", ...all);
    }
    probe.close();
  }
});

test("remote-host.mjs: targetHost forwards --host and bypasses local worker-reaper tracking", async () => {
  assert.equal(validateTargetHost("node-b").ok, true);
  assert.equal(validateTargetHost("-bad").ok, false);
  assert.equal(validateTargetHost("bad host!").ok, false);

  const calls = [];
  const reaper = createWorkerReaper({
    runCli: async () => ({ stdout: "[]", stderr: "" }),
  });

  const deps = {
    workerReaper: reaper,
    execCli: async (cli, args) => {
      calls.push({ cli, args });
      return {
        stdout: JSON.stringify({
          ok: true,
          status: "LAUNCHED",
          tmux_session: "garden-remote",
          workers: [{ name: "remote-w1" }],
        }),
        stderr: "",
      };
    },
  };

  const launchRes = await handleAgentToolCall(
    "garden_launch",
    { harness: "pi", workers: 1, targetHost: "node-b" },
    deps
  );
  assert.equal(launchRes.isError, undefined);
  assert.equal(calls.length, 1);
  assert.equal(calls[0].cli, "garden");
  assert.ok(calls[0].args.includes("--host"));
  assert.equal(calls[0].args[calls[0].args.indexOf("--host") + 1], "node-b");
  assert.equal(launchRes.structuredContent.tracked_locally, false);
  assert.equal(reaper.getTrackedSessions().length, 0);

  // Local session stays tracked when remote teardown targets node-b
  reaper.registerLaunch({ tmuxSession: "garden-local", projectDir: "/tmp/local", workers: ["local-w1"] });
  const tdRes = await handleAgentToolCall(
    "garden_teardown",
    { agents: ["remote-w1"], targetHost: "node-b" },
    deps
  );
  assert.equal(tdRes.isError, undefined);
  assert.ok(calls[1].args.includes("--host"));
  assert.equal(calls[1].args[calls[1].args.indexOf("--host") + 1], "node-b");
  assert.equal(tdRes.structuredContent.tracked_locally, false);
  assert.equal(reaper.getTrackedSessions().length, 1);

  // Invalid targetHost fails closed without spawning CLI
  const badRes = await handleAgentToolCall(
    "garden_launch",
    { harness: "pi", targetHost: "--inject" },
    deps
  );
  assert.equal(badRes.isError, true);
  assert.equal(calls.length, 2);

  // Negative control: garden_plant must NOT invoke remote-host / --host forwarding
  const plantRes = await handleAgentToolCall(
    "garden_plant",
    { description: "Local seed", projectDir: "/tmp/local", targetHost: "node-b" },
    deps
  );
  assert.equal(plantRes.isError, undefined);
  assert.equal(calls.length, 3);
  assert.equal(calls[2].cli, "garden");
  assert.equal(calls[2].args[0], "plant");
  assert.equal(calls[2].args.includes("--host"), false);
});

test("dashboard.html exposes Platform, Capabilities, Affinity/UNMATCHABLE without innerHTML, localStorage, or Approve/Weave", () => {
  const html = fs.readFileSync(path.join(HERE, "dashboard.html"), "utf8");
  assert.ok(html.includes('label: "Platform"'));
  assert.ok(html.includes('label: "Capabilities"'));
  assert.ok(html.includes('label: "Affinity"'));
  assert.ok(html.includes("UNMATCHABLE"));
  assert.equal(html.includes("innerHTML"), false);
  assert.equal(html.includes("localStorage"), false);
  assert.equal(/>(\s*)(Approve|Weave)(\s*)</.test(html), false);
});
