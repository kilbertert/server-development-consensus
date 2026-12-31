# Development Port Registry

This is the canonical registry for fixed host ports used by development
services on this server. It does not assign container-internal or standard
infrastructure ports.

## Static Pool

- New fixed development host ports use `11000-14999`.
- The pool is a local convention, not an IANA reservation. Before allocation,
  check the IANA registry, this file, and current TCP and UDP listeners.
- Do not allocate from the host ephemeral range. At adoption, Linux uses
  `32768-60999`; recheck `/proc/sys/net/ipv4/ip_local_port_range` before changing
  the pool or host network configuration.
- Allocate one port only when a stable host endpoint is required. Temporary
  services should use automatic allocation.
- Bind to loopback unless external access is explicitly authorized.
- Remove an allocation when its service is retired. Historical changes remain
  available in Git.

## Allocations

Add one row in ascending port order before starting a new fixed service.

| Port | Protocol | Bind address | Project/service | Owner | Purpose | Lifecycle |
| ---: | --- | --- | --- | --- | --- | --- |
| 11178 | TCP | 127.0.0.1 | Monolith evaluation / Wrangler dev worker (Hono API) | claude | Throwaway local trial of `one-ea/Monolith` in `/home/claude/Projects/Monolith`: `npx wrangler dev` against the local D1 under `server/.wrangler/state`; reachable only through 11313's proxy | temporary |
| 11313 | TCP | 127.0.0.1 | Monolith evaluation / `vite preview` + Tailscale Funnel entry | claude | Built SPA from `client/dist` plus `/api` proxy to 11178. **This is the one recorded public entry for the evaluation**: Tailscale Funnel `https://rainyun-us-oilbjice.tail5df4d7.ts.net/` (TLS at the Funnel edge, host `127.0.0.1` bind unchanged). Retire with `sudo tailscale funnel --https=443 off` | temporary |
| 12101 | TCP | 127.0.0.1 | healthcare verification instance / application | claude | Baseline verification instance for the healthcare project (HTTP) | active |
| 12106 | TCP | 127.0.0.1 | healthcare verification instance / relational database | claude | Desensitized copy of the production health database | active |
| 12107 | TCP | 127.0.0.1 | healthcare verification instance / cache | claude | Cache for the healthcare verification instance | active |
| 12108 | TCP | 127.0.0.1 | healthcare verification instance / configuration service | claude | Configuration service for the healthcare verification instance | active |
| 12110 | TCP | 127.0.0.1 | x-following-gallery / OAuth2 callback receiver | claude | Fixed endpoint, started on demand: `ops/wire-tunnel.sh` brings the `xauth.ranlei.work` receiver up for an X OAuth2 `authorization_code` exchange and stops it afterwards; nothing listens at rest | active |
| 12111 | TCP | 127.0.0.1 | devin-2api / model proxy | claude | Local OpenAI- and Anthropic-compatible proxy in front of a personal Devin subscription; `systemctl --user devin-2api.service`, downstream `/v1` tokens gated by the panel token store | active |
| 12112 | TCP | 127.0.0.1 | Claude-Mem / shared coding context | claude | Local worker and memory viewer for Claude Code and Codex; user-managed service, no public entry point | active |
| 12113 | TCP | 127.0.0.1 | freebie-radar / development | claude | Existing local development instance; no public entry point | active |
| 12121 | TCP | 127.0.0.1 | local research mirror | claude | Temporary local research server; remote access remains restricted to the development plane | temporary |
| 12150 | TCP | 127.0.0.1 | openagents-workspace / frontend preview | claude | Temporary local Next.js preview bound to loopback; no public entry point | temporary |
| 12151 | TCP | 127.0.0.1 | openagents-workspace / backend API | claude | Temporary local FastAPI verification service bound to loopback; no public entry point | temporary |
| 12160 | TCP | 127.0.0.1 | trendpower-insights / frontend preview | claude | Temporary local Vite SPA preview (`tp-insights-frontend.service`) bound to loopback with `/api` proxy to 12161; no public entry point | temporary |
| 12161 | TCP | 127.0.0.1 | trendpower-insights / backend API | claude | Temporary local FastAPI service (`tp-insights-api.service`) bound to loopback against Unix-socket `tp-insights-postgres`; no public entry point | temporary |
| 12180 | TCP | 127.0.0.1 | trendpower-sdlc / GitLab intranet tunnel | claude | Local loopback-only SOCKS5 proxy (`tp-gitlab-tunnel.service`, user systemd unit) for reaching the internal GitLab origin over the private tunnel; no public entry point | active |

## Existing Exceptions

Services established before this policy may retain documented host ports
outside the pool. New services must not copy those exceptions, and existing
services should be migrated only through a separately verified change.

Add one row in ascending port order when a pre-policy service is first recorded
or reconciled. These are recorded as they run, never renumbered: the registry
exists to state the real value an auditor can confirm, and inventing a pool-shaped
number for a live listener would make it wrong.

| Port | Protocol | Bind address | Project/service | Owner | Purpose | Lifecycle |
| ---: | --- | --- | --- | --- | --- | --- |
| 8100 | TCP | 0.0.0.0 | linkedin-lead-gen / API | claude | Lead generation API (basic auth at the application) | active |
| 8125 | TCP | 127.0.0.1 | genesis-evidence / evidence API | claude | Read-only published-evidence API; deliberate internal edge for Health-Flow, never a user domain | active |
| 8126 | TCP | 127.0.0.1 | genesis-evidence / review workbench | claude | Paper acquisition, extraction and review workbench (Bearer-gated) | active |
| 8127 | TCP | 127.0.0.1 | health-flow / user application | claude | Patient report portal and report API; public entry is `genesis-evidence.ranlei.work` | active |

Exposure is not implied by a row. `8100` binds a non-loopback address and is
recorded debt (see `fleet-ops/FLEET.md` §3.2). The three loopback rows pair with
`fleet-ops/FLEET.md` §3.2 A, `docs/deployment.md` and `health-flow/ops/README.md`
for the entry chain and its security decision.
