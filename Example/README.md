# Example

## Setup & Generate Project

1. Check out local sibling dependencies (`OpenCoreGraphics` and `OpenObservation` resolve via `OpenSwiftUI`):

   ```shell
   ../Scripts/CI/darwin_setup_build.sh
   ```

2. Generate `Example.xcworkspace` (trusts root `mise*.toml`, installs pinned tools, and runs `tuist install` + `tuist generate`):

   ```shell
   ./setup.sh            # Default: Apple's private AttributeGraph (../mise.toml)
   ./setup.sh --compute  # Compute backend (../mise.compute.toml)
   ```

   Manual equivalent: `mise trust ../mise.toml && mise install && mise exec -- tuist install && mise exec -- tuist generate --no-open` (add `--env compute` and `../mise.compute.toml` for Compute).

3. Optional debug UI inspector (set **at most one** before `tuist install` + `tuist generate`; disabled by default):

   ```shell
   export OPENSWIFTUI_EXAMPLE_LOOKINSIDE_SERVER=1 OPENSWIFTUI_EXAMPLE_LOOKIN_SERVER=0  # LookInside
   export OPENSWIFTUI_EXAMPLE_LOOKINSIDE_SERVER=0 OPENSWIFTUI_EXAMPLE_LOOKIN_SERVER=1  # Lookin
   ```

## Schemes & Configurations

- **Example**: `App` lifecycle app (`SwiftUIDebug` vs `OpenSwiftUIDebug`).
- **HostingExample**: manual UIKit/AppKit hosting via `UIHostingView` / `NSHostingView` (`SwiftUIDebug` vs `OpenSwiftUIDebug`).

## visionOS Build

Public visionOS SDKs mark `UIScreen` unavailable, so visionOS builds use `DarwinPrivateFrameworks`'s UIKit overlay (`OPENSWIFTUI_XR_OVERLAY` overrides the path) and the Compute backend (rerunning the overlay script after switching Xcode; Gestures is not linked on visionOS):

```shell
../../DarwinPrivateFrameworks/Scripts/XR/install_xr_uikit_overlay.sh
./setup.sh --compute
xcodebuild build \
    -workspace Example.xcworkspace \
    -scheme OSUI_HostingExample \
    -configuration OpenSwiftUIDebug \
    -destination 'generic/platform=visionOS Simulator' \
    CODE_SIGNING_ALLOWED=NO
```

(Use `-destination 'generic/platform=visionOS'` for device builds.)

### Simulator Runtime Mapping

OpenSwiftUI prefers the visionOS 2.5 runtime (`22O473`). When the Xcode SDK's default runtime (e.g. `xros26.5` / `23O469` in Xcode 26.6) is not installed, map the SDK to `22O473` so visionOS Simulator destinations and asset/storyboard tools remain available:

```shell
xcrun simctl runtime match set xros26.5 22O473     # Set per-user mapping
xcrun simctl runtime match list                    # Inspect Chosen Runtime
xcrun simctl runtime match set xros26.5 --default  # Restore SDK default
```

## Tests

See [Tests/README.md](Tests/README.md) for UI and interaction test targets, tags, and snapshot references.
