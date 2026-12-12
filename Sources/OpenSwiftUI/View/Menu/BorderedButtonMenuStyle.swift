//
//  BorderedButtonMenuStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 6091EC6F9E09292065F7AA3EC2DB3408 (SwiftUI)

@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - MenuStyle + BorderedButtonMenuStyle

@available(iOS, unavailable)
@available(macOS, introduced: 11.0, deprecated: 100000.0, message: "Use .menuStyle(.button) and .buttonStyle(.bordered).")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension MenuStyle where Self == BorderedButtonMenuStyle {
    /// A menu style that displays a bordered button that toggles the display of
    /// the menu's contents when pressed.
    ///
    /// On macOS, the button displays an arrow indicating that it presents a menu.
    ///
    /// Pressing and then dragging into the contents triggers the chosen action on
    /// release.
    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public static var borderedButton: BorderedButtonMenuStyle {
        .init()
    }
}

// MARK: - BorderedButtonMenuStyle

/// A menu style that displays a bordered button that toggles the display of the
/// menu's contents when pressed.
///
/// Use ``MenuStyle/borderedButton`` to construct this style.
@available(iOS, unavailable)
@available(macOS, introduced: 11.0, deprecated: 100000.0, message: "Use .menuStyle(.button) and .buttonStyle(.bordered).")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct BorderedButtonMenuStyle: MenuStyle {
    var isProminent: Bool

    /// Creates a bordered button menu style.
    nonisolated public init() {
        self.isProminent = false
    }

    @MainActor
    @preconcurrency
    public func makeBody(configuration: Configuration) -> some View {
        BorderedButtonMenuStyleBody(configuration: configuration, isProminent: isProminent)
    }
}

@available(*, unavailable)
extension BorderedButtonMenuStyle: Sendable {}

// MARK: - _BorderedButtonMenuStyle

struct _BorderedButtonMenuStyle: MenuStyle {
    var isProminent: Bool

    func makeBody(configuration: Configuration) -> some View {
        BorderedButtonMenuStyleBody(configuration: configuration, isProminent: isProminent)
    }
}

// MARK: - BorderedButtonMenuStyleBody

private struct BorderedButtonMenuStyleBody: View {
    @Environment(\.menuIndicatorVisibility)
    private var menuIndicatorVisibility: Visibility

    @Environment(\.menuTitleVisibility)
    private var menuTitleVisibility: Visibility

    let configuration: MenuStyleConfiguration
    var isProminent: Bool

    var body: some View {
        #if os(macOS)
        StaticIf(in: .toolbar) {
            makeBody(configuration: configuration, style: .textured)
        } else: {
            makeBody(configuration: configuration, style: .normal)
        }
        #elseif os(iOS) || os(visionOS)
        UIKitMenuButton(
            action: configuration.primaryAction,
            isPopUpButton: false,
            flexibleDimensions: [],
            menuTitleVisibility: menuTitleVisibility,
            menuIndicatorVisibility: .hidden,
            onPresentationChanged: configuration.onPresentationChanged
        ) {
            configuration.content
        } label: {
            configuration.label
        }
        .uikitButtonStyle(BorderedButtonStyle_Phone(tint: nil, isProminent: isProminent))
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    #if os(macOS)
    @ViewBuilder
    private func makeBody(
        configuration: MenuStyleConfiguration,
        style: AppKitMenuConfiguration.Style
    ) -> some View {
        if let primaryAction = configuration.primaryAction {
            AppKitSegmentedMenu(
                style: style,
                showsMenuIndicator: menuIndicatorVisibility != .hidden,
                primaryAction: primaryAction,
                onMenuPresentationChanged: configuration.onPresentationChanged
            ) {
                configuration.content
            } label: {
                configuration.label
            }
        } else {
            AppKitMenu(
                style: style,
                showsMenuIndicator: menuIndicatorVisibility != .hidden,
                onMenuPresentationChanged: configuration.onPresentationChanged
            ) {
                configuration.content
            } label: {
                configuration.label
            }
            .layoutValue(key: ReducedGroupedFormRowBottomPaddingLayoutKey.self, value: true)
            .requiresHorizontalLabeledContentLayout(true)
        }
    }
    #endif
}
