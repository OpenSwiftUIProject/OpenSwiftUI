# Symbol-Dual Tests (`Tests/OpenSwiftUISymbolDualTests`)

- Pair each Swift test in `Tests/OpenSwiftUISymbolDualTests` with a C stub in `Sources/OpenSwiftUISymbolDualTestsSupport`, confirming the exact mangled symbol and owning binary (`SwiftUI` vs `SwiftUICore`) before declaring `DEFINE_SL_STUB_SLF` and matching its exact ABI in `@_silgen_name`:

  ```c
  DEFINE_SL_STUB_SLF(OpenSwiftUITestStub_CGSizeHasZero, SwiftUI, $sSo6CGSizeV7SwiftUIE7hasZeroSbvg);
  ```

  ```swift
  extension CGSize {
      var swiftUI_hasZero: Bool {
          @_silgen_name("OpenSwiftUITestStub_CGSizeHasZero") get
      }
  }
  ```

- Run the OpenSwiftUI API and SwiftUI stub on identical fixtures to assert behavioral parity, guarding stubs with the narrowest required framework-version/availability check (keep fixed-value tests in unit-test targets).
- Verify with `git diff --check` and the narrowest `swift test --filter OpenSwiftUISymbolDualTests` permitted by `AGENTS.md`.
