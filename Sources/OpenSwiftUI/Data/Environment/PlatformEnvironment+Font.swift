//
//  PlatformEnvironment+Font.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#if canImport(Darwin)
#if os(iOS) || os(visionOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

#if os(macOS)
extension Font {
    static func _system(controlSize: ControlSize) -> Font {
        let size = NSFont.systemFontSize(for: NSControl.ControlSize(controlSize))
        return Font.system(size: size)
    }
}

struct OpenSwiftUIFallbackFontProvider: FallbackFontProvider {
    func makeFont(in env: EnvironmentValues) -> Font {
        Font._system(controlSize: env.controlSize)
    }
}
#endif

// MARK: - NSTextAlignment + TextAlignment

extension NSTextAlignment {
    init(
        _ alignment: TextAlignment,
        layoutDirection: LayoutDirection,
        writingMode: Text.WritingMode
    ) {
        switch writingMode.storage {
        case .horizontalTopToBottom:
            switch (alignment, layoutDirection) {
            case (.leading, .leftToRight), (.trailing, .rightToLeft):
                self = .left
            case (.leading, .rightToLeft), (.trailing, .leftToRight):
                self = .right
            case (.center, _):
                self = .center
            }
        case .verticalRightToLeft:
            switch alignment {
            case .leading:
                self = .left
            case .center:
                self = .center
            case .trailing:
                self = .right
            }
        }
    }
}
#endif
