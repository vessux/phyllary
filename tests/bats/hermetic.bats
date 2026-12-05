#!/usr/bin/env bats
# hermetic.bats — proves the suite's sandboxes. Git sandbox: scratch git config writes
# land in a throwaway location, never the developer's real global/system config. Guards
# the dft.3-era leak fix (an init.defaultBranch write bled into ~/.config/git/config).
# bd sandbox: bd output does not depend on whether the developer runs Claude Code.
# Guards the exact-passthrough `show` tests in backlog-read.bats and inbox.bats, which
# failed about half the time on developer machines running Claude Code.

setup() {
	source "$BATS_TEST_DIRNAME/helpers.bash"
	git_sandbox
	export PATH="/usr/local/bin:/usr/bin:/bin"
}

@test "git sandbox: system config is neutralised" {
	[ "$GIT_CONFIG_SYSTEM" = /dev/null ]
}

@test "git sandbox: global config points inside the per-test tmpdir" {
	case "$GIT_CONFIG_GLOBAL" in
		"$BATS_TEST_TMPDIR"/*) : ;;
		*) printf 'GIT_CONFIG_GLOBAL not sandboxed: %s\n' "$GIT_CONFIG_GLOBAL"; return 1 ;;
	esac
}

@test "git sandbox: a --global write lands in the sandbox, not the real config" {
	git config --global phyllary.leak.canary tripped
	[ "$(git config --global --get phyllary.leak.canary)" = tripped ]
	run grep -q canary "$GIT_CONFIG_GLOBAL"
	[ "$status" -eq 0 ]
}

@test "bd sandbox: bd show prints no Claude setup tip inside a Claude Code session" {
	# Stand-in for a developer machine running Claude Code: bd detects it from any one of
	# these three markers.
	export HOME="$BATS_TEST_TMPDIR/claude-home" CLAUDE_CODE=1 ANTHROPIC_CLI=1
	mkdir -p "$HOME/.claude"
	bd_sandbox
	repo="$BATS_TEST_TMPDIR/repo"
	git init -q -b main "$repo"
	cd "$repo"
	bd init -q --non-interactive --skip-hooks --skip-agents >/dev/null 2>&1
	id=$(bd create "sandbox tip probe" --silent)
	# BEADS_TIP_SEED is bd's own knob for deterministic tips; seed 2's first roll is under
	# the claude_setup tip's 60% odds, so bd prints the tip on every call it is eligible.
	run env BEADS_TIP_SEED=2 bd show "$id" --readonly
	[ "$status" -eq 0 ]
	[[ "$output" == *"$id"*"sandbox tip probe"* ]]
	[[ "$output" != *"Tip:"* ]]
}
