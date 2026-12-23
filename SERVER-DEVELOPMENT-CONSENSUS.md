# Server Development Consensus

This is the non-negotiable development policy for this server. It applies to
all projects, interactive shells, Codex sessions, Claude Code sessions, and
other agent tools. Project instructions may add stricter rules but must not
weaken this policy.

## Account Boundary

- `claude` is the only interactive development account and owns developer
  tools, project source, caches, user services, and AI-tool configuration.
- `root` is for explicit host maintenance only: packages, system services,
  Docker daemon administration, Nginx, SSH, accounts, and recovery. Never
  develop, run AI tools, start project applications, or store source in
  `/root`.
- `ranlei` is a locked, non-login service identity for `/opt/ranlei-blog`. Do
  not use it for development or change the account without an explicit service
  migration.

## Host Fleet And Multi-Host Development

The fleet is not a single machine. Every host that an agent may reach, deploy
to, or reason about has exactly one declared role, one owner, and one
documented access path. The role model and its rules live in this policy; the
concrete inventory (addresses, access methods, and where credentials are kept)
is internal operating record and stays in the private operations record, never
in this public repository.

Host roles:

- **development host** — the interactive host this policy describes:
  `/home/claude/Projects`, the `claude` account, `systemctl --user` units, and
  the development port registry. One active development host is the norm; a
  second one is a deliberate split of work, not an accident of convenience.
- **project production host** — runs the deployable service of exactly one
  project for real users. It is not a development environment, and it does not
  carry a second project's work without an explicit decision.
- **service host** — carries the deployable services of more than one project
  for real users, each isolated from the others under its own project-scoped
  service identity. It is the role a host takes when the operator's direction
  is that services live on service hosts and the development host develops. A
  host that gains a second project changes role from `project production host`
  to `service host`; that change is recorded, never drifted into.
- **shared service host** — backs one or more projects with a database, queue,
  proxy, or comparable dependency.
- **runner host** — hosts CI runners and deployment working directories.

`project production host` and `service host` are both **service hosts**: they
serve real users rather than develop, and every rule below that says "service
host" applies to both.

Rules:

- A host joins the fleet through an explicit, recorded decision that names its
  role, owner, purpose, and lifecycle, and that adds it to the private
  operations inventory. A host without a declared role is not covered by this
  policy, and agent work is not allowed on it.
- **The development host carries no service reachable from outside the
  development plane.** It terminates no public entry point, and it binds no
  non-loopback address in order to serve a real user. A service found doing so
  is debt to be worked off under the migration rules below, not an exception to
  this one. This is what makes the two kinds of host mutually exclusive rather
  than merely different in emphasis.
- Service hosts are deployed to, not developed on: no source checkout under a
  user workspace, no interactive agent session, no editing of running code.
  Changes reach them only as an artifact built from a merged revision of the
  protected default branch.
- **A service identity has the scope of one project** — not one process, and
  not the whole host. A project's processes share one identity; two projects
  never do. The identity is a system account with no login shell, no password,
  no sudo, and no shared group membership, with a home under that project's
  service root; it runs the project's processes under the host's service
  manager, never as the interactive development account and never as an
  unmanaged foreground process. Sharing one identity across projects makes
  every credential file that ownership and mode protect readable by every
  service on the host, so a single defect in one project yields every other
  project's production credentials with no privilege escalation and no lateral
  movement. A host's service identity count therefore follows its project
  count.
- Internal service ports on a service host bind to loopback and are declared
  with that host's role. Each host owns the registry of the fixed ports it
  allocates, and those pools are disjoint: a port number means the same thing on
  every host, and no two hosts can silently collide. The development port
  registry governs the development host, not the fleet. A port inherited from a
  host being migrated away from may be kept as a recorded exception; a new
  service never copies such an exception.
- Only a service's public entry point may bind a non-loopback address. Each
  such exposure — firewall rule, cloud security group, reverse proxy, TLS
  termination — is an explicit security decision recorded with the host.
- **Changing an exposure is decided from observed traffic, never from which
  ports are listening.** A service bound to a non-loopback address is not proof
  that anything uses it, and a service with nothing listening is not proof that
  it is dead: an on-demand service behind a permanent entry point looks exactly
  like an abandoned one. Before an exposure is closed, an entry point is moved,
  or a service is retired, its actual use is observed and the observation is
  recorded. Where observing it is not possible, the service is treated as in
  use.
- **Every host belongs to exactly one trust plane.** The *development plane* is
  a private overlay carrying machine-to-machine access between the development
  host and the hosts that run agent or CI work; joining it is a recorded
  decision, not something fleet membership implies. The *service plane* is
  public SSH with public key authentication only, with the cloud firewall
  restricted to known sources. A service host does not join the development
  plane, because that would make production reachability depend on a
  third-party control plane and a personal account. Password authentication is
  disabled on every host, and every management interface binds loopback or the
  private plane.
- **The governance release unit is installed where agents and review run.** It
  is installed on the development host and on runner hosts that adjudicate
  review; a service host receives only its projects' deployment artifacts.
  Installing rules that constrain agent sessions on a host that runs no agent
  session adds attack surface without adding control.
- **Migration is a contract, not an improvisation.** A service moves to a
  service host only when all of these hold: its deployment assets are versioned
  in the project repository; it has an executable acceptance check whose result
  is recorded with the build identity, environment, and timestamp; the previous
  deployment keeps running until the new one passes that check; and switching
  traffic and retiring the previous instance are two separate steps, so the
  rollback path is never lost in the step that proves the new path. Moving a
  public entry point is one deliberate, canaried change, never a side effect of
  moving a service.
- **Migration is triggered by work, not by a schedule.** A new service is
  deployed to a service host directly; an existing service moves when it is
  next changed. The first batch is the set of services that bind a non-loopback
  address with no tunnel in front of them: they have neither a reason to be on
  the development host nor a recorded exposure decision. No batch table is kept
  after that, because a list that is not derived from a criterion goes stale.
- **Access material lives in one encrypted inventory held outside version
  control**, encrypted to a key the operator alone holds. It records hosts,
  roles, owners, access paths, data-source pointers, entry-point secrets, and,
  for each project, where its environment file lives; it holds secrets
  themselves only where no indirection is possible. The map of the fleet is not
  published alongside the rules for it. Plaintext credentials are migrated
  entry by entry as the service they belong to is touched, never in one sweep
  that breaks every dependent at once.
- **CI runners are part of the development host role and stay there.** Runners
  are consumers of the development flow, not user-facing services, and a
  service host's restricted egress makes it a poor runner host. Converting them
  to one-job-per-runner instances is deferred.
- Until a new service host passes the project's acceptance checks, the
  previous host and the previous deployment stay available as the rollback
  path. A migration never makes the old host unrecoverable in the same step.
- Changing a host's role, moving a public entry point, and retiring a host are
  deliberate changes: they carry the same evidence and review requirements as a
  code change and are never the side effect of a deployment command.

- **A host's role is recorded in exactly one machine-readable place.** The
  concrete inventory lives, as always, in the private operations record; what
  this rule adds is that it is machine-readable rather than prose, so that a
  tool can answer "which host am I on and what may it do" without a human
  reading a table. Two records naming the same host's role is the failure this
  avoids: they drift, and a reader cannot tell which one is current. The
  narrative half of a private record — exposure inventories, ingress chains,
  change and rollback ledgers, credentials locations — stays prose, because a
  machine-readable file cannot carry the reasoning that makes those useful.

- **A project declares which hosts it reaches, and that declaration is
  reviewed.** The declaration names targets by logical name and carries the
  paths that matter; addresses, fingerprints, and credentials stay in the
  private record. The split is what lets the declaration live in the project
  repository — reviewed in the same pull request as the change that needs it —
  without publishing a map of the fleet. A project whose repository another
  organization governs keeps both halves outside version control.

- **Reaching a host is a fixed operation, not a fresh script.** The form — how
  to run a command, read a file, copy an artifact — is uniform across hosts;
  only what happens after arrival belongs to the project. This is what the
  declaration buys: the three things `ssh` config cannot answer — what a host
  is, where things belong on it, and what success looks like — become readable
  instead of being re-derived by hand each time.

- **Identity is asserted before anything reaches a host.** A host whose key
  does not match its record is unreachable, not merely suspect. A host absent
  from the record is unreachable as well: an unrecorded machine is not
  guessed at. This is the same fail-closed shape as an unreadable repository
  class, and it is the rule that turns "I deployed to the wrong machine" from
  a thing discovered afterwards into a thing that could not happen.

- **Reaching a service host is not the same as changing one.** Running a
  command or writing a file on a host that serves users is gated: the written
  artifact must be identified, and reading is unrestricted. A tool that makes
  hand-editing production convenient erodes this section rather than serving
  it. The gate's purpose is to make the discouraged path require a deliberate
  act, not to make it impossible — the rule it enforces is the one above,
  that changes reach service hosts as artifacts built from a merged revision.

**Enforcement.** Most of this section is a convention: it is enforced by
review, not by automation. The checks that do exist — port registry presence
and integrity, workspace and worktree lifecycle, the installer's managed
copies, and the managed Git hooks — are the only rules here that fail on their
own. A rule in this section without a check is still binding, but nothing will
stop a violation, so the operator is the control. Treating a convention as
automation is the failure this paragraph exists to prevent.

## Repository Classes

This policy describes how work is delivered *on this host*. It applies in full
only to repositories whose delivery process this host owns; a repository whose
process belongs to another organization keeps its own rules. Every repository
in the workspace has exactly one class:

- **server-managed repository** — the default class. The host workspace owns
  the task branch, the pull request, deterministic CI, and the protected
  default branch, so every rule in this policy applies.
- **externally governed repository** — a repository whose review, merge, and
  release process another organization owns. The host owner classifies it when
  it enters the workspace and records the classification, with its owning
  organization and purpose, in the private operations inventory. The
  classification is a local marker on that checkout; it is never committed and
  never travels with the repository.
- **local repository** — a repository with no delivery consumers: no remotes,
  no pull requests, no CI, and nothing downstream of its default branch.
  Sandboxes and experiments live here. The host owner classifies it with the
  same local configuration marker; the exemption is justified by the absence
  of consumers, not by where the checkout sits.

An externally governed repository is exempt from the rules that describe how
*this host* delivers code:

- the protected-default-branch local guard, the task-branch workflow, and the
  pull-request gate;
- the Conventional Commits contract and the commit-time default-branch policy;
- the server task lifecycle commands and the delivery bookkeeping they record;
- the server-side audit of that repository's delivery branches and worktrees.

The host stops maintaining its own delivery metadata in an externally governed
repository, but it does not rewrite what is already present. Those keys can
still point at the repository's own hook chain or at a paused worktree, and
erasing them would break a process this host does not own.

A local repository is exempt from the same delivery rules for the opposite
reason: not because someone else's process owns them, but because there is no
delivery process for them to describe. Commits on its default branch and in
its only checkout are allowed, the Conventional Commits contract and the task
lifecycle commands do not apply, and pushing is impossible in practice — the
push guard requires a configured remote and the class forbids one. The class
is self-revoking: a repository that configures a remote has acquired a
consumer, the class check fails closed, and the delivery rules apply again
until the marker is revisited. The audit reports the contradiction as a
finding rather than letting it pass as either class.

Exemption is not a security boundary moving. Everything that describes *this
host*, *this account*, and *this workspace* still applies to every repository
regardless of class, and is never waived by the class marker:

- the account boundary and secret isolation;
- workspace layout, including where a task worktree may live;
- the development port registry and the listener and exposure rules;
- the host fleet rules and every rule about changing host state.

The class decides scope, not priority. It cannot exempt a server-managed
repository from a security invariant, cannot relax the account boundary, and
cannot reclassify work that this host is already delivering. Nor does it make
another organization's process subordinate: an outside review process is a
reason to be more careful, not less. This host must not overwrite, weaken,
silently repair, or take over a process it does not own, and it must not read
its own delivery metadata into a repository it does not own.

The AFK compatibility contract and the invariants it publishes describe
server-managed repositories. Classifying a repository is a scope declaration
made by the host owner, never a structured exception chosen by a project:
an unknown or unreadable class is treated as server-managed, so an exemption
can never widen by accident. Changing a repository's class carries the same
recorded decision, evidence, and review requirements as changing a host role.

## Files And Runtimes

- This section describes the development host. A project production host
  uses the service layout declared with that project, under the fleet rules
  in `Host Fleet And Multi-Host Development`.
- Create and maintain projects only below `/home/claude/Projects`.
- `/home/ranlei/Project` and related `/home/ranlei/*` paths are compatibility
  symlinks. Do not create new work there, replace them, or remove them until
  live service and Docker references have been explicitly migrated.
- User AI tools, Conda, caches, VS Code Server, and user configuration belong
  below `/home/claude`. System Node under `/usr/local` is root-maintained.
- The policy, Codex instructions, common library, commands, managed hooks,
  audit units, and configuration are one release unit. Deploy them only through
  the canonical installer. If installation rolls back, fix the blocker and
  rerun it; never project an individual policy or tool file manually.
- Keep new developer-owned files private by default (`umask 027`). Do not use
  ACLs, cross-user groups, or recursive cross-account ownership changes as a
  shortcut.

## Workspace Layout

The projects workspace is a curated area, and its top level stays
predictable so that people and agents can tell active work from history at
a glance.

- The top level of `/home/claude/Projects` may contain only: canonical
  checkouts of active projects named after their origin repository; policy
  and index files maintained by the canonical installer (AGENTS.md,
  CLAUDE.md, SERVER-DEVELOPMENT-CONSENSUS.md, DEVELOPMENT-PORT-REGISTRY.md,
  WORKSPACE.md, INDEX.md); and underscore-prefixed functional directories
  (`_archive/`, `_runners/`).
- Task worktrees are created with `dev-worktree start`. Its default
  location is the managed central area `/home/claude/Projects/.worktrees/`;
  an explicitly given path is honored only inside a repository checkout,
  where the worktree must be gitignored. Linked worktrees must never appear
  as visible top-level entries: `dev-worktree start` rejects them, and
  `dev-worktree audit` plus the daily policy audit report them as
  violations.
- Projects follow a restore-then-work archive flow: a project idle for
  more than 30 days with no service references moves to
  `_archive/<year>/`; before work resumes it moves back to the top level
  or is re-cloned from its origin, and development never happens inside
  `_archive/`.
- Deployment artifacts (self-hosted runner working directories, standby or
  deploy checkouts) are not top-level projects. They live under
  `_runners/` or another dedicated, service-managed location and are
  referenced by their systemd units; existing top-level deploy checkouts
  migrate there as part of that service migration.

## Standards-Based Engineering

- Before defining or changing a public contract, protocol, schema, diagnostic
  taxonomy, logging or telemetry model, security boundary, persistence
  guarantee, time or locale behavior, or cross-system interface, check for an
  applicable authoritative standard or official platform specification.
- Prefer, in order: formal standards and official specifications, official
  dependency documentation, verified repository conventions, established de
  facto standards, then a documented local design.
- When a standard materially affects observable behavior, record its scope and
  concrete mapping, and verify the implementation with focused tests.
- Do not use "best practice" to justify speculative abstractions, dependencies,
  or complexity. When no applicable standard exists, follow established
  repository conventions and document important tradeoffs.
- Routine local naming and implementation details do not require external
  research unless ambiguity or interoperability risk makes it useful.

## Agent Working Practices

These practices apply to agent work across repository classes. Each project
keeps its own conventions and applicable delivery process.

- **Communicate for the decision.** Default to Chinese in conversation and
  follow the user's latest language choice. For artifacts, use the project's
  conventions unless the user specifies a language.
  Answer the question first. When asked to choose, give a recommendation and
  the decisive reason. Put limitations where they change the decision. Send
  progress updates when a finding changes the approach, work is blocked, or
  the user needs to decide.
- **Match the requested scope.** Discussion and review are read-only unless
  changes are authorized. When editing, make the smallest complete change:
  update affected callers, tests, configuration and guidance together. Track
  unrelated issues separately. Decide low-risk, reversible details locally.
- **Check the evidence.** Use the relevant source, callers, configuration and
  observed behavior. When a conclusion depends on uncertain third-party
  behavior, check the official source for the applicable version. When the
  user requests research or the answer depends on current facts, check the
  primary source rather than relying on memory.
- **Keep implementation simple.** Reuse code with the same contract and
  abstract for a current need. Validate unknown inputs at the boundary that
  owns them. Handle failures where they can be recovered or translated under
  the contract; otherwise pass them on with context. Retry only transient
  failures on operations safe to repeat, and cap the attempts. Use only
  contract-defined fallbacks. Log useful diagnostic events and explain
  non-obvious constraints in comments.
- **Verify what changes.** Run applicable project checks and exercise the
  changed behavior and affected existing paths. Reuse evidence that still
  applies. Keep required tests and evidence; otherwise turn a temporary
  reproducer into a maintained test only to guard a concrete regression.
  Use hashes for integrity requirements, not ordinary reading or editing of
  inspectable content. Report the artifact location, what it enables, the
  decisive checks and any gap that affects use or acceptance.
- **Resolve authority before acting.** Check what you can first. Ask when
  the missing decision materially changes scope, acceptance, cost or
  authority. Before destructive data changes, production configuration changes
  or other irreversible actions, explain the target, scope and impact and
  get explicit approval. Ask again if those conditions materially change.
- **Minimize sensitive data.** Access only the credentials, personal
  information and production data the task needs. Keep sensitive values out
  of source, logs and replies.

> **Always-on excerpt — bounded on purpose.** Every Claude Code session loads
> this file, and Claude Code warns when one instruction file passes ~40,000
> characters. The always-on copy ends before `Mandatory Git Workflow`.
> The delivery and review sections — `Mandatory Git Workflow`,
> `Git And Worktree Delivery Invariants`, `Acceptance And System-Test Evidence`,
> `Pull Request Gate`, `Agent Behavior`, `Development Review Sequence`,
> `Internal Knowledge And Public Projection Boundary`, `Engineering Article
> Publication`, `Services And Docker`, `Emergency Changes` — are the full
> policy at `/home/claude/.config/server-development-consensus/SERVER-DEVELOPMENT-CONSENSUS.md`.
> They still bind: read that file before any commit, push, pull request, merge,
> release, or deployment.

Before material or risky changes, or creating or updating engineering docs,
read **Bounded Doc-first** in the full policy above; reuse the project's
authoritative sources and size the documentation to the change.

## Mandatory Git Workflow

The default branch (`main`, `master`, or the remote's configured default) is a
protected integration branch. It must represent reviewed, tested, deployable
code. Normal development never happens directly on it.

For every code, configuration, schema, infrastructure-as-code, or maintained
documentation change:

1. Establish the repository's canonical checkout before editing. Fetch with
   pruning, inspect every worktree and branch, and update the default branch
   using fast-forward only. A task worktree is not the canonical checkout
   unless that handoff path is explicitly recorded.
2. Create one short-lived branch for one logical task before editing tracked
   files. Use `feat/`, `fix/`, `refactor/`, `docs/`, `test/`, `chore/`, or
   `hotfix/`, followed by a short lowercase kebab-case description. Agent-owned
   branches may use their established prefix, such as `codex/`.
3. Make focused commits. Each commit should leave the branch coherent; use the
   project's commit convention, or clear Conventional Commit style when none
   exists. Commit messages must use Conventional Commits
   (`<type>(<scope>): <subject>`, types `feat fix docs style refactor perf test
   chore build ci revert`, with an optional `!` for breaking changes and an
   optional scope). The managed `commit-msg` hook enforces this format at commit
   time; it is fail-closed, and a repository that opts out must set
   `serverPolicy.commitMessageOverride=default-branch-only` explicitly. Keep
   each commit small and focused; as a guardrail, a single commit is normally
   under 300 changed lines and a PR under 500-800 lines. Never commit secrets,
   local credentials, `.env` contents, or unrelated generated artifacts.
   The final hosting-generated squash commit follows the same contract: a
   local hook does not run on GitHub. Use a Conventional Commit PR title and
   validate it in deterministic CI, including the `edited` PR event. The
   portable `dev-commit-message TITLE` check shares the hook's parser and does
   not inherit local class or migration exemptions. Pass titles as quoted data,
   never interpolate PR text into shell code. Before merging, verify the final
   title and body, preserve `!` / `BREAKING CHANGE` and migration instructions,
   and retain the PR reference. Configure squash defaults to PR title and body
   where supported; CI on the PR title does not prevent a human from editing
   the merge message, so final-message verification remains required.
4. Run the repository's formatter, static checks, tests, and build in
   proportion to the change. Add or update tests for regressions and non-trivial
   behavior. Record any check that cannot be run.
5. Push the task branch and open one pull request. Multiple commits and pushes
   belong to that same branch and PR; each push reruns deterministic CI, not an
   unbounded AI review. Do not create a new PR for every commit.
6. Keep the PR focused, describe the behavior and verification, and resolve
   review threads. Use a lightweight PR template (`changes`, `tests`, `checklist`
   sections, with an issue/`#123` reference when applicable) when a repository
   provides one; otherwise describe the change, its verification, and its scope
   in the PR body. A PR is normally under 500-800 lines. All required
   deterministic CI checks must complete successfully. AI review is advisory by
   default: verified findings must be fixed, while false positives, findings
   outside the agreed threat model, and accepted risks require explicit human
   triage rather than repeated model runs.
7. Merge through the Git hosting service after the branch is current and every
   required check passes. Prefer squash merge unless project history requires a
   different method. After the hosting service confirms the merge, fetch with
   pruning, verify the merge commit and changed paths on `origin/main`, fast-
   forward the local default branch, and only then delete agent-owned task
   branches and worktrees.

8. When a repository publishes versions, use Semantic Versioning
   (`MAJOR.MINOR.PATCH`; a `!` breaking change or incompatible API bumps MAJOR,
   a backward-compatible feature bumps MINOR, a backward-compatible fix bumps
   PATCH). Create annotated tags (`git tag -a`) on the merged default branch and
   push them separately. Releases are a deliberate, authorized act: a repository
   should agree its versioning contract and release cadence before tagging
   begins.

9. A repository whose work reaches a consumer outside the development host —
   because it publishes versioned artifacts, or because it is deployed to run
   for real users — keeps a `CHANGELOG.md` in the [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
   format: one section per released or deployed version, carrying the changes
   that version contains. The changelog is what that consumer reads between two
   versions; the commit log is not, because it is written for the history, not
   for the reader comparing releases. The obligation is about **who consumes the
   result**, not about the mechanism that delivers it: a deployable service and a
   published package owe the same changelog for the same reason, and a service
   with no version tags at all is the case that needs one most, because its
   operator otherwise has only the commit log to tell deployments apart. **The
   obligation is opted into, never inferred.** A repository declares it with
   `serverPolicy.publishesVersions=true`; the declaration is absent by default,
   and a repository that does not carry it keeps no such obligation — most
   repositories on this host are single-operator work with no external consumer,
   and a changelog nobody reads becomes a file that drifts out of date rather
   than evidence. It is a local marker in the same shape as the repository class
   and is never committed. A fork is not a consumer-facing repository: when the
   origin remote is the upstream project, its versions and its changelog belong
   to that project, not to this host. Externally governed repositories are
   excluded for the reason their class already gives — their release process is
   another organization's to define.

   The obligation reaches a repository's content; the server enforces the
   declaration, not the quality of the prose. When a repository declares it, the
   declared fact is what the policy audit checks: a repository without a
   changelog, or one whose changelog no longer matches the commits since its last
   version, is reported. The audit reports it and does not repair it, because
   generating a changelog is a decision about what a release contains — use
   `dev-changelog` to render the sections from the repository's own Conventional
   Commits once that decision is made.

   A section's boundary is a version tag and nothing else, so a deployed service
   that creates no tags renders a single `Unreleased` section — its changelog
   answers "what has landed" but not "what was in the last deployment". That is
   a real and stated limit, not a hidden one: this rule requires the changelog,
   and it does not by itself require a tagging practice. A repository that needs
   its deployments told apart creates a tag at each deployment, which is the
   decision the preceding paragraph already governs, and the changelog then
   splits into one section per deployment with no further change. Until then the
   `Unreleased` section is a starting point, not a substitute.

Direct pushes, force pushes, local merges pushed to the default branch, and
using `--no-verify` to bypass the server guard are prohibited. Do not weaken or
disable a GitHub Ruleset, required deterministic check, or Git hook to make a
change pass. AI review workflows may be paused or reconfigured through an
explicit governance decision when their cost, latency, or false-positive rate
is disproportionate; that is not a CI bypass.

If existing uncommitted work is found on a default branch, preserve it by
creating a task branch in place before continuing. Never discard it merely to
make the worktree clean. Read-only investigation and analysis tasks do not
require a branch.

### Delivery quick reference

Use this index after establishing the repository class and canonical checkout.
The linked sections define the requirements; the table is an execution aid.

| Situation | Route | Completion evidence |
|---|---|---|
| Daily task | Inspect worktrees → `dev-worktree start TYPE DESCRIPTION` → focused commits → PR → checks and review → GitHub merge | [Verified remote paths, local fast-forward, separate cleanup results](#git-and-worktree-delivery-invariants) |
| Main moved | Fetch with pruning → integrate the current default into the task branch without rewriting published history → rerun checks | Current base is an ancestor; CI passed on the updated branch |
| A large feature is unfinished | Apply [independently deployable increments](#independently-deployable-increments) before merging each slice | Existing behavior and unrelated delivery remain usable with the feature inactive |
| Urgent defect | `hotfix/*` → same PR/check/review route | [Production baseline identified and regression verified](#rollback-and-production-hotfix) |
| Deploy | Select a merged revision's immutable artifact → acceptance → authorized deployment | [Deployment record and runtime verification](#deployment-records) |
| Roll back | Check data/config compatibility → restore prior artifact; independently revert code through a PR | [Two recorded outcomes](#rollback-and-production-hotfix) |
| Dirty or divergent canonical checkout | Preserve user work; develop in a fresh task worktree | Report pending local reconciliation; never reset or rebase someone else's work |

### Independently deployable increments

A completed implementation stage is not necessarily a deployable increment.
Before splitting material work and before merging each slice, use the existing
task, acceptance plan and PR to state its current observable effect, inactive
capabilities, dependencies, compatibility evidence and recovery path. Link the
evidence rather than creating a second plan. A parent feature may remain
unfinished while a compatible increment is merged; another task starts from
the latest default branch and must not depend on that feature's future stages.

- Inactive code may ship when the deployed configuration keeps existing paths
  usable. Verify the inactive path, including startup, background work, shared
  resources, permissions and persistent writes affected by the change. Hiding
  a UI entry or declaring a flag off is not this evidence.
- Changes to shared authentication, APIs, schemas or configuration are active
  changes even when introduced for an unfinished feature. Verify affected
  existing consumers independently. Record supported mixed component versions,
  rollout order and recovery compatibility; prefer additive transitions before
  removing old readers or formats. A code revert cannot reverse data changes.
- Verify unrelated work against the actual candidate with unfinished features
  inactive, using affected existing user paths and dependency boundaries. Reuse
  existing checks; test meaningful interacting configurations, not every
  theoretical flag combination. Evidence is scoped to revision, configuration,
  environment and behavior, never proof of zero regressions everywhere.
- Separate deployment from activation. Activation has its own acceptance and
  authorization; where merge triggers deployment, the increment's compatibility
  evidence is needed before merge. Missing required evidence blocks that slice,
  not unrelated work whose independence is demonstrated. A deployment approval
  alone cannot remove earlier feature code from a source snapshot.
- Reuse an existing configuration boundary when sufficient. A temporary release
  switch names its owner, intended default, activation conditions and removal
  condition in the existing task. Revisit it at activation or cancellation;
  remove obsolete paths after the recovery window. A release switch never
  substitutes for authorization or a permanent product setting.

If a slice requires unfinished follow-up work to preserve existing behavior,
reslice it or add the smallest compatible transition before merging. A temporary
feature integration branch requires a separately reviewed project plan naming
its owner, lifetime, PR/check gates, main synchronization and final integration;
it does not authorize production artifacts outside the default-branch rule or
silently change `dev-worktree`'s baseline. No permanent `develop` is introduced.

These semantic decisions belong to task planning and review, backed by focused
executable evidence. Git hooks, PR checkboxes and a successful CI run do not
establish business compatibility on their own. This clarifies the existing
deployable-default requirement without adding a model-based merge gate.

### Deployment records

The default branch is the reviewed integration state; its current tip is not
proof of what any environment runs. Each project with deployments keeps its
deployment command and acceptance check in version control. Every deployment,
including an artifact rollback, appends a record in the project's private
operations record with these fields:

```text
environment: logical target name
source_commit: full SHA of the merged revision used to build the artifact
artifact: immutable digest or immutable version with retained content
deployed_at: UTC timestamp (RFC 3339)
acceptance: passed/failed/blocked, check identity, result reference and timestamp
previous_artifact: immutable identity and source SHA, or none for first deployment
operation: deploy/rollback, actor, authorization reference and outcome
```

Record failed attempts as failed; verification must check the running artifact
identity and observable behavior, not just a successful deploy command. Promote
the same accepted artifact between environments. If it is rebuilt, record the
new identity and repeat acceptance before production. Keep environment-specific
configuration separately identified without recording secret values. A branch
name or mutable `latest` tag is insufficient as artifact identity.

These are project deployment and evidence requirements, not a claim that the
Git hooks inspect running services. Existing deployments acquire the record
when next changed; do not invent historical evidence. Internal records remain
private under the publication boundary. Official mappings: Git identifies
source commits, [OCI digests](https://github.com/opencontainers/image-spec/blob/v1.1.1/descriptor.md#digests)
identify container content, and [RFC 3339](https://www.rfc-editor.org/rfc/rfc3339)
defines timestamps. Non-container artifacts use their platform's immutable
identity; this rule does not require adopting containers.

### Rollback and production hotfix

**Artifact rollback** restores service independently of the source-code change:

1. Identify the running and previous artifacts from deployment evidence. Verify
   compatibility with the current database schema, data format and configuration.
   If compatibility is unknown, stop that rollback and choose a verified forward
   repair or recovery plan; a Git revert does not undo stored data.
2. Use the project's authorized deployment command to restore the retained
   artifact built from a merged revision. Preserve the displaced artifact and
   recovery path. Do not hand-edit running code or rewrite tags.
3. Verify runtime identity and acceptance, then append the deployment record.
   An unsuccessful rollback is a failed attempt, not a restored service.

**Code revert** prevents the faulty change from returning on the next deployment:

1. Create a task worktree from the current `origin/<default>`. Identify the
   faulty commit/PR, its dependencies and the intended observable result.
2. Use `git revert --no-commit <commit>` and inspect the result. For a merge
   commit, explicitly choose and explain the mainline parent (`-m`); squash
   commits have one parent. Resolve conflicts and run the relevant regression
   checks. Commit as `revert(scope): ...`, recording the original SHA and reason.
3. Deliver that change through the normal PR, CI and review flow, verify the
   merged paths, and record whether a new deployment is still pending.

If production trails the current default branch, do not accidentally ship all
unreleased work with a hotfix. Prefer a compatible retained-artifact rollback
for immediate recovery and a forward fix on the default branch. When an older
release must receive new code, first obtain human approval for a project-scoped
maintenance plan and its policy exception:
the deployed SHA, protected maintenance branch, PR/check gates, artifact source,
and forward-port PR with regression evidence. That explicit plan is required
before departing from the default-branch artifact rule; it creates no automatic
server-wide `develop` or `release` branch. A hotfix is complete only when every
affected supported line has the fix or a recorded not-applicable disposition.
Emergency guard changes still require the [break-glass contract](#emergency-changes).

[Git revert](https://git-scm.com/docs/git-revert) preserves history by creating
inverse commits; reverting a merge also affects future merge behavior.
[Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)
defines the title and breaking-change markers used by the delivery checks.

## Bounded Doc-first

This delivery practice applies to server-managed repositories. Externally
governed repositories keep their owner's process; local repositories remain
exempt from delivery requirements. Host, secret and publication boundaries
continue to apply to every class. Product content, such as articles, is not an
engineering progress record and retains its own editorial lifecycle.

- Before material or risky work, locate the authoritative requirement,
  contract and operating guide. Record goals, constraints, the proposed delta
  and observable acceptance in the existing task or document. Reuse required
  Feature/QA artifacts; trivial reversible changes need no separate brief.
- Give each claim one authoritative home. Approved requirements describe
  intended behavior, code/schema describe implementation, ADRs explain choices,
  and deployment evidence describes a specific revision and environment. A
  conflict requires investigation; do not rewrite the contract merely to make
  the current implementation appear correct. Generated summaries are navigation,
  not new authority; derive enumerations from their machine-readable source.
- Before creating a progress, plan or evidence file, check whether the existing
  task or record can carry it. A new file needs a distinct audience, purpose or
  lifecycle; explain that distinction and its authoritative source in the task
  or PR. A second link or a repeated goal/status/next-step summary is not a
  reason. Ordinary progress stays in the project's existing tracker or task
  record; do not introduce a tracker solely to satisfy this rule.
- Preserve one record per evidence event when durable evidence is needed.
  Different deployments or verification events may need distinct records, each
  with revision, environment, scope, result and evidence references. Several
  tasks may link to the same event. Preserve past failures; corrections identify
  what was wrong instead of silently converting a failed event into success.
- Update affected current guidance in the same change. Replace obsolete
  statements and link superseding decisions; keep proposals and historical
  evidence distinguishable from current contracts. Select evidence by subject,
  component, environment and revision, not by the largest filename or newest
  timestamp alone. Merged, deployed, enabled and accepted are separate states.
- At handoff, the task owner records which sources were updated or why no
  update is needed, updates current pointers and closes or archives the plan.
  Long-term ownership follows the responsible project/module. Read relevant
  current sources first and expand history only for the question at hand;
  keep raw logs, sessions and operational records private.

Projects choose their directories, tools and useful level of detail. This rule
does not install Trellis/OpenSpec/llmdoc, require a status dashboard or fixed
line limits, or demand a sweep of old documents. Apply it to new work and repair
related guidance when touched. Existing acceptance, review and privacy gates
remain binding. Structure checks can catch broken links or generated drift;
source changes and old verification dates only signal a need to review.
Semantic conflict analysis stays bounded to the task and is not a mandatory
model verdict. Evaluate adoption on real tasks; reduced document size alone is
not evidence of better accuracy or lower delivery cost.

## Git And Worktree Delivery Invariants

The repository root used for handoff is a delivery surface, not an incidental
checkout. Every maintained repository must have one declared canonical path
and one declared default branch. Agents must report the canonical path, current
branch, `git status --short --branch`, `git worktree list`, and `git branch -vv`
before editing and before final handoff.

Use `dev-worktree start TYPE DESCRIPTION [PATH]` for a new isolated task
worktree. It creates the branch from the fetched `origin/<default>` with no
upstream to the default branch and records its base, owner, path, and lifecycle
state. Run `dev-worktree audit` before handoff and `dev-worktree retire PATH`
only after integration is verified. `retire` refuses dirty or unintegrated
work; it never deletes a remote branch. A user-owned or intentionally paused
dirty worktree may be registered with `dev-worktree preserve PATH REASON` and
reactivated with `dev-worktree activate PATH`.

- Create agent-owned worktrees from `origin/<default>` (not from a stale local
  task branch) and record the task branch, worktree path, base commit, PR
  number, and owner. Never silently repurpose a user's existing worktree.
- Before opening or merging a PR, fetch with pruning and verify that the task
  branch contains the current base (`git merge-base --is-ancestor
  origin/<default> HEAD`). If the base moved, update the task branch and rerun
  deterministic CI before merging. Do not use force-push or rewrite a
  published task branch merely to resolve drift.
- A branch whose upstream is marked `[gone]`, or a worktree whose branch is no
  longer present on the hosting service, is a stale-delivery state. It must be
  reported and must not be presented as the current integrated project.
- The pre-push guard rejects a task branch when its committed paths overlap
  uncommitted paths in another worktree of the same repository. Resolve,
  commit, or explicitly preserve the other worktree before delivery; a
  preserve marker documents ownership but does not bypass an actual overlap.
- The daily policy audit reports and fails on task branches that track the
  default branch, gone upstreams, integrated worktrees that were not retired,
  and unpreserved worktrees whose only changes are uncommitted while the
  default branch has advanced. It reports state only and never deletes files,
  branches, or worktrees automatically.
- After merge, verify `gh pr view` reports `MERGED`, capture the hosting merge
  commit, confirm every changed maintained path exists at `origin/<default>`
  with `git show`, and fast-forward the local default branch. For documentation
  changes, verify the final path and links from the canonical checkout.
- Delete only agent-owned task branches and worktrees after the checks above.
  Preserve user-owned worktrees, uncommitted changes, and compatibility paths.
  Remote branch deletion, local branch deletion, and worktree removal are
  separate operations and must each be reported.
- If `gh pr merge` selects a local merge path because the default branch is
  checked out in another worktree, do not move or reset that worktree. After
  the merge gates pass, use the hosting service's merge API or UI, then run the
  same post-merge verification.
- The final handoff must include `base_sha`, task branch, PR URL, merge commit,
  final `origin/<default>` SHA, deterministic check results, changed-path
  verification, and the exact worktrees/branches that were cleaned up.

## Acceptance And System-Test Evidence

- For a user-visible, API, schema, persistence, permission, or cross-system
  change, the task must define an acceptance contract before implementation.
  Store it with the change as `acceptance.feature` (or the repository's
  equivalent) using Gherkin `Feature`, `Rule`, `Scenario`, `Given`, `When`, and
  `Then`. Scenarios describe observable outcomes for a user or external system;
  internal database state is not sufficient as the only `Then` assertion.
  This maps Cucumber's Gherkin semantics to server acceptance work: `Given` is
  known state, `When` is an action or event, and `Then` asserts an observable
  result. System testing verifies the integrated system against these specified
  requirements; it does not replace component or integration tests.
- The same change must include a `qa-plan.md` (or repository equivalent) when
  system-level verification is meaningful. Each case names an ID, environment,
  preconditions, test data, ordered actions, expected observable results, and
  cleanup. The plan is executable by a person or an automated UI/API runner;
  "tested manually" is not evidence.
- The implementer owns the code, unit/component tests, and executable
  acceptance steps. A separate reviewer or QA runner may execute the same
  artifacts, but agents are replaceable roles: the artifacts, results, and
  gates are the governance contract.
- Record traceability from requirement to `Feature`/`Rule`, test case, result,
  and defect. A passing result must include the commit or build identity, test
  environment, timestamp, and retained logs or report artifact. A failed or
  blocked case must name the reason; it must not be reported as passed.
- Test scope is risk-based. CRAP/complexity and coverage analysis is required
  for changed high-risk or branch-heavy code when the repository has a
  compatible tool. Mutation testing is required for core business rules,
  authorization/security, money, persistence, or regression-prone code when a
  practical tool exists. Otherwise record why it was not run and use focused
  tests or human risk acceptance. Neither metric is a universal quality score.
- These artifacts do not weaken deterministic CI, Rulesets, human review, or
  security boundaries. AI-generated specifications and findings are candidates
  until a human confirms scope and acceptance; an agent may not silently relax
  a requirement to make a test pass.

## Pull Request Gate

- Required merge gates are deterministic repository checks: tests, build,
  formatting, static analysis, migrations, and other project-specific CI.
- The server uses a two-layer code-review architecture:
  1. **Devin Review**: the server's Devin Review connection automatically
     reviews a PR when it is opened, reopened, or marked ready for review.
  2. **CI/Ruleset**: deterministic CI and the hosting service's Ruleset are the
     only mandatory quality and merge gates. AI output never becomes an
     authoritative required check.
- The local development loop has no dedicated review tool. OpenCodeReview is
  retired: its CLI, its delegated skill, and its GitHub Action are gone, and a
  milestone is reviewed through Devin Review at the pull request plus its own
  tests and the review the responsible agent performs. Reintroducing a local
  reviewer is a separate decision with its own acceptance evidence, not a
  repair to make in passing.
- Each layer has one owner and a separate budget:
  - Devin Review is the server's automatic PR advisory reviewer. It reviews the
    initial ready PR, does not rerun after every push, and never replaces
    deterministic CI or human triage. When auto-fix is enabled it may push a fix
    commit to the task branch, so the responsible agent rebases on the remote
    task branch before continuing. After a material change made in response to
    verified findings, the responsible agent requests one re-review with
    `/devin review`; the human operator is not expected to trigger it manually.
    That request is also what closes the loop on the triage gate: Devin resolves
    the threads it considers addressed at re-review, so an agent that fixes
    findings without posting `/devin review` leaves its own merge blocked. The
    gaps Devin leaves are the responsible agent's to close, not the operator's:
    every residual finding — false positive, accepted risk, or not applicable —
    is answered in the thread with the disposition recorded, and the agent then
    resolves that thread itself. The loop ends when a re-review opens no new
    finding and no thread is left unanswered; the review budget below bounds how
    many re-reviews a milestone spends reaching that state, and a thread left
    open by that budget is answered and resolved with the budget as its recorded
    reason. `dev-pr-review` is that loop in one tool: it
    refuses to resolve a thread that carries no reply from the account running
    it, so the gate is satisfied by a recorded answer rather than by a second
    person. Human triage does not disappear; it becomes an after-the-fact audit
    of the recorded dispositions instead of a per-thread approving click.
    CodeRabbit is the rollback path for this layer. It is stood down through the
    GitHub App installation rather than by deleting its configuration, so
    restoring it is a deliberate, recorded act.
  - ClawSweeper is a separate GitHub PR/issue queue and evidence reviewer. The
    OpenClaw-hosted instance is not a public service for third-party
    repositories; using it for this server requires a separately deployed and
    permission-scoped instance. Installing an App alone does not provide that
    backend. Its first deployment must use an explicit repository allowlist and
    approved model/retention boundary; workers may read only the selected
    repository and PR context, never TEAM-MEMORY, host configuration, logs, or
    credentials. A public-repository report is a redacted candidate that needs
    human approval before publication.
- Review Sentinel is retired and must not be restored from its removed tree: the
  governance repository no longer ships a self-hosted review backend. ADR 0008
  records what was measured before removing it. Reintroducing a self-hosted
  review layer is a separate decision that has to bring its own acceptance
  evidence; it starts from this policy, not from the deleted implementation.
- OpenCodeReview is retired and must not be reinstalled, invoked, or triggered:
  no CLI, no delegated skill, and no GitHub Action. Its GitHub Action stays out
  of the server architecture, and the `review-ready` label must not trigger it.
  A repository that still carries a legacy action file is migration debt to be
  removed through a focused pull request.
- AI findings are review candidates, not authoritative verdicts. A human must
  confirm severity and applicability. One automatic Devin Review and at most one
  re-review are the default budgets for a logical milestone; the re-review is
  allowed after a material change or explicit human request. This budget, not the thread loop, is what bounds the loop: the agent
  closes the threads it has answered, and when the budget is spent with a thread
  still open, that thread is answered and resolved with the budget as its
  recorded reason rather than left for the operator. Stop when review cost,
  latency, or noise exceeds likely value.
- **Triage is gated; the reviewer's check is not.** A finding that is never
  triaged is a finding the server paid for and did not read, and "a human must
  confirm severity" is a rule nothing enforced. The Ruleset therefore requires
  conversation resolution, which makes an unresolved thread a merge blocker.
  This is not the same thing as promoting AI output into a required check:
  `Devin Review`'s own status check stays non-required, so a Cognition outage
  costs no merge availability because an absent reviewer opens no thread; and
  any user with write access can resolve a thread, so the AI cannot hold a
  branch hostage. The distinction is between a *gate on a state* (every thread
  answered) and a *gate on a service* (an AI vendor's check must turn green).
  Resolution is not itself automatic: Devin re-evaluates and resolves the
  threads it considers addressed only when a re-review is requested, so the
  responsible agent posts `/devin review` after addressing findings. A finding
  whose remedy is "not applicable" is answered in its thread with the
  disposition recorded and the thread resolved by the same responsible agent,
  which is what `dev-pr-review` enforces: it will not resolve a thread that
  carries no reply from the account running it. The gate is therefore satisfied
  by a recorded answer, wherever that record came from — the responsible agent
  owns the loop end to end, and the operator audits the recorded dispositions
  rather than approving each thread. That is triage, not a bypass.
- Public repositories use an active Ruleset with no bypass actors, require a
  pull request, require the branch to be current, require conversation
  resolution, and require the selected deterministic CI checks.
- Private repositories on GitHub Free cannot enable Rulesets or legacy branch
  protection. The same workflow is still mandatory, and the local guard still
  prohibits direct default-branch pushes, but the hosting account must be
  upgraded before remote enforcement is equivalent.

## Agent Behavior

For a task that will edit maintained files, agents must first inspect the
worktree, current branch, default branch, remotes, and existing user changes. If
the current branch is the default branch, create a task branch before editing.
Work with existing changes and never discard them without explicit approval.

Creating a local task branch is a normal preparation step. Committing, pushing,
opening a PR, merging, releasing, or deploying remains subject to the user's
requested scope. If the task does not authorize those remote or delivery
actions, leave verified changes on the task branch and report the remaining
delivery step. Never substitute a direct default-branch push.

Before changing host-level state, inventory affected accounts, services, paths,
and live references and preserve a rollback path. After a migration, verify
ownership, account/group state, service cgroups, health endpoints, and
compatibility references. Never delete archives or compatibility paths merely
to make the filesystem appear cleaner.

## Development Review Sequence

For normal work led by Codex or Claude Code:

1. Start on a task branch and inspect the current worktree before editing.
2. For changes covered by the acceptance contract, produce or update the
   Gherkin feature and QA plan before implementation. For low-risk internal
   changes, record the reason these artifacts are not applicable.
3. Implement the smallest coherent change, add unit/component tests, make the
   acceptance scenarios executable where applicable, and run deterministic
   local checks.
4. Run risk-triggered complexity/coverage or mutation checks and retain their
   reports, or record the explicit non-applicability reason.
5. There is no local review pass at this milestone: OpenCodeReview is retired,
   so no `ocr review` runs and no delegated skill is invoked. The milestone's
   review is the responsible agent's own reading of the diff plus the tools in
   steps 3 and 4; the automatic review arrives with the pull request.
6. Triage Devin Review's findings once. Fix confirmed defects, record accepted
   risks and false positives, and do not turn every model suggestion into added
   complexity.
7. Commit, push, and open the PR. Devin Review automatically reviews the PR when
   it is opened, reopened, or ready for review; it does not rerun after every
   push.
8. The responsible agent waits for the Devin Review result, triages findings
   once, fixes verified defects, and records false positives or accepted risks.
   Auto-fix may have pushed a commit to the task branch, so commit your own work
   first, then fetch and rebase on the remote task branch; never
   force-push it, and never discard uncommitted work to make a rebase run. The
   agent then answers every remaining thread with its disposition and resolves
   it; the agent requests one re-review with `/devin review` and repeats that
   pass while the re-review keeps opening findings, up to the milestone's review
   budget — the human operator does not manually drive the review loop or close
   its threads. Run `dev-pr-review status` to see what is open and
   `dev-pr-review close-loop` to finish the pass.
9. Execute the QA plan when required and attach its deterministic result
   artifact. A missing, failed, or blocked required case stops the handoff.
10. Wait for deterministic CI and merge only through the hosting service after
   all mandatory checks pass. AI review remains advisory and feedback never
   replaces tests, human judgment, or the PR gate.

## Internal Knowledge And Public Projection Boundary

- TEAM-MEMORY, agent memory, engineering notes, logs, commit streams,
  repository metadata, filesystem paths, service topology, account details,
  credentials, and other internal operating records are private by default.
- Never directly or bulk-sync raw internal records to a public service. Public
  material must be a separate artifact created through explicit selection,
  redaction, editing, and human approval before publication.
- A public projection is not an authoritative engineering record. It must not
  overwrite, approve, or otherwise mutate its internal source of truth.
- Public feedback may create an inbox candidate for later review, but it must
  never automatically modify or approve formal TEAM-MEMORY entries.
- When the sensitivity or publication authority of information is unclear,
  keep it private and request explicit direction.

## Engineering Article Publication

Engineering work may produce a public article candidate at a meaningful
milestone, but publication is never an automatic completion requirement. An
agent may recommend an article; writing to the public blog, pushing a content
branch, merging, or deploying requires explicit human authorization in the
current task.

When that authorization is present, Codex, Claude Code, and other agents use
the same Engineering Article Release workflow:

1. Build a publication brief from verified outcomes only: intended audience,
   public angle, title/slug, proven claims, acceptance boundaries, reusable
   lessons, and an explicit exclusion list.
2. Create a separately written and narrated public artifact. Never copy raw
   chats, hidden reasoning, TEAM-MEMORY bodies or evidence, logs, commit
   streams, repository metadata, filesystem paths, service topology, account
   data, private endpoints, credentials, tenant data, or identifiers into the
   article.
3. Preserve uncertainty and scope. State what was actually verified, the
   platform and scenario when relevant, and what remains unproven. Do not turn
   one canary or partial workflow into a universal product claim.
4. Leave the source project's worktree and internal records unchanged unless
   the task separately authorizes a source documentation update. Prepare the
   article in a clean, current, isolated task branch or worktree of the
   canonical blog repository.
5. Run the blog's article validator, Hugo build, generated-site audit, and
   content checks. Perform desktop/mobile browser verification when the article
   adds media, complex tables, diagrams, embeds, or layout-sensitive content.
   Automated redaction checks are guardrails, not proof of privacy; the agent
   and human approver still inspect the final public diff for context-specific
   sensitive information.
6. Deliver through one focused blog pull request and required deterministic CI.
   AI review remains advisory and must not be triggered merely because an
   article was generated.
7. Merge through the hosting service, then deploy only from the clean canonical
   blog `main` checkout through the canonical deployment command. Root is used
   only for the deployment boundary. Never rsync or write the production tree
   directly from an agent worktree.
8. Verify the public URL, metadata, assets, and production health. Report one
   of `draft_ready`, `pr_open`, `merged_waiting_deploy`, `live`, or `blocked`;
   never describe a merged-but-not-deployed article as live.

If the canonical blog checkout contains unrelated work, sudo is unavailable,
or production gates are not satisfied, stop at `merged_waiting_deploy` or
`blocked`. Do not stash, commit, rebase, discard, or otherwise move another
task's work merely to publish an article without explicit authorization.

Publication does not mutate or approve the source evidence. A live article is
a curated public projection, while project documentation and formal
TEAM-MEMORY remain the internal sources of truth.

## Services And Docker

- Persistent development applications run as enabled `claude` user units in
  `/home/claude/.config/systemd/user`, managed with `systemctl --user`. Do not
  use root `tmux`, `nohup`, or a login shell as a service supervisor.
- Temporary host services should request an automatically assigned port when
  the runtime supports it. A service that needs a stable host endpoint must
  receive an allocation from `DEVELOPMENT-PORT-REGISTRY.md` before startup;
  framework defaults such as `3000`, `5000`, `8000`, and `8080` are not a
  server-wide allocation mechanism.
- Development listeners bind to `127.0.0.1` or `::1` by default. Binding to a
  non-loopback address, publishing a container port on all interfaces, opening
  a firewall path, or adding a public proxy requires an explicit exposure and
  security decision independent of the port number.
- Containers and infrastructure services retain their standard internal ports.
  Prefer service-name networking without host publication; when host access is
  required, map the internal port to a loopback-bound dynamically assigned or
  registered host port. Do not modify an upstream image or protocol merely to
  satisfy the host allocation convention.
- Fixed development host ports must avoid the kernel ephemeral range, IANA
  conflicts, existing listeners, and prior registry allocations. The registry
  is the source of truth for the local static pool and ownership; port numbers
  outside it are exceptions, not precedent.
- System daemons remain root-managed. Do not alter `/etc`, SSH, Nginx, Docker
  daemon configuration, accounts, groups, or system services without explicit
  authorization for that host change.
- Project-scoped Compose work may run as `claude`; Docker daemon administration
  remains a root responsibility. Do not use `/root` paths or perform broad
  image, container, or volume cleanup without explicit approval.

## Emergency Changes

Urgent production work still uses `hotfix/* -> PR -> deterministic CI ->
merge`. Urgency shortens scope and response time; it does not remove review.

Only a real incident in which GitHub or the required review service is
unavailable and waiting would materially worsen impact may use a break-glass
path. It requires explicit human approval in the current task, a recorded
incident reason, the smallest possible change, relevant verification, and
immediate restoration of every disabled guard. A retrospective PR and review
must follow. Agents cannot self-authorize break-glass actions.
