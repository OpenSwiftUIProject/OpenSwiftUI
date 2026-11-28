//
//  MenuActionDismissBehavior.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 96F6635CF3A64CD657778639D5D67D32 (SwiftUI)

public import OpenSwiftUICore

extension View {
    /// Tells a menu whether to dismiss after performing an action.
    ///
    /// Use this modifier to control the dismissal behavior of a menu.
    /// In the example below, the menu doesn't dismiss after someone
    /// chooses either the increase or decrease action:
    ///
    ///     Menu("Font size") {
    ///         Button(action: increase) {
    ///             Label("Increase", systemImage: "plus.magnifyingglass")
    ///         }
    ///         .menuActionDismissBehavior(.disabled)
    ///
    ///         Button("Reset", action: reset)
    ///
    ///         Button(action: decrease) {
    ///             Label("Decrease", systemImage: "minus.magnifyingglass")
    ///         }
    ///         .menuActionDismissBehavior(.disabled)
    ///     }
    ///
    /// You can use this modifier on any controls that present a menu, like a
    /// ``Picker`` that uses the ``PickerStyle/menu`` style or a
    /// ``ControlGroup``. For example, the code below creates a picker that
    /// disables dismissal when someone selects one of the options:
    ///
    ///     Picker("Flavor", selection: $selectedFlavor) {
    ///         ForEach(Flavor.allCases) { flavor in
    ///             Text(flavor.rawValue.capitalized)
    ///                 .tag(flavor)
    ///         }
    ///     }
    ///     .pickerStyle(.menu)
    ///     .menuActionDismissBehavior(.disabled)
    ///
    /// You can also use this modifier on context menus. The example below
    /// creates a context menu that stays presented after someone selects an
    /// action to run:
    ///
    ///     Text("Favorite Card Suit")
    ///         .padding()
    ///         .contextMenu {
    ///             Button("♥️ - Hearts", action: increaseHeartsCount)
    ///             Button("♣️ - Clubs", action: increaseClubsCount)
    ///             Button("♠️ - Spades", action: increaseSpadesCount)
    ///             Button("♦️ - Diamonds", action: increaseDiamondsCount)
    ///         }
    ///         .menuActionDismissBehavior(.disabled)
    ///
    /// - Parameter dismissal: The menu action dismissal behavior to apply.
    ///
    /// - Returns: A view that has the specified menu dismissal behavior.
    @available(OpenSwiftUI_v4_4, *)
    nonisolated public func menuActionDismissBehavior(_ behavior: MenuActionDismissBehavior) -> some View {
        environment(\.menuActionDismissBehavior, behavior)
    }
}

/// The set of menu dismissal behavior options.
///
/// Configure the menu dismissal behavior for a view hierarchy using the
/// ``View/menuActionDismissBehavior(_:)`` view modifier.
@available(OpenSwiftUI_v4_4, *)
public struct MenuActionDismissBehavior: Equatable {
    /// Use the a dismissal behavior that's appropriate for the given context.
    ///
    /// In most cases, the default behavior is ``enabled``. There are some
    /// cases, like ``Stepper``, that use ``disabled`` by default.
    public static let automatic = Self(guts: .automatic)

    /// Always dismiss the presented menu after performing an action.
    public static let enabled = Self(guts: .enabled)

    /// Never dismiss the presented menu after performing an action.
    @available(OpenSwiftUI_tvOS_v5_0, *)
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    public static let disabled = Self(guts: .disabled)

    let guts: Guts

    enum Guts {
        case automatic
        case enabled
        case disabled
    }
}

@available(*, unavailable)
extension MenuActionDismissBehavior: Sendable {}

extension EnvironmentValues {
    var menuActionDismissBehavior: MenuActionDismissBehavior {
        get { self[MenuActionDismissBehaviorKey.self] }
        set { self[MenuActionDismissBehaviorKey.self] = newValue }
    }
}

private struct MenuActionDismissBehaviorKey: EnvironmentKey {
    static let defaultValue = MenuActionDismissBehavior.automatic
}

@available(iOS, introduced: 16.0, deprecated: 17.0, message: "Use `menuActionDismissBehavior(.disabled)` instead")
@available(macOS, unavailable)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
extension View {
    @_spi(Private)
    nonisolated public func actionKeepsMenuPresented(_ keepsMenuPresented: Bool = true) -> some View {
        environment(\.menuActionDismissBehavior, keepsMenuPresented ? .disabled : .automatic)
    }
}
