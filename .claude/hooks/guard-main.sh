#!/bin/sh
# Claude Code PreToolUse hook: asks the user before git changes `main`.
command=$(jq -r '.tool_input.command // empty')

echo "$command" | grep -Eq '(^|[;&|][[:space:]]*)git[[:space:]]+([^;&|]*[[:space:]])?(commit|merge|push)([[:space:]]|$)' || exit 0
[ "$(git -C "$CLAUDE_PROJECT_DIR" branch --show-current)" = "main" ] || exit 0

jq -n '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask",
	permissionDecisionReason: "This changes the main branch. Allow only if you meant to skip a PR."}}'
