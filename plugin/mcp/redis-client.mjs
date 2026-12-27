import crypto from "node:crypto";
import { EventEmitter } from "node:events";
import fs from "node:fs";
import net from "node:net";
import os from "node:os";
import path from "node:path";
import tls from "node:tls";

const DEFAULT_REDIS_URL = "redis://127.0.0.1:6379";
const DEFAULT_PREFIX = "rhizo:";
const CRLF = Buffer.from("\r\n");

export class RedisError extends Error {
  constructor(message) {
    super(message);
    this.name = "RedisError";
  }
}

function unquoteTomlValue(raw) {
  const s = raw.trim();
  if (s.length >= 2) {
    if ((s.startsWith('"') && s.endsWith('"')) || (s.startsWith("'") && s.endsWith("'"))) {
      return s.slice(1, -1);
    }
  }
  return s;
}

function stripTomlComment(line) {
  let quote = null;
  for (let i = 0; i < line.length; i++) {
    const ch = line[i];
    if (quote) {
      if (ch === "\\" && quote === '"') {
        i++;
        continue;
      }
      if (ch === quote) {
        quote = null;
      }
    } else if (ch === '"' || ch === "'") {
      quote = ch;
    } else if (ch === "#") {
      return line.slice(0, i);
    }
  }
  return line;
}

function parseRhizoToml(filePath) {
  const result = {};
  let content;
  try {
    content = fs.readFileSync(filePath, "utf8");
  } catch {
    return result;
  }
  let section = "";
  for (const rawLine of content.split(/\r?\n/)) {
    const line = stripTomlComment(rawLine).trim();
    if (!line) continue;
    if (line.startsWith("[") && line.endsWith("]")) {
      section = line.slice(1, -1).trim().toLowerCase();
      continue;
    }
    const eqIdx = line.indexOf("=");
    if (eqIdx <= 0) continue;
    const key = line.slice(0, eqIdx).trim().toLowerCase().replace(/-/g, "_");
    const val = unquoteTomlValue(line.slice(eqIdx + 1));
    if (!val) continue;
    if (section === "" || section === "default" || section === "project" || section === "redis") {
      if (key === "redis_url" || key === "rhizo_redis_url" || key === "valkey_url" || (section === "redis" && key === "url")) {
        result.redisUrl = val;
      } else if (key === "prefix" || key === "redis_prefix" || key === "rhizo_redis_prefix") {
        result.prefix = val;
      }
    }
  }
  return result;
}

function findProjectConfigFiles(startDir) {
  const found = [];
  let dir = path.resolve(startDir || process.cwd());
  while (true) {
    const localToml = path.join(dir, ".rhizo.local.toml");
    const projToml = path.join(dir, ".rhizo.toml");
    if (fs.existsSync(projToml)) {
      found.push(projToml);
    }
    if (fs.existsSync(localToml)) {
      found.push(localToml);
    }
    if (
      found.length > 0 ||
      fs.existsSync(path.join(dir, ".git")) ||
      fs.existsSync(path.join(dir, "garden.toml"))
    ) {
      break;
    }
    const parent = path.dirname(dir);
    if (parent === dir) break;
    dir = parent;
  }
  return found;
}

export function resolveRedisConfig(options = {}) {
  const env = options.env || process.env;
  const homeDir = options.homeDir || os.homedir();
  const startDir = options.projectDir || options.cwd || process.cwd();

  let redisUrl = DEFAULT_REDIS_URL;
  let prefix = DEFAULT_PREFIX;

  const userConfigCandidates = [
    path.join(homeDir, ".config", "rhizo", "config.toml"),
  ];
  const xdgConfig = env.XDG_CONFIG_HOME;
  if (xdgConfig) {
    userConfigCandidates.unshift(path.join(xdgConfig, "rhizo", "config.toml"));
  }

  for (const cfgPath of userConfigCandidates) {
    if (fs.existsSync(cfgPath)) {
      const parsed = parseRhizoToml(cfgPath);
      if (parsed.redisUrl) redisUrl = parsed.redisUrl;
      if (parsed.prefix) prefix = parsed.prefix;
      break;
    }
  }

  for (const cfgPath of findProjectConfigFiles(startDir)) {
    const parsed = parseRhizoToml(cfgPath);
    if (parsed.redisUrl) redisUrl = parsed.redisUrl;
    if (parsed.prefix) prefix = parsed.prefix;
  }

  const envUrl = env.RHIZO_REDIS_URL || env.RHIZO_VALKEY_URL || env.VALKEY_URL || env.REDIS_URL;
  if (envUrl && envUrl.trim()) {
    redisUrl = envUrl.trim();
  }
  const envPrefix = env.RHIZO_REDIS_PREFIX || env.RHIZO_PREFIX || env.A2A_REDIS_PREFIX;
  if (envPrefix && envPrefix.trim()) {
    prefix = envPrefix.trim();
  }

  if (options.redisUrl) redisUrl = options.redisUrl;
  if (options.prefix) prefix = options.prefix;

  return { redisUrl, prefix };
}

export function parseRedisUrl(rawUrl = DEFAULT_REDIS_URL) {
  const input = String(rawUrl || DEFAULT_REDIS_URL).trim();
  const parsed = new URL(input.includes("://") ? input : `redis://${input}`);
  if (
    parsed.protocol !== "redis:" &&
    parsed.protocol !== "rediss:" &&
    parsed.protocol !== "valkey:" &&
    parsed.protocol !== "valkeys:"
  ) {
    throw new Error(`Unsupported Redis protocol: ${parsed.protocol}`);
  }
  const useTls = parsed.protocol === "rediss:" || parsed.protocol === "valkeys:";
  const host = parsed.hostname || "127.0.0.1";
  const port = parsed.port ? Number(parsed.port) : 6379;
  if (!Number.isInteger(port) || port <= 0 || port > 65535) {
    throw new Error(`Invalid Redis port in URL: ${rawUrl}`);
  }
  const username = parsed.username ? decodeURIComponent(parsed.username) : "";
  const password = parsed.password ? decodeURIComponent(parsed.password) : "";
  const dbPath = parsed.pathname.replace(/^\/+/, "");
  const db = dbPath ? Number(dbPath) : 0;
  if (!Number.isInteger(db) || db < 0) {
    throw new Error(`Invalid Redis database index in URL: ${rawUrl}`);
  }
  return { host, port, username, password, db, tls: useTls };
}

function buildTlsOptions(endpoint, env = process.env) {
  const caPath = String(env?.RHIZO_REDIS_TLS_CA || env?.GARDEN_REDIS_TLS_CA || "").trim();
  const insecure =
    env?.RHIZO_REDIS_TLS_INSECURE === "1" || env?.GARDEN_REDIS_TLS_INSECURE === "1";
  const opts = {
    host: endpoint.host,
    port: endpoint.port,
    rejectUnauthorized: !insecure,
  };
  if (net.isIP(endpoint.host) === 0) {
    opts.servername = endpoint.host;
  }
  if (caPath) {
    opts.ca = fs.readFileSync(caPath);
  }
  return opts;
}

function createRedisSocket(endpoint, env = process.env) {
  if (endpoint.tls) {
    return tls.connect(buildTlsOptions(endpoint, env));
  }
  return net.createConnection({
    host: endpoint.host,
    port: endpoint.port,
  });
}

export function encodeCommand(args) {
  const parts = [Buffer.from(`*${args.length}\r\n`, "utf8")];
  for (const arg of args) {
    const buf = Buffer.isBuffer(arg) ? arg : Buffer.from(String(arg ?? ""), "utf8");
    parts.push(Buffer.from(`$${buf.length}\r\n`, "utf8"));
    parts.push(buf);
    parts.push(CRLF);
  }
  return Buffer.concat(parts);
}

export class Resp2Parser {
  constructor() {
    this.buffer = Buffer.alloc(0);
  }

  push(chunk) {
    if (!chunk || chunk.length === 0) return [];
    const incoming = Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk);
    this.buffer = this.buffer.length === 0 ? incoming : Buffer.concat([this.buffer, incoming]);
    return this.drain();
  }

  drain() {
    const frames = [];
    let offset = 0;
    while (offset < this.buffer.length) {
      const parsed = this.#parseAt(offset);
      if (!parsed) break;
      frames.push(parsed.value);
      offset = parsed.nextOffset;
    }
    if (offset > 0) {
      this.buffer = offset >= this.buffer.length ? Buffer.alloc(0) : this.buffer.subarray(offset);
    }
    return frames;
  }

  #readLine(offset) {
    const crlfIdx = this.buffer.indexOf(CRLF, offset);
    if (crlfIdx === -1) return null;
    return {
      line: this.buffer.subarray(offset, crlfIdx).toString("utf8"),
      nextOffset: crlfIdx + 2,
    };
  }

  #parseAt(offset) {
    if (offset >= this.buffer.length) return null;
    const prefix = this.buffer[offset];
    const header = this.#readLine(offset + 1);
    if (!header) return null;

    switch (prefix) {
      case 43: // '+'
        return { value: header.line, nextOffset: header.nextOffset };

      case 45: // '-'
        return { value: new RedisError(header.line), nextOffset: header.nextOffset };

      case 58: { // ':'
        const num = Number(header.line);
        if (Number.isNaN(num)) {
          throw new Error(`Invalid RESP2 integer: ${header.line}`);
        }
        return { value: num, nextOffset: header.nextOffset };
      }

      case 36: { // '$'
        const len = Number(header.line);
        if (!Number.isInteger(len) || len < -1) {
          throw new Error(`Invalid RESP2 bulk length: ${header.line}`);
        }
        if (len === -1) {
          return { value: null, nextOffset: header.nextOffset };
        }
        const end = header.nextOffset + len;
        if (this.buffer.length < end + 2) {
          return null;
        }
        const value = this.buffer.subarray(header.nextOffset, end).toString("utf8");
        return { value, nextOffset: end + 2 };
      }

      case 42: { // '*'
        const count = Number(header.line);
        if (!Number.isInteger(count) || count < -1) {
          throw new Error(`Invalid RESP2 array length: ${header.line}`);
        }
        if (count === -1) {
          return { value: null, nextOffset: header.nextOffset };
        }
        const items = new Array(count);
        let cursor = header.nextOffset;
        for (let i = 0; i < count; i++) {
          const elem = this.#parseAt(cursor);
          if (!elem) return null;
          items[i] = elem.value;
          cursor = elem.nextOffset;
        }
        return { value: items, nextOffset: cursor };
      }

      default:
        throw new Error(`Unknown RESP2 type byte: 0x${prefix.toString(16)}`);
    }
  }
}

export class RedisClient {
  constructor(options = {}) {
    this.env = options.env || process.env;
    const resolved = resolveRedisConfig(options);
    this.redisUrl = resolved.redisUrl;
    this.prefix = resolved.prefix;
    this.endpoint = parseRedisUrl(this.redisUrl);
    this.commandTimeoutMs = options.commandTimeoutMs ?? 5000;
    this.connectTimeoutMs = options.connectTimeoutMs ?? 3000;
    this.socket = null;
    this.parser = new Resp2Parser();
    this.queue = [];
    this.connectPromise = null;
    this.closed = false;
    this.shaCache = new Map();
  }

  async #ensureConnected() {
    if (this.closed) {
      throw new Error("RedisClient is closed");
    }
    if (this.socket && !this.socket.destroyed) {
      return;
    }
    if (this.connectPromise) {
      return this.connectPromise;
    }
    this.connectPromise = this.#openConnection().finally(() => {
      this.connectPromise = null;
    });
    return this.connectPromise;
  }

  async #openConnection() {
    this.parser = new Resp2Parser();
    const sock = createRedisSocket(this.endpoint, this.env);
    sock.setNoDelay(true);
    const readyEvent = this.endpoint.tls ? "secureConnect" : "connect";

    await new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        sock.destroy(new Error(`Redis connection timed out (${this.redisUrl})`));
      }, this.connectTimeoutMs);
      timer.unref?.();

      const onError = (err) => {
        clearTimeout(timer);
        sock.removeListener(readyEvent, onConnect);
        reject(err);
      };
      const onConnect = () => {
        clearTimeout(timer);
        sock.removeListener("error", onError);
        resolve();
      };
      sock.once("error", onError);
      sock.once(readyEvent, onConnect);
    });

    this.socket = sock;
    sock.on("data", (chunk) => {
      let frames;
      try {
        frames = this.parser.push(chunk);
      } catch (err) {
        this.#failAllPending(err);
        sock.destroy();
        return;
      }
      for (const frame of frames) {
        const entry = this.queue.shift();
        if (!entry) continue;
        clearTimeout(entry.timer);
        if (frame instanceof RedisError) {
          entry.reject(frame);
        } else {
          entry.resolve(frame);
        }
      }
    });

    const onDisconnect = (err) => {
      if (this.socket === sock) {
        this.socket = null;
      }
      this.#failAllPending(err || new Error("Redis connection closed"));
    };
    sock.on("error", onDisconnect);
    sock.on("close", () => onDisconnect(new Error("Redis connection closed")));

    if (this.endpoint.password) {
      const authArgs = this.endpoint.username
        ? ["AUTH", this.endpoint.username, this.endpoint.password]
        : ["AUTH", this.endpoint.password];
      await this.#sendRaw(authArgs);
    }
    if (this.endpoint.db > 0) {
      await this.#sendRaw(["SELECT", String(this.endpoint.db)]);
    }
  }

  #failAllPending(err) {
    while (this.queue.length > 0) {
      const entry = this.queue.shift();
      clearTimeout(entry.timer);
      entry.reject(err);
    }
  }

  #sendRaw(args) {
    return new Promise((resolve, reject) => {
      if (!this.socket || this.socket.destroyed) {
        reject(new Error("Redis socket not connected"));
        return;
      }
      const timer = setTimeout(() => {
        const idx = this.queue.indexOf(entry);
        if (idx !== -1) {
          this.queue.splice(idx, 1);
        }
        const err = new Error(`Redis command timed out: ${args[0]}`);
        if (this.socket && !this.socket.destroyed) {
          this.socket.destroy();
          this.socket = null;
        }
        reject(err);
      }, this.commandTimeoutMs);
      timer.unref?.();

      const entry = { resolve, reject, timer };
      this.queue.push(entry);
      this.socket.write(encodeCommand(args));
    });
  }

  async command(...args) {
    await this.#ensureConnected();
    return this.#sendRaw(args);
  }

  async ping() {
    return this.command("PING");
  }

  async evalScript(luaSource, keys = [], args = []) {
    let sha = this.shaCache.get(luaSource);
    if (!sha) {
      sha = crypto.createHash("sha1").update(luaSource, "utf8").digest("hex");
      this.shaCache.set(luaSource, sha);
    }
    const keyCount = String(keys.length);
    try {
      return await this.command("EVALSHA", sha, keyCount, ...keys, ...args);
    } catch (err) {
      if (err instanceof RedisError && err.message.toUpperCase().includes("NOSCRIPT")) {
        return this.command("EVAL", luaSource, keyCount, ...keys, ...args);
      }
      throw err;
    }
  }

  close() {
    this.closed = true;
    this.#failAllPending(new Error("RedisClient closed"));
    if (this.socket) {
      this.socket.destroy();
      this.socket = null;
    }
  }
}

export function defaultMonitorPatterns(prefix = DEFAULT_PREFIX) {
  return [
    `${prefix}events:monitor`,
    `${prefix}notify:*`,
    `${prefix}task_events`,
    `${prefix}leader:*`,
    `${prefix}channel:leader:*`,
  ];
}

export class RedisSubscriber extends EventEmitter {
  constructor(options = {}) {
    super();
    this.env = options.env || process.env;
    const resolved = resolveRedisConfig(options);
    this.redisUrl = resolved.redisUrl;
    this.prefix = resolved.prefix;
    this.endpoint = parseRedisUrl(this.redisUrl);
    this.patterns = options.patterns || defaultMonitorPatterns(this.prefix);
    this.minBackoffMs = options.minBackoffMs ?? 250;
    this.maxBackoffMs = options.maxBackoffMs ?? 10000;
    this.backoffMs = this.minBackoffMs;
    this.socket = null;
    this.parser = new Resp2Parser();
    this.reconnectTimer = null;
    this.closed = false;
    this.subscribed = false;
    this.pendingReplies = [];
  }

  start() {
    if (this.closed || this.socket || this.reconnectTimer) {
      return;
    }
    this.#connect();
  }

  #connect() {
    if (this.closed) return;
    this.parser = new Resp2Parser();
    this.pendingReplies = [];
    this.subscribed = false;

    const sock = createRedisSocket(this.endpoint, this.env);
    sock.setNoDelay(true);
    this.socket = sock;
    const readyEvent = this.endpoint.tls ? "secureConnect" : "connect";

    sock.on(readyEvent, async () => {
      if (this.closed || this.socket !== sock) return;
      try {
        if (this.endpoint.password) {
          const authArgs = this.endpoint.username
            ? ["AUTH", this.endpoint.username, this.endpoint.password]
            : ["AUTH", this.endpoint.password];
          await this.#sendHandshake(sock, authArgs);
        }
        if (this.endpoint.db > 0) {
          await this.#sendHandshake(sock, ["SELECT", String(this.endpoint.db)]);
        }
        if (this.closed || this.socket !== sock) return;
        sock.write(encodeCommand(["PSUBSCRIBE", ...this.patterns]));
        this.backoffMs = this.minBackoffMs;
        this.subscribed = true;
        this.emit("connected");
      } catch (err) {
        this.emit("error", err);
        sock.destroy();
      }
    });

    sock.on("data", (chunk) => {
      let frames;
      try {
        frames = this.parser.push(chunk);
      } catch (err) {
        this.emit("error", err);
        sock.destroy();
        return;
      }
      for (const frame of frames) {
        if (this.pendingReplies.length > 0) {
          const waiter = this.pendingReplies.shift();
          if (frame instanceof RedisError) {
            waiter.reject(frame);
          } else {
            waiter.resolve(frame);
          }
          continue;
        }
        if (Array.isArray(frame) && frame[0] === "pmessage" && frame.length >= 4) {
          this.emit("message", {
            pattern: String(frame[1] ?? ""),
            channel: String(frame[2] ?? ""),
            payload: frame[3] === null ? "" : String(frame[3]),
          });
        } else if (Array.isArray(frame) && frame[0] === "message" && frame.length >= 3) {
          this.emit("message", {
            pattern: String(frame[1] ?? ""),
            channel: String(frame[1] ?? ""),
            payload: frame[2] === null ? "" : String(frame[2]),
          });
        }
      }
    });

    const handleClose = (hadErr) => {
      if (this.socket === sock) {
        this.socket = null;
      }
      while (this.pendingReplies.length > 0) {
        const waiter = this.pendingReplies.shift();
        waiter.reject(new Error("Subscriber disconnected"));
      }
      if (this.subscribed) {
        this.subscribed = false;
        this.emit("disconnected");
      }
      if (!this.closed && !this.reconnectTimer) {
        const delay = hadErr ? this.backoffMs : this.backoffMs;
        this.backoffMs = Math.min(this.maxBackoffMs, this.backoffMs * 2);
        this.reconnectTimer = setTimeout(() => {
          this.reconnectTimer = null;
          this.#connect();
        }, delay);
        this.reconnectTimer.unref?.();
      }
    };

    sock.on("error", (err) => {
      if (this.listenerCount("error") > 0) {
        this.emit("error", err);
      }
    });
    sock.on("close", (hadErr) => handleClose(hadErr));
  }

  #sendHandshake(sock, args) {
    return new Promise((resolve, reject) => {
      this.pendingReplies.push({ resolve, reject });
      sock.write(encodeCommand(args));
    });
  }

  close() {
    this.closed = true;
    if (this.reconnectTimer) {
      clearTimeout(this.reconnectTimer);
      this.reconnectTimer = null;
    }
    while (this.pendingReplies.length > 0) {
      const waiter = this.pendingReplies.shift();
      waiter.reject(new Error("Subscriber closed"));
    }
    if (this.socket) {
      this.socket.destroy();
      this.socket = null;
    }
  }
}
