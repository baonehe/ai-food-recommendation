#!/bin/sh
set -eu

[ $# -eq 2 ] || { echo "usage: continuous-approval.sh <project-dir> <task-name>" >&2; exit 2; }

case "$2" in
	*/*|*..*) echo "task name must not contain '/' or '..': $2" >&2; exit 2 ;;
esac

PROJECT=$(CDPATH= cd -- "$1" && pwd)
TASK=$2
MAPS="$PROJECT/knowledge-base/maps"

linked() {
	awk -v t="$TASK" '
		{
			s = $0; off = 0
			while ((i = index(substr(s, off + 1), t)) > 0) {
				at = off + i
				pre = at > 1 ? substr(s, at - 1, 1) : ""
				post = substr(s, at + length(t), 1)
				if (pre !~ /[A-Za-z0-9_-]/ && post !~ /[A-Za-z0-9_-]/) { found = 1; exit }
				off = at
			}
		}
		END { exit !found }
	' "$1"
}

budget() {
	awk '
		/^## / { decided = ($0 ~ /^## Decided[ \t]*$/); next }
		decided && /Continuous run approved/ && match($0, /Budget: [1-9][0-9]* tasks?/) {
			n = substr($0, RSTART + 8, RLENGTH - 8)
			sub(/[ \t].*$/, "", n)
			print n
			exit
		}
	' "$1"
}

seen=""
linked_map=""
for map in "$MAPS"/*.md; do
	[ -f "$map" ] || continue
	seen=1
	linked "$map" || continue
	linked_map=$map
	n=$(budget "$map")
	if [ -n "$n" ]; then
		printf '%s\t%s\n' "${map#"$PROJECT"/}" "$n"
		exit 0
	fi
done

if [ -z "$seen" ]; then
	echo "no map in knowledge-base/maps/ holds a continuous run approval: run /baozi-roadmap"
elif [ -z "$linked_map" ]; then
	echo "no map in knowledge-base/maps/ links the task $TASK"
else
	echo "${linked_map#"$PROJECT"/} links the task but has no continuous approval line under ## Decided with a budget of 1 or more tasks"
fi
exit 1
