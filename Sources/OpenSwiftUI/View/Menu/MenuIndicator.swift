//
//  MenuIndicator.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 8A4EB52FB1AAB7E2973A8AE4B2C37BB3 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - EnvironmentValues + menuIndicatorVisibility

@available(OpenSwiftUI_v3_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension EnvironmentValues {
    /// The menu indicator visibility to apply to controls within a view.
    ///
    /// - Note: On tvOS, the standard button styles do not include a menu
    ///         indicator, so this modifier will have no effect when using a
    ///         built-in button style. You can implement an indicator in your
    ///         own ``ButtonStyle`` implementation by checking the value of this
    ///         environment value.
    public var menuIndicatorVisibility: Visibility {
        get { self[MenuIndicatorVisibilityKey.self] }
        set { self[MenuIndicatorVisibilityKey.self] = newValue }
    }
}

// MARK: - View + menuIndicator

@available(OpenSwiftUI_v3_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension View {
    /// Sets the menu indicator visibility for controls within this view.
    ///
    /// Use this modifier to override the default menu indicator
    /// visibility for controls in this view. For example, the code below
    /// creates a menu without an indicator:
    ///
    ///     Menu {
    ///         ForEach(history , id: \.self) { historyItem in
    ///             Button(historyItem.title) {
    ///                 self.openURL(historyItem.url)
    ///             }
    ///         }
    ///     } label: {
    ///         Label("Back", systemImage: "chevron.backward")
    ///             .labelStyle(.iconOnly)
    ///     } primaryAction: {
    ///         if let last = history.last {
    ///             self.openURL(last.url)
    ///         }
    ///     }
    ///     .menuIndicator(.hidden)
    ///
    /// - Note: On tvOS, the standard button styles do not include a menu
    ///         indicator, so this modifier will have no effect when using a
    ///         built-in button style. You can implement an indicator in your
    ///         own ``ButtonStyle`` implementation by checking the value of the
    ///         `menuIndicatorVisibility` environment value.
    ///
    /// - Parameter visibility: The menu indicator visibility to apply.
    @inlinable
    nonisolated public func menuIndicator(_ visibility: Visibility) -> some View {
        environment(\.menuIndicatorVisibility, visibility)
    }
}

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    nonisolated public func menuIndicatorProminenceReduced(_ isReduced: Bool) -> some View {
        environment(\.menuIndicatorProminenceReduced, isReduced)
    }
}

// MARK: - Keys

private struct MenuIndicatorVisibilityKey: EnvironmentKey {
    static let defaultValue: Visibility = .automatic
}

private struct ReducedMenuIndicatorProminence: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    var menuIndicatorProminenceReduced: Bool {
        get { self[ReducedMenuIndicatorProminence.self] }
        set { self[ReducedMenuIndicatorProminence.self] = newValue }
    }
}

// MARK: - CachedEnvironment.ID + menuIndicatorVisibility

extension CachedEnvironment.ID {
    static let menuIndicatorVisibility: CachedEnvironment.ID = .init()
}

extension _GraphInputs {
    var menuIndicatorVisibility: Attribute<Visibility> {
        mapEnvironment(id: .menuIndicatorVisibility) { $0.menuIndicatorVisibility }
    }
}
