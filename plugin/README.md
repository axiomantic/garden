# Garden Triad Antigravity Plugin

Marketplace-ready Antigravity plugin bundling the **Garden + Rhizo + Vine** coordination skills and a zero-dependency Node ESM **MCP App dashboard** (`garden-triad`).

## Features

- **Bundled Triad Skills (`skills/`)**: Self-contained copies of all Garden skills (`garden`, `frame-problem`, `altitude-check`, `prune-changeset`, `choose-personas`, `dialectical-pump`, `plan-implementation`, `launch-workers`, `orchestrate-swarm`) alongside `rhizo` and `vine`.
- **Interactive MCP App Dashboard (`garden_dashboard`)**:
  - Exposed in conversation (`ui://garden/dashboard.html`), the side pane (`aux_pane`), and the full-page sidebar (`global`).
  - Live telemetry from `vine list --json`, `rhizo who --all --json`, `garden plant --list --json`, and Gate/Audit Markdown reports under `/tmp/vine-*` and `/tmp/garden-*`.
  - App-only `garden_refresh_state` and path-jailed `garden_read_report` tools for live refreshes and inline report inspection without extra LLM token overhead.
- **Zero External Dependencies**: `mcp/server.mjs` uses only built-in `node:*` modules, and `mcp/dashboard.html` is a single self-contained document compliant with Antigravity's default `default-src 'none'` CSP.

## Installation

### From Antigravity Marketplace

Install the **Garden Triad** (`garden`) plugin from the Antigravity Marketplace, then open **Garden** from the sidebar or side-pane `+` menu.

### Local Development Symlink

Symlink the `plugin/` directory into your local Antigravity plugins folder:

```bash
ln -s /path/to/garden/plugin ~/.gemini/config/plugins/garden
```

Antigravity discovers `~/.gemini/config/plugins/garden/plugin.json` automatically without restarting. Ensure `node` (v20+) and the `garden`, `rhizo`, and `vine` CLIs are available on `PATH`.

## Syncing Bundled Skills

When updating Garden, Rhizo, or Vine skill files, refresh `plugin/skills/` cleanly with zero dangling symlinks:

```bash
./scripts/sync_plugin_skills.sh
```

The script resolves all Garden skills from `skills/`, `rhizo` from `../rhizo/skills/rhizo`, `../../../rhizo/skills/rhizo`, or `~/.gemini/config/skills/rhizo`, and `vine` from `../vine/skills/vine`, `../../../vine/skills/vine`, or `~/.gemini/config/skills/vine`.
