# Server development consensus deployment

The shared vocabulary for server governance and AFK execution lives in
[`CONTEXT.md`](CONTEXT.md); the accepted layered-boundary decision is
[`docs/adr/0001-layered-afk-governance.md`](docs/adr/0001-layered-afk-governance.md).

This repository is the canonical source of the server development governance
release unit: the consensus policy, the installer, the managed commands, the
audit units, and the managed commands. Deploy it only
through `install.sh` from a clean checkout of this repository's default branch.

For daily work, hotfix, deployment or rollback, start with the
[delivery quick reference](SERVER-DEVELOPMENT-CONSENSUS.md#delivery-quick-reference).
Deployment records and both rollback paths live in the same policy, so the
installer publishes the guidance with the tools as one release unit.

For engineering documentation, use [Bounded Doc-first](SERVER-DEVELOPMENT-CONSENSUS.md#bounded-doc-first).
It defines sources, updates and evidence reuse; projects retain their own
directories and tools. The short agent pointer is installed with the full policy.

It was extracted on 2026-08-18 from
`kilibtert/helixent-agent-workbench` (local path `~/Projects/praxis`), which is
the Helixent product repository and no longer hosts server-level governance.
Git history is preserved: the consensus unit arrived via `git subtree split`
of `ops/server-development-consensus`, and `review-sentinel/` retains its three
commits as merge ancestry of the import commit.

`SERVER-DEVELOPMENT-CONSENSUS.md` is the canonical human and agent policy. All
development must live below `/home/claude/Projects`, whose inherited copies are:

- `~/Projects/SERVER-DEVELOPMENT-CONSENSUS.md` — the full canonical text
- `~/Projects/AGENTS.md` — a workspace pointer, not a second copy
- `~/Projects/CLAUDE.md` — a workspace pointer, not a second copy

The workspace top level is a Project memory location: a `CLAUDE.md` or
`AGENTS.md` there is loaded into every session started below `~/Projects`, so
those two files are deliberately short pointers to the full text rather than
duplicates of it. The same reasoning bounds the always-on global agent files:
every session loads `~/.claude/CLAUDE.md` and (for Codex) `~/.codex/AGENTS.md`,
and each loader warns past a per-file size — roughly 40,000 characters for
Claude Code and 32,768 bytes for Codex. Those files therefore carry only the
policy's **always-on excerpt**, the text before the `## Mandatory Git Workflow`
gate: identity, host fleet, repository classes, files and runtimes, workspace
layout, standards, and shared agent working practices. The delivery and review
sections still bind — read the full text before any commit, push, pull request,
merge, release, or deployment.

The installer derives the excerpt from `SERVER-DEVELOPMENT-CONSENSUS.md` plus
any optional managed drop-in fragments in
`~/.config/server-development-consensus/always-on.d/*.md` (sorted
lexicographically, regular readable non-symlink files only), writing the exact
same bounded text to `~/.codex/AGENTS.md`, `~/.codex/AGENTS.override.md`, and
`~/.claude/CLAUDE.md`. `bin/dev-policy-audit` compares all three installed
mirrors against the same derivation and fails when a user-writable mirror drifts
or reaches the 32,768-byte / 40,000-character load bound. A
root-maintained mirror that drifts is reported as a warning, because only
`sync-privileged-policy` can bring it back into line.

`DEVELOPMENT-PORT-REGISTRY.md` is the separate source of truth for fixed
development host-port allocations. The installer publishes it to:

- `~/.config/server-development-consensus/DEVELOPMENT-PORT-REGISTRY.md`
- `~/Projects/DEVELOPMENT-PORT-REGISTRY.md`

The installer updates user-global Codex and Claude files when they are missing
or user-writable. Root-maintained immutable files are preserved. Codex also
receives the core Git workflow through a TOML-validated update of the
user-writable `developer_instructions` field in `~/.codex/config.toml`, while
all unrelated model, provider, project, MCP, hook, and plugin settings remain
unchanged. The managed Codex default is an 872000-token context window (with
legacy 850000-token or post-effective-window `model_auto_compact_token_limit`
overrides removed so native compaction operates cleanly). Operators should verify the
selected model catalog advertises that window before installation. The updater
uses `tomlkit`, an explicit installer prerequisite, to preserve unrelated TOML
and comments safely.

The policy, Codex instructions, common library, commands, managed hooks, audit
units, and configuration are one release unit. Deploy them only through
`install.sh`. If installation rolls back, resolve the blocker and rerun the
installer; do not manually copy an individual policy or tool file into place.

The policy also defines an internal-knowledge/public-projection boundary.
TEAM-MEMORY and other engineering records remain private by default; public
material must be a separate, selected, redacted, edited, human-approved
artifact and cannot mutate or approve its internal source.

The Engineering Article Release contract standardizes a frequent cross-project
workflow without making publication automatic. After explicit authorization,
an agent creates a verified and redacted publication brief, writes a separate
article in an isolated `ranlei-blog` task worktree, runs content and rendering
checks, uses one PR and deterministic CI, and deploys only from the clean
canonical blog `main`. Its terminal states distinguish `merged_waiting_deploy`
from `live`, so a Git merge or local Hugo build cannot be reported as a
production publication.

The acceptance and system-test contract covers user-visible and cross-system
changes from requirement through evidence. It uses Gherkin scenarios for
observable acceptance outcomes, an executable QA plan for system verification,
and traceable result artifacts. Complexity/coverage and mutation analysis are
risk-triggered rather than universal gates; agents may fill specification,
implementation, review, hardening, or QA roles, but the maintained artifacts
and deterministic results are the contract.

The local enforcement layer is installed at:

- `~/.config/git/hooks/pre-push`
- `~/.config/git/hooks/pre-commit`
- `~/.config/git/hooks/commit-msg`
- forwarding wrappers for every other Git hook name
- `~/.local/lib/server-development-consensus/dev-git-common.sh`
- `~/.local/bin/dev-start`
- `~/.local/bin/dev-pr`
- `~/.local/bin/dev-commit-message`
- `~/.local/bin/dev-pr-review`
- `~/.local/bin/dev-worktree`
- `~/.local/bin/dev-policy-audit`
- `~/.local/bin/dev-changelog`
- `~/.local/bin/sync-privileged-policy`
- `~/.config/systemd/user/dev-policy-audit.{service,timer}`

GitHub Rulesets are the authoritative remote control for supported public
repositories. The local hook provides fast feedback and covers private
repositories that GitHub Free cannot protect remotely. Local hooks can be
bypassed with low-level Git options, so they complement rather than replace
remote Rulesets. Policy prohibits bypassing either layer.

Every repository in the workspace has a repository class. A server-managed
repository — the default — owns its delivery process here, so the full policy
applies. An externally governed repository belongs to another organization's
review, merge, and release process: it keeps its own commit convention,
hooks, and workflow, and the managed hooks forward to them instead of
enforcing the server delivery contract. A local repository has no delivery
consumers — no remotes, no CI, nothing downstream — so the delivery contract
does not apply to it; the class is self-revoking and a configured remote
turns it back into a finding. The class is a local marker on the
checkout, never committed and never part of the repository; the host owner
records the classification and its owning organization in the private
operations inventory. The account boundary, secret isolation, workspace
layout, worktree location, port registry, and host rules apply to every
repository regardless of class, and an unknown class is treated as
server-managed.

The managed `commit-msg` hook enforces Conventional Commits
(`<type>(<scope>): <subject>`, types `feat fix docs style refactor perf test
chore build ci revert`, optional `!` for breaking changes and an optional
scope) at commit time. It is fail-closed: a repository that opts out must set
`serverPolicy.commitMessageOverride=default-branch-only` explicitly (which
keeps the check on the default branch and allows legacy messages on task
branches during migration).

`dev-commit-message TITLE` validates a proposed PR/squash title with the same
parser, independently of local exemptions. CI in this repository calls it on
PR creation, updates and title edits. Other server-managed repositories adopt
the check in their required CI when their delivery workflow is next changed;
this installer does not edit their GitHub workflows or Rulesets. Configure
squash defaults to PR title/body and verify the final message at merge time,
including breaking-change information and the PR reference. A title check is
not a remote guarantee about a manually edited squash message.

AI review is deliberately separate from the deterministic merge gate. The
server's two-layer architecture is explicit: **Devin Review** for automatic
GitHub PR review; and **CI/Ruleset** as the only mandatory quality
gate. The local development loop has no dedicated review tool: OpenCodeReview
was retired on 2026-10-08, so its CLI, its delegated skill and its GitHub Action
are gone rather than merely uninstalled, and a milestone is reviewed by the
responsible agent's own reading of the diff plus Devin Review at the pull
request. Reintroducing a local reviewer is a separate decision that has to
bring its own acceptance evidence.

Devin Review automatically reviews the initial ready PR when it is opened,
reopened, or marked ready for review. It does not rerun after every push. The
responsible agent waits for the review, triages findings once, fixes verified
defects, and records false positives or accepted risks. Auto-fix may push a fix
commit to the task branch, so the agent commits its own work first, then fetches
and rebases on the remote task branch; it never force-pushes, and
never discards uncommitted work to make a rebase run. After a material change,
the agent requests one re-review with `/devin review`; the human operator does
not manually drive the normal review loop or close its threads.

Devin Review remains advisory, and CI and Rulesets remain the only mandatory
merge gates. What the Ruleset additionally requires is conversation resolution:
an unresolved review thread blocks the merge, so a finding cannot be merged past
unread. Devin's own status check stays non-required, which is what keeps the
vendor out of the merge path — no reviewer means no thread, and any user with
write access can resolve a thread. Devin only resolves threads it considers
addressed when a re-review is requested, so posting `/devin review` after the
fixes is what unblocks the branch; a finding triaged as not applicable is
answered in the thread with its disposition recorded and resolved by the
responsible agent, which owns the loop end to end and repeats the re-review
while it keeps opening findings, up to the milestone's review budget.
`dev-pr-review` is that loop:
`status` lists the open threads, `reply` records the disposition, `resolve`
refuses a thread with no reply from the account running it, and `close-loop`
resolves the answered threads and requests exactly one re-review. Human triage
does not disappear; it becomes an after-the-fact audit of the recorded
dispositions. CodeRabbit is the rollback path
for this layer: it is stood down through its GitHub App installation rather than
by deleting its configuration.

ClawSweeper is a different system: a self-hosted GitHub PR/issue review queue
that can publish one durable evidence and merge-readiness report. The
OpenClaw-hosted instance is not a public service for third-party repositories;
installing its GitHub App alone does not create a backend for this server. A
future server instance must begin as review-only, with read-only model workers,
least-privilege GitHub App tokens, exact-head deduplication, bounded queues and
budgets, and a human-triaged comment. It must not start with repair, push,
automerge, close, or state-publication capabilities.

Before any ClawSweeper-like deployment, the organization must explicitly allow
each repository and approve the model provider and retention boundary. Review
workers may receive only selected repository and PR context; they must never
read TEAM-MEMORY, host configuration, logs, or credentials. For a public
repository, the generated report is a redacted candidate that needs human
approval before a public GitHub comment is published.

Review Sentinel is retired: the server's self-hosted review implementation was
removed on 2026-10-18, and ADR 0008 records what was measured beforehand. Any
future self-hosted review layer is a separate decision that brings its own
acceptance evidence.

The retired OpenCodeReview workflow is not part of this architecture and must
not be re-enabled. One automatic Devin Review and at most one
agent-requested re-review after a material change are the default budget for one
logical milestone; the review-thread loop above is bounded by that budget rather
than by the reviewer, so a thread still open when it is spent is answered and
resolved with the budget as its recorded reason.

Repositories that configure a local `core.hooksPath` are migrated by storing
the old path in `serverPolicy.chainedHooksPath` and using the global wrappers.
The wrappers run the server guard and then the original project hook. A prior
global `core.hooksPath` is similarly preserved in
`serverPolicy.globalChainedHooksPath`; project-local hooks retain precedence,
matching Git's original configuration semantics.

Repositories that publish versions use Semantic Versioning (`MAJOR.MINOR.PATCH`)
and annotated tags on the merged default branch; releases are an explicit,
authorized act. PRs should stay focused (normally under ~500-800 lines) and
use a lightweight PR template (`changes`/`tests`/`checklist`) when provided.

For isolated task work, use `dev-worktree start TYPE DESCRIPTION [PATH]`. The
command fetches the remote default branch, creates a no-track task branch from
that exact commit, and records local lifecycle metadata. `dev-worktree audit`
reports every sibling worktree and fails on stale delivery states;
`dev-worktree preserve PATH REASON` records intentionally paused user work;
and `dev-worktree retire PATH` removes only a clean branch whose changes are
verified as integrated. The global pre-push hook independently rejects a push
when its committed paths overlap uncommitted paths in another worktree. None of
these commands automatically delete dirty work or a remote branch.

Run `dev-policy-audit` to inspect every repository or
`dev-policy-audit --repair` after adding repositories. The repair operation
records default branches, enables global hooks, and safely chains local hooks.
The enabled user timer audits drift once per day without automatically changing
repository state. Self-hosted runner working directories and standby or deploy
checkouts under `_runners/` are deployment artifacts, not projects: the audit
reports them as `skip runner working directory` and does not hold them to the
managed-repository rules, because the installer never manages them and a job
checkout is created and discarded by the runner. The test is the `_runners/`
directory itself, not the `_work` directory name, and it is applied before any
repository state command, so a checkout a job reclaims mid-audit is skipped
rather than reported as an inspection failure.

Run `dev-changelog [--check] [REPO]` in a repository whose work reaches a
consumer outside the development host — a published artifact or a deployed
service. It renders `CHANGELOG.md` in Keep a Changelog form from the
repository's own Conventional Commits, grouping `feat` under Added, `fix` under
Fixed, and so on, with a section per version tag and an `Unreleased` section for
what has landed since; a repository with no version tags yet renders a single
`Unreleased` section until tags are created. `--check` compares the file with
what the commits would produce and exits non-zero on a difference without
writing anything. The obligation is opted into: a repository declares
`serverPolicy.publishesVersions=true`, an absent key means it has no external
consumer, and an unmarked repository is skipped rather than failed. The command
needs `git-cliff` on `PATH` (`uv tool install git-cliff`); the policy audit warns
when it is unavailable rather than failing, since a host with no such repository
has no reason to carry it.

The installer is intentionally account-specific: run it as `claude` with
`HOME=/home/claude`. It backs up agent files, Codex config, Git config, global
hooks, and resolved config paths for ordinary repositories, linked worktrees,
and gitfile repositories before replacement. A user-level lock prevents
concurrent installs, and a failed install restores managed files, global Git
configuration, hooks, and project Git configs from that backup. If the user
systemd manager is unavailable, files are still installed and the timer is
reported as not enabled instead of leaving an ambiguous failure.

Root-maintained policy mirrors are intentionally outside the ordinary
installer's write boundary. After reviewing the canonical installed policy,
an administrator synchronizes them explicitly:

```bash
expected_sha256="$(sha256sum /home/claude/.config/server-development-consensus/SERVER-DEVELOPMENT-CONSENSUS.md | awk '{print $1}')"
sudo install -o root -g root -m 0755 \
  /home/claude/.local/bin/sync-privileged-policy \
  /usr/local/sbin/sync-privileged-policy
sudo /usr/local/sbin/sync-privileged-policy \
  --expected-sha256 "$expected_sha256"
sudo /usr/local/sbin/sync-privileged-policy --verify \
  --expected-sha256 "$expected_sha256"
```

The privileged tool refuses to run from a user-owned or writable executable,
pins the user-owned canonical source to the explicitly reviewed SHA-256, and
has four fixed targets. It rejects symlinks and unexpected ownership, preserves
each target's mode and ownership, creates a complete pre-change backup below
`/var/backups/server-development-consensus`, writes a JSON manifest and an
append-only JSONL audit record, uses atomic replacement, and rolls back all
targets if a replacement or post-write verification fails. The four mirrors
are `/etc/agent-governance/server-development-consensus.md`,
`~/.codex/AGENTS.md`, `~/.codex/AGENTS.override.md`, and
`~/.claude/CLAUDE.md` (with `~` meaning `/home/claude`). The `/etc` mirror keeps
the full canonical text — it is never loaded by a model and exists for
auditors — while the three always-on mirrors carry the bounded excerpt
described above.

The installer restores its snapshots if installation fails. Resolve the blocker
and rerun the canonical installer; individual policy files and tools are not
deployed manually. A deliberate governance rollback is a reviewed release-unit
change delivered through the same installer. Remote Rulesets remain separate
and must never be removed to work around a failed deterministic check. AI review
policy changes require an explicit governance decision based on measured value,
cost, latency, and false positives.
