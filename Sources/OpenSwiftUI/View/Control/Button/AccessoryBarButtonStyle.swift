//
//  AccessoryBarButtonStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

public import OpenSwiftUICore

@available(OpenSwiftUI_v5_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension PrimitiveButtonStyle where Self == AccessoryBarButtonStyle {
    /// A button style that is typically used in the context of an accessory
    /// toolbar (sometimes refererred to as a "scope bar"), for buttons that
    /// narrow the focus of a search or other operation.
    ///
    /// This is the default button style for views in accessory toolbars,
    /// created with `ToolbarItemPlacement.init(id:_)`, and for searchable
    /// scopes.
    ///
    /// This style will also affect button style `Toggle`s, as well as
    /// button style `Picker`s and `Menu`s.
    ///
    ///     HStack(alignment: .firstTextBaseline) {
    ///         Button("Button") {}
    ///
    ///         Toggle("Toggle", isOn: $isToggleOn)
    ///             .toggleStyle(.button)
    ///
    ///         Picker("Picker", selection: $selection) {
    ///             Text("Option 1").tag(0)
    ///             Text("Option 2").tag(1)
    ///         }
    ///
    ///         Picker("Inline Picker", selection: $selection) {
    ///             Text("Option 1").tag(0)
    ///             Text("Option 2").tag(1)
    ///         }
    ///         .pickerStyle(.inline)
    ///
    ///         Menu("Menu") {
    ///             Button("Item") {}
    ///         }
    ///     }
    ///     .buttonStyle(.accessoryBar)
    ///
    public static var accessoryBar: AccessoryBarButtonStyle { .init() }
}

// MARK: - AccessoryBarButtonStyle

/// A button style that you use for actions in an accessory toolbar that
/// narrow the focus of a search or other operation.
///
/// This is the default button style for views in accessory toolbars,
/// which you create with ``ToolbarItemPlacement/init(id:)``,
/// and for searchable scopes.
/// This style also affects other view types that you apply a button style
/// to, like ``Toggle``, ``Picker``, and ``Menu`` instances.
///
/// Use ``PrimitiveButtonStyle/accessoryBar`` to construct this style.
@available(OpenSwiftUI_v5_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct AccessoryBarButtonStyle: PrimitiveButtonStyle {
    /// Creates an accessory toolbar style
    public init() {
        _openSwiftUIEmptyStub()
    }

    public func makeBody(configuration: Configuration) -> some View {
        #if os(macOS)
        Button(configuration)
            .buttonStyle(AppKitButtonStyle(appearance: .init(
                bezelStyle: .accessoryBar,
                tint: nil,
                isInToolbar: true
            )))
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }
}

@available(*, unavailable)
extension AccessoryBarButtonStyle: Sendable {}

@available(OpenSwiftUI_v5_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension PrimitiveButtonStyle where Self == AccessoryBarActionButtonStyle {
    /// A button style that you use for extra actions in an accessory toolbar.
    ///
    /// Use this style for buttons that perform extra actions relative to the
    /// accessory toolbar's main functions, like adding or editing filters.
    /// This style also affects other view types that you apply a button style
    /// to, like ``Toggle``, ``Picker``, and ``Menu`` instances.
    public static var accessoryBarAction: AccessoryBarActionButtonStyle { .init() }
}

// MARK: - AccessoryBarActionButtonStyle

/// A button style that you use for extra actions in an accessory toolbar.
///
/// Use this style for buttons that perform extra actions relative to the
/// accessory toolbar's main functions, like adding or editing filters.
/// This style also affects other view types that you apply a button style to,
/// like ``Toggle``, ``Picker``, and ``Menu`` instances.
///
/// Use ``PrimitiveButtonStyle/accessoryBarAction`` to construct this style.
@available(OpenSwiftUI_v5_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct AccessoryBarActionButtonStyle: PrimitiveButtonStyle {
    /// Creates an accessory toolbar action button style
    public init() {
        _openSwiftUIEmptyStub()
    }

    public func makeBody(configuration: Configuration) -> some View {
        #if os(macOS)
        Button(configuration)
            .buttonStyle(AppKitButtonStyle(appearance: .accessoryBarAction))
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }
}

@available(*, unavailable)
extension AccessoryBarActionButtonStyle: Sendable {}
