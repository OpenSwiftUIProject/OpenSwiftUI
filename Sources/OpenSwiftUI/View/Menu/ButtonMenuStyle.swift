//
//  ButtonMenuStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by AccessoryBarButtonMenuStyle)

@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - MenuStyle + ButtonMenuStyle

@available(OpenSwiftUI_v4_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension MenuStyle where Self == ButtonMenuStyle {
    /// A menu style that displays a button that toggles the display of
    /// the menu's contents when pressed.
    ///
    /// On macOS, the button displays an arrow to indicate that it presents a
    /// menu.
    ///
    /// Pressing and then dragging into the contents activates the selected
    /// action on release.
    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public static var button: ButtonMenuStyle {
        .init()
    }
}

// MARK: - ButtonMenuStyle

/// A menu style that displays a button that toggles the display of the
/// menu's contents when pressed.
///
/// Use ``MenuStyle/button`` to construct this style.
@available(OpenSwiftUI_v4_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
public struct ButtonMenuStyle: MenuStyle {
    /// Creates a button menu style.
    nonisolated public init() {
        _openSwiftUIEmptyStub()
    }

    @MainActor
    @preconcurrency
    public func makeBody(configuration: Configuration) -> some View {
        Menu(
            label: configuration.label,
            content: configuration.content.buttonStyle(DefaultButtonStyle()),
            primaryAction: configuration.primaryAction,
            onPresentationChanged: configuration.onPresentationChanged
        )
        .modifier(
            MenuStyleModifier(style: _PlainButtonMenuStyle())
                .requiring(ButtonStylePredicate<PlainButtonStyle>.self)
        )
        .modifier(
            MenuStyleModifier(style: BorderlessButtonMenuStyle())
                .requiring(ButtonStylePredicate<BorderlessButtonStyle>.self)
        )
        .modifier(
            MenuStyleModifier(style: _BorderedButtonMenuStyle(isProminent: false))
                .requiring(ButtonStylePredicate<BorderedButtonStyle>.self)
        )
        .modifier(
            MenuStyleModifier(style: _BorderedButtonMenuStyle(isProminent: true))
                .requiring(ButtonStylePredicate<BorderedProminentButtonStyle>.self)
        )
        // TODO: On macOS, apply AccessoryBarButtonMenuStyle for
        // ButtonStylePredicate<AccessoryBarButtonStyle> and
        // AccessoryBarActionButtonMenuStyle for
        // ButtonStylePredicate<AccessoryBarActionButtonStyle>.
        .modifier(
            MenuStyleModifier(style: CustomButtonMenuStyle())
                .requiring(Semantics.ClientButtonStyleMenuComposition.self)
        )
        .menuStyle(Automatic())
    }

    struct Automatic: MenuStyle {
        func makeBody(configuration: Configuration) -> some View {
            #if os(macOS)
            Menu(configuration)
                .menuStyle(_BorderedButtonMenuStyle(isProminent: false))
            #elseif os(iOS) || os(visionOS)
            Menu(configuration)
                .modifier(
                    MenuStyleModifier(style: _BorderedButtonMenuStyle(isProminent: false))
                        .requiring(InterfaceIdiomPredicate<MacInterfaceIdiom>.self)
                )
                .menuStyle(BorderlessButtonMenuStyle(), in: .toolbar)
                .menuStyle(ConditionallyBorderedMenuButtonStyle())
            #else
            _openSwiftUIPlatformUnimplementedFailure()
            #endif
        }
    }
}

@available(*, unavailable)
extension ButtonMenuStyle: Sendable {}

// MARK: - ConditionallyBorderedMenuButtonStyle

#if os(iOS) || os(visionOS)
struct ConditionallyBorderedMenuButtonStyle: MenuStyle {
    @Environment(\.accessibilityShowButtonShapes)
    private var showShapes: Bool

    func makeBody(configuration: Configuration) -> some View {
        if showShapes {
            Menu(configuration)
                .menuStyle(_BorderedButtonMenuStyle(isProminent: false))
        } else {
            Menu(configuration)
                .menuStyle(BorderlessButtonMenuStyle())
        }
    }
}
#endif
