//
//  AppKitAppDelegate.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: CD9513E1DBF2FF41775224EE6D5A7974 (SwiftUI)

#if os(macOS)
import AppKit
import COpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

class AppDelegate: NSResponder, NSApplicationDelegate {
    var graph: AppGraph
//    var windowsController: AppWindowsController
    private var sceneListVersion: DisplayList.Version = .init()
    private var commandsListVersion: DisplayList.Version = .init()
    private var appDelegate: NSApplicationDelegate? = nil
//    private var menuBarExtrasController: AppMenuBarExtrasController = .init()
//    private var dialogController: AppModalDialogsController = .init()
//    private var badgeSeed: VersionSeedTracker<BadgePreferenceKey> = .init(.invalid)
    var isFinishedLaunching: Bool = false
    var shouldPresentInitialWindowOnLauncher: Bool = true

    init(appGraph: AppGraph) {
        graph = appGraph
        // windowsController
        // SceneNavigationStrategy_Mac.shared
        let delegate: NSApplicationDelegate?
        if let box = AppGraph.delegateBox,
           let appDelegate = box.delegate as? NSApplicationDelegate {
            delegate = appDelegate
        } else {
            delegate = nil
        }
        appDelegate = delegate
        NSMenu._setAlwaysCallDelegateBeforeSidebandUpdaters(true)
        NSMenu._setAlwaysInstallWindowTabItems(true)
        NSDocumentController._setUsingModernDocuments(true)
        super.init()
    }

    required init?(coder: NSCoder) {
        preconditionFailure("Decoding not supported")
    }

    override func responds(to aSelector: Selector!) -> Bool {
        let canDelegateRespond = appDelegate?.responds(to: aSelector) ?? false
        let canSelfRespond = AppDelegate.instancesRespond(to: aSelector)
        return canDelegateRespond || canSelfRespond
    }

    override func forwardingTarget(for aSelector: Selector!) -> Any? {
        appDelegate
    }

    override func validRequestor(
        forSendType sendType: NSPasteboard.PasteboardType?,
        returnType: NSPasteboard.PasteboardType?
    ) -> Any? {
        guard let serviceItem = graph.focusedValues.exportedServiceItem else {
            return nil
        }
        return AppKitServicesRequestor(
            validatingServiceItem: serviceItem,
            sendType: sendType,
            returnType: returnType
        )
    }

    override var servicesRequestor: (any NSServicesRequestor)? {
        graph.focusedValues.exportedServiceItem.map(AppKitServicesRequestor.init(serviceItem:))
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        Update.begin()
        defer { Update.end() }
        // FIXME
        makeMainMenu(updateImmediately: true)
        commandsListVersion = (graph.rootCommandsList ?? CommandsList(items: [])).version
        graph.addObserver(self)
        guard let item = graph.rootSceneList?.items.first else { return }
        let sizingOptions: NSHostingSizingOptions = _SemanticFeature_v4.isEnabled ? .minSize : .standardBounds
        let maximumFrameLength: CGFloat? = sizingOptions.contains(.maxSize) ? nil : .infinity
        let sceneStorageValues = SceneStorageValues()
        let hostingVC = NSHostingController(
            rootView: item.value.view
                .rootEnvironment(sceneStorageValues: sceneStorageValues)
                .frame(maxWidth: maximumFrameLength, maxHeight: maximumFrameLength)
        )
        hostingVC.sizingOptions = sizingOptions
        hostingVC.host.frame.size = item.defaultSize ?? WindowSizeConstants.defaultProposedSize.fixingUnspecifiedDimensions()
        /* OpenSwiftUI Addition Begin */
        if let rendererConfiguration = graph.rendererConfiguration {
            hostingVC._rendererConfiguration = rendererConfiguration
        }
        /* OpenSwiftUI Addition End */
        let windowVC = WindowController(hostingVC, item: item, sceneStorageValues: sceneStorageValues)
        windowVC.showWindow(nil)
        self.windowVC = windowVC
    }
    
    var windowVC: NSWindowController?

    private func makeMainMenu(updateImmediately: Bool) {
        let list = graph.rootCommandsList ?? CommandsList(items: [])
        var resolved = _ResolvedCommands()
        list.resolveOperations(into: &resolved)
        var environment = graph.environment
        environment.configureForRoot()
        environment.configureForPlatform(traitCollection: nil)
        let items = resolved.mainMenuItems(env: environment)
        AppKitMainMenuItem.updateMainMenu(
            to: items,
            environment: environment,
            focusedValues: graph.focusedValues,
            focusStore: graph.focusStore,
            updateImmediately: updateImmediately
        )
    }
}

extension AppDelegate: AppGraphObserver {
    nonisolated func scenesDidChange(phaseChanged: Bool) {
        MainActor.assumeIsolated {
            Update.begin()
            defer { Update.end() }
            var shouldUpdateMenus = graph.updatePreferences()
            let commandsList = graph.rootCommandsList ?? CommandsList(items: [])
            if commandsListVersion != commandsList.version {
                commandsListVersion = commandsList.version
                shouldUpdateMenus = true
            }
            if shouldUpdateMenus {
                makeMainMenu(updateImmediately: false)
            }
        }
    }

    nonisolated func commandsDidChange() {
        _openSwiftUIEmptyStub()
    }
}

// MARK: - App Utils

func currentAppName() -> String {
    if let name = Bundle.main.localizedValue(for: "CFBundleDisplayName") {
        return name
    } else if let name = Bundle.main.localizedValue(for: "CFBundleName") {
        return name
    } else {
        return ProcessInfo.processInfo.processName
    }
}

extension Bundle {
    fileprivate func localizedValue(for key: String) -> String? {
        if let localizedInfoDictionary,
           let value = localizedInfoDictionary[key] as? String {
            return value
        } else if let infoDictionary,
                  let value = infoDictionary[key] as? String {
            return value
        } else {
            return nil
        }
    }
}

#endif
