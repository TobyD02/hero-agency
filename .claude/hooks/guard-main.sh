#!/bin/sh
# Claude Code PreToolUse hook: asks the user before anything changes `main`.
input=$(cat)
command=$(echo "$input" | jq -r '.tool_input.command // empty')
# A worker's worktree is on another branch than the project folder, so use where the command runs.
cd "$(echo "$input" | jq -r '.cwd // empty')" 2>/dev/null || cd "$CLAUDE_PROJECT_DIR" || exit 0

ask() {
	jq -n --arg reason "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse",
		permissionDecision: "ask", permissionDecisionReason: $reason}}'
	exit 0
}

start='(^|[;&|][[:space:]]*)'

# Merging a PR: only one into a branch other than main goes ahead unasked.
if echo "$command" | grep -Eq "${start}gh[[:space:]]+pr[[:space:]]+merge([[:space:]]|\$)"; then
	pr=$(echo "$command" | sed -nE 's/.*gh[[:space:]]+pr[[:space:]]+merge[[:space:]]+([0-9]+).*/\1/p' | head -n 1)
	base=$(gh pr view ${pr:+"$pr"} --json baseRefName --jq .baseRefName 2>/dev/null)
	case "$base" in
		main) ask "This merges a PR into main." ;;
		"") ask "Could not tell which branch this PR merges into." ;;
	esac
fi

echo "$command" | grep -Eq "${start}git[[:space:]]+([^;&|]*[[:space:]])?push[[:space:]]([^;&|]*[[:space:]:])?main([[:space:]]|\$)" &&
	ask "This pushes to the main branch."

echo "$command" | grep -Eq "${start}git[[:space:]]+([^;&|]*[[:space:]])?(commit|merge|push)([[:space:]]|\$)" || exit 0
[ "$(git branch --show-current)" = "main" ] || exit 0
ask "This changes the main branch. Allow only if you meant to skip a PR."
