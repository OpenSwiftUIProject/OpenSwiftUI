//
//  UIKitMainMenuController.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: B619265B3CBBC7F42E2392FC185432F2 (SwiftUI)

#if os(iOS) || os(visionOS)
import COpenSwiftUI
import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import UIKit

// MARK: - UIKitMainMenuController

class UIKitMainMenuController: UIResponder {
    private var topLevelItemCoordinators: [String: MainMenuItemCoordinator] = [:]
    private var keyCommandMap: [KeyCommandID: () -> Void] = [:]
    private var commandsListVersion: DisplayList.Version = DisplayList.Version()

    override init() {
        super.init()
        AppGraph.shared?.addObserver(self)
    }

    var supportsMainMenu: Bool {
        UIDevice.current.userInterfaceIdiom != .phone || isGreymatterEligible
    }

    @inline(__always)
    private var isGreymatterEligible: Bool {
        var answer: EligibilityAnswer = .invalid
        guard os_eligibility_get_domain_answer(.greymatter, &answer, nil, nil, nil) == 0 else {
            return false
        }
        return answer == .eligible
    }

    override func buildMenu(with builder: any UIMenuBuilder) {
        guard let appGraph = AppGraph.shared, supportsMainMenu else {
            return
        }
        let environment = appGraph.environment.configuredForRoot()
        let focusedValues = appGraph.focusedValues
        let commandsList = Graph.withoutUpdate {
            appGraph.rootCommandsList ?? CommandsList(items: [])
        }
        commandsListVersion = commandsList.version
        synthesizeSystemMenus(builder)
        var resolved = _ResolvedCommands()
        commandsList.resolveOperations(into: &resolved)
        let items = resolved.mainMenuItems(env: environment)
        var coordinators: [MainMenuItemCoordinator] = []
        for item in items {
            let coordinator = topLevelItemCoordinators[item.name]
                ?? MainMenuItemCoordinator(item, environment: environment)
            coordinator.menuHost.mainMenuItem = item
            coordinator.menuHost.focusedValues = focusedValues
            coordinator.updateIfNeeded()
            coordinators.append(coordinator)
            topLevelItemCoordinators[item.name] = coordinator
        }
        var newKeyCommandMap: [KeyCommandID: () -> Void] = [:]
        for coordinator in coordinators {
            for instruction in coordinator.instructions {
                builder.perform(instruction: instruction)
            }
            newKeyCommandMap.merge(coordinator.builderContext.keyCommandMap) { first, _ in first }
        }
        keyCommandMap = newKeyCommandMap
    }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        if let keyCommand = sender as? UIKeyCommand,
           let id = keyCommand.discoverabilityID {
            return keyCommandMap[id] != nil
        }
        return super.canPerformAction(action, withSender: sender)
    }

    override func _performMainMenuShortcutKeyCommand(_ keyCommand: UIKeyCommand) {
        if let id = keyCommand.discoverabilityID,
           let action = keyCommandMap[id] {
            action()
        }
    }

    private func synthesizeSystemMenus(_ builder: any UIMenuBuilder) {
        let importExportMenu = UIMenu(
            title: "",
            identifier: .synthesizedImportExport,
            options: .displayInline,
            children: []
        )
        builder.insertSibling(importExportMenu, afterMenu: .close)
        builder.replaceChildren(ofMenu: .edit) { children in
            guard let index = children.firstIndex(where: { ($0 as? UIMenu)?.identifier == .spelling }) else {
                return children
            }
            var children = children
            let range = index ..< (index + 4)
            let textEditingMenu = UIMenu(
                title: "",
                identifier: .synthesizedTextEditing,
                options: .displayInline,
                children: Array(children[range])
            )
            children.replaceSubrange(range, with: [textEditingMenu])
            return children
        }
        builder.replaceChildren(ofMenu: .format) { children in
            [
                UIMenu(
                    title: "",
                    identifier: .synthesizedTextFormatting,
                    options: .displayInline,
                    children: children
                )
            ]
        }
    }

    private func documentCommands() -> PlatformItemList {
        let placements: [CommandGroupPlacement] = [.saveItem, .printItem]
        var items: [PlatformItemList.Item] = []
        for coordinator in topLevelItemCoordinators.values {
            for placement in placements {
                if let list = coordinator.builderContext.placementMap.map[placement.id] {
                    items.append(contentsOf: list.items)
                }
            }
        }
        return PlatformItemList(items: items)
    }

    @inline(__always)
    func updateEnvironment(_ env: inout EnvironmentValues) {
        env.documentCommands = documentCommands()
    }
}

// MARK: - UIKitMainMenuController + AppGraphObserver

extension UIKitMainMenuController: AppGraphObserver {
    func scenesDidChange(phaseChanged: Bool) {
        _openSwiftUIEmptyStub()
    }

    func commandsDidChange() {
        let newVersion = AppGraph.shared.map { ($0.rootCommandsList ?? CommandsList(items: [])).version }
        if newVersion != commandsListVersion, supportsMainMenu {
            UIMenuSystem.main.setNeedsRebuild()
        }
    }
}

// MARK: - MainMenuItemCoordinator

private final class MainMenuItemCoordinator: MainMenuItemHostDelegate {
    var menuHost: MainMenuItemHost
    var builderContext: MenuBuilderContext = MenuBuilderContext()
    var instructions: [MenuBuilderInstruction] = []
    var needsUpdate: Bool = true

    init(_ item: MainMenuItem, environment: EnvironmentValues) {
        menuHost = MainMenuItemHost(
            item,
            environment: environment,
            focusedValues: FocusedValues(),
            focusStore: FocusStore()
        )
        menuHost.delegate = self
    }

    deinit {
        menuHost.delegate = nil
    }

    func menuHostDidChangeMenuItems(_ host: MainMenuItemHost) {
        needsUpdate = true
        updateIfNeeded()
    }

    func updateIfNeeded() {
        guard needsUpdate else {
            return
        }
        needsUpdate = false
        menuHost.viewGraph.requestedOutputs.formUnion(.platformItemList)
        menuHost.render(updateDisplayList: false, targetTimestamp: nil)
        let list = menuHost.platformItemList
        guard !list.items.isEmpty else {
            return
        }
        builderContext = list.buildMainMenu()
        switch builderContext.placementKind {
        case .unknown:
            break
        case .standAlone:
            instructions = [
                .siblingBefore(
                    .window,
                    UIMenu(
                        title: menuHost.mainMenuItem.name,
                        children: builderContext.menuElements
                    )
                )
            ]
        case .merge:
            instructions = mergeInstructions(from: builderContext)
        }
        UIMenuSystem.main.setNeedsRebuild()
    }

    func mergeInstructions(from context: MenuBuilderContext) -> [MenuBuilderInstruction] {
        var lastSiblingByPlacement: [UIMenu.Identifier: UIMenu.Identifier] = [:]
        var replacementsByPlacement: [UIMenu.Identifier: [UIMenuElement]] = [:]
        var instructions = context.menuElements.compactMap { element -> MenuBuilderInstruction? in
            guard let operation = context.operationMap[element],
                  let targetID = MenuBuilderInstruction.placements[operation.placement.id] else {
                return nil
            }
            let menu = element as? UIMenu
            switch operation.mutation {
            case .append:
                if let menu {
                    let siblingID = lastSiblingByPlacement[targetID] ?? targetID
                    lastSiblingByPlacement[targetID] = menu.identifier
                    return .siblingAfter(siblingID, menu)
                } else if replacementsByPlacement[targetID] == nil {
                    return .childAfter(targetID, element)
                } else {
                    return nil
                }
            case .prepend:
                if let menu {
                    return .siblingBefore(targetID, menu)
                } else if replacementsByPlacement[targetID] == nil {
                    return .childBefore(targetID, element)
                } else {
                    return nil
                }
            case .replace:
                if let menu, menu.options.contains(.displayInline) {
                    replacementsByPlacement[targetID, default: []].append(contentsOf: menu.children)
                } else {
                    replacementsByPlacement[targetID, default: []].append(element)
                }
                return nil
            default:
                return nil
            }
        }
        for (targetID, elements) in replacementsByPlacement {
            instructions.append(.replace(targetID, elements))
        }
        return instructions
    }
}

// MARK: - MenuBuilderInstruction

private enum MenuBuilderInstruction {
    case childBefore(UIMenu.Identifier, UIMenuElement)
    case childAfter(UIMenu.Identifier, UIMenuElement)
    case siblingBefore(UIMenu.Identifier, UIMenu)
    case siblingAfter(UIMenu.Identifier, UIMenu)
    case replace(UIMenu.Identifier, [UIMenuElement])

    static let placements: [UUID: UIMenu.Identifier] = [
        CommandGroupPlacement.appInfo.id: .about,
        CommandGroupPlacement.appSettings.id: .preferences,
        CommandGroupPlacement.systemServices.id: .services,
        CommandGroupPlacement.appVisibility.id: .hide,
        CommandGroupPlacement.appTermination.id: .quit,
        CommandGroupPlacement.newItem.id: .newScene,
        CommandGroupPlacement.saveItem.id: .close,
        CommandGroupPlacement.importExport.id: .synthesizedImportExport,
        CommandGroupPlacement.printItem.id: .print,
        CommandGroupPlacement.undoRedo.id: .undoRedo,
        CommandGroupPlacement.pasteboard.id: .standardEdit,
        CommandGroupPlacement.textEditing.id: .synthesizedTextEditing,
        CommandGroupPlacement.textFormatting.id: .synthesizedTextFormatting,
        CommandGroupPlacement.toolbar.id: .toolbar,
        CommandGroupPlacement.sidebar.id: .fullscreen,
        CommandGroupPlacement.windowSize.id: .minimizeAndZoom,
        CommandGroupPlacement.windowArrangement.id: .bringAllToFront,
        CommandGroupPlacement.help.id: .help,
    ]
}

// MARK: - UIMenu.Identifier + Synthesized

extension UIMenu.Identifier {
    fileprivate static let synthesizedImportExport = UIMenu.Identifier("org.OpenSwiftUIProject.OpenSwiftUI.synthesized.importExport")
    fileprivate static let synthesizedTextEditing = UIMenu.Identifier("org.OpenSwiftUIProject.OpenSwiftUI.synthesized.textEditing")
    fileprivate static let synthesizedTextFormatting = UIMenu.Identifier("org.OpenSwiftUIProject.OpenSwiftUI.synthesized.textFormatting")
}

// MARK: - UIMenuBuilder + MenuBuilderInstruction

extension UIMenuBuilder {
    fileprivate func perform(instruction: MenuBuilderInstruction) {
        switch instruction {
        case let .childBefore(id, element):
            replaceChildren(ofMenu: id) { [element] + $0 }
        case let .childAfter(id, element):
            replaceChildren(ofMenu: id) { $0 + [element] }
        case let .siblingBefore(id, menu):
            insertSibling(menu, beforeMenu: id)
        case let .siblingAfter(id, menu):
            insertSibling(menu, afterMenu: id)
        case let .replace(id, elements):
            replaceChildren(ofMenu: id) { _ in elements }
        }
    }
}
#endif
