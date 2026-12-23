Feature: Layered consensus and AFK governance

  Rule: Documentation is scoped to the task and its authoritative sources

    Scenario: A progress summary only links an existing event
      Given the task already holds its progress and links a verification record
      When an agent considers another Markdown progress file
      Then the agent reuses those sources unless the audience, purpose or lifecycle is distinct
      And a repeated status or another link is not a sufficient reason

    Scenario: A small project uses the existing README and QA plan
      Given a server-managed project has no specification framework
      When a material change needs documentation
      Then the existing task, behavior contract and QA plan carry the delta
      And no new framework, fixed directory layout or line-count gate is required

    Scenario: Document guidance is available after a full installation
      When the canonical installer publishes the release unit
      Then the bounded agent excerpt points to Bounded Doc-first
      And the full policy contains its scope and evidence rules

    Scenario: An external repository keeps its owner's process
      Given an externally governed repository or a local repository
      When the host evaluates documentation delivery requirements
      Then repository-class exemptions remain intact
      And host and private-record boundaries still apply

  Rule: The message that reaches the default branch describes the delivered change

    Scenario: A squash title is checked without local hook exemptions
      Given a proposed squash message and a repository with a legacy commit override
      When the portable commit-message check runs
      Then a Conventional Commit title passes, including a scoped breaking marker
      And a blank, comment-only, multiline title or malformed prefix fails
      And the local override cannot exempt the proposed squash title

    Scenario: A changed PR title is checked again
      Given a pull request whose code checks passed
      When its title is edited to an invalid Conventional Commit title
      Then the required governance workflow reruns and rejects the title

  Rule: Deployment identity and rollback are explicit

    Scenario: An operator follows the installed delivery guide
      Given the canonical installer has published the complete release unit
      When an operator prepares a deployment or rollback
      Then the installed policy supplies a deployment record with immutable artifact identity
      And code revert uses a task branch and PR independently of artifact rollback
      And a production version behind the default branch requires an explicit maintenance plan

  Rule: The server baseline remains authoritative across AFK execution planes

    Scenario: An AFK adapter cannot weaken a server invariant
      Given a repository uses an AFK execution adapter
      When the adapter declares its workflow and repository-specific rules
      Then the server-development-consensus baseline remains the higher-priority rule
      And a stricter repository rule is allowed
      And a weaker AFK rule is rejected before delivery

    Scenario: An incompatible AFK template is blocked
      Given a repository records an AFK template and consensus compatibility window
      When the current consensus version is outside that window or the declaration is missing
      Then the implementation or delivery check fails with the versions and range
      And no task branch is pushed for delivery

    Scenario: A container cannot deliver directly to the default branch
      Given an AFK agent runs inside a Docker container
      When it attempts to push the protected default branch
      Then the portable policy check rejects the operation
      And the host runner rejects the delivery
      And the GitHub Ruleset rejects any remaining attempt

    Scenario: Container credentials are narrower than host delivery credentials
      Given a host runner has a delivery token and a separate read-only agent token
      When an AFK profile creates a Docker sandbox
      Then only the explicit read-only token is mapped to container GH_TOKEN
      And AGENT_PAT and host delivery credentials remain outside the container

    Scenario: Codex uses the managed long-context defaults
      Given the installed Codex model catalog targets the 872000-token GPT-6.3 Astra context ceiling
      When the server consensus installer updates the user's Codex configuration
      Then the global context window is 872000 tokens
      And any legacy 850000-token or post-effective-window automatic-compaction override is removed so native compaction operates
      And a clean atomic configuration swap leaves no recovery copy behind
      And unrelated Codex settings remain unchanged

  Rule: Exceptions are bounded and auditable

    Scenario: A legitimate AFK implementation difference is recorded
      Given Docker isolation is different from an upstream runner implementation
      When an owner submits a structured exception
      Then the exception names the invariant, reason, scope, compensating control, owner, approval, and expiry
      And it cannot waive account boundaries, secret isolation, or merge gates

  Rule: Repository class decides which rules a repository is subject to

    Scenario: An externally governed repository keeps its own delivery process
      Given a repository is classified as externally governed
      When a developer commits a non-conventional message and pushes the default branch to that repository's own remote
      Then the server commit convention and default-branch guard do not reject the operation
      And the repository's own hooks receive the original hook input

    Scenario: Host boundaries still apply to an externally governed repository
      Given a repository is classified as externally governed
      When a task worktree for it is created outside the workspace worktree location
      Then the worktree location rule still reports the violation
      And the account boundary, secret isolation, port registry, and host rules remain in force

    Scenario: An unrecorded repository class stays server-managed
      Given a repository records no repository class
      When a developer attempts an operation that violates the server contract
      Then the operation is rejected by the server-managed rules
      And the repository is never exempted by default

    Scenario: An unreadable or invalid repository class fails closed
      Given a repository records an unreadable or invalid repository class
      When a commit, merge, or push is attempted
      Then the operation stops with a repository class error
      And the repository is never silently exempted

    Scenario: Codex developer instructions route by repository class first
      When the canonical installer publishes the Codex developer instructions
      Then the opening section routes workflow decisions by `serverPolicy.repositoryClass`
      And `managed` repositories use the server Git, worktree, pull-request, CI, and Devin Review workflow
      And `external` repositories follow their owning organization's workflow without overwriting existing metadata
      And `local` repositories keep local-only constraints with no remotes or pull requests
      And account, host fleet, secret, workspace layout, and port registry boundaries apply unconditionally across all classes

  Rule: A service host carries services, and the development host carries none

    Scenario: The service host model is present in every installed policy copy
      Given the consensus source declares a `service host` role and the migration contract
      When the canonical installer deploys the release unit
      Then every installed policy copy contains that role and that contract
      And no installed copy differs from the canonical source
      And the policy audit reports no drift

    Scenario: A service identity is scoped to one project
      Given a service host runs one project's processes
      When its service identity is inspected
      Then it is a system account with no login shell, no password, no sudo, and no shared group
      And its environment file is readable by that identity and by no other service identity
      And no project's credential is reachable by a process belonging to a different project

    Scenario: A move is not complete when the new deployment starts serving
      Given a service is being moved to a service host
      When the new deployment passes its acceptance check and takes traffic
      Then switching traffic and retiring the previous instance are separate steps
      And the previous deployment stays available until the switch is verified
      And the exposure was closed from observed traffic rather than from which ports were listening

  Rule: Reaching another host is a fixed, gated operation

    Scenario: A host whose recorded key does not match is unreachable
      Given a project declares a target that resolves to a recorded host
      And the recorded host public key is not the one the host presents
      When any operation is attempted against that target
      Then the operation is refused before it reaches the host
      And the refusal names the identity failure rather than a command error

    Scenario: A service host refuses an unidentifiable write
      Given a target is recorded with a service-class role
      When a file is written without an artifact identity
      Then the write is refused
      And the refusal states what would make it acceptable
      And nothing is transferred

    Scenario: An unrecorded host is not guessed at
      Given a target names a host absent from the private record
      When any operation is attempted against it
      Then the operation is refused
      And the host is not contacted

    Scenario: A declaration cannot carry an address into a public repository
      Given a project declares the hosts it reaches
      When the declaration is reviewed
      Then it names targets by logical name only
      And addresses, fingerprints, and credentials live outside version control

  Rule: Exactly one automated reviewer holds the first-pass pull-request slot

    Scenario: An enrolled repository receives one automated review
      Given a repository is enrolled for Devin Review and has observed pull-request traffic
      When a pull request is opened or a draft is marked ready for review
      Then Devin Review posts exactly one review on that head
      And no other automated reviewer comments on the pull request

    Scenario: A retired reviewer is stood down rather than deleted
      Given the automatic review layer has been reassigned
      When an enrolled repository receives a pull request
      Then no PR-Agent comment appears, while its unit, virtualenv and credential directory stay on disk
      And CodeRabbit is stood down through its GitHub App installation with its configuration preserved

    Scenario: Automated review is never a merge gate
      Given a pull request carries Devin Review findings
      When the required merge gates are evaluated
      Then the findings remain candidates that need human confirmation
      And the reviewer's own status check is never required
      And the deterministic CI checks and the Ruleset decide the merge

    Scenario: The local review layer is retired rather than retained
      Given the development loop's dedicated local reviewer has been retired
      When an agent works a milestone on a task branch
      Then no `ocr review` runs and no delegated review skill is invoked
      And no governance document still presents a local review pass as part of the loop
      And the milestone's review is Devin Review at the pull request, the tests, and the agent's own reading of the diff
      And reinstalling a local reviewer is a separate decision that must bring its own acceptance evidence

    Scenario: An untriaged finding cannot be merged past
      Given a pull request carries an unresolved Devin Review thread
      When the merge is attempted
      Then the merge is blocked until the thread is resolved
      And resolving the thread is what unblocks it
      And any user with write access can resolve a thread, so the reviewer cannot hold the branch hostage

    Scenario: The responsible agent closes the triage loop without a human per thread
      Given the responsible agent has addressed the findings on the head
      When the agent posts `/devin review`
      Then Devin re-evaluates the head and resolves the threads it considers addressed
      And the agent answers every remaining thread with its disposition and resolves them itself
      And the agent is refused if it tries to resolve a thread that carries no reply from its own account
      And the merge is unblocked only once no unresolved thread remains

    Scenario: An auto-fix commit does not strand the task branch
      Given auto-fix is enabled and Devin Review has pushed a fix commit to the task branch
      When the responsible agent continues work on that branch
      Then the agent fetches and rebases on the remote task branch before pushing
      And the branch is never force-pushed

  Rule: A delivery surface is retired only after its integration is verified

    Scenario: A merged task branch is retired from the local workspace
      Given the daily policy audit reports a local task branch as stale
      When the branch head carries a merged pull request and its tree matches the hosting merge commit
      Then the branch is retired
      And a branch without a verified merge is reported rather than deleted
      And remote branch deletion and local branch deletion are separate, reported operations

  Rule: A deployment artifact is not a delivery surface

    Scenario: A runner working directory is not a managed repository
      Given a self-hosted runner checks code out under the `_runners/` functional directory
      When the policy audit scans the projects root
      Then the checkout is reported as a runner working directory
      And it is not held to the managed-repository delivery metadata rules
      And a checkout a job reclaims mid-audit is skipped rather than reported as an inspection failure
      And a repository outside `_runners/` is still held to those rules, including one in a `_work` directory

  Rule: An always-on instruction file stays bounded, and the full policy still binds

    Scenario: The always-on policy mirror carries the bounded excerpt and managed drop-ins
      Given the canonical policy text is larger than one instruction file may carry
      And optional regular readable non-symlink fragments exist under `always-on.d/*.md`
      When the installer publishes an always-on agent file
      Then `~/.codex/AGENTS.md`, `~/.codex/AGENTS.override.md`, and `~/.claude/CLAUDE.md` receive the identical combined excerpt in lexicographical drop-in order
      And both Codex and Claude Code receive the shared agent working practices without a per-project copy
      And the combined file stays strictly under 32768 bytes for Codex and 40000 characters for Claude
      And the policy audit compares all three mirrors against the same derivation with zero drift
      And the full canonical text remains installed beside it

    Scenario: The workspace top level points at the policy instead of duplicating it
      Given a session is started below `/home/claude/Projects`
      When its instruction files are loaded
      Then the workspace-level `CLAUDE.md` and `AGENTS.md` carry a pointer, not a policy copy
      And a drifted or oversized mirror is reported by the policy audit rather than merged silently

  Rule: The pre-scan never resolves a path that is not a managed checkout

    Scenario: The repository-local scratch area is not scanned
      Given a repository keeps a code clone or a dead worktree pointer under its `.scratch/` area
      When the policy audit and the installer inventory the projects root
      Then the scratch area is pruned before any Git command runs
      And a checkout or an unresolvable `.git` elsewhere is still reported
      And an unreadable path stops the scan only when it is a managed checkout

  Rule: A maintenance tool is only useful once something runs it

    Scenario: The sandbox reaper is scheduled where there are sandboxes
      Given the host keeps self-hosted runners under the `_runners/` functional directory
      When the canonical installer deploys the release unit
      Then the sandbox reaper's service and timer are installed with the same content as the source
      And the timer is enabled and active with a next elapse
      And the service runs the reaper with `--apply` under the same hardening as the policy audit
      And the installer is the only writer, so a host that only ever gets the installer still gets them

    Scenario: A rollback leaves no timer behind
      Given the installer fails after it has written the reaper's units
      When the rollback runs
      Then the units are restored to what the host had, or removed if it had none
      And the timer's enabled, masked and active states are restored to what they were
      And no timer is left enabled that the host did not already have

    Scenario: A host with no runners is not given a docker-touching timer
      Given a host carries no `_runners/` directory
      When the canonical installer runs
      Then the reaper's units are installed but its timer is not enabled
      And the policy audit timer is enabled as before

    Scenario: The reaper is never run by an agent's shell
      Given an agent runs the reaper from its own tool shell
      When the reaper reads the process table for a runner worker
      Then that shell's own command line is present in the process table
      And the read is treated as an active job, so the reaper refuses
      And the refusal is the correct fail-closed answer, not a defect to work around
