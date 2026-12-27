#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GARDEN_REPO_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
CERTS_DIR="$(mktemp -d "${TMPDIR:-/tmp}/garden-e2e-certs.XXXXXX")"
ORIGIN_REPO_DIR="$(mktemp -d "${TMPDIR:-/tmp}/garden-e2e-origin.XXXXXX")"
CLUSTER_PREFIX="cluster_e2e_$$_$(date +%s):"
COMPOSE_PROJECT="garden_e2e_$$"

cleanup() {
  CERTS_DIR="$CERTS_DIR" ORIGIN_REPO_DIR="$ORIGIN_REPO_DIR" GARDEN_REPO_DIR="$GARDEN_REPO_DIR" CLUSTER_PREFIX="$CLUSTER_PREFIX" \
    docker compose -p "$COMPOSE_PROJECT" -f "$SCRIPT_DIR/docker-compose.yml" down -v --remove-orphans >/dev/null 2>&1 || true
  rm -rf "$CERTS_DIR" "$ORIGIN_REPO_DIR"
}
trap cleanup EXIT

export CERTS_DIR ORIGIN_REPO_DIR GARDEN_REPO_DIR CLUSTER_PREFIX

# 1. Generate TLS CA + redis-hub server certificate
bash "$SCRIPT_DIR/gen-certs.sh" "$CERTS_DIR"

# 2. Initialize shared bare origin repo (no shared workspace volumes between node-a and node-b)
git init --bare -q -b main "$ORIGIN_REPO_DIR"
TMP_SEED="$(mktemp -d "${TMPDIR:-/tmp}/garden-e2e-seed.XXXXXX")"
git clone -q "$ORIGIN_REPO_DIR" "$TMP_SEED/repo"
mkdir -p "$TMP_SEED/repo/src"
echo "# Demo Cluster" > "$TMP_SEED/repo/README.md"
echo "hello" > "$TMP_SEED/repo/src/app.txt"
echo "other" > "$TMP_SEED/repo/src/other.txt"
git -C "$TMP_SEED/repo" config user.email "seed@example.com"
git -C "$TMP_SEED/repo" config user.name "Seed"
git -C "$TMP_SEED/repo" add README.md src/app.txt src/other.txt
git -C "$TMP_SEED/repo" commit -q -m "init"
git -C "$TMP_SEED/repo" push -q -u origin main
rm -rf "$TMP_SEED"

# 3. Boot 3-container topology (redis-hub TLS+ACL, node-a, node-b)
docker compose -p "$COMPOSE_PROJECT" -f "$SCRIPT_DIR/docker-compose.yml" up -d --build --wait

# 4. Clone mismatched checkout paths inside each isolated container FS
docker compose -p "$COMPOSE_PROJECT" -f "$SCRIPT_DIR/docker-compose.yml" exec -T node-a bash -lc '
  set -euo pipefail
  mkdir -p /srv/alice/workspaces
  if [ ! -d /srv/alice/demo-app/.git ]; then
    git clone -q /git/demo-cluster.git /srv/alice/demo-app
  fi
  git -C /srv/alice/demo-app config user.email "alice@example.com"
  git -C /srv/alice/demo-app config user.name "Alice"
'
docker compose -p "$COMPOSE_PROJECT" -f "$SCRIPT_DIR/docker-compose.yml" exec -T node-b bash -lc '
  set -euo pipefail
  mkdir -p /opt/bob/workspaces
  if [ ! -d /opt/bob/demo-worker/.git ]; then
    git clone -q /git/demo-cluster.git /opt/bob/demo-worker
  fi
  git -C /opt/bob/demo-worker config user.email "bob@example.com"
  git -C /opt/bob/demo-worker config user.name "Bob"
'

# 5. Verify garden-mcp TLS+ACL connectivity and host-safe remote strand guard across node-a & node-b
docker compose -p "$COMPOSE_PROJECT" -f "$SCRIPT_DIR/docker-compose.yml" exec -T node-b node --input-type=module -e '
  import assert from "node:assert/strict";
  import { RedisClient } from "/opt/garden/plugin/mcp/redis-client.mjs";
  const prefix = process.env.RHIZO_REDIS_PREFIX;
  const cli = new RedisClient({ redisUrl: process.env.RHIZO_REDIS_URL, prefix });
  try {
    assert.equal(await cli.ping(), "PONG");
    await cli.command("SADD", `${prefix}strands`, "task-node-b-tls");
    await cli.command(
      "HSET", `${prefix}strand:task-node-b-tls`,
      "id", "task-node-b-tls",
      "task_id", "task-node-b-tls",
      "project", "demo-cluster",
      "state", "WORKING",
      "host", "node-b",
      "machine_id", "node-b",
      "repo_id", "demo-cluster-repo",
      "strand_path", "/opt/bob/workspaces/task-node-b-tls",
      "canonical_repo", "/opt/bob/demo-worker"
    );
    console.log("[node-b] TLS+ACL Redis write OK");
  } finally {
    cli.close();
  }
'

docker compose -p "$COMPOSE_PROJECT" -f "$SCRIPT_DIR/docker-compose.yml" exec -T node-a node --input-type=module -e '
  import assert from "node:assert/strict";
  import { RedisClient, RedisSubscriber } from "/opt/garden/plugin/mcp/redis-client.mjs";
  import { collectDashboardSnapshot, evaluateStrandPrunable } from "/opt/garden/plugin/mcp/server.mjs";
  const prefix = process.env.RHIZO_REDIS_PREFIX;
  const cli = new RedisClient({ redisUrl: process.env.RHIZO_REDIS_URL, prefix });
  const sub = new RedisSubscriber({ redisUrl: process.env.RHIZO_REDIS_URL, prefix });
  try {
    assert.equal(await cli.ping(), "PONG");
    await new Promise((resolve, reject) => {
      const t = setTimeout(() => reject(new Error("TLS subscriber timeout")), 5000);
      sub.once("connected", () => { clearTimeout(t); resolve(); });
      sub.once("error", (err) => { clearTimeout(t); reject(err); });
      sub.start();
    });
    const snap = await collectDashboardSnapshot({
      projectDir: "/srv/alice/demo-app",
      redisClient: cli,
      redisConfig: { redisUrl: process.env.RHIZO_REDIS_URL, prefix },
    });
    assert.equal(snap.redisConnected, true);
    const remoteStrand = snap.strands.find((s) => s.task_id === "task-node-b-tls");
    assert.ok(remoteStrand, "Expected node-b strand visible from node-a via TLS+ACL Redis");
    assert.equal(remoteStrand.host, "node-b");
    assert.equal(remoteStrand.machine_id, "node-b");
    assert.equal(remoteStrand.repo_id, "demo-cluster-repo");
    assert.equal(remoteStrand.prunable, false);
    assert.equal(remoteStrand.isRemote, true);
    const directCheck = evaluateStrandPrunable(remoteStrand);
    assert.equal(directCheck.prunable, false);
    assert.equal(directCheck.reason, "remote_active");
    console.log("[node-a] TLS+ACL RedisClient + RedisSubscriber + host-safe snapshot OK");
  } finally {
    sub.close();
    cli.close();
  }
'

# 6. If Linux rhizo/vine/garden binaries are mounted in PATH, run full CLI cross-node checks too
docker compose -p "$COMPOSE_PROJECT" -f "$SCRIPT_DIR/docker-compose.yml" exec -T node-a bash -lc '
  if command -v rhizo >/dev/null 2>&1 && command -v vine >/dev/null 2>&1 && command -v garden >/dev/null 2>&1; then
    echo "[e2e] Running CLI cross-node checks inside containers..."
    node --test /opt/garden/tests/cluster_local_e2e.test.mjs
  else
    echo "[e2e] Linux rhizo/vine/garden binaries not installed in container image; TLS+ACL MCP verification completed."
  fi
'

echo "Tier 2 Docker Compose E2E PASSED"
