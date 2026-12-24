//
//  TouchBar.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: F50FEC7433F4F726B3FD7F77709599DA (SwiftUI)

#if os(macOS)
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

extension EnvironmentValues {
    private struct TouchbarFallbackFontProvider: FallbackFontProvider {
        func makeFont(in env: EnvironmentValues) -> Font {
            Font.system(size: 15.0)
        }
    }
}
#endif
