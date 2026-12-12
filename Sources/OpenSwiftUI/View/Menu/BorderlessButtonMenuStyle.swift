//
//  BorderlessButtonMenuStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by ToolbarButtonLabelModifier, ToolbarButtonContentModifier)
//  ID: FEBBB1B262E4B55F320B0FDC43C84C53 (SwiftUI)

@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore
#if os(iOS) || os(visionOS)
import UIKit
#endif

// MARK: - MenuStyle + BorderlessButtonMenuStyle

@available(iOS, introduced: 14.0, deprecated: 100000.0, message: "Use .menuStyle(.button) and .buttonStyle(.borderless).")
@available(macOS, introduced: 11.0, deprecated: 100000.0, message: "Use .menuStyle(.button) and .buttonStyle(.borderless).")
@available(tvOS, introduced: 17.0, deprecated: 100000.0, message: "Use .menuStyle(.button) and .buttonStyle(.borderless).")
@available(watchOS, unavailable)
@available(visionOS, introduced: 1.0, deprecated: 100000.0, message: "Use .menuStyle(.button) and .buttonStyle(.borderless).")
extension MenuStyle where Self == BorderlessButtonMenuStyle {
    /// A menu style that displays a borderless button that toggles the display of
    /// the menu's contents when pressed.
    ///
    /// On macOS, the button optionally displays an arrow indicating that it
    /// presents a menu.
    ///
    /// Pressing and then dragging into the contents triggers the chosen action on
    /// release.
    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public static var borderlessButton: BorderlessButtonMenuStyle {
        .init()
    }
}

// MARK: - BorderlessButtonMenuStyle

/// A menu style that displays a borderless button that toggles the display of
/// the menu's contents when pressed.
///
/// Use ``MenuStyle/borderlessButton`` to construct this style.
@available(iOS, introduced: 14.0, deprecated: 100000.0, message: "Use .menuStyle(.button) and .buttonStyle(.borderless).")
@available(macOS, introduced: 11.0, deprecated: 100000.0, message: "Use .menuStyle(.button) and .buttonStyle(.borderless).")
@available(tvOS, introduced: 17.0, deprecated: 100000.0, message: "Use .menuStyle(.button) and .buttonStyle(.borderless).")
@available(watchOS, unavailable)
@available(visionOS, introduced: 1.0, deprecated: 100000.0, message: "Use .menuStyle(.button) and .buttonStyle(.borderless).")
public struct BorderlessButtonMenuStyle: MenuStyle {
    var legacyShowIndicator: Bool?

    @Environment(\.menuIndicatorVisibility)
    private var menuIndicatorVisibility: Visibility

    @Environment(\.menuTitleVisibility)
    private var menuTitleVisibility: Visibility

    /// Creates a borderless button menu style.
    nonisolated public init() {
        self.legacyShowIndicator = nil
    }

    /// Creates a borderless button menu style, specifying whether to show a
    /// visual menu indicator.
    ///
    /// - Parameter showsMenuIndicator: A Boolean that indicates whether the
    ///     button should include a visual indicator that it represents a menu,
    ///     such as an arrow.
    @available(iOS, unavailable)
    @available(macOS, introduced: 11.0, deprecated: 12.0, message: "Use ``View/menuIndicator(_)`` instead.")
    @available(visionOS, unavailable)
    nonisolated public init(showsMenuIndicator: Bool) {
        self.legacyShowIndicator = showsMenuIndicator
    }

    @MainActor
    @preconcurrency
    public func makeBody(configuration: Configuration) -> some View {
        #if os(macOS)
        let showsMenuIndicator = legacyShowIndicator ?? (menuIndicatorVisibility != .hidden)
        if let primaryAction = configuration.primaryAction {
            AppKitSegmentedMenu(
                style: .borderless,
                showsMenuIndicator: showsMenuIndicator,
                primaryAction: primaryAction,
                onMenuPresentationChanged: configuration.onPresentationChanged
            ) {
                configuration.content
            } label: {
                configuration.label
            }
        } else {
            AppKitMenu(
                style: .borderless,
                showsMenuIndicator: showsMenuIndicator,
                onMenuPresentationChanged: configuration.onPresentationChanged
            ) {
                configuration.content
            } label: {
                configuration.label
            }
        }
        #elseif os(iOS) || os(visionOS)
        StaticIf(idiom: .mac) {
            iOSMenu(configuration)
                .uikitButtonConfiguration(.borderless())
        } else: {
            iOSMenu(configuration)
                .uikitButtonStyle(BorderlessButtonStyle())
        }
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    #if os(iOS) || os(visionOS)
    private func iOSMenu(_ configuration: Configuration) -> some View {
        UIKitMenuButton(
            action: configuration.primaryAction,
            isPopUpButton: false,
            flexibleDimensions: [],
            menuTitleVisibility: menuTitleVisibility,
            menuIndicatorVisibility: menuIndicatorVisibility,
            onPresentationChanged: configuration.onPresentationChanged
        ) {
            configuration.content
        } label: {
            configuration.label
                // TODO: Apply ToolbarButtonLabelModifier in ToolbarStyleContext
                // requiring CreatesToolbarSafeAreaInsetPredicate.Inverted.
                .modifier(
                    ButtonShapesModifier()
                        .requiring(InterfaceIdiomPredicate<VisionInterfaceIdiom>.Inverted.self)
                )
        }
        // TODO: Apply ToolbarButtonContentModifier in ToolbarStyleContext.
        .allowsToolbarItemBridging(options: .item)
    }
    #endif
}

@available(*, unavailable)
extension BorderlessButtonMenuStyle: Sendable {}

#if os(iOS) || os(visionOS)

// MARK: - ButtonShapesModifier

private struct ButtonShapesModifier: ViewModifier {
    @Environment(\.tintColor)
    private var controlTint: Color?

    @Environment(\.accessibilityShowButtonShapes)
    private var showsShapes: Bool

    func body(content: Content) -> some View {
        content.underline(showsShapes, color: controlTint)
    }
}

#endif
