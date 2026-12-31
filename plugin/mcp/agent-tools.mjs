import { execFile as execFileCb } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { promisify } from "node:util";
import { fileURLToPath } from "node:url";
import {
  handleRemoteLaunch,
  handleRemoteTeardown,
  isRemoteHostTarget,
} from "./remote-host.mjs";

const execFileAsync = promisify(execFileCb);

const MODULE_DIR = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(MODULE_DIR, "..", "..");
const DEFAULT_CLI_TIMEOUT_MS = 15000;
const MAX_CLI_BUFFER_BYTES = 4 * 1024 * 1024;

const BUNDLED_BIN_SCRIPTS = {
  garden: path.join(REPO_ROOT, "bin", "run.js"),
  rhizo: path.join(REPO_ROOT, "bin", "rhizo.js"),
  vine: path.join(REPO_ROOT, "bin", "vine.js"),
};

const ALLOWED_CLIS = new Set(["rhizo", "garden", "vine"]);
const ALLOWED_HARNESSES = new Set(["pi", "claude", "codex", "opencode", "generic"]);
const ALLOWED_ROLES = new Set(["implementer", "architect", "auditor"]);
const SUNLIGHT_LEVELS = new Set(["low", "medium", "high", "blazing"]);
const FRAME_AUTHORITIES = new Set(["INTERACTIVE", "AUTONOMOUS_DEFAULT", "BYPASS"]);
const MESSAGE_TYPES = new Set(["task", "query", "reply", "status"]);

const IDENTIFIER_RE = /^[a-zA-Z0-9][a-zA-Z0-9._:-]*$/;
const TARGET_RE = /^@?[a-zA-Z0-9][a-zA-Z0-9._:-]*$/;
const KEY_RE = /^[a-zA-Z0-9][a-zA-Z0-9._:/-]*$/;

export const AGENT_TOOL_DEFINITIONS = [
  // --- Rhizo (7) ---
  {
    name: "rhizo_who",
    title: "List Rhizo Agents",
    description:
      "List active and registered agents on the Rhizo Redis bus (rhizo who --json), optionally across all projects or filtered by project.",
    inputSchema: {
      type: "object",
      properties: {
        all: {
          type: "boolean",
          description: "Show agents across all projects (passes --all).",
        },
        project: {
          type: "string",
          description: "Optional project name to filter agents (passes --project).",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory for Rhizo config resolution.",
        },
      },
      additionalProperties: false,
    },
  },
  {
    name: "rhizo_send",
    title: "Send Rhizo Message",
    description:
      "Send a signed message to a Rhizo agent or @tag multicast target via rhizo send.",
    inputSchema: {
      type: "object",
      properties: {
        to: {
          type: "string",
          description: "Target agent codename or @tag multicast target.",
        },
        subject: {
          type: "string",
          description: "Short message subject line (max 200 chars).",
        },
        body: {
          type: "string",
          description: "Message body payload (non-empty, max 16000 chars).",
        },
        from: {
          type: "string",
          description: "Optional sender agent name (defaults to GARDEN_MCP_AGENT_NAME or openwebui-mcp).",
        },
        type: {
          type: "string",
          enum: ["task", "query", "reply", "status"],
          description: "Optional Rhizo message type (default: task).",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory for Rhizo config resolution.",
        },
      },
      required: ["to", "subject", "body"],
      additionalProperties: false,
    },
  },
  {
    name: "rhizo_inbox",
    title: "Inspect Rhizo Inbox",
    description:
      "Inspect or drain messages in a Rhizo agent inbox (check_inbox). Uses non-destructive peek by default; set drain=true to consume messages.",
    inputSchema: {
      type: "object",
      properties: {
        agent: {
          type: "string",
          description: "Rhizo agent name whose inbox to inspect.",
        },
        drain: {
          type: "boolean",
          description: "When true, consume/drain messages instead of peeking (default: false).",
        },
        limit: {
          type: "integer",
          minimum: 1,
          maximum: 100,
          description: "Optional maximum number of messages to return (1..100).",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory for Rhizo config resolution.",
        },
      },
      required: ["agent"],
      additionalProperties: false,
    },
  },
  {
    name: "rhizo_enqueue",
    title: "Enqueue Rhizo Task",
    description:
      "Enqueue a signed task message onto a Rhizo competing-consumer work queue via rhizo enqueue.",
    inputSchema: {
      type: "object",
      properties: {
        queue: {
          type: "string",
          description: "Target queue name (e.g. queue:garden:tasks or garden:tasks).",
        },
        payload: {
          type: "string",
          description: "Task payload body (alias for body).",
        },
        body: {
          type: "string",
          description: "Task payload body (alternative to payload).",
        },
        subject: {
          type: "string",
          description: "Optional task subject line (defaults to first line of payload/body).",
        },
        from: {
          type: "string",
          description: "Optional sender agent name (defaults to GARDEN_MCP_AGENT_NAME or openwebui-mcp).",
        },
        tags: {
          type: "string",
          description: "Optional comma-separated tags for the queued task.",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory for Rhizo config resolution.",
        },
      },
      required: ["queue"],
      additionalProperties: false,
    },
  },
  {
    name: "rhizo_status",
    title: "Rhizo Bus Status",
    description:
      "Check Rhizo Redis connectivity (rhizo ping) and list active workers across all projects (rhizo who --all --json).",
    inputSchema: {
      type: "object",
      properties: {
        projectDir: {
          type: "string",
          description: "Optional project directory for Rhizo config resolution.",
        },
      },
      additionalProperties: false,
    },
  },
  {
    name: "rhizo_blackboard_get",
    title: "Get Rhizo Blackboard Key",
    description:
      "Read a shared key from a Rhizo blackboard room via rhizo blackboard get.",
    inputSchema: {
      type: "object",
      properties: {
        key: {
          type: "string",
          description: "Blackboard key name to read.",
        },
        room: {
          type: "string",
          description: "Optional blackboard room name (default: default).",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory for Rhizo config resolution.",
        },
      },
      required: ["key"],
      additionalProperties: false,
    },
  },
  {
    name: "rhizo_blackboard_set",
    title: "Set Rhizo Blackboard Key",
    description:
      "Write a shared key/value entry to a Rhizo blackboard room via rhizo blackboard set.",
    inputSchema: {
      type: "object",
      properties: {
        key: {
          type: "string",
          description: "Blackboard key name to write.",
        },
        value: {
          type: "string",
          description: "Value string or JSON payload to store.",
        },
        room: {
          type: "string",
          description: "Optional blackboard room name (default: default).",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory for Rhizo config resolution.",
        },
      },
      required: ["key", "value"],
      additionalProperties: false,
    },
  },

  // --- Garden (7) ---
  {
    name: "garden_status",
    title: "Garden Swarm Status",
    description:
      "Query live Garden telemetry across active Rhizo agents, listeners, and Vine strands via garden status --json.",
    inputSchema: {
      type: "object",
      properties: {
        projectDir: {
          type: "string",
          description: "Optional project directory (defaults to GARDEN_PROJECT_DIR or cwd).",
        },
      },
      additionalProperties: false,
    },
  },
  {
    name: "garden_plant",
    title: "Plant Garden Seed",
    description:
      "Sow a new feature or task seed into .garden/seeds/<id>.toml via garden plant --json.",
    inputSchema: {
      type: "object",
      properties: {
        description: {
          type: "string",
          description: "Feature or task title/description to sow.",
        },
        season: {
          type: "string",
          description: "Optional season or milestone label (e.g. spring, v0.3.0).",
        },
        sunlight: {
          type: "string",
          enum: ["low", "medium", "high", "blazing"],
          description: "Optional priority sunlight level (low, medium, high, blazing).",
        },
        tags: {
          type: "string",
          description: "Optional comma-separated taxonomy tags.",
        },
        frameRef: {
          type: "string",
          description: "Optional relative path to a locked Problem Frame Packet Markdown file inside the project root.",
        },
        framePacket: {
          type: "string",
          description: "Optional embedded Problem Frame Packet text stored directly in the seed.",
        },
        frameAuthority: {
          type: "string",
          enum: ["INTERACTIVE", "AUTONOMOUS_DEFAULT", "BYPASS"],
          description: "Optional framing authority (INTERACTIVE, AUTONOMOUS_DEFAULT, or BYPASS).",
        },
        bypassFrame: {
          type: "boolean",
          description: "When true, mark the seed framing status as BYPASSED (for doc/cosmetic-only edits).",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory (defaults to GARDEN_PROJECT_DIR or cwd).",
        },
      },
      required: ["description"],
      additionalProperties: false,
    },
  },
  {
    name: "garden_roadmap",
    title: "List Garden Roadmap Seeds",
    description:
      "Read-only list of all sown Garden roadmap seeds via garden plant --list --json.",
    inputSchema: {
      type: "object",
      properties: {
        projectDir: {
          type: "string",
          description: "Optional project directory (defaults to GARDEN_PROJECT_DIR or cwd).",
        },
      },
      additionalProperties: false,
    },
  },
  {
    name: "garden_germinate_status",
    title: "Check Seed Germination Status",
    description:
      "Inspect the germination status of a specific Garden seed via garden germinate status <seed> --json.",
    inputSchema: {
      type: "object",
      properties: {
        seed: {
          type: "string",
          description: "Seed identifier to inspect.",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory (defaults to GARDEN_PROJECT_DIR or cwd).",
        },
      },
      required: ["seed"],
      additionalProperties: false,
    },
  },
  {
    name: "garden_doctor",
    title: "Run Garden Doctor",
    description:
      "Run read-only Triad health diagnostics across Redis, CLI binaries, AGENTS.md guides, strands, and Rhizo handles via garden doctor --json.",
    inputSchema: {
      type: "object",
      properties: {
        projectDir: {
          type: "string",
          description: "Optional project directory (defaults to GARDEN_PROJECT_DIR or cwd).",
        },
      },
      additionalProperties: false,
    },
  },
  {
    name: "garden_launch",
    title: "Launch Garden Tmux Workers",
    description:
      "Spawn ephemeral worker agents (default: pi) in a detached tmux session via garden launch --tmux --json.",
    inputSchema: {
      type: "object",
      properties: {
        harness: {
          type: "string",
          enum: ["pi", "claude", "codex", "opencode", "generic"],
          description: "Worker CLI harness to launch (default: pi).",
        },
        workers: {
          type: "integer",
          minimum: 1,
          maximum: 8,
          description: "Optional number of workers to spawn (1..8).",
        },
        role: {
          type: "string",
          enum: ["implementer", "architect", "auditor"],
          description:
            "Optional worker persona role override (implementer, architect, auditor). When omitted with oneShot=true and workers=1, defaults to 'implementer'.",
        },
        taskId: {
          type: "string",
          description: "Optional task ID to bind into worker briefs.",
        },
        projectDir: {
          type: "string",
          description: "Optional project directory (defaults to GARDEN_PROJECT_DIR or cwd).",
        },
        provider: {
          type: "string",
          description: "Optional Pi provider override (falls back to GARDEN_PI_PROVIDER).",
        },
        model: {
          type: "string",
          description: "Optional Pi model override (falls back to GARDEN_PI_MODEL).",
        },
        tmuxSession: {
          type: "string",
          description: "Optional detached tmux session name (default: garden-<project>).",
        },
        oneShot: {
          type: "boolean",
          description:
            "When true with harness 'pi', runs headless 'pi -p --no-session' so the worker and its tmux window exit automatically upon completing a single task.",
        },
        prompt: {
          type: "string",
          description: "Optional initial user prompt passed to the worker (max 4000 chars).",
        },
        idleTtlMinutes: {
          type: "integer",
          minimum: 0,
          maximum: 1440,
          description:
            "Optional idle TTL override in minutes for the MCP auto-reaper (0 disables TTL reaping for this launch; defaults to GARDEN_WORKER_IDLE_TTL_MINUTES or 30).",
        },
        dryRun: {
          type: "boolean",
          description: "When true, generate launch commands and metadata without spawning tmux windows.",
        },
        targetHost: {
          type: "string",
          description:
            "Optional remote host name or machine_id to dispatch launch via its host-agent instead of local tmux.",
        },
      },
      additionalProperties: false,
    },
  },
  {
    name: "garden_teardown",
    title: "Teardown Garden Workers",
    description:
      "Gracefully close Garden worker agents in Rhizo and optionally kill the detached tmux session via garden teardown --json.",
    inputSchema: {
      type: "object",
      properties: {
        projectDir: {
          type: "string",
          description: "Optional project directory (defaults to GARDEN_PROJECT_DIR or cwd).",
        },
        agents: {
          type: "array",
          items: { type: "string" },
          description: "Optional list of specific worker agent names to close.",
        },
        tmuxSession: {
          type: "string",
          description: "Optional detached tmux session name to kill.",
        },
        killTmux: {
          type: "boolean",
          description: "When true, kill the project or specified detached tmux session.",
        },
        targetHost: {
          type: "string",
          description:
            "Optional remote host name or machine_id to dispatch teardown via its host-agent instead of local teardown.",
        },
      },
      additionalProperties: false,
    },
  },

  // --- Vine (2, strictly read-only) ---
  {
    name: "vine_status",
    title: "Inspect Vine Strands",
    description:
      "Read-only inspection of Vine strands: lists strands via vine list --json when taskId is omitted, or inspects a specific strand via vine status <taskId> --json.",
    inputSchema: {
      type: "object",
      properties: {
        taskId: {
          type: "string",
          description: "Optional strand task ID to inspect in detail.",
        },
        projectDir: {
          type: "string",
          description: "Optional repository directory (defaults to GARDEN_PROJECT_DIR or cwd).",
        },
      },
      additionalProperties: false,
    },
  },
  {
    name: "vine_audit_inspect",
    title: "Inspect Vine Strand for Audit",
    description:
      "Read-only audit inspection of a Vine strand diff and metadata via vine audit inspect <taskId> --json.",
    inputSchema: {
      type: "object",
      properties: {
        taskId: {
          type: "string",
          description: "Strand task ID to inspect.",
        },
        sinceLastReject: {
          type: "boolean",
          description: "When true, pass --since-last-reject to inspect delta since last rejection.",
        },
        projectDir: {
          type: "string",
          description: "Optional repository directory (defaults to GARDEN_PROJECT_DIR or cwd).",
        },
      },
      required: ["taskId"],
      additionalProperties: false,
    },
  },
];

export const AGENT_TOOL_NAMES = new Set(AGENT_TOOL_DEFINITIONS.map((tool) => tool.name));

function toolError(message) {
  return {
    isError: true,
    content: [{ type: "text", text: String(message || "Tool execution failed") }],
  };
}

function validateIdentifier(value, fieldName, { regex = IDENTIFIER_RE, maxLen = 128 } = {}) {
  if (typeof value !== "string") {
    return { ok: false, error: `Invalid ${fieldName}: must be a non-empty string.` };
  }
  if (value.includes("\0")) {
    return { ok: false, error: `Invalid ${fieldName}: must not contain NUL bytes.` };
  }
  const trimmed = value.trim();
  if (trimmed.length === 0 || trimmed.length > maxLen) {
    return { ok: false, error: `Invalid ${fieldName}: must be 1..${maxLen} characters.` };
  }
  if (trimmed.startsWith("-")) {
    return { ok: false, error: `Invalid ${fieldName}: leading '-' is not allowed.` };
  }
  if (!regex.test(trimmed)) {
    return { ok: false, error: `Invalid ${fieldName}: contains disallowed characters.` };
  }
  return { ok: true, value: trimmed };
}

function validateText(value, fieldName, { required = true, maxLen = 16000 } = {}) {
  if (value === undefined || value === null) {
    if (required) {
      return { ok: false, error: `Invalid ${fieldName}: required non-empty string.` };
    }
    return { ok: true, value: "" };
  }
  if (typeof value !== "string") {
    return { ok: false, error: `Invalid ${fieldName}: must be a string.` };
  }
  if (value.includes("\0")) {
    return { ok: false, error: `Invalid ${fieldName}: must not contain NUL bytes.` };
  }
  const trimmed = value.trim();
  if (required && trimmed.length === 0) {
    return { ok: false, error: `Invalid ${fieldName}: must not be empty.` };
  }
  if (trimmed.length > maxLen) {
    return { ok: false, error: `Invalid ${fieldName}: exceeds maximum length of ${maxLen} characters.` };
  }
  return { ok: true, value: trimmed };
}

function resolveEffectiveProjectDir(args, deps, env = process.env) {
  const raw = args?.projectDir ?? deps?.projectDir ?? env.GARDEN_PROJECT_DIR ?? "";
  if (typeof raw !== "string") {
    return { ok: false, error: "Invalid projectDir: must be a string." };
  }
  if (raw.includes("\0")) {
    return { ok: false, error: "Invalid projectDir: must not contain NUL bytes." };
  }
  const trimmed = raw.trim();
  if (!trimmed) {
    return { ok: true, value: process.cwd() };
  }
  return { ok: true, value: path.resolve(trimmed) };
}

export function resolveCliCommand(cliName, cliArgs, options = {}) {
  if (!ALLOWED_CLIS.has(cliName)) {
    throw new Error(`Unsupported CLI tool: ${cliName}`);
  }
  const existsSyncFn = options.existsSync || fs.existsSync;
  const bundled = BUNDLED_BIN_SCRIPTS[cliName];
  if (bundled && existsSyncFn(bundled)) {
    return {
      command: process.execPath,
      args: [bundled, ...cliArgs],
    };
  }
  return {
    command: cliName,
    args: [...cliArgs],
  };
}

function buildChildEnv(baseEnv = process.env) {
  const childEnv = { ...baseEnv };
  for (const key of ["RHIZO_REDIS_URL", "REDIS_URL", "RHIZO_REDIS_PREFIX"]) {
    if (baseEnv[key] !== undefined) {
      childEnv[key] = baseEnv[key];
    }
  }
  return childEnv;
}

export async function runCli(cliName, cliArgs, { cwd, deps = {}, env = process.env } = {}) {
  if (typeof deps.execCli === "function") {
    return deps.execCli(cliName, cliArgs, { cwd, env: buildChildEnv(env) });
  }
  const { command, args } = resolveCliCommand(cliName, cliArgs);
  const execFn = deps.execFile || execFileAsync;
  const res = await execFn(command, args, {
    cwd,
    env: buildChildEnv(env),
    timeout: deps.cliTimeoutMs || DEFAULT_CLI_TIMEOUT_MS,
    maxBuffer: MAX_CLI_BUFFER_BYTES,
  });
  return {
    stdout: String(res?.stdout ?? ""),
    stderr: String(res?.stderr ?? ""),
  };
}

function tryParseJson(text) {
  const trimmed = String(text || "").trim();
  if (!trimmed) return { ok: false, value: null };
  try {
    return { ok: true, value: JSON.parse(trimmed) };
  } catch {
    return { ok: false, value: null };
  }
}

function formatToolSuccess(rawOutput, fallbackText = "OK") {
  const trimmed = String(rawOutput || "").trim();
  const parsed = tryParseJson(trimmed);
  if (parsed.ok) {
    const structured =
      parsed.value !== null && typeof parsed.value === "object" && !Array.isArray(parsed.value)
        ? parsed.value
        : { data: parsed.value };
    return {
      content: [{ type: "text", text: trimmed }],
      structuredContent: structured,
    };
  }
  return {
    content: [{ type: "text", text: trimmed || fallbackText }],
    structuredContent: { output: trimmed },
  };
}

function formatCliFailure(toolName, err) {
  const detail = err?.stderr
    ? String(err.stderr).trim()
    : err?.stdout
      ? String(err.stdout).trim()
      : err instanceof Error
        ? err.message
        : String(err);
  return toolError(`${toolName} failed: ${detail || "unknown error"}`);
}

function defaultFromAgent(deps, env = process.env) {
  const candidate = String(deps?.defaultAgentName || env.GARDEN_MCP_AGENT_NAME || "").trim();
  if (candidate && IDENTIFIER_RE.test(candidate) && !candidate.startsWith("-")) {
    return candidate;
  }
  return "openwebui-mcp";
}

export async function handleAgentToolCall(toolName, args = {}, deps = {}) {
  const env = deps.env || process.env;
  const dirCheck = resolveEffectiveProjectDir(args, deps, env);
  if (!dirCheck.ok) {
    return toolError(dirCheck.error);
  }
  const cwd = dirCheck.value;

  try {
    switch (toolName) {
      case "rhizo_who": {
        const cliArgs = ["who"];
        if (args.all === true) {
          cliArgs.push("--all");
        }
        if (args.project !== undefined && args.project !== null && String(args.project).trim() !== "") {
          const proj = validateIdentifier(args.project, "project");
          if (!proj.ok) return toolError(proj.error);
          cliArgs.push("--project", proj.value);
        }
        cliArgs.push("--json");
        const res = await runCli("rhizo", cliArgs, { cwd, deps, env });
        return formatToolSuccess(res.stdout, "[]");
      }

      case "rhizo_send": {
        const to = validateIdentifier(args.to, "to", { regex: TARGET_RE });
        if (!to.ok) return toolError(to.error);
        const subject = validateText(args.subject, "subject", { required: true, maxLen: 200 });
        if (!subject.ok) return toolError(subject.error);
        const body = validateText(args.body, "body", { required: true, maxLen: 16000 });
        if (!body.ok) return toolError(body.error);

        let fromValue = defaultFromAgent(deps, env);
        if (args.from !== undefined && args.from !== null && String(args.from).trim() !== "") {
          const from = validateIdentifier(args.from, "from");
          if (!from.ok) return toolError(from.error);
          fromValue = from.value;
        }

        const cliArgs = ["send", "--from", fromValue, "--to", to.value];
        if (args.type !== undefined && args.type !== null && String(args.type).trim() !== "") {
          const msgType = String(args.type).trim().toLowerCase();
          if (!MESSAGE_TYPES.has(msgType)) {
            return toolError(`Invalid type: must be one of ${Array.from(MESSAGE_TYPES).join(", ")}.`);
          }
          cliArgs.push("--type", msgType);
        }
        cliArgs.push("--subject", subject.value, "--body", body.value);

        const res = await runCli("rhizo", cliArgs, { cwd, deps, env });
        const output = String(res.stdout || res.stderr || "").trim();
        return {
          content: [{ type: "text", text: output || `Sent message to ${to.value}` }],
          structuredContent: { ok: true, from: fromValue, to: to.value, subject: subject.value, output },
        };
      }

      case "rhizo_inbox": {
        const agent = validateIdentifier(args.agent, "agent");
        if (!agent.ok) return toolError(agent.error);
        const drain = args.drain === true;
        const cliArgs = ["inbox", agent.value, drain ? "--drain" : "--peek", "--json"];
        if (args.limit !== undefined && args.limit !== null) {
          const limitNum = Number(args.limit);
          if (!Number.isInteger(limitNum) || limitNum < 1 || limitNum > 100) {
            return toolError("Invalid limit: must be an integer between 1 and 100.");
          }
          cliArgs.push("--limit", String(limitNum));
        }
        const res = await runCli("rhizo", cliArgs, { cwd, deps, env });
        return formatToolSuccess(res.stdout, "[]");
      }

      case "rhizo_enqueue": {
        const queue = validateIdentifier(args.queue, "queue");
        if (!queue.ok) return toolError(queue.error);

        const rawPayload = args.body !== undefined ? args.body : args.payload;
        const body = validateText(rawPayload, "payload", { required: true, maxLen: 16000 });
        if (!body.ok) return toolError(body.error);

        let subjectValue = "";
        if (args.subject !== undefined && args.subject !== null && String(args.subject).trim() !== "") {
          const subj = validateText(args.subject, "subject", { required: true, maxLen: 200 });
          if (!subj.ok) return toolError(subj.error);
          subjectValue = subj.value;
        } else {
          subjectValue = body.value.split(/\r?\n/)[0].slice(0, 120).trim() || "Queued Task";
        }

        let fromValue = defaultFromAgent(deps, env);
        if (args.from !== undefined && args.from !== null && String(args.from).trim() !== "") {
          const from = validateIdentifier(args.from, "from");
          if (!from.ok) return toolError(from.error);
          fromValue = from.value;
        }

        const cliArgs = [
          "enqueue",
          queue.value,
          "--from",
          fromValue,
          "--subject",
          subjectValue,
          "--body",
          body.value,
        ];
        if (args.tags !== undefined && args.tags !== null && String(args.tags).trim() !== "") {
          const tags = validateText(args.tags, "tags", { required: true, maxLen: 500 });
          if (!tags.ok) return toolError(tags.error);
          if (tags.value.startsWith("-")) {
            return toolError("Invalid tags: leading '-' is not allowed.");
          }
          cliArgs.push("--tags", tags.value);
        }

        const res = await runCli("rhizo", cliArgs, { cwd, deps, env });
        const output = String(res.stdout || res.stderr || "").trim();
        return {
          content: [{ type: "text", text: output || `Enqueued task to ${queue.value}` }],
          structuredContent: { ok: true, queue: queue.value, from: fromValue, subject: subjectValue, output },
        };
      }

      case "rhizo_status": {
        const [pingRes, whoRes] = await Promise.all([
          runCli("rhizo", ["ping", "--json"], { cwd, deps, env }),
          runCli("rhizo", ["who", "--all", "--json"], { cwd, deps, env }),
        ]);
        const pingParsed = tryParseJson(pingRes.stdout);
        const whoParsed = tryParseJson(whoRes.stdout);
        const workers = Array.isArray(whoParsed.value) ? whoParsed.value : [];
        const ping = pingParsed.ok ? pingParsed.value : { raw: String(pingRes.stdout || "").trim() };
        const statusObj = {
          ok: true,
          ping,
          workerCount: workers.length,
          workers,
        };
        return {
          content: [{ type: "text", text: JSON.stringify(statusObj, null, 2) }],
          structuredContent: statusObj,
        };
      }

      case "rhizo_blackboard_get": {
        const key = validateIdentifier(args.key, "key", { regex: KEY_RE });
        if (!key.ok) return toolError(key.error);
        let roomValue = "default";
        if (args.room !== undefined && args.room !== null && String(args.room).trim() !== "") {
          const room = validateIdentifier(args.room, "room");
          if (!room.ok) return toolError(room.error);
          roomValue = room.value;
        }
        const res = await runCli("rhizo", ["blackboard", "get", roomValue, key.value], {
          cwd,
          deps,
          env,
        });
        const output = String(res.stdout || "").trim();
        const parsed = tryParseJson(output);
        return {
          content: [{ type: "text", text: output }],
          structuredContent: {
            room: roomValue,
            key: key.value,
            found: output.length > 0,
            value: parsed.ok ? parsed.value : output,
          },
        };
      }

      case "rhizo_blackboard_set": {
        const key = validateIdentifier(args.key, "key", { regex: KEY_RE });
        if (!key.ok) return toolError(key.error);
        const value = validateText(args.value, "value", { required: true, maxLen: 16000 });
        if (!value.ok) return toolError(value.error);
        let roomValue = "default";
        if (args.room !== undefined && args.room !== null && String(args.room).trim() !== "") {
          const room = validateIdentifier(args.room, "room");
          if (!room.ok) return toolError(room.error);
          roomValue = room.value;
        }
        const res = await runCli("rhizo", ["blackboard", "set", roomValue, key.value, value.value], {
          cwd,
          deps,
          env,
        });
        const output = String(res.stdout || res.stderr || "").trim();
        return {
          content: [{ type: "text", text: output || `Set ${roomValue}/${key.value}` }],
          structuredContent: { ok: true, room: roomValue, key: key.value, output },
        };
      }

      case "garden_status": {
        const cliArgs = ["status", "--project-dir", cwd, "--json"];
        const res = await runCli("garden", cliArgs, { cwd, deps, env });
        return formatToolSuccess(res.stdout, "{}");
      }

      case "garden_plant": {
        const description = validateText(args.description, "description", {
          required: true,
          maxLen: 500,
        });
        if (!description.ok) return toolError(description.error);
        const cliArgs = ["plant", "--title", description.value];

        if (args.season !== undefined && args.season !== null && String(args.season).trim() !== "") {
          const season = validateIdentifier(args.season, "season");
          if (!season.ok) return toolError(season.error);
          cliArgs.push("--season", season.value);
        }
        if (args.sunlight !== undefined && args.sunlight !== null && String(args.sunlight).trim() !== "") {
          const sunlight = String(args.sunlight).trim().toLowerCase();
          if (!SUNLIGHT_LEVELS.has(sunlight)) {
            return toolError(
              `Invalid sunlight: must be one of ${Array.from(SUNLIGHT_LEVELS).join(", ")}.`
            );
          }
          cliArgs.push("--sunlight", sunlight);
        }
        if (args.tags !== undefined && args.tags !== null && String(args.tags).trim() !== "") {
          const tags = validateText(args.tags, "tags", { required: true, maxLen: 500 });
          if (!tags.ok) return toolError(tags.error);
          if (tags.value.startsWith("-")) {
            return toolError("Invalid tags: leading '-' is not allowed.");
          }
          cliArgs.push("--tags", tags.value);
        }
        if (args.frameRef !== undefined && args.frameRef !== null && String(args.frameRef).trim() !== "") {
          const frameRef = validateText(args.frameRef, "frameRef", { required: true, maxLen: 500 });
          if (!frameRef.ok) return toolError(frameRef.error);
          if (frameRef.value.startsWith("-")) {
            return toolError("Invalid frameRef: leading '-' is not allowed.");
          }
          cliArgs.push("--frame-ref", frameRef.value);
        }
        if (args.framePacket !== undefined && args.framePacket !== null && String(args.framePacket).trim() !== "") {
          const framePacket = validateText(args.framePacket, "framePacket", {
            required: true,
            maxLen: 16000,
          });
          if (!framePacket.ok) return toolError(framePacket.error);
          if (framePacket.value.startsWith("-")) {
            return toolError("Invalid framePacket: leading '-' is not allowed.");
          }
          cliArgs.push("--frame-packet", framePacket.value);
        }
        if (
          args.frameAuthority !== undefined &&
          args.frameAuthority !== null &&
          String(args.frameAuthority).trim() !== ""
        ) {
          if (typeof args.frameAuthority !== "string") {
            return toolError("Invalid frameAuthority: must be a string.");
          }
          const authority = args.frameAuthority.trim().toUpperCase();
          if (!FRAME_AUTHORITIES.has(authority)) {
            return toolError(
              `Invalid frameAuthority: must be one of ${Array.from(FRAME_AUTHORITIES).join(", ")}.`
            );
          }
          cliArgs.push("--frame-authority", authority);
        }
        if (args.bypassFrame !== undefined && args.bypassFrame !== null) {
          if (typeof args.bypassFrame !== "boolean") {
            return toolError("Invalid bypassFrame: must be a boolean.");
          }
          if (args.bypassFrame === true) {
            cliArgs.push("--bypass-frame");
          }
        }
        cliArgs.push("--project-dir", cwd, "--json");

        const res = await runCli("garden", cliArgs, { cwd, deps, env });
        return formatToolSuccess(res.stdout, "Seed planted");
      }

      case "garden_roadmap": {
        const cliArgs = ["plant", "--list", "--project-dir", cwd, "--json"];
        const res = await runCli("garden", cliArgs, { cwd, deps, env });
        return formatToolSuccess(res.stdout, "[]");
      }

      case "garden_germinate_status": {
        const seed = validateIdentifier(args.seed, "seed");
        if (!seed.ok) return toolError(seed.error);
        const cliArgs = ["germinate", "status", seed.value, "--project-dir", cwd, "--json"];
        const res = await runCli("garden", cliArgs, { cwd, deps, env });
        return formatToolSuccess(res.stdout, "{}");
      }

      case "garden_doctor": {
        const cliArgs = ["doctor", "--dir", cwd, "--json"];
        const res = await runCli("garden", cliArgs, { cwd, deps, env });
        return formatToolSuccess(res.stdout, "{}");
      }

      case "garden_launch": {
        let harnessValue = "pi";
        if (args.harness !== undefined && args.harness !== null && String(args.harness).trim() !== "") {
          if (typeof args.harness !== "string") {
            return toolError("Invalid harness: must be a string.");
          }
          const h = args.harness.trim().toLowerCase();
          if (!ALLOWED_HARNESSES.has(h)) {
            return toolError(
              `Invalid harness: must be one of ${Array.from(ALLOWED_HARNESSES).join(", ")}.`
            );
          }
          harnessValue = h;
        }

        const cliArgs = ["launch", "--tmux", "--harness", harnessValue];

        if (args.workers !== undefined && args.workers !== null) {
          if (
            typeof args.workers !== "number" ||
            !Number.isInteger(args.workers) ||
            args.workers < 1 ||
            args.workers > 8
          ) {
            return toolError("Invalid workers: must be an integer between 1 and 8.");
          }
          cliArgs.push("--workers", String(args.workers));
        }
        if (args.role !== undefined && args.role !== null && String(args.role).trim() !== "") {
          if (typeof args.role !== "string") {
            return toolError("Invalid role: must be a string.");
          }
          const roleValue = args.role.trim().toLowerCase();
          if (!ALLOWED_ROLES.has(roleValue)) {
            return toolError(
              `Invalid role: must be one of ${Array.from(ALLOWED_ROLES).join(", ")}.`
            );
          }
          cliArgs.push("--role", roleValue);
        }
        if (args.taskId !== undefined && args.taskId !== null && String(args.taskId).trim() !== "") {
          const taskId = validateIdentifier(args.taskId, "taskId");
          if (!taskId.ok) return toolError(taskId.error);
          cliArgs.push("--task", taskId.value);
        }
        if (args.provider !== undefined && args.provider !== null && String(args.provider).trim() !== "") {
          const provider = validateIdentifier(args.provider, "provider");
          if (!provider.ok) return toolError(provider.error);
          cliArgs.push("--provider", provider.value);
        }
        if (args.model !== undefined && args.model !== null && String(args.model).trim() !== "") {
          const model = validateText(args.model, "model", { required: true, maxLen: 200 });
          if (!model.ok) return toolError(model.error);
          if (model.value.startsWith("-")) {
            return toolError("Invalid model: leading '-' is not allowed.");
          }
          if (/[\r\n]/.test(model.value)) {
            return toolError("Invalid model: newlines are not allowed.");
          }
          cliArgs.push("--model", model.value);
        }
        if (args.tmuxSession !== undefined && args.tmuxSession !== null && String(args.tmuxSession).trim() !== "") {
          const session = validateIdentifier(args.tmuxSession, "tmuxSession");
          if (!session.ok) return toolError(session.error);
          cliArgs.push("--tmux-session", session.value);
        }
        if (args.oneShot !== undefined && args.oneShot !== null) {
          if (typeof args.oneShot !== "boolean") {
            return toolError("Invalid oneShot: must be a boolean.");
          }
          if (args.oneShot === true) {
            cliArgs.push("--one-shot");
          }
        }
        if (args.prompt !== undefined && args.prompt !== null) {
          const prompt = validateText(args.prompt, "prompt", { required: true, maxLen: 4000 });
          if (!prompt.ok) return toolError(prompt.error);
          cliArgs.push("--prompt", prompt.value);
        }
        let idleTtlMinutesValue;
        if (args.idleTtlMinutes !== undefined && args.idleTtlMinutes !== null) {
          if (
            typeof args.idleTtlMinutes !== "number" ||
            !Number.isInteger(args.idleTtlMinutes) ||
            args.idleTtlMinutes < 0 ||
            args.idleTtlMinutes > 1440
          ) {
            return toolError("Invalid idleTtlMinutes: must be an integer between 0 and 1440.");
          }
          idleTtlMinutesValue = args.idleTtlMinutes;
        }
        if (args.dryRun !== undefined && args.dryRun !== null) {
          if (typeof args.dryRun !== "boolean") {
            return toolError("Invalid dryRun: must be a boolean.");
          }
          if (args.dryRun === true) {
            cliArgs.push("--dry-run");
          }
        }
        cliArgs.push("--project-dir", cwd, "--json");

        if (isRemoteHostTarget(args.targetHost)) {
          return handleRemoteLaunch({
            cliArgs,
            targetHost: args.targetHost,
            cwd,
            deps,
            env,
            runCli,
            formatToolSuccess,
          });
        }

        const res = await runCli("garden", cliArgs, { cwd, deps, env });
        const formatted = formatToolSuccess(res.stdout, "{}");
        if (args.dryRun !== true && deps.workerReaper && typeof deps.workerReaper.registerLaunch === "function") {
          const parsed = tryParseJson(res.stdout);
          if (parsed.ok && parsed.value && typeof parsed.value === "object") {
            const tmuxSession =
              typeof parsed.value.tmux_session === "string" ? parsed.value.tmux_session.trim() : "";
            const workers =
              Array.isArray(parsed.value.tmux_spawned) && parsed.value.tmux_spawned.length > 0
                ? parsed.value.tmux_spawned
                : Array.isArray(parsed.value.workers)
                  ? parsed.value.workers.map((w) => (typeof w === "string" ? w : w?.name)).filter(Boolean)
                  : [];
            if (tmuxSession) {
              const tracked = deps.workerReaper.registerLaunch({
                tmuxSession,
                projectDir: cwd,
                workers,
                harness: harnessValue,
                oneShot: args.oneShot === true,
                idleTtlMinutes: idleTtlMinutesValue,
              });
              if (tracked && formatted.structuredContent && typeof formatted.structuredContent === "object") {
                formatted.structuredContent.idle_ttl_minutes = tracked.idleTtlMinutes;
              }
            }
          }
        }
        return formatted;
      }

      case "garden_teardown": {
        const cliArgs = ["teardown", "--project-dir", cwd];
        const validatedAgents = [];
        let validatedSession = "";

        if (args.agents !== undefined && args.agents !== null) {
          if (!Array.isArray(args.agents) || args.agents.length > 32) {
            return toolError("Invalid agents: must be an array of at most 32 agent names.");
          }
          for (const rawAgent of args.agents) {
            const agent = validateIdentifier(rawAgent, "agents[]");
            if (!agent.ok) return toolError(agent.error);
            validatedAgents.push(agent.value);
            cliArgs.push("--agent", agent.value);
          }
        }
        if (args.tmuxSession !== undefined && args.tmuxSession !== null && String(args.tmuxSession).trim() !== "") {
          const session = validateIdentifier(args.tmuxSession, "tmuxSession");
          if (!session.ok) return toolError(session.error);
          validatedSession = session.value;
          cliArgs.push("--tmux-session", session.value);
        }
        if (args.killTmux !== undefined && args.killTmux !== null) {
          if (typeof args.killTmux !== "boolean") {
            return toolError("Invalid killTmux: must be a boolean.");
          }
          if (args.killTmux === true) {
            cliArgs.push("--kill-tmux");
          }
        }
        cliArgs.push("--json");

        if (isRemoteHostTarget(args.targetHost)) {
          return handleRemoteTeardown({
            cliArgs,
            targetHost: args.targetHost,
            cwd,
            deps,
            env,
            runCli,
            formatToolSuccess,
          });
        }

        const res = await runCli("garden", cliArgs, { cwd, deps, env });
        if (deps.workerReaper && typeof deps.workerReaper.unregister === "function") {
          deps.workerReaper.unregister({
            tmuxSession: validatedSession,
            projectDir: cwd,
            agents: validatedAgents,
            killTmux: args.killTmux === true,
          });
        }
        return formatToolSuccess(res.stdout, "{}");
      }

      case "vine_status": {
        if (args.taskId !== undefined && args.taskId !== null && String(args.taskId).trim() !== "") {
          const taskId = validateIdentifier(args.taskId, "taskId");
          if (!taskId.ok) return toolError(taskId.error);
          const res = await runCli("vine", ["status", taskId.value, "--json"], { cwd, deps, env });
          return formatToolSuccess(res.stdout, "{}");
        }
        const res = await runCli("vine", ["list", "--repo", cwd, "--json"], { cwd, deps, env });
        return formatToolSuccess(res.stdout, "{}");
      }

      case "vine_audit_inspect": {
        const taskId = validateIdentifier(args.taskId, "taskId");
        if (!taskId.ok) return toolError(taskId.error);
        const cliArgs = ["audit", "inspect", taskId.value];
        if (args.sinceLastReject === true) {
          cliArgs.push("--since-last-reject");
        }
        cliArgs.push("--json");
        const res = await runCli("vine", cliArgs, { cwd, deps, env });
        return formatToolSuccess(res.stdout, "{}");
      }

      default:
        return toolError(`Unknown agent tool: ${String(toolName || "")}`);
    }
  } catch (err) {
    return formatCliFailure(toolName, err);
  }
}
