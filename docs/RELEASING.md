# Releasing MatteUI

MatteUI is packaged with the [BigWigs packager](https://github.com/BigWigsMods/packager)
(`release.sh`). Pushing a `v*` tag runs `.github/workflows/release.yml`, which builds
`MatteUI-<tag>-forever.zip` (the packager appends the non-retail game type), uploads it to CurseForge and attaches it to a GitHub release.

## Nightly releases

`.github/workflows/nightly.yml` checks `main` every day at **06:30 UTC**
(00:30 US Central standard time, 01:30 daylight time). It can also be run manually
with **Run workflow** in GitHub Actions. GitHub may delay scheduled runs.

The workflow compares `main` with the most recently published GitHub release
containing a zip, including stable and nightly releases. If the commit is unchanged,
it does nothing. Otherwise it runs syntax checks and tests, creates a
`nightly-YYYYMMDD-alpha-<commit>` tag, and publishes an **alpha** to CurseForge and
a GitHub prerelease. These tags do not trigger the separate `v*` release workflow.
Nightly and tagged release jobs are serialized.

A tag alone does not count as a successful release, so failed uploads are retried
on the next run. The GitHub release zip is the completion marker; CurseForge must
succeed before the packager uploads to GitHub. If the last release is not an
ancestor of `main`, the workflow fails rather than guessing after a history rewrite.
The existing `CF_API_KEY` secret and workflow write permissions are required.
This workflow takes effect after it is merged into the repository's default branch.

## How versioning works

- The TOC contains `## Version: @project-version@`. The packager replaces the token
  with the tag name (for example `v0.1.0`) in the packaged TOC. Untagged builds use
  the short commit hash.
- In a development checkout (for example after `scripts/install.sh`) the token is
  left as-is, so WoW's addon list shows `@project-version@`. That is expected.
- Tags decide the CurseForge release type: `v1.2.3` is a release, a tag containing
  `beta` (e.g. `v1.2.3-beta1`) is a beta, and one containing `alpha` is an alpha.
  While in-game behavior on WoW Forever is unverified, consider `-beta`/`-alpha` tags.
- `.pkgmeta` flattens the `MatteUI/` folder into the zip root, excludes development
  files (tests, scripts, docs, workflows, README, workspace file) and uses
  `CHANGELOG.md` as the manual changelog (Markdown) on CurseForge and GitHub.

## Game version (WoW Forever)

The TOC targets the WoW Forever client with `## Interface: 16001`. The packager
recognizes any `16xxx` interface as the `forever` game type (CurseForge game version
type `88568`) and converts `16001` to the game version `1.60.1`. If CurseForge has no
exact `1.60.1` entry it falls back to the nearest lower or newest Forever version and
prints a warning in the build log; it does not fail the release.

Things to check before the first release:

1. When creating the CurseForge project, make sure WoW Forever is offered as a game
   version for uploads. If CurseForge does not list a Forever version at all, the
   upload is skipped ("Skipping upload to CurseForge") while the GitHub release still
   happens.
2. To force a specific game version, pass it to the packager in
   `.github/workflows/release.yml`:

   ```yaml
   - name: Package and release
     uses: BigWigsMods/packager@v2
     with:
       args: -g 1.60.1
   ```

   `-g forever` selects the game type and takes the version from the TOC. A literal
   version (or comma-separated list) overrides detection entirely.
3. After a client patch, update `## Interface:` (check it in game with
   `/run print(GetBuildInfo())`; it is the fourth value).

## One-time setup

1. **Create the CurseForge project** at <https://authors.curseforge.com/> (game: World
   of Warcraft; a category such as "HUDs" or "Action Bars" fits). Paste
   `docs/curseforge.md` as the description and upload `docs/icon.png` as the
   project avatar. `.pkgmeta` declares LibSharedMedia-3.0
   (`libsharedmedia-3-0`) as an optional dependency, which the packager sets on each
   uploaded file.
2. **Add the project ID to the TOC.** It is shown in the "About Project" box on the
   CurseForge page. Add this line to `MatteUI/MatteUI.toc` below `## X-Website:`:

   ```toc
   ## X-Curse-Project-ID: 123456
   ```

   Without it the packager builds the zip and creates the GitHub release but skips
   the CurseForge upload. (Alternatively pass `-p 123456` in the workflow `args`.)
3. **Create a CurseForge API token** at
   <https://authors.curseforge.com/account/api-tokens> and add it to the GitHub
   repository as an Actions secret named `CF_API_KEY`
   (Settings → Secrets and variables → Actions → New repository secret).
4. **Allow the workflow to create releases.** The workflow requests
   `contents: write`; if the repository or organization restricts the
   `GITHUB_TOKEN` to read-only, enable read and write permissions under
   Settings → Actions → General → Workflow permissions. The token is passed to the
   packager as `GITHUB_OAUTH` and needs no manual secret.

The packager also accepts the newer variable names `CF_API_TOKEN` and `GH_API_TOKEN`;
the workflow uses `CF_API_KEY` and `GITHUB_OAUTH`, which it still supports.

## Release steps

1. Make sure `main` is green: syntax checks and tests (`for f in MatteUI/*.lua; do
   luac5.1 -p "$f"; done`, `lua5.1 tests/<name>_test.lua` for every test, and
   `./tests/install_test.sh`). The CI workflow runs the same checks.
2. Update `CHANGELOG.md`: move the entries under `[Unreleased]` into a new
   `## [X.Y.Z] - YYYY-MM-DD` section and update the comparison links at the bottom.
   Commit it, e.g. `git commit -m "Prepare vX.Y.Z" CHANGELOG.md`.
3. Create an annotated tag on that commit and push it:

   ```sh
   git tag -a vX.Y.Z -m "MatteUI vX.Y.Z"
   git push origin main
   git push origin vX.Y.Z
   ```

4. Watch the **Package and release** workflow on GitHub Actions. Check the log for
   CurseForge game version warnings, then verify the file on CurseForge and the
   GitHub release.

## Building locally

To inspect a package without uploading:

```sh
mkdir -p .release
curl -sLo .release/release.sh https://raw.githubusercontent.com/BigWigsMods/packager/master/release.sh
bash .release/release.sh -d    # -d skips uploading
```

The package is created in `.release/MatteUI/` (and `.release/MatteUI-<version>.zip`
when `zip` is installed). `.release/` is ignored by git.
