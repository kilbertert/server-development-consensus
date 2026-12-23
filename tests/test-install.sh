#!/bin/sh
set -eu

base_dir=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
installer=$base_dir/install.sh
[ "$(id -u)" -ne 0 ] || {
  printf '%s\n' 'SKIP installer integration test requires a non-root user'
  exit 0
}
tmp=$(mktemp -d)
trap 'chmod -R u+w "$tmp" 2>/dev/null || true; rm -rf "$tmp"' EXIT
export HOME=$tmp/home
export XDG_CONFIG_HOME=$HOME/.config
export SERVER_POLICY_INSTALL_TESTING=1
export GIT_CONFIG_NOSYSTEM=1
unset GIT_DIR GIT_WORK_TREE GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM GIT_CONFIG_COUNT \
  GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES

# 安装器会跑策略审计，而审计现在包含"开发机是否承载对外服务"。
# 那一项读真实 socket；测试里注入空夹具，使结果不依赖宿主机上正在跑什么。
: >"$tmp/empty-listen"
export DEV_SERVICE_INVENTORY_SS_LISTEN="cat $tmp/empty-listen"
export DEV_SERVICE_INVENTORY_SS_LISTENP="cat $tmp/empty-listen"
mkdir -p "$HOME/Projects" "$HOME/.codex" "$HOME/custom-hooks" "$tmp/bin"
PATH=$tmp/bin:$PATH
export PATH
export SYSTEMCTL_STATE_DIR=$tmp/systemctl-state
mkdir -p "$SYSTEMCTL_STATE_DIR"
printf '%s\n' 0 >"$SYSTEMCTL_STATE_DIR/available"
printf '%s\n' disabled >"$SYSTEMCTL_STATE_DIR/enabled"
printf '%s\n' inactive >"$SYSTEMCTL_STATE_DIR/active"
printf '%s\n' \
  '#!/bin/sh' \
  'state=$SYSTEMCTL_STATE_DIR' \
  'case "$2" in' \
  '  show-environment) [ "$(cat "$state/available")" = 1 ] ;;' \
  '  is-enabled) cat "$state/enabled"; [ "$(cat "$state/enabled")" = enabled ] ;;' \
  '  is-active) cat "$state/active"; [ "$(cat "$state/active")" = active ] ;;' \
  '  daemon-reload) exit 0 ;;' \
  '  enable) printf "%s\n" enabled >"$state/enabled"; case " $* " in *" --now "*) printf "%s\n" active >"$state/active" ;; esac ;;' \
  '  disable) printf "%s\n" disabled >"$state/enabled" ;;' \
  '  mask) printf "%s\n" masked >"$state/enabled" ;;' \
  '  start) printf "%s\n" active >"$state/active" ;;' \
  '  stop) printf "%s\n" inactive >"$state/active" ;;' \
  '  *) exit 2 ;;' \
  'esac' >"$tmp/bin/systemctl"
chmod +x "$tmp/bin/systemctl"

git init --initial-branch=main "$HOME/Projects/repo" >/dev/null
git -C "$HOME/Projects/repo" config user.name test
git -C "$HOME/Projects/repo" config user.email test@example.com
git -C "$HOME/Projects/repo" commit --allow-empty -m initial >/dev/null
printf '#!/bin/sh\nexit 0\n' >"$HOME/custom-hooks/commit-msg"
chmod +x "$HOME/custom-hooks/commit-msg"
git config --global core.hooksPath "$HOME/custom-hooks"
printf '%s\n' \
  'model = "gpt-test"' \
  'model_auto_compact_token_limit = 850000' \
  >"$HOME/.codex/config.toml"
printf '%s\n' root-maintained >"$HOME/.codex/AGENTS.md"
chmod 400 "$HOME/.codex/AGENTS.md"

first_output=$("$installer" 2>&1)
printf '%s\n' "$first_output" | grep -q 'server development consensus installed'
first_backup=$(printf '%s\n' "$first_output" | sed -n 's/.*installed; backup=//p')
# The inventory uses NUL-delimited read; dash previously skipped every config.
tar -tzf "$first_backup/project-git-configs.tar.gz" | grep -q '/Projects/repo/.git/config$'
[ "$(git config --global --path --get core.hooksPath)" = "$HOME/.config/git/hooks" ]
[ "$(git config --global --path --get serverPolicy.globalChainedHooksPath)" = "$HOME/custom-hooks" ]
# The workspace top level is a Project memory location, so it carries a pointer
# rather than a policy copy; the consensus copy keeps the full text.
grep -q '^This file is a workspace-wide pointer, not a copy of the policy\.$' \
  "$HOME/Projects/AGENTS.md"
grep -q '^This file is a workspace-wide pointer, not a copy of the policy\.$' \
  "$HOME/Projects/CLAUDE.md"
! grep -q '^## Internal Knowledge And Public Projection Boundary$' \
  "$HOME/Projects/AGENTS.md"
cmp "$base_dir/SERVER-DEVELOPMENT-CONSENSUS.md" \
  "$HOME/Projects/SERVER-DEVELOPMENT-CONSENSUS.md"
# An always-on global agent file is the bounded excerpt, not the full policy.
for excerpt_file in "$HOME/Projects/CLAUDE.md" "$HOME/Projects/AGENTS.md"; do
  [ "$(wc -c <"$excerpt_file")" -lt 40000 ]
done
[ "$(cat "$HOME/.codex/AGENTS.md")" = root-maintained ]
python3 "$HOME/.local/bin/update-codex-config" --verify "$HOME/.codex/config.toml" \
  "$HOME/.config/server-development-consensus/CODEX-DEVELOPER-INSTRUCTIONS.md"
# The always-on Claude file is the excerpt, and the delivery sections stay out.
grep -q '^## Account Boundary$' "$HOME/.claude/CLAUDE.md"
grep -q '^## Standards-Based Engineering$' "$HOME/.claude/CLAUDE.md"
grep -Fxq '## Agent Working Practices' "$HOME/.claude/CLAUDE.md"
! grep -q '^## Mandatory Git Workflow$' "$HOME/.claude/CLAUDE.md"
grep -q 'read \*\*Bounded Doc-first\*\*' "$HOME/.claude/CLAUDE.md"
! grep -q '^## Bounded Doc-first$' "$HOME/.claude/CLAUDE.md"
grep -q '^## Bounded Doc-first$' "$HOME/.config/server-development-consensus/SERVER-DEVELOPMENT-CONSENSUS.md"
grep -q 'Bounded Doc-first' "$HOME/.config/server-development-consensus/CODEX-DEVELOPER-INSTRUCTIONS.md"
[ "$(head -n 1 "$HOME/.config/server-development-consensus/CODEX-DEVELOPER-INSTRUCTIONS.md")" = '## Repository Class Routing' ]
grep -q 'serverPolicy\.repositoryClass' "$HOME/.config/server-development-consensus/CODEX-DEVELOPER-INSTRUCTIONS.md"
[ "$(wc -c <"$HOME/.claude/CLAUDE.md")" -lt 40000 ]
[ "$(wc -c <"$HOME/.codex/AGENTS.override.md")" -lt 32768 ]
cmp "$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.override.md"
[ -z "$(find "$HOME/.codex" -maxdepth 1 -name '.config.toml.recovery-*' -print -quit)" ]
python3 - "$HOME/.codex/config.toml" <<'PY'
import sys
import tomlkit

config = tomlkit.parse(open(sys.argv[1], encoding="utf-8").read())
assert config["model_context_window"] == 872000
assert "model_auto_compact_token_limit" not in config
assert config["model"] == "gpt-test"
PY
cmp "$base_dir/bin/sync-privileged-policy" "$HOME/.local/bin/sync-privileged-policy"
cmp "$base_dir/bin/dev-commit-message" "$HOME/.local/bin/dev-commit-message"
"$HOME/.local/bin/dev-commit-message" 'fix(api)!: change response'
if "$HOME/.local/bin/dev-commit-message" update; then exit 1; fi
cmp "$base_dir/bin/dev-pr-review" "$HOME/.local/bin/dev-pr-review"
[ "$(head -n 1 "$HOME/.local/bin/dev-pr-review")" = '#!/usr/bin/env python3' ]
cmp "$base_dir/DEVELOPMENT-PORT-REGISTRY.md" \
  "$HOME/.config/server-development-consensus/DEVELOPMENT-PORT-REGISTRY.md"
cmp "$base_dir/DEVELOPMENT-PORT-REGISTRY.md" \
  "$HOME/Projects/DEVELOPMENT-PORT-REGISTRY.md"
[ "$(head -n 1 "$HOME/.local/bin/sync-privileged-policy")" = '#!/usr/bin/python3' ]
cmp "$base_dir/git-hooks/pre-merge-commit" \
  "$HOME/.config/git/hooks/pre-merge-commit"
cmp "$base_dir/git-hooks/commit-msg" \
  "$HOME/.config/git/hooks/commit-msg"
[ "$(wc -l <"$HOME/.config/server-development-consensus/managed-hooks.sha256")" = 5 ]

# GitHub Actions temporarily changes HOME while actions/checkout runs. The
# installed hook must still load the policy library from its managed path.
git init --bare --initial-branch=main "$tmp/actions-remote.git" >/dev/null
git init --initial-branch=main "$tmp/actions-work" >/dev/null
git -C "$tmp/actions-work" config user.name test
git -C "$tmp/actions-work" config user.email test@example.com
git -C "$tmp/actions-work" -c core.hooksPath=/dev/null commit --allow-empty -m initial >/dev/null
git -C "$tmp/actions-work" remote add origin "$tmp/actions-remote.git"
git -C "$tmp/actions-work" -c core.hooksPath=/dev/null push origin HEAD:main >/dev/null
mkdir -p "$tmp/actions-home"
actions_home=$tmp/actions-home
installed_hooks=$HOME/.config/git/hooks
HOME="$actions_home" git -C "$tmp/actions-work" \
  -c core.hooksPath="$installed_hooks" fetch origin

second_output=$("$installer" 2>&1)
printf '%s\n' "$second_output" | grep -q 'audit complete: failures=0 repaired=0'
[ "$(git config --global --path --get serverPolicy.globalChainedHooksPath)" = "$HOME/custom-hooks" ]

export CUSTOM_HOOK_MARKER=$tmp/custom-hook-marker
printf '%s\n' \
  '#!/bin/sh' \
  '. "$HOME/.local/lib/server-development-consensus/dev-git-common.sh"' \
  'printf pre-commit >"$CUSTOM_HOOK_MARKER"' \
  >"$HOME/.config/git/hooks/pre-commit"
chmod +x "$HOME/.config/git/hooks/pre-commit"
"$installer" >/dev/null
custom_chain=$(git config --global --path --get serverPolicy.globalChainedHooksPath)
[ -x "$HOME/.local/bin/dev-worktree" ]
cmp "$base_dir/bin/dev-worktree" "$HOME/.local/bin/dev-worktree"
[ -x "$HOME/.local/bin/dev-host" ]
cmp "$base_dir/bin/dev-host" "$HOME/.local/bin/dev-host"
[ -x "$HOME/.local/bin/dev-changelog" ]
cmp "$base_dir/bin/dev-changelog" "$HOME/.local/bin/dev-changelog"
[ -x "$HOME/.local/bin/hash-tree.sh" ]
cmp "$base_dir/bin/hash-tree.sh" "$HOME/.local/bin/hash-tree.sh"
# The reaper's units are the release unit too: installed with the same content,
# so a host that only ever gets the installer still gets them.
cmp "$base_dir/systemd/dev-reap-sandbox.service" \
  "$HOME/.config/systemd/user/dev-reap-sandbox.service"
cmp "$base_dir/systemd/dev-reap-sandbox.timer" \
  "$HOME/.config/systemd/user/dev-reap-sandbox.timer"
grep -q 'dev-reap-sandbox --apply' "$HOME/.config/systemd/user/dev-reap-sandbox.service"
[ "$custom_chain" != "$HOME/.config/git/hooks" ]
grep -q 'CUSTOM_HOOK_MARKER' "$custom_chain/pre-commit"
[ ! -e "$custom_chain/pre-push" ]
cmp "$HOME/custom-hooks/commit-msg" "$custom_chain/commit-msg"

printf '%s\n' \
  '#!/bin/sh' \
  '. "$HOME/.local/lib/server-development-consensus/dev-git-common.sh"' \
  'cat >/dev/null' \
  'printf pre-push >"$CUSTOM_HOOK_MARKER"' \
  >"$HOME/.config/git/hooks/pre-push"
chmod +x "$HOME/.config/git/hooks/pre-push"
"$installer" >/dev/null
combined_chain=$(git config --global --path --get serverPolicy.globalChainedHooksPath)
[ "$combined_chain" != "$custom_chain" ]
grep -q 'CUSTOM_HOOK_MARKER' "$combined_chain/pre-commit"
grep -q 'CUSTOM_HOOK_MARKER' "$combined_chain/pre-push"
cmp "$HOME/custom-hooks/commit-msg" "$combined_chain/commit-msg"
custom_chain=$combined_chain
cmp "$base_dir/git-hooks/pre-commit" "$HOME/.config/git/hooks/pre-commit"
cmp "$base_dir/git-hooks/pre-push" "$HOME/.config/git/hooks/pre-push"
# The guard refuses commits in the canonical checkout, so the chain is
# exercised from a linked worktree — the place a commit is allowed (2026-10-23).
git -C "$HOME/Projects/repo" worktree add -q "$HOME/Projects/repo-wt" -b feat/custom-hook-migration >/dev/null
(cd "$HOME/Projects/repo-wt" && "$HOME/.config/git/hooks/pre-commit")
[ "$(cat "$CUSTOM_HOOK_MARKER")" = pre-commit ]
"$installer" >/dev/null
[ "$(git config --global --path --get serverPolicy.globalChainedHooksPath)" = "$custom_chain" ]

git config --global --unset-all serverPolicy.globalChainedHooksPath
printf '%s\n' '# previous managed version' >>"$HOME/.config/git/hooks/pre-push"
(
  cd "$HOME/.config/git/hooks"
  sha256sum hook-forwarder pre-commit pre-merge-commit pre-push commit-msg
) >"$HOME/.config/server-development-consensus/managed-hooks.sha256"
"$installer" >/dev/null
if git config --global --get serverPolicy.globalChainedHooksPath >/dev/null 2>&1; then
  printf '%s\n' 'FAIL manifest-verified managed hooks were preserved as a chain' >&2
  exit 1
fi

printf '%s\n' before-rollback >"$HOME/Projects/AGENTS.md"
printf '%s\n' registry-before-rollback >"$HOME/Projects/DEVELOPMENT-PORT-REGISTRY.md"
printf '%s\n' canonical-registry-before-rollback \
  >"$HOME/.config/server-development-consensus/DEVELOPMENT-PORT-REGISTRY.md"
printf '%s\n' '# sentinel' >>"$HOME/.local/bin/dev-start"
cp "$HOME/.local/bin/dev-start" "$tmp/dev-start.before"
preserved_agent_identity=$(stat -c '%d:%i:%u:%g:%a' "$HOME/.codex/AGENTS.md")
export SERVER_POLICY_INSTALL_FAIL_STAGE=after-files
if "$installer" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL injected installer failure returned success' >&2
  exit 1
fi
unset SERVER_POLICY_INSTALL_FAIL_STAGE
[ "$(cat "$HOME/Projects/AGENTS.md")" = before-rollback ]
[ "$(cat "$HOME/Projects/DEVELOPMENT-PORT-REGISTRY.md")" = registry-before-rollback ]
[ "$(cat "$HOME/.config/server-development-consensus/DEVELOPMENT-PORT-REGISTRY.md")" = \
  canonical-registry-before-rollback ]
cmp "$tmp/dev-start.before" "$HOME/.local/bin/dev-start"
[ "$(stat -c '%d:%i:%u:%g:%a' "$HOME/.codex/AGENTS.md")" = \
  "$preserved_agent_identity" ]
[ "$(cat "$HOME/.codex/AGENTS.md")" = root-maintained ]
[ "$(git config --global --path --get core.hooksPath)" = "$HOME/.config/git/hooks" ]

git config --global core.hooksPath "$HOME/custom-hooks"
git config --global pull.ff false
git config --global commit.verbose false
before_gitconfig=$(sha256sum "$HOME/.gitconfig" | awk '{print $1}')
export SERVER_POLICY_INSTALL_FAIL_STAGE=after-git-config
if "$installer" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL post-Git-config installer failure returned success' >&2
  exit 1
fi
unset SERVER_POLICY_INSTALL_FAIL_STAGE
[ "$(sha256sum "$HOME/.gitconfig" | awk '{print $1}')" = "$before_gitconfig" ]
[ "$(git config --global --path --get core.hooksPath)" = "$HOME/custom-hooks" ]
[ "$(git config --global --get pull.ff)" = false ]
[ "$(git config --global --get commit.verbose)" = false ]

printf '%s\n' 1 >"$SYSTEMCTL_STATE_DIR/available"
printf '%s\n' disabled >"$SYSTEMCTL_STATE_DIR/enabled"
printf '%s\n' inactive >"$SYSTEMCTL_STATE_DIR/active"
export SERVER_POLICY_INSTALL_FAIL_STAGE=after-systemd
if "$installer" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL post-systemd installer failure returned success' >&2
  exit 1
fi
unset SERVER_POLICY_INSTALL_FAIL_STAGE
[ "$(cat "$SYSTEMCTL_STATE_DIR/enabled")" = disabled ]
[ "$(cat "$SYSTEMCTL_STATE_DIR/active")" = inactive ]
printf '%s\n' 0 >"$SYSTEMCTL_STATE_DIR/available"

(
  exec 9>"$HOME/.local/state/server-development-consensus/config.lock"
  flock -x 9
  printf '%s\n' locked >"$tmp/install-lock-ready"
  while [ ! -e "$tmp/release-install-lock" ]; do :; done
) &
lock_pid=$!
while [ ! -e "$tmp/install-lock-ready" ]; do :; done
if "$installer" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL concurrent installer lock was ignored' >&2
  exit 1
fi
: >"$tmp/release-install-lock"
wait "$lock_pid"

fresh_home=$tmp/fresh-home
mkdir -p "$fresh_home/.codex"
printf '%s\n' 'invalid = [' >"$fresh_home/.codex/config.toml"
if HOME=$fresh_home SERVER_POLICY_INSTALL_TESTING=1 GIT_CONFIG_NOSYSTEM=1 \
  "$installer" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL malformed preflight config was accepted' >&2
  exit 1
fi
[ ! -e "$fresh_home/Projects" ]

symlink_home=$tmp/symlink-home
mkdir -p "$symlink_home/.codex"
printf '%s\n' 'model = "gpt-test"' >"$symlink_home/.codex/config.toml"
printf '%s\n' gitconfig-sentinel >"$tmp/gitconfig-target"
ln -s "$tmp/gitconfig-target" "$symlink_home/.gitconfig"
if HOME=$symlink_home SERVER_POLICY_INSTALL_TESTING=1 GIT_CONFIG_NOSYSTEM=1 \
  "$installer" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL symlinked .gitconfig was accepted' >&2
  exit 1
fi
[ "$(cat "$tmp/gitconfig-target")" = gitconfig-sentinel ]
[ ! -e "$symlink_home/Projects" ]

# A lefthook bootstrap left in the global hooks directory must not become the
# chained layer: it exists only to print "Can't find lefthook in PATH" on every
# commit and push. The templates are unknown to the installer, so without the
# recognition rule they are exactly what gets adopted here.
write_lefthook_template() {
  cat >"$1" <<'HOOK'
#!/bin/sh

if [ "$LEFTHOOK_VERBOSE" = "1" -o "$LEFTHOOK_VERBOSE" = "true" ]; then
  set -x
fi

if [ "$LEFTHOOK" = "0" ]; then
  exit 0
fi

call_lefthook()
{
  if test -n "$LEFTHOOK_BIN"
  then
    "$LEFTHOOK_BIN" "$@"
  elif lefthook -h >/dev/null 2>&1
  then
    lefthook "$@"
  else
    dir="$(git rev-parse --show-toplevel)"
    osArch=$(uname | tr '[:upper:]' '[:lower:]')
    cpuArch=$(uname -m | sed 's/aarch64/arm64/;s/x86_64/x64/')
    if test -f "$dir/node_modules/lefthook-${osArch}-${cpuArch}/bin/lefthook"
    then
      "$dir/node_modules/lefthook-${osArch}-${cpuArch}/bin/lefthook" "$@"
    else
      echo "Can't find lefthook in PATH"
    fi
  fi
}

call_lefthook run "pre-commit" "$@"
HOOK
  chmod +x "$1"
}
git config --global --unset-all serverPolicy.globalChainedHooksPath 2>/dev/null || true
rm -f "$HOME/.config/server-development-consensus/managed-hooks.sha256"
write_lefthook_template "$HOME/.config/git/hooks/pre-commit"
write_lefthook_template "$HOME/.config/git/hooks/pre-push"
write_lefthook_template "$HOME/.config/git/hooks/pre-merge-commit"
write_lefthook_template "$HOME/.config/git/hooks/commit-msg"
# An earlier case parks core.hooksPath on a custom directory to prove the
# rollback path; adoption only runs from the managed location, so restore it.
git config --global core.hooksPath "$HOME/.config/git/hooks"
"$installer" >/dev/null
lefthook_chain=$(git config --global --path --get serverPolicy.globalChainedHooksPath)
[ -n "$lefthook_chain" ]
[ "$lefthook_chain" != "$HOME/custom-hooks" ]
for adopted in "$lefthook_chain"/pre-commit "$lefthook_chain"/pre-push \
                "$lefthook_chain"/pre-merge-commit "$lefthook_chain"/commit-msg; do
  if [ -e "$adopted" ] && grep -q "Can't find lefthook in PATH" "$adopted"; then
    printf '%s\n' "FAIL lefthook template was adopted as the chain: $adopted" >&2
    exit 1
  fi
done

# Reinstalling is the case that made the noise permanent: the hooks directory is
# already managed, so adoption never runs again and only the carried-forward old
# chain could still hold the template. It must be filtered on the way through.
write_lefthook_template "$lefthook_chain/pre-commit"
"$installer" >/dev/null
lefthook_chain_after=$(git config --global --path --get serverPolicy.globalChainedHooksPath)
if [ -e "$lefthook_chain_after/pre-commit" ] &&
   grep -q "Can't find lefthook in PATH" "$lefthook_chain_after/pre-commit"; then
  printf '%s\n' 'FAIL lefthook template still chained after a reinstall' >&2
  exit 1
fi

# A hook that only mentions lefthook and carries that message as part of a real
# check is the operator's own. Dropping it would silently remove a check, so it
# has to survive both adoption and the reinstall sweep.
cat >"$lefthook_chain_after/pre-push" <<'HOOK'
#!/bin/sh
call_lefthook()
{
  echo "Can't find lefthook in PATH"
}
./scripts/lint.sh
HOOK
chmod +x "$lefthook_chain_after/pre-push"
"$installer" >/dev/null
lefthook_chain_final=$(git config --global --path --get serverPolicy.globalChainedHooksPath)
[ -e "$lefthook_chain_final/pre-push" ]
grep -q 'scripts/lint.sh' "$lefthook_chain_final/pre-push"

# The sweep only considers names Git runs. A pre-change copy of the template
# sitting beside the hooks is the operator's record, not live configuration.
write_lefthook_template "$HOME/.config/git/hooks/pre-commit.backup"
cp -a "$HOME/.config/git/hooks/pre-commit.backup" "$HOME/custom-hooks/pre-commit.backup"
git config --global --unset-all serverPolicy.globalChainedHooksPath 2>/dev/null || true
git config --global core.hooksPath "$HOME/custom-hooks"
rm -f "$HOME/.config/server-development-consensus/managed-hooks.sha256"
# The previously read-only Codex mirror now takes the normal writable path.
chmod 600 "$HOME/.codex/AGENTS.md"
"$installer" >/dev/null
cmp "$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md"
chain_with_backup=$(git config --global --path --get serverPolicy.globalChainedHooksPath)
[ -e "$chain_with_backup/pre-commit.backup" ] || {
  printf '%s\n' 'FAIL the sweep deleted a non-hook file from the chain' >&2
  exit 1
}

# Managed always-on drop-in fragments ($policy_dir/always-on.d/*.md) render
# identically across ~/.codex/AGENTS.md, ~/.codex/AGENTS.override.md, and
# ~/.claude/CLAUDE.md in lexicographical order, ignore symlinks, pass
# dev-policy-audit with 0 drift, and fail closed at >=32,768 bytes.
dropin_home=$tmp/dropin-home
mkdir -p "$dropin_home/Projects" "$dropin_home/.codex" \
  "$dropin_home/.config/server-development-consensus/always-on.d"
chmod 700 "$dropin_home/.config/server-development-consensus" \
  "$dropin_home/.config/server-development-consensus/always-on.d"
printf '%s\n' \
  'model = "gpt-dropin"' \
  'model_auto_compact_token_limit = 850000' \
  >"$dropin_home/.codex/config.toml"
printf '%s\n' '## Extra Drop-in' '' 'Second fragment.' \
  >"$dropin_home/.config/server-development-consensus/always-on.d/20-extra.md"
printf '%s\n' \
  '<!-- team-memory:start -->' \
  '## Personal Team Memory' \
  '' \
  'Recall verified engineering lessons before starting work.' \
  '<!-- team-memory:end -->' \
  >"$dropin_home/.config/server-development-consensus/always-on.d/10-team-memory.md"
printf '%s\n' 'SHOULD_NOT_BE_INCLUDED_SYMLINK' >"$tmp/dropin-symlink-target.md"
ln -s "$tmp/dropin-symlink-target.md" \
  "$dropin_home/.config/server-development-consensus/always-on.d/05-symlink.md"
printf '%s\n' 'SHOULD_NOT_BE_INCLUDED_TXT' \
  >"$dropin_home/.config/server-development-consensus/always-on.d/15-note.txt"
dropin_install_out=$(
  HOME=$dropin_home XDG_CONFIG_HOME=$dropin_home/.config \
    SERVER_POLICY_INSTALL_TESTING=1 GIT_CONFIG_NOSYSTEM=1 \
    "$installer" 2>&1
)
printf '%s\n' "$dropin_install_out" | grep -q 'audit complete: failures=0'
printf '%s\n' "$dropin_install_out" | grep -q 'server development consensus installed'
cmp "$dropin_home/.codex/AGENTS.md" "$dropin_home/.codex/AGENTS.override.md"
cmp "$dropin_home/.codex/AGENTS.md" "$dropin_home/.claude/CLAUDE.md"
HOME=$dropin_home SERVER_POLICY_HOME=$dropin_home XDG_CONFIG_HOME=$dropin_home/.config \
  "$dropin_home/.local/bin/dev-policy-audit" --excerpt \
  "$dropin_home/.config/server-development-consensus/SERVER-DEVELOPMENT-CONSENSUS.md" |
  cmp - "$dropin_home/.codex/AGENTS.override.md"
[ "$(wc -c <"$dropin_home/.codex/AGENTS.override.md")" -lt 32768 ]
grep -Fxq '## Agent Working Practices' "$dropin_home/.codex/AGENTS.override.md"
grep -q '## Personal Team Memory' "$dropin_home/.codex/AGENTS.override.md"
grep -q '## Extra Drop-in' "$dropin_home/.codex/AGENTS.override.md"
if grep -q 'SHOULD_NOT_BE_INCLUDED' "$dropin_home/.codex/AGENTS.override.md"; then
  printf '%s\n' 'FAIL symlink or non-markdown drop-in was included in excerpt' >&2
  exit 1
fi
python3 - "$dropin_home/.codex/AGENTS.override.md" "$dropin_home/.codex/config.toml" <<'PY'
from pathlib import Path
import sys
import tomlkit

excerpt = Path(sys.argv[1]).read_text(encoding="utf-8")
assert excerpt.index("## Personal Team Memory") < excerpt.index("## Extra Drop-in")
config = tomlkit.parse(Path(sys.argv[2]).read_text(encoding="utf-8"))
assert config["model_context_window"] == 872000
assert "model_auto_compact_token_limit" not in config
PY
[ -z "$(find "$dropin_home/.codex" -maxdepth 1 -name '.config.toml.recovery-*' -print -quit)" ]

python3 - "$dropin_home/.config/server-development-consensus/always-on.d/99-oversized.md" <<'PY'
from pathlib import Path
import sys

Path(sys.argv[1]).write_text("## Oversized\n\n" + ("x" * 33000) + "\n", encoding="utf-8")
PY
if HOME=$dropin_home XDG_CONFIG_HOME=$dropin_home/.config \
  SERVER_POLICY_INSTALL_TESTING=1 GIT_CONFIG_NOSYSTEM=1 \
  "$installer" >/dev/null 2>&1; then
  printf '%s\n' 'FAIL oversized always-on drop-in fragment was accepted' >&2
  exit 1
fi
rm -f "$dropin_home/.config/server-development-consensus/always-on.d/99-oversized.md"
HOME=$dropin_home SERVER_POLICY_HOME=$dropin_home XDG_CONFIG_HOME=$dropin_home/.config \
  GIT_CONFIG_NOSYSTEM=1 \
  "$dropin_home/.local/bin/dev-policy-audit" "$dropin_home/Projects" |
  grep -q 'audit complete: failures=0'

printf '%s\n' 'installer integration tests passed'
