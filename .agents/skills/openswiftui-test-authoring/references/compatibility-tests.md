# Compatibility Tests (`Tests/OpenSwiftUICompatibilityTests`)

- Test public API behavior shared by OpenSwiftUI and SwiftUI—never use private SPI, `@testable`, or symbol-locator stubs.
- Rely on the target's exported `#if OPENSWIFTUI` import selection rather than importing `OpenSwiftUI` or `SwiftUI` per test file, and keep one shared test body without framework branches unless availability or platform limits require one.
- Scope `@available` guards as narrowly as the public API requires.
- Verify with `git diff --check` and, when requested per `AGENTS.md`, run the narrowest test in both default OpenSwiftUI mode and `OPENSWIFTUI_COMPATIBILITY_TEST=1`.
