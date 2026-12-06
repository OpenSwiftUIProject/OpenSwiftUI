---
name: openswiftui-test-authoring
description: Route OpenSwiftUI test authoring and review work to the appropriate test guide while applying shared test-file conventions. Use for unit, compatibility, symbol-dual, or UI tests.
---

# OpenSwiftUI Test Authoring

- Add tests only when they meaningfully verify observable behavior, boundaries, failures, or regression risks—not to mirror trivial reversible edits. Run the narrowest checks permitted by `AGENTS.md`.
- Match nearby test organization and naming in the owning target.
- **Imports**: sort unconditional imports and `#if`/`#elseif`/`#else` blocks alphabetically by module name, using the **first import of the first branch** as each conditional block's sort key. Keep mutually exclusive imports inside one block—never split or reorder branches (`Foundation` sorts after `Darwin`/`Glibc`, before `OpenCombine`/`Combine`, before `UIKit`/`AppKit`):

  ```swift
  #if canImport(Darwin)
  import Darwin
  #elseif canImport(Glibc)
  import Glibc
  #endif
  import Foundation
  #if os(iOS) || os(visionOS)
  import UIKit
  #elseif os(macOS)
  import AppKit
  #endif
  ```

- **`.aigc` tag**: omit by default. Add `.tags(.aigc)` (importing `OpenSwiftUITestsSupport`) **only** when a non-UI test case has >100 lines of AI-written code; UI/UX tests never use `.aigc`.
- **Swift Testing**: prefer `@Test(arguments:)` when cases share one body; explicitly type ambiguous argument collections/tuples (e.g. `UInt64(0b0011)`), since test parameter types do not always constrain macro arguments.
- **File header**: start every new test file with 3 comment lines + 1 blank line (no trailing decorative `//`):

  ```swift
  //
  //  <FileName.swift>
  //  <TestTargetName>

  ```

## Test-Type Guides (Read Only the Matching Guide)

- Unit tests: [unit-tests.md](references/unit-tests.md)
- Compatibility tests: [compatibility-tests.md](references/compatibility-tests.md)
- Symbol-dual tests: [symbol-dual-tests.md](references/symbol-dual-tests.md)
- UI tests: [ui-tests.md](references/ui-tests.md)
