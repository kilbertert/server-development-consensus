## Repository Class Routing

Before running Git, branch, worktree, PR, MR, or review commands, check
`git config --local --get serverPolicy.repositoryClass` (unset defaults to
`managed`; unknown or unreadable values fail closed):

- **`managed` (default)**: The server delivery workflow applies in full —
  short-lived task branch or worktree via `dev-worktree`, Conventional Commits,
  one GitHub pull request, deterministic CI/Ruleset gates, and Devin Review
  triage.
- **`external`**: Another organization owns the delivery process (for example,
  enterprise GitLab/MR, branch, commit, and review conventions). Follow the
  owning organization's workflow and repository `AGENTS.md`; do not run
  `dev-worktree`, `dev-start`, `dev-pr`, or `dev-pr-review` lifecycle commands,
  and never overwrite or erase existing hook or `serverPolicy.*` metadata.
- **`local`**: Local-only sandbox with no delivery consumers — no remotes, no
  pull requests, and no CI. Configuring any remote self-revokes `local` and
  fails closed.
- **Unconditional host boundaries (all classes)**: Account boundary (`claude`
  only; never `root` or `ranlei`), host fleet and service-host rules, secret
  and private-record isolation, workspace layout (`~/Projects` and
  `~/Projects/.worktrees/`), and `DEVELOPMENT-PORT-REGISTRY.md` apply to
  `managed`, `external`, and `local` repositories alike.

## Governance Release Unit And Policy Pointers

Treat this server's policy, Codex instructions, common library, commands,
managed hooks, audit units, and configuration as one release unit. Deploy only
through `install.sh`; after a rollback, fix the blocker and rerun it instead of
manually projecting an individual policy or tool file.

Read `~/.config/server-development-consensus/SERVER-DEVELOPMENT-CONSENSUS.md`
when an operation crosses these boundaries:

- **Documentation & architecture**: Read `Bounded Doc-first` before
  material/risky work or creating/updating engineering docs; reuse
  authoritative sources and preserve acceptance/private evidence.
- **Staged delivery**: Read `Independently deployable increments` when
  splitting features across PRs; verify inactive paths and existing consumers.
- **Deployments, rollbacks & hotfixes**: Read `Deployment records`, `Rollback
  and production hotfix`, and `Delivery quick reference` before any release,
  rollback, code revert, or production hotfix.

## Managed Repository Delivery And Worktrees (`repositoryClass=managed`)

Before editing maintained files and before handoff, inspect and report the
checkout path, branch, `git status --short --branch`, `git worktree list`, and
`git branch -vv` (read-only work needs no branch). Preserve existing
uncommitted user work and never discard it to clean a worktree. Create isolated
tasks with `dev-worktree start TYPE DESCRIPTION [PATH]` (defaulting to
`~/Projects/.worktrees/`; visible top-level linked worktrees are rejected). Use
`dev-worktree preserve PATH REASON` for paused user work; this does not bypass
the pre-push overlap guard, and the daily audit reports stale lifecycle states
without deleting them. Run `dev-worktree audit` before handoff and
`dev-worktree retire PATH` only after verified integration.

Delivery flow: canonical checkout + worktree check -> one short-lived task
branch/worktree from latest `origin/<default>` -> focused Conventional Commits
(`<type>(<scope>): <subject>`, enforced by `commit-msg`) + local checks/tests
-> one PR -> deterministic CI + Ruleset gates -> merge via GitHub -> verify
`MERGED` state and paths on `origin/<default>` -> fast-forward local default
and retire only agent-owned branches/worktrees. Validate squash titles with
`dev-commit-message TITLE`; maintain `CHANGELOG.md` via `dev-changelog` when
`serverPolicy.publishesVersions=true`. Never push or force-push directly to the
default branch, use `--no-verify`, or weaken hooks, Rulesets, or required CI.
Commit, push, PR, merge, release, and deployment require current-task
authorization; agents cannot self-authorize break-glass actions.

## Review Architecture (`repositoryClass=managed`)

The server's two review layers are fixed: **Devin Review** for automatic GitHub
PR review, and **CI/Ruleset** as the only mandatory quality gate.
OpenCodeReview was retired on 2026-10-08, so do not run `ocr review` and do not
invoke its delegation mode; OpenCodeReview is retired and must not be
reinstalled, invoked, or re-enabled, and Review Sentinel is retired with it.

Devin Review automatically reviews a PR when opened, reopened, or marked ready
(not on every push). Do not turn speculative model suggestions into an
open-ended repair loop. If auto-fix pushes to the task branch, commit local
work first, then fetch and rebase on the remote task branch without
force-pushing. After material fixes, the agent requests one re-review with
`/devin review`. The Ruleset requires conversation resolution while Devin
Review's status check stays non-required (Devin Review may not be a required
merge check): non-applicable findings are answered in the thread and resolved
by the responsible agent via `dev-pr-review` (`status`, `reply`, `close-loop`),
repeating at most up to the milestone's review budget. Any future self-hosted
reviewer receives only allowed PR context (never `TEAM-MEMORY`, host config,
logs, or credentials), and public comments need human approval after redaction;
see `Development Review Sequence` in `SERVER-DEVELOPMENT-CONSENSUS.md`.

## Privacy And Public Projection (All Classes)

`TEAM-MEMORY` and internal engineering records are private by default: never
sync raw memory, logs, repo/host metadata, paths, topology, or credentials to
public services (see `Internal Knowledge And Public Projection Boundary` in
`SERVER-DEVELOPMENT-CONSENSUS.md`). Engineering articles use one explicit
public-projection workflow: do not write, push, merge, or deploy public blog
content unless the current task authorizes publication. Never move another
task's uncommitted work; follow `Engineering Article Publication` in
`SERVER-DEVELOPMENT-CONSENSUS.md` for redaction, isolated blog worktree PRs,
and `merged_waiting_deploy` vs `live` verification.
