//
//  BarAppearanceBridge+AppKit.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 954D3D19B40AE32D17FE9A5322249E92 (SwiftUI)

#if os(macOS)
import COpenSwiftUI
@_spi(Private)
import OpenSwiftUICore

// MARK: - BarAppearanceBridge + AppKit [TBA]

extension BarAppearanceBridge {
    struct PlatformStorage {
        var defaultWindowTitleVisibility: Visibility = .automatic
        var windowTitleBarIsTransparentByDefault: Bool = false
    }

    struct UpdateContext {
        var target: NSView
        // TODO: windowInfo: AppWindowsController.WindowInfo?.
        // TODO: customPlacements: [ToolbarPlacement.Role].
    }

    func apply(
        _ configuration: ToolbarAppearanceConfiguration,
        to role: ToolbarPlacement.Role,
        context: UpdateContext
    ) -> Bool {
        guard let window = context.target.window else { return false }
        switch role {
        case .windowToolbar:
            guard let window = window as? AppKitWindow else { return false }
            window.barConfigurations[role] = configuration
            let target = configuration.animation == nil ? window : window.animator()
            target.titlebarAppearsTransparent = platformStorage.windowTitleBarIsTransparentByDefault
                || configuration.visibility == .hidden
                || configuration.backgroundVisibility == .hidden
                || configuration.background != nil
                || configuration.foregroundStyle != nil
                || configuration.colorScheme != nil
            updateTitlebarVisibility(window: window, configuration: configuration)
            if let toolbar = window.toolbar {
                let appearance = configuration.colorScheme.flatMap(NSAppearance.init)
                for item in toolbar.items {
                    if let view = item.view, view.appearance != appearance {
                        view.appearance = appearance
                    }
                }
            }
        case .windowToolbarItems:
            guard let toolbar = window.toolbar else { return false }
            if toolbar.isVisible != (configuration.visibility != .hidden) {
                let target = configuration.animation == nil ? window : window.animator()
                target.toggleToolbarShown(nil)
            }
        default:
            break
        }
        return true
    }

    private func updateTitlebarVisibility(window: NSWindow, configuration: ToolbarAppearanceConfiguration) {
        let hidden = configuration.visibility == .hidden
        let alpha = hidden ? 0.0 : 1.0
        if configuration.animation == nil {
            window._setTitlebarHidden(hidden)
            window._setTitlebarAlphaValue(alpha, animated: false)
        } else {
            NSAnimationContext.runAnimationGroup { _ in
                if !hidden { window._setTitlebarHidden(false) }
                window._setTitlebarAlphaValue(alpha, animated: true)
            } completionHandler: {
                if hidden { window._setTitlebarHidden(true) }
            }
        }
    }

    func updateWindowTitle(preferences: PreferenceValues) {
        guard let window = updateContext?.target.window,
              window.contentView === updateContext?.target,
              let title = lastNavigationTitleStorage?.title ?? defaultTitle else {
            return
        }
        let resolvedTitle = title.resolveString(in: lastEnvironment)
        if window.title != resolvedTitle {
            window.title = resolvedTitle
        }
        // TODO: Document titles, subtitles, title visibility, and toolbar labels.
    }
}
#endif
