#!/usr/bin/env node
const { spawn } = require("child_process");
const path = require("path");

const serverPath = path.resolve(__dirname, "..", "plugin", "mcp", "server.mjs");

const child = spawn(process.execPath, [serverPath, ...process.argv.slice(2)], {
  stdio: "inherit",
  env: process.env,
});

for (const sig of ["SIGINT", "SIGTERM"]) {
  process.on(sig, () => {
    if (!child.killed) {
      child.kill(sig);
    }
  });
}

child.on("error", (err) => {
  process.stderr.write(`Failed to launch garden-mcp server: ${err.message}\n`);
  process.exit(1);
});

child.on("exit", (code, signal) => {
  if (signal) {
    process.kill(process.pid, signal);
    return;
  }
  process.exit(code !== null ? code : 0);
});
