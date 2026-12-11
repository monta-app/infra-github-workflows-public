# infra-github-workflows-public

Reusable GitHub Actions workflows and actions for Monta's public repositories. Every workflow runs on GitHub-hosted runners (`ubuntu-24.04-arm`) unless the caller passes a `runner` input.

## Workflows

| Workflow | What it does | Inputs | Secrets |
|---|---|---|---|
| `workflow-comment-check.yml` | Fails a pull request that adds a full-line comment to a workflow or action | `runner` | none |
| `zizmor.yml` | Audits the caller's workflows with zizmor, using this repository's policy | `runner` | none |
| `gradle-dependency-submission.yml` | Submits a Gradle build's resolved dependencies to GitHub's dependency graph, on the default branch only | `runner`, `java-version`, `build-root-directory`, `best-effort`, `dependency-development-configurations`, `s3-cache-bucket` | `GHL_USERNAME`, `GHL_PASSWORD`, `GH_ACTION_ACCESS_KEY_ID`, `GH_ACTION_SECRET_ACCESS_KEY` (all optional) |
| `publish-tech-docs.yml` | Builds the repository's TechDocs site and publishes it to S3 | `runner`, `storage-name` (required) | `TECHDOCS_AWS_ACCESS_KEY_ID`, `TECHDOCS_AWS_SECRET_ACCESS_KEY` |
| `pull-request-kotlin.yml` | PR title check, Flyway migration order, ktlint, and tests with Kover coverage | `runner`, `java-version`, `gradle-module`, `kover-report-path`, `test-timeout-minutes`, `skip-code-coverage-on-pr`, `gradle-args`, `skip-pr-title-check`, `migration-naming-pattern` | `GHL_USERNAME`, `GHL_PASSWORD` |

## Usage

```yaml
name: Workflow Comment Check

on:
  pull_request:

permissions: {}

jobs:
  workflow-comment-check:
    uses: monta-app/infra-github-workflows-public/.github/workflows/workflow-comment-check.yml@main
    permissions:
      contents: read
```

```yaml
name: Pull Request

on:
  pull_request:

permissions: {}

jobs:
  test:
    name: Pull Request
    uses: monta-app/infra-github-workflows-public/.github/workflows/pull-request-kotlin.yml@main
    permissions:
      contents: read
      checks: write
      pull-requests: write
    with:
      java-version: "25"
    secrets:
      GHL_USERNAME: ${{ secrets.GHL_USERNAME }}
      GHL_PASSWORD: ${{ secrets.GHL_PASSWORD }}
```

A job that calls a reusable workflow can't grant it more than its own `permissions`: `gradle-dependency-submission.yml` needs `contents: write`, and `pull-request-kotlin.yml` needs `checks: write` and `pull-requests: write` for its test results and coverage comment.

## Actions

Each action has its own README: [workflow-comment-check](.github/actions/workflow-comment-check/README.md), [pr-title-check](.github/actions/pr-title-check/README.md), [gradle-multi-module](.github/actions/gradle-multi-module/README.md) and [check-migration-order](.github/actions/check-migration-order/README.md).
