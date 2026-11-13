#!/bin/sh
# usage: allowlist.sh <project-dir> [--apply]
#
# Prints the Bash allow rules for the project's own test, build, and read-only
# check commands, one per line, such as Bash(npm run test). It finds them from
# the stack: package.json, composer.json, go.mod, Cargo.toml, a Python,
# Ruby, Java, .NET, or Elixir project file, a Makefile, and the "full suite:"
# line of knowledge-base/operations/commands.md.
#
# Every rule is the bare command with no argument wildcard, because an argument
# can run another command (go test -exec, pytest -p). A script or target is
# skipped when any line of its body, its pre and post scripts, the scripts it
# calls, or the targets it depends on publishes, deploys, pushes, deletes, or
# fetches from the network (curl, wget, npx, and a package install or download).
# A Makefile with an include, a conditional, a variable prerequisite, or a
# recursive make is skipped, and so is a recorded command with a shell operator.
# A recorded command joined with && is split, and each part is judged alone.
#
# --apply adds the rules no list of <project-dir>/.claude/settings.local.json
# holds yet to its allow list, and prints one "+ settings.local.json allow: <rule>"
# line for each. It creates the file when it is missing, never edits ask or deny,
# keeps the file's mode, and changes nothing when the file is not valid JSON or
# its permissions.allow is not a list.
#
# Exit 0 on success, 1 when jq is missing or settings.local.json cannot take the
# rules, 2 on a bad argument.
set -eu

usage() {
	echo "usage: allowlist.sh <project-dir> [--apply]" >&2
	exit 2
}

APPLY=0
case $# in
1) ;;
2) [ "$2" = --apply ] || usage; APPLY=1 ;;
*) usage ;;
esac
[ -d "$1" ] || { echo "✗ no such directory: $1" >&2; exit 2; }

SCRIPTS=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT=$(CDPATH= cd -- "$1" && pwd)

command -v jq >/dev/null 2>&1 || { echo "✗ jq is not installed, so the allowlist cannot be read or written" >&2; exit 1; }

RISK='publish|deploy|push|release|(^|[^[:alnum:]_-])(rm|rmdir|rimraf|sudo|curl|wget|ssh|scp|git)([^[:alnum:]_-]|$)'
NET='(^|[^[:alnum:]_-])(npx|bunx|uvx|pipx|apt|apt-get|brew)([^[:alnum:]_-]|$)|(^|[^[:alnum:]_-])(npm|yarn|pnpm|bun)[[:space:]]+(ci|install|i|add|dlx|update|upgrade|up|exec|x)([^[:alnum:]_-]|$)|(^|[^[:alnum:]_-])pip3?[[:space:]]+(install|download)|-m[[:space:]]+pip([^[:alnum:]_-]|$)|(^|[^[:alnum:]_-])poetry[[:space:]]+(install|add|update)|(^|[^[:alnum:]_-])uv[[:space:]]+(sync|add|pip|tool)|(^|[^[:alnum:]_-])(bundle|gem)[[:space:]]+(install|update)|(^|[^[:alnum:]_-])go[[:space:]]+(get|install|mod[[:space:]]+download)|(^|[^[:alnum:]_-])cargo[[:space:]]+(install|fetch)|(^|[^[:alnum:]_-])composer[[:space:]]+(install|update|require)|(^|[^[:alnum:]_-])docker([[:space:]]+compose)?[[:space:]]+(pull|push|login)'

has() { [ -e "$DIR/$1" ]; }

exact() { printf 'Bash(%s)\n' "$1"; }

safe() { ! printf '%s\n' "$1" | grep -E -i -q "$RISK|$NET"; }

script_ok() {
	[ "$3" -le 6 ] || return 1
	for n in "pre$2" "$2" "post$2"; do
		body=$(jq -r --arg n "$n" '(.scripts // {})[$n] // empty | tostring' "$1" 2>/dev/null) || return 1
		[ -n "$body" ] || continue
		safe "$body" || return 1
		refs=$(printf '%s\n' "$body" | grep -oE '(npm|pnpm|yarn|bun)( run)? +[A-Za-z0-9:_-]+' | awk '{ print $NF }' | sort -u || true)
		for ref in $refs; do
			jq -e --arg n "$ref" '(.scripts // {}) | has($n)' "$1" >/dev/null 2>&1 || continue
			script_ok "$1" "$ref" $(($3 + 1)) || return 1
		done
	done
}

make_closure() {
	awk -v t="$1" '
		function strip(l) {
			while (match(l, /^[ \t]*[-@+][ \t]*/)) l = substr(l, RLENGTH + 1)
			return l
		}
		function visit(name,    n, i, parts) {
			if (name in seen) return
			seen[name] = 1
			if (!(name in known)) return
			out = out rec[name] "\n"
			n = split(pre[name], parts, /[ \t]+/)
			for (i = 1; i <= n; i++) {
				if (parts[i] == "" || parts[i] == "|") continue
				if (parts[i] ~ /[$%(*?\[]/) bad = 1
				else visit(parts[i])
			}
		}
		/^[ \t]*(-|s)?include[ \t]/ || /^(ifeq|ifneq|ifdef|ifndef)[ \t(]/ { bad = 1 }
		/^\t/ {
			if (ncur) {
				l = strip($0)
				for (k = 1; k <= ncur; k++) rec[cur[k]] = rec[cur[k]] "\n" l
			}
			next
		}
		/^[ \t]*$/ || /^#/ { next }
		{
			ncur = 0
			colon = index($0, ":")
			eq = index($0, "=")
			if (colon == 0 || (eq && eq < colon) || substr($0, colon + 1, 1) == "=" || substr($0, 1, 1) == ".") next
			head = substr($0, 1, colon - 1)
			rest = substr($0, colon + 1)
			semi = index(rest, ";")
			inline = ""
			if (semi) {
				inline = substr(rest, semi + 1)
				rest = substr(rest, 1, semi - 1)
			}
			sub(/#.*$/, "", rest)
			n = split(head, names, /[ \t]+/)
			for (i = 1; i <= n; i++) {
				if (names[i] == "") continue
				cur[++ncur] = names[i]
				known[names[i]] = 1
				pre[names[i]] = pre[names[i]] " " rest
				if (inline != "") rec[names[i]] = rec[names[i]] "\n" strip(inline)
			}
		}
		END {
			if (!(t in known)) exit 3
			visit(t)
			if (out ~ /\$[({]MAKE[)}]/ || out ~ /(^|[ \t;&|(])make([ \t]|$)/) bad = 1
			if (bad) {
				print "UNPROVABLE"
				exit 0
			}
			printf "%s", out
		}
	' "$DIR/Makefile"
}

stack() {
	if has package.json; then
		if has pnpm-lock.yaml; then pm=pnpm
		elif has yarn.lock; then pm=yarn
		elif has bun.lock || has bun.lockb; then pm=bun
		else pm=npm
		fi
		for name in test test:unit test:integration lint typecheck type-check check build; do
			jq -e --arg n "$name" '(.scripts // {}) | has($n)' "$DIR/package.json" >/dev/null 2>&1 || continue
			script_ok "$DIR/package.json" "$name" 0 || continue
			[ "$name" != test ] || exact "$pm test"
			exact "$pm run $name"
		done
	fi

	if has composer.json; then
		for name in test lint analyse phpstan check; do
			jq -e --arg n "$name" '(.scripts // {}) | has($n)' "$DIR/composer.json" >/dev/null 2>&1 || continue
			script_ok "$DIR/composer.json" "$name" 0 || continue
			exact "composer $name"
		done
	fi

	if has go.mod; then
		exact "go test ./..."
		exact "go test"
		exact "go build ./..."
		exact "go vet ./..."
	fi

	if has Cargo.toml; then
		exact "cargo test"
		exact "cargo build"
		exact "cargo check"
		exact "cargo clippy"
	fi

	if has pyproject.toml || has pytest.ini || has setup.cfg || has tox.ini || has setup.py || has requirements.txt; then
		pfx=''
		if has uv.lock; then pfx='uv run '
		elif has poetry.lock; then pfx='poetry run '
		fi
		exact "${pfx}pytest"
		exact "${pfx}python -m pytest"
		if has ruff.toml || has .ruff.toml || { has pyproject.toml && grep -q '^\[tool\.ruff' "$DIR/pyproject.toml"; }; then
			exact "${pfx}ruff check"
		fi
		if has mypy.ini || { has pyproject.toml && grep -q '^\[tool\.mypy' "$DIR/pyproject.toml"; }; then
			exact "${pfx}mypy"
		fi
	fi

	if has Gemfile; then
		if has .rspec || has spec; then exact "bundle exec rspec"; fi
		if has Rakefile || has test; then exact "bundle exec rake test"; fi
		if has .rubocop.yml; then exact "bundle exec rubocop"; fi
	fi

	if has pom.xml; then
		mvn=mvn
		has mvnw && mvn=./mvnw
		exact "$mvn test"
		exact "$mvn compile"
	fi

	if has build.gradle || has build.gradle.kts || has settings.gradle || has settings.gradle.kts; then
		gradle=gradle
		has gradlew && gradle=./gradlew
		exact "$gradle test"
		exact "$gradle build"
		exact "$gradle check"
	fi

	dotnet=0
	for f in "$DIR"/*.sln "$DIR"/*.csproj "$DIR"/*.fsproj; do
		[ -e "$f" ] && dotnet=1
	done
	if [ "$dotnet" -eq 1 ]; then
		exact "dotnet test"
		exact "dotnet build"
	fi

	if has mix.exs; then
		exact "mix test"
		exact "mix compile"
	fi

	if has Makefile; then
		for target in test lint check build; do
			closure=$(make_closure "$target") || continue
			case "$closure" in UNPROVABLE*) continue ;; esac
			safe "$closure" || continue
			exact "make $target"
		done
	fi
}

recorded_command() {
	commands="$PROJECT/knowledge-base/operations/commands.md"
	if [ -f "$commands" ]; then
		recorded=$(awk -v html_comment_filter=1 -f "$SCRIPTS/html-comment.awk" "$commands" |
			awk '/^[ \t]*full suite:/ { sub(/^[ \t]*full suite:[ \t]*/, ""); print; exit }' |
			awk '
				{
					gsub(/^[ \t]+|[ \t]+$/, "")
					if (substr($0, 1, 1) == "`") {
						value = substr($0, 2)
						end = index(value, "`")
						if (!end) exit
						$0 = substr(value, 1, end - 1)
					}
					print
				}
			')
		printf '%s\n' "$recorded" | sed 's/ && /\
/g' | while IFS= read -r part; do
			case "$part" in
			'' | *[\;\&\|\<\>\$\`\(\)\{\}\\]* | *'{{'* | *____* | *kb:unfilled*) ;;
			*)
				if safe "$part"; then exact "$part"; fi
				;;
			esac
		done
	fi
}

collect() {
	for DIR in "$PROJECT" "$PROJECT"/*/ "$PROJECT"/apps/*/ "$PROJECT"/packages/*/ "$PROJECT"/services/*/; do
		DIR=${DIR%/}
		[ -d "$DIR" ] || continue
		case "${DIR##*/}" in
		node_modules | vendor | .*) continue ;;
		esac
		stack
	done
	recorded_command
}

RULES=$(collect | awk '!seen[$0]++')

if [ "$APPLY" -eq 0 ]; then
	[ -z "$RULES" ] || printf '%s\n' "$RULES"
	exit 0
fi

[ -n "$RULES" ] || exit 0

LOCAL="$PROJECT/.claude/settings.local.json"
if [ -f "$LOCAL" ]; then
	jq -e 'type == "object"' "$LOCAL" >/dev/null 2>&1 || { echo "✗ .claude/settings.local.json is not valid JSON, so no rule was added to it" >&2; exit 1; }
	jq -e '(.permissions // {}) | type == "object" and ((.allow // []) | type == "array")' "$LOCAL" >/dev/null 2>&1 \
		|| { echo "✗ .claude/settings.local.json holds a permissions value that is not an object or a permissions.allow that is not a list, so no rule was added to it" >&2; exit 1; }
	base=$(cat "$LOCAL")
else
	base='{}'
fi

ADD=$(printf '%s\n' "$RULES" | jq -R . | jq -s .)
NEW=$(printf '%s\n' "$base" | jq -r --argjson add "$ADD" '
	[.permissions[]?[]?] as $have
	| $add[] | select(. as $r | $have | any(. == $r) | not)')
[ -n "$NEW" ] || exit 0

mkdir -p "$PROJECT/.claude"
TMPFILE="$LOCAL.tmp"
trap 'rm -f "$TMPFILE"' EXIT HUP INT TERM
if [ -f "$LOCAL" ]; then cp -p "$LOCAL" "$TMPFILE"; fi
if ! printf '%s\n' "$base" | jq --argjson add "$ADD" '
	[.permissions[]?[]?] as $have
	| ($add | map(select(. as $r | $have | any(. == $r) | not))) as $new
	| .permissions.allow = ((.permissions.allow // []) + $new)' > "$TMPFILE"; then
	echo "✗ jq could not add the rules to .claude/settings.local.json, so nothing was changed" >&2
	exit 1
fi
mv "$TMPFILE" "$LOCAL"
printf '%s\n' "$NEW" | while IFS= read -r rule; do
	echo "+ settings.local.json allow: $rule"
done
