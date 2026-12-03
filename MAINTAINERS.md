# Maintainer guide

## Publishing Hibernate projects

Use the [release command form](https://github.com/hibernate/.github/issues/new?template=release-command.yml) to run a release, a dry run, or a snapshot. You need **Triage** or higher on `hibernate/.github` to open the issue and **Maintain** or **Admin** on the project you select.

Choose the project and its branch (`main` or a numbered series such as `7.3`). The form explains when to supply the release version. Stable releases advance the patch number for the next development snapshot. Alpha, Beta, and CR releases keep the same version numbers. Leave the default title in place. The workflow renames the issue when it accepts the command. Submitting the issue starts the selected operation immediately. Choose **Release dry run** to preview a release.

Once accepted, the issue shows the selected commit and a link to the run. Editing the issue cannot change an accepted command. A successful run closes the issue.

If a release stops because the branch advanced before the branch and tag were pushed, submit a new command for the new tip. That check happens before publication to Maven Central, GitHub Releases, or the documentation site. A manual snapshot can still publish the selected commit after the branch advances.

If a release fails after the tag was pushed, treat it as a partial release and investigate before retrying. Keep the tag. Check the failed step and verify the state of each configured destination, including the documentation site, GitHub Releases, Maven Central (including staged deployments), and the Gradle Plugin Portal where applicable. A job can fail after a destination has accepted its upload.

Use **Re-run failed jobs** only after confirming that the failed jobs can safely repeat any steps that already completed. This requires write access to `hibernate/.github` and Maintain or Admin on the project. The main publish job also requires the branch tip and tag to match the prepared release exactly after the push. If the branch has advanced, deleting the tag will still leave the retry blocked. If a replay is unsafe or blocked, use the run logs and destination state to finish or repair the incomplete publication manually.

### Scheduled publishing

Scheduled releases and snapshots build the branch tip when their build starts. For projects with snapshot publishing enabled, nightly discovery selects `main` and numbered series branches whose latest commit is less than 24 hours old. You can request a snapshot manually regardless of commit age.

When cutting a numbered series branch, add its JDK to the [shared project configuration](actions/resolve-ci-config/config.yml) on `hibernate/.github`’s `main` branch. For a project already on the nightly snapshot schedule, this is the only per-branch setup. To opt the branch into scheduled releases, also add it to the project’s `settings.release.scheduled-branches` list there. Each job that resolves publishing settings reads the current config from `main`, including on a retry.

### Website deployments

Push to `production` or `staging` in `hibernate/hibernate.org` or `hibernate/in.relation.to` to deploy that branch. Follow the **Deploy site** run in the site repository. The **Refresh website members** workflow in `hibernate/.github` checks organization membership every Saturday. When the public list changes, its commit triggers a production deployment of hibernate.org.

### Publisher App branch access

When onboarding a release repository, add it to the [publisher App installation](https://github.com/organizations/hibernate/settings/apps/hibernate-github-repo-publisher/installations). Installation grants repository access. A separate ruleset exemption lets the App push release commits directly to a protected branch.

Authenticate `gh` with repository Administration write access and run [`./admin/scripts/release-github-app-rule-bypass.sh`](admin/scripts/release-github-app-rule-bypass.sh) to preview the rulesets that can block the publisher App. The script requires `jq` and Mike Farah’s `yq` v4. Run it again with `--apply` to grant the exemptions. Repeat when adding a release repository or changing its rulesets.

GitHub’s **Exempt** mode applies to every branch and rule covered by the ruleset and skips bypass logging. The script inspects active repository-level branch rulesets across all branches. Manage classic protections and organization rulesets separately.

## Workflow and action reference

### Workflows

| Workflow | Purpose |
| --- | --- |
| [actionlint](.github/workflows/actionlint.yml) | Lints GitHub Actions workflows when a pull request changes them. |
| [ci-reporting](.github/workflows/ci-reporting.yml) | Processes completed CI runs, publishes configured build scans and Sonar analysis, and deploys documentation previews. |
| [pr-cleanup](.github/workflows/pr-cleanup.yml) | Removes a closed pull request’s documentation preview and updates its preview comment. |
| [reproducible-build-check](.github/workflows/reproducible-build-check.yml) | Builds the same revision twice and compares the artifacts for reproducibility. |
| [release-command](.github/workflows/release-command.yml) | Checks the issue author’s project role, starts the chosen operation, and reports the result on the issue. |
| [release-schedule-dispatch](.github/workflows/release-schedule-dispatch.yml) | Starts a release run for each branch opted into the project’s release schedule. |
| [release](.github/workflows/release.yml) | Prepares a project release and runs its configured publishing steps, including dry runs. |
| [release-plugin](.github/workflows/release-plugin.yml) | Validates or publishes a project’s Gradle plugin from the prepared release tag. |
| [snapshot-schedule-dispatch](.github/workflows/snapshot-schedule-dispatch.yml) | Finds recently updated branches for nightly snapshot runs. |
| [snapshot](.github/workflows/snapshot.yml) | Builds and verifies snapshot artifacts, then uploads them to Maven Central. |
| [website-deploy](.github/workflows/website-deploy.yml) | Builds and deploys the staging or production version of hibernate.org or in.relation.to. |
| [website-members](.github/workflows/website-members.yml) | Refreshes hibernate.org’s public membership list weekly and commits changes for deployment. |

### Actions

| Action | Purpose |
| --- | --- |
| [build-docs-preview](actions/build-docs-preview/action.yml) | Detects documentation changes and uploads the built preview for CI reporting to deploy. |
| [check-publishing-permissions](actions/check-publishing-permissions/action.yml) | Checks that the requester and anyone retrying a publication have the required role on the target project. |
| [determine-pr-info](actions/determine-pr-info/action.yml) | Identifies the pull request, branches, and commit associated with a workflow run, including runs from forks. |
| [resolve-ci-config](actions/resolve-ci-config/action.yml) | Resolves a repository’s CI and publishing settings with its branch-specific overrides. |
| [upsert-pr-comment](actions/upsert-pr-comment/action.yml) | Creates or updates a pull request comment using a hidden marker to find the previous comment. |
