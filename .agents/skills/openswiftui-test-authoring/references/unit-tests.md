# Unit Tests

- Place tests in the owning target (`OpenSwiftUITests`, `OpenSwiftUICoreTests`, `OpenSwiftUIBridgeTests`, `OpenSwiftUI_SPITests`), matching nearby framework/import/availability conventions (`@_spi(ForOpenSwiftUIOnly)` or `@testable` only when required).
- Put the value under test on the **left** of assertions and a fixed, readable expected value (literal, enum case, collection, `nil`, `Bool`) on the **right**—never recompute expected values via a duplicate implementation.
- For round-trip or algebraic laws, assert both the property and a concrete fixed result. Keep fixtures minimal and deterministic.
- Verify with `git diff --check` and the narrowest `swift test --filter <SuiteName>` permitted by `AGENTS.md`.
