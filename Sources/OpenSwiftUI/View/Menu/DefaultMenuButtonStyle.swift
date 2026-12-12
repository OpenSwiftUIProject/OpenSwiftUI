//
//  DefaultMenuButtonStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - DefaultMenuButtonStyle

/// The default menu button style.
@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Use `menuStyle(.automatic)` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct DefaultMenuButtonStyle: MenuButtonStyle {
    public init() {
        _openSwiftUIEmptyStub()
    }

    public func _body(configuration: _Configuration) -> some View {
        ResolvedMenuButton(configuration: configuration)
            .modifier(
                MenuButtonStyleWriter(style: _TexturedPullDownMenuButtonStyle())
                    .requiring(ToolbarStyleContext.self)
            )
            .menuButtonStyle(PullDownMenuButtonStyle())
    }
}

@available(*, unavailable)
extension DefaultMenuButtonStyle: Sendable {}
