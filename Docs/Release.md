# Releases

Use **Release / Create** to publish a stable `major.minor.patch` version. It pins
the selected branch or pushed tag's commit, runs all required checks by default,
builds and signs the XCFrameworks, then publishes those same artifacts.
It accepts versions such as `0.22.0`, without a `v` prefix or prerelease suffix.

Push a version tag to start `release_create.yml` automatically, or dispatch it
manually to create the tag after checks and the signed build succeed. Both
entries use the same pipeline and concurrency group for the version.

## Workflow Design

| Workflow | Responsibility |
| --- | --- |
| `release_checks.yml` | Run every required test workflow at one commit. Can also run independently. |
| `release_create.yml` | Handle version tag pushes and manual requests; coordinate checks and build, then verify or create the tag. |
| `release_build.yml` | Build and sign seven XCFramework archives; store them with their version, source SHA, and SHA-256 digests. |
| `release_publish.yml` | Verify stored artifacts, prepare a draft, add assets and notes, publish it, then update `OpenSwiftUI-spm`. |
| `release_notes.yml` | Update the title and notes for an existing release. Cannot create a release or tag. |
| `documentation.yml` | Assemble and deploy versioned documentation after publication. Also supports manual dispatch. |

By default, the release gate requires all of these checks:

| Check | Coverage |
| --- | --- |
| macOS tests | Existing macOS test matrix |
| iOS tests | Existing iOS test matrix |
| visionOS build | visionOS Simulator build |
| Ubuntu tests | Existing Linux test matrix |
| UI tests | iOS and macOS; all four renderer and attribute graph configurations |
| interaction tests | iOS and macOS; SwiftUI, then OpenSwiftUI with the OpenSwiftUI renderer and Compute (IAG) |
| Compatibility tests | iOS and macOS |
| Stdout Renderer | AttributeGraph and Compute on macOS |
| Binary Interface | Build complete release XCFrameworks and compile the binary package Example from textual interfaces on iOS, macOS, and visionOS |

Each workflow returns its checked-out commit SHA. In the default mode, a
failed, cancelled, skipped, or missing check cannot pass the gate. Snapshot checks
do not request reference image updates by default. The signed build starts after
the checks pass, or when an operator explicitly skips them as described below. The tag job
always requires stored artifacts to name the candidate SHA. It also requires
matching check results unless `skip_checks` is enabled.

The publisher downloads the original build by artifact ID and verifies all
seven archive digests. It uploads only missing assets to a draft and publishes
after notes and assets are ready. `release-manifest.json` is included in the
release. The binary package uses this manifest's checksums and macros from the
same source commit. Its `main` update and version tag are pushed atomically.

The source tag is created before publication, so a publication failure can
leave a tag and a draft. For a tag push, a failed check or build also leaves the
existing tag, but no release is created. An SPM or documentation failure can
occur after the GitHub release becomes public. Resume the original run as
described below.

## Repository Setup

Tag creation and publication use the automatically provided `GITHUB_TOKEN`.
Their jobs request `contents: write`; the preparation and build jobs retain
read access. No dedicated GitHub App, `release` environment, or tag ruleset is
required.

Provide the following secrets through repository settings or organization
secrets that grant access to this repository. Keep existing credentials when
they are already configured.

| Type | Name | Purpose |
| --- | --- | --- |
| Secret | `SIGNING_CERTIFICATE_BASE_64` | Base64-encoded signing certificate in `.p12` format |
| Secret | `SIGNING_CERTIFICATE_PASSWORD` | Signing certificate password |
| Secret | `BINARY_REPO_PAT` | Token with Contents read/write access to `OpenSwiftUIProject/OpenSwiftUI-spm` |
| Optional secret | `CODECOV_TOKEN` | Coverage upload |
| Optional secret | `COPILOT_GITHUB_TOKEN` | Release title themes and note highlights |

The release entry can run as soon as the workflows are merged and the required
secrets are available. No activation variable is required. This setup does not
restrict users from creating tags or releases manually. The workflow itself
never moves or deletes an existing tag.

A tag created with `GITHUB_TOKEN` does not start tag-push workflows. The release
entry calls publication and documentation directly, so both continue in the
same run. The binary repository update uses `BINARY_REPO_PAT` because the
automatic token is limited to this repository. See GitHub's
[token event behavior](https://docs.github.com/en/actions/concepts/security/github_token).

The selected branch or tagged commit must contain these workflow definitions.
Pushing a tag on an older commit uses that commit's workflows.

## Run Pre-release Checks

Interaction tests need SwiftUI snapshot references for the current test content,
host sizes, platform, and OS version. Before the first release with new or
changed snapshots, run **Interaction Tests** on the candidate branch with
`platform=all` and `update_reference=true`. Wait for recording and verification
to finish before starting release checks. Release checks do not update these
references. See [snapshot reference setup](../Example/Tests/README.md#ci).

For a full check without a tag, release, or signed XCFramework build:

```shell
gh workflow run release_checks.yml \
  --repo OpenSwiftUIProject/OpenSwiftUI --ref main
```

The selected branch resolves to one commit for the entire run. The summary
records the verified SHA. This checks readiness; a release request runs the
shared checks again on its own candidate commit.

To update SwiftUI references before the UI and interaction checks in the same
run, explicitly set `update_reference=true`:

```shell
gh workflow run release_checks.yml \
  --repo OpenSwiftUIProject/OpenSwiftUI --ref main \
  -f update_reference=true
```

Replace `main` with the candidate branch when needed. Updates are off by default;
the release publication workflow continues to verify existing references.

## Publish a Release

The root `VERSION.txt` contains the next release planned for the current branch.
Before `0.25.0` is published, for example, `main` contains `0.25.0`. OpenSwiftUI
and OpenSwiftUICore use this file for their Swift module versions. Release
preparation and the release build reject a tag or requested version that differs
from the file in the selected commit.

To publish an exact reviewed commit, create and push its version tag:

```shell
git tag 0.22.0 COMMIT_SHA
git push origin refs/tags/0.22.0
```

Replace `COMMIT_SHA` and the example version. Lightweight and annotated tags
are supported. The push starts **Release / Create**, derives the version from the
tag name, and runs the full checks. The workflow checks the tag's commit before
tests and again before publication. It does not recreate a deleted tag or move
an existing tag. Tag deletion does not start a release. A local tag alone does
not trigger the workflow.

Tag-triggered runs cannot skip checks. After a failure, use **Re-run failed
jobs** on that run. The manual bypass below remains available when needed.

To create the tag only after validation, use manual dispatch instead.
Make sure the intended changes are on `main`, then submit the new version:

```shell
gh workflow run release_create.yml \
  --repo OpenSwiftUIProject/OpenSwiftUI --ref main -f version=0.22.0
gh run list --repo OpenSwiftUIProject/OpenSwiftUI --workflow release_create.yml
gh run watch RUN_ID --repo OpenSwiftUIProject/OpenSwiftUI
```

Replace the example version and `RUN_ID`. The Actions UI provides the same
operation through **Release / Create > Run workflow**. The branch head at
dispatch time is the candidate; later branch updates do not change it.
The workflow creates the tag with `GITHUB_TOKEN`, which does not start another
tag-push run. Publication and documentation continue in the current run.

A successful run includes the checked tag, signed assets, release notes,
matching binary package tag, and documentation deployment. Also inspect the
binary repository's Example CI, which is triggered by its own push and is
outside this workflow, and the published documentation selector.

## Next Release Version

After creating the release tag and cutting the maintenance branch, advance
`VERSION.txt` in separate development commits. The release tag keeps the version
that it publishes.

| Branch | Completed action | Next value in `VERSION.txt` |
| --- | --- | --- |
| `main` | Tag `0.25.0` and cut `release/0.25` from the release commit | `0.26.0` |
| `release/0.25` | Start maintenance after `0.25.0` | `0.25.1` |
| `release/0.25` | Push the `0.25.1` tag | `0.25.2` |

For normal releases from `main`, increment the minor component and reset the
patch component to zero. On `release/<major>.<minor>`, increment only the patch
component. Complete the branch cut before advancing `main`, so maintenance
starts from the released source.

Keep the version bump separate from the tagged commit (stage only `VERSION.txt`,
and skip creating an empty commit if the version is already set). Release jobs
use the pinned release commit, so a later branch bump does not change its
binaries or version checks. Always include `[skip ci]` on its own line in the
commit body for version-only commits:

- On `main`: `chore: bump development version to <version>`
- On `release/<major>.<minor>`: `chore: bump maintenance version to <version>`

Clear the Tuist manifest cache before generating a local project after the bump,
as described below.

## Release Titles and Notes

Release titles use `<version>: <theme>`, for example `0.22.0: Gesture Support`.
The notes workflow asks Copilot for one short theme and user-facing Highlights
from the generated changelog. It writes the title and notes before publication.
A draft can show only its version until the notes step finishes.

To choose the theme yourself, set `release-theme` on **Release / Create**:

```shell
gh workflow run release_create.yml \
  --repo OpenSwiftUIProject/OpenSwiftUI --ref main \
  -f version=0.23.0 -f release-theme='Gesture Support'
```

Replace the example version and theme with the actual release details. Supply
only the theme, without a version prefix. The input must be one nonempty line.
Leave it empty for automatic selection. Tag pushes use automatic selection.

The title priority is a manual theme, an existing descriptive title, then a
generated theme. Rerunning notes preserves an existing descriptive title unless
you supply a manual theme. To update an existing release without rebuilding:

```shell
gh workflow run release_notes.yml \
  --repo OpenSwiftUIProject/OpenSwiftUI --ref main \
  -f tag-name=0.23.0 -f release-theme='Gesture Support'
```

Copilot is optional. Missing credentials, failed setup or generation, and invalid
output produce a warning. The workflow still writes the GitHub changelog and
Binary Integration section. A manual theme still applies; otherwise the current
title stays unchanged, which can leave a new release with only its version.
Invalid manual themes fail validation instead of silently falling back.

## Check Binary Interfaces Locally

Run the same consumer check used by the release gate:

```shell
Scripts/CI/check_binary_interface.sh
```

This uses the complete release XCFramework build with Compute and the visionOS
UIKit overlay, then builds the `OpenSwiftUI-spm/Example` app for iOS Simulator,
macOS, and visionOS Simulator (arm64). It does not boot a simulator.
The consumer prefers textual interfaces, even with the same compiler as the
producer, and uses fresh DerivedData to avoid cached modules hiding errors.

The root and Example Tuist manifests read `VERSION.txt` from the source checkout
and set `SWIFT_USER_MODULE_VERSION` on OpenSwiftUI and OpenSwiftUICore. Local
and release builds use the same file; no version environment variable or Git tag
lookup is needed. Keep a numeric `major.minor.patch` value in the file, without
a `v` prefix or prerelease suffix. Tuist's manifest cache does not track reads
of `VERSION.txt`. After updating the file, clear that cache and regenerate:

```shell
mise exec -- tuist clean manifests
mise exec -- tuist generate --no-open
```

For Example, run `Example/setup.sh --compute` after the clean command instead.
CI jobs that use `tuist_ci_setup` clear the manifest cache before generation,
including binary builds and interface checks. Other cache categories are kept.
Dependency targets retain their own version settings. Plain SwiftPM source
builds do not set this Xcode setting.

The check reads the same file, requires its version in every public interface, and
compiles `canImport` checks for each published platform and architecture. The
expected version must match, and the next patch version must not match. The
final packaging build also verifies interface metadata before signing.
Consumers can check a minimum binary release with
`#if canImport(OpenSwiftUI, _version: 0.25.0)` or the corresponding
OpenSwiftUICore condition. Older binaries without module version metadata warn
and ignore the version condition; they do not reliably select the false branch.

Before packaging and final signing, the build normalizes duplicate platform
introductions in all public, private, and package Swift interfaces. For each
platform, it keeps the highest version in a short-form `@available` attribute.
Long-form attributes, including `unavailable` and `deprecated`, remain unchanged.
This preserves source availability macros while working around
[swiftlang/swift#93415](https://github.com/swiftlang/swift/issues/93415).

The default output directory is `../build`. Set `PROJECT_BUILD_DIR` to change it.
The script uses `../OpenSwiftUI-spm`, or clones it with `gh` when absent. Set
`OPENSWIFTUI_BINARY_PACKAGE_PATH` to use another checkout. The script passes
`OPENSWIFTUI_LOCAL_XCFRAMEWORKS_PATH` to the package without editing its manifest,
and rejects missing local frameworks instead of downloading published binaries.
Use `--skip-build` to verify existing output. Each platform has separate logs,
DerivedData, and an Example result bundle in a new `interface-check.*` directory
under the build directory. A consumer failure does not skip the other platforms;
the check fails if any platform fails.

## Skip Pre-release Checks

Set `skip_checks=true` to bypass all pre-release test workflows for one
release request. Use this for a known failure that is accepted for the release,
or after a workflow failure has been fixed and verified separately. A nonempty
`skip_checks_reason` is required and is recorded with the requester in the run
summary. The run title also identifies releases with skipped checks.

```shell
gh workflow run release_create.yml --ref main -f version=0.22.0 \
  -f skip_checks=true \
  -f skip_checks_reason='Known UI test failure accepted for this release.'
```

For a separately verified fix, record the verification in the reason, for
example `CI fix verified in run 123456; remaining checks passed previously.`
The workflow proceeds without requiring a previous successful check run.
Signed builds, source and artifact validation, existing tag checks, publication,
the binary package update, and documentation still run.

This option is off by default. A failed check never enables it automatically.
To change a failed release request to this mode, start a new dispatch with
these inputs; rerunning an existing run keeps its original inputs. If a tag-push
run failed during checks, dispatch from `main` or the matching maintenance
branch while its head still matches the tag's commit. A different SHA is
rejected. Once signed artifacts have been stored, resume the original run to
retain those artifacts as described under retry instructions below.

## Maintenance Releases

Keep fixes for a supported series on `release/<major>.<minor>`. Create that
branch from an exact reviewed commit, or from the series' last published tag,
and ensure it contains the release workflows. Set `VERSION.txt` to the next
patch release on that branch. After pushing its release tag, advance the file
to the following patch in a separate commit. Use the same entry:

```shell
gh workflow run release_create.yml \
  --repo OpenSwiftUIProject/OpenSwiftUI --ref release/0.21 -f version=0.21.1
```

For manual dispatch, the version's major and minor must match the maintenance
branch. Other branch names and tag refs are rejected. Alternatively, push the
version tag at the reviewed maintenance commit to use the automatic entry.
Existing remote tags are never moved or deleted; use a new patch version for
changed code or artifacts.

## Retry a Failed Run

Use **Re-run failed jobs** on the original run, or:

```shell
gh run rerun RUN_ID --repo OpenSwiftUIProject/OpenSwiftUI --failed
```

This retains the original source SHA and reuses successful checks and stored
build outputs. For manual dispatch without an existing tag, a failed check or
build leaves no tag. For a tag push, the tag remains and must still name the
original commit when the run resumes. A retry accepts an existing tag only if
it names that same SHA. Matching uploaded assets are reused; a digest conflict
fails without replacing them. An existing binary tag is accepted only if its
package and macros match.

Use the original run rather than a new dispatch or **Re-run all jobs** after
signed artifacts have been stored. Rebuilding signed archives can produce
different bytes and SwiftPM checksums. Build artifacts are retained for 14 days.
If they expire before publication completes, recover the original archives or
use a new version; do not replace assets or move the old tag.

If only documentation fails, rerun that job or dispatch `documentation.yml`
from `main`. The release and binary package do not need rebuilding.

## Documentation Version Policy

The public site contains `main` and the highest patch from each of the two
newest `major.minor` release series. A new patch replaces the earlier patch in
that series in the selector. Older series still produce assets but do not enter
the selector unless the version policy changes.

Documentation always checks out `main` with complete tag history, including
for maintenance releases. Each selected release is built from its tag's exact
source commit. Immutable release caches remain in GHCR when a newer patch
replaces them in the selector. See [Documentation.md](Documentation.md) for
local previews, version selection, and cache behavior.

## Validate Workflow Changes

Local checks use Node.js, Ruby, Git, actionlint, and ShellCheck. They do not
build OpenSwiftUI or contact GitHub:

```shell
node --test Scripts/CI/Tests/*.js Scripts/CI/Tests/*.mjs
shellcheck Scripts/CI/update_binary_package.sh
```

Run actionlint on changed workflows with the self-hosted runner labels allowed.
The tests cover comment dispatch, candidate checks, tag and asset conflicts,
partial publication retries, and atomic binary package pushes.
