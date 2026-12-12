#!/usr/bin/env bash
set -uo pipefail

if [[ "${EVENT_NAME:-}" != pull_request* ]]; then
  echo "No pull request on a ${EVENT_NAME:-unknown} event: nothing to check."
  exit 0
fi

title="${PR_TITLE:-}"
author="${PR_AUTHOR:-}"

types='build|bugfix|chore|ci|deps|docs|feat|feature|fix|hotfix|ignore|perf|refactor|release|revert|style|task|test'
conventional="^(\[(develop|development|staging)] )?(${types})(\([^()]+\))?!?: .+"
github_revert='^Revert ".+"$'
lokalise='^Lokalise: Translations update'

if [[ ! "$title" =~ $conventional && ! "$title" =~ $github_revert && ! "$title" =~ $lokalise ]]; then
  echo "::error title=PR title::'$title' must be a Conventional Commit, type(optional-scope): description [JIRA-123], e.g. 'feat(hub): add the site map [WEB-123]'. Types: ${types//|/, }."
  exit 1
fi

case "$author" in
  'renovate[bot]' | 'monta-renovate[bot]' | 'dependabot[bot]' | 'monta-app-bot[bot]')
    echo "PR title is a Conventional Commit; $author is a bot, so no Jira key is needed."
    exit 0
    ;;
esac

checked="$title"
while [[ "$checked" =~ $github_revert ]]; do
  checked="${checked#Revert \"}"
  checked="${checked%\"}"
done

jira='\[([A-Z][A-Z0-9_]+-[0-9]+|NOJIRA|NO-JIRA)][[:space:]]*$'
if [[ ! "$checked" =~ $jira ]]; then
  echo "::error title=PR title::'$title' must end with its Jira key in square brackets, e.g. [WEB-123], or [NOJIRA] when there is no ticket. The GitHub for Jira app links the pull request to its issue from the key in the title."
  exit 1
fi

echo "PR title is valid: ${BASH_REMATCH[1]}."
