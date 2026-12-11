#!/usr/bin/env node
import { execFile } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import readline from "node:readline";
import { fileURLToPath, pathToFileURL } from "node:url";

const MODULE_DIR = path.dirname(fileURLToPath(import.meta.url));
const PLUGIN_ROOT = path.resolve(MODULE_DIR, "..");
const DEFAULT_DASHBOARD_PATH = path.join(MODULE_DIR, "dashboard.html");

export const APP_RESOURCE_URI = "ui://garden/dashboard.html";
export const APP_MIME_TYPE = "text/html;profile=mcp-app";
const DEFAULT_PROTOCOL_VERSION = "2025-03-26";
const MAX_REPORT_BYTES = 2 * 1024 * 1024;
const DEFAULT_COMMAND_TIMEOUT_MS = 5000;

function readPluginVersion() {
  try {
    const raw = fs.readFileSync(path.join(PLUGIN_ROOT, "plugin.json"), "utf8");
    const parsed = JSON.parse(raw);
    if (typeof parsed?.version === "string" && parsed.version.trim()) {
      return parsed.version.trim();
    }
  } catch {
    // Fallback when running server standalone outside plugin directory.
  }
  return "0.2.39";
}

export const SERVER_VERSION = readPluginVersion();

export const TOOL_DEFINITIONS = [
  {
    name: "garden_dashboard",
    title: "Garden Triad Dashboard",
    description:
      "Inspect live Vine strands, Rhizo cluster workers, Garden seeds, and Gate/Audit Markdown reports in the Garden Triad dashboard.",
    inputSchema: {
      type: "object",
      properties: {
        projectDir: {
          type: "string",
          description:
            "Optional project directory to scope Garden seeds, Vine strands, and report correlation.",
        },
      },
      additionalProperties: false,
    },
    _meta: {
      ui: {
        resourceUri: APP_RESOURCE_URI,
      },
      "com.google.antigravity/ui": {
        entrypoints: [
          { type: "aux_pane", title: "Garden" },
          { type: "global", title: "Garden" },
        ],
      },
    },
  },
  {
    name: "garden_refresh_state",
    title: "Refresh Garden Triad State",
    description:
      "App-only live refresh of Vine strands, Rhizo workers, Garden seeds, and discovered Gate/Audit reports.",
    inputSchema: {
      type: "object",
      properties: {
        projectDir: {
          type: "string",
          description: "Optional project directory to scope refresh.",
        },
      },
      additionalProperties: false,
    },
    _meta: {
      ui: {
        visibility: ["app"],
      },
    },
  },
  {
    name: "garden_read_report",
    title: "Read Gate or Audit Report",
    description:
      "App-only reader for Gate and Audit Markdown reports under /tmp/vine-* or /tmp/garden-*.",
    inputSchema: {
      type: "object",
      properties: {
        path: {
          type: "string",
          description:
            "Absolute path to a report file inside /tmp/vine-* or /tmp/garden-*.",
        },
      },
      required: ["path"],
      additionalProperties: false,
    },
    _meta: {
      ui: {
        visibility: ["app"],
      },
    },
  },
];

const RESOURCE_DEFINITIONS = [
  {
    uri: APP_RESOURCE_URI,
    name: "Garden Triad Dashboard",
    description:
      "Interactive SEP-1865 MCP App UI for Vine strands, Rhizo workers, Garden seeds, and Gate/Audit reports.",
    mimeType: APP_MIME_TYPE,
    _meta: {
      ui: {
        prefersBorder: false,
      },
    },
  },
];

function collectAllowedBaseRoots(tmpDir) {
  const rawRoots = ["/tmp"];
  const sysTmp = typeof tmpDir === "string" && tmpDir ? tmpDir : os.tmpdir();
  if (sysTmp) {
    rawRoots.push(sysTmp);
  }
  const uniqueRoots = new Set();
  for (const root of rawRoots) {
    const resolved = path.resolve(root);
    uniqueRoots.add(resolved);
    try {
      uniqueRoots.add(fs.realpathSync(resolved));
    } catch {
      // Ignore roots that do not exist on this OS/host.
    }
  }
  const prefixes = [];
  for (const root of uniqueRoots) {
    const cleanRoot = root.endsWith(path.sep) ? root.slice(0, -1) : root;
    prefixes.push(`${cleanRoot}${path.sep}vine-`);
    prefixes.push(`${cleanRoot}${path.sep}garden-`);
  }
  return prefixes;
}

function matchesJailPrefix(targetPath, prefixes) {
  for (const prefix of prefixes) {
    if (!targetPath.startsWith(prefix)) {
      continue;
    }
    const remainder = targetPath.slice(prefix.length);
    const sepIdx = remainder.indexOf(path.sep);
    if (sepIdx > 0 && sepIdx < remainder.length - 1) {
      return true;
    }
  }
  return false;
}

export function isAllowedReportPath(candidatePath, options = {}) {
  if (typeof candidatePath !== "string" || candidatePath.length === 0) {
    return false;
  }
  if (candidatePath.includes("\0")) {
    return false;
  }
  if (!path.isAbsolute(candidatePath)) {
    return false;
  }
  const segments = candidatePath.split(/[\\/]+/);
  if (segments.includes("..")) {
    return false;
  }
  const normalized = path.resolve(candidatePath);
  const prefixes = collectAllowedBaseRoots(options.tmpDir);
  if (!matchesJailPrefix(normalized, prefixes)) {
    return false;
  }
  try {
    const lstat = fs.lstatSync(normalized);
    if (lstat.isDirectory()) {
      return false;
    }
    const real = fs.realpathSync(normalized);
    if (!matchesJailPrefix(real, prefixes)) {
      return false;
    }
    const stat = fs.statSync(real);
    return stat.isFile();
  } catch (err) {
    if (err && err.code === "ENOENT" && !options.requireExisting) {
      return true;
    }
    return false;
  }
}

function readAllowedReport(candidatePath, options = {}) {
  if (typeof candidatePath !== "string" || !candidatePath.trim()) {
    return { ok: false, error: "Missing required report path." };
  }
  if (!isAllowedReportPath(candidatePath, { ...options, requireExisting: true })) {
    return {
      ok: false,
      error: `Access denied: path must point to an existing file under /tmp/vine-* or /tmp/garden-* without traversal (${candidatePath}).`,
    };
  }
  try {
    const realPath = fs.realpathSync(path.resolve(candidatePath));
    const stat = fs.statSync(realPath);
    if (!stat.isFile()) {
      return { ok: false, error: `Not a regular file: ${realPath}` };
    }
    if (stat.size > MAX_REPORT_BYTES) {
      return {
        ok: false,
        error: `Report exceeds ${MAX_REPORT_BYTES} byte safety limit (${stat.size} bytes).`,
      };
    }
    const content = fs.readFileSync(realPath, "utf8");
    return {
      ok: true,
      path: realPath,
      requestedPath: candidatePath,
      name: path.basename(realPath),
      sizeBytes: stat.size,
      modifiedAt: stat.mtime.toISOString(),
      content,
    };
  } catch (err) {
    return {
      ok: false,
      error: `Failed to read report: ${err instanceof Error ? err.message : String(err)}`,
    };
  }
}

function isReportFilename(name) {
  return (
    name === "gate-latest.md" ||
    name === "audit-latest.md" ||
    (name.startsWith("audit-round-") && name.endsWith(".md"))
  );
}

function discoverReportFiles(options = {}) {
  const maxReports = options.maxReports ?? 200;
  const candidateRoots = Array.isArray(options.tmpDirs) && options.tmpDirs.length > 0
    ? options.tmpDirs
    : ["/tmp", os.tmpdir()];

  const realRoots = [];
  const seenRoots = new Set();
  for (const dir of candidateRoots) {
    try {
      const resolved = fs.realpathSync(path.resolve(dir));
      if (!seenRoots.has(resolved) && fs.statSync(resolved).isDirectory()) {
        seenRoots.add(resolved);
        realRoots.push(resolved);
      }
    } catch {
      // Skip unavailable tmp root.
    }
  }

  const seenFiles = new Set();
  const discovered = [];

  for (const rootDir of realRoots) {
    let entries;
    try {
      entries = fs.readdirSync(rootDir, { withFileTypes: true });
    } catch {
      continue;
    }
    for (const entry of entries) {
      if (!entry.isDirectory()) {
        continue;
      }
      if (!entry.name.startsWith("vine-") && !entry.name.startsWith("garden-")) {
        continue;
      }
      const scopeDir = path.join(rootDir, entry.name);
      let scopeChildren;
      try {
        scopeChildren = fs.readdirSync(scopeDir, { withFileTypes: true });
      } catch {
        continue;
      }
      for (const child of scopeChildren) {
        if (child.isFile() && isReportFilename(child.name)) {
          const filePath = path.join(scopeDir, child.name);
          recordDiscoveredReport(filePath, entry.name, "", child.name, seenFiles, discovered, options);
        } else if (child.isDirectory()) {
          const taskDir = path.join(scopeDir, child.name);
          let taskFiles;
          try {
            taskFiles = fs.readdirSync(taskDir, { withFileTypes: true });
          } catch {
            continue;
          }
          for (const tf of taskFiles) {
            if (tf.isFile() && isReportFilename(tf.name)) {
              const filePath = path.join(taskDir, tf.name);
              recordDiscoveredReport(filePath, entry.name, child.name, tf.name, seenFiles, discovered, options);
            }
          }
        }
      }
    }
  }

  discovered.sort((a, b) => {
    if (b.mtimeMs !== a.mtimeMs) {
      return b.mtimeMs - a.mtimeMs;
    }
    return a.path.localeCompare(b.path);
  });

  return discovered.slice(0, maxReports).map(({ mtimeMs, ...rest }) => rest);
}

function recordDiscoveredReport(filePath, scope, taskId, name, seenFiles, discovered, options) {
  if (!isAllowedReportPath(filePath, { tmpDir: options.tmpDir, requireExisting: true })) {
    return;
  }
  try {
    const real = fs.realpathSync(filePath);
    if (seenFiles.has(real)) {
      return;
    }
    const stat = fs.statSync(real);
    if (!stat.isFile()) {
      return;
    }
    seenFiles.add(real);
    discovered.push({
      path: real,
      name,
      kind: name.startsWith("gate") ? "gate" : "audit",
      scope,
      taskId,
      sizeBytes: stat.size,
      modifiedAt: stat.mtime.toISOString(),
      mtimeMs: stat.mtimeMs,
    });
  } catch {
    // Skip unreadable or vanished transient report files.
  }
}

function defaultExecCommand(cmd, args, options = {}) {
  const timeout = options.timeoutMs ?? DEFAULT_COMMAND_TIMEOUT_MS;
  return new Promise((resolve) => {
    execFile(
      cmd,
      args,
      {
        cwd: options.cwd || process.cwd(),
        timeout,
        maxBuffer: 4 * 1024 * 1024,
        env: process.env,
      },
      (error, stdout, stderr) => {
        if (!error) {
          resolve({
            ok: true,
            code: 0,
            stdout: stdout || "",
            stderr: stderr || "",
            errorCode: null,
          });
          return;
        }
        resolve({
          ok: false,
          code: typeof error.code === "number" ? error.code : 1,
          stdout: stdout || "",
          stderr: stderr || error.message || "",
          errorCode: typeof error.code === "string" ? error.code : null,
        });
      }
    );
  });
}

function parseJsonCommand(label, res, warnings) {
  if (!res.ok) {
    if (res.errorCode === "ENOENT") {
      warnings.push(`${label}: binary not found on PATH`);
    } else {
      const detail = (res.stderr || res.stdout || `exit ${res.code}`).trim().split(/\r?\n/)[0];
      warnings.push(`${label}: ${detail}`);
    }
    return null;
  }
  const text = (res.stdout || "").trim();
  if (!text) {
    return null;
  }
  try {
    return JSON.parse(text);
  } catch (err) {
    warnings.push(
      `${label}: invalid JSON output (${err instanceof Error ? err.message : String(err)})`
    );
    return null;
  }
}

function normalizeStrands(parsed) {
  if (Array.isArray(parsed)) {
    return parsed;
  }
  if (parsed && Array.isArray(parsed.strands)) {
    return parsed.strands;
  }
  return [];
}

function normalizeWorkers(parsed) {
  if (Array.isArray(parsed)) {
    return parsed;
  }
  if (parsed && Array.isArray(parsed.agents)) {
    return parsed.agents;
  }
  if (parsed && Array.isArray(parsed.workers)) {
    return parsed.workers;
  }
  return [];
}

function normalizeSeeds(parsed) {
  if (Array.isArray(parsed)) {
    return parsed;
  }
  if (parsed && Array.isArray(parsed.seeds)) {
    return parsed.seeds;
  }
  return [];
}

function strandStateValue(strand) {
  return String(strand?.lifecycle_state || strand?.state || strand?.status || "UNKNOWN").toUpperCase();
}

export async function collectTriadSnapshot(options = {}) {
  const rawProjectDir =
    typeof options.projectDir === "string" && options.projectDir.trim()
      ? path.resolve(options.projectDir.trim())
      : "";
  const execCmd = options.runCommand || defaultExecCommand;
  const warnings = [];

  if (rawProjectDir && !fs.existsSync(rawProjectDir)) {
    warnings.push(`projectDir does not exist: ${rawProjectDir}`);
  }

  const effectiveDir = rawProjectDir && fs.existsSync(rawProjectDir) ? rawProjectDir : process.cwd();
  const vineArgs = rawProjectDir ? ["list", "--repo", effectiveDir, "--json"] : ["list", "--json"];
  const gardenArgs = rawProjectDir
    ? ["plant", "--list", "--project-dir", effectiveDir, "--json"]
    : ["plant", "--list", "--json"];

  const [vineRes, rhizoRes, gardenRes] = await Promise.all([
    execCmd("vine", vineArgs, { cwd: effectiveDir }),
    execCmd("rhizo", ["who", "--all", "--json"], { cwd: effectiveDir }),
    execCmd("garden", gardenArgs, { cwd: effectiveDir }),
  ]);

  const vineParsed = parseJsonCommand("vine list", vineRes, warnings);
  const rhizoParsed = parseJsonCommand("rhizo who", rhizoRes, warnings);
  const gardenParsed = parseJsonCommand("garden plant --list", gardenRes, warnings);

  const reports = discoverReportFiles({
    tmpDirs: options.tmpDirs,
    tmpDir: options.tmpDir,
    projectDir: effectiveDir,
  });

  const reportsByTask = new Map();
  for (const report of reports) {
    if (!report.taskId) {
      continue;
    }
    if (!reportsByTask.has(report.taskId)) {
      reportsByTask.set(report.taskId, []);
    }
    reportsByTask.get(report.taskId).push({
      path: report.path,
      name: report.name,
      kind: report.kind,
      modifiedAt: report.modifiedAt,
    });
  }

  const strands = normalizeStrands(vineParsed).map((strand) => {
    const taskId = String(strand?.task_id || strand?.id || "");
    const linked = reportsByTask.get(taskId) || [];
    return {
      ...strand,
      task_id: taskId,
      lifecycle_state: strandStateValue(strand),
      reports: linked,
    };
  });

  const workers = normalizeWorkers(rhizoParsed);
  const seeds = normalizeSeeds(gardenParsed);

  const terminalStrandStates = new Set(["WOVEN", "ARCHIVED", "CLOSED"]);
  const closedSeedStates = new Set(["COMPLETED", "HARVESTED", "CLOSED", "DONE"]);

  const summary = {
    strandCount: strands.length,
    activeStrandCount: strands.filter((s) => !terminalStrandStates.has(strandStateValue(s))).length,
    submittedStrandCount: strands.filter((s) => strandStateValue(s) === "SUBMITTED").length,
    ratifiedStrandCount: strands.filter((s) => strandStateValue(s) === "RATIFIED").length,
    rejectedStrandCount: strands.filter((s) => strandStateValue(s) === "REJECTED").length,
    wovenStrandCount: strands.filter((s) => strandStateValue(s) === "WOVEN").length,
    workerCount: workers.length,
    activeWorkerCount: workers.filter(
      (w) => String(w?.status || "").toUpperCase() === "ACTIVE"
    ).length,
    listeningWorkerCount: workers.filter(
      (w) => String(w?.listener || "").toUpperCase() === "LISTENING"
    ).length,
    seedCount: seeds.length,
    openSeedCount: seeds.filter(
      (s) => !closedSeedStates.has(String(s?.status || "").toUpperCase())
    ).length,
    reportCount: reports.length,
    warningCount: warnings.length,
  };

  return {
    generatedAt: new Date().toISOString(),
    projectDir: effectiveDir,
    project: vineParsed?.project || path.basename(effectiveDir),
    summary,
    strands,
    workers,
    seeds,
    reports,
    warnings,
  };
}

function formatSnapshotSummary(snapshot) {
  const s = snapshot.summary;
  const lines = [
    `Garden Triad Snapshot (${snapshot.project}) — ${snapshot.generatedAt}`,
    `Strands: ${s.activeStrandCount} active / ${s.strandCount} total (submitted: ${s.submittedStrandCount}, ratified: ${s.ratifiedStrandCount}, rejected: ${s.rejectedStrandCount})`,
    `Workers: ${s.activeWorkerCount} active, ${s.listeningWorkerCount} listening / ${s.workerCount} total`,
    `Seeds:   ${s.openSeedCount} open / ${s.seedCount} total`,
    `Reports: ${s.reportCount} discovered`,
  ];

  if (snapshot.strands.length > 0) {
    lines.push("", "Strands:");
    for (const st of snapshot.strands.slice(0, 15)) {
      const who = st.author || st.worker || "unassigned";
      lines.push(`- [${st.lifecycle_state}] ${st.task_id} (${who})`);
    }
    if (snapshot.strands.length > 15) {
      lines.push(`- ... and ${snapshot.strands.length - 15} more strands`);
    }
  }

  if (snapshot.seeds.length > 0) {
    lines.push("", "Seeds:");
    for (const seed of snapshot.seeds.slice(0, 10)) {
      lines.push(`- [${seed.status || "SOWN"}] ${seed.title || seed.id} (${seed.id})`);
    }
  }

  if (snapshot.warnings.length > 0) {
    lines.push("", "Warnings:");
    for (const w of snapshot.warnings) {
      lines.push(`- ${w}`);
    }
  }

  return lines.join("\n");
}

function readDashboardHtml(dashboardPath = DEFAULT_DASHBOARD_PATH) {
  return fs.readFileSync(dashboardPath, "utf8");
}

function rpcResult(id, result) {
  return { jsonrpc: "2.0", id, result };
}

function rpcError(id, code, message, data) {
  const error = { code, message };
  if (data !== undefined) {
    error.data = data;
  }
  return { jsonrpc: "2.0", id, error };
}

export async function handleJsonRpcMessage(msg, deps = {}) {
  if (!msg || typeof msg !== "object" || msg.jsonrpc !== "2.0" || typeof msg.method !== "string") {
    if (msg && Object.prototype.hasOwnProperty.call(msg, "id")) {
      return rpcError(msg.id ?? null, -32600, "Invalid JSON-RPC 2.0 request");
    }
    return null;
  }

  const hasId = Object.prototype.hasOwnProperty.call(msg, "id") && msg.id !== undefined;
  const { method, params = {}, id } = msg;

  // Notifications carry no id and must never produce a JSON-RPC response.
  if (!hasId) {
    return null;
  }

  switch (method) {
    case "initialize": {
      const clientVersion =
        typeof params?.protocolVersion === "string" && params.protocolVersion
          ? params.protocolVersion
          : DEFAULT_PROTOCOL_VERSION;
      return rpcResult(id, {
        protocolVersion: clientVersion,
        capabilities: {
          tools: {},
          resources: {},
        },
        serverInfo: {
          name: "garden-triad",
          version: SERVER_VERSION,
        },
      });
    }

    case "ping":
      return rpcResult(id, {});

    case "tools/list":
      return rpcResult(id, { tools: TOOL_DEFINITIONS });

    case "resources/list":
      return rpcResult(id, { resources: RESOURCE_DEFINITIONS });

    case "resources/read": {
      const uri = params?.uri;
      if (uri !== APP_RESOURCE_URI) {
        return rpcError(id, -32002, `Resource not found: ${String(uri || "")}`);
      }
      try {
        const html = readDashboardHtml(deps.dashboardPath || DEFAULT_DASHBOARD_PATH);
        return rpcResult(id, {
          contents: [
            {
              uri: APP_RESOURCE_URI,
              mimeType: APP_MIME_TYPE,
              text: html,
              _meta: {
                ui: {
                  prefersBorder: false,
                },
              },
            },
          ],
        });
      } catch (err) {
        return rpcError(
          id,
          -32603,
          `Failed to load dashboard resource: ${err instanceof Error ? err.message : String(err)}`
        );
      }
    }

    case "tools/call": {
      const toolName = params?.name;
      const args = params?.arguments && typeof params.arguments === "object" ? params.arguments : {};

      if (toolName === "garden_dashboard" || toolName === "garden_refresh_state") {
        const snapshot = await collectTriadSnapshot({
          projectDir: args.projectDir,
          runCommand: deps.runCommand,
          tmpDirs: deps.tmpDirs,
          tmpDir: deps.tmpDir,
        });
        return rpcResult(id, {
          content: [{ type: "text", text: formatSnapshotSummary(snapshot) }],
          structuredContent: snapshot,
        });
      }

      if (toolName === "garden_read_report") {
        const report = readAllowedReport(args.path, { tmpDir: deps.tmpDir });
        if (!report.ok) {
          return rpcResult(id, {
            isError: true,
            content: [{ type: "text", text: report.error }],
          });
        }
        return rpcResult(id, {
          content: [{ type: "text", text: report.content }],
          structuredContent: {
            path: report.path,
            requestedPath: report.requestedPath,
            name: report.name,
            sizeBytes: report.sizeBytes,
            modifiedAt: report.modifiedAt,
            content: report.content,
          },
        });
      }

      return rpcError(id, -32602, `Unknown tool: ${String(toolName || "")}`);
    }

    default:
      return rpcError(id, -32601, `Method not found: ${method}`);
  }
}

function startStdioServer(deps = {}) {
  const rl = readline.createInterface({
    input: process.stdin,
    crlfDelay: Infinity,
  });

  rl.on("line", async (line) => {
    const trimmed = line.trim();
    if (!trimmed) {
      return;
    }
    let msg;
    try {
      msg = JSON.parse(trimmed);
    } catch {
      process.stdout.write(`${JSON.stringify(rpcError(null, -32700, "Parse error"))}\n`);
      return;
    }
    try {
      const response = await handleJsonRpcMessage(msg, deps);
      if (response !== null) {
        process.stdout.write(`${JSON.stringify(response)}\n`);
      }
    } catch (err) {
      if (msg && Object.prototype.hasOwnProperty.call(msg, "id")) {
        process.stdout.write(
          `${JSON.stringify(
            rpcError(msg.id ?? null, -32603, err instanceof Error ? err.message : String(err))
          )}\n`
        );
      }
    }
  });
}

function isMainEntrypoint() {
  if (!process.argv[1]) {
    return false;
  }
  const resolved = path.resolve(process.argv[1]);
  if (import.meta.url === pathToFileURL(resolved).href) {
    return true;
  }
  try {
    return import.meta.url === pathToFileURL(fs.realpathSync(resolved)).href;
  } catch {
    return false;
  }
}

if (isMainEntrypoint()) {
  startStdioServer();
}
