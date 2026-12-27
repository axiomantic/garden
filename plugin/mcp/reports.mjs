// plugin/mcp/reports.mjs
// Unified Redis-backed and local path-jailed report resolution for Garden MCP.

import { RedisClient, resolveRedisConfig } from "./redis-client.mjs";

const INVALID_PARAM_RE = /[\s/\\\0]|\.\./;

export function isValidRedisReportParam(val) {
  if (typeof val !== "string" || val.length === 0) {
    return false;
  }
  if (val === "." || INVALID_PARAM_RE.test(val)) {
    return false;
  }
  return true;
}

export function buildRedisReportUri(taskId, name) {
  if (!isValidRedisReportParam(taskId) || !isValidRedisReportParam(name)) {
    return "";
  }
  return (
    "ui://garden/report?source=redis&taskId=" +
    encodeURIComponent(taskId) +
    "&name=" +
    encodeURIComponent(name)
  );
}

function hashArrayToObject(raw) {
  const obj = {};
  if (!Array.isArray(raw)) return obj;
  for (let i = 0; i + 1 < raw.length; i += 2) {
    obj[String(raw[i])] = String(raw[i + 1] ?? "");
  }
  return obj;
}

export function buildCandidatePrefixes(prefixes) {
  const ordered = [];
  if (Array.isArray(prefixes)) {
    for (const p of prefixes) {
      if (typeof p === "string" && p.trim()) ordered.push(p.trim());
    }
    return Array.from(new Set(ordered));
  }
  if (typeof prefixes === "string" && prefixes.trim()) {
    const trimmed = prefixes.trim();
    if (trimmed === "rhizo:" || trimmed === "vine:") {
      return [trimmed, trimmed === "rhizo:" ? "vine:" : "rhizo:"];
    }
    return [trimmed];
  }
  return ["vine:", "rhizo:"];
}

export async function readRedisReport(redisClient, taskId, name, prefixes) {
  if (!isValidRedisReportParam(taskId) || !isValidRedisReportParam(name)) {
    return {
      ok: false,
      code: "invalid_report_param",
      error: "Invalid Redis report parameter: taskId and name must be non-empty without '..', '/', '\\', or whitespace.",
    };
  }
  if (!redisClient || typeof redisClient.command !== "function") {
    return {
      ok: false,
      code: "remote_report_unavailable",
      error: `Redis unavailable; remote report ${taskId}/${name} cannot be loaded.`,
    };
  }

  const candidatePrefixes = buildCandidatePrefixes(prefixes);
  const taskIdCandidates =
    taskId.toLowerCase() === taskId ? [taskId] : [taskId, taskId.toLowerCase()];

  let lastError = "";
  for (const pfx of candidatePrefixes) {
    for (const tid of taskIdCandidates) {
      const key = `${pfx}strand_report:${tid}:${name}`;
      let raw;
      try {
        raw = await redisClient.command("HGETALL", key);
      } catch (err) {
        lastError = err instanceof Error ? err.message : String(err);
        continue;
      }
      if (!Array.isArray(raw) || raw.length === 0) {
        continue;
      }
      const h = hashArrayToObject(raw);
      const content = String(h.content ?? "");
      const fallbackBytes = Buffer.byteLength(content, "utf8");
      const parsedBytes = Number(h.bytes);
      const bytes = Number.isFinite(parsedBytes) ? parsedBytes : fallbackBytes;
      const parsedOrig = Number(h.orig_bytes);
      const origBytes = Number.isFinite(parsedOrig) ? parsedOrig : bytes;
      const truncated = String(h.truncated || "").toLowerCase() === "true";

      return {
        ok: true,
        taskId,
        name,
        content,
        sha256: String(h.sha256 || ""),
        bytes,
        origBytes,
        truncated,
        headCommit: String(h.head_commit || ""),
        mergeTreeSha: String(h.merge_tree_sha || ""),
        auditRound: String(h.audit_round || ""),
        machineId: String(h.machine_id || ""),
        writtenAt: String(h.written_at || ""),
        sizeBytes: bytes,
        modifiedAt: String(h.written_at || ""),
        source: "redis",
        reportUri: buildRedisReportUri(taskId, name),
      };
    }
  }

  return {
    ok: false,
    code: "remote_report_unavailable",
    error: lastError
      ? `Redis report unavailable for ${taskId}/${name}: ${lastError}`
      : `Redis report unavailable for ${taskId}/${name}.`,
  };
}

export function discoverRedisReportsForStrand(strand) {
  if (!strand || !Array.isArray(strand.redis_reports)) {
    return [];
  }
  const taskId = String(strand.task_id || strand.id || "").trim();
  if (!isValidRedisReportParam(taskId)) {
    return [];
  }
  const seen = new Set();
  const reports = [];
  const rawTs = Number(strand.updated_at || strand.created_at || 0);
  const modifiedAt =
    Number.isFinite(rawTs) && rawTs > 0
      ? new Date(rawTs > 1e12 ? rawTs : rawTs * 1000).toISOString()
      : "";

  for (const rawName of strand.redis_reports) {
    const name = String(rawName || "").trim();
    if (!isValidRedisReportParam(name) || seen.has(name)) {
      continue;
    }
    seen.add(name);
    reports.push({
      path: "",
      reportUri: buildRedisReportUri(taskId, name),
      name,
      kind: name.startsWith("gate") ? "gate" : "audit",
      scope: "",
      taskId,
      project: String(strand.project || ""),
      source: "redis",
      host: String(strand.host || ""),
      machine_id: String(strand.machine_id || ""),
      headCommit: String(strand.head_commit || ""),
      mergeTreeSha: String(strand.merge_tree_sha || ""),
      auditRound: String(strand.audit_round || ""),
      modifiedAt,
      isRemote: Boolean(strand.isRemote),
    });
  }

  reports.sort((a, b) => a.name.localeCompare(b.name));
  return reports;
}

export async function resolveUnifiedReportRead(queryOrArgs, projectDir, deps = {}) {
  const args = queryOrArgs && typeof queryOrArgs === "object" ? queryOrArgs : {};
  const source = String(args.source || "").trim().toLowerCase();

  if (source === "redis") {
    const taskId = args.taskId;
    const name = args.name;
    if (!isValidRedisReportParam(taskId) || !isValidRedisReportParam(name)) {
      return {
        ok: false,
        code: "invalid_report_param",
        error: "Invalid Redis report parameter: taskId and name must be non-empty without '..', '/', '\\', or whitespace.",
      };
    }

    const existing = deps.redisClient || deps.runtime?.redisClient;
    let ownedClient = null;
    let client = existing;
    if (!client) {
      ownedClient = new RedisClient({ projectDir, ...deps.redisConfig });
      client = ownedClient;
    }
    try {
      const configuredPrefix =
        deps.prefix || resolveRedisConfig({ projectDir, ...deps.redisConfig }).prefix;
      const prefixes = buildCandidatePrefixes(deps.prefixes || configuredPrefix);
      return await readRedisReport(client, taskId, name, prefixes);
    } finally {
      if (ownedClient) {
        ownedClient.close();
      }
    }
  }

  const isRemote = args.isRemote === true || deps.isRemote === true;
  if (isRemote) {
    return {
      ok: false,
      code: "remote_report_unavailable",
      error: "Remote strand report is unavailable in Redis; refusing stale local filesystem fallback.",
    };
  }

  if (typeof deps.readLocalReport !== "function") {
    return {
      ok: false,
      code: "local_reader_unavailable",
      error: "Local report reader is not configured.",
    };
  }

  const localRes = deps.readLocalReport(args.path, {
    tmpDir: deps.tmpDir,
    projectDir,
    homeDir: deps.homeDir,
    journalPath: deps.journalPath,
  });
  if (!localRes || !localRes.ok) {
    return localRes || { ok: false, error: "Failed to read local report." };
  }
  return {
    ...localRes,
    source: "local",
  };
}
