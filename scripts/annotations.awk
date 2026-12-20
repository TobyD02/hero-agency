# Reports named functions missing `---@param` or `---@return` annotations (LuaLS cannot require them).
# Assumes a function's closing `end` sits at the same indentation as its `function` line.
# Parameters starting with `_` are unused by convention and need no annotation.

function report(line, what) {
	printf "%s:%d: [missing-annotation] %s\n", FILENAME, line, what
}

FNR == 1 { doc = ""; open = 0 }

/^[ \t]*---/ { doc = doc "\n" $0; next }

/^[ \t]*(local[ \t]+)?function[ \t]/ {
	params = $0
	sub(/^[^(]*\(/, "", params)
	sub(/\).*/, "", params)
	count = split(params, names, /[ \t]*,[ \t]*/)
	for (i = 1; i <= count; i++) {
		name = names[i]
		if (name == "" || name ~ /^_/) continue
		if (name == "...") name = "[.][.][.]"
		if (doc !~ ("@param[ \t]+" name "[? \t]")) report(FNR, "no @param for " names[i])
	}
	if ($0 !~ /[ \t]end[ \t]*$/) {
		match($0, /^[ \t]*/)
		open = 1; indent = substr($0, 1, RLENGTH); start = FNR; documented = (doc ~ /@return/)
	}
	doc = ""
	next
}

open && !documented && /(^|[ \t])return[ \t]+[^ \t]/ && !/return[ \t]+end/ {
	report(start, "returns a value but has no @return")
	documented = 1
}

open && $0 == indent "end" { open = 0 }

{ doc = "" }
