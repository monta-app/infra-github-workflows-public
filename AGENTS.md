# infra-github-workflows-public

This repository is public. It holds the reusable workflows and actions that Monta's public repositories call, since a public repository can't call a workflow in a private one.

## Rules

1. Nothing internal goes in this repository: no internal or VPN hostnames, in-cluster service names, self-hosted runner labels, bucket names, account IDs, Slack channel IDs, links to internal tools, or secret values. A value a private caller needs is an input, and `monta-app/github-workflows` passes it in from its wrapper.
2. Every workflow defaults to GitHub-hosted runners (`ubuntu-24.04-arm`) and takes a `runner` input.
3. Job names are what callers' rulesets require (`Setup`, `Lint`, `Test with code coverage`, `Check Migration Order`, `Workflow Comment Check`): don't rename a job without changing those rulesets first.
4. No full-line comments in workflows or actions; the Workflow Comment Check fails them. Put the reason in the commit message or pull request description.
5. Third-party actions are pinned to a full commit SHA with the version as a trailing comment; monta-app's own are called at `@main`.

## Checks

```bash
actionlint
shellcheck .github/actions/*/*.sh .github/actions/*/test/*.sh
uvx zizmor --offline --config .github/zizmor.yml .github
bash .github/actions/pr-title-check/test/test-check-pr-title.sh
bash .github/actions/workflow-comment-check/test/test-check-workflow-comments.sh
```
