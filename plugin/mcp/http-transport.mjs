import crypto from "node:crypto";
import http from "node:http";

export const DEFAULT_HTTP_HOST = "127.0.0.1";
export const DEFAULT_HTTP_PORT = 3100;
export const DEFAULT_MAX_BODY_BYTES = 1024 * 1024; // 1 MiB

function sha256Digest(value) {
  return crypto.createHash("sha256").update(String(value), "utf8").digest();
}

export function verifyBearerToken(authHeader, expectedToken) {
  if (typeof expectedToken !== "string" || expectedToken.length === 0) {
    return true;
  }
  if (typeof authHeader !== "string") {
    return false;
  }
  const match = /^Bearer\s+(.+)$/i.exec(authHeader.trim());
  if (!match) {
    return false;
  }
  const presented = match[1].trim();
  if (!presented) {
    return false;
  }
  return crypto.timingSafeEqual(sha256Digest(presented), sha256Digest(expectedToken));
}

function sanitizeSessionId(raw) {
  if (typeof raw !== "string") return "";
  const trimmed = raw.trim();
  if (!trimmed || trimmed.length > 128 || /[\r\n\0]/.test(trimmed)) {
    return "";
  }
  return trimmed;
}

function resolveSessionId(req) {
  const incoming = req.headers["mcp-session-id"];
  const raw = Array.isArray(incoming) ? incoming[0] : incoming;
  return sanitizeSessionId(raw) || crypto.randomUUID();
}

function wantsEventStream(acceptHeader) {
  if (typeof acceptHeader !== "string") {
    return false;
  }
  const lower = acceptHeader.toLowerCase();
  return lower.includes("text/event-stream") && !lower.includes("application/json");
}

function writeJson(res, statusCode, payload, extraHeaders = {}) {
  const body = JSON.stringify(payload);
  res.writeHead(statusCode, {
    "Content-Type": "application/json; charset=utf-8",
    "Content-Length": Buffer.byteLength(body, "utf8"),
    "Cache-Control": "no-store",
    ...extraHeaders,
  });
  res.end(body);
}

function readRequestBody(req, maxBytes) {
  return new Promise((resolve, reject) => {
    const contentLengthHeader = req.headers["content-length"];
    if (contentLengthHeader !== undefined) {
      const declared = Number(contentLengthHeader);
      if (Number.isFinite(declared) && declared > maxBytes) {
        const err = new Error("Payload Too Large");
        err.statusCode = 413;
        req.resume();
        reject(err);
        return;
      }
    }

    const chunks = [];
    let totalBytes = 0;
    let settled = false;

    const fail = (err) => {
      if (settled) return;
      settled = true;
      reject(err);
    };

    req.on("data", (chunk) => {
      if (settled) return;
      totalBytes += chunk.length;
      if (totalBytes > maxBytes) {
        const err = new Error("Payload Too Large");
        err.statusCode = 413;
        req.pause();
        fail(err);
        return;
      }
      chunks.push(chunk);
    });

    req.on("end", () => {
      if (settled) return;
      settled = true;
      resolve(Buffer.concat(chunks).toString("utf8"));
    });

    req.on("error", (err) => {
      fail(err);
    });
  });
}

function parsePort(raw, fallback) {
  if (raw === undefined || raw === null || raw === "") {
    return fallback;
  }
  const parsed = Number(raw);
  if (!Number.isInteger(parsed) || parsed < 0 || parsed > 65535) {
    throw new Error(`Invalid port: ${String(raw)}`);
  }
  return parsed;
}

export function parseCliOptions(argv = process.argv.slice(2), env = process.env) {
  let transport = String(env.GARDEN_MCP_TRANSPORT || "stdio").trim().toLowerCase() || "stdio";
  let host = String(env.GARDEN_MCP_HOST || DEFAULT_HTTP_HOST).trim() || DEFAULT_HTTP_HOST;
  let port = parsePort(env.GARDEN_MCP_PORT ?? env.PORT, DEFAULT_HTTP_PORT);
  let authToken = String(env.GARDEN_MCP_AUTH_TOKEN || env.MCP_AUTH_TOKEN || "");

  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg === "--http") {
      transport = "http";
    } else if (arg === "--stdio") {
      transport = "stdio";
    } else if (arg === "--host" && i + 1 < argv.length) {
      host = String(argv[++i]).trim() || DEFAULT_HTTP_HOST;
    } else if (arg.startsWith("--host=")) {
      host = arg.slice("--host=".length).trim() || DEFAULT_HTTP_HOST;
    } else if (arg === "--port" && i + 1 < argv.length) {
      port = parsePort(argv[++i], DEFAULT_HTTP_PORT);
    } else if (arg.startsWith("--port=")) {
      port = parsePort(arg.slice("--port=".length), DEFAULT_HTTP_PORT);
    } else if (arg === "--auth-token" && i + 1 < argv.length) {
      authToken = String(argv[++i]);
    } else if (arg.startsWith("--auth-token=")) {
      authToken = arg.slice("--auth-token=".length);
    }
  }

  if (transport !== "http" && transport !== "stdio") {
    throw new Error(`Unsupported transport: ${transport} (expected "stdio" or "http")`);
  }

  return { transport, host, port, authToken };
}

export function createHttpMcpServer({
  handleRequest,
  version = "0.0.0",
  authToken = "",
  maxBodyBytes = DEFAULT_MAX_BODY_BYTES,
} = {}) {
  if (typeof handleRequest !== "function") {
    throw new TypeError("createHttpMcpServer requires a handleRequest function");
  }

  return http.createServer(async (req, res) => {
    const method = String(req.method || "GET").toUpperCase();
    let pathname = "/";
    try {
      const url = new URL(req.url || "/", "http://127.0.0.1");
      pathname = url.pathname;
    } catch {
      writeJson(res, 400, { error: "Bad Request" });
      return;
    }

    if (pathname === "/healthz") {
      if (method !== "GET" && method !== "HEAD") {
        res.writeHead(405, { Allow: "GET, HEAD" });
        res.end();
        return;
      }
      const healthPayload = {
        status: "ok",
        server: "garden-mcp",
        version,
        transport: "streamable-http",
      };
      if (method === "HEAD") {
        const len = Buffer.byteLength(JSON.stringify(healthPayload), "utf8");
        res.writeHead(200, {
          "Content-Type": "application/json; charset=utf-8",
          "Content-Length": len,
          "Cache-Control": "no-store",
        });
        res.end();
        return;
      }
      writeJson(res, 200, healthPayload);
      return;
    }

    if (pathname !== "/mcp") {
      writeJson(res, 404, { error: "Not Found" });
      return;
    }

    if (authToken) {
      const authHeader = Array.isArray(req.headers.authorization)
        ? req.headers.authorization[0]
        : req.headers.authorization;
      if (!verifyBearerToken(authHeader, authToken)) {
        writeJson(
          res,
          401,
          {
            jsonrpc: "2.0",
            id: null,
            error: { code: -32001, message: "Unauthorized" },
          },
          { "WWW-Authenticate": "Bearer" }
        );
        return;
      }
    }

    const sessionId = resolveSessionId(req);

    if (method === "GET") {
      res.writeHead(405, {
        Allow: "POST, DELETE",
        "Content-Type": "application/json; charset=utf-8",
        "Mcp-Session-Id": sessionId,
      });
      res.end(JSON.stringify({ error: "Method Not Allowed" }));
      return;
    }

    if (method === "DELETE") {
      res.writeHead(204, { "Mcp-Session-Id": sessionId });
      res.end();
      return;
    }

    if (method !== "POST") {
      res.writeHead(405, {
        Allow: "POST, DELETE",
        "Content-Type": "application/json; charset=utf-8",
        "Mcp-Session-Id": sessionId,
      });
      res.end(JSON.stringify({ error: "Method Not Allowed" }));
      return;
    }

    let rawBody;
    try {
      rawBody = await readRequestBody(req, maxBodyBytes);
    } catch (err) {
      if (err && err.statusCode === 413) {
        writeJson(
          res,
          413,
          {
            jsonrpc: "2.0",
            id: null,
            error: { code: -32600, message: "Payload Too Large" },
          },
          { "Mcp-Session-Id": sessionId }
        );
        return;
      }
      writeJson(
        res,
        400,
        {
          jsonrpc: "2.0",
          id: null,
          error: { code: -32600, message: "Failed to read request body" },
        },
        { "Mcp-Session-Id": sessionId }
      );
      return;
    }

    let parsed;
    try {
      parsed = JSON.parse(rawBody);
    } catch {
      writeJson(
        res,
        400,
        {
          jsonrpc: "2.0",
          id: null,
          error: { code: -32700, message: "Parse error" },
        },
        { "Mcp-Session-Id": sessionId }
      );
      return;
    }

    const isBatch = Array.isArray(parsed);
    if (isBatch && parsed.length === 0) {
      writeJson(
        res,
        400,
        {
          jsonrpc: "2.0",
          id: null,
          error: { code: -32600, message: "Invalid Request: empty batch" },
        },
        { "Mcp-Session-Id": sessionId }
      );
      return;
    }

    const messages = isBatch ? parsed : [parsed];
    const responses = [];
    for (const msg of messages) {
      try {
        const resp = await handleRequest(msg);
        if (resp !== null && resp !== undefined) {
          responses.push(resp);
        }
      } catch (err) {
        if (msg && typeof msg === "object" && Object.prototype.hasOwnProperty.call(msg, "id")) {
          responses.push({
            jsonrpc: "2.0",
            id: msg.id ?? null,
            error: {
              code: -32603,
              message: err instanceof Error ? err.message : String(err),
            },
          });
        }
      }
    }

    if (responses.length === 0) {
      res.writeHead(202, { "Mcp-Session-Id": sessionId });
      res.end();
      return;
    }

    const acceptHeader = Array.isArray(req.headers.accept)
      ? req.headers.accept.join(", ")
      : req.headers.accept;

    if (wantsEventStream(acceptHeader)) {
      const sseBody = responses
        .map((resp) => `event: message\ndata: ${JSON.stringify(resp)}\n\n`)
        .join("");
      res.writeHead(200, {
        "Content-Type": "text/event-stream; charset=utf-8",
        "Cache-Control": "no-cache",
        Connection: "keep-alive",
        "Mcp-Session-Id": sessionId,
      });
      res.end(sseBody);
      return;
    }

    const payload = isBatch ? responses : responses[0];
    writeJson(res, 200, payload, { "Mcp-Session-Id": sessionId });
  });
}

export async function startHttpServer({
  handleRequest,
  version = "0.0.0",
  host = DEFAULT_HTTP_HOST,
  port = DEFAULT_HTTP_PORT,
  authToken = "",
  maxBodyBytes = DEFAULT_MAX_BODY_BYTES,
  onClose,
} = {}) {
  const server = createHttpMcpServer({
    handleRequest,
    version,
    authToken,
    maxBodyBytes,
  });

  await new Promise((resolve, reject) => {
    const onError = (err) => {
      server.off("listening", onListening);
      reject(err);
    };
    const onListening = () => {
      server.off("error", onError);
      resolve();
    };
    server.once("error", onError);
    server.once("listening", onListening);
    server.listen(port, host);
  });

  const addr = server.address();
  const actualPort = typeof addr === "object" && addr ? addr.port : port;
  const actualHost = typeof addr === "object" && addr ? addr.address : host;

  let closed = false;
  const close = async () => {
    if (closed) return;
    closed = true;
    await new Promise((resolve) => server.close(() => resolve()));
    if (typeof onClose === "function") {
      onClose();
    }
  };

  return {
    server,
    host: actualHost,
    port: actualPort,
    url: `http://${actualHost}:${actualPort}/mcp`,
    close,
  };
}
