//
//  BarAppearanceBridge+UIKit.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: BF747AB022DCE7FC5B6AD0F035BC8E0D (SwiftUI)

#if os(iOS) || os(visionOS)
import COpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import UIKit

// MARK: - BarAppearanceBridge + UIKit [TBA]

extension BarAppearanceBridge {
    struct PlatformStorage {
        var uiShouldUpdateNavigationController: Bool = true
        var uiIsHidingBackButton: Bool = false
        var uiHasNavigationContent: Bool?
        var uiHasBottomBarContent: Bool?
        weak var uiTargetController: UIViewController?
        var uiShouldUpdateNavigationTitle: Bool = true
        var isDisappearing = false
        var restoreVisibility: [ToolbarPlacement.Role: (Bool) -> Void] = [:]
        var restoreAppearance: [ToolbarPlacement.Role: [() -> Void]] = [:]
    }

    struct UpdateContext {
        var targetController: UIViewController
        var containingController: UINavigationController?
        // TODO: overrides: HostingControllerOverrides.
        // TODO: navigationAdaptor: UINavigationItemAdaptorStorage.
        // TODO: customPlacements: [ToolbarPlacement.Role].
    }

    func willDisappear() {
        platformStorage.isDisappearing = true
        for role in allowedBars {
            restoreBar(role)
        }
    }

    private func restoreBar(_ role: ToolbarPlacement.Role) {
        platformStorage.restoreVisibility.removeValue(forKey: role)?(false)
        restoreAppearance(role)
    }

    private func restoreAppearance(_ role: ToolbarPlacement.Role) {
        let actions = platformStorage.restoreAppearance.removeValue(forKey: role)
        actions?.reversed().forEach { $0() }
    }

    func apply(
        _ configuration: ToolbarAppearanceConfiguration,
        to role: ToolbarPlacement.Role,
        context: UpdateContext
    ) -> Bool {
        let target = context.targetController
        guard !platformStorage.isDisappearing, target.viewIfLoaded?.window != nil else { return false }

        // Shared bars can outlive this controller. Leave later UIKit overrides intact.
        func set<Object: AnyObject, Value: Equatable>(
            _ object: Object,
            _ key: ReferenceWritableKeyPath<Object, Value>,
            _ value: Value
        ) {
            let previous = object[keyPath: key]
            object[keyPath: key] = value
            let applied = object[keyPath: key]
            platformStorage.restoreAppearance[role, default: []].append { [weak object] in
                guard let object, object[keyPath: key] == applied else { return }
                object[keyPath: key] = previous
            }
        }

        func updateVisibility(
            _ configuration: ToolbarAppearanceConfiguration,
            for role: ToolbarPlacement.Role,
            on controller: UINavigationController,
            isHidden: Bool,
            setHidden: @escaping (UINavigationController, Bool, Bool) -> Void
        ) {
            let animated = configuration.animation != nil
            let hidden: Bool
            if role == .navigationBar, !isLinkedOnOrAfter(.v4) {
                hidden = false
            } else {
                guard configuration.visibility != .automatic else {
                    platformStorage.restoreVisibility.removeValue(forKey: role)?(animated)
                    return
                }
                hidden = configuration.visibility == .hidden
            }
            if hidden != isHidden, platformStorage.restoreVisibility[role] == nil {
                platformStorage.restoreVisibility[role] = { [weak controller] animated in
                    if let controller { setHidden(controller, isHidden, animated) }
                }
            }
            setHidden(controller, hidden, animated)
        }

        func updateStyle(_ bar: UIView) {
            if let scheme = configuration.colorScheme, configuration.backgroundVisibility != .hidden {
                set(bar, \.overrideUserInterfaceStyle, UIUserInterfaceStyle(scheme))
            }
            if let color = configuration.foregroundStyle?.fallbackColor(in: lastEnvironment) {
                set(bar, \.tintColor, UIColor(color))
            } else if let scheme = configuration.colorScheme, configuration.backgroundVisibility != .hidden {
                set(bar, \.tintColor, scheme == .dark ? .white : .black)
            }
        }

        let changesBackground = configuration.background != nil
            || configuration.foregroundStyle != nil
            || configuration.colorScheme != nil
            || configuration.backgroundVisibility != .automatic
            || configuration.backgroundVisibilityOnScrollDistance != nil
            || configuration.backgroundOpacity != nil
        switch role {
        case .navigationBar, .bottomBar:
            guard let navigation = context.containingController,
                  navigation.topViewController === target else { return false }
            if role == .navigationBar, !platformStorage.uiShouldUpdateNavigationController {
                return false
            }
            restoreAppearance(role)
            if role == .navigationBar {
                let bar = navigation.navigationBar
                updateStyle(bar)
                let item = target.navigationItem
                func updateAppearance(
                    _ key: ReferenceWritableKeyPath<UINavigationItem, UINavigationBarAppearance?>,
                    from base: @autoclosure () -> UINavigationBarAppearance,
                    scrollEdge: Bool = false
                ) {
                    guard item[keyPath: key] == nil else { return }
                    #if os(visionOS)
                    item._resetBackgroundOpacity()
                    #endif
                    guard changesBackground else { return }
                    let result = appearance(base(), configuration, scrollEdge: scrollEdge)
                    #if os(visionOS)
                    updateNavigationBackground(item, configuration)
                    #endif
                    set(item, key, result)
                }
                updateAppearance(\.standardAppearance, from: bar.standardAppearance)
                updateAppearance(\.scrollEdgeAppearance, from: bar.scrollEdgeAppearance ?? bar.standardAppearance, scrollEdge: true)
                updateAppearance(\.compactAppearance, from: bar.compactAppearance ?? bar.standardAppearance)
                updateAppearance(
                    \.compactScrollEdgeAppearance,
                    from: bar.compactScrollEdgeAppearance ?? bar.compactAppearance ?? bar.standardAppearance,
                    scrollEdge: true
                )

                // The navigation controller owns both visibility decisions.
                updateVisibility(configuration, for: .navigationBar, on: navigation, isHidden: navigation.isNavigationBarHidden) {
                    $0.setNavigationBarHidden($1, animated: $2)
                }
                if let bottom = barConfigurations[.bottomBar] {
                    updateVisibility(bottom, for: .bottomBar, on: navigation, isHidden: navigation.isToolbarHidden) {
                        $0.setToolbarHidden($1, animated: $2)
                    }
                }
            } else {
                guard let bar = navigation.toolbar else { return true }
                updateStyle(bar)
                if changesBackground {
                    let standard = bar.standardAppearance
                    let compact = bar.compactAppearance ?? standard
                    set(bar, \.standardAppearance, appearance(standard, configuration))
                    set(bar, \.compactAppearance, appearance(compact, configuration))
                    set(bar, \.scrollEdgeAppearance, appearance(bar.scrollEdgeAppearance ?? standard, configuration, scrollEdge: true))
                    set(bar, \.compactScrollEdgeAppearance, appearance(bar.compactScrollEdgeAppearance ?? compact, configuration, scrollEdge: true))
                }
            }
        case .tabBar:
            guard let tabs = target.tabBarController,
                  let selected = tabs.selectedViewController,
                  selected === target || selected === context.containingController else { return false }
            restoreAppearance(role)
            let bar = tabs.tabBar
            updateStyle(bar)
            if changesBackground, let item = selected.tabBarItem {
                if item.standardAppearance == nil {
                    set(item, \.standardAppearance, appearance(bar.standardAppearance, configuration))
                }
                if item.scrollEdgeAppearance == nil {
                    let edge = appearance(bar.scrollEdgeAppearance ?? bar.standardAppearance, configuration, scrollEdge: true)
                    set(item, \.scrollEdgeAppearance, edge)
                }
            }
            updateTabBarVisibility(configuration, tabBarController: tabs)
        default:
            break
        }
        return true
    }

    private func updateTabBarVisibility(
        _ configuration: ToolbarAppearanceConfiguration,
        tabBarController: UITabBarController
    ) {
        let hidden = configuration.visibility == .hidden
        let animated = configuration.animation != nil
        let transition: Int32 = animated ? (hidden ? 7 : 3) : 0
        let duration = animated ? 0.3 : 0
        if hidden {
            onNextMainRunLoop {
                tabBarController.hideBar(withTransition: transition, duration: duration)
            }
        } else {
            onNextMainRunLoop {
                tabBarController.showBar(withTransition: transition, duration: duration)
            }
        }
    }

    #if os(visionOS)
    private func updateNavigationBackground(
        _ item: UINavigationItem,
        _ configuration: ToolbarAppearanceConfiguration
    ) {
        if let opacity = configuration.backgroundOpacity {
            if let animation = configuration.animation {
                item._setBackgroundOpacity(opacity, animationDuration: animation.function.barDuration)
            } else {
                item._setBackgroundOpacity(opacity)
            }
        }
        switch configuration.backgroundVisibility.role {
        case .automatic, .visibleOnScroll:
            item._setNavigationBarBackgroundVisibility(configuration.backgroundVisibility == .automatic ? 0 : 3)
            if let distance = configuration.backgroundVisibilityOnScrollDistance {
                item._setNavigationBarBackgroundVisibilityOnScrollDistance(distance)
            }
        case .hidden:
            item._setNavigationBarBackgroundVisibility(1)
        case .visible:
            item._setNavigationBarBackgroundVisibility(2)
        }
    }
    #endif

    private func appearance<Appearance: UIBarAppearance>(
        _ base: Appearance,
        _ configuration: ToolbarAppearanceConfiguration,
        scrollEdge: Bool = false
    ) -> Appearance {
        let result = base.copy()
        let visibility = configuration.backgroundVisibility
        #if os(visionOS)
        let transparentEdge = scrollEdge && base is UITabBarAppearance
        #else
        let transparentEdge = scrollEdge
        #endif
        if visibility == .hidden || (transparentEdge && visibility == .automatic) {
            result.configureWithTransparentBackground()
            return result
        }
        if visibility == .visible {
            result.configureWithDefaultBackground()
        }
        var environment = lastEnvironment
        if let scheme = configuration.colorScheme {
            environment.colorScheme = scheme
        }
        if let style = configuration.background {
            if let material = style.resolveBackgroundMaterial(in: environment) {
                let blur: UIBlurEffect.Style
                switch material.id {
                case .ultraThin: blur = .systemUltraThinMaterial
                case .thin: blur = .systemThinMaterial
                case .regular: blur = .regular
                case .thick, .ultraThick: blur = .systemThickMaterial
                case .systemBars: blur = .systemChromeMaterial
                default: blur = .systemMaterial
                }
                result.backgroundEffect = UIBlurEffect(style: blur)
                result.backgroundColor = nil
            } else if let color = style.fallbackColor(in: environment) {
                result.backgroundEffect = nil
                result.backgroundColor = color.resolve(in: environment).kitColor as? UIColor
            }
        }
        return result
    }

    func platformUpdateNavigationAdaptor() {
        // TODO: Forward the pending update to the context's navigation adaptor.
    }
}

#if os(visionOS)
// MARK: - Animation.Function

private extension Animation.Function {
    var barDuration: TimeInterval {
        switch self {
        case let .linear(duration), let .circularEaseIn(duration), let .circularEaseOut(duration),
             let .circularEaseInOut(duration), let .bezier(duration, _, _), let .spring(duration, _, _, _, _):
            duration
        case let .delay(_, base), let .speed(_, base), let .repeat(_, _, base):
            base.barDuration
        case .customFunction:
            Animation.default.function.barDuration
        }
    }
}
#endif
#endif
