//
//  AppKitMainMenuItem.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by AppWindowsController, MainMenuNavigationBridge and AppKitMainMenuEffects)
//  ID: 602AE29D6F0EEB4AB6C894A06B44410F (SwiftUI)

#if os(macOS)
import AppKit
import COpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - AppKitMainMenuItem

class AppKitMainMenuItem: NSMenuItem, NSMenuDelegate, MainMenuItemHostDelegate {
    let id: MainMenuItem.Identifier
    private let dynamicSubmenu: NSMenu
    private var menuHost: MainMenuItemHost
    private var menuContentsAreInvalid: Bool = true

    var environment: EnvironmentValues {
        get { menuHost.environment }
        set { menuHost.environment = newValue }
    }

    var focusedValues: FocusedValues {
        get { menuHost.focusedValues }
        set { menuHost.focusedValues = newValue }
    }

    var focusStore: FocusStore {
        get { menuHost.focusStore }
        set { menuHost.focusStore = newValue }
    }

    var mainMenuItem: MainMenuItem {
        get { menuHost.mainMenuItem }
        set { menuHost.mainMenuItem = newValue }
    }

    init(
        _ item: MainMenuItem,
        // TODO: AppWindowsController
        // windowsController: AppWindowsController?,
        environment: EnvironmentValues,
        focusedValues: FocusedValues,
        focusStore: FocusStore,
        updateImmediately: Bool = false,
        testAppGraph: AppGraph? = nil
    ) {
        self.id = item.id
        self.dynamicSubmenu = OpenSwiftUIMenu(title: item.name)
        self.menuHost = MainMenuItemHost(
            item,
            environment: environment,
            focusedValues: focusedValues,
            focusStore: focusStore
        )
        super.init(title: item.name, action: nil, keyEquivalent: "")
        updateMenuHost(
            item,
            // windowsController: windowsController,
            environment: environment,
            updateImmediately: updateImmediately
        )
        if item.id == .window, dynamicSubmenu.numberOfItems == 0 {
            dynamicSubmenu.addItem(.separator())
        }
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func updateMenuHost(
        _ item: MainMenuItem,
        // TODO: AppWindowsController
        // windowsController: AppWindowsController?,
        environment: EnvironmentValues,
        updateImmediately: Bool
    ) {
        if menuHost.delegate == nil {
            menuHost.delegate = self
            // TODO: MainMenuNavigationBridge
            // if let windowsController {
            //     menuHost.menuNavigationBridge = MainMenuNavigationBridge(windowsController: windowsController)
            //     menuHost.environment.internalNavigationEnabled = true
            // }
        }
        if title != item.name {
            title = item.name
            submenu?.title = item.name
        }
        dynamicSubmenu.delegate = self
        submenu = dynamicSubmenu
        if updateImmediately {
            menuNeedsUpdate(dynamicSubmenu)
        }
        mainMenuItem = item
        menuContentsAreInvalid = true
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu == dynamicSubmenu, menuContentsAreInvalid else {
            return
        }
        menuHost.render(updateDisplayList: false, targetTimestamp: nil)
        menuHost.platformItemList.update(menu)
        // TODO: AppKitMainMenuEffects
        // AppKitMainMenuEffects.standardEffects.apply(to: menu, id: id, appGraph: AppGraph.shared)
        menuContentsAreInvalid = false
    }

    nonisolated func menuHostDidChangeMenuItems(_ host: MainMenuItemHost) {
        MainActor.assumeIsolated {
            menuContentsAreInvalid = true
            if dynamicSubmenu.isMenuWindowVisible {
                menuNeedsUpdate(dynamicSubmenu)
            }
        }
    }

    static func updateMainMenu(
        to items: [MainMenuItem],
        // TODO: AppWindowsController
        // windowsController: AppWindowsController?,
        environment: EnvironmentValues,
        focusedValues: FocusedValues,
        focusStore: FocusStore,
        updateImmediately: Bool = false,
        testAppGraph: AppGraph? = nil
    ) {
        func updateAppKitSubmenuIfNeeded(id: MainMenuItem.Identifier, submenu: NSMenu?) {
            switch id {
            case .window:
                if NSApp.windowsMenu !== submenu {
                    NSApp.windowsMenu = submenu
                }
            case .help:
                if NSApp.helpMenu !== submenu {
                    NSApp.helpMenu = submenu
                }
            default:
                break
            }
        }

        let mainMenu = NSApp.mainMenu ?? NSMenu()
        if NSApp.mainMenu !== mainMenu {
            NSApp.mainMenu = mainMenu
        }
        let existingItems = mainMenu.items
        let existingIDs = existingItems.map { ($0 as? AppKitMainMenuItem)?.id ?? .invalid }
        let newIDs = items.map(\.id)
        var changes = CollectionChanges<Int, Int>()
        changes.formChanges(from: existingIDs, to: newIDs)

        for range in changes.removals.reversed() {
            for index in range.reversed() {
                mainMenu.removeItem(at: index)
            }
        }

        for range in changes.insertions {
            for index in range {
                let item = items[index]
                let menuItem = AppKitMainMenuItem(
                    item,
                    // windowsController: windowsController,
                    environment: environment,
                    focusedValues: focusedValues,
                    focusStore: focusStore,
                    updateImmediately: updateImmediately,
                    testAppGraph: testAppGraph
                )
                mainMenu.insertItem(menuItem, at: index)
                updateAppKitSubmenuIfNeeded(id: item.id, submenu: menuItem.submenu)
            }
        }

        for (oldRange, newRange) in changes.matches {
            for (oldIndex, newIndex) in zip(oldRange, newRange) {
                let menuItem = existingItems[oldIndex] as! AppKitMainMenuItem
                let item = items[newIndex]
                menuItem.updateMenuHost(
                    item,
                    // windowsController: windowsController,
                    environment: environment,
                    updateImmediately: updateImmediately
                )
                updateAppKitSubmenuIfNeeded(id: item.id, submenu: menuItem.submenu)
            }
        }

        // TODO: AppKitMainMenuEffects
        // AppKitMainMenuEffects.standardEffects.apply(
        //     to: mainMenu,
        //     id: .root,
        //     includeDynamicContent: true,
        //     appGraph: AppGraph.shared
        // )
    }
}
#endif
