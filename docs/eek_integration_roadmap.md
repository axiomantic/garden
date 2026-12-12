# EEK Cross-Repo Integration Roadmap

## Status and scope

This is a proposed cross-repo coordination roadmap converged across three dialectical rounds with `@eek-coltsfoot` (`telar`). Nothing is implemented yet; this document and the matching seeds exist to confirm priorities before building.

Scope spans `rhizo`, `vine`, and `garden`, alongside paired work tracked in `telar` (`eek`).

## Planned seeds (`Season: eek-integration`)

| Seed ID | Repo | Verified target | Planned behavior |
|---|---|---|---|
| `eek-harness-detection` | `rhizo` | `rhizo/src/rhizo.nim:1331-1350` (`detectHarness`) | Detect `eek` / `telar` session environment variables and session ID prefixes alongside existing harnesses. |
| `eek-systemone-plateau-routing` | `rhizo` | `rhizo/src/routing.nim:1212-1362` (`evaluateRules` at `1212-1299`, `ValueError` at `1299`, `callSystemOne` at `1302-1362`) | Parse plateau telemetry returned from `/v1/systemone` and handle plateau routing conditions in `evaluateRules` before raising `ValueError`. |
| `eek-submit-trace-ref` | `vine` | `vine/src/gate.nim:1676-1811` (`doStrandSubmit`), `vine/src/vine.nim:665-683` | Accept `--trace-ref` on `vine submit`, persist it on the strand manifest and `STRAND_SUBMITTED` payload, and include it in gate/journal metadata. |
| `eek-audit-reject-defect-codes` | `vine` | `vine/src/gate.nim:729-797` (`writeAuditMarkdownReport`, `audit-latest.md` at `746`), `vine/src/gate.nim:2010-2129` (`doStrandAudit` `reject`), `vine/src/vine.nim:852-868` | Accept repeatable `--defect` tags on `vine audit reject` and record them in JSON output, `audit-latest.md`, `journal.jsonl` details, and `AUDIT_REJECTED` payloads without enforcing a fixed enum in `vine`. |
| `eek-journal-context-and-cleanup` | `garden` | `garden/src/journal.nim:38-63` (`detectJournalContext`), `garden/src/trellis.nim:5` (`import seed`) | Detect `eek` / `telar` session metadata in `detectJournalContext` and remove the unused `import seed` in `src/trellis.nim:5`. |
| `eek-dashboard-trace-links` | `garden` | `garden/plugin/mcp/server.mjs:758-782,836-875` (`resolveExistingFile`, `readJournalEntries`), `garden/plugin/mcp/dashboard.html:894-905,1746-1777,1977-1984` (`openExternalLink`, journal `links`) | Validate `details.trace_url` (and `trace_ref`) from journal entries in `server.mjs` and render clickable trace links through `openExternalLink` in `dashboard.html`. |

## Paired `telar` (`eek`) work

These items live in `telar` and are tracked here so both sides stay compatible:

1. `EekServer` serving `POST /v1/systemone` over a warm `InProcOnnxSystemOneDriver` with `choice`, `score`, and `noul` parity plus plateau telemetry.
2. External `riders/triad_worker.rider.eek` (leaving the RFC-004 Zero-Ceremony Kernel untouched) claiming `queue:<proj>:tasks` (`taskPayload["trellis"]`, produced at `garden/src/germinate.nim:139`), running `rhizo listen` and `vine submit --trace-ref`, appending swarm-scoped 14-field events to `journal.jsonl`, and feeding `vine audit reject --defect` tags into `eek/rider/crystallize`.

## Settled non-goals

Do not build any of the following across `rhizo`, `vine`, or `garden`:

- Nimble cross-imports between `telar` and `rhizo` or `vine` (use process, HTTP, Redis, and JSONL boundaries only).
- `anynng` C-ABI bindings in `rhizo`.
- Mirroring `eek/ray/diffuse` speculative micro-forks into `vine` strands.
- Distributing `.delta` or `.kvseq` blobs over Redis.
- Decoding `EEKE` inside `garden/plugin/mcp/server.mjs`.
- A new `task_capsule` envelope (`garden/src/germinate.nim:139` already enqueues `taskPayload["trellis"]`).
- Hardcoded EEK `holes.open_count` checks in `vine gate` or a hardcoded `CRIT-*` enum in `vine`.

## Open questions to settle with `eek` before building

1. What build order and priority should the six seeds follow, such as harness/journal detection and `vine` CLI flags first, or System 1 plateau routing first?
2. Which exact JSON fields will `telar` emit on `POST /v1/systemone` plateau responses and `--trace-ref` payloads?
3. Should `vine audit reject --defect` tags follow a loose lowercase namespace convention while `vine` remains agnostic?
4. Which localhost ports and origin rules should be allowed for `details.trace_url` deep-links in the Garden Dashboard?

