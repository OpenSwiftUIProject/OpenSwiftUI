# AGENTS.md

Guidance for AI agents working in the OpenSwiftUI repository (`OpenSwiftUI_SPI` → `OpenSwiftUICore` → `OpenSwiftUI`).

## Verification Scope

- Default Apple-platform scope is **iOS, macOS, and visionOS** (include watchOS/tvOS only when requested; preserve public `@available` annotations without adding watchOS/tvOS implementation branches or guards; Linux/Windows support is unchanged).
- After changing `Package.swift`, delete `Package.resolved` and run `swift package resolve` (normal remote dependencies) to regenerate `originHash`; review the diff and include the lockfile with the manifest change. Never edit `originHash` manually.
- The commands below are references, not a post-edit checklist. Use source inspection and `git diff --check` for small Swift-only edits and audits. Do **not** run package, Xcode, Tuist, XCFramework, or DocC builds unless requested or required for header/interface verification.
- For Swift-only tests that need execution, run `swift test --filter <SuiteName>` (use Xcode schemes/simulators only when requested or when SwiftPM cannot exercise the change; honor explicit instructions to skip builds/tests).
- Keep throwaway probes under `/tmp` (`swift <file>`), never in `Tests/`. Complete required checks once and repeat/broaden only for new changes or failures.

## Build, Test & Dependency Reference

```bash
./Scripts/build.sh                           # Standard SwiftPM build
./Scripts/build_swiftinterface.sh            # Library evolution interfaces
Scripts/build_xcframework_slice.sh osuicore  # Fast iOS Simulator arm64 slice (or `osui`)
./Scripts/test.sh                            # Full SwiftPM test suite
Scripts/CI/darwin_setup_build.sh             # Check out sibling local dependencies
```

Key environment variables: `OPENSWIFTUI_BUILD_FOR_DARWIN_PLATFORM`, `OPENSWIFTUI_DEVELOPMENT`, `OPENSWIFTUI_USE_LOCAL_DEPS`, `OPENSWIFTUI_LIBRARY_EVOLUTION`, `OPENSWIFTUI_COMPATIBILITY_TEST`.

## Test Authoring, Commits & Pull Requests

- **Tests**: follow [`.agents/skills/openswiftui-test-authoring/SKILL.md`](.agents/skills/openswiftui-test-authoring/SKILL.md).
- **Commits & PRs**: use Conventional Commits per [`CONTRIBUTING.md`](CONTRIBUTING.md#commit-messages-and-pull-request-titles) and follow [`.agents/skills/openswiftui-pr-authoring/SKILL.md`](.agents/skills/openswiftui-pr-authoring/SKILL.md).
- **CI Fixes**: inspect failing logs and prepare local edits first; present the diff and validation results before committing or pushing unless already explicitly authorized.
- **Releases & `VERSION.txt`**: follow [`Docs/Release.md`](Docs/Release.md#next-release-version) (including separate `[skip ci]` version-bump commits and `mise exec -- tuist clean manifests`).

## Snapshot Test CI

UI (`Example/Tests/OpenSwiftUIUITests`) and interaction (`Example/Tests/OpenSwiftUIInteractionTests`) snapshot tests compare against SwiftUI baselines stored only in CI, so new/changed cases fail verification until `update` records them. After creating or updating such a PR, propose the exact comment (leave platform unset so both iOS and macOS run; post only after user approval):

- UI tests: `/uitest osui-iag update [only-testing=<identifier>]`
- Interaction tests: `/interactiontest osui-iag update [only-testing=<identifier>]`

Pass `only-testing=<Target>/<Suite>[/<test>()]` when scoped to one suite or test; omit it when spanning multiple suites. See [`Docs/CI/UITest.md`](Docs/CI/UITest.md).

## Documentation

Use `swift-docc` matching SwiftUI documentation style. Because `CDDefaultCodeListingLanguage` is Swift, indent Swift code examples by 4 spaces after a blank `///` line instead of wrapping them in ```` ```swift ```` fences:

```swift
/// Example:
///
///     struct MyView: View {
///         var body: some View { EmptyView() }
///     }
```
