#!/usr/bin/env bash
# GIT-GUARD-01 (2026-12-15): no staged file over 1 MB unless it is an LFS pointer or allow-listed.
# Law: brain-os docs/DATA-ARCHITECTURE.md §5.3. Canonical copy: brain-os ops/githooks/size-guard.sh;
# ops/githooks/install.sh copies it into every repo's .githooks/ and wires it into pre-commit.
# The size checked is the STAGED blob, so an LFS-tracked file (a ~130 byte pointer) passes by itself.
limit=${GIT_SIZE_LIMIT_BYTES:-1048576}
allow="$(git rev-parse --show-toplevel)/.githooks/size-allow"
bad=0
while IFS= read -r -d '' f; do
	size=$(git cat-file -s ":$f" 2>/dev/null) || continue
	[ "$size" -le "$limit" ] && continue
	if [ -f "$allow" ]; then
		ok=0
		while IFS= read -r pat; do
			case "$pat" in ''|'#'*) continue ;; esac
			# shellcheck disable=SC2254
			case "$f" in $pat) ok=1; break ;; esac
		done < "$allow"
		[ "$ok" = 1 ] && continue
	fi
	echo "size-guard: $f is $((size / 1024)) KB staged (limit $((limit / 1024)) KB)." >&2
	bad=1
done < <(git diff --cached --name-only --diff-filter=AM -z)
if [ "$bad" = 1 ]; then
	cat >&2 <<'EOF'
size-guard: refused. Git keeps every version of a binary forever, and GitHub refuses files over 100 MB.
  Generated (render, screenshot, cache, export)? Add it to .gitignore and name the command that rebuilds it.
  Irreplaceable media (upload, take, footage)? Keep it out of git: it belongs in a backup stream (stream V).
  A real exception (a font, a LUT)? Add a glob line to .githooks/size-allow and commit that file.
  Unstage with: git restore --staged <file>
EOF
	exit 1
fi
exit 0
