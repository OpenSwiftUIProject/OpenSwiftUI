# Stdout Renderer

Standalone executable package demonstrating OpenSwiftUI's stdout renderer (`../..` local package dependency), emitting either display-list commands or single-frame ANSI terminal views without adding demo targets to the root package.

## CLI, Tests & Xcode

```sh
./run-example.sh                        # AttributeGraph on macOS, Compute elsewhere
./run-tests.sh --filter StdoutRendererTests  # Swift Testing exit tests (OPENSWIFTUI_PRINT_TREE unset/0/1)
./open-xcode.sh                         # Generate & open StdoutRenderer.xcworkspace on macOS via Tuist/mise
```

## Linux (Ubuntu / Swift 6.3.3)

```sh
sudo apt-get update && sudo apt-get install -y libssl-dev uuid-dev
./run-example.sh
```

`run-example.sh` configures Swift header/linker/runtime paths for `swiftly` and official Swift containers (set `LD_LIBRARY_PATH` to `<toolchain>/usr/lib` if running the binary directly).

## Configuration & View Modes

```swift
@_spi(StdoutRenderer) import OpenSwiftUI

static var rendererConfiguration: _RendererConfiguration? {
    var options = _RendererConfiguration.StdoutOptions()
    options.viewMode = .terminal            // or .displayList (default)
    options.terminalSize = .init(columns: 80, rows: 24) // nil → TIOCGWINSZ → COLUMNS/LINES → 80×24
    return .stdout(options)
}
```

- **`viewMode`**: `.displayList` emits one line per resolved command (frames, colors, and on macOS text runs); `.terminal` maps solid colors and text into terminal cells.
- **`colorMode`**: `.automatic` (default; disables ANSI when non-TTY, `TERM=dumb`, or `NO_COLOR` is set; detects `trueColor`, `ansi256`, or `ansi16`), `.monochrome` (block characters), `.ansi16`, `.ansi256`, `.trueColor`.
- **Text support**: macOS extracts and renders `Text` runs with per-run foreground colors; Linux currently renders color regions only because non-Darwin `NSAttributedString` measurement still returns zero-sized metrics.
