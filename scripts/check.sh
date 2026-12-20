#!/bin/sh
# Runs LuaLS over the project. Prints one line unless there are problems.
# Problems in lib/ (third-party code) are ignored.
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT

lua-language-server --check "$PWD" --configpath="$PWD/.luarc.json" --checklevel=Hint \
	--logpath="$tmp/log" --check_format=json --check_out_path="$tmp/out.json" >"$tmp/stdout" 2>&1

# The report file is only written when LuaLS finds problems.
if [ ! -f "$tmp/out.json" ] && ! grep -q "no problems found" "$tmp/stdout"; then
	cat "$tmp/stdout"
	echo "check: lua-language-server failed"
	exit 1
fi
[ -f "$tmp/out.json" ] || echo '{}' >"$tmp/out.json"

problems=$(jq -r --arg root "$PWD/" '
	to_entries[]
	| (.key | sub("^file://"; "") | sub($root; "")) as $file
	| select($file | startswith("lib/") | not)
	| .value[]
	| "\($file):\(.range.start.line + 1): [\(.code)] \(.message | split("\n")[0])"
' "$tmp/out.json") || exit 1

missing=$(find . -name '*.lua' -not -path './lib/*' -not -path './lua_modules/*' -exec awk -f scripts/annotations.awk {} + | sed 's|^\./||') || exit 1
# Scripted edits to CLAUDE.md have cut whole sections out of it before.
lost=$(for section in Commands Layout Rules Sessions 'Technical debt' Git Now; do
	grep -qx "## $section" CLAUDE.md || echo "CLAUDE.md: section '$section' is missing"
done)
problems=$(printf '%s\n%s\n%s\n' "$problems" "$missing" "$lost" | sed '/^$/d')

if [ -z "$problems" ]; then
	echo "check: ok"
	exit 0
fi

echo "$problems"
exit 1
