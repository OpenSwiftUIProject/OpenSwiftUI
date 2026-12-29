# UI Test CI

The UI test workflow is defined in `.github/workflows/uitests.yml` and uses the shared action in `.github/actions/uitests/action.yml`.

UI and interaction tests share command parsing in `.github/workflows/prepare_snapshot_tests.yml` and the same test action. interaction tests expose these parameters through `/interactiontest` and `interaction_tests.yml`, but require an explicit update to record references, including the first run.

UI tests run only through manual dispatch or a trusted PR comment. Pushes and pull request updates do not run them automatically. See [Optional CI workflows](README.md) for the other optional checks.

The workflow generates each phase's Example project in a separate step and runs `tuist clean` before setup to clear cached configuration. SwiftUI recording runs `Example/setup.sh`. OpenSwiftUI verification runs `Example/setup.sh` for non-Compute configurations and `Example/setup.sh --compute` for Compute configurations.

Each iOS recording or verification invocation creates a new simulator with the
requested device type and OS version. The action passes its UDID to Xcode without
booting it first. UI tests retain parallel testing, so Xcode can clone a source
that has no Spotlight index protected by the host's locked keybag. Recording and
verification use separate source devices, even when they run in the same job.
Interaction tests keep their existing serial execution setting.

An `always()` step removes the source devices and their named parallel workers
from the default and testing device sets. It does not reset shared simulators or
change data protection. If cleanup fails, the action retains the temporary test
directory and simulator ownership files for diagnosis. A stopped runner or a
force-terminated job can prevent cleanup from running.

## SimSlim for iOS Simulators

[SimSlim](https://github.com/MobAI-App/simslim/tree/v0.19.1) can disable
background services on Apple silicon Macs and in Tart guests. Use a dedicated
iOS 18.5 or newer simulator. The test profile keeps `com.apple.swcd` so that
Xcode can collect Shared Web Credentials diagnostics. It disables the other
172 services in the SimSlim profile. Tests that depend on a disabled service
can fail. To configure an existing simulator, shut it down and set `UDID` to
its identifier.

```bash
export PATH="$HOME/.local/bin:$PATH"
bash Scripts/CI/install_simslim.sh "$HOME/.local/bin/simslim"
simslim on "$UDID" --no-boot --keep com.apple.swcd
```

After the next boot, run `simslim verify "$UDID" --keep com.apple.swcd` to
check the test profile. The `status` command reports `partially slim` because
the profile keeps one service. Run `simslim off "$UDID"` to restore the
simulator and reboot it.

The test helper configures a fresh source device before Xcode boots it.
Parallel workers have their own launchd settings. When Xcode reports a clone
of that source as booted in the testing device set, the helper uses
`simslim disable` to stop the same services. It does not wait for all boot
tasks to finish or restart the clone. Short tests can finish before the
helper applies the full profile. The log reports
incomplete runs. The helper preserves the test command's parallel settings
and exit status. After `simctl delete`, macOS can retain launchd logs and
overrides for the deleted UDID in its temporary directory. New devices have
different UDIDs.

To try the CI setup locally, generate the Example workspace and prepare the
test references as usual. From the repository root, use the installed binary
for both device creation and the test run.

```bash
(
  set -e
  temp_dir=$(mktemp -d)
  state="$temp_dir/simulator.json"
  trap 'ruby Scripts/CI/test_simulator.rb cleanup "$state" && rm -r "$temp_dir"' EXIT
  export OPENSWIFTUI_SIMSLIM_BIN="$HOME/.local/bin/simslim"
  destination=$(ruby Scripts/CI/test_simulator.rb create "$state" \
    'platform=iOS Simulator,OS=18.5,name=iPhone 16 Pro')
  ruby Scripts/CI/test_simulator.rb run "$state" -- \
    xcodebuild test -workspace Example/Example.xcworkspace \
    -scheme OSUI_UITests -destination "$destination"
)
```

Set the GitHub Actions repository variable `OPENSWIFTUI_SIMSLIM` to `1` to enable
it for iOS unit, compatibility, UI, and interaction tests. Clear the variable
to restore the default behavior on the next run. Each job checks the SHA-256
of the pinned release before installation. To skip the download, place
`simslim-v0.19.1-macos-arm64.tar.gz` in
`~/Library/Caches/org.openswiftuiproject.openswiftui.simslim/` in the Tart image.
Installation and profile errors produce warnings. Device creation and cleanup
errors still fail the job.

## Default Matrix

Requests without a platform or configuration selection run the default matrix on both iOS Simulator and macOS:

| Configuration | Renderer | Attribute graph backend |
| --- | --- | --- |
| `swiftui-renderer-ag` | SwiftUI | AttributeGraph |
| `openswiftui-renderer-iag` | OpenSwiftUI | Compute |

## Reference Recording

An `update` request records SwiftUI reference images once per selected platform. The `Record SwiftUI references on iOS` and `Record SwiftUI references on macOS` jobs run `SUI_UITests` with Apple SwiftUI and AttributeGraph, because reference images do not depend on the OpenSwiftUI renderer or attribute graph configuration. Recording sets `OPENSWIFTUI_SWIFTUI_RENDERER=0` during project generation and execution to exclude OpenSwiftUI's renderer interposers. Each platform's configuration matrix waits for its record job and then runs `OSUI_UITests` only. The recording job has no commit status of its own; if recording fails, each configuration status reports the failure and its tests do not run.

Without `update`, the configuration jobs reuse existing references and record only when the platform reference directory is empty. When a job records and verifies, the shared action regenerates the project with the selected OpenSwiftUI renderer setting before verification. These recording boundaries also apply to interaction tests.

## Manual Dispatch

Manual workflow dispatch supports these inputs:

- `platform`: `all`, `ios`, or `macos`.
- `configuration`: `default`, `all`, `swiftui-renderer-ag`, `swiftui-renderer-iag`, `openswiftui-renderer-ag`, or `openswiftui-renderer-iag`.
- `update_reference`: update CI reference images before running tests.
- `only-testing`: optional `xcodebuild -only-testing` identifier. Leave it empty to run all UI tests.

From the GitHub CLI:

```shell
gh workflow run uitests.yml \
  --ref main \
  -f platform=all \
  -f configuration=default \
  -f update_reference=false
```

Examples:

```shell
gh workflow run uitests.yml --ref main -f platform=ios -f configuration=openswiftui-renderer-iag -f update_reference=false
gh workflow run uitests.yml --ref main -f platform=macos -f configuration=all -f update_reference=false
gh workflow run uitests.yml --ref main -f platform=all -f configuration=default -f update_reference=true
gh workflow run uitests.yml --ref main -f platform=ios -f configuration=openswiftui-renderer-iag -f 'only-testing=OpenSwiftUIUITests/TextUITests/dateFormatStyleExample()'
gh workflow run uitests.yml --ref main -f platform=ios -f configuration=openswiftui-renderer-iag -f 'only-testing=OpenSwiftUIUITests/TextUITests/dateFormatStyleExample()' -f update_reference=true
```

The same test filter applies to SwiftUI reference recording and OpenSwiftUI verification. With `update_reference=true`, only the selected tests record reference images. Without it, the workflow uses existing references, or records them if the platform reference directory is empty.

Use the full identifier `OpenSwiftUIUITests/<Suite>/<test>()` for a single Swift Testing test. Keep its case and the trailing `()`. A suite identifier such as `OpenSwiftUIUITests/TextUITests` is also supported. Selection does not enable disabled tests. A selected run fails if no tests execute, including when all selected tests are skipped.

## Pull Request Comments

Trusted PR commenters can request UI tests with:

```text
/uitest [platform] [configuration] [update] [only-testing=<identifier>]
```

Examples:

```text
/uitest
/uitest ios
/uitest macos osui-iag
/uitest all all-configs
/uitest ios config=openswiftui-renderer-iag
/uitest macos update osui-ag
/uitest ios osui-iag only-testing=OpenSwiftUIUITests/TextUITests/dateFormatStyleExample()
/uitest ios osui-iag update only-testing=OpenSwiftUIUITests/TextUITests/dateFormatStyleExample()
```

The comment command accepts `all`, `ios`, or `macos` as the platform. For configurations, it accepts the workflow configuration names above plus these aliases:

| Alias | Configuration |
| --- | --- |
| `all-configs` | `all` |
| `sui-ag` | `swiftui-renderer-ag` |
| `sui-iag` | `swiftui-renderer-iag` |
| `osui-ag` | `openswiftui-renderer-ag` |
| `osui-iag` | `openswiftui-renderer-iag` |

When the command is accepted on a same-repository PR, the workflow creates commit statuses named `UI Tests / iOS / <configuration>` and `UI Tests / macOS / <configuration>` for the requested matrix.

Selected runs append ` / Selected` to the status context so they do not replace full-suite results.
