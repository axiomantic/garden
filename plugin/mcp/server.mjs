#!/usr/bin/env node
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import readline from "node:readline";
import { fileURLToPath, pathToFileURL } from "node:url";

import { RedisClient, RedisSubscriber, resolveRedisConfig } from "./redis-client.mjs";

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
  return "0.2.39";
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
      "App-only path-jailed reader for Gate/Audit reports under /tmp/vine-* or /tmp/garden-*, .garden/seeds/*.toml, or project docs.",
    inputSchema: {
      type: "object",
      properties: {
        path: {
          type: "string",
          description:
            "Absolute path to an allowed report, seed TOML, or project doc file.",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory anchoring .garden/seeds and project docs.",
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

export function readJournalEntries(options = {}) {
  const homeDir = options.homeDir || os.homedir();
  const projectDir = options.projectDir ? path.resolve(options.projectDir) : "";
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

  return parsedRows.slice(0, maxEntries).map(({ obj, epoch }) => {
    const convId = String(obj.conversation_id || "").trim();
    let transcriptFile = resolveExistingFile(obj.transcript_path);
    if (!transcriptFile && isSafeConversationId(convId)) {
      transcriptFile = resolveExistingFile(brainTranscriptPath(homeDir, convId));
    }

    const details = obj.details && typeof obj.details === "object" && !Array.isArray(obj.details)
      ? obj.details
      : null;

    let reportFile = null;
    if (details) {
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
    };
  });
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

export function enrichWorker(raw, options = {}) {
  const homeDir = options.homeDir || os.homedir();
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
    agentType === "antigravity" && conversationId
      ? `conversation://${conversationId}`
      : "";

  let transcriptPath = "";
  let transcriptUri = "";
  if (isSafeConversationId(conversationId)) {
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
    activity: String(raw?.activity || ""),
    session_id: rawSession,
    agy_conversation_id: rawConv,
    host: String(raw?.host || ""),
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
  let rawRedisData = { now: Math.floor(Date.now() / 1000), agents: [], strands: [] };
  let ownedClient = null;
  const redisClient = options.redisClient || (() => {
    ownedClient = new RedisClient({ projectDir: effectiveDir, ...options.redisConfig });
    return ownedClient;
  })();

  try {
    const rawJson = await redisClient.evalScript(MONITOR_LUA, [], [prefix]);
    const parsed = typeof rawJson === "string" ? JSON.parse(rawJson) : rawJson;
    if (parsed && typeof parsed === "object") {
      rawRedisData = {
        now: Number(parsed.now) || Math.floor(Date.now() / 1000),
        agents: Array.isArray(parsed.agents) ? parsed.agents : [],
        strands: Array.isArray(parsed.strands) ? parsed.strands : [],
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
  } finally {
    if (ownedClient) {
      ownedClient.close();
    }
  }

  const workers = rawRedisData.agents.map((a) => enrichWorker(a, { homeDir }));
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
      modifiedAt: report.modifiedAt,
    });
  }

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
      const linkedReports = taskId ? reportsByTask.get(taskId.toLowerCase()) || [] : [];
      const stateUpper = strandStateValue(st);
      const canonicalRepo = String(st?.canonical_repo ?? st?.canonicalRepo ?? "");
      const strandPath = String(st?.strand_path ?? st?.strandPath ?? "");

      return {
        ...st,
        id: String(st?.id || taskId),
        task_id: taskId,
        canonical_repo: canonicalRepo,
        strand_path: strandPath,
        state: stateUpper,
        lifecycle_state: stateUpper,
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

  const reports = rawReports.map((rep) => {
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
  const journal = options.readJournal
    ? options.readJournal(effectiveDir)
    : readJournalEntries({
        journalPath: options.journalPath,
        projectDir: effectiveDir,
        homeDir,
        tmpDir: options.tmpDir,
        limit: 500,
      });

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
    warningCount: warnings.length,
  };

  return {
    generatedAt: new Date().toISOString(),
    eventSeq: options.eventSeq ?? 1,
    redisConnected,
    projectDir: effectiveDir,
    project: path.basename(effectiveDir),
    summary,
    journalCount: journal.length,
    workers,
    strands,
    seeds,
    reports,
    journal,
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
        const snapshot = deps.runtime
          ? await deps.runtime.getSnapshot({
              projectDir: args.projectDir,
              tmpDirs: deps.tmpDirs,
              tmpDir: deps.tmpDir,
              homeDir: deps.homeDir,
              journalPath: deps.journalPath,
              readSeeds: deps.readSeeds,
              readJournal: deps.readJournal,
            })
          : await collectDashboardSnapshot({
              projectDir: args.projectDir,
              redisClient: deps.redisClient,
              tmpDirs: deps.tmpDirs,
              tmpDir: deps.tmpDir,
              homeDir: deps.homeDir,
              journalPath: deps.journalPath,
              readSeeds: deps.readSeeds,
              readJournal: deps.readJournal,
            });
        return rpcResult(id, {
          content: [{ type: "text", text: formatSnapshotSummary(snapshot) }],
          structuredContent: snapshot,
        });
      }

      if (toolName === "garden_wait_event") {
        const payload = deps.runtime
          ? await deps.runtime.waitForEvent({
              sinceSeq: args.sinceSeq,
              projectDir: args.projectDir,
              timeoutMs: args.timeoutMs,
            })
          : { changed: false, eventSeq: Number(args.sinceSeq) || 0 };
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
        const effectiveProjectDir = args.projectDir
          ? resolveProjectDir(args.projectDir)
          : deps.projectDir || resolveProjectDir("");
        const report = readAllowedReport(args.path, {
          tmpDir: deps.tmpDir,
          projectDir: effectiveProjectDir,
          homeDir: deps.homeDir,
          journalPath: deps.journalPath,
        });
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

if (isMainEntrypoint()) {
  startStdioServer();
}
