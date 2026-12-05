# tests/phyllary/helpers.bash — shared setup helpers for the phyllary bats suite.
# shellcheck shell=bash

# git_sandbox: redirect git's global + system config to throwaway locations so the
# scratch fixtures (git init / config / worktree) can never read or write the
# developer's real git config. A dft.3-era delivery leaked `init.defaultBranch`
# into the symlinked ~/.config/git/config because scratch git ran against the real
# global config; GIT_CONFIG_GLOBAL overrides the $HOME/$XDG lookup, so these two
# exports make the whole suite hermetic. Call first in every setup().
git_sandbox() {
	export GIT_CONFIG_SYSTEM=/dev/null
	export GIT_CONFIG_GLOBAL="${BATS_TEST_TMPDIR:?git_sandbox needs BATS_TEST_TMPDIR}/gitconfig"
}

# bd_sandbox: give bd a fresh per-test HOME and hide Claude Code's markers from it,
# so `bd show` prints exactly the same text on every call. bd appends its claude_setup
# tip ("💡 Tip: Install the beads plugin ...") when it detects Claude Code — a
# $HOME/.claude directory, CLAUDE_CODE or ANTHROPIC_CLI — without the beads plugin set
# up. It rolls 60% odds per call and `--readonly` never records the showing, so two
# calls disagree at random and any exact comparison of bd output fails on a developer
# machine while passing on CI's fresh runner. Call before the test's first bd command.
bd_sandbox() {
	export HOME="${BATS_TEST_TMPDIR:?bd_sandbox needs BATS_TEST_TMPDIR}/home"
	mkdir -p "$HOME"
	unset CLAUDE_CODE ANTHROPIC_CLI
}
