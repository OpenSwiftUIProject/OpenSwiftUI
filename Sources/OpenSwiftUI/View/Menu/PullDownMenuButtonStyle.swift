//
//  PullDownMenuButtonStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - PullDownMenuButtonStyle

/// A menu button style which manifests as a pull-down button.
@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Use `BorderedButtonMenuStyle` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct PullDownMenuButtonStyle: MenuButtonStyle {
    public init() {
        _openSwiftUIEmptyStub()
    }

    public func _body(configuration: _Configuration) -> some View {
        Menu {
            configuration.content
        } label: {
            configuration.label
        }
        .menuStyle(BorderedButtonMenuStyle())
    }
}

@available(*, unavailable)
extension PullDownMenuButtonStyle: Sendable {}

// MARK: - BorderlessPullDownMenuButtonStyle

/// A menu button style which manifests as a borderless pull-down button.
@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Use `BorderlessButtonMenuStyle` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct BorderlessPullDownMenuButtonStyle: MenuButtonStyle {
    public init() {
        _openSwiftUIEmptyStub()
    }

    public func _body(configuration: _Configuration) -> some View {
        Menu {
            configuration.content
        } label: {
            configuration.label
        }
        .menuStyle(BorderlessButtonMenuStyle())
    }
}

@available(*, unavailable)
extension BorderlessPullDownMenuButtonStyle: Sendable {}

// MARK: - BorderlessButtonMenuButtonStyle

/// A menu button style which manifests as a borderless button with no
/// visual embelishments.
@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Use `BorderlessButtonMenuStyle` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct BorderlessButtonMenuButtonStyle: MenuButtonStyle {
    public init() {
        _openSwiftUIEmptyStub()
    }

    public func _body(configuration: _Configuration) -> some View {
        Menu {
            configuration.content
        } label: {
            configuration.label
        }
        .menuStyle(BorderlessButtonMenuStyle())
        .menuIndicator(.hidden)
    }
}

@available(*, unavailable)
extension BorderlessButtonMenuButtonStyle: Sendable {}

// MARK: - _TexturedPullDownMenuButtonStyle

@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Use `TexturedButtonMenuStyle` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct _TexturedPullDownMenuButtonStyle: MenuButtonStyle {
    public init() {
        _openSwiftUIEmptyStub()
    }

    public func _body(configuration: _Configuration) -> some View {
        Menu {
            configuration.content
        } label: {
            configuration.label
        }
        .menuStyle(TexturedButtonMenuStyle())
    }
}

@available(*, unavailable)
extension _TexturedPullDownMenuButtonStyle: Sendable {}
