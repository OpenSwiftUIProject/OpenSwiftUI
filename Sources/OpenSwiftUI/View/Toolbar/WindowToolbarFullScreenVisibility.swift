//
//  WindowToolbarFullScreenVisibility.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

public import OpenSwiftUICore

// MARK: - View + windowToolbarFullScreenVisibility

@available(OpenSwiftUI_v6_0, *)
extension View {
    /// Configures the visibility of the window toolbar when the window enters
    /// full screen mode.
    ///
    /// By default, the window toolbar will show at the top of the display,
    /// above the window's contents.
    ///
    /// You can use this modifier to override the default behavior.
    ///
    /// For example, you can specify that the window toolbar should be hidden
    /// by default, and only show once the mouse moves into the area occupied
    /// by the menu bar:
    ///
    ///     struct RootView: View {
    ///         var body: some View {
    ///             ContentView()
    ///                 .toolbar {
    ///                     ...
    ///                 }
    ///                 .windowToolbarFullScreenVisibility(.onHover)
    ///         }
    ///     }
    ///
    /// - Parameter visibility: The visibility to use for the window toolbar in
    ///   full screen mode.
    nonisolated public func windowToolbarFullScreenVisibility(
        _ visibility: WindowToolbarFullScreenVisibility
    ) -> some View {
        #if os(macOS)
        modifier(ToolbarAppearanceModifier(fullScreenVisibility: visibility, bars: [.windowToolbar]))
        #else
        self
        #endif
    }
}

// MARK: - WindowToolbarFullScreenVisibility

/// The visibility of the window toolbar with respect to full screen mode.
///
/// Use values of this type in conjunction with the
/// ``View/windowToolbarFullScreenVisibility(_:)`` modifier to configure how
/// the window toolbar displays itself when the window enters full screen mode.
///
/// For example, you can specify that the window toolbar should be hidden by
/// default, and only show when the mouse moves into the area occupied by the
/// menu bar:
///
///     struct RootView: View {
///         var body: some View {
///             ContentView()
///                 .toolbar {
///                     ...
///                 }
///                 .windowToolbarFullScreenVisibility(.onHover)
///         }
///     }
///
@available(OpenSwiftUI_v6_0, *)
public struct WindowToolbarFullScreenVisibility: Sendable {
    enum Role: Hashable, Sendable {
        case automatic
        case visible
        case onHover
    }

    var role: Role

    /// The window toolbar visibility will be defined by the system default
    /// behavior.
    public static let automatic = WindowToolbarFullScreenVisibility(role: .automatic)

    /// Prefer to show window toolbar when the window is in full screen mode.
    ///
    /// This has no effect if the toolbar is completely hidden, i.e. setting
    /// the visibility to `hidden` for `windowToolbar` placements using
    /// ``View/toolbarVisibility(_:for:)`` will cause the toolbar to remain
    /// completely hidden, even in full screen.
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    public static let visible = WindowToolbarFullScreenVisibility(role: .visible)

    @_spi(_)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    public static let always = WindowToolbarFullScreenVisibility(role: .visible)

    /// Hide the window toolbar in full screen mode by default. It will reveal
    /// itself when the mouse moves into the area occupied by the menu bar.
    ///
    /// This has no effect if the toolbar is completely hidden, i.e. setting
    /// the visibility to `hidden` for `windowToolbar` placements using
    /// ``View/toolbarVisibility(_:for:)`` will cause the toolbar to remain
    /// completely hidden, even in full screen.
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    public static let onHover = WindowToolbarFullScreenVisibility(role: .onHover)
}

// MARK: - FullScreenToolbarBehavior

@_spi(Private)
@available(OpenSwiftUI_v5_1, *)
@available(iOS, deprecated: 18.0, renamed: "WindowToolbarFullScreenVisibility")
@available(macOS, deprecated: 15.0, renamed: "WindowToolbarFullScreenVisibility")
@available(tvOS, deprecated: 18.0, renamed: "WindowToolbarFullScreenVisibility")
@available(watchOS, deprecated: 11.0, renamed: "WindowToolbarFullScreenVisibility")
@available(visionOS, deprecated: 2.0, renamed: "WindowToolbarFullScreenVisibility")
public struct FullScreenToolbarBehavior {
    var role: WindowToolbarFullScreenVisibility.Role

    public static let automatic = FullScreenToolbarBehavior(role: .automatic)

    public static let showsWithWindow = FullScreenToolbarBehavior(role: .visible)

    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public static let showsWithMenuBar = FullScreenToolbarBehavior(role: .onHover)
}

@_spi(Private)
@available(*, unavailable)
extension FullScreenToolbarBehavior: Sendable {}

@_spi(Private)
@available(OpenSwiftUI_v5_1, *)
extension View {
    @available(iOS, deprecated: 18.0, renamed: "windowToolbarFullScreenVisibility(_:)")
    @available(macOS, deprecated: 15.0, renamed: "windowToolbarFullScreenVisibility(_:)")
    @available(tvOS, deprecated: 18.0, renamed: "windowToolbarFullScreenVisibility(_:)")
    @available(watchOS, deprecated: 11.0, renamed: "windowToolbarFullScreenVisibility(_:)")
    @available(visionOS, deprecated: 2.0, renamed: "windowToolbarFullScreenVisibility(_:)")
    nonisolated public func fullScreenToolbarBehavior(
        _ behavior: FullScreenToolbarBehavior
    ) -> some View {
        #if os(macOS)
        modifier(
            ToolbarAppearanceModifier(
                fullScreenVisibility: WindowToolbarFullScreenVisibility(role: behavior.role),
                bars: [.windowToolbar]
            )
        )
        #else
        self
        #endif
    }
}
