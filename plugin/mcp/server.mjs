#!/usr/bin/env node
import { execFile as execFileCb, execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import readline from "node:readline";
import { promisify } from "node:util";
import { fileURLToPath, pathToFileURL } from "node:url";

import { RedisClient, RedisSubscriber, resolveRedisConfig } from "./redis-client.mjs";
import {
  AGENT_TOOL_DEFINITIONS,
  AGENT_TOOL_NAMES,
  handleAgentToolCall,
} from "./agent-tools.mjs";
import { parseCliOptions, startHttpServer } from "./http-transport.mjs";
import { createWorkerReaper } from "./worker-reaper.mjs";
import {
  discoverRedisReportsForStrand,
  resolveUnifiedReportRead,
} from "./reports.mjs";
import { readRedisJournal } from "./journal.mjs";

const execFileAsync = promisify(execFileCb);

const MODULE_DIR = path.dirname(fileURLToPath(import.meta.url));
const PLUGIN_ROOT = path.resolve(MODULE_DIR, "..");
const DEFAULT_DASHBOARD_PATH = path.join(MODULE_DIR, "dashboard.html");
const MONITOR_LUA_PATH = path.join(MODULE_DIR, "monitor.lua");
const MONITOR_LUA = fs.readFileSync(MONITOR_LUA_PATH, "utf8");

export const APP_RESOURCE_URI = "ui://garden/dashboard.html";
export const APP_MIME_TYPE = "text/html;profile=mcp-app";
const DEFAULT_PROTOCOL_VERSION = "2025-03-26";
const MAX_REPORT_BYTES = 2 * 1024 * 1024;
const MAX_WAIT_TIMEOUT_MS = 25000;
const DEFAULT_WAIT_TIMEOUT_MS = 20000;
const MAX_RESOURCE_WAIT_TIMEOUT_MS = 7500;
const DEFAULT_RESOURCE_WAIT_TIMEOUT_MS = 7500;

export const CLOSED_SEED_STATES = new Set([
  "WOVEN",
  "HARVESTED",
  "BLOOMED",
  "COMPLETED",
  "DONE",
]);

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
  return "0.2.56";
}

export const SERVER_VERSION = readPluginVersion();

export const TOOL_DEFINITIONS = [
  {
    name: "garden_dashboard",
    title: "Garden Dashboard",
    description:
      "Inspect live Rhizo workers, Vine strands, Garden seeds, and Gate/Audit Markdown reports in the Garden Dashboard.",
    inputSchema: {
      type: "object",
      properties: {
        projectDir: {
          type: "string",
          description:
            "Optional project directory to scope Garden seeds, project docs, and report correlation.",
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
    title: "Refresh Garden Dashboard State",
    description:
      "App-only live refresh of Rhizo workers, Vine strands, Garden seeds, and discovered Gate/Audit reports.",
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
    name: "garden_wait_event",
    title: "Wait for Garden Dashboard Event",
    description:
      "App-only Redis Pub/Sub event waiter returning immediately on monotonic sequence changes or after keepalive timeout.",
    inputSchema: {
      type: "object",
      properties: {
        sinceSeq: {
          type: "number",
          description: "Last observed monotonic event sequence number.",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory to scope Garden seeds and docs.",
        },
        timeoutMs: {
          type: "number",
          description: "Wait timeout in milliseconds (clamped to 0..25000).",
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
    title: "Read Gate, Audit, Seed, or Project Doc",
    description:
      "App-only reader for Redis-backed remote reports ({ source: 'redis', taskId, name }) or path-jailed local reports/docs ({ path }).",
    inputSchema: {
      type: "object",
      properties: {
        source: {
          type: "string",
          enum: ["local", "redis"],
          description: "Report source: 'redis' for cross-host Redis reports or 'local' (default).",
        },
        taskId: {
          type: "string",
          description: "Strand task ID (required when source is 'redis').",
        },
        name: {
          type: "string",
          description: "Report filename such as gate-latest.md or audit-latest.md (required when source is 'redis').",
        },
        path: {
          type: "string",
          description:
            "Absolute path to an allowed local report, seed TOML, or project doc file.",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory anchoring .garden/seeds and project docs.",
        },
        isRemote: {
          type: "boolean",
          description: "When true, forbids falling back to local filesystem paths.",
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
    name: "garden_close_worker",
    title: "Close Rhizo Worker",
    description:
      "App-only action to close/unregister a Rhizo worker handle via rhizo close.",
    inputSchema: {
      type: "object",
      properties: {
        agent: {
          type: "string",
          description: "Rhizo worker agent name to close.",
        },
      },
      required: ["agent"],
      additionalProperties: false,
    },
    _meta: {
      ui: {
        visibility: ["app"],
      },
    },
  },
  {
    name: "garden_send_message",
    title: "Send Rhizo Message",
    description:
      "App-only action to send a message to a Rhizo worker or @tag multicast target via rhizo send.",
    inputSchema: {
      type: "object",
      properties: {
        target: {
          type: "string",
          description: "Target worker agent name or @tag multicast handle.",
        },
        subject: {
          type: "string",
          description: "Optional message subject (max 200 chars; defaults to Dashboard Message).",
        },
        body: {
          type: "string",
          description: "Message body (non-empty, max 4000 chars).",
        },
      },
      required: ["target", "body"],
      additionalProperties: false,
    },
    _meta: {
      ui: {
        visibility: ["app"],
      },
    },
  },
  {
    name: "garden_prune_strand",
    title: "Prune Vine Strand",
    description:
      "App-only action to prune a non-active, orphaned, conflicted, rejected, failed, or woven Vine strand.",
    inputSchema: {
      type: "object",
      properties: {
        taskId: {
          type: "string",
          description: "Vine strand task ID to prune.",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory to scope Redis/strand resolution.",
        },
      },
      required: ["taskId"],
      additionalProperties: false,
    },
    _meta: {
      ui: {
        visibility: ["app"],
      },
    },
  },
  {
    name: "garden_dlq_action",
    title: "Requeue or Drop DLQ Item",
    description:
      "App-only atomic action to requeue or drop an item from a Rhizo queue dead-letter list.",
    inputSchema: {
      type: "object",
      properties: {
        queue: {
          type: "string",
          description: "Queue name (without queue: or dlq: prefix).",
        },
        taskId: {
          type: "string",
          description: "Task ID (or raw payload value if unparsed) of the DLQ item.",
        },
        action: {
          type: "string",
          enum: ["requeue", "drop"],
          description: "Action to perform on the DLQ item.",
        },
      },
      required: ["queue", "taskId", "action"],
      additionalProperties: false,
    },
    _meta: {
      ui: {
        visibility: ["app"],
      },
    },
  },
  ...AGENT_TOOL_DEFINITIONS,
];

const RESOURCE_DEFINITIONS = [
  {
    uri: APP_RESOURCE_URI,
    name: "Garden Dashboard",
    description:
      "Interactive SEP-1865 MCP App UI for Rhizo workers, Vine strands, Garden seeds, and Gate/Audit reports.",
    mimeType: APP_MIME_TYPE,
    _meta: {
      ui: {
        prefersBorder: false,
      },
    },
  },
];

const ALLOWED_PROJECT_DOCS = new Set(["ROADMAP.md", "CHANGELOG.md", "AGENTS.md"]);

function resolveJournalPath(options = {}) {
  if (typeof options.journalPath === "string" && options.journalPath.trim()) {
    return path.resolve(options.journalPath.trim());
  }
  if (process.env.GARDEN_JOURNAL_PATH && process.env.GARDEN_JOURNAL_PATH.trim()) {
    return path.resolve(process.env.GARDEN_JOURNAL_PATH.trim());
  }
  const homeDir = options.homeDir || os.homedir();
  return path.join(homeDir, ".local", "share", "garden", "journal.jsonl");
}

function collectHomeRoots(homeDir) {
  const raw = homeDir || os.homedir();
  const roots = new Set([path.resolve(raw)]);
  try {
    roots.add(fs.realpathSync(path.resolve(raw)));
  } catch {
    // Ignore missing home dir.
  }
  return Array.from(roots);
}

function matchesJournalOrTranscriptJail(targetPath, options = {}) {
  const jPath = resolveJournalPath(options);
  if (jPath) {
    if (targetPath === jPath) {
      return true;
    }
    try {
      if (targetPath === fs.realpathSync(jPath)) {
        return true;
      }
    } catch {
      // Ignore if journal does not exist yet.
    }
  }
  for (const homeRoot of collectHomeRoots(options.homeDir)) {
    const brainPrefix = `${path.join(homeRoot, ".gemini", "antigravity", "brain")}${path.sep}`;
    const suffix = `${path.sep}.system_generated${path.sep}logs${path.sep}transcript.jsonl`;
    if (targetPath.startsWith(brainPrefix) && targetPath.endsWith(suffix)) {
      const convId = targetPath.slice(brainPrefix.length, targetPath.length - suffix.length);
      if (isSafeConversationId(convId)) {
        return true;
      }
    }
  }
  return false;
}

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
      // Ignore roots that do not exist on this host.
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

function matchesTmpJailPrefix(targetPath, prefixes) {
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

function collectProjectAllowedRoots(projectDir) {
  const candidates = [];
  if (typeof projectDir === "string" && projectDir.trim()) {
    candidates.push(path.resolve(projectDir.trim()));
  } else if (process.env.GARDEN_PROJECT_DIR) {
    candidates.push(path.resolve(process.env.GARDEN_PROJECT_DIR));
  }
  const resolved = new Set();
  for (const dir of candidates) {
    resolved.add(dir);
    try {
      resolved.add(fs.realpathSync(dir));
    } catch {
      // Ignore missing dir.
    }
  }
  return Array.from(resolved);
}

function matchesProjectJail(targetPath, projectRoots) {
  for (const root of projectRoots) {
    const seedsPrefix = `${path.join(root, ".garden", "seeds")}${path.sep}`;
    if (targetPath.startsWith(seedsPrefix) && targetPath.endsWith(".toml")) {
      const rel = targetPath.slice(seedsPrefix.length);
      if (rel && !rel.includes(path.sep)) {
        return true;
      }
    }
    for (const docName of ALLOWED_PROJECT_DOCS) {
      if (targetPath === path.join(root, docName)) {
        return true;
      }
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
  const tmpPrefixes = collectAllowedBaseRoots(options.tmpDir);
  const projectRoots = collectProjectAllowedRoots(options.projectDir);

  const inTmpJail = matchesTmpJailPrefix(normalized, tmpPrefixes);
  const inProjectJail = matchesProjectJail(normalized, projectRoots);
  const inJournalJail = matchesJournalOrTranscriptJail(normalized, options);
  if (!inTmpJail && !inProjectJail && !inJournalJail) {
    return false;
  }

  try {
    const lstat = fs.lstatSync(normalized);
    if (lstat.isDirectory()) {
      return false;
    }
    const real = fs.realpathSync(normalized);
    if (
      !matchesTmpJailPrefix(real, tmpPrefixes) &&
      !matchesProjectJail(real, projectRoots) &&
      !matchesJournalOrTranscriptJail(real, options)
    ) {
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
    return { ok: false, error: "Missing required file path." };
  }
  if (!isAllowedReportPath(candidatePath, { ...options, requireExisting: true })) {
    return {
      ok: false,
      error: `Access denied: path must point to an allowed existing file under /tmp/vine-*, /tmp/garden-*, .garden/seeds/*.toml, or project docs without traversal (${candidatePath}).`,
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
        error: `File exceeds ${MAX_REPORT_BYTES} byte safety limit (${stat.size} bytes).`,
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
      error: `Failed to read file: ${err instanceof Error ? err.message : String(err)}`,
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

function inferProjectFromScope(scope) {
  if (typeof scope !== "string") return "";
  if (scope.startsWith("vine-")) return scope.slice(5);
  if (scope.startsWith("garden-")) return scope.slice(7);
  return "";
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
      reportUri: pathToFileURL(real).href,
      name,
      kind: name.startsWith("gate") ? "gate" : "audit",
      scope,
      taskId,
      project: inferProjectFromScope(scope),
      sizeBytes: stat.size,
      modifiedAt: stat.mtime.toISOString(),
      mtimeMs: stat.mtimeMs,
    });
  } catch {
    // Skip unreadable or vanished transient report files.
  }
}

export function resolveProjectDir(rawProjectDir, fallbackCwd = process.cwd()) {
  if (typeof rawProjectDir === "string" && rawProjectDir.trim()) {
    return path.resolve(rawProjectDir.trim());
  }
  if (process.env.GARDEN_PROJECT_DIR && process.env.GARDEN_PROJECT_DIR.trim()) {
    return path.resolve(process.env.GARDEN_PROJECT_DIR.trim());
  }
  let dir = path.resolve(fallbackCwd || process.cwd());
  while (true) {
    if (
      fs.existsSync(path.join(dir, ".garden", "seeds")) ||
      fs.existsSync(path.join(dir, "garden.toml")) ||
      fs.existsSync(path.join(dir, ".git"))
    ) {
      return dir;
    }
    const parent = path.dirname(dir);
    if (parent === dir) break;
    dir = parent;
  }
  return path.resolve(fallbackCwd || process.cwd());
}

function unescapeTomlString(raw) {
  let s = raw.trim();
  if (s.startsWith('"') && s.endsWith('"') && s.length >= 2) {
    s = s.slice(1, -1);
  } else if (s.startsWith("'") && s.endsWith("'") && s.length >= 2) {
    return s.slice(1, -1);
  }
  return s
    .replace(/\\\\/g, "\\")
    .replace(/\\"/g, '"')
    .replace(/\\n/g, "\n")
    .replace(/\\r/g, "\r")
    .replace(/\\t/g, "\t");
}

export function parseSeedToml(content, filePath = "") {
  const seed = {
    id: "",
    title: "",
    season: "spring",
    sunlight: "medium",
    tags: [],
    status: "SOWN",
    created_at: "",
    updated_at: "",
    path: filePath,
  };
  for (const rawLine of String(content || "").split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line || line.startsWith("#")) continue;
    const eqIdx = line.indexOf("=");
    if (eqIdx <= 0) continue;
    const key = line.slice(0, eqIdx).trim().toLowerCase();
    const val = line.slice(eqIdx + 1).trim();
    switch (key) {
      case "id":
        seed.id = unescapeTomlString(val);
        break;
      case "title":
        seed.title = unescapeTomlString(val);
        break;
      case "season":
        seed.season = unescapeTomlString(val) || "spring";
        break;
      case "sunlight":
        seed.sunlight = (unescapeTomlString(val) || "medium").toLowerCase();
        break;
      case "status":
        seed.status = (unescapeTomlString(val) || "SOWN").toUpperCase();
        break;
      case "created_at":
        seed.created_at = unescapeTomlString(val);
        break;
      case "updated_at":
        seed.updated_at = unescapeTomlString(val);
        break;
      case "tags": {
        let inner = val;
        if (inner.startsWith("[") && inner.endsWith("]")) {
          inner = inner.slice(1, -1).trim();
        }
        seed.tags = inner
          ? inner
              .split(",")
              .map((t) => unescapeTomlString(t))
              .filter(Boolean)
          : [];
        break;
      }
      default:
        break;
    }
  }
  if (!seed.id && filePath) {
    seed.id = path.basename(filePath, ".toml");
  }
  return seed;
}

export function readSeedsFromProjectDir(projectDir) {
  const seedsDir = path.join(projectDir, ".garden", "seeds");
  if (!fs.existsSync(seedsDir)) {
    return [];
  }
  let entries;
  try {
    entries = fs.readdirSync(seedsDir, { withFileTypes: true });
  } catch {
    return [];
  }
  const seeds = [];
  for (const entry of entries) {
    if ((!entry.isFile() && !entry.isSymbolicLink()) || !entry.name.endsWith(".toml")) {
      continue;
    }
    const fullPath = path.join(seedsDir, entry.name);
    try {
      const realPath = fs.realpathSync(fullPath);
      const stat = fs.statSync(realPath);
      if (!stat.isFile()) continue;
      const content = fs.readFileSync(realPath, "utf8");
      const parsed = parseSeedToml(content, realPath);
      seeds.push({
        ...parsed,
        seedFilePath: realPath,
        seedFileUri: pathToFileURL(realPath).href,
      });
    } catch {
      // Skip malformed seed files.
    }
  }
  seeds.sort((a, b) => String(b.updated_at || b.created_at).localeCompare(String(a.updated_at || a.created_at)));
  return seeds;
}

function resolveExistingFile(candidatePath) {
  if (typeof candidatePath !== "string" || !candidatePath.trim()) {
    return null;
  }
  const trimmed = candidatePath.trim();
  if (trimmed.includes("\0") || !path.isAbsolute(trimmed)) {
    return null;
  }
  if (trimmed.split(/[\\/]+/).includes("..")) {
    return null;
  }
  try {
    const realPath = fs.realpathSync(path.resolve(trimmed));
    const stat = fs.statSync(realPath);
    if (!stat.isFile()) {
      return null;
    }
    return {
      path: realPath,
      uri: pathToFileURL(realPath).href,
    };
  } catch {
    return null;
  }
}

function enrichJournalEntry(obj, epoch, { homeDir, projectDir, localIdentity } = {}) {
  const convId = String(obj.conversation_id || "").trim();
  const host = String(obj.host || "").trim();
  const machineId = String(obj.machine_id || obj.machineId || "").trim();
  const isRemote = localIdentity ? !isLocalRecord({ host, machine_id: machineId }, localIdentity) : false;

  let transcriptFile = null;
  if (!isRemote) {
    transcriptFile = resolveExistingFile(obj.transcript_path);
    if (!transcriptFile && isSafeConversationId(convId)) {
      transcriptFile = resolveExistingFile(brainTranscriptPath(homeDir, convId));
    }
  }

  const details = obj.details && typeof obj.details === "object" && !Array.isArray(obj.details)
    ? obj.details
    : null;

  let reportFile = null;
  if (!isRemote && details) {
    for (const k of ["report_path", "gate_report_path", "audit_report_path"]) {
      reportFile = resolveExistingFile(details[k]);
      if (reportFile) break;
    }
  }

  const seedId = String(obj.seed_id || "").trim();
  let seedFile = null;
  if (projectDir && isSafeConversationId(seedId)) {
    seedFile = resolveExistingFile(path.join(projectDir, ".garden", "seeds", `${seedId}.toml`));
  }

  const traceUrl = details && typeof details.trace_url === "string"
    ? validateLocalhostTraceUrl(details.trace_url)
    : "";

  return {
    ts: String(obj.ts || ""),
    epoch,
    event: String(obj.event || ""),
    source: String(obj.source || ""),
    project: String(obj.project || ""),
    task_id: String(obj.task_id || ""),
    seed_id: seedId,
    agent: String(obj.agent || ""),
    auditor: String(obj.auditor || ""),
    harness: String(obj.harness || ""),
    host,
    machine_id: machineId,
    isRemote,
    conversation_id: convId,
    transcript_path: String(obj.transcript_path || ""),
    summary: String(obj.summary || ""),
    details,
    transcriptPath: transcriptFile?.path || "",
    transcriptUri: transcriptFile?.uri || "",
    reportPath: reportFile?.path || "",
    reportUri: reportFile?.uri || "",
    seedFilePath: seedFile?.path || "",
    seedFileUri: seedFile?.uri || "",
    traceUrl,
  };
}

export function readJournalEntries(options = {}) {
  const homeDir = options.homeDir || os.homedir();
  const projectDir = options.projectDir ? path.resolve(options.projectDir) : "";
  const localIdentity = resolveLocalIdentity(options);
  const maxEntries = Math.max(1, Math.min(500, Number(options.limit) || 500));
  const jPath = resolveJournalPath({ journalPath: options.journalPath, homeDir });

  if (!jPath || !fs.existsSync(jPath)) {
    return [];
  }

  let raw;
  try {
    raw = fs.readFileSync(jPath, "utf8");
  } catch {
    return [];
  }

  const parsedRows = [];
  const lines = raw.split(/\r?\n/);
  for (let idx = 0; idx < lines.length; idx += 1) {
    const trimmed = lines[idx].trim();
    if (!trimmed) continue;
    let obj;
    try {
      obj = JSON.parse(trimmed);
    } catch {
      continue;
    }
    if (!obj || typeof obj !== "object" || Array.isArray(obj)) {
      continue;
    }
    const epochNum = Number(obj.epoch);
    const epoch = Number.isFinite(epochNum)
      ? epochNum
      : (obj.ts ? Math.floor((Date.parse(String(obj.ts)) || 0) / 1000) : 0);
    parsedRows.push({ obj, epoch, lineIdx: idx });
  }

  parsedRows.sort((a, b) => {
    if (b.epoch !== a.epoch) {
      return b.epoch - a.epoch;
    }
    return b.lineIdx - a.lineIdx;
  });

  return parsedRows
    .slice(0, maxEntries)
    .map(({ obj, epoch }) => enrichJournalEntry(obj, epoch, { homeDir, projectDir, localIdentity }));
}

function discoverProjectDocs(projectDir) {
  const docs = [];
  for (const name of ["ROADMAP.md", "CHANGELOG.md", "AGENTS.md"]) {
    const candidate = path.join(projectDir, name);
    try {
      const realPath = fs.realpathSync(candidate);
      const stat = fs.statSync(realPath);
      if (stat.isFile()) {
        docs.push({
          name,
          path: realPath,
          uri: pathToFileURL(realPath).href,
        });
      }
    } catch {
      // Ignore absent project docs.
    }
  }
  return docs;
}

export function validateLocalhostTraceUrl(raw) {
  if (typeof raw !== "string") return "";
  const trimmed = raw.trim();
  if (!trimmed) return "";
  let parsed;
  try {
    parsed = new URL(trimmed);
  } catch {
    return "";
  }
  if (parsed.protocol !== "http:") return "";
  if (parsed.hostname !== "127.0.0.1" && parsed.hostname !== "localhost") return "";
  if (parsed.username !== "" || parsed.password !== "") return "";
  if (parsed.port !== "") {
    if (!/^\d+$/.test(parsed.port)) return "";
    const portNum = Number(parsed.port);
    if (!Number.isInteger(portNum) || portNum < 1 || portNum > 65535) return "";
  }
  return parsed.href;
}

function isSafeConversationId(value) {
  return (
    typeof value === "string" &&
    value.length > 0 &&
    !value.includes("\0") &&
    !value.includes("/") &&
    !value.includes("\\") &&
    value !== "." &&
    value !== ".." &&
    !value.includes("..")
  );
}

function brainTranscriptPath(homeDir, conversationId) {
  return path.join(
    homeDir,
    ".gemini",
    "antigravity",
    "brain",
    conversationId,
    ".system_generated",
    "logs",
    "transcript.jsonl"
  );
}

let cachedDefaultMachineId;

function readDefaultMachineId() {
  if (cachedDefaultMachineId !== undefined) {
    return cachedDefaultMachineId;
  }
  for (const p of ["/etc/machine-id", "/var/lib/dbus/machine-id"]) {
    try {
      const id = fs.readFileSync(p, "utf8").trim();
      if (id) {
        cachedDefaultMachineId = id;
        return cachedDefaultMachineId;
      }
    } catch {
      // Ignore absent Linux machine-id file.
    }
  }
  if (process.platform === "darwin") {
    try {
      const id = execFileSync("sysctl", ["-n", "kern.uuid"], {
        encoding: "utf8",
        timeout: 1000,
        stdio: ["ignore", "pipe", "ignore"],
      }).trim();
      if (id) {
        cachedDefaultMachineId = id;
        return cachedDefaultMachineId;
      }
    } catch {
      // Fallback to hostname below.
    }
  }
  cachedDefaultMachineId = os.hostname() || "localhost";
  return cachedDefaultMachineId;
}

export function resolveLocalIdentity(options = {}) {
  const env = options.env || process.env;
  const localMachineId = String(
    options.localMachineId ??
      (env.GARDEN_MACHINE_ID || env.VINE_MACHINE_ID || env.RHIZO_MACHINE_ID || "").trim()
  ).trim() || readDefaultMachineId();
  const localHost = String(
    options.localHost ??
      (env.RHIZO_HOSTNAME || env.HOSTNAME || os.hostname() || "localhost").trim()
  ).trim();
  return { localMachineId, localHost };
}

function isLocalRecord(record, localIdentity) {
  const recMid = String(record?.machine_id ?? record?.machineId ?? "").trim();
  const recHost = String(record?.host ?? "").trim();
  const localMid = String(localIdentity?.localMachineId ?? "").trim();
  const localHost = String(localIdentity?.localHost ?? "").trim();

  if (recMid) {
    if (localMid) {
      return recMid.toLowerCase() === localMid.toLowerCase();
    }
    if (recHost && localHost) {
      return recHost.toLowerCase() === localHost.toLowerCase();
    }
    return false;
  }
  if (recHost) {
    if (localHost) {
      return recHost.toLowerCase() === localHost.toLowerCase();
    }
    return false;
  }
  return true;
}

export function enrichWorker(raw, options = {}) {
  const homeDir = options.homeDir || os.homedir();
  const localIdentity = resolveLocalIdentity(options);
  const isRemote = !isLocalRecord(raw, localIdentity);
  const rawHarness = String(raw?.harness || "").trim().toLowerCase();
  const rawConv = String(raw?.agy_conversation_id || "").trim();
  const rawSession = String(raw?.session_id || "").trim();

  let agentType = rawHarness;
  if (!agentType || agentType === "unknown") {
    if (rawConv !== "" || rawSession.toLowerCase().startsWith("agy:")) {
      agentType = "antigravity";
    } else if (rawSession.includes(":")) {
      const prefixPart = rawSession.split(":")[0].trim().toLowerCase();
      agentType = prefixPart || "unknown";
    } else {
      agentType = "unknown";
    }
  }

  let conversationId = rawConv || (agentType === "antigravity" ? rawSession : "");
  conversationId = conversationId.replace(/^agy:/i, "").trim();

  const conversationUri =
    !isRemote && agentType === "antigravity" && conversationId
      ? `conversation://${conversationId}`
      : "";

  let transcriptPath = "";
  let transcriptUri = "";
  if (!isRemote && isSafeConversationId(conversationId)) {
    const candidate = brainTranscriptPath(homeDir, conversationId);
    if (fs.existsSync(candidate)) {
      transcriptPath = candidate;
      transcriptUri = pathToFileURL(candidate).href;
    }
  }

  return {
    agent: String(raw?.agent || ""),
    project: String(raw?.project || ""),
    role: String(raw?.role || ""),
    state: String(raw?.state || "IDLE"),
    status: String(raw?.status || "UNKNOWN").toUpperCase(),
    listener: String(raw?.listener || "NO_LISTENER").toUpperCase(),
    harness: String(raw?.harness || ""),
    tags: Array.isArray(raw?.tags) ? raw.tags : [],
    capabilities: Array.isArray(raw?.capabilities)
      ? raw.capabilities
      : typeof raw?.capabilities === "string"
        ? raw.capabilities.split(",").map((c) => c.trim()).filter(Boolean)
        : [],
    activity: String(raw?.activity || ""),
    session_id: rawSession,
    agy_conversation_id: rawConv,
    host: String(raw?.host || ""),
    machine_id: String(raw?.machine_id || raw?.machineId || ""),
    os: String(raw?.os || ""),
    arch: String(raw?.arch || ""),
    repo_id: String(raw?.repo_id || raw?.repoId || ""),
    isRemote,
    cwd: String(raw?.cwd || ""),
    last_seen: Number(raw?.last_seen) || 0,
    updated_at: Number(raw?.updated_at) || 0,
    elapsed_seconds: Number(raw?.elapsed_seconds) || 0,
    agentType,
    conversationId,
    conversationUri,
    transcriptPath,
    transcriptUri,
  };
}

function strandStateValue(strand) {
  return String(strand?.lifecycle_state || strand?.state || strand?.status || "UNKNOWN").toUpperCase();
}

const PROTECTED_STRAND_STATES = new Set([
  "SUBMITTED",
  "AUDIT_RATIFIED",
  "RATIFIED",
  "READY_FOR_AUDIT",
]);

const PRUNABLE_STRAND_STATES = new Set([
  "CONFLICTED",
  "WOVEN",
  "MERGED",
  "WEAVED",
  "CLOSED",
  "ABANDONED",
  "REJECTED",
  "AUDIT_REJECTED",
  "GATE_FAILED",
  "GATE_TIMEOUT",
]);

export function evaluateStrandPrunable(strand, options = {}) {
  const existsSyncFn = options.existsSync || fs.existsSync;
  const localIdentity = resolveLocalIdentity(options);
  const isRemote = !isLocalRecord(strand, localIdentity);
  const stateUpper = strandStateValue(strand);
  const statusUpper = String(strand?.status || "").toUpperCase();
  const strandPath = String(strand?.strand_path ?? strand?.strandPath ?? "");

  if (isRemote) {
    if (PROTECTED_STRAND_STATES.has(stateUpper) || PROTECTED_STRAND_STATES.has(statusUpper)) {
      const label = PROTECTED_STRAND_STATES.has(stateUpper) ? stateUpper : statusUpper;
      return {
        prunable: false,
        strandDirExists: false,
        isRemote: true,
        reason: `Refusing to prune strand in protected state ${label}.`,
      };
    }
    if (PRUNABLE_STRAND_STATES.has(stateUpper) || PRUNABLE_STRAND_STATES.has(statusUpper)) {
      return { prunable: true, strandDirExists: false, isRemote: true, reason: "" };
    }
    return {
      prunable: false,
      strandDirExists: false,
      isRemote: true,
      reason: "remote_active",
    };
  }

  let strandDirExists = false;
  if (strandPath) {
    try {
      strandDirExists = Boolean(existsSyncFn(strandPath));
    } catch {
      strandDirExists = false;
    }
  }

  if (PROTECTED_STRAND_STATES.has(stateUpper) || PROTECTED_STRAND_STATES.has(statusUpper)) {
    const label = PROTECTED_STRAND_STATES.has(stateUpper) ? stateUpper : statusUpper;
    return {
      prunable: false,
      strandDirExists,
      isRemote: false,
      reason: `Refusing to prune strand in protected state ${label}.`,
    };
  }
  if (PRUNABLE_STRAND_STATES.has(stateUpper) || PRUNABLE_STRAND_STATES.has(statusUpper)) {
    return { prunable: true, strandDirExists, isRemote: false, reason: "" };
  }
  if (!strandDirExists) {
    return { prunable: true, strandDirExists, isRemote: false, reason: "" };
  }
  return {
    prunable: false,
    strandDirExists,
    isRemote: false,
    reason: `Refusing to prune active live strand in state ${stateUpper} while workspace exists on disk (${strandPath}).`,
  };
}

const PRUNE_STRAND_LUA = `
local prefix = ARGV[1] or "rhizo:"
local strand_id = string.lower(ARGV[2] or "")
local raw_id = (ARGV[3] and ARGV[3] ~= "") and ARGV[3] or strand_id
if strand_id == "" then
  return redis.error_reply("ERR: Missing strand_id")
end

local is_clustered = string.find(prefix, "{", 1, true) ~= nil
local is_test = string.sub(string.lower(prefix), 1, 5) == "test_"
local can_mirror = (not is_clustered) and (not is_test)

local function prune_for_prefix(pfx)
  local sk = pfx .. "strand:" .. strand_id
  if redis.call("EXISTS", sk) == 0 then
    return false, ""
  end
  local meta = redis.call("HMGET", sk, "state", "project", "strand_path", "machine_id")
  local old_state = meta[1] or ""
  local project = meta[2] or ""
  local old_path = meta[3] or ""
  local old_mach = meta[4] or ""
  if old_state ~= "" then
    redis.call("SREM", pfx .. "strands:state:" .. string.lower(old_state), strand_id)
  end
  redis.call("SREM", pfx .. "strands", strand_id)
  if project ~= "" then
    redis.call("SREM", pfx .. "strands:project:" .. string.lower(project), strand_id)
  end
  if old_path ~= "" then
    if old_mach ~= "" then
      redis.call("HDEL", pfx .. "strands:by_path", old_mach .. ":" .. old_path)
    end
    redis.call("HDEL", pfx .. "strands:by_path", old_path)
  end
  redis.call("DEL", sk)
  return true, project
end

local found, proj = prune_for_prefix(prefix)
if can_mirror then
  local alt = (prefix ~= "vine:") and "vine:" or "rhizo:"
  local alt_found, alt_proj = prune_for_prefix(alt)
  if alt_found then
    found = true
    if proj == "" then proj = alt_proj end
  end
end

if not found then
  return cjson.encode({ ok = false, status = "NOT_FOUND", id = raw_id })
end

redis.call("PUBLISH", prefix .. "events:monitor", cjson.encode({
  domain = "strand",
  action = "prune",
  id = raw_id,
  project = proj or "",
  state = "PRUNED"
}))

return cjson.encode({ ok = true, status = "OK", id = raw_id, action = "pruned" })
`;

const DLQ_ACTION_LUA = `
local dlq_key = KEYS[1]
local queue_key = KEYS[2]
local prefix = ARGV[1] or "rhizo:"
local qname = string.lower(ARGV[2] or "")
local target_id = ARGV[3] or ""
local action = string.lower(ARGV[4] or "")

if qname == "" or target_id == "" or (action ~= "requeue" and action ~= "drop") then
  return redis.error_reply("ERR: Invalid DLQ action arguments")
end

local items = redis.call("LRANGE", dlq_key, 0, -1)
local matched_raw = nil

for _, raw in ipairs(items) do
  local ok, decoded = pcall(cjson.decode, raw)
  if ok and type(decoded) == "table" then
    local item_id = decoded["id"]
    if item_id == nil or item_id == cjson.null or item_id == "" then
      item_id = decoded["task_id"]
    end
    if item_id ~= nil and item_id ~= cjson.null and tostring(item_id) == target_id then
      matched_raw = raw
      break
    end
  end
  if raw == target_id then
    matched_raw = raw
    break
  end
end

if not matched_raw then
  return cjson.encode({ ok = false, found = false, queue = qname, task_id = target_id })
end

redis.call("LREM", dlq_key, 1, matched_raw)
if action == "requeue" then
  redis.call("LPUSH", queue_key, matched_raw)
  redis.call("EXPIRE", queue_key, 604800)
end

local remaining = tonumber(redis.call("LLEN", dlq_key)) or 0
redis.call("PUBLISH", prefix .. "events:monitor", cjson.encode({
  domain = "queue",
  action = action,
  queue = qname,
  task_id = target_id
}))

return cjson.encode({
  ok = true,
  found = true,
  action = action,
  queue = qname,
  task_id = target_id,
  remaining_dlq = remaining
})
`;

const AGENT_NAME_RE = /^[a-zA-Z0-9][a-zA-Z0-9._:-]*$/;
const TARGET_NAME_RE = /^@?[a-zA-Z0-9][a-zA-Z0-9._:-]*$/;
const TASK_ID_RE = /^[a-zA-Z0-9][a-zA-Z0-9._-]*$/;
const QUEUE_NAME_RE = /^[a-zA-Z0-9._:-]+$/;

function toolError(message) {
  return {
    isError: true,
    content: [{ type: "text", text: String(message || "Action failed") }],
  };
}

async function withRedisClient(deps, projectDir, fn) {
  const existing = deps.redisClient || deps.runtime?.redisClient;
  if (existing) {
    return fn(existing);
  }
  const client = new RedisClient({ projectDir, ...deps.redisConfig });
  try {
    return await fn(client);
  } finally {
    client.close();
  }
}

function hashArrayToObject(raw) {
  const obj = {};
  if (!Array.isArray(raw)) return obj;
  for (let i = 0; i + 1 < raw.length; i += 2) {
    obj[String(raw[i])] = String(raw[i + 1] ?? "");
  }
  return obj;
}

async function handleCloseWorker(args, deps) {
  const agent = args?.agent;
  if (typeof agent !== "string" || agent.length === 0 || agent.length > 128 || !AGENT_NAME_RE.test(agent)) {
    return toolError("Invalid worker agent name: must match ^[a-zA-Z0-9][a-zA-Z0-9._:-]*$ (max 128 chars).");
  }
  const effectiveDir = deps.projectDir || resolveProjectDir("");
  const execFn = deps.execFile || execFileAsync;
  try {
    const res = await execFn("rhizo", ["close", agent], {
      cwd: effectiveDir,
      timeout: 10000,
    });
    const output = String(res?.stdout || res?.stderr || "").trim();
    deps.runtime?.bumpEventSeq?.();
    return {
      content: [{ type: "text", text: `Closed worker ${agent}` }],
      structuredContent: { ok: true, agent, output },
    };
  } catch (err) {
    const detail = err?.stderr ? String(err.stderr).trim() : (err instanceof Error ? err.message : String(err));
    return toolError(`Failed to close worker ${agent}: ${detail}`);
  }
}

async function handleSendMessage(args, deps) {
  const target = args?.target;
  if (typeof target !== "string" || target.length === 0 || target.length > 128 || !TARGET_NAME_RE.test(target)) {
    return toolError("Invalid target: must match ^@?[a-zA-Z0-9][a-zA-Z0-9._:-]*$ (max 128 chars).");
  }
  const rawBody = args?.body;
  if (typeof rawBody !== "string" || rawBody.includes("\0")) {
    return toolError("Invalid body: must be a non-empty string without null bytes.");
  }
  const body = rawBody.trim();
  if (body.length === 0 || body.length > 4000) {
    return toolError("Invalid body: must be 1..4000 non-whitespace characters.");
  }
  let subject = "Dashboard Message";
  if (args?.subject !== undefined && args?.subject !== null) {
    if (typeof args.subject !== "string" || args.subject.includes("\0")) {
      return toolError("Invalid subject: must be a string without null bytes.");
    }
    const trimmedSubj = args.subject.trim();
    if (trimmedSubj.length > 200) {
      return toolError("Invalid subject: must be at most 200 characters.");
    }
    if (trimmedSubj.length > 0) {
      subject = trimmedSubj;
    }
  }

  const effectiveDir = deps.projectDir || resolveProjectDir("");
  const execFn = deps.execFile || execFileAsync;
  const cliArgs = ["send", "--to", target, "--subject", subject, "--body", body];
  const envAgent = String(process.env.RHIZO_AGENT_NAME || "").trim();
  if (!envAgent) {
    cliArgs.push("--from", "garden-dashboard");
  }
  try {
    const res = await execFn("rhizo", cliArgs, {
      cwd: effectiveDir,
      timeout: 10000,
    });
    const output = String(res?.stdout || res?.stderr || "").trim();
    deps.runtime?.bumpEventSeq?.();
    return {
      content: [{ type: "text", text: `Sent message to ${target}` }],
      structuredContent: { ok: true, target, output },
    };
  } catch (err) {
    const detail = err?.stderr ? String(err.stderr).trim() : (err instanceof Error ? err.message : String(err));
    return toolError(`Failed to send message to ${target}: ${detail}`);
  }
}

async function handlePruneStrand(args, deps) {
  const taskId = args?.taskId;
  if (typeof taskId !== "string" || taskId.length === 0 || taskId.length > 128 || !TASK_ID_RE.test(taskId)) {
    return toolError("Invalid taskId: must match ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ (max 128 chars).");
  }
  const effectiveDir = args?.projectDir
    ? resolveProjectDir(args.projectDir)
    : deps.projectDir || resolveProjectDir("");
  const { prefix } = resolveRedisConfig({ projectDir: effectiveDir, ...deps.redisConfig });
  const normTaskId = taskId.toLowerCase();
  const existsSyncFn = deps.existsSync || fs.existsSync;
  const execFn = deps.execFile || execFileAsync;

  return withRedisClient(deps, effectiveDir, async (redisClient) => {
    let strand = null;
    try {
      const snap = deps.runtime
        ? await deps.runtime.getSnapshot({ projectDir: effectiveDir })
        : await collectDashboardSnapshot({
            projectDir: effectiveDir,
            redisClient,
            existsSync: existsSyncFn,
            redisConfig: deps.redisConfig,
          });
      if (Array.isArray(snap?.strands)) {
        strand = snap.strands.find(
          (s) => String(s?.task_id || s?.id || "").toLowerCase() === normTaskId
        ) || null;
      }
    } catch {
      // Fallback to direct Redis hash lookup below.
    }

    if (!strand && typeof redisClient.command === "function") {
      const candidatePrefixes = prefix === "rhizo:" ? ["rhizo:", "vine:"] : [prefix];
      for (const pfx of candidatePrefixes) {
        try {
          const raw = await redisClient.command("HGETALL", `${pfx}strand:${normTaskId}`);
          if (Array.isArray(raw) && raw.length > 0) {
            strand = hashArrayToObject(raw);
            break;
          }
        } catch {
          // Try next prefix.
        }
      }
    }

    if (!strand) {
      return toolError(`Strand not found: ${taskId}`);
    }

    const prunability = evaluateStrandPrunable(strand, {
      existsSync: existsSyncFn,
      localMachineId: deps.localMachineId,
      localHost: deps.localHost,
      env: deps.env,
    });
    if (!prunability.prunable) {
      return toolError(prunability.reason);
    }

    const strandPath = String(strand.strand_path || strand.strandPath || "");
    const canonicalRepo = String(strand.canonical_repo || strand.canonicalRepo || "");
    let removedDir = false;

    if (!prunability.isRemote && strandPath && existsSyncFn(strandPath)) {
      const resolvedStrand = path.resolve(strandPath);
      const resolvedCanon = canonicalRepo ? path.resolve(canonicalRepo) : "";
      const resolvedProj = path.resolve(effectiveDir);
      if (
        path.isAbsolute(resolvedStrand) &&
        resolvedStrand !== "/" &&
        resolvedStrand !== resolvedProj &&
        (!resolvedCanon || resolvedStrand !== resolvedCanon)
      ) {
        if (canonicalRepo && existsSyncFn(canonicalRepo)) {
          try {
            await execFn("git", ["-C", canonicalRepo, "worktree", "remove", "--force", strandPath], {
              timeout: 10000,
            });
          } catch {
            // Rift CoW clones are not git worktrees; fall back to rmSync below.
          }
          try {
            await execFn("git", ["-C", canonicalRepo, "worktree", "prune"], {
              timeout: 10000,
            });
          } catch {
            // Ignore prune cleanup errors.
          }
        }
        if (existsSyncFn(strandPath)) {
          fs.rmSync(strandPath, { recursive: true, force: true });
          try {
            fs.rmdirSync(path.dirname(strandPath));
          } catch {
            // Ignore non-empty parent dir.
          }
        }
        removedDir = true;
      }
    }

    try {
      const luaRaw = await redisClient.evalScript(PRUNE_STRAND_LUA, [], [prefix, normTaskId, taskId]);
      const luaRes = typeof luaRaw === "string" ? JSON.parse(luaRaw) : luaRaw;
      if (luaRes && luaRes.status === "NOT_FOUND" && typeof redisClient.command === "function") {
        await redisClient.command(
          "PUBLISH",
          `${prefix}events:monitor`,
          JSON.stringify({ domain: "strand", action: "prune", id: taskId })
        );
      }
    } catch (err) {
      return toolError(`Failed to prune strand ${taskId} in Redis: ${err instanceof Error ? err.message : String(err)}`);
    }

    deps.runtime?.bumpEventSeq?.();
    return {
      content: [{ type: "text", text: `Pruned strand ${taskId}` }],
      structuredContent: {
        ok: true,
        taskId,
        state: strandStateValue(strand),
        removedDir,
      },
    };
  });
}

async function handleDlqAction(args, deps) {
  const action = args?.action;
  if (action !== "requeue" && action !== "drop") {
    return toolError("Invalid action: must be 'requeue' or 'drop'.");
  }
  const queue = args?.queue;
  if (typeof queue !== "string" || queue.length === 0 || queue.length > 128 || !QUEUE_NAME_RE.test(queue)) {
    return toolError("Invalid queue name: must match ^[a-zA-Z0-9._:-]+$ (max 128 chars).");
  }
  const taskId = args?.taskId;
  if (
    typeof taskId !== "string" ||
    taskId.includes("\0") ||
    taskId.trim().length === 0 ||
    taskId.length > 4096
  ) {
    return toolError("Invalid taskId: must be a non-empty string.");
  }

  const effectiveDir = deps.projectDir || resolveProjectDir("");
  const { prefix } = resolveRedisConfig({ projectDir: effectiveDir, ...deps.redisConfig });
  const qname = queue.toLowerCase();
  const dlqKey = `${prefix}queue:dlq:{${qname}}`;
  const queueKey = `${prefix}queue:{${qname}}`;

  return withRedisClient(deps, effectiveDir, async (redisClient) => {
    let parsed;
    try {
      const raw = await redisClient.evalScript(
        DLQ_ACTION_LUA,
        [dlqKey, queueKey],
        [prefix, qname, taskId, action]
      );
      parsed = typeof raw === "string" ? JSON.parse(raw) : raw;
    } catch (err) {
      return toolError(`DLQ action failed: ${err instanceof Error ? err.message : String(err)}`);
    }

    if (!parsed || !parsed.found) {
      return toolError(`DLQ item not found in queue '${qname}': ${taskId}`);
    }

    deps.runtime?.bumpEventSeq?.();
    return {
      content: [{ type: "text", text: `${action === "requeue" ? "Requeued" : "Dropped"} ${taskId} in ${qname}` }],
      structuredContent: {
        ok: true,
        queue: qname,
        taskId,
        action,
        remainingDlq: Number(parsed.remaining_dlq) || 0,
      },
    };
  });
}

export function isTempWorkspacePath(p) {
  if (typeof p !== "string") {
    return false;
  }
  const trimmed = p.trim();
  if (!trimmed || !path.isAbsolute(trimmed)) {
    return false;
  }
  const resolved = path.resolve(trimmed);
  const rawRoots = [
    os.tmpdir(),
    "/var/folders",
    "/private/var/folders",
    "/tmp",
    "/private/tmp",
  ];
  for (const rawRoot of rawRoots) {
    if (!rawRoot) continue;
    const roots = [path.resolve(rawRoot)];
    try {
      roots.push(fs.realpathSync(roots[0]));
    } catch {
      // Ignore roots that do not exist on this host.
    }
    for (const root of roots) {
      const cleanRoot = root.endsWith(path.sep) ? root.slice(0, -1) : root;
      if (!cleanRoot) continue;
      if (resolved === cleanRoot || resolved.startsWith(`${cleanRoot}${path.sep}`)) {
        return true;
      }
    }
  }
  return false;
}

function strandSortTimestamp(strand) {
  const raw =
    strand?.updated_at ||
    strand?.updatedAt ||
    strand?.created_at ||
    strand?.createdAt ||
    0;
  const num = Number(raw);
  if (Number.isFinite(num)) {
    return num;
  }
  const ms = Date.parse(String(raw));
  return Number.isFinite(ms) ? ms / 1000 : 0;
}

export async function collectDashboardSnapshot(options = {}) {
  const rawProjectDir =
    typeof options.projectDir === "string" && options.projectDir.trim()
      ? path.resolve(options.projectDir.trim())
      : "";
  const warnings = [];

  if (rawProjectDir && !fs.existsSync(rawProjectDir)) {
    warnings.push(`projectDir does not exist: ${rawProjectDir}`);
  }

  const effectiveDir = rawProjectDir && fs.existsSync(rawProjectDir)
    ? rawProjectDir
    : resolveProjectDir("");
  const homeDir = options.homeDir || os.homedir();
  const { prefix } = resolveRedisConfig({ projectDir: effectiveDir, ...options.redisConfig });

  let redisConnected = false;
  let rawRedisData = {
    now: Math.floor(Date.now() / 1000),
    agents: [],
    strands: [],
    queues: [],
    host_agents: [],
  };
  let ownedClient = null;
  const redisClient = options.redisClient || (() => {
    ownedClient = new RedisClient({ projectDir: effectiveDir, ...options.redisConfig });
    return ownedClient;
  })();

  let journal = [];
  let journalSource = "redis";
  const localIdentity = resolveLocalIdentity(options);

  try {
    try {
      const rawJson = await redisClient.evalScript(MONITOR_LUA, [], [prefix]);
      const parsed = typeof rawJson === "string" ? JSON.parse(rawJson) : rawJson;
      if (parsed && typeof parsed === "object") {
        rawRedisData = {
          now: Number(parsed.now) || Math.floor(Date.now() / 1000),
          agents: Array.isArray(parsed.agents) ? parsed.agents : [],
          strands: Array.isArray(parsed.strands) ? parsed.strands : [],
          queues: Array.isArray(parsed.queues) ? parsed.queues : [],
          host_agents: Array.isArray(parsed.host_agents) ? parsed.host_agents : [],
        };
        redisConnected = true;
      }
    } catch (err) {
      redisConnected = false;
      warnings.push(
        `Redis unavailable (${redisClient.redisUrl || "redis://127.0.0.1:6379"}): ${
          err instanceof Error ? err.message : String(err)
        }`
      );
    }

    if (options.readJournal) {
      journal = options.readJournal(effectiveDir);
      journalSource = "custom";
    } else if (!redisConnected) {
      journal = readJournalEntries({
        journalPath: options.journalPath,
        projectDir: effectiveDir,
        homeDir,
        tmpDir: options.tmpDir,
        limit: 500,
        ...localIdentity,
      });
      journalSource = "local_fallback";
    } else {
      const jRes = await readRedisJournal(redisClient, {
        limit: 500,
        prefixes: prefix,
        localFallbackFn: () =>
          readJournalEntries({
            journalPath: options.journalPath,
            projectDir: effectiveDir,
            homeDir,
            tmpDir: options.tmpDir,
            limit: 500,
            ...localIdentity,
          }),
        enrichEntry: (obj, epoch) =>
          enrichJournalEntry(obj, epoch, { homeDir, projectDir: effectiveDir, localIdentity }),
      });
      journal = jRes.entries;
      journalSource = jRes.source;
      if (jRes.warning) {
        warnings.push(jRes.warning);
      }
    }
  } finally {
    if (ownedClient) {
      ownedClient.close();
    }
  }

  const workers = rawRedisData.agents.map((a) => enrichWorker(a, { homeDir, ...localIdentity }));
  const agentsByName = new Map();
  for (const w of workers) {
    if (w.agent) {
      agentsByName.set(w.agent.toLowerCase(), w);
    }
  }

  const rawReports = discoverReportFiles({
    tmpDirs: options.tmpDirs,
    tmpDir: options.tmpDir,
    projectDir: effectiveDir,
  });

  const reportsByTask = new Map();
  for (const report of rawReports) {
    if (!report.taskId) continue;
    const key = report.taskId.toLowerCase();
    if (!reportsByTask.has(key)) {
      reportsByTask.set(key, []);
    }
    reportsByTask.get(key).push({
      path: report.path,
      reportUri: report.reportUri,
      name: report.name,
      kind: report.kind,
      source: "local",
      modifiedAt: report.modifiedAt,
    });
  }

  const remoteTaskIds = new Set();
  const discoveredRedisReports = [];

  const strands = rawRedisData.strands
    .filter((st) => {
      const canonicalRepo = String(st?.canonical_repo ?? st?.canonicalRepo ?? "");
      const strandPath = String(st?.strand_path ?? st?.strandPath ?? "");
      return !isTempWorkspacePath(canonicalRepo) && !isTempWorkspacePath(strandPath);
    })
    .map((st) => {
      const taskId = String(st?.task_id || st?.id || "");
      const author = String(st?.author || "");
      const auditor = String(st?.auditor || "");
      const authorWorker = author ? agentsByName.get(author.toLowerCase()) : null;
      const auditorWorker = auditor ? agentsByName.get(auditor.toLowerCase()) : null;
      const stateUpper = strandStateValue(st);
      const canonicalRepo = String(st?.canonical_repo ?? st?.canonicalRepo ?? "");
      const strandPath = String(st?.strand_path ?? st?.strandPath ?? "");
      const prunability = evaluateStrandPrunable(
        { ...st, state: stateUpper, lifecycle_state: stateUpper, strand_path: strandPath },
        { existsSync: options.existsSync, ...localIdentity }
      );
      const redisReps = discoverRedisReportsForStrand({
        ...st,
        id: String(st?.id || taskId),
        task_id: taskId,
        isRemote: prunability.isRemote,
      });
      for (const rr of redisReps) {
        discoveredRedisReports.push(rr);
      }
      if (prunability.isRemote && taskId) {
        remoteTaskIds.add(taskId.toLowerCase());
      }
      let linkedReports;
      if (prunability.isRemote) {
        // Remote strands strictly show Redis-backed reports (zero local /tmp fallback).
        linkedReports = redisReps.map((r) => ({
          path: "",
          reportUri: r.reportUri,
          name: r.name,
          kind: r.kind,
          source: "redis",
          modifiedAt: r.modifiedAt,
        }));
      } else {
        const localReps = taskId ? reportsByTask.get(taskId.toLowerCase()) || [] : [];
        const seenNames = new Set(localReps.map((r) => r.name));
        linkedReports = [...localReps];
        for (const rr of redisReps) {
          if (!seenNames.has(rr.name)) {
            seenNames.add(rr.name);
            linkedReports.push({
              path: "",
              reportUri: rr.reportUri,
              name: rr.name,
              kind: rr.kind,
              source: "redis",
              modifiedAt: rr.modifiedAt,
            });
          }
        }
      }

      return {
        ...st,
        id: String(st?.id || taskId),
        task_id: taskId,
        canonical_repo: canonicalRepo,
        strand_path: strandPath,
        state: stateUpper,
        lifecycle_state: stateUpper,
        strandDirExists: prunability.strandDirExists,
        prunable: prunability.prunable,
        isRemote: prunability.isRemote,
        authorTranscriptUri: authorWorker?.transcriptUri || "",
        auditorTranscriptUri: auditorWorker?.transcriptUri || "",
        reports: linkedReports,
      };
    });

  strands.sort((a, b) => {
    const diff = strandSortTimestamp(b) - strandSortTimestamp(a);
    if (diff !== 0) return diff;
    return String(a.task_id || a.id || "").localeCompare(String(b.task_id || b.id || ""));
  });

  const strandsByTask = new Map();
  const strandsBySeed = new Map();
  for (const st of strands) {
    if (st.task_id) {
      strandsByTask.set(st.task_id.toLowerCase(), st);
    }
    if (st.seed_id) {
      strandsBySeed.set(String(st.seed_id).toLowerCase(), st);
    }
  }

  const rawSeeds = options.readSeeds
    ? options.readSeeds(effectiveDir)
    : readSeedsFromProjectDir(effectiveDir);

  const seeds = rawSeeds.map((seed) => {
    const key = String(seed.id || "").toLowerCase();
    const linkedStrand = (key && (strandsBySeed.get(key) || strandsByTask.get(key))) || null;
    return {
      ...seed,
      strandId: linkedStrand ? linkedStrand.task_id : "",
      transcriptUri: linkedStrand
        ? linkedStrand.authorTranscriptUri || linkedStrand.auditorTranscriptUri || ""
        : "",
    };
  });

  const localReportsFiltered = rawReports
    .filter((rep) => !rep.taskId || !remoteTaskIds.has(rep.taskId.toLowerCase()))
    .map((rep) => ({ ...rep, source: "local" }));
  const seenReportKeys = new Set(
    localReportsFiltered.map((r) => `${String(r.taskId || "").toLowerCase()}::${r.name}`)
  );
  const combinedReports = [...localReportsFiltered];
  for (const rr of discoveredRedisReports) {
    const key = `${String(rr.taskId || "").toLowerCase()}::${rr.name}`;
    if (!seenReportKeys.has(key)) {
      seenReportKeys.add(key);
      combinedReports.push(rr);
    }
  }

  const reports = combinedReports.map((rep) => {
    const linkedStrand = rep.taskId ? strandsByTask.get(rep.taskId.toLowerCase()) : null;
    const author = linkedStrand?.author || "";
    const auditor = linkedStrand?.auditor || "";
    const authorTranscriptUri =
      linkedStrand?.authorTranscriptUri ||
      (author ? agentsByName.get(author.toLowerCase())?.transcriptUri || "" : "");
    const auditorTranscriptUri =
      linkedStrand?.auditorTranscriptUri ||
      (auditor ? agentsByName.get(auditor.toLowerCase())?.transcriptUri || "" : "");

    return {
      ...rep,
      project: linkedStrand?.project || rep.project || "",
      author,
      auditor,
      authorTranscriptUri,
      auditorTranscriptUri,
    };
  });

  const docs = discoverProjectDocs(effectiveDir);

  const queues = (Array.isArray(rawRedisData.queues) ? rawRedisData.queues : []).map((q) => ({
    queue: String(q?.queue || ""),
    pending: Number(q?.pending) || 0,
    affinity_pending: Number(q?.affinity_pending) || 0,
    unmatched_affinity: Number(q?.unmatched_affinity) || 0,
    inflight: Number(q?.inflight) || 0,
    dlq: Number(q?.dlq) || 0,
    dlq_items: Array.isArray(q?.dlq_items)
      ? q.dlq_items.map((item) => ({
          task_id: String(item?.task_id || ""),
          payload_preview: String(item?.payload_preview || ""),
          raw: String(item?.raw || ""),
        }))
      : [],
  }));
  const hostAgents = (Array.isArray(rawRedisData.host_agents) ? rawRedisData.host_agents : []).map((ha) => ({
    host: String(ha?.host || ""),
    machine_id: String(ha?.machine_id || ""),
    os: String(ha?.os || ""),
    arch: String(ha?.arch || ""),
    capabilities: Array.isArray(ha?.capabilities) ? ha.capabilities : [],
    repos: Array.isArray(ha?.repos) ? ha.repos : [],
    allow_remote_launch: Boolean(ha?.allow_remote_launch),
    agent_name: String(ha?.agent_name || ""),
    updated_at: Number(ha?.updated_at) || 0,
  }));
  const queueItemCount = queues.reduce(
    (acc, q) => acc + q.pending + q.affinity_pending + q.inflight + q.dlq,
    0
  );
  const unmatchedAffinityCount = queues.reduce(
    (acc, q) => acc + q.unmatched_affinity,
    0
  );

  const terminalStrandStates = new Set(["WOVEN", "ARCHIVED", "CLOSED"]);
  const summary = {
    strandCount: strands.length,
    activeStrandCount: strands.filter((s) => !terminalStrandStates.has(strandStateValue(s))).length,
    submittedStrandCount: strands.filter((s) => strandStateValue(s) === "SUBMITTED").length,
    ratifiedStrandCount: strands.filter((s) => strandStateValue(s) === "RATIFIED").length,
    rejectedStrandCount: strands.filter((s) => strandStateValue(s) === "REJECTED").length,
    wovenStrandCount: strands.filter((s) => strandStateValue(s) === "WOVEN").length,
    workerCount: workers.length,
    activeWorkerCount: workers.filter((w) => w.status === "ACTIVE").length,
    listeningWorkerCount: workers.filter((w) => w.listener === "LISTENING").length,
    seedCount: seeds.length,
    openSeedCount: seeds.filter(
      (s) => !CLOSED_SEED_STATES.has(String(s?.status || "").toUpperCase())
    ).length,
    reportCount: reports.length,
    journalCount: journal.length,
    queueCount: queues.length,
    queueItemCount,
    unmatchedAffinityCount,
    hostAgentCount: hostAgents.length,
    warningCount: warnings.length,
  };

  return {
    generatedAt: new Date().toISOString(),
    eventSeq: options.eventSeq ?? 1,
    redisConnected,
    projectDir: effectiveDir,
    project: path.basename(effectiveDir),
    localHost: localIdentity.localHost,
    localMachineId: localIdentity.localMachineId,
    summary,
    journalCount: journal.length,
    journalSource,
    queueItemCount,
    workers,
    strands,
    seeds,
    reports,
    journal,
    queues,
    hostAgents,
    docs,
    warnings,
  };
}

export function createDashboardRuntime(options = {}) {
  const projectDir = resolveProjectDir(options.projectDir || "");
  const redisClient = options.redisClient || new RedisClient({ projectDir, ...options.redisConfig });
  const subscriber =
    options.subscriber === null
      ? null
      : options.subscriber || new RedisSubscriber({ projectDir, ...options.redisConfig });
  const workerReaper =
    options.workerReaper ||
    createWorkerReaper({
      env: options.env || process.env,
      runCli: options.reaperRunCli,
    });
  if (options.startReaper !== false && typeof workerReaper.start === "function") {
    workerReaper.start();
  }

  let eventSeq = options.initialEventSeq ?? 1;
  let closed = false;
  const waiters = new Set();

  function notifyWaiters() {
    for (const waiter of Array.from(waiters)) {
      if (eventSeq > waiter.sinceSeq) {
        waiters.delete(waiter);
        clearTimeout(waiter.timer);
        waiter.resolve({ changed: true, eventSeq });
      }
    }
  }

  function bumpEventSeq() {
    eventSeq += 1;
    notifyWaiters();
    return eventSeq;
  }

  if (subscriber) {
    subscriber.on("error", () => {
      // Errors are surfaced via redisConnected=false in snapshots; keep listener attached.
    });
    subscriber.on("message", () => {
      bumpEventSeq();
    });
    subscriber.on("connected", () => {
      bumpEventSeq();
    });
    if (options.autoStartSubscriber !== false && typeof subscriber.start === "function") {
      subscriber.start();
    }
  }

  async function getSnapshot(snapshotOptions = {}) {
    return collectDashboardSnapshot({
      ...options,
      ...snapshotOptions,
      redisClient,
      eventSeq,
    });
  }

  async function waitForEvent({ sinceSeq = 0, projectDir: reqProjectDir, timeoutMs = DEFAULT_WAIT_TIMEOUT_MS } = {}) {
    const normalizedSince = Number.isFinite(Number(sinceSeq)) ? Number(sinceSeq) : 0;
    const clampedTimeout = Math.max(
      0,
      Math.min(MAX_WAIT_TIMEOUT_MS, Number.isFinite(Number(timeoutMs)) ? Number(timeoutMs) : DEFAULT_WAIT_TIMEOUT_MS)
    );

    if (closed) {
      return { changed: false, eventSeq };
    }

    if (eventSeq > normalizedSince) {
      const snapshot = await getSnapshot({ projectDir: reqProjectDir });
      return { changed: true, eventSeq, snapshot };
    }

    if (clampedTimeout <= 0) {
      return { changed: false, eventSeq };
    }

    const waitRes = await new Promise((resolve) => {
      const waiter = {
        sinceSeq: normalizedSince,
        resolve,
        timer: setTimeout(() => {
          waiters.delete(waiter);
          resolve({ changed: false, eventSeq });
        }, clampedTimeout),
      };
      waiter.timer.unref?.();
      waiters.add(waiter);
    });

    if (waitRes.changed) {
      const snapshot = await getSnapshot({ projectDir: reqProjectDir });
      return { changed: true, eventSeq, snapshot };
    }
    return { changed: false, eventSeq };
  }

  function close() {
    if (closed) return;
    closed = true;
    for (const waiter of Array.from(waiters)) {
      waiters.delete(waiter);
      clearTimeout(waiter.timer);
      waiter.resolve({ changed: false, eventSeq });
    }
    if (workerReaper && typeof workerReaper.close === "function") {
      workerReaper.close();
    }
    if (subscriber && typeof subscriber.close === "function") {
      subscriber.close();
    }
    if (redisClient && typeof redisClient.close === "function") {
      redisClient.close();
    }
  }

  return {
    get eventSeq() {
      return eventSeq;
    },
    redisClient,
    workerReaper,
    bumpEventSeq,
    getSnapshot,
    waitForEvent,
    close,
  };
}

function formatSnapshotSummary(snapshot) {
  const s = snapshot.summary;
  const connLabel = snapshot.redisConnected ? "Redis connected" : "Redis offline";
  const lines = [
    `Garden Dashboard (${snapshot.project}) — ${connLabel} — ${snapshot.generatedAt}`,
    `Workers: ${s.activeWorkerCount} active, ${s.listeningWorkerCount} listening / ${s.workerCount} total`,
    `Strands: ${s.activeStrandCount} active / ${s.strandCount} total (submitted: ${s.submittedStrandCount}, ratified: ${s.ratifiedStrandCount}, rejected: ${s.rejectedStrandCount})`,
    `Seeds:   ${s.openSeedCount} open / ${s.seedCount} total`,
    `Reports: ${s.reportCount} discovered`,
    `Journal: ${s.journalCount ?? 0} entries`,
  ];
  if ((snapshot.queueItemCount ?? 0) > 0) {
    lines.push(`Queues:  ${snapshot.queueItemCount} items (${(snapshot.queues || []).length} queues)`);
  }

  if (snapshot.strands.length > 0) {
    lines.push("", "Strands:");
    for (const st of snapshot.strands.slice(0, 12)) {
      const who = st.author || "unassigned";
      lines.push(`- [${st.lifecycle_state}] ${st.task_id} (${who})`);
    }
    if (snapshot.strands.length > 12) {
      lines.push(`- ... and ${snapshot.strands.length - 12} more strands`);
    }
  }

  if (snapshot.seeds.length > 0) {
    const openSeeds = snapshot.seeds.filter(
      (seed) => !CLOSED_SEED_STATES.has(String(seed.status || "").toUpperCase())
    );
    if (openSeeds.length > 0) {
      lines.push("", "Open Seeds:");
      for (const seed of openSeeds.slice(0, 10)) {
        lines.push(`- [${seed.status || "SOWN"}] ${seed.title || seed.id} (${seed.id})`);
      }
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

function resolveDashboardSnapshot(projectDir, deps) {
  return deps.runtime
    ? deps.runtime.getSnapshot({
        projectDir,
        tmpDirs: deps.tmpDirs,
        tmpDir: deps.tmpDir,
        homeDir: deps.homeDir,
        journalPath: deps.journalPath,
        readSeeds: deps.readSeeds,
        readJournal: deps.readJournal,
      })
    : collectDashboardSnapshot({
        projectDir,
        redisClient: deps.redisClient,
        tmpDirs: deps.tmpDirs,
        tmpDir: deps.tmpDir,
        homeDir: deps.homeDir,
        journalPath: deps.journalPath,
        readSeeds: deps.readSeeds,
        readJournal: deps.readJournal,
      });
}

function resolveWaitEvent({ sinceSeq, projectDir, timeoutMs }, deps) {
  if (deps.runtime) {
    return deps.runtime.waitForEvent({ sinceSeq, projectDir, timeoutMs });
  }
  const normalizedSince = Number.isFinite(Number(sinceSeq)) ? Number(sinceSeq) : 0;
  return Promise.resolve({ changed: false, eventSeq: normalizedSince });
}

function resolveReportRead(queryOrArgs, projectDir, deps) {
  const effectiveProjectDir = projectDir
    ? resolveProjectDir(projectDir)
    : deps.projectDir || resolveProjectDir("");
  const args =
    typeof queryOrArgs === "string"
      ? { source: "local", path: queryOrArgs }
      : queryOrArgs && typeof queryOrArgs === "object"
      ? queryOrArgs
      : {};
  return resolveUnifiedReportRead(args, effectiveProjectDir, {
    ...deps,
    readLocalReport: readAllowedReport,
  });
}

function formatReportPayload(report) {
  if (report.source === "redis") {
    return {
      source: "redis",
      reportUri: report.reportUri,
      taskId: report.taskId,
      name: report.name,
      content: report.content,
      sha256: report.sha256,
      bytes: report.bytes,
      origBytes: report.origBytes,
      truncated: report.truncated,
      headCommit: report.headCommit,
      mergeTreeSha: report.mergeTreeSha,
      auditRound: report.auditRound,
      machineId: report.machineId,
      writtenAt: report.writtenAt,
      sizeBytes: report.sizeBytes,
      modifiedAt: report.modifiedAt,
    };
  }
  return {
    source: report.source || "local",
    path: report.path,
    requestedPath: report.requestedPath,
    name: report.name,
    sizeBytes: report.sizeBytes,
    modifiedAt: report.modifiedAt,
    content: report.content,
  };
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
          name: "garden",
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
      if (uri === APP_RESOURCE_URI) {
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

      let parsedUri = null;
      if (typeof uri === "string" && uri) {
        try {
          parsedUri = new URL(uri);
        } catch {
          parsedUri = null;
        }
      }
      if (!parsedUri || parsedUri.protocol !== "ui:" || parsedUri.hostname !== "garden") {
        return rpcError(id, -32002, `Resource not found: ${String(uri || "")}`);
      }

      const projectDir = parsedUri.searchParams.get("projectDir") || undefined;

      if (parsedUri.pathname === "/state") {
        const snapshot = await resolveDashboardSnapshot(projectDir, deps);
        return rpcResult(id, {
          contents: [
            {
              uri,
              mimeType: "application/json",
              text: JSON.stringify(snapshot),
            },
          ],
        });
      }

      if (parsedUri.pathname === "/events") {
        const rawSince = parsedUri.searchParams.get("sinceSeq");
        const rawTimeout = parsedUri.searchParams.get("timeoutMs");
        const parsedTimeout = rawTimeout !== null && rawTimeout !== "" ? Number(rawTimeout) : NaN;
        const resourceTimeoutMs = Number.isFinite(parsedTimeout)
          ? Math.max(0, Math.min(MAX_RESOURCE_WAIT_TIMEOUT_MS, parsedTimeout))
          : DEFAULT_RESOURCE_WAIT_TIMEOUT_MS;
        const payload = await resolveWaitEvent(
          {
            sinceSeq: rawSince !== null && rawSince !== "" ? Number(rawSince) : 0,
            projectDir,
            timeoutMs: resourceTimeoutMs,
          },
          deps
        );
        return rpcResult(id, {
          contents: [
            {
              uri,
              mimeType: "application/json",
              text: JSON.stringify(payload),
            },
          ],
        });
      }

      if (parsedUri.pathname === "/report") {
        const sourceParam = (parsedUri.searchParams.get("source") || "").trim().toLowerCase();
        if (sourceParam === "redis") {
          const taskId = parsedUri.searchParams.get("taskId") || "";
          const name = parsedUri.searchParams.get("name") || "";
          const report = await resolveReportRead(
            { source: "redis", taskId, name },
            projectDir,
            deps
          );
          if (!report.ok) {
            return rpcError(
              id,
              report.code === "invalid_report_param" ? -32602 : -32002,
              report.error,
              report.code ? { code: report.code } : undefined
            );
          }
          return rpcResult(id, {
            contents: [
              {
                uri,
                mimeType: "application/json",
                text: JSON.stringify(formatReportPayload(report)),
              },
            ],
          });
        }

        const reportPath = parsedUri.searchParams.get("path");
        if (!reportPath || !reportPath.trim()) {
          return rpcError(id, -32602, "Missing required file path.");
        }
        const report = await resolveReportRead(
          {
            source: "local",
            path: reportPath,
            isRemote: parsedUri.searchParams.get("isRemote") === "true",
          },
          projectDir,
          deps
        );
        if (!report.ok) {
          return rpcError(
            id,
            -32002,
            report.error,
            report.code ? { code: report.code } : undefined
          );
        }
        return rpcResult(id, {
          contents: [
            {
              uri,
              mimeType: "application/json",
              text: JSON.stringify(formatReportPayload(report)),
            },
          ],
        });
      }

      return rpcError(id, -32002, `Resource not found: ${String(uri || "")}`);
    }

    case "tools/call": {
      const toolName = params?.name;
      const args = params?.arguments && typeof params.arguments === "object" ? params.arguments : {};

      if (toolName === "garden_dashboard" || toolName === "garden_refresh_state") {
        const snapshot = await resolveDashboardSnapshot(args.projectDir, deps);
        return rpcResult(id, {
          content: [{ type: "text", text: formatSnapshotSummary(snapshot) }],
          structuredContent: snapshot,
        });
      }

      if (toolName === "garden_wait_event") {
        const payload = await resolveWaitEvent(
          {
            sinceSeq: args.sinceSeq,
            projectDir: args.projectDir,
            timeoutMs: args.timeoutMs,
          },
          deps
        );
        return rpcResult(id, {
          content: [
            {
              type: "text",
              text: payload.changed
                ? `Event ${payload.eventSeq}`
                : `Keepalive (${payload.eventSeq})`,
            },
          ],
          structuredContent: payload,
        });
      }

      if (toolName === "garden_read_report") {
        const report = await resolveReportRead(args, args.projectDir, deps);
        if (!report.ok) {
          return rpcResult(id, {
            isError: true,
            content: [{ type: "text", text: report.error }],
            ...(report.code ? { structuredContent: { ok: false, code: report.code, error: report.error } } : {}),
          });
        }
        return rpcResult(id, {
          content: [{ type: "text", text: report.content }],
          structuredContent: formatReportPayload(report),
        });
      }

      if (toolName === "garden_close_worker") {
        return rpcResult(id, await handleCloseWorker(args, deps));
      }

      if (toolName === "garden_send_message") {
        return rpcResult(id, await handleSendMessage(args, deps));
      }

      if (toolName === "garden_prune_strand") {
        return rpcResult(id, await handlePruneStrand(args, deps));
      }

      if (toolName === "garden_dlq_action") {
        return rpcResult(id, await handleDlqAction(args, deps));
      }

      if (AGENT_TOOL_NAMES.has(toolName)) {
        const agentDeps = {
          ...deps,
          workerReaper: deps.workerReaper || deps.runtime?.workerReaper,
        };
        return rpcResult(id, await handleAgentToolCall(toolName, args, agentDeps));
      }

      return rpcError(id, -32602, `Unknown tool: ${String(toolName || "")}`);
    }

    default:
      return rpcError(id, -32601, `Method not found: ${method}`);
  }
}

function startStdioServer(deps = {}) {
  const runtime = deps.runtime || createDashboardRuntime(deps);
  const serverDeps = { ...deps, runtime };

  const rl = readline.createInterface({
    input: process.stdin,
    crlfDelay: Infinity,
  });

  let closed = false;
  const shutdown = () => {
    if (closed) return;
    closed = true;
    runtime.close();
    rl.close();
    process.stdin.pause?.();
  };

  rl.on("close", shutdown);
  process.stdin.on("end", shutdown);
  process.on("SIGINT", shutdown);
  process.on("SIGTERM", shutdown);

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
      const response = await handleJsonRpcMessage(msg, serverDeps);
      if (response !== null && !closed) {
        process.stdout.write(`${JSON.stringify(response)}\n`);
      }
    } catch (err) {
      if (msg && Object.prototype.hasOwnProperty.call(msg, "id") && !closed) {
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

async function startMain(argv = process.argv.slice(2), env = process.env) {
  const opts = parseCliOptions(argv, env);
  if (opts.transport === "http") {
    const runtime = createDashboardRuntime({});
    const serverDeps = { runtime };
    const handle = await startHttpServer({
      handleRequest: (msg) => handleJsonRpcMessage(msg, serverDeps),
      version: SERVER_VERSION,
      host: opts.host,
      port: opts.port,
      authToken: opts.authToken,
      onClose: () => runtime.close(),
    });
    const shutdown = () => {
      handle.close().catch(() => {});
    };
    process.on("SIGINT", shutdown);
    process.on("SIGTERM", shutdown);
    process.stderr.write(
      `[garden-mcp] Streamable HTTP listening on http://${handle.host}:${handle.port}/mcp (health: /healthz)\n`
    );
    return;
  }
  startStdioServer();
}

if (isMainEntrypoint()) {
  startMain().catch((err) => {
    process.stderr.write(`[garden-mcp] Fatal startup error: ${err instanceof Error ? err.message : String(err)}\n`);
    process.exit(1);
  });
}
