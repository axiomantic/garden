import test from "node:test";
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import readline from "node:readline";
import { fileURLToPath } from "node:url";

import {
  APP_MIME_TYPE,
  APP_RESOURCE_URI,
  SERVER_VERSION,
  TOOL_DEFINITIONS,
  collectTriadSnapshot,
  handleJsonRpcMessage,
  isAllowedReportPath,
} from "./server.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const PLUGIN_DIR = path.resolve(HERE, "..");
const REPO_ROOT = path.resolve(PLUGIN_DIR, "..");
const SERVER_PATH = path.join(HERE, "server.mjs");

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

test("live stdio JSON-RPC lifecycle, SEP-1865 metadata, and path-jailed report reader", async () => {
  const pid = process.pid;
  const fixtureScope = `/tmp/vine-test-${pid}`;
  const fixtureTaskDir = path.join(fixtureScope, "task-alpha");
  const fixtureGatePath = path.join(fixtureTaskDir, "gate-latest.md");
  const fixtureEscapeLink = path.join(fixtureTaskDir, "escape.md");
  fs.mkdirSync(fixtureTaskDir, { recursive: true });
  fs.writeFileSync(fixtureGatePath, "# Gate Report\n\nAll checks passed.\n", "utf8");
  fs.symlinkSync("/etc/passwd", fixtureEscapeLink);

  const child = spawn(process.execPath, [SERVER_PATH], {
    cwd: REPO_ROOT,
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
      serverInfo: { name: "garden-triad", version: SERVER_VERSION },
    });

    client.notify("notifications/initialized", {});
    const pingRes = await client.request("ping");
    assert.deepEqual(pingRes.result, {});

    const toolsRes = await client.request("tools/list");
    assert.equal(toolsRes.result.tools.length, 3);
    const byName = Object.fromEntries(toolsRes.result.tools.map((t) => [t.name, t]));

    assert.deepEqual(byName.garden_dashboard._meta, {
      ui: { resourceUri: APP_RESOURCE_URI },
      "com.google.antigravity/ui": {
        entrypoints: [
          { type: "aux_pane", title: "Garden" },
          { type: "global", title: "Garden" },
        ],
      },
    });
    assert.deepEqual(byName.garden_refresh_state._meta, {
      ui: { visibility: ["app"] },
    });
    assert.deepEqual(byName.garden_read_report._meta, {
      ui: { visibility: ["app"] },
    });
    assert.deepEqual(byName.garden_read_report.inputSchema.required, ["path"]);

    const resList = await client.request("resources/list");
    assert.deepEqual(resList.result, {
      resources: [
        {
          uri: APP_RESOURCE_URI,
          name: "Garden Triad Dashboard",
          description:
            "Interactive SEP-1865 MCP App UI for Vine strands, Rhizo workers, Garden seeds, and Gate/Audit reports.",
          mimeType: APP_MIME_TYPE,
          _meta: { ui: { prefersBorder: false } },
        },
      ],
    });

    const resRead = await client.request("resources/read", { uri: APP_RESOURCE_URI });
    assert.equal(resRead.result.contents.length, 1);
    const htmlEntry = resRead.result.contents[0];
    assert.equal(htmlEntry.uri, APP_RESOURCE_URI);
    assert.equal(htmlEntry.mimeType, APP_MIME_TYPE);
    assert.deepEqual(htmlEntry._meta, { ui: { prefersBorder: false } });
    assert.ok(htmlEntry.text.includes("ui/initialize"));
    assert.ok(htmlEntry.text.includes("ui/notifications/initialized"));
    assert.ok(htmlEntry.text.includes("ui/notifications/tool-result"));
    assert.ok(htmlEntry.text.includes("garden_refresh_state"));
    assert.ok(htmlEntry.text.includes("garden_read_report"));
    assert.equal(/https?:\/\//i.test(htmlEntry.text), false);

    const dashRes = await client.request("tools/call", {
      name: "garden_dashboard",
      arguments: {},
    });
    assert.equal(dashRes.result.isError, undefined);
    assert.equal(dashRes.result.content[0].type, "text");
    assert.ok(dashRes.result.content[0].text.includes("Garden Triad Snapshot"));
    assert.equal(typeof dashRes.result.structuredContent.summary.strandCount, "number");
    assert.ok(Array.isArray(dashRes.result.structuredContent.reports));
    assert.ok(
      dashRes.result.structuredContent.reports.some(
        (r) => r.path === fs.realpathSync(fixtureGatePath) && r.taskId === "task-alpha"
      )
    );

    const refreshRes = await client.request("tools/call", {
      name: "garden_refresh_state",
      arguments: {},
    });
    assert.equal(refreshRes.result.isError, undefined);
    assert.equal(typeof refreshRes.result.structuredContent.generatedAt, "string");

    const reportOk = await client.request("tools/call", {
      name: "garden_read_report",
      arguments: { path: fixtureGatePath },
    });
    assert.equal(reportOk.result.isError, undefined);
    assert.equal(reportOk.result.structuredContent.content, "# Gate Report\n\nAll checks passed.\n");
    assert.equal(reportOk.result.content[0].text, "# Gate Report\n\nAll checks passed.\n");

    // Negative controls: outside path, traversal path, symlink escape, missing file
    for (const badPath of [
      "/etc/passwd",
      `/tmp/vine-test-${pid}/../secret.md`,
      fixtureEscapeLink,
      path.join(fixtureTaskDir, "missing.md"),
    ]) {
      const badRes = await client.request("tools/call", {
        name: "garden_read_report",
        arguments: { path: badPath },
      });
      assert.equal(badRes.result.isError, true, `Expected isError=true for ${badPath}`);
    }
  } finally {
    const exitCode = await client.close();
    fs.rmSync(fixtureScope, { recursive: true, force: true });
    assert.equal(exitCode, 0, `Unexpected stderr: ${stderr}`);
  }
});

test("collectTriadSnapshot correlates reports and handles missing/failing binaries gracefully", async () => {
  const pid = process.pid;
  const mockTmp = fs.mkdtempSync("/tmp/vine-unit-");
  const taskDir = path.join(mockTmp, "task-one");
  fs.mkdirSync(taskDir, { recursive: true });
  const gateFile = path.join(taskDir, "gate-latest.md");
  const auditFile = path.join(taskDir, "audit-latest.md");
  fs.writeFileSync(gateFile, "# Gate\n", "utf8");
  fs.writeFileSync(auditFile, "# Audit\n", "utf8");

  try {
    const okSnapshot = await collectTriadSnapshot({
      projectDir: REPO_ROOT,
      tmpDirs: [path.dirname(mockTmp)],
      runCommand: async (cmd) => {
        if (cmd === "vine") {
          return {
            ok: true,
            code: 0,
            stdout: JSON.stringify({
              project: "garden",
              strands: [{ task_id: "task-one", lifecycle_state: "SUBMITTED", author: "garden-savanna" }],
            }),
            stderr: "",
          };
        }
        if (cmd === "rhizo") {
          return {
            ok: true,
            code: 0,
            stdout: JSON.stringify([
              { agent: "garden-savanna", project: "garden", status: "ACTIVE", listener: "LISTENING" },
            ]),
            stderr: "",
          };
        }
        return {
          ok: true,
          code: 0,
          stdout: JSON.stringify([{ id: "seed-1", title: "Seed One", status: "SOWN" }]),
          stderr: "",
        };
      },
    });

    assert.deepEqual(okSnapshot.warnings, []);
    assert.equal(okSnapshot.summary.strandCount, 1);
    assert.equal(okSnapshot.summary.submittedStrandCount, 1);
    assert.equal(okSnapshot.summary.activeWorkerCount, 1);
    assert.equal(okSnapshot.summary.openSeedCount, 1);
    assert.equal(okSnapshot.strands[0].reports.length, 2);

    const errSnapshot = await collectTriadSnapshot({
      projectDir: REPO_ROOT,
      tmpDirs: [path.dirname(mockTmp)],
      runCommand: async (cmd) => {
        if (cmd === "vine") {
          return { ok: false, code: 1, stdout: "", stderr: "not found", errorCode: "ENOENT" };
        }
        if (cmd === "rhizo") {
          return { ok: false, code: 1, stdout: "", stderr: "Redis connection refused", errorCode: null };
        }
        return { ok: true, code: 0, stdout: "not-json", stderr: "", errorCode: null };
      },
    });

    assert.equal(errSnapshot.warnings.length, 3);
    assert.deepEqual(errSnapshot.strands, []);
    assert.deepEqual(errSnapshot.workers, []);
    assert.deepEqual(errSnapshot.seeds, []);
  } finally {
    fs.rmSync(mockTmp, { recursive: true, force: true });
  }
});

test("isAllowedReportPath enforces canonical /tmp/vine-* and /tmp/garden-* jail", () => {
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

test("plugin manifest, MCP config, SVG logo, and bundled Triad skills match Antigravity contract", () => {
  const pkg = JSON.parse(fs.readFileSync(path.join(REPO_ROOT, "package.json"), "utf8"));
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
  assert.equal(manifest.displayName, "Garden Triad");
  assert.equal(manifest.version, pkg.version);
  assert.equal(manifest.logo, "assets/logo.svg");
  assert.equal(manifest.suggestedPrompts.length, 3);

  const svg = fs.readFileSync(path.join(PLUGIN_DIR, manifest.logo), "utf8");
  assert.ok(svg.includes('viewBox="0 0 128 128"'));

  const mcpConfig = JSON.parse(fs.readFileSync(path.join(PLUGIN_DIR, "mcp_config.json"), "utf8"));
  assert.deepEqual(mcpConfig, {
    mcpServers: {
      "garden-triad": {
        command: "node",
        args: ["${PLUGIN_ROOT}/mcp/server.mjs"],
      },
    },
  });

  assert.equal(TOOL_DEFINITIONS.length, 3);
  const skillsRoot = path.join(PLUGIN_DIR, "skills");
  for (const requiredSkill of ["garden", "frame-problem", "altitude-check", "prune-changeset", "rhizo", "vine"]) {
    const skillMd = path.join(skillsRoot, requiredSkill, "SKILL.md");
    assert.ok(fs.existsSync(skillMd), `Missing bundled skill: ${skillMd}`);
    assert.equal(fs.lstatSync(skillMd).isSymbolicLink(), false);
  }
});
