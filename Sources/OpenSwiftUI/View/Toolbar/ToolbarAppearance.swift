//
//  ToolbarAppearance.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: F9FA07C36CE4522121137F5CA701C8A5 (SwiftUI)

public import OpenSwiftUICore

// MARK: - ToolbarBackgroundVisibility

package struct ToolbarBackgroundVisibility: Equatable {
    enum Role: Hashable {
        case automatic
        case visible
        case visibleOnScroll
        case hidden
    }

    var role: Role

    init(role: Role) {
        self.role = role
    }

    package static var automatic: ToolbarBackgroundVisibility {
        ToolbarBackgroundVisibility(role: .automatic)
    }

    package static var visible: ToolbarBackgroundVisibility {
        ToolbarBackgroundVisibility(role: .visible)
    }

    package static var visibleOnScroll: ToolbarBackgroundVisibility {
        ToolbarBackgroundVisibility(role: .visibleOnScroll)
    }

    package static var hidden: ToolbarBackgroundVisibility {
        ToolbarBackgroundVisibility(role: .hidden)
    }

    package init(_ visibility: Visibility) {
        switch visibility {
        case .automatic:
            self.role = .automatic
        case .visible:
            self.role = .visible
        case .hidden:
            self.role = .hidden
        }
    }
}

// MARK: - Environment & FocusedValues

#if os(iOS) || os(visionOS)
extension EnvironmentValues {
    private struct AllowsToolbarConversionKey: EnvironmentKey {
        static let defaultValue = true
    }

    package var allowsNavigationBarToToolbarConversion: Bool {
        get { self[AllowsToolbarConversionKey.self] }
        set { self[AllowsToolbarConversionKey.self] = newValue }
    }
}
#endif

extension FocusedValues {
    fileprivate struct __Key_toolbarVisibility: FocusedValueKey {
        typealias Value = Visibility
    }

    package var toolbarVisibility: Visibility? {
        get { self[__Key_toolbarVisibility.self] }
        set { self[__Key_toolbarVisibility.self] = newValue }
    }
}

// MARK: - View Modifiers

extension View {
    /// Specifies the preferred shape style of the background of a bar managed
    /// by OpenSwiftUI.
    ///
    /// The preferred style flows up to the nearest container that
    /// renders a bar. This could be a ``NavigationView`` or ``TabView``
    /// in iOS, or the root view of a ``WindowGroup`` in macOS. This example
    /// shows a view that renders the navigation bar with a blue background
    /// and dark color scheme.
    ///
    ///     NavigationView {
    ///         ContentView()
    ///             .toolbarBackground(.white)
    ///             .toolbarColorScheme(.dark)
    ///     }
    ///
    /// You can provide multiple ``ToolbarPlacement`` instances to customize
    /// multiple bars at once.
    ///
    ///     TabView {
    ///         NavigationView {
    ///             ContentView()
    ///                 .toolbarBackground(
    ///                     .blue, for: .navigationBar, .tabBar)
    ///                 .toolbarColorScheme(
    ///                     .dark, for: .navigationBar, .tabBar)
    ///         }
    ///     }
    ///
    /// When used within a ``TabView``, the specified style will be
    /// preferred while the tab is currently active. You can use a ``Group``
    /// to specify the same preferred background for every tab.
    ///
    ///     TabView {
    ///         Group {
    ///             MainView()
    ///             SettingsView()
    ///         }
    ///         .toolbarBackground(.blue, for: .tabBar)
    ///     }
    ///
    /// Depending on the specified bars, the requested style may not be able to
    /// be fullfilled.
    ///
    /// - Parameters:
    ///   - style: The style to display as the background of the bar.
    ///   - bars: The bars to use the style for or
    ///     ``ToolbarPlacement/automatic`` if empty.
    @available(OpenSwiftUI_v4_0, *)
    nonisolated public func toolbarBackground<S>(
        _ style: S,
        for bars: ToolbarPlacement...
    ) -> some View where S: ShapeStyle {
        modifier(
            ToolbarAppearanceModifier(
                background: AnyShapeStyle(style),
                bars: bars
            )
        )
    }

    @_spi(_)
    @available(OpenSwiftUI_v4_0, *)
    @available(*, deprecated, renamed: "toolbarBackground(_:for:)")
    @_disfavoredOverload
    nonisolated public func toolbarBackground<S>(
        _ style: S,
        in bars: ToolbarPlacement...
    ) -> some View where S: ShapeStyle {
        modifier(
            ToolbarAppearanceModifier(
                background: AnyShapeStyle(style),
                bars: bars
            )
        )
    }

    /// Specifies the preferred visibility of backgrounds on a bar managed by
    /// OpenSwiftUI.
    ///
    /// The preferred visibility flows up to the nearest container that
    /// renders a bar. This could be a ``NavigationView`` or ``TabView``
    /// in iOS, or the root view of a ``WindowGroup`` in macOS.
    ///
    /// In iOS, a value of ``ToolbarPlacement/automatic`` makes the visibility
    /// of a tab bar or navigation bar background depend on where a ``List`` or
    /// ``ScrollView`` settles. For example, when aligned to the bottom edge of
    /// of a scroll view's content, the background of a tab bar becomes
    /// transparent.
    ///
    /// Specify a value of ``Visibility/visible`` to ensure that the
    /// background of a bar remains visible regardless of where any scroll
    /// view or list stops scrolling.
    ///
    /// This example shows a view that prefers to always have the tab bar
    /// visible when the middle tab is selected:
    ///
    ///     TabView {
    ///         FirstTab()
    ///         MiddleTab()
    ///             .toolbarBackground(.visible, for: .tabBar)
    ///         LastTab()
    ///     }
    ///
    /// You can provide multiple placements to customize multiple bars
    /// at once, as in the following example:
    ///
    ///     TabView {
    ///         NavigationView {
    ///             ContentView()
    ///                 .toolbarBackground(
    ///                     .visible, for: .navigationBar, .tabBar)
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - visibility: The preferred visibility of the background of the bar.
    ///   - bars: The bars to update the color scheme of or
    ///     ``ToolbarPlacement/automatic`` if empty.
    @available(OpenSwiftUI_v4_0, *)
    @available(iOS, deprecated: 100000.0, renamed: "toolbarBackgroundVisibility(_:for:)")
    @available(macOS, deprecated: 100000.0, renamed: "toolbarBackgroundVisibility(_:for:)")
    @available(tvOS, deprecated: 100000.0, renamed: "toolbarBackgroundVisibility(_:for:)")
    @available(watchOS, deprecated: 100000.0, renamed: "toolbarBackgroundVisibility(_:for:)")
    @available(visionOS, deprecated: 100000.0, renamed: "toolbarBackgroundVisibility(_:for:)")
    nonisolated public func toolbarBackground(
        _ visibility: Visibility,
        for bars: ToolbarPlacement...
    ) -> some View {
        modifier(
            ToolbarAppearanceModifier(
                backgroundVisibility: ToolbarBackgroundVisibility(visibility),
                bars: bars,
                context: .toolbarBackgroundVisibility
            )
        )
    }

    /// Specifies the preferred visibility of backgrounds on a bar managed by
    /// OpenSwiftUI.
    ///
    /// The preferred visibility flows up to the nearest container that
    /// renders a bar. This could be a ``NavigationView`` or ``TabView``
    /// in iOS, or the root view of a ``WindowGroup`` in macOS.
    ///
    /// In iOS, a value of ``ToolbarPlacement/automatic`` makes the visibility
    /// of a tab bar or navigation bar background depend on where a ``List`` or
    /// ``ScrollView`` settles. For example, when aligned to the bottom edge of
    /// of a scroll view's content, the background of a tab bar becomes
    /// transparent.
    ///
    /// Specify a value of ``Visibility/visible`` to ensure that the
    /// background of a bar remains visible regardless of where any scroll
    /// view or list stops scrolling.
    ///
    /// This example shows a view that prefers to always have the tab bar
    /// visible when the middle tab is selected:
    ///
    ///     TabView {
    ///         FirstTab()
    ///         MiddleTab()
    ///             .toolbarBackgroundVisibility(.visible, for: .tabBar)
    ///         LastTab()
    ///     }
    ///
    /// You can provide multiple placements to customize multiple bars
    /// at once, as in the following example:
    ///
    ///     TabView {
    ///         NavigationView {
    ///             ContentView()
    ///                 .toolbarBackgroundVisibility(
    ///                     .visible, for: .navigationBar, .tabBar)
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - visibility: The preferred visibility of the background of the bar.
    ///   - bars: The bars to update the color scheme of or
    ///     ``ToolbarPlacement/automatic`` if empty.
    @available(OpenSwiftUI_v6_0, *)
    nonisolated public func toolbarBackgroundVisibility(
        _ visibility: Visibility,
        for bars: ToolbarPlacement...
    ) -> some View {
        modifier(
            ToolbarAppearanceModifier(
                backgroundVisibility: ToolbarBackgroundVisibility(visibility),
                bars: bars,
                context: .toolbarBackgroundVisibility
            )
        )
    }

    @_spi(_)
    @available(OpenSwiftUI_v4_0, *)
    @available(*, deprecated, renamed: "toolbarBackground(_:for:)")
    @_disfavoredOverload
    nonisolated public func toolbarBackground(
        _ visibility: Visibility,
        in bars: ToolbarPlacement...
    ) -> some View {
        modifier(
            ToolbarAppearanceModifier(
                backgroundVisibility: ToolbarBackgroundVisibility(visibility),
                bars: bars,
                context: .toolbarBackgroundVisibility
            )
        )
    }

    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    nonisolated public func toolbarBackgroundOpacity(
        _ opacity: Double,
        in bars: ToolbarPlacement...
    ) -> some View {
        modifier(
            ToolbarAppearanceModifier(
                backgroundOpacity: opacity,
                bars: bars
            )
        )
    }

    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    nonisolated public func toolbarBackgroundVisibilityOffset(
        _ offset: Double,
        for bars: ToolbarPlacement...
    ) -> some View {
        modifier(
            ToolbarAppearanceModifier(
                backgroundVisibilityOnScrollDistance: offset,
                bars: bars
            )
        )
    }

    /// Specifies the preferred color scheme of a bar managed by OpenSwiftUI.
    ///
    /// The preferred color scheme flows up to the nearest container
    /// that renders a bar. This could be a ``NavigationView`` or ``TabView``
    /// in iOS, or the root view of a ``WindowGroup`` in macOS. Pass in a value
    /// of nil to match the current system's color scheme.
    ///
    /// This examples shows a view that renders the navigation bar with a blue
    /// background and dark color scheme:
    ///
    ///     TabView {
    ///         NavigationView {
    ///             ContentView()
    ///                 .toolbarBackground(.blue)
    ///                 .toolbarColorScheme(.dark)
    ///         }
    ///         // other tabs...
    ///     }
    ///
    /// You can provide multiple ``ToolbarPlacement`` instances to customize
    /// multiple bars at once.
    ///
    ///     TabView {
    ///         NavigationView {
    ///             ContentView()
    ///                 .toolbarBackground(
    ///                     .blue, for: .navigationBar, .tabBar)
    ///                 .toolbarColorScheme(
    ///                     .dark, for: .navigationBar, .tabBar)
    ///         }
    ///     }
    ///
    /// Note that the provided color scheme is only respected while a
    /// background is visible in the requested bar. As the background becomes
    /// visible, the bar transitions from the color scheme of the app to the
    /// requested color scheme. You can ensure that the color scheme is always
    /// respected by specifying that the background of the bar always be
    /// visible.
    ///
    ///     NavigationView {
    ///         ContentView()
    ///             .toolbarBackground(.visible)
    ///             .toolbarColorScheme(.dark)
    ///     }
    ///
    /// Depending on the specified bars, the requested color scheme may not be
    /// able to be fullfilled.
    ///
    /// - Parameters:
    ///   - colorScheme: The preferred color scheme of the background
    ///     of the bar.
    ///   - bars: The bars to update the color scheme of or
    ///     ``ToolbarPlacement/automatic`` if empty.
    @available(OpenSwiftUI_v4_0, *)
    nonisolated public func toolbarColorScheme(
        _ colorScheme: ColorScheme?,
        for bars: ToolbarPlacement...
    ) -> some View {
        modifier(ToolbarAppearanceModifier(colorScheme: colorScheme, bars: bars))
    }

    @_spi(_)
    @available(OpenSwiftUI_v4_0, *)
    @available(*, deprecated, renamed: "toolbarColorScheme(_:for:)")
    @_disfavoredOverload
    nonisolated public func toolbarColorScheme(
        _ colorScheme: ColorScheme?,
        in bars: ToolbarPlacement...
    ) -> some View {
        modifier(ToolbarAppearanceModifier(colorScheme: colorScheme, bars: bars))
    }

    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    @available(iOS, unavailable)
    @available(visionOS, unavailable)
    @available(tvOS, unavailable)
    @available(macOS, unavailable)
    nonisolated public func toolbarLegibility(
        _ legibility: ToolbarLegibility,
        for bars: ToolbarPlacement...
    ) -> some View {
        modifier(ToolbarAppearanceModifier(toolbarLegibility: legibility, bars: bars))
    }

    /// Specifies the visibility of a bar managed by OpenSwiftUI.
    ///
    /// The preferred visibility flows up to the nearest container
    /// that renders a bar. This could be a ``NavigationView`` or ``TabView``
    /// in iOS, or the root view of a ``WindowGroup`` in macOS.
    ///
    /// This examples shows a view that hides the navigation bar on iOS, or the
    /// window toolbar items on macOS.
    ///
    ///     NavigationView {
    ///         ContentView()
    ///             .toolbar(.hidden)
    ///     }
    ///
    /// To hide the entire titlebar on macOS, use this modifier with
    /// ``ToolbarPlacement/windowToolbar`` placement.
    ///
    ///     NavigationView {
    ///         ContentView()
    ///             .toolbar(.hidden, for: .windowToolbar)
    ///     }
    ///
    /// You can provide multiple ``ToolbarPlacement`` instances to hide
    /// multiple bars at once.
    ///
    ///     TabView {
    ///         NavigationView {
    ///             ContentView()
    ///                 .toolbar(
    ///                     .hidden, for: .navigationBar, .tabBar)
    ///         }
    ///     }
    ///
    /// > Note: In macOS, if you provide ``ToolbarCommands`` to the scene
    ///   of your app, this modifier disables the toolbar visibility command
    ///   while the value of the modifier is not ``ToolbarPlacement/automatic``.
    ///
    /// Depending on the specified bars, the requested visibility may not be
    /// able to be fulfilled.
    ///
    /// - Parameters:
    ///   - visibility: The preferred visibility of the bar.
    ///   - bars: The bars to update the visibility of or
    ///     ``ToolbarPlacement/automatic`` if empty.
    @available(OpenSwiftUI_v4_0, *)
    @available(iOS, deprecated: 100000.0, renamed: "toolbarVisibility(_:for:)")
    @available(macOS, deprecated: 100000.0, renamed: "toolbarVisibility(_:for:)")
    @available(tvOS, deprecated: 100000.0, renamed: "toolbarVisibility(_:for:)")
    @available(watchOS, deprecated: 100000.0, renamed: "toolbarVisibility(_:for:)")
    @available(visionOS, deprecated: 100000.0, renamed: "toolbarVisibility(_:for:)")
    nonisolated public func toolbar(
        _ visibility: Visibility,
        for bars: ToolbarPlacement...
    ) -> some View {
        let modified = modifier(
            ToolbarAppearanceModifier(
                visibility: visibility,
                bars: bars,
                context: .toolbarVisibility
            )
        )
        #if os(macOS)
        return modified.focusedSceneValue(\.toolbarVisibility, visibility)
        #else
        return modified
        #endif
    }

    /// Specifies the visibility of a bar managed by OpenSwiftUI.
    ///
    /// The preferred visibility flows up to the nearest container
    /// that renders a bar. This could be a ``NavigationView`` or ``TabView``
    /// in iOS, or the root view of a ``WindowGroup`` in macOS.
    ///
    /// This examples shows a view that hides the navigation bar on iOS, or the
    /// window toolbar items on macOS.
    ///
    ///     NavigationView {
    ///         ContentView()
    ///             .toolbarVisibility(.hidden)
    ///     }
    ///
    /// To hide the entire titlebar on macOS, use this modifier with
    /// ``ToolbarPlacement/windowToolbar`` placement.
    ///
    ///     NavigationView {
    ///         ContentView()
    ///             .toolbarVisibility(.hidden, for: .windowToolbar)
    ///     }
    ///
    /// You can provide multiple ``ToolbarPlacement`` instances to hide
    /// multiple bars at once.
    ///
    ///     TabView {
    ///         NavigationView {
    ///             ContentView()
    ///                 .toolbarVisibility(
    ///                     .hidden, for: .navigationBar, .tabBar)
    ///         }
    ///     }
    ///
    /// > Note: In macOS, if you provide ``ToolbarCommands`` to the scene
    ///   of your app, this modifier disables the toolbar visibility command
    ///   while the value of the modifier is not ``ToolbarPlacement/automatic``.
    ///
    /// Depending on the specified bars, the requested visibility may not be
    /// able to be fulfilled.
    ///
    /// - Parameters:
    ///   - visibility: The preferred visibility of the bar.
    ///   - bars: The bars to update the visibility of or
    ///     ``ToolbarPlacement/automatic`` if empty.
    @available(OpenSwiftUI_v6_0, *)
    nonisolated public func toolbarVisibility(
        _ visibility: Visibility,
        for bars: ToolbarPlacement...
    ) -> some View {
        let modified = modifier(
            ToolbarAppearanceModifier(
                visibility: visibility,
                bars: bars,
                context: .toolbarVisibility
            )
        )
        #if os(macOS)
        return modified.focusedSceneValue(\.toolbarVisibility, visibility)
        #else
        return modified
        #endif
    }

    @_spi(_)
    @available(OpenSwiftUI_v4_0, *)
    @available(*, deprecated, renamed: "toolbar(_:for:)")
    @_disfavoredOverload
    nonisolated public func toolbar(
        _ visibility: Visibility,
        in bars: ToolbarPlacement...
    ) -> some View {
        let modified = modifier(
            ToolbarAppearanceModifier(
                visibility: visibility,
                bars: bars,
                context: .toolbarVisibility
            )
        )
        #if os(macOS)
        return modified.focusedSceneValue(\.toolbarVisibility, visibility)
        #else
        return modified
        #endif
    }

    /// Specifies the preferred foreground style of bars managed by OpenSwiftUI.
    ///
    /// This examples shows a view that renders the navigation bar
    /// with a blue foreground color.
    ///
    ///     NavigationStack {
    ///         ContentView()
    ///             .navigationTitle("Blue")
    ///             .toolbarForegroundStyle(
    ///                 .blue, for: .navigationBar)
    ///     }
    ///
    @available(OpenSwiftUI_watchOS_v4_0, *)
    @_spi_available(iOS, introduced: 16.0)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    nonisolated public func toolbarForegroundStyle<S>(
        _ style: S,
        for bars: ToolbarPlacement...
    ) -> some View where S: ShapeStyle {
        modifier(ToolbarAppearanceModifier(foregroundStyle: AnyShapeStyle(style), bars: bars))
    }

    @_spi(Private)
    @available(OpenSwiftUI_v4_0, *)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(*, deprecated, renamed: "toolbarForegroundStyle(_:for:)")
    @_disfavoredOverload
    nonisolated public func toolbarForegroundStyle<S>(
        _ style: S,
        in bars: ToolbarPlacement...
    ) -> some View where S: ShapeStyle {
        modifier(ToolbarAppearanceModifier(foregroundStyle: AnyShapeStyle(style), bars: bars))
    }

    @_spi(Private)
    @available(OpenSwiftUI_v4_0, *)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    nonisolated public func avoidNavigationBarToToolbarConversion() -> some View {
        #if os(iOS) || os(visionOS)
        environment(\.allowsNavigationBarToToolbarConversion, false)
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }
}
