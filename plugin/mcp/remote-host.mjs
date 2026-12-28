// plugin/mcp/remote-host.mjs
// Cohesive host-targeted launch/teardown delegation helper.
// Keeps worker-reaper.mjs strictly local-only (remote host sessions are never tracked or reaped locally).

const HOST_TARGET_RE = /^[a-zA-Z0-9][a-zA-Z0-9._:-]*$/;

export function validateTargetHost(raw) {
  if (typeof raw !== "string") {
    return { ok: false, error: "Invalid targetHost: must be a non-empty string." };
  }
  if (raw.includes("\0")) {
    return { ok: false, error: "Invalid targetHost: must not contain NUL bytes." };
  }
  const trimmed = raw.trim();
  if (trimmed.length === 0 || trimmed.length > 128) {
    return { ok: false, error: "Invalid targetHost: must be 1..128 characters." };
  }
  if (trimmed.startsWith("-")) {
    return { ok: false, error: "Invalid targetHost: leading '-' is not allowed." };
  }
  if (!HOST_TARGET_RE.test(trimmed)) {
    return { ok: false, error: "Invalid targetHost: contains disallowed characters." };
  }
  return { ok: true, value: trimmed };
}

export function isRemoteHostTarget(raw) {
  return raw !== undefined && raw !== null && String(raw).trim() !== "";
}

export function buildRemoteLaunchArgs(baseCliArgs, targetHost) {
  return [...baseCliArgs, "--host", targetHost];
}

export function buildRemoteTeardownArgs(baseCliArgs, targetHost) {
  return [...baseCliArgs, "--host", targetHost];
}

export async function handleRemoteLaunch({
  cliArgs,
  targetHost,
  cwd,
  deps,
  env,
  runCli,
  formatToolSuccess,
}) {
  const checked = validateTargetHost(targetHost);
  if (!checked.ok) {
    return {
      isError: true,
      content: [{ type: "text", text: checked.error }],
    };
  }
  const remoteArgs = buildRemoteLaunchArgs(cliArgs, checked.value);
  const res = await runCli("garden", remoteArgs, { cwd, deps, env });
  const formatted = formatToolSuccess(res.stdout, "{}");
  if (formatted.structuredContent && typeof formatted.structuredContent === "object") {
    formatted.structuredContent.remote_host = checked.value;
    formatted.structuredContent.tracked_locally = false;
  }
  return formatted;
}

export async function handleRemoteTeardown({
  cliArgs,
  targetHost,
  cwd,
  deps,
  env,
  runCli,
  formatToolSuccess,
}) {
  const checked = validateTargetHost(targetHost);
  if (!checked.ok) {
    return {
      isError: true,
      content: [{ type: "text", text: checked.error }],
    };
  }
  const remoteArgs = buildRemoteTeardownArgs(cliArgs, checked.value);
  const res = await runCli("garden", remoteArgs, { cwd, deps, env });
  const formatted = formatToolSuccess(res.stdout, "{}");
  if (formatted.structuredContent && typeof formatted.structuredContent === "object") {
    formatted.structuredContent.remote_host = checked.value;
    formatted.structuredContent.tracked_locally = false;
  }
  return formatted;
}
