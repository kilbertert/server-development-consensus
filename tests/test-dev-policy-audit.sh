#!/usr/bin/env bash
set -Eeuo pipefail

# Keep failures actionable in CI.  This script intentionally exercises many
# rejected states under `if`/`set +e`, so the ERR trap only reports an
# unexpected command that actually aborts the test process.
trap 'status=$?; printf "FAIL test-dev-policy-audit.sh:%s command=%q status=%s\\n" "$LINENO" "$BASH_COMMAND" "$status" >&2; exit "$status"' ERR

base_dir=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
audit=$base_dir/bin/dev-policy-audit
tmp=$(mktemp -d)
trap 'chmod -R u+w "$tmp" 2>/dev/null || true; rm -rf "$tmp"' EXIT
export HOME=$tmp/home
export SERVER_POLICY_HOME=$HOME
export XDG_CONFIG_HOME=$HOME/.config
export GIT_CONFIG_NOSYSTEM=1
unset GIT_DIR GIT_WORK_TREE GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM GIT_CONFIG_COUNT \
  GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES
projects=$HOME/Projects
hooks=$HOME/.config/git/hooks
policy_dir=$HOME/.config/server-development-consensus
mkdir -p "$HOME/.local/lib/server-development-consensus" "$HOME/.local/bin" \
  "$HOME/.codex" "$projects" "$hooks" "$policy_dir"
cp "$base_dir/lib/dev-git-common.sh" "$HOME/.local/lib/server-development-consensus/dev-git-common.sh"
cp "$base_dir/bin/dev-worktree" "$HOME/.local/bin/dev-worktree"
chmod +x "$HOME/.local/bin/dev-worktree"
cp "$base_dir/bin/update-codex-config" "$HOME/.local/bin/update-codex-config"
chmod +x "$HOME/.local/bin/update-codex-config"
cp "$base_dir/bin/dev-service-inventory" "$HOME/.local/bin/dev-service-inventory"
chmod +x "$HOME/.local/bin/dev-service-inventory"
# 口令认证检查同理：测试环境必须能注入"全绿"的替身，否则这条检查会
# 去连真实主机（慢且结果依赖谁在线），测试就不再是确定性的。
cp "$base_dir/bin/dev-host-auth-audit" "$HOME/.local/bin/dev-host-auth-audit"
chmod +x "$HOME/.local/bin/dev-host-auth-audit"
export DEV_HOST_REGISTRY="$tmp/auth-audit-registry.toml"
export DEV_HOST_AUTH_PROJECT_DECL="$tmp/auth-audit-project.toml"
export DEV_HOST_AUTH_SSH_TOOL="$tmp/auth-audit-fake-dev-host"
: >"$DEV_HOST_REGISTRY"
: >"$DEV_HOST_AUTH_PROJECT_DECL"
printf '#!/bin/sh\nexit 255\n' >"$DEV_HOST_AUTH_SSH_TOOL"
chmod +x "$DEV_HOST_AUTH_SSH_TOOL"

# 服务落点检查读真实 socket；测试里注入空夹具，让结果与宿主机状态无关。
: >"$tmp/empty-listen"
export DEV_SERVICE_INVENTORY_SS_LISTEN="cat $tmp/empty-listen"
export DEV_SERVICE_INVENTORY_SS_LISTENP="cat $tmp/empty-listen"
cp "$base_dir/SERVER-DEVELOPMENT-CONSENSUS.md" "$policy_dir/SERVER-DEVELOPMENT-CONSENSUS.md"
cp "$base_dir/CODEX-DEVELOPER-INSTRUCTIONS.md" "$policy_dir/CODEX-DEVELOPER-INSTRUCTIONS.md"
cp "$base_dir/DEVELOPMENT-PORT-REGISTRY.md" "$policy_dir/DEVELOPMENT-PORT-REGISTRY.md"
cat >"$projects/AGENTS.md" <<'POINTER'
# Projects Workspace

This file is a workspace-wide pointer, not a copy of the policy.

Policy text lives in the workspace consensus copy.
POINTER
cp "$projects/AGENTS.md" "$projects/CLAUDE.md"
cp "$base_dir/SERVER-DEVELOPMENT-CONSENSUS.md" "$projects/SERVER-DEVELOPMENT-CONSENSUS.md"
cp "$base_dir/DEVELOPMENT-PORT-REGISTRY.md" "$projects/DEVELOPMENT-PORT-REGISTRY.md"
mkdir -p "$HOME/.claude"
for always_on_mirror in \
  "$HOME/.claude/CLAUDE.md" \
  "$HOME/.codex/AGENTS.md" \
  "$HOME/.codex/AGENTS.override.md"; do
  "$audit" --excerpt "$policy_dir/SERVER-DEVELOPMENT-CONSENSUS.md" >"$always_on_mirror"
done
python3 "$HOME/.local/bin/update-codex-config" "$HOME/.codex/config.toml" \
  "$policy_dir/CODEX-DEVELOPER-INSTRUCTIONS.md"
cp "$base_dir/git-hooks/hook-forwarder" "$hooks/hook-forwarder"
cp "$base_dir/git-hooks/pre-commit" "$hooks/pre-commit"
cp "$base_dir/git-hooks/pre-merge-commit" "$hooks/pre-merge-commit"
cp "$base_dir/git-hooks/pre-push" "$hooks/pre-push"
cp "$base_dir/git-hooks/commit-msg" "$hooks/commit-msg"
chmod +x "$hooks/hook-forwarder" "$hooks/pre-commit" "$hooks/pre-merge-commit" "$hooks/pre-push" "$hooks/commit-msg"

# shellcheck disable=SC1090
source "$base_dir/lib/dev-git-common.sh"
if (cd "$tmp" && chained_hook_for reference-transaction >/dev/null 2>&1); then
  no_repo_chain_status=0
else
  no_repo_chain_status=$?
fi
[ "$no_repo_chain_status" -eq 1 ] || {
  printf 'FAIL no-repository hook lookup returned %s instead of no chain\n' \
    "$no_repo_chain_status" >&2
  exit 1
}
while IFS= read -r hook; do
  case $hook in
    pre-commit|pre-merge-commit|pre-push|commit-msg) ;;
    *) ln -s hook-forwarder "$hooks/$hook" ;;
  esac
done < <(git_hook_names)
(
  cd "$hooks"
  sha256sum hook-forwarder pre-commit pre-merge-commit pre-push commit-msg
) >"$policy_dir/managed-hooks.sha256"
git config --global core.hooksPath "$hooks"
git config --global init.defaultBranch main

git init --initial-branch=main "$projects/repo" >/dev/null
git -C "$projects/repo" config user.name test
git -C "$projects/repo" config user.email test@example.com
git -C "$projects/repo" -c core.hooksPath=/dev/null commit --allow-empty -m initial >/dev/null
mkdir -p "$projects/artifacts/.agent-private/codex-home/.tmp/plugins-clone/.git"
mkdir -p "$projects/repo/.project-hooks"
printf '#!/bin/sh\nprintf executed >"%s"\n' "$tmp/commit-msg-ran" \
  >"$projects/repo/.project-hooks/commit-msg"
chmod +x "$projects/repo/.project-hooks/commit-msg"
git -C "$projects/repo" config core.hooksPath "$projects/repo/.project-hooks"

if repair_output=$("$audit" --repair "$projects"); then
  :
else
  audit_status=$?
  printf 'FAIL initial policy audit returned %s:\n%s\n' \
    "$audit_status" "$repair_output" >&2
  exit "$audit_status"
fi
[ "$(git -C "$projects/repo" config --local --get core.hooksPath)" = "$hooks" ]
[ "$(git -C "$projects/repo" config --local --get serverPolicy.chainedHooksPath)" = "$projects/repo/.project-hooks" ]

git init --initial-branch=main "$projects/hardlink-chain" >/dev/null
git -C "$projects/hardlink-chain" config user.name test
git -C "$projects/hardlink-chain" config user.email test@example.com
git -C "$projects/hardlink-chain" -c core.hooksPath=/dev/null \
  commit --allow-empty -m initial >/dev/null
mkdir "$projects/hardlink-chain/.hardlink-hooks"
ln "$hooks/pre-commit" "$projects/hardlink-chain/.hardlink-hooks/pre-commit"
git -C "$projects/hardlink-chain" config core.hooksPath .hardlink-hooks
if "$audit" --repair "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL audit migrated a hard-linked managed hook as a chain' >&2
  exit 1
fi
[ "$(git -C "$projects/hardlink-chain" config --local --get core.hooksPath)" = \
  .hardlink-hooks ]
rm -rf "$projects/hardlink-chain"

printf '%s\n' sentinel >"$tmp/redirected-global-config"
if GIT_CONFIG_GLOBAL=$tmp/redirected-global-config \
  "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL audit accepted redirected global Git configuration' >&2
  exit 1
fi
[ "$(cat "$tmp/redirected-global-config")" = sentinel ]
if HOME=$tmp/other-home "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL audit accepted a HOME outside the policy account' >&2
  exit 1
fi
printf '%s\n' "$repair_output" | grep -q 'failures=0'
# Commit from a linked worktree: the pre-commit guard refuses commits in the
# canonical checkout (2026-10-23), and this case is about the chained hook.
git -C "$projects/repo" worktree add -q "$tmp/audit-wt" -b feat/audit >/dev/null
git -C "$tmp/audit-wt" commit --allow-empty -m 'chore: test chained hook' >/dev/null
git -C "$projects/repo" worktree remove --force "$tmp/audit-wt" >/dev/null
[ "$(cat "$tmp/commit-msg-ran")" = executed ]

second_repair_output=$("$audit" --repair "$projects")
printf '%s\n' "$second_repair_output" | grep -q 'audit complete: failures=0 repaired=0'
[ "$(git -C "$projects/repo" config --local --get core.hooksPath)" = "$hooks" ]
[ "$(git -C "$projects/repo" config --local --get serverPolicy.chainedHooksPath)" = "$projects/repo/.project-hooks" ]

mkdir "$tmp/orphan-global-hooks"
printf '#!/bin/sh\nexit 0\n' >"$tmp/orphan-global-hooks/pre-commit"
chmod +x "$tmp/orphan-global-hooks/pre-commit"
git config --global --unset-all core.hooksPath
git config --global serverPolicy.globalChainedHooksPath "$tmp/orphan-global-hooks"
stale_chain_repair_output=$("$audit" --repair "$projects")
printf '%s\n' "$stale_chain_repair_output" | grep -q 'audit complete: failures=0'
[ "$(git config --global --path --get core.hooksPath)" = "$hooks" ]
if git config --global --get serverPolicy.globalChainedHooksPath >/dev/null 2>&1; then
  printf '%s\n' 'FAIL stale global hook chain survived repair without a source hooksPath' >&2
  exit 1
fi

cp "$hooks/pre-commit" "$tmp/pre-commit.before-tamper"
printf '#!/bin/sh\nexit 0\n' >"$hooks/pre-commit"
chmod +x "$hooks/pre-commit"
if "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL tampered managed pre-commit hook passed audit' >&2
  exit 1
fi
cp "$tmp/pre-commit.before-tamper" "$hooks/pre-commit"
chmod +x "$hooks/pre-commit"

git -C "$projects/repo" worktree add -b feat/linked "$projects/linked" main >/dev/null
audit_output=$("$audit" "$projects")
printf '%s\n' "$audit_output" | grep -q "repo $projects/repo "
printf '%s\n' "$audit_output" | grep -q "repo $projects/linked "
printf '%s\n' pending >"$projects/linked/pending.txt"
# The canonical checkout holds `main`, and git allows a branch in one worktree
# only. This case needs a second worktree on `main`, so the canonical one steps
# off it for the duration.
git -C "$projects/repo" -c core.hooksPath=/dev/null switch --detach >/dev/null
git -C "$projects/repo" -c core.hooksPath=/dev/null \
  worktree add "$projects/default-main" main >/dev/null
printf '%s\n' advanced >"$projects/default-main/main-advance.txt"
git -C "$projects/default-main" add main-advance.txt
git -C "$projects/default-main" -c core.hooksPath=/dev/null commit -m advance-main >/dev/null
git -C "$projects/repo" -c core.hooksPath=/dev/null \
  worktree remove "$projects/default-main"
git -C "$projects/repo" -c core.hooksPath=/dev/null switch main >/dev/null
if "$audit" "$projects" >"$tmp/worktree-lifecycle.out" 2>&1; then
  printf '%s\n' 'FAIL uncommitted-only-behind worktree passed policy audit' >&2
  exit 1
fi
grep -q 'state=uncommitted_only_behind' "$tmp/worktree-lifecycle.out"
rm "$projects/linked/pending.txt"
git -C "$projects/linked" -c core.hooksPath=/dev/null \
  merge --ff-only main >/dev/null

git config --global serverPolicy.globalChainedHooksPath "$hooks"
if "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL self-referential global hook chain passed audit' >&2
  exit 1
fi
git config --global --unset-all serverPolicy.globalChainedHooksPath

mkdir "$tmp/loop-chain"
ln -s "$hooks/commit-msg" "$tmp/loop-chain/commit-msg"
git config --global serverPolicy.globalChainedHooksPath "$tmp/loop-chain"
if "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL per-hook self-reference passed audit' >&2
  exit 1
fi
git config --global --unset-all serverPolicy.globalChainedHooksPath

printf '%s\n' drift >"$projects/AGENTS.md"
if "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL workspace policy pointer without the marker passed audit' >&2
  exit 1
fi
cat >"$projects/AGENTS.md" <<'POINTER'
# Projects Workspace

This file is a workspace-wide pointer, not a copy of the policy.

## Internal Knowledge And Public Projection Boundary
POINTER
if "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL workspace policy pointer carrying policy text passed audit' >&2
  exit 1
fi
cp "$base_dir/SERVER-DEVELOPMENT-CONSENSUS.md" "$projects/SERVER-DEVELOPMENT-CONSENSUS.md"
cat >"$projects/AGENTS.md" <<'POINTER'
# Projects Workspace

This file is a workspace-wide pointer, not a copy of the policy.

Policy text lives in the workspace consensus copy.
POINTER
cp "$projects/AGENTS.md" "$projects/CLAUDE.md"

printf '%s\n' drift >"$projects/SERVER-DEVELOPMENT-CONSENSUS.md"
if "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL drifted workspace consensus copy passed audit' >&2
  exit 1
fi
cp "$base_dir/SERVER-DEVELOPMENT-CONSENSUS.md" "$projects/SERVER-DEVELOPMENT-CONSENSUS.md"

printf '%s\n' drift >"$HOME/.claude/CLAUDE.md"
if "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL drifted always-on policy mirror passed audit' >&2
  exit 1
fi
"$audit" --excerpt "$policy_dir/SERVER-DEVELOPMENT-CONSENSUS.md" \
  >"$HOME/.claude/CLAUDE.md"
python3 - "$HOME/.claude/CLAUDE.md" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
path.write_text(path.read_text(encoding="utf-8") + "x" * 40000, encoding="utf-8")
PY
if "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL oversized always-on policy mirror passed audit' >&2
  exit 1
fi
"$audit" --excerpt "$policy_dir/SERVER-DEVELOPMENT-CONSENSUS.md" \
  >"$HOME/.claude/CLAUDE.md"

# Managed always-on drop-in fragments under $policy_dir/always-on.d/*.md are
# appended in lexicographical order across all 3 mirrors and checked for drift
# and <32,768-byte / <40,000-char bounds.
mkdir -p "$policy_dir/always-on.d"
printf '%s\n' '## Drop-in B' '' 'Second.' >"$policy_dir/always-on.d/20-b.md"
printf '%s\n' '## Drop-in A' '' 'First.' >"$policy_dir/always-on.d/10-a.md"
printf '%s\n' 'IGNORED_SYMLINK' >"$tmp/audit-dropin-symlink.md"
ln -s "$tmp/audit-dropin-symlink.md" "$policy_dir/always-on.d/05-link.md"
if "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL mirrors missing always-on.d drop-in passed audit' >&2
  exit 1
fi
for always_on_mirror in \
  "$HOME/.claude/CLAUDE.md" \
  "$HOME/.codex/AGENTS.md" \
  "$HOME/.codex/AGENTS.override.md"; do
  "$audit" --excerpt "$policy_dir/SERVER-DEVELOPMENT-CONSENSUS.md" >"$always_on_mirror"
done
if grep -q 'IGNORED_SYMLINK' "$HOME/.codex/AGENTS.override.md"; then
  printf '%s\n' 'FAIL symlinked always-on.d entry was included in excerpt' >&2
  exit 1
fi
"$audit" "$projects" | grep -q 'audit complete: failures=0'
python3 - "$policy_dir/always-on.d/99-too-big.md" <<'PY'
from pathlib import Path
import sys

Path(sys.argv[1]).write_text("## Huge\n\n" + ("y" * 33000) + "\n", encoding="utf-8")
PY
if "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL oversized always-on.d drop-in passed audit' >&2
  exit 1
fi
rm -rf "$policy_dir/always-on.d"
for always_on_mirror in \
  "$HOME/.claude/CLAUDE.md" \
  "$HOME/.codex/AGENTS.md" \
  "$HOME/.codex/AGENTS.override.md"; do
  "$audit" --excerpt "$policy_dir/SERVER-DEVELOPMENT-CONSENSUS.md" >"$always_on_mirror"
done

printf '%s\n' drift >"$projects/DEVELOPMENT-PORT-REGISTRY.md"
if "$audit" "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL drifted development port registry passed policy audit' >&2
  exit 1
fi
cp "$base_dir/DEVELOPMENT-PORT-REGISTRY.md" "$projects/DEVELOPMENT-PORT-REGISTRY.md"

git init --initial-branch=main "$tmp/external" >/dev/null
git -C "$tmp/external" config user.name test
git -C "$tmp/external" config user.email test@example.com
git -C "$tmp/external" -c core.hooksPath=/dev/null commit --allow-empty -m external >/dev/null
git -C "$tmp/external" worktree add -b feat/external "$projects/external-linked" >/dev/null
config_inventory=$tmp/config-inventory
find_project_git_configs "$projects" >"$config_inventory"
tr '\0' '\n' <"$config_inventory" | grep -q "$tmp/external/.git/config"

# Workspace Layout: visible top-level linked worktrees are reported without
# failing the audit run (hard enforcement lives in dev-worktree start).
"$audit" "$projects" >"$tmp/top-worktree.out" 2>&1 || true
grep -q 'WARN top-level task worktree violates Workspace Layout' \
  "$tmp/top-worktree.out"

git init --bare --initial-branch=main "$tmp/unresolved-origin.git" >/dev/null
git init --initial-branch=main "$projects/stale-default" >/dev/null
git -C "$projects/stale-default" config user.name test
git -C "$projects/stale-default" config user.email test@example.com
git -C "$projects/stale-default" -c core.hooksPath=/dev/null \
  commit --allow-empty -m stale >/dev/null
git -C "$projects/stale-default" remote add origin "$tmp/unresolved-origin.git"
git -C "$projects/stale-default" config serverPolicy.defaultBranch main
if "$audit" --repair "$projects" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL unresolved origin default branch passed repair audit' >&2
  exit 1
fi
if git -C "$projects/stale-default" config --get serverPolicy.defaultBranch \
  >/dev/null 2>&1; then
  printf '%s\n' 'FAIL stale default-branch cache survived failed resolution' >&2
  exit 1
fi
rm -rf "$projects/stale-default"

# Stale task branches -----------------------------------------------------------
# dev-worktree audit only walks registered worktrees, so a branch created in the
# canonical checkout outlives its merge: squash merges hide it from
# `git branch --merged`, and retire() never deletes a remote branch.
stale_repo=$projects/stale-repo
git init --bare --initial-branch=main "$tmp/stale-origin.git" >/dev/null
git init --initial-branch=main "$stale_repo" >/dev/null
git -C "$stale_repo" config user.name test
git -C "$stale_repo" config user.email test@example.com
git -C "$stale_repo" remote add origin "$tmp/stale-origin.git"
git -C "$stale_repo" -c core.hooksPath=/dev/null \
  commit --allow-empty -m base >/dev/null
git -C "$stale_repo" -c core.hooksPath=/dev/null push -u origin main >/dev/null 2>&1
git -C "$stale_repo" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git -C "$stale_repo" config serverPolicy.defaultBranch main

# Integrated: the same patch already landed on main under a different commit,
# which is what squash merge produces.
git -C "$stale_repo" checkout -b feat/integrated >/dev/null 2>&1
printf '%s\n' work >"$stale_repo/feature.txt"
git -C "$stale_repo" add feature.txt
git -C "$stale_repo" -c core.hooksPath=/dev/null \
  commit -m 'feat: integrated work' >/dev/null
git -C "$stale_repo" -c core.hooksPath=/dev/null push -u origin feat/integrated \
  >/dev/null 2>&1
git -C "$stale_repo" checkout main >/dev/null 2>&1
printf '%s\n' work >"$stale_repo/feature.txt"
git -C "$stale_repo" add feature.txt
git -C "$stale_repo" -c core.hooksPath=/dev/null \
  commit -m 'feat: integrated work (squashed)' >/dev/null
git -C "$stale_repo" -c core.hooksPath=/dev/null push origin main >/dev/null 2>&1

# Upstream gone: pushed, then deleted on the remote.
git -C "$stale_repo" checkout -b feat/gone >/dev/null 2>&1
git -C "$stale_repo" -c core.hooksPath=/dev/null \
  commit --allow-empty -m 'feat: gone work' >/dev/null
git -C "$stale_repo" -c core.hooksPath=/dev/null push -u origin feat/gone \
  >/dev/null 2>&1
git -C "$stale_repo" checkout main >/dev/null 2>&1
git -C "$stale_repo" -c core.hooksPath=/dev/null push origin --delete feat/gone \
  >/dev/null 2>&1
git -C "$stale_repo" fetch --prune >/dev/null 2>&1

# Squash-merged **and** upstream gone: two commits collapsed into one new commit on
# main, then the remote branch deleted (the normal GitHub "delete on merge").
#
# This is the case the audit was blind to.  `git cherry` judges each commit's
# patch-id: after a squash the branch's per-commit patch-ids exist nowhere upstream,
# so every line is `+` and the branch reads as unintegrated.  The `[gone]` upstream
# then used to win the report, so a merged branch was filed as an orphan and could
# never be retired.  Two independent signals (ancestor/cherry) also cannot see it --
# only the merged PR can, so this asserts the merged-PR route is consulted.
git -C "$stale_repo" checkout -b feat/squashed-gone >/dev/null 2>&1
printf '%s\n' a >"$stale_repo/one.txt"
git -C "$stale_repo" add one.txt
git -C "$stale_repo" -c core.hooksPath=/dev/null commit -m 'feat: squashed one' >/dev/null
printf '%s\n' b >"$stale_repo/two.txt"
git -C "$stale_repo" add two.txt
git -C "$stale_repo" -c core.hooksPath=/dev/null commit -m 'feat: squashed two' >/dev/null
squashed_head=$(git -C "$stale_repo" rev-parse HEAD)
git -C "$stale_repo" -c core.hooksPath=/dev/null push -u origin feat/squashed-gone \
  >/dev/null 2>&1
git -C "$stale_repo" checkout main >/dev/null 2>&1
# Squash those two commits into a single commit on main (new hash, new patch-id).
git -C "$stale_repo" -c core.hooksPath=/dev/null merge --squash feat/squashed-gone \
  >/dev/null 2>&1
git -C "$stale_repo" -c core.hooksPath=/dev/null commit -m 'feat: squashed gone (merged)' >/dev/null
squashed_merge=$(git -C "$stale_repo" rev-parse HEAD)
git -C "$stale_repo" -c core.hooksPath=/dev/null push origin main >/dev/null 2>&1
git -C "$stale_repo" -c core.hooksPath=/dev/null push origin --delete feat/squashed-gone \
  >/dev/null 2>&1
git -C "$stale_repo" fetch --prune >/dev/null 2>&1

# Sanity: this branch is exactly the blind spot -- per-commit cherry reports every
# commit `+` (unintegrated) even though the change is on main.
git -C "$stale_repo" cherry origin/main feat/squashed-gone | grep -q '^+' || {
  printf '%s\n' 'FAIL fixture: squashed branch unexpectedly reads as integrated via git cherry' >&2
  exit 1
}
# The merged-PR route (gh) is the only signal left.  That route derives the repo slug
# from the `origin` URL, and this fixture pushed to a local path -- so repoint origin
# at a GitHub-shaped URL now that every commit is already on it (the audit reads the
# local `origin/main` ref, so the URL only feeds slug extraction, not any fetch).
git -C "$stale_repo" remote set-url origin https://github.com/example/stale-repo.git
# Stub `gh` to answer the merged-PR query the way the API does: only the squashed
# branch has a merged PR, so `feat/gone` (no PR) must stay undecidable.  The stub
# prints the already-`--jq`-projected TSV the audit consumes.  It is placed on PATH
# for this one audit run only -- the rest of this test deliberately runs without a
# `gh` and must keep behaving that way (the merged-PR route is optional).
cat >"$HOME/.local/bin/gh" <<EOF
#!/bin/sh
case "\$*" in
  *squashed-gone*) printf '%s\t%s\n' 77 "$squashed_merge" ;;
esac
EOF
chmod +x "$HOME/.local/bin/gh"

# Leftover branches are reported without failing the run: deleting unmerged
# work automatically is the outcome this audit exists to prevent.
PATH="$HOME/.local/bin:$PATH" "$audit" "$projects" \
  >"$tmp/stale-branches.out" 2>&1 || true
rm -f "$HOME/.local/bin/gh"
grep -q "WARN repo=$stale_repo branch=feat/integrated state=integrated_not_retired" \
  "$tmp/stale-branches.out"
grep -q "WARN repo=$stale_repo branch=feat/squashed-gone state=integrated_not_retired" \
  "$tmp/stale-branches.out"
grep -q "WARN repo=$stale_repo branch=feat/gone state=upstream_gone" \
  "$tmp/stale-branches.out"
grep -q 'stale_branches=3' "$tmp/stale-branches.out"

# A branch still checked out in a registered worktree belongs to dev-worktree,
# even when its patches are already integrated.  Point it at the integrated
# commit so it is patch-equivalent to origin/main: this scan must still skip it,
# otherwise every active task worktree would be reported as stale.
git -C "$stale_repo" worktree add -b feat/wip "$tmp/stale-wt" feat/integrated \
  >/dev/null
"$audit" "$projects" >"$tmp/stale-worktree.out" 2>&1 || true
# Still three: feat/integrated + feat/squashed-gone + feat/gone.  (This run keeps
# `gh` off PATH, so feat/squashed-gone falls back to upstream_gone here rather than
# integrated_not_retired -- the count is the same either way; what this block guards
# is that feat/wip, checked out in a worktree, is not among them.)
grep -q 'stale_branches=3' "$tmp/stale-worktree.out"
if grep -q "state=.*repo=$stale_repo branch=feat/wip\|branch=feat/wip state=" \
  "$tmp/stale-worktree.out"; then
  printf '%s\n' 'FAIL branch checked out in a worktree was reported stale' >&2
  exit 1
fi
git -C "$stale_repo" worktree remove --force "$tmp/stale-wt" >/dev/null 2>&1
rm -rf "$stale_repo"

# Repository class ---------------------------------------------------------------
# An externally governed repository keeps its own delivery process: the audit
# neither fails it nor rewrites its hook configuration or delivery metadata,
# while an unreadable class is a finding.
external_repo=$projects/company-repo
external_hooks=$tmp/company-project-hooks
mkdir -p "$external_hooks"
git init --initial-branch=main "$external_repo" >/dev/null
git -C "$external_repo" config user.name test
git -C "$external_repo" config user.email test@example.com
git -C "$external_repo" -c core.hooksPath=/dev/null \
  commit --allow-empty -m external >/dev/null
git -C "$external_repo" worktree add --detach "$tmp/company-detached" >/dev/null
git -C "$external_repo" config serverPolicy.repositoryClass external
git -C "$external_repo" config serverPolicy.defaultBranch company-default
git -C "$external_repo" config core.hooksPath "$external_hooks"
"$audit" "$projects" >"$tmp/external-class.out" 2>&1 || true
grep -q "repo $external_repo branch=main default=company-default .* class=external" \
  "$tmp/external-class.out"
if grep -q "FAIL $external_repo " "$tmp/external-class.out"; then
  cat "$tmp/external-class.out" >&2
  printf '%s\n' 'FAIL externally governed repository failed the policy audit' >&2
  exit 1
fi
"$audit" --repair "$projects" >"$tmp/external-class-repair.out" 2>&1 || true
if grep -q "FAIL $external_repo " "$tmp/external-class-repair.out"; then
  cat "$tmp/external-class-repair.out" >&2
  printf '%s\n' 'FAIL externally governed repository failed the repair audit' >&2
  exit 1
fi
[ "$(git -C "$external_repo" config --get core.hooksPath)" = "$external_hooks" ]
[ "$(git -C "$external_repo" config --get serverPolicy.defaultBranch)" = company-default ]

# A local repository has no delivery consumers: the audit accepts the class
# and reports it, while a configured remote contradicts it and is a finding.
local_repo=$projects/sandbox-repo
git init --initial-branch=main "$local_repo" >/dev/null
git -C "$local_repo" config user.name test
git -C "$local_repo" config user.email test@example.com
git -C "$local_repo" -c core.hooksPath=/dev/null \
  commit --allow-empty -m sandbox >/dev/null
git -C "$local_repo" config serverPolicy.repositoryClass local
"$audit" "$projects" >"$tmp/local-class.out" 2>&1 || true
grep -q "repo $local_repo branch=main .* class=local" "$tmp/local-class.out" || {
  cat "$tmp/local-class.out" >&2
  printf '%s\n' 'FAIL audit did not report the local repository class' >&2
  exit 1
}
if grep -q "FAIL $local_repo " "$tmp/local-class.out"; then
  cat "$tmp/local-class.out" >&2
  printf '%s\n' 'FAIL audit reported a finding against a local repository' >&2
  exit 1
fi
git -C "$local_repo" remote add origin "$tmp/nowhere.git"
"$audit" "$projects" >"$tmp/local-remote.out" 2>&1 || true
grep -q "FAIL $local_repo repository class is local but remotes are configured" \
  "$tmp/local-remote.out" || {
  cat "$tmp/local-remote.out" >&2
  printf '%s\n' 'FAIL audit did not flag a local repository with remotes' >&2
  exit 1
}
# The fixture leaves no trace: unmarked it would fail later scans as a managed
# repository missing default-branch metadata.
rm -rf "$local_repo"

git -C "$external_repo" config serverPolicy.repositoryClass company-managed
if "$audit" "$projects" >"$tmp/external-class-invalid.out" 2>&1; then
  printf '%s\n' 'FAIL invalid repository class was accepted' >&2
  exit 1
fi
grep -q "FAIL $external_repo repository class is invalid: company-managed" \
  "$tmp/external-class-invalid.out"
rm -rf "$external_repo"

# Changelog declarations ----------------------------------------------------------
# A publishing repository opts in with serverPolicy.publishesVersions; only then
# is a missing or drifted CHANGELOG.md a finding, and an externally governed
# repository is excluded even when it carries the key, because its release
# process is not this host's.
publishing_repo=$projects/publishing-repo
git init --initial-branch=main "$publishing_repo" >/dev/null
git -C "$publishing_repo" config user.name test
git -C "$publishing_repo" config user.email test@example.com
git -C "$publishing_repo" -c core.hooksPath=/dev/null \
  commit --allow-empty -m "feat: publish" >/dev/null
git -C "$publishing_repo" config serverPolicy.publishesVersions true
# Declared like the external fixture's, so the only finding this repository can
# produce is the changelog one the case is about.
git -C "$publishing_repo" config serverPolicy.defaultBranch main
"$audit" "$projects" >"$tmp/changelog-missing.out" 2>&1 || true
grep -q "WARN $publishing_repo declares serverPolicy.publishesVersions but has no CHANGELOG.md" \
  "$tmp/changelog-missing.out"
# It is a warning, not a failure: the installer gate is not tripped by a
# missing changelog, so no FAIL may name that repository.
if grep -q "FAIL $publishing_repo " "$tmp/changelog-missing.out"; then
  cat "$tmp/changelog-missing.out" >&2
  printf '%s\n' 'FAIL a missing changelog failed the audit instead of warning' >&2
  exit 1
fi
# An explicitly declared false is the same as undeclared: no finding.
git -C "$publishing_repo" config serverPolicy.publishesVersions false
"$audit" "$projects" >"$tmp/changelog-false.out" 2>&1 || true
if grep -q 'publishesVersions but has no CHANGELOG.md' "$tmp/changelog-false.out"; then
  cat "$tmp/changelog-false.out" >&2
  printf '%s\n' 'FAIL an undeclared/false publishing flag produced a changelog finding' >&2
  exit 1
fi
# A repository may generate its changelog at release time instead of committing
# it. The declaration is explicit because "absent" and "forgotten" are the same
# bytes on disk — a default would make every forgotten changelog look deliberate.
git -C "$publishing_repo" config serverPolicy.publishesVersions true
git -C "$publishing_repo" config serverPolicy.changelogAtRelease true
"$audit" "$projects" >"$tmp/changelog-at-release.out" 2>&1 || true
if grep -q 'publishesVersions but has no CHANGELOG.md' "$tmp/changelog-at-release.out"; then
  cat "$tmp/changelog-at-release.out" >&2
  printf '%s\n' 'FAIL a release-time changelog was reported as missing' >&2
  exit 1
fi
git -C "$publishing_repo" config --unset serverPolicy.changelogAtRelease

# An invalid value is a finding, never an implicit exemption.
git -C "$publishing_repo" config serverPolicy.publishesVersions yes
if "$audit" "$projects" >"$tmp/changelog-invalid.out" 2>&1; then
  printf '%s\n' 'FAIL invalid publishesVersions value was accepted' >&2
  exit 1
fi
grep -q "FAIL $publishing_repo serverPolicy.publishesVersions must be true or false, got: yes" \
  "$tmp/changelog-invalid.out"
# An empty value is malformed too, and must not read as undeclared.
git -C "$publishing_repo" config serverPolicy.publishesVersions ''
if "$audit" "$projects" >"$tmp/changelog-empty.out" 2>&1; then
  printf '%s\n' 'FAIL empty publishesVersions value was accepted as undeclared' >&2
  exit 1
fi
grep -q "FAIL $publishing_repo serverPolicy.publishesVersions must be true or false, got an empty value" \
  "$tmp/changelog-empty.out"
# The obligation belongs to the repository, not to each of its worktrees:
# serverPolicy.* is repository configuration shared by every linked worktree, so
# a worktree doing unrelated work must not be reported against a changelog it
# never had. This guards the exact false finding a real run produced.
git -C "$publishing_repo" config serverPolicy.publishesVersions true
git -C "$publishing_repo" -c core.hooksPath=/dev/null \
  commit --allow-empty -m "chore: baseline" >/dev/null
git -C "$publishing_repo" worktree add -b chore/unrelated \
  "$projects/publishing-unrelated" main >/dev/null
"$audit" "$projects" >"$tmp/changelog-worktree.out" 2>&1 || true
grep -q "WARN $publishing_repo declares" "$tmp/changelog-worktree.out" || {
  cat "$tmp/changelog-worktree.out" >&2
  printf '%s\n' 'FAIL the main checkout was not reported for a missing changelog' >&2
  exit 1
}
if grep -q "WARN $projects/publishing-unrelated declares" "$tmp/changelog-worktree.out"; then
  cat "$tmp/changelog-worktree.out" >&2
  printf '%s\n' 'FAIL a linked worktree was reported for the repository changelog' >&2
  exit 1
fi
git -C "$publishing_repo" worktree remove --force "$projects/publishing-unrelated" \
  >/dev/null 2>&1
# When the main checkout lives outside the scanned root and only a linked
# worktree is inside it, the check must still run there rather than being
# skipped. Skipping would let a repository hold the declaration, keep no
# changelog, and never be told — an unreadable condition reading as a pass.
outside_repo=$tmp/outside-main
outside_wt=$projects/outside-linked
git init --initial-branch=main "$outside_repo" >/dev/null
git -C "$outside_repo" config user.name test
git -C "$outside_repo" config user.email test@example.com
git -C "$outside_repo" -c core.hooksPath=/dev/null \
  commit --allow-empty -m "feat: outside" >/dev/null
git -C "$outside_repo" config serverPolicy.publishesVersions true
git -C "$outside_repo" config serverPolicy.defaultBranch main
git -C "$outside_repo" worktree add -b chore/linked "$outside_wt" main >/dev/null
"$audit" "$projects" >"$tmp/changelog-outside.out" 2>&1 || true
grep -q "WARN $outside_wt declares serverPolicy.publishesVersions but has no CHANGELOG.md" \
  "$tmp/changelog-outside.out" || {
  cat "$tmp/changelog-outside.out" >&2
  printf '%s\n' 'FAIL a publishing repository outside the scan root went unchecked' >&2
  exit 1
}
# The declaration is still validated on that path — a malformed value must not
# read as undeclared just because the main checkout is out of reach.
git -C "$outside_repo" config serverPolicy.publishesVersions yes
if "$audit" "$projects" >"$tmp/changelog-outside-invalid.out" 2>&1; then
  printf '%s\n' 'FAIL invalid declaration outside the scan root was accepted' >&2
  exit 1
fi
grep -q "FAIL $outside_wt serverPolicy.publishesVersions must be true or false, got: yes" \
  "$tmp/changelog-outside-invalid.out"
git -C "$outside_repo" worktree remove --force "$outside_wt" >/dev/null 2>&1
rm -rf "$outside_repo"
rm -rf "$publishing_repo"

# Runner working directories ------------------------------------------------------
# A self-hosted runner checks code out under `_runners/.../_work/` for the
# duration of a job, and a deploy checkout is written by a deployment. Neither
# is a project the installer manages, so their missing delivery metadata is not
# drift; a repository anywhere else is still held to it.
runner_repo=$projects/_runners/example-runner/_work/example/example
deploy_repo=$projects/_runners/example-deploy
for fixture in "$runner_repo" "$deploy_repo"; do
  mkdir -p "$fixture"
  git init --initial-branch=main "$fixture" >/dev/null
  git -C "$fixture" config user.name test
  git -C "$fixture" config user.email test@example.com
  git -C "$fixture" -c core.hooksPath=/dev/null \
    commit --allow-empty -m fixture >/dev/null
done
runner_output=$("$audit" "$projects" 2>&1) || {
  printf 'FAIL a runner working directory failed the policy audit:\n%s\n' \
    "$runner_output" >&2
  exit 1
}
grep -q "skip runner working directory $runner_repo " <<<"$runner_output"
grep -q "skip runner working directory $deploy_repo " <<<"$runner_output"
if grep -q "FAIL $projects/_runners/" <<<"$runner_output"; then
  printf 'FAIL a runner working directory was audited as a managed repository:\n%s\n' \
    "$runner_output" >&2
  exit 1
fi

# A job may reclaim its checkout after the inventory was taken. A deployment
# artifact whose Git state cannot be read is still not an inspection failure.
rm -rf "$runner_repo"
mkdir -p "$runner_repo/.git"
printf '%s\n' '[broken' >"$runner_repo/.git/config"
vanished_output=$("$audit" "$projects" 2>&1) || {
  printf 'FAIL an unreadable runner working directory failed the policy audit:\n%s\n' \
    "$vanished_output" >&2
  exit 1
}
grep -q "skip runner working directory $runner_repo " <<<"$vanished_output"
if grep -q "FAIL $runner_repo " <<<"$vanished_output"; then
  printf 'FAIL an unreadable runner working directory was reported as a failure:\n%s\n' \
    "$vanished_output" >&2
  exit 1
fi
rm -rf "$deploy_repo"

# The exemption is `_runners/`, not the directory name `_work`. A repository
# that merely sits in a `_work` directory outside `_runners/` is still a
# project and must still be audited.
nested_repo=$projects/customer/_work/api
mkdir -p "$nested_repo"
git init --initial-branch=main "$nested_repo" >/dev/null
git -C "$nested_repo" config user.name test
git -C "$nested_repo" config user.email test@example.com
git -C "$nested_repo" -c core.hooksPath=/dev/null \
  commit --allow-empty -m nested >/dev/null
if nested_output=$("$audit" "$projects" 2>&1); then
  printf '%s\n' 'FAIL a repository in a _work directory outside _runners/ passed the audit' >&2
  exit 1
fi
grep -q "FAIL $nested_repo default-branch expected=main actual=unset" \
  <<<"$nested_output"
rm -rf "$projects/customer"

control_repo=$projects/control-no-metadata
git init --initial-branch=main "$control_repo" >/dev/null
git -C "$control_repo" config user.name test
git -C "$control_repo" config user.email test@example.com
git -C "$control_repo" -c core.hooksPath=/dev/null \
  commit --allow-empty -m control >/dev/null
if control_output=$("$audit" "$projects" 2>&1); then
  printf '%s\n' 'FAIL a project without delivery metadata passed the audit' >&2
  exit 1
fi
grep -q "FAIL $control_repo default-branch expected=main actual=unset" \
  <<<"$control_output"
rm -rf "$runner_repo" "$deploy_repo" "$control_repo"

# The repository-local scratch area -------------------------------------------------
# `.scratch/` holds bulky or sensitive non-source material under the
# repository's own `.gitignore` - company code clones, baseline documents. A
# clone left there can be a linked worktree whose administrative directory was
# later removed, and its `.git` is then a gitfile pointing at nothing: not a
# managed repository, but a path the scan cannot resolve, which failed closed
# and stopped the installer. The whole directory class is pruned, so the same
# two shapes are exercised outside `.scratch/` as controls: if those stopped
# failing, the exemption would have widened past the path it is scoped to.
scratch_clone=$projects/customer/.scratch/company-repos/api
scratch_vanished=$projects/customer/.scratch/company-repos/gone
for fixture in "$scratch_clone" "$scratch_vanished"; do
  mkdir -p "$fixture"
done
git init --initial-branch=main "$scratch_clone" >/dev/null
git -C "$scratch_clone" config user.name test
git -C "$scratch_clone" config user.email test@example.com
git -C "$scratch_clone" -c core.hooksPath=/dev/null \
  commit --allow-empty -m scratch >/dev/null
mkdir -p "$scratch_vanished"
printf 'gitdir: %s\n' "$tmp/removed-worktree-admin" >"$scratch_vanished/.git"
scratch_output=$("$audit" "$projects" 2>&1) || {
  printf 'FAIL the scratch area failed the policy audit:\n%s\n' \
    "$scratch_output" >&2
  exit 1
}
if grep -q "$projects/customer/.scratch" <<<"$scratch_output"; then
  printf 'FAIL the scratch area was audited as a managed repository:\n%s\n' \
    "$scratch_output" >&2
  exit 1
fi
rm -rf "$projects/customer"

scratch_shape_clone=$projects/plain-scratch-shape/api
scratch_shape_vanished=$projects/plain-scratch-shape/gone
mkdir -p "$scratch_shape_clone" "$scratch_shape_vanished"
git init --initial-branch=main "$scratch_shape_clone" >/dev/null
git -C "$scratch_shape_clone" config user.name test
git -C "$scratch_shape_clone" config user.email test@example.com
git -C "$scratch_shape_clone" -c core.hooksPath=/dev/null \
  commit --allow-empty -m plain >/dev/null
printf 'gitdir: %s\n' "$tmp/removed-worktree-admin" >"$scratch_shape_vanished/.git"
if scratch_shape_output=$("$audit" "$projects" 2>&1); then
  printf '%s\n' 'FAIL the scratch exemption widened to a directory not named .scratch' >&2
  exit 1
fi
grep -q "FAIL $scratch_shape_clone default-branch expected=main actual=unset" \
  <<<"$scratch_shape_output"
grep -q "FAIL $scratch_shape_vanished cannot inspect repository state" \
  <<<"$scratch_shape_output"
rm -rf "$projects/plain-scratch-shape"

git init --initial-branch=main "$projects/broken" >/dev/null
printf '%s\n' '[broken' >"$projects/broken/.git/config"
if "$audit" "$projects" >"$tmp/broken.out" 2>&1; then
  printf '%s\n' 'FAIL repository inspection errors were ignored' >&2
  exit 1
fi
grep -q "FAIL $projects/broken cannot inspect repository state" "$tmp/broken.out"

if "$audit" "$HOME/missing" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL missing projects root was accepted' >&2
  exit 1
fi

gc_repo=$projects/gc-warn-repo
git init --initial-branch=main "$gc_repo" >/dev/null
git -C "$gc_repo" config user.name test
git -C "$gc_repo" config user.email test@example.com
git -C "$gc_repo" -c core.hooksPath=/dev/null commit --allow-empty -m init >/dev/null
printf '%s\n' 'warning: too many loose objects' >"$gc_repo/.git/gc.log"
"$audit" "$projects" >"$tmp/gc-warn.out" 2>&1 || true
grep -q "WARN repo=$gc_repo state=gc_log_present path=$gc_repo/.git/gc.log" "$tmp/gc-warn.out"
grep -q 'gc_logs=1' "$tmp/gc-warn.out"
rm -rf "$gc_repo"

printf '%s\n' 'development policy audit tests passed'
