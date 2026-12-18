import { runCli as defaultRunCli } from "./agent-tools.mjs";

export const DEFAULT_WORKER_IDLE_TTL_MINUTES = 30;
export const DEFAULT_REAPER_SWEEP_INTERVAL_MS = 60000;
export const DEFAULT_BOOT_GRACE_MS = 60000;

const ACTIVE_STATUSES = new Set(["BUSY", "WORKING", "IN_PROGRESS"]);
const EXITED_STATUSES = new Set(["CLOSED", "OFFLINE", "EXITED", "DEAD"]);

function leadingToken(raw) {
  return String(raw ?? "").trim().toUpperCase().split(/[\s(]/)[0] || "";
}

export function parseIdleTtlMinutes(raw, fallback = DEFAULT_WORKER_IDLE_TTL_MINUTES) {
  if (raw === undefined || raw === null) {
    return fallback;
  }
  if (typeof raw === "string" && raw.trim() === "") {
    return fallback;
  }
  if (typeof raw === "boolean") {
    return fallback;
  }
  const n = Number(raw);
  if (!Number.isFinite(n) || n < 0) {
    return fallback;
  }
  return n;
}

function normalizeWorkerNames(workers) {
  if (!Array.isArray(workers)) {
    return [];
  }
  const seen = new Set();
  const out = [];
  for (const item of workers) {
    const name = typeof item === "string" ? item.trim() : typeof item?.name === "string" ? item.name.trim() : "";
    if (!name) continue;
    const key = name.toLowerCase();
    if (!seen.has(key)) {
      seen.add(key);
      out.push(name);
    }
  }
  return out;
}

function parseTimestampMs(raw) {
  if (typeof raw === "number") {
    if (!Number.isFinite(raw) || raw <= 0) return 0;
    return raw < 1e12 ? raw * 1000 : raw;
  }
  if (typeof raw === "string") {
    const trimmed = raw.trim();
    if (!trimmed) return 0;
    const num = Number(trimmed);
    if (Number.isFinite(num) && num > 0) {
      return num < 1e12 ? num * 1000 : num;
    }
  }
  return 0;
}

function parseWhoAgents(stdout) {
  const trimmed = String(stdout || "").trim();
  if (!trimmed) {
    return { ok: false, map: new Map() };
  }
  let parsed;
  try {
    parsed = JSON.parse(trimmed);
  } catch {
    return { ok: false, map: new Map() };
  }
  const list = Array.isArray(parsed)
    ? parsed
    : Array.isArray(parsed?.agents)
      ? parsed.agents
      : Array.isArray(parsed?.workers)
        ? parsed.workers
        : null;
  if (!list) {
    return { ok: false, map: new Map() };
  }
  const map = new Map();
  for (const item of list) {
    if (!item || typeof item !== "object") continue;
    const rawName = item.agent ?? item.name ?? item.id ?? "";
    const name = String(rawName).trim().toLowerCase();
    if (name) {
      map.set(name, item);
    }
  }
  return { ok: true, map };
}

export function createWorkerReaper(options = {}) {
  const env = options.env || process.env;
  const runCli = typeof options.runCli === "function" ? options.runCli : defaultRunCli;
  const nowFn = typeof options.nowFn === "function" ? options.nowFn : () => Date.now();
  const sweepIntervalMs =
    typeof options.sweepIntervalMs === "number" && Number.isFinite(options.sweepIntervalMs) && options.sweepIntervalMs > 0
      ? options.sweepIntervalMs
      : DEFAULT_REAPER_SWEEP_INTERVAL_MS;
  const bootGraceMs =
    typeof options.bootGraceMs === "number" && Number.isFinite(options.bootGraceMs) && options.bootGraceMs >= 0
      ? options.bootGraceMs
      : DEFAULT_BOOT_GRACE_MS;
  const logger =
    typeof options.logger === "function" ? options.logger : (line) => process.stderr.write(line);

  const tracked = new Map();
  let sweeping = false;
  let timer = null;

  function resolveTtlMinutes(override) {
    const envDefault = parseIdleTtlMinutes(
      env?.GARDEN_WORKER_IDLE_TTL_MINUTES,
      DEFAULT_WORKER_IDLE_TTL_MINUTES
    );
    if (override === undefined || override === null) {
      return envDefault;
    }
    return parseIdleTtlMinutes(override, envDefault);
  }

  function registerLaunch({
    tmuxSession,
    projectDir = "",
    workers = [],
    harness = "pi",
    oneShot = false,
    idleTtlMinutes,
  } = {}) {
    const session = typeof tmuxSession === "string" ? tmuxSession.trim() : "";
    if (!session) {
      return null;
    }
    const now = nowFn();
    const normalizedWorkers = normalizeWorkerNames(workers);
    const existing = tracked.get(session);

    if (existing) {
      const mergedWorkers = normalizeWorkerNames([...existing.workers, ...normalizedWorkers]);
      const effMinutes =
        idleTtlMinutes !== undefined && idleTtlMinutes !== null
          ? resolveTtlMinutes(idleTtlMinutes)
          : existing.idleTtlMinutes;
      existing.workers = mergedWorkers;
      if (projectDir) {
        existing.projectDir = projectDir;
      }
      if (harness) {
        existing.harness = harness;
      }
      existing.oneShot = Boolean(oneShot);
      existing.launchedAtMs = now;
      existing.lastActivityAtMs = Math.max(existing.lastActivityAtMs, now);
      existing.idleTtlMinutes = effMinutes;
      existing.ttlMs = effMinutes * 60_000;
      return { ...existing, workers: [...existing.workers] };
    }

    const effMinutes = resolveTtlMinutes(idleTtlMinutes);
    const entry = {
      tmuxSession: session,
      projectDir: String(projectDir || ""),
      workers: normalizedWorkers,
      harness: String(harness || "pi"),
      oneShot: Boolean(oneShot),
      launchedAtMs: now,
      lastActivityAtMs: now,
      idleTtlMinutes: effMinutes,
      ttlMs: effMinutes * 60_000,
    };
    tracked.set(session, entry);
    return { ...entry, workers: [...entry.workers] };
  }

  function unregister({ tmuxSession, projectDir, agents, killTmux = false } = {}) {
    const session = typeof tmuxSession === "string" ? tmuxSession.trim() : "";
    const projDir = typeof projectDir === "string" ? projectDir.trim() : "";
    const closedAgents = normalizeWorkerNames(agents);
    const closedSet = new Set(closedAgents.map((a) => a.toLowerCase()));

    if (session && (killTmux || closedSet.size === 0)) {
      tracked.delete(session);
      return;
    }

    if (!session && killTmux && projDir) {
      for (const [key, entry] of Array.from(tracked.entries())) {
        if (entry.projectDir === projDir) {
          tracked.delete(key);
        }
      }
      return;
    }

    if (closedSet.size > 0) {
      for (const [key, entry] of Array.from(tracked.entries())) {
        if (session && key !== session) continue;
        if (!session && projDir && entry.projectDir !== projDir) continue;
        const hadWorkers = entry.workers.length > 0;
        entry.workers = entry.workers.filter((w) => !closedSet.has(w.toLowerCase()));
        if (hadWorkers && entry.workers.length === 0) {
          tracked.delete(key);
        }
      }
    }
  }

  async function sweep(now = nowFn()) {
    if (sweeping) {
      return { checked: 0, reaped: [] };
    }
    if (tracked.size === 0) {
      return { checked: 0, reaped: [] };
    }

    sweeping = true;
    try {
      const entries = Array.from(tracked.entries());
      const firstProjectDir = entries[0]?.[1]?.projectDir || process.cwd();

      let whoOk = false;
      let whoByAgent = new Map();
      try {
        const whoRes = await runCli("rhizo", ["who", "--all", "--json"], {
          cwd: firstProjectDir,
          env,
        });
        const parsed = parseWhoAgents(whoRes?.stdout);
        whoOk = parsed.ok;
        whoByAgent = parsed.map;
      } catch {
        whoOk = false;
      }

      let checked = 0;
      const reaped = [];

      for (const [sessionKey, entry] of entries) {
        if (!tracked.has(sessionKey)) continue;
        checked += 1;

        let allWorkersExited = false;
        if (whoOk && entry.workers.length > 0) {
          let exitedCount = 0;
          for (const workerName of entry.workers) {
            const info = whoByAgent.get(workerName.toLowerCase());
            if (!info) {
              exitedCount += 1;
              continue;
            }
            const stateToken = leadingToken(info.state);
            const statusToken = leadingToken(info.status);
            if (ACTIVE_STATUSES.has(stateToken) || ACTIVE_STATUSES.has(statusToken)) {
              entry.lastActivityAtMs = Math.max(entry.lastActivityAtMs, now);
            }
            const lastSeenMs = Math.max(
              parseTimestampMs(info.last_seen),
              parseTimestampMs(info.last_heartbeat)
            );
            if (lastSeenMs > entry.lastActivityAtMs) {
              entry.lastActivityAtMs = lastSeenMs;
            }
            if (EXITED_STATUSES.has(stateToken) || EXITED_STATUSES.has(statusToken)) {
              exitedCount += 1;
            }
          }
          if (now - entry.launchedAtMs >= bootGraceMs && exitedCount === entry.workers.length) {
            allWorkersExited = true;
          }
        }

        const idleExpired = entry.ttlMs > 0 && now - entry.lastActivityAtMs >= entry.ttlMs;

        if (allWorkersExited || idleExpired) {
          const reason = allWorkersExited ? "workers_exited" : "idle_ttl";
          const teardownArgs = [
            "teardown",
            "--project-dir",
            entry.projectDir,
            "--tmux-session",
            entry.tmuxSession,
            "--kill-tmux",
          ];
          for (const workerName of entry.workers) {
            teardownArgs.push("--agent", workerName);
          }
          teardownArgs.push("--json");

          try {
            await runCli("garden", teardownArgs, {
              cwd: entry.projectDir || process.cwd(),
              env,
            });
          } catch {
            // Best-effort teardown; still remove stale entry and log
          }
          tracked.delete(sessionKey);
          reaped.push({ tmuxSession: entry.tmuxSession, reason });
          logger(`[garden-mcp] Reaped worker session ${entry.tmuxSession} (reason: ${reason})\n`);
        }
      }

      return { checked, reaped };
    } finally {
      sweeping = false;
    }
  }

  function start() {
    if (timer) return;
    timer = setInterval(() => {
      sweep().catch(() => {});
    }, sweepIntervalMs);
    timer.unref?.();
  }

  function close() {
    if (timer) {
      clearInterval(timer);
      timer = null;
    }
  }

  function getTrackedSessions() {
    return Array.from(tracked.values()).map((entry) => ({
      ...entry,
      workers: [...entry.workers],
    }));
  }

  return {
    registerLaunch,
    unregister,
    sweep,
    start,
    close,
    getTrackedSessions,
  };
}
