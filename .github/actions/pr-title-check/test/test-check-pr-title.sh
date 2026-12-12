#!/usr/bin/env bash
set -uo pipefail
SCRIPT="$(cd "$(dirname "$0")/.." && pwd)/check-pr-title.sh"

pass=0; failed=0
expect() {
  local want="$1" title="$2" author="${3:-someone}" event="${4:-pull_request}" got
  if EVENT_NAME="$event" PR_TITLE="$title" PR_AUTHOR="$author" bash "$SCRIPT" > /dev/null 2>&1; then got=pass; else got=fail; fi
  if [ "$got" = "$want" ]; then pass=$((pass + 1)); else failed=$((failed + 1)); echo "FAIL: '$title' by $author on $event: want $want, got $got"; fi
}

expect pass 'feat(hub): add the site map [WEB-123]'
expect pass 'fix: crash on login [ABC-567]'
expect pass 'fix(charges): load every charge an eager load names, not the first 10 [NOJIRA]'
expect pass 'chore: rename CLAUDE.md to AGENTS.md [NOJIRA]'
expect pass 'feat(Web2-Api): add a vehicle integration [APP-123]'
expect pass 'refactor!: change the API response format [XY-78]'
expect pass 'feat(api)!: drop v1 [ABC-2194]'
expect pass 'feat(app-ui): add a dashboard (WEB-1) [WEB-123]'
expect pass 'fix: trailing space [WEB-123]  '
expect pass '[staging] fix: update the database timeout [OPS-9]'
expect pass 'chore(deps-dev): bump cross-spawn [NOJIRA]'
expect pass 'feat(api16): brand flag [ABCDEF-3433]'
expect pass 'perf(api_1.6): faster lookups [A2-1]'
expect pass 'fix(flag): clear a blank link [NO-JIRA]'

for t in build bugfix chore ci deps docs feat feature fix hotfix ignore perf refactor release revert style task test; do
  expect pass "$t: something [NOJIRA]"
done

expect pass 'Revert "feat(hub): add the site map [WEB-123]"'
expect pass 'Revert "Revert "fix: x [WEB-1]""'
expect fail 'Revert "feat(hub): add the site map"'

expect fail 'feat(hub): add the site map'
expect fail 'feat(app-ui): add a dashboard (WEB-123)'
expect fail 'feat: [WEB-123] key not at the end'
expect fail 'chore: clean up unused files'
expect fail 'fix: lowercase key [web-123]'
expect fail 'fix: lowercase escape [nojira]'
expect fail 'fix: lowercase escape [no-jira]'
expect fail 'fix: no brackets WEB-123'
expect fail 'fix: nojira in words only'

expect fail 'Add new feature [WEB-1]'
expect fail 'feat Add authentication [WEB-1]'
expect fail 'FEAT: add a feature [WEB-1]'
expect fail 'feat():add a feature [WEB-1]'
expect fail 'feat:add a feature [WEB-1]'
expect fail 'nonsense: whatever [WEB-1]'
expect fail ''

expect pass 'chore(deps): update actions/checkout action to v7' 'monta-renovate[bot]'
expect pass 'fix(deps): update dependency alice to v2' 'renovate[bot]'
expect pass 'chore(deps-dev): bump cross-spawn from 7.0.6 to 7.1.2' 'dependabot[bot]'
expect pass 'Lokalise: Translations update' 'monta-app-bot[bot]'
expect fail 'update everything' 'renovate[bot]'
expect fail 'feat(hub): something' 'monta-factory[bot]'

expect pass '' '' push

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
