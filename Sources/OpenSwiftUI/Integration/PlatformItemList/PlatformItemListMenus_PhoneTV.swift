//
//  PlatformItemListMenus_PhoneTV.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 0F42DDF44729C152DA9EC9F6F4D00118 (SwiftUI)

#if os(iOS) || os(visionOS)
import COpenSwiftUI
import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import UIKit

// MARK: - MenuIdentifiable

private protocol MenuIdentifiable {
    var menuIdentifier: String { get }
}

extension UIAction: MenuIdentifiable {
    fileprivate var menuIdentifier: String { identifier.rawValue }
}

extension UIMenu: MenuIdentifiable {
    fileprivate var menuIdentifier: String { identifier.rawValue }
}

// MARK: - KeyCommandID

struct KeyCommandID: Hashable {
    var seed: Int
}

private let keyCommandIDKey = "org.OpenSwiftUIProject.OpenSwiftUI.keyCommandID"

extension UIKeyCommand {
    var discoverabilityID: KeyCommandID? {
        guard let dictionary = propertyList as? NSDictionary,
              let number = dictionary[keyCommandIDKey] as? NSNumber else {
            return nil
        }
        return KeyCommandID(seed: number.intValue)
    }
}

// MARK: - MenuBuilderContext

struct MenuBuilderContext {
    enum PlacementKind: Hashable {
        case unknown
        case standAlone
        case merge
    }

    struct PlacementMap {
        var map: [UUID: PlatformItemList] = [:]
    }

    var placementKind: PlacementKind = .unknown
    var keyCommandMap: [KeyCommandID: () -> Void] = [:]
    var placementMap: PlacementMap = PlacementMap()
    var menuElements: [UIMenuElement] = []
    var operationMap: [UIMenuElement: CommandOperation] = [:]

    mutating func mergeMaps(from other: MenuBuilderContext) {
        guard !other.keyCommandMap.isEmpty
            || !other.placementMap.map.isEmpty
            || !other.operationMap.isEmpty else {
            return
        }
        keyCommandMap.merge(other.keyCommandMap) { current, _ in current }
        placementMap.map.merge(other.placementMap.map) { current, _ in current }
        operationMap.merge(other.operationMap) { current, _ in current }
    }
}

// MARK: - PlatformItemList + UIMenu

extension PlatformItemList {
    var uiMenuElements: [UIMenuElement] {
        buildMenu().menuElements
    }

    func buildMainMenu() -> MenuBuilderContext {
        buildMenu(options: [.keyCommands, .commandOperations])
    }

    private func buildMenu(options: MenuVisitor.Options = []) -> MenuBuilderContext {
        var uniqueNames: [String] = []
        var visitor = MenuVisitor(options: options)
        visitor.visit(self, uniqueNames: &uniqueNames)
        return visitor.result
    }
}

// MARK: - MenuVisitor

private struct MenuVisitor {
    struct Options: OptionSet {
        let rawValue: Int

        static let keyCommands = Options(rawValue: 1 << 0)
        static let commandOperations = Options(rawValue: 1 << 1)
    }

    struct MenuStackGroup {
        var item: PlatformItemList.Item
        var elements: [UIMenuElement]

        static let empty = MenuStackGroup(item: .init(), elements: [])
    }

    var options: Options
    var result: MenuBuilderContext = MenuBuilderContext()
    var needsNewSubmenu: Bool = false
    var menuStack: [MenuStackGroup] = [.empty]

    mutating func reset() {
        result = MenuBuilderContext()
        needsNewSubmenu = false
        menuStack = [.empty]
    }

    mutating func visit(_ list: PlatformItemList, uniqueNames: inout [String]) {
        reset()
        for item in list.items {
            if result.placementKind == .unknown, let operation = item.commandOperation {
                result.placementKind = operation.mutation == .topLevel ? .standAlone : .merge
            }
            if case .divider = item.systemItem {
                menuStack.append(MenuStackGroup(item: item, elements: []))
                needsNewSubmenu = false
            } else if let children = item.children {
                var childVisitor = MenuVisitor(options: options)
                childVisitor.visit(children, uniqueNames: &uniqueNames)
                switch item.systemItem {
                case .section, .controlGroup:
                    menuStack.append(MenuStackGroup(item: item, elements: childVisitor.result.menuElements))
                    needsNewSubmenu = true
                default:
                    var identifier = item.configurationIdentifier.identifier
                    if !needsNewSubmenu {
                        identifier = uniqueMenuIdentifier(in: uniqueNames, candidate: identifier)
                        uniqueNames.append(identifier)
                    }
                    let templateAction = item.uiAction(identifier)
                    var menuOptions: UIMenu.Options = isLinkedOnOrAfter(.v6) ? UIMenu.Options(rawValue: 1 << 4) : []
                    if case .palette = item.systemItem {
                        menuOptions.formUnion([.displayInline, .displayAsPalette])
                    }
                    let submenu = UIMenu(
                        title: templateAction.title,
                        subtitle: templateAction.subtitle,
                        image: templateAction.image,
                        identifier: UIMenu.Identifier(identifier),
                        options: menuOptions,
                        preferredElementSize: .automatic,
                        children: childVisitor.result.menuElements
                    )
                    item.applyAccessibilityProperties(to: submenu)
                    appendMenuItem(submenu)
                    if options.contains(.commandOperations),
                       let operation = item.commandOperation {
                        result.operationMap[submenu] = operation
                    }
                }
                if options.contains(.commandOperations) {
                    result.mergeMaps(from: childVisitor.result)
                }
            } else {
                buildUIMenuElement(item, uniqueNames: &uniqueNames)
            }
            if options.contains(.keyCommands), let operation = item.commandOperation {
                var groupList = result.placementMap.map[operation.placement.id] ?? PlatformItemList(items: [])
                groupList.items.append(item)
                result.placementMap.map[operation.placement.id] = groupList
            }
        }
        let includeOperations = options.contains(.commandOperations)
        var elements = menuStack[0].elements
        let inlineGroups: [UIMenuElement] = menuStack.dropFirst().map { group in
            let identifier = uniqueMenuIdentifier(
                in: uniqueNames,
                candidate: group.item.configurationIdentifier.identifier
            )
            uniqueNames.append(identifier)
            let groupMenu = UIMenu(
                title: group.item.text?.string ?? "",
                subtitle: nil,
                image: nil,
                identifier: UIMenu.Identifier(identifier),
                options: .displayInline,
                preferredElementSize: .automatic,
                children: group.elements
            )
            if case .controlGroup = group.item.systemItem {
                switch group.item.controlSize {
                case .mini:
                    groupMenu.preferredElementSize = .small
                case .small:
                    groupMenu.preferredElementSize = .medium
                default:
                    groupMenu.preferredElementSize = .large
                }
            }
            if includeOperations {
                if let operation = group.item.commandOperation {
                    result.operationMap[groupMenu] = operation
                } else if let firstChild = group.elements.first(where: { result.operationMap[$0] != nil }),
                          let operation = result.operationMap[firstChild] {
                    result.operationMap[groupMenu] = operation
                }
            }
            return groupMenu
        }
        elements.append(contentsOf: inlineGroups)
        result.menuElements = elements
    }

    mutating func appendMenuItem(_ item: UIMenuElement) {
        if needsNewSubmenu {
            menuStack.append(.empty)
            needsNewSubmenu = false
        }
        menuStack[menuStack.count - 1].elements.append(item)
    }

    mutating func buildUIMenuElement(_ item: PlatformItemList.Item, uniqueNames: inout [String]) {
        var identifier = item.configurationIdentifier.identifier
        if !needsNewSubmenu {
            identifier = uniqueMenuIdentifier(in: uniqueNames, candidate: identifier)
            uniqueNames.append(identifier)
        }
        let element: UIMenuElement
        if options.contains(.keyCommands), let keyCommand = item.uiKeyCommand {
            if let discoverabilityID = keyCommand.discoverabilityID {
                result.keyCommandMap[discoverabilityID] = item.selectionBehavior?.onSelect ?? {}
            }
            appendMenuItem(keyCommand)
            element = keyCommand
        } else {
            if let selector = item.selectionBehavior?.platformSelector,
               let text = item.text {
                element = UICommand(
                    title: text.string,
                    image: nil,
                    action: selector,
                    propertyList: nil,
                    alternates: [],
                    discoverabilityTitle: nil,
                    attributes: [],
                    state: .off
                )
            } else {
                element = item.uiAction(identifier)
            }
            appendMenuItem(element)
        }
        if options.contains(.keyCommands), let operation = item.commandOperation {
            result.operationMap[element] = operation
        }
    }

    private func uniqueMenuIdentifier(in existing: [String], candidate: String) -> String {
        var current = candidate
        var index = 1
        while existing.contains(current) {
            current = "\(candidate).\(index)"
            index += 1
        }
        return current
    }
}

// MARK: - PlatformItemList.Item + UIAction & UIKeyCommand

extension PlatformItemList.Item {
    fileprivate func uiAction(_ identifier: String) -> UIAction {
        let title = (label ?? text)?.string ?? ""
        let image = resolvedMenuItemImage
        let action = UIAction(
            title: title,
            subtitle: nil,
            image: image,
            selectedImage: nil,
            identifier: UIAction.Identifier(identifier),
            discoverabilityTitle: tooltip,
            attributes: [],
            state: .off
        ) { _ in
            selectionBehavior?.onSelect?()
        }
        action.subtitle = labelGroupChildren?.items.first?.text?.string
        switch toggleState {
        case .on:
            action.state = .on
        case .off, nil:
            action.state = .off
        case .mixed:
            action.state = .mixed
        }
        if case let .palette(effect) = systemItem, effect != .automatic {
            action.selectedImage = resolvedMenuItemImage
        }
        var attributes: UIMenuElement.Attributes = []
        let isActionEnabled: Bool
        if let selectionBehavior {
            isActionEnabled = selectionBehavior.onSelect != nil && isEnabled
        } else {
            isActionEnabled = children != nil
        }
        if !isActionEnabled {
            attributes.insert(.disabled)
        } else if buttonRole == .destructive {
            attributes.insert(.destructive)
        }
        if keepsMenuPresented {
            attributes.insert(.keepsMenuPresented)
        }
        action.attributes = attributes
        applyAccessibilityProperties(to: action)
        return action
    }

    fileprivate var uiKeyCommand: UIKeyCommand? {
        guard let keyboardShortcut else {
            return nil
        }
        var modifiers = keyboardShortcut.modifiers
        let character = keyboardShortcut.key.character
        let input: String
        if character.isUppercase, !isLinkedOnOrAfter(.v3) {
            modifiers.insert(.shift)
            input = character.lowercased()
        } else {
            input = String(character)
        }
        let title = text?.string ?? ""
        var modifierFlags: UIKeyModifierFlags = []
        if modifiers.contains(.capsLock) {
            modifierFlags.insert(.alphaShift)
        }
        if modifiers.contains(.shift) {
            modifierFlags.insert(.shift)
        }
        if modifiers.contains(.control) {
            modifierFlags.insert(.control)
        }
        if modifiers.contains(.option) {
            modifierFlags.insert(.alternate)
        }
        if modifiers.contains(.command) {
            modifierFlags.insert(.command)
        }
        if modifiers.contains(.numericPad) {
            modifierFlags.insert(.numericPad)
        }
        let seed = Int(makeUniqueID())
        let propertyList: NSDictionary = [keyCommandIDKey: NSNumber(value: seed)]
        let command = UIKeyCommand(
            title: title,
            image: image,
            action: #selector(UIResponder._performMainMenuShortcutKeyCommand(_:)),
            input: input,
            modifierFlags: modifierFlags,
            propertyList: propertyList
        )
        let isActionEnabled: Bool
        if let selectionBehavior {
            isActionEnabled = selectionBehavior.onSelect != nil && isEnabled
        } else {
            isActionEnabled = children != nil
        }
        command.attributes = isActionEnabled ? [] : .disabled
        switch keyboardShortcut.localization.style {
        case .automatic:
            command.allowsAutomaticLocalization = true
            command.allowsAutomaticMirroring = true
        case .withoutMirroring:
            command.allowsAutomaticLocalization = true
            command.allowsAutomaticMirroring = false
        case .custom:
            command.allowsAutomaticLocalization = false
            command.allowsAutomaticMirroring = false
        }
        return command
    }
}

// MARK: - UpdateContextMenuInteraction

struct UpdateContextMenuInteraction: StatefulRule {
    weak var menuInteraction: UIContextMenuInteraction?
    @WeakAttribute var itemList: PlatformItemList?

    typealias Value = Void

    func updateValue() {
        guard let itemList, let menuInteraction else {
            return
        }
        var elements = itemList.uiMenuElements
        var isRoot = true
        menuInteraction.updateVisibleMenu { menu in
            if isRoot {
                isRoot = false
                return menu.replacingChildren(elements)
            }
            for element in elements {
                if let submenu = element as? UIMenu,
                   submenu.identifier == menu.identifier {
                    elements = submenu.children
                    return submenu
                }
            }
            return UIMenu()
        }
    }
}

// MARK: - EnvironmentValues + documentCommands

extension EnvironmentValues {
    private struct DocumentCommandsKey: EnvironmentKey {
        static let defaultValue = PlatformItemList(items: [])
    }

    var documentCommands: PlatformItemList {
        get { self[DocumentCommandsKey.self] }
        set { self[DocumentCommandsKey.self] = newValue }
    }
}
#endif
