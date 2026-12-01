---
name: patch-docker-cve
description: Fix a Snyk container scan failure that blocks the deploy because an Alpine package in the Dockerfile image has a CVE. Pins the fixed version in PROD_PACKAGES (or EXTRA_PACKAGES), removes stale pins, and opens a draft PR labelled "deploy". Use when Snyk blocks a build, or on "vulnerable package in Dockerfile".
argument-hint: "[<package> <fixed-version> | pasted Snyk output]"
disable-model-invocation: true
---

# Patch a Docker image CVE found by Snyk

The `snyk scan` step of the `build` job in `.github/workflows/build_and_deploy.yml` runs
`snyk container test ... --fail-on=all`, so any fixable CVE in the image blocks the deploy.
The fix is a small `Dockerfile` change plus a PR labelled `deploy`
(reference: PR #9540, "Patch Busybox library in Docker image").

Follow the repository rules in `AGENTS.md` (draft PR, AI co-author trailer, no `--no-verify`).
Snyk cannot practically run locally (it needs a token and a full image build), so work from the
CI output.

## 1. Find the vulnerable package(s) and fixed version(s)

- If `$ARGUMENTS` has `<package> <fixed-version>` (e.g. `busybox 1.37.0-r32`) or pasted Snyk
  output, use that.
- Otherwise read the latest failed run:

  ```bash
  gh run list --workflow "Build and deploy" --status failure -L 5 --json databaseId,headBranch,createdAt,url
  gh run view <id> --log-failed | grep -iE "vulnerability found in|Fixed in|Introduced through"
  ```

  Confirm with the user which run to use if several look relevant. Collect every package
  flagged, not only the first.
- If Snyk reports no fixed version, stop and tell the user: there is nothing to pin.

## 2. Check what Alpine currently ships

1. Read the Alpine release from the `FROM ruby:<ruby>-alpine<X.Y>` line in `Dockerfile`.
2. Download the package indexes into the scratchpad directory (not the repo) and extract them:

   ```bash
   for repo in main community; do
     curl -fsSL "https://dl-cdn.alpinelinux.org/alpine/v<X.Y>/$repo/x86_64/APKINDEX.tar.gz" -o "$SCRATCH/$repo.tar.gz"
     tar -xzf "$SCRATCH/$repo.tar.gz" -C "$SCRATCH" -O APKINDEX > "$SCRATCH/$repo.index"
   done
   ```

   In an index, each record has `P:<name>` and `V:<version>` lines, separated by blank lines.
3. Look up the current version of each flagged package and of every package named in
   `PROD_PACKAGES` and `EXTRA_PACKAGES`.
4. If the fixed version is **not** in the index yet, stop and tell the user. Pinning a version
   that does not exist breaks `apk add` and the build.
5. Compare versions with `sort -V` on `<version>-r<n>`. Mention any doubtful comparison to the
   user instead of guessing.

## 3. Edit the `Dockerfile` (only the `EXTRA_PACKAGES` and `PROD_PACKAGES` `ARG` lines)

- `EXTRA_PACKAGES` is for packages we need beyond the base image; `PROD_PACKAGES` is for
  security patches to packages that ship with the base image.
- **Flagged package:**
  - Already listed in `EXTRA_PACKAGES` → set `name=<fixed>` there.
  - Otherwise → add or replace `name=<fixed>` in `PROD_PACKAGES`.
- **Stale pins in `PROD_PACKAGES`:** remove any other entry whose current Alpine version is
  greater than or equal to its pin. The base image (and `apk -U upgrade`) already provides it.
- **Stale pins in `EXTRA_PACKAGES`:** for any other pinned entry whose current Alpine version
  is greater than or equal to its pin, drop only the `=version` and **keep the package name**,
  because these packages must still be installed.
- Keep the space-separated format and both `ARG` lines, even if `PROD_PACKAGES` becomes `""`.
- Leave everything else in the file alone.

## 4. Branch, commit and open the PR

1. Branch off up-to-date `main`: `patch-<package>-library-in-docker-image`
   (if the current branch is already that and clean, keep it).
2. Commit with a short sentence-case subject, e.g. `Patch Busybox library in Docker image`.
   The body lists the pins removed or unpinned. End with the trailer from the session's
   attribution reminder (e.g. `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`).
3. Push the branch, then open a **draft** PR with the `deploy` label (without it the build job
   does not run on PRs):

   ```bash
   gh pr create --draft --label deploy \
     --title "Patch <Package> library in Docker image" \
     --body-file "$SCRATCH/pr_body.md"
   ```

   Body: `Vulnerable version updated to <fixed>`, a short list of removed or unpinned packages,
   the failed run URL if one was used, then the Data & Schema checklist copied from
   `.github/pull_request_template.md` with every box unchecked (no data or schema change).
   End with the PR attribution line from the session's attribution reminder.
4. Do not mark the PR ready and do not merge it.

## 5. Report

Give the PR URL and a summary of what was pinned, removed and unpinned. Offer to watch the
build with `gh pr checks <number> --watch` to confirm the `snyk scan` step now passes. Suggest
the user add a screenshot of the passing Snyk step to the PR description, as in #9540.
