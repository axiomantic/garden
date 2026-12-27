// plugin/mcp/journal.mjs
// Shared Redis stream journal reader with explicit offline local fallback.

import { buildCandidatePrefixes } from "./reports.mjs";

function parseStreamEntryFields(fields) {
  if (!Array.isArray(fields)) return "";
  for (let i = 0; i + 1 < fields.length; i += 2) {
    if (String(fields[i]) === "payload") {
      return String(fields[i + 1] ?? "");
    }
  }
  return "";
}

function journalDedupKey(obj) {
  return JSON.stringify([
    Number(obj.epoch) || 0,
    String(obj.ts || ""),
    String(obj.event || ""),
    String(obj.source || ""),
    String(obj.project || ""),
    String(obj.task_id || ""),
    String(obj.seed_id || ""),
    String(obj.agent || ""),
    String(obj.auditor || ""),
    String(obj.host || ""),
    String(obj.machine_id || ""),
    String(obj.summary || ""),
  ]);
}

function compareStreamIdDesc(a, b) {
  const [aMs = 0, aSeq = 0] = String(a || "").split("-").map(Number);
  const [bMs = 0, bSeq = 0] = String(b || "").split("-").map(Number);
  if (bMs !== aMs) return bMs - aMs;
  if (bSeq !== aSeq) return bSeq - aSeq;
  return String(b || "").localeCompare(String(a || ""));
}

export async function readRedisJournal(redisClient, options = {}) {
  const maxEntries = Math.max(1, Math.min(500, Number(options.limit) || 500));
  const candidatePrefixes = buildCandidatePrefixes(options.prefixes);
  const localFallbackFn =
    typeof options.localFallbackFn === "function" ? options.localFallbackFn : null;
  const enrichEntry =
    typeof options.enrichEntry === "function" ? options.enrichEntry : (obj) => obj;

  if (!redisClient || typeof redisClient.command !== "function") {
    if (localFallbackFn) {
      return {
        entries: localFallbackFn(),
        source: "local_fallback",
        warning: "Redis unavailable for journal stream; showing local journal.jsonl fallback.",
      };
    }
    return {
      entries: [],
      source: "local_fallback",
      warning: "Redis unavailable for journal stream.",
    };
  }

  let anySucceeded = false;
  const errors = [];
  const seen = new Set();
  const rows = [];

  for (const pfx of candidatePrefixes) {
    let raw;
    try {
      raw = await redisClient.command(
        "XREVRANGE",
        `${pfx}journal`,
        "+",
        "-",
        "COUNT",
        String(maxEntries)
      );
      anySucceeded = true;
    } catch (err) {
      errors.push(`${pfx}journal: ${err instanceof Error ? err.message : String(err)}`);
      continue;
    }
    if (!Array.isArray(raw)) continue;

    for (const item of raw) {
      if (!Array.isArray(item) || item.length < 2) continue;
      const streamId = String(item[0] || "");
      const payloadStr = parseStreamEntryFields(item[1]);
      if (!payloadStr) continue;
      let obj;
      try {
        obj = JSON.parse(payloadStr);
      } catch {
        continue;
      }
      if (!obj || typeof obj !== "object" || Array.isArray(obj)) {
        continue;
      }
      const key = journalDedupKey(obj);
      if (seen.has(key)) {
        continue;
      }
      seen.add(key);

      const epochNum = Number(obj.epoch);
      const epoch = Number.isFinite(epochNum)
        ? epochNum
        : obj.ts
        ? Math.floor((Date.parse(String(obj.ts)) || 0) / 1000)
        : 0;
      rows.push({ obj, epoch, streamId });
    }
  }

  if (!anySucceeded) {
    const detail = errors.length > 0 ? ` (${errors.join("; ")})` : "";
    if (localFallbackFn) {
      return {
        entries: localFallbackFn(),
        source: "local_fallback",
        warning: `Redis journal stream unavailable${detail}; showing local journal.jsonl fallback.`,
      };
    }
    return {
      entries: [],
      source: "local_fallback",
      warning: `Redis journal stream unavailable${detail}.`,
    };
  }

  rows.sort((a, b) => {
    if (b.epoch !== a.epoch) {
      return b.epoch - a.epoch;
    }
    return compareStreamIdDesc(a.streamId, b.streamId);
  });

  const entries = rows.slice(0, maxEntries).map(({ obj, epoch }) => enrichEntry(obj, epoch));
  return {
    entries,
    source: "redis",
  };
}
