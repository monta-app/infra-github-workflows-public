#!/usr/bin/env bash
set -euo pipefail

: "${BASE_REF:?BASE_REF is required}"
: "${NAMING_PATTERN:?NAMING_PATTERN is required}"
MIGRATION_PATHS="${MIGRATION_PATHS:-}"

if [ "$(git rev-parse --is-shallow-repository)" = "true" ]; then
    echo "Repository is shallow, unshallowing to get a usable merge base..."
    git fetch --unshallow --quiet
fi

if ! git rev-parse --verify --quiet "origin/$BASE_REF" >/dev/null; then
    git fetch origin "$BASE_REF" --quiet
fi
base="origin/$BASE_REF"
merge_base=$(git merge-base HEAD "$base")

versions() { sed -E 's|.*/||; s|^[BV]||; s|__.*$||'; }

versioned() { grep -E '(^|/)[BV][0-9][^/]*\.sql$' || true; }

discover_in_worktree() {
    find . -type d -name migration \
        -path '*/src/main/resources/*' \
        -not -path '*/build/*' \
        -not -path '*/.*/*' 2>/dev/null |
        while read -r dir; do
            if find "$dir" -type f -name '*.sql' -print -quit 2>/dev/null | grep -q .; then
                printf '%s\n' "${dir#./}"
            fi
        done || true
}

discover_in_base() {
    git ls-tree -r --name-only "$base" |
        grep -E '(^|/)src/main/resources/(.*/)?migration/.*\.sql$' |
        while read -r file; do
            printf '%s\n' "${file%%/migration/*}/migration"
        done || true
}

if [ -z "${MIGRATION_PATHS//[[:space:]]/}" ]; then
    MIGRATION_PATHS=$(
        {
            discover_in_worktree
            discover_in_base
        } | sort -u
    )
    echo "Auto-discovered migration roots:"
    if [ -n "$MIGRATION_PATHS" ]; then
        while IFS= read -r discovered; do echo "  $discovered"; done <<<"$MIGRATION_PATHS"
    else
        echo "  (none)"
    fi
    echo
fi

errors=0
checked=0

check_root() {
    local migrations="$1"

    if [ -z "$(git ls-tree -r --name-only "$base" -- "$migrations")" ] &&
        [ ! -d "$migrations" ]; then
        echo "  no such path on $base or in the working tree — skipping"
        return 0
    fi
    checked=$((checked + 1))

    local base_max
    base_max=$(
        git ls-tree -r --name-only "$base" -- "$migrations" |
            versioned | versions | sort -V | tail -1
    )
    echo "  newest migration on $base: ${base_max:-<none>}"

    local file name version newest
    while read -r file; do
        [ -n "$file" ] || continue
        echo "::error file=$file::$file is an existing migration -- editing, renaming or deleting it breaks Flyway checksum validation everywhere it already ran. Add a new migration instead."
        errors=$((errors + 1))
    done < <(git diff --name-only --diff-filter=MRD "$merge_base" HEAD -- "$migrations" | grep -E '\.sql$' || true)

    while read -r file; do
        [ -n "$file" ] || continue
        name=$(basename "$file")

        if ! printf '%s' "$name" | grep -qE "$NAMING_PATTERN"; then
            echo "::error file=$file::Bad migration name '$name' -- must match $NAMING_PATTERN"
            errors=$((errors + 1))
            continue
        fi

        version=$(printf '%s' "$name" | versions)
        newest=$(printf '%s\n%s\n' "$version" "$base_max" | sort -V | tail -1)

        if [ -n "$base_max" ] && { [ "$version" = "$base_max" ] || [ "$newest" != "$version" ]; }; then
            echo "::error file=$file::Migration $version does not sort after $base_max, the newest migration already on $BASE_REF. Rebase and rename it to a timestamp after that one."
            errors=$((errors + 1))
        else
            echo "  OK: $name sorts after ${base_max:-<none>}"
        fi
    done < <(git diff --name-only --diff-filter=A "$merge_base" HEAD -- "$migrations" | grep -E '\.sql$' || true)
}

while IFS= read -r root; do
    root="${root#"${root%%[![:space:]]*}"}"
    root="${root%"${root##*[![:space:]]}"}"
    [ -n "$root" ] || continue
    echo "::group::$root"
    check_root "$root"
    echo "::endgroup::"
done <<<"$MIGRATION_PATHS"

if [ "$errors" -gt 0 ]; then
    echo "FAILED: $errors migration problem(s)."
    exit 1
fi
if [ "$checked" -eq 0 ]; then
    echo "No migration roots found — nothing to check."
    exit 0
fi
echo "OK: migrations in $checked root(s) are ordered after $BASE_REF."
