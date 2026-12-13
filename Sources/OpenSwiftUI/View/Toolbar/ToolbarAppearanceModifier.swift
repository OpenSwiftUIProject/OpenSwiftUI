//
//  ToolbarAppearanceModifier.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 3D0A5FA8455C04EDCEBBD3CEA14D2692 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - ToolbarLegibility

@_spi(Private)
@available(OpenSwiftUI_watchOS_v5_0, *)
public struct ToolbarLegibility: Hashable {
    enum Role: Hashable {
        case unspecified
        case standard
        case fullscreen
    }

    var role: Role

    public static var standard: ToolbarLegibility {
        ToolbarLegibility(role: .standard)
    }

    public static var fullscreen: ToolbarLegibility {
        ToolbarLegibility(role: .fullscreen)
    }
}

@_spi(Private)
@available(*, unavailable)
extension ToolbarLegibility: Sendable {}

// MARK: - ToolbarAppearanceModificationContext

enum ToolbarAppearanceModificationContext: Hashable {
    case toolbarVisibility
    case toolbarBackgroundVisibility
}

extension ToolbarPlacement {
    func resolve(context: ToolbarAppearanceModificationContext?) -> ToolbarPlacement {
        #if os(macOS)
        switch storage {
        case .role(let role):
            if role == .windowToolbar,
               context == .toolbarVisibility,
               !_SemanticFeature_v6.isEnabled {
                return ToolbarPlacement(storage: .role(.windowToolbarItems))
            }
            return self
        case .automatic:
            if context == .toolbarVisibility {
                return ToolbarPlacement(storage: .role(.windowToolbarItems))
            } else {
                return ToolbarPlacement(storage: .role(.windowToolbar))
            }
        }
        #else
        switch storage {
        case .role:
            return self
        case .automatic:
            return ToolbarPlacement(storage: .role(.navigationBar))
        }
        #endif
    }
}

// MARK: - ToolbarAppearanceConfiguration

package struct ToolbarAppearanceConfiguration: Equatable {
    package var allowsUpdates: Bool = true
    package var visibility: Visibility = .automatic
    package var foregroundStyle: AnyShapeStyle? = nil
    package var background: AnyShapeStyle? = nil
    package var backgroundVisibility: ToolbarBackgroundVisibility = .automatic
    package var backgroundVisibilityOnScrollDistance: Double? = nil
    package var backgroundOpacity: Double? = nil
    package var colorScheme: ColorScheme? = nil
    package var toolbarLegibility: ToolbarLegibility = ToolbarLegibility(role: .unspecified)
    package var animation: Animation? = nil
    package var fullScreenVisibility: WindowToolbarFullScreenVisibility = .automatic

    package init(
        allowsUpdates: Bool = true,
        visibility: Visibility = .automatic,
        foregroundStyle: AnyShapeStyle? = nil,
        background: AnyShapeStyle? = nil,
        backgroundVisibility: ToolbarBackgroundVisibility = .automatic,
        backgroundVisibilityOnScrollDistance: Double? = nil,
        backgroundOpacity: Double? = nil,
        colorScheme: ColorScheme? = nil,
        toolbarLegibility: ToolbarLegibility = ToolbarLegibility(role: .unspecified),
        animation: Animation? = nil,
        fullScreenVisibility: WindowToolbarFullScreenVisibility = .automatic
    ) {
        self.allowsUpdates = allowsUpdates
        self.visibility = visibility
        self.foregroundStyle = foregroundStyle
        self.background = background
        self.backgroundVisibility = backgroundVisibility
        self.backgroundVisibilityOnScrollDistance = backgroundVisibilityOnScrollDistance
        self.backgroundOpacity = backgroundOpacity
        self.colorScheme = colorScheme
        self.toolbarLegibility = toolbarLegibility
        self.animation = animation
        self.fullScreenVisibility = fullScreenVisibility
    }

    package static func == (
        lhs: ToolbarAppearanceConfiguration,
        rhs: ToolbarAppearanceConfiguration
    ) -> Bool {
        lhs.visibility == rhs.visibility
            && lhs.background?.storage == rhs.background?.storage
            && lhs.backgroundVisibility == rhs.backgroundVisibility
            && lhs.backgroundOpacity == rhs.backgroundOpacity
            && lhs.colorScheme == rhs.colorScheme
            && lhs.toolbarLegibility == rhs.toolbarLegibility
            && lhs.foregroundStyle?.storage == rhs.foregroundStyle?.storage
            && lhs.fullScreenVisibility.role == rhs.fullScreenVisibility.role
            && lhs.backgroundVisibilityOnScrollDistance == rhs.backgroundVisibilityOnScrollDistance
    }
}

// MARK: - ToolbarAppearanceKey

package protocol ToolbarAppearanceKey: HostPreferenceKey
    where Value == [ToolbarPlacement.Role: ToolbarAppearanceConfiguration]
{
    static var toolbarPlacement: ToolbarPlacement.Role? { get }
    static var isAccessoryBarPlacement: Bool { get }
}

extension ToolbarAppearanceKey {
    package static var isAccessoryBarPlacement: Bool { false }

    package static var defaultValue: [ToolbarPlacement.Role: ToolbarAppearanceConfiguration] {
        [:]
    }

    package static func reduce(
        value: inout [ToolbarPlacement.Role: ToolbarAppearanceConfiguration],
        nextValue: () -> [ToolbarPlacement.Role: ToolbarAppearanceConfiguration]
    ) {
        value.merge(nextValue()) { current, next in
            ToolbarAppearanceConfiguration(
                allowsUpdates: current.allowsUpdates,
                visibility: current.visibility != .automatic ? current.visibility : next.visibility,
                foregroundStyle: current.foregroundStyle,
                background: current.background ?? next.background,
                backgroundVisibility: current.backgroundVisibility != .automatic
                    ? current.backgroundVisibility
                    : next.backgroundVisibility,
                backgroundVisibilityOnScrollDistance: current.backgroundVisibilityOnScrollDistance,
                backgroundOpacity: current.backgroundOpacity ?? next.backgroundOpacity,
                colorScheme: current.colorScheme ?? next.colorScheme,
                toolbarLegibility: current.toolbarLegibility,
                animation: current.animation ?? next.animation,
                fullScreenVisibility: current.fullScreenVisibility.role != .automatic
                    ? current.fullScreenVisibility
                    : next.fullScreenVisibility
            )
        }
    }
}

package struct NavigationBarAppearanceKey: ToolbarAppearanceKey {
    package static var toolbarPlacement: ToolbarPlacement.Role? { .navigationBar }
}

package struct TabBarAppearanceKey: ToolbarAppearanceKey {
    package static var toolbarPlacement: ToolbarPlacement.Role? { .tabBar }
}

package struct BottomBarAppearanceKey: ToolbarAppearanceKey {
    package static var toolbarPlacement: ToolbarPlacement.Role? { .bottomBar }
}

package struct WindowToolbarAppearanceKey: ToolbarAppearanceKey {
    package static var toolbarPlacement: ToolbarPlacement.Role? { .windowToolbar }
}

package struct WindowToolbarItemsAppearanceKey: ToolbarAppearanceKey {
    package static var toolbarPlacement: ToolbarPlacement.Role? { .windowToolbarItems }
}

package struct AccessoryBarAppearanceKey: ToolbarAppearanceKey {
    package static var toolbarPlacement: ToolbarPlacement.Role? { nil }
    package static var isAccessoryBarPlacement: Bool { true }
}

package struct BottomOrnamentAppearanceKey: ToolbarAppearanceKey {
    package static var toolbarPlacement: ToolbarPlacement.Role? { .bottomOrnament }
}

// MARK: - ToolbarAppearanceModifier

struct ToolbarAppearanceModifier {
    var visibility: Visibility?
    var foregroundStyle: AnyShapeStyle?
    var background: AnyShapeStyle?
    var backgroundVisibility: ToolbarBackgroundVisibility?
    var backgroundVisibilityOnScrollDistance: Double?
    var backgroundOpacity: Double?
    var colorScheme: ColorScheme?
    var toolbarLegibility: ToolbarLegibility?
    var fullScreenVisibility: WindowToolbarFullScreenVisibility?
    var bars: [ToolbarPlacement]
    var context: ToolbarAppearanceModificationContext?

    init(
        visibility: Visibility? = nil,
        foregroundStyle: AnyShapeStyle? = nil,
        background: AnyShapeStyle? = nil,
        backgroundVisibility: ToolbarBackgroundVisibility? = nil,
        backgroundVisibilityOnScrollDistance: Double? = nil,
        backgroundOpacity: Double? = nil,
        colorScheme: ColorScheme? = nil,
        toolbarLegibility: ToolbarLegibility? = nil,
        fullScreenVisibility: WindowToolbarFullScreenVisibility? = nil,
        bars: [ToolbarPlacement],
        context: ToolbarAppearanceModificationContext? = nil
    ) {
        self.visibility = visibility
        self.foregroundStyle = foregroundStyle
        self.background = background
        self.backgroundVisibility = backgroundVisibility
        self.backgroundVisibilityOnScrollDistance = backgroundVisibilityOnScrollDistance
        self.backgroundOpacity = backgroundOpacity
        self.colorScheme = colorScheme
        self.toolbarLegibility = toolbarLegibility
        self.fullScreenVisibility = fullScreenVisibility
        self.bars = bars.map { $0.resolve(context: context) }
        self.context = context
    }
}

extension ToolbarAppearanceModifier: PrimitiveViewModifier, MultiViewModifier {
    nonisolated static func _makeView(
        modifier: _GraphValue<ToolbarAppearanceModifier>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var outputs = body(_Graph(), inputs)
        func transformKey<Key: ToolbarAppearanceKey>(_ key: Key.Type) {
            let attribute = Attribute(
                PreferenceValue<Key>(
                    modifier: modifier.value,
                    transaction: inputs.transaction
                )
            )
            attribute.flags = .transactional
            outputs.preferences.makePreferenceTransformer(
                inputs: inputs.preferences,
                key: key,
                transform: attribute
            )
        }
        transformKey(NavigationBarAppearanceKey.self)
        transformKey(TabBarAppearanceKey.self)
        transformKey(BottomBarAppearanceKey.self)
        transformKey(WindowToolbarAppearanceKey.self)
        transformKey(WindowToolbarItemsAppearanceKey.self)
        transformKey(AccessoryBarAppearanceKey.self)
        transformKey(BottomOrnamentAppearanceKey.self)
        return outputs
    }

    private struct PreferenceValue<Key: ToolbarAppearanceKey>: Rule, AsyncAttribute {
        @Attribute var modifier: ToolbarAppearanceModifier
        @Attribute var transaction: Transaction

        var resolvedBars: [ToolbarPlacement.Role] {
            var bars = modifier.bars
            if bars.isEmpty {
                bars.append(ToolbarPlacement.automatic.resolve(context: modifier.context))
            }
            return bars.compactMap { placement in
                switch placement.storage {
                case .role(let role):
                    return role
                case .automatic:
                    return nil
                }
            }
        }

        var value: (inout [ToolbarPlacement.Role: ToolbarAppearanceConfiguration]) -> Void {
            if !Key.isAccessoryBarPlacement {
                guard let placement = Key.toolbarPlacement,
                      resolvedBars.contains(placement) else {
                    return { _ in }
                }
            }
            let animation = Graph.withoutUpdate {
                transaction.animation
            }
            let visibility = modifier.visibility
            let foregroundStyle = modifier.foregroundStyle
            let background = modifier.background
            let backgroundVisibility = modifier.backgroundVisibility
            let backgroundVisibilityOnScrollDistance = modifier.backgroundVisibilityOnScrollDistance
            let backgroundOpacity = modifier.backgroundOpacity
            let colorScheme = modifier.colorScheme
            let toolbarLegibility = modifier.toolbarLegibility
            let fullScreenVisibility = modifier.fullScreenVisibility
            let targetBars = Key.toolbarPlacement.map { [$0] } ?? resolvedBars
            return { configurations in
                for bar in targetBars {
                    var configuration = configurations[bar] ?? ToolbarAppearanceConfiguration()
                    if let visibility {
                        configuration.visibility = visibility
                    }
                    if let foregroundStyle {
                        configuration.foregroundStyle = foregroundStyle
                    }
                    if let background {
                        configuration.background = background
                    }
                    if let backgroundVisibility {
                        configuration.backgroundVisibility = backgroundVisibility
                    }
                    if let backgroundVisibilityOnScrollDistance {
                        configuration.backgroundVisibilityOnScrollDistance = backgroundVisibilityOnScrollDistance
                    }
                    if let backgroundOpacity {
                        configuration.backgroundOpacity = backgroundOpacity
                    }
                    if let colorScheme {
                        configuration.colorScheme = colorScheme
                    }
                    if let toolbarLegibility {
                        configuration.toolbarLegibility = toolbarLegibility
                    }
                    if let animation {
                        configuration.animation = animation
                    }
                    if let fullScreenVisibility {
                        configuration.fullScreenVisibility = fullScreenVisibility
                    }
                    configurations[bar] = configuration
                }
            }
        }
    }
}

// MARK: - Preference Registration & Lookup

extension ToolbarPlacement.Role {
    package func updatePreference(
        viewGraph: ViewGraph,
        tracker: inout VersionSeedSetTracker,
        isAdding: Bool
    ) {
        func apply<Key: ToolbarAppearanceKey>(_ key: Key.Type) {
            if isAdding {
                viewGraph.addPreference(key)
                tracker.addPreference(key)
            } else {
                viewGraph.removePreference(key)
                tracker.removePreference(key)
            }
        }
        switch self {
        case .navigationBar:
            apply(NavigationBarAppearanceKey.self)
        case .windowToolbarItems:
            apply(WindowToolbarItemsAppearanceKey.self)
        case .windowToolbar:
            apply(WindowToolbarAppearanceKey.self)
        case .bottomBar:
            apply(BottomBarAppearanceKey.self)
        case .keyboardBar:
            preconditionFailure("Unsupported toolbar")
        case .tabBar:
            apply(TabBarAppearanceKey.self)
        case .accessoryBar:
            apply(AccessoryBarAppearanceKey.self)
        case .bottomOrnament:
            apply(BottomOrnamentAppearanceKey.self)
        }
    }
}

extension Set where Element == ToolbarPlacement.Role {
    package func updatePreferences(
        viewGraph: ViewGraph,
        tracker: inout VersionSeedSetTracker,
        isAdding: Bool
    ) {
        for role in self {
            role.updatePreference(viewGraph: viewGraph, tracker: &tracker, isAdding: isAdding)
        }
    }
}

extension PreferenceValues {
    package func configuration(
        toolbarPlacement: ToolbarPlacement.Role
    ) -> Value<ToolbarAppearanceConfiguration> {
        switch toolbarPlacement {
        case .navigationBar:
            return configurationValue(key: NavigationBarAppearanceKey.self, placement: .navigationBar)
        case .windowToolbarItems:
            return configurationValue(key: WindowToolbarItemsAppearanceKey.self, placement: .windowToolbarItems)
        case .windowToolbar:
            return configurationValue(key: WindowToolbarAppearanceKey.self, placement: .windowToolbar)
        case .bottomBar:
            return configurationValue(key: BottomBarAppearanceKey.self, placement: .bottomBar)
        case .keyboardBar:
            return Value(value: ToolbarAppearanceConfiguration(), seed: .invalid)
        case .tabBar:
            return configurationValue(key: TabBarAppearanceKey.self, placement: .tabBar)
        case .accessoryBar:
            return configurationValue(key: AccessoryBarAppearanceKey.self, placement: toolbarPlacement)
        case .bottomOrnament:
            return configurationValue(key: BottomOrnamentAppearanceKey.self, placement: .bottomOrnament)
        }
    }

    private func configurationValue<Key: ToolbarAppearanceKey>(
        key: Key.Type,
        placement: ToolbarPlacement.Role?
    ) -> Value<ToolbarAppearanceConfiguration> {
        let entry = self[key]
        let role = placement ?? Key.toolbarPlacement ?? .navigationBar
        return Value(
            value: role.effectiveConfiguration(entry.value),
            seed: entry.seed
        )
    }
}

// MARK: - Environment Keys

#if os(iOS) || os(visionOS)
extension EnvironmentValues {
    private struct ManagedBarAppearancesKey: EnvironmentKey {
        static var defaultValue: Set<ToolbarPlacement.Role> {
            Semantics.BottomBarManagedAppearance.isEnabled
                ? [.navigationBar, .bottomBar]
                : [.navigationBar]
        }
    }

    package var managedBarAppearances: Set<ToolbarPlacement.Role> {
        get { self[ManagedBarAppearancesKey.self] }
        set { self[ManagedBarAppearancesKey.self] = newValue }
    }

    private struct HostingControllerManagedBarsKey: EnvironmentKey {
        static var defaultValue: Set<ToolbarPlacement.Role> { [] }
    }

    package var hostingControllerManagedBars: Set<ToolbarPlacement.Role> {
        get { self[HostingControllerManagedBarsKey.self] }
        set { self[HostingControllerManagedBarsKey.self] = newValue }
    }
}
#endif
