//
//  BarAppearanceBridge.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 6C1D64F000BEDAC8A453E0E2D82A1069 (SwiftUI)

#if canImport(Darwin)
import Foundation
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - BarAppearanceBridge [TBA]

@MainActor
class BarAppearanceBridge: NSObject {
    var platformStorage = PlatformStorage()
    var updateContext: UpdateContext?
    private(set) var allowedBars: Set<ToolbarPlacement.Role> = []
    var lastEnvironment = EnvironmentValues()
    // TODO: lastBarUpdates: [ToolbarPlacement.Role: PlatformBarUpdates].
    var lastNavigationTitleStorage: NavigationTitleStorage?
    private(set) var barConfigurations: [ToolbarPlacement.Role: ToolbarAppearanceConfiguration] = [:]
    private var toUpdateBars: Set<ToolbarPlacement.Role> = []
    private var seedTracker = VersionSeedSetTracker()
    var pendingUpdates: Updates = []

    #if os(macOS)
    // TODO: Obtain the default title from AppWindowsController.WindowInfo.
    var defaultTitle: Text?
    #endif

    func update(environment: inout EnvironmentValues) {
        #if os(iOS) || os(visionOS)
        if platformStorage.uiShouldUpdateNavigationController {
            environment.hostingControllerManagedBars.subtract(allowedBars)
        }
        #endif
        lastEnvironment = environment
    }

    func addPreferences(to viewGraph: ViewGraph) {
        viewGraph.addPreference(NavigationTitleKey.self)
        seedTracker.addPreference(NavigationTitleKey.self)
        // TODO: Register ToolbarRoleKey and NavigationBarBackButtonHiddenKey.
        #if os(macOS)
        // TODO: Register NavigationSubtitleKey.
        #endif
        #if os(iOS) || os(visionOS)
        seedTracker.addPreference(ToolbarKey.self)
        seedTracker.addPreference(SearchKey.self)
        #endif
    }

    func updateAllowedBars(_ bars: Set<ToolbarPlacement.Role>, viewGraph: ViewGraph) {
        guard bars != allowedBars else { return }
        let removed = allowedBars.subtracting(bars)
        removed.updatePreferences(viewGraph: viewGraph, tracker: &seedTracker, isAdding: false)
        bars.subtracting(allowedBars).updatePreferences(viewGraph: viewGraph, tracker: &seedTracker, isAdding: true)
        allowedBars = bars
    }

    @discardableResult
    func preferencesDidChange(
        _ preferences: PreferenceValues,
        updateContext: UpdateContext
    ) -> Updates {
        self.updateContext = updateContext
        defer { finishUpdates() }
        if seedTracker.hasChanges(in: preferences) {
            pendingUpdates.insert(.navigationAdaptor)
            lastNavigationTitleStorage = preferences[NavigationTitleKey.self].value
            #if os(macOS)
            updateWindowTitle(preferences: preferences)
            #else
            // TODO: updateNavigationBar(updating:preferences:).
            #endif
            updateConfigurations(preferences)
            updateBarsToConfiguration()
        }
        seedTracker.updateSeeds(to: preferences)
        return pendingUpdates
    }

    func willAppear(animated: Bool, updateContext: UpdateContext) {
        self.updateContext = updateContext
        defer { finishUpdates() }
        #if os(iOS) || os(visionOS)
        platformStorage.isDisappearing = false
        #endif
        for role in barConfigurations.keys {
            barConfigurations[role]?.animation = animated ? .default : nil
            toUpdateBars.insert(role)
        }
        updateBarsToConfiguration()
    }

    func didMoveToWindow(updateContext: UpdateContext) {
        self.updateContext = updateContext
        defer { finishUpdates() }
        updateBarsToConfiguration()
    }

    private func finishUpdates() {
        #if os(iOS) || os(visionOS)
        if pendingUpdates.contains(.navigationAdaptor) {
            platformUpdateNavigationAdaptor()
        }
        #endif
        updateContext = nil
        pendingUpdates = []
    }

    private func updateConfigurations(_ preferences: PreferenceValues) {
        for role in allowedBars {
            let configuration = preferences.configuration(toolbarPlacement: role).value
            guard configuration != barConfigurations[role] else { continue }
            barConfigurations[role] = configuration
            toUpdateBars.insert(role)
        }
    }

    private func updateBarsToConfiguration() {
        guard !toUpdateBars.isEmpty, let updateContext else { return }
        #if os(macOS)
        var roles: [ToolbarPlacement.Role] = [.windowToolbar, .windowToolbarItems]
        #else
        var roles: [ToolbarPlacement.Role] = [.navigationBar, .tabBar, .bottomBar, .bottomOrnament]
        #endif
        for case let .accessoryBar(id) in toUpdateBars {
            roles.append(.accessoryBar(id))
        }
        // A change to one bar can affect another bar in the same container.
        for role in roles where allowedBars.contains(role) {
            guard let configuration = barConfigurations[role],
                  apply(configuration, to: role, context: updateContext) else { continue }
            if role == .navigationBar {
                toUpdateBars.subtract([.navigationBar, .bottomBar])
                pendingUpdates.insert(.navigationAdaptor)
            } else {
                toUpdateBars.remove(role)
            }
        }
    }

    struct Updates: OptionSet {
        let rawValue: Int

        static let navigationAdaptor = Updates(rawValue: 1 << 1)
    }
}
#endif
