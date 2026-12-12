//
//  PlatformItemListMenus_Mac.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: FAC181F369DD6DB976B974E24A2F3570 (SwiftUI)

#if os(macOS)
import AppKit
import COpenSwiftUI
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - PlatformItemList + NSMenu

extension PlatformItemList {
    var menuItems: [NSMenuItem] {
        flattenedItems.compactMap { $0.menuItem }
    }

    func update(_ menu: NSMenu, in mode: AppKitMenuConfiguration.Mode? = nil) {
        let diffableMenu = menu as? any DiffableMenu
        let items = if case .pullDown = mode {
            [Item(systemItem: .divider)] + flattenedItems
        } else {
            flattenedItems
        }
        guard !items.isEmpty else {
            menu.removeAllItems()
            diffableMenu?.cachedItems = items
            return
        }
        let cachedItems = diffableMenu?.cachedItems ?? []
        if !cachedItems.isEmpty, cachedItems.count == menu.numberOfItems {
            let changes = CollectionChanges(
                from: cachedItems.map(\.configurationIdentifier),
                to: items.map(\.configurationIdentifier)
            )
            for range in changes.removals.reversed() {
                for index in range.reversed() {
                    menu.removeItem(at: index)
                }
            }
            for range in changes.insertions {
                for index in range {
                    if let menuItem = items[index].menuItem {
                        menu.insertItem(menuItem, at: index)
                    }
                }
            }
            for (oldRange, newRange) in changes.matches {
                for (_, newIndex) in zip(oldRange, newRange) {
                    let item = items[newIndex]
                    if let existing = menu.item(at: newIndex) {
                        let updated = item.update(existing as? OpenSwiftUIMenuItem)
                        if updated !== existing {
                            menu.removeItem(at: newIndex)
                            menu.insertItem(updated, at: newIndex)
                        }
                    }
                }
            }
        } else {
            menu.items = items.compactMap { $0.menuItem }
        }
        diffableMenu?.cachedItems = items
    }

    private var flattenedItems: [Item] {
        var result: [Item] = []
        for item in items {
            if case .section = item.systemItem, let children = item.children {
                result.append(Item(systemItem: .divider))
                if let string = item.text?.string {
                    var header = Item(systemItem: .section)
                    header.text = NSAttributedString(string: string)
                    result.append(header)
                }
                result.append(contentsOf: children.flattenedItems)
                result.append(Item(systemItem: .divider))
            } else {
                result.append(item)
            }
        }
        return result
    }
}

// MARK: - PlatformItemList.Item + NSMenuItem

extension PlatformItemList.Item {
    func update(_ existingItem: OpenSwiftUIMenuItem?) -> NSMenuItem {
        var menuItem: NSMenuItem = existingItem ?? OpenSwiftUIMenuItem()
        guard !isExternal else {
            return menuItem
        }
        if case .divider = systemItem {
            return menuItem.isSeparatorItem ? menuItem : OpenSwiftUIMenuItem.separator()
        }
        // TODO: Handle SystemItem.shareLink via OpenSwiftUISharingServicePicker.
        if menuItem.isSeparatorItem {
            menuItem = OpenSwiftUIMenuItem()
        }
        if let text, text.hasStylingAttributes {
            menuItem.title = text.string
            menuItem.attributedTitle = text
        } else {
            menuItem.title = text?.string ?? ""
            menuItem.attributedTitle = nil
        }
        if menuItem.subtitle != subtitle {
            menuItem.subtitle = subtitle
        }
        if let badge {
            if menuItem.badge?.stringValue != badge {
                menuItem.badge = NSMenuItemBadge(string: badge)
            }
        } else if menuItem.badge != nil {
            menuItem.badge = nil
        }
        if menuItem.indentationLevel != indentationLevel {
            menuItem.indentationLevel = indentationLevel
        }
        let identifier = platformIdentifier.map { NSUserInterfaceItemIdentifier($0) }
        let isSection = if case .section = systemItem { true } else { false }
        menuItem.setSectionHeader(isSection)
        let isSectionHeader = menuItem.isSectionHeader
        if selectionBehavior != nil || children != nil {
            menuItem.identifier = identifier
            if let swiftMenuItem = menuItem as? OpenSwiftUIMenuItem {
                applySelectionBehavior(swiftMenuItem)
            }
            applyChildren(menuItem)
        } else {
            if !isSectionHeader {
                menuItem.target = nil
                menuItem.action = nil
                menuItem.representedObject = nil
                menuItem.isEnabled = false
            }
            menuItem.submenu = nil
            menuItem.identifier = identifier
        }
        if let swiftMenuItem = menuItem as? OpenSwiftUIMenuItem {
            swiftMenuItem.onHover = onHover
            swiftMenuItem.isPickerOption = selectionBehavior?.isPickerOption ?? false
        }
        menuItem.toolTip = tooltip
        menuItem.tag = platformTag ?? 0
        if case let .palette(effect) = systemItem, effect != .automatic {
            menuItem.onStateImage = resolvedMenuItemImage
            menuItem.offStateImage = resolvedMenuItemImage
        } else {
            menuItem.image = resolvedMenuItemImage
        }
        menuItem._setMatchImageToControlSize(scaleDownMenuImage)
        switch toggleState {
        case .on:
            menuItem.state = .on
        case .off, nil:
            menuItem.state = .off
        case .mixed:
            menuItem.state = .mixed
        }
        menuItem.allowsKeyEquivalentWhenHidden = allowsKeyEquivalentWhenHidden
        menuItem.isHidden = isHidden
        menuItem.isAlternate = isAlternate
        menuItem._setIsAlternateDespiteNonmatchingModifiers(isAlternateDespiteNonMatchingKeyEquivalent)
        menuItem.keyEquivalentModifierMask = NSEvent.ModifierFlags(keyboardShortcut?.modifiers ?? [])
        if let keyboardShortcut {
            let key = String(keyboardShortcut.key.character)
            menuItem.keyEquivalent = isLinkedOnOrAfter(.v3) ? key.lowercased() : key
        } else {
            menuItem.keyEquivalent = ""
        }
        switch keyboardShortcut?.localization.style {
        case .automatic, nil:
            menuItem.allowsAutomaticKeyEquivalentLocalization = true
            menuItem.allowsAutomaticKeyEquivalentMirroring = true
        case .withoutMirroring:
            menuItem.allowsAutomaticKeyEquivalentLocalization = true
            menuItem.allowsAutomaticKeyEquivalentMirroring = false
        case .custom:
            menuItem.allowsAutomaticKeyEquivalentLocalization = false
            menuItem.allowsAutomaticKeyEquivalentMirroring = false
        }
        applyAccessibilityProperties(to: menuItem, textAttribute: .title)
        return menuItem
    }

    fileprivate var menuItem: NSMenuItem? {
        if case .divider = systemItem {
            return OpenSwiftUIMenuItem.separator()
        } else if isExternal {
            return resolvedExternalItem
        } else {
            return update(nil)
        }
    }

    fileprivate var resolvedExternalItem: NSMenuItem? {
        guard isExternal, let platformIdentifier else {
            return nil
        }
        let menu: NSMenu
        if let existing = NSMenu._menus(withName: platformIdentifier)?.first as? NSMenu {
            menu = existing
        } else if platformIdentifier == "NSFontMenu" {
            guard let fontMenu = NSFontManager.shared.fontMenu(true) else {
                return nil
            }
            menu = fontMenu
        } else {
            guard let text else {
                return nil
            }
            let created = NSMenu(title: text.string)
            created._setMenuName(platformIdentifier)
            menu = created
        }
        menu.prepareForReuse()
        let item = OpenSwiftUIMenuItem()
        item.submenu = menu
        item.title = menu.title
        return item
    }

    private var subtitle: String? {
        labelGroupChildren?.items.first?.text?.string
    }

    private func applySelectionBehavior(_ menuItem: OpenSwiftUIMenuItem) {
        let isSectionHeader = menuItem.isSectionHeader
        guard let selectionBehavior else {
            if !isSectionHeader {
                menuItem.target = nil
                menuItem.action = nil
                menuItem.representedObject = nil
                menuItem.isEnabled = false
            }
            return
        }
        if let platformSelector = selectionBehavior.platformSelector {
            menuItem.updateTargetAction(nil, action: isEnabled ? platformSelector : nil, callback: nil)
            menuItem.isEnabled = isEnabled
        } else if let onSelect = selectionBehavior.onSelect {
            let callback = MenuItemCallback(handler: onSelect)
            menuItem.updateTargetAction(
                callback,
                action: #selector(MenuItemCallback.menuAction(_:)),
                callback: callback
            )
            menuItem.isEnabled = true
        } else if selectionBehavior.isPickerOption {
            let callback = MenuItemCallback(handler: {})
            menuItem.updateTargetAction(
                callback,
                action: #selector(MenuItemCallback.menuAction(_:)),
                callback: callback
            )
            menuItem.isEnabled = false
        } else if !isSectionHeader {
            menuItem.target = nil
            menuItem.action = nil
            menuItem.representedObject = nil
            menuItem.isEnabled = false
        }
    }

    private func applyChildren(_ menuItem: NSMenuItem) {
        guard let children else {
            menuItem.submenu = nil
            return
        }
        let submenu: NSMenu
        if let platformIdentifier,
           let existing = NSMenu._menus(withName: platformIdentifier)?.first as? NSMenu {
            existing.prepareForReuse()
            submenu = existing
        } else {
            let created = OpenSwiftUIMenu(title: text?.string ?? "")
            created.autoenablesItems = false
            if let platformIdentifier {
                created._setMenuName(platformIdentifier)
            }
            submenu = created
        }
        if case .palette = systemItem {
            submenu.presentationStyle = .palette
        } else {
            submenu.presentationStyle = .regular
        }
        children.update(submenu, in: nil)
        menuItem.submenu = submenu
        menuItem.isEnabled = true
    }
}

// MARK: - NSAttributedString + Styling

extension NSAttributedString {
    fileprivate var hasStylingAttributes: Bool {
        var result = false
        enumerateAttributes(in: range) { attributes, _, stop in
            var keys = Set(attributes.keys)
            keys.remove(.languageIdentifier)
            if !keys.isEmpty {
                result = true
                stop.pointee = true
            }
        }
        return result
    }
}

// MARK: - DiffableMenu

protocol DiffableMenu: NSMenu {
    var cachedItems: [PlatformItemList.Item] { get set }
}

// MARK: - OpenSwiftUIMenu

class OpenSwiftUIMenu: NSMenu, DiffableMenu {
    var cachedItems: [PlatformItemList.Item] = []
}

// MARK: - OpenSwiftUIMenuItem

class OpenSwiftUIMenuItem: NSMenuItem {
    var onHover: ((Bool) -> Void)?
    private var platformItemAction: MenuItemCallback?
    var isPickerOption: Bool = false

    fileprivate func updateTargetAction(
        _ target: AnyObject?,
        action: Selector?,
        callback: MenuItemCallback?
    ) {
        if self.target == nil || self.target === target || self.target is NSPopUpButtonCell {
            self.target = target
            self.action = action
        }
        if let platformItemAction, let callback, self.target !== callback {
            platformItemAction.handler = callback.handler
        } else {
            platformItemAction = callback
        }
    }
}

// MARK: - MenuItemCallback

private class MenuItemCallback {
    var handler: () -> Void

    init(handler: @escaping () -> Void) {
        self.handler = handler
    }

    @objc
    func menuAction(_ sender: NSMenuItem?) {
        handler()
    }
}

// MARK: - UpdateVisibleAppKitMenuInteraction

struct UpdateVisibleAppKitMenuInteraction: StatefulRule {
    weak var menu: NSMenu?
    @WeakAttribute var itemList: PlatformItemList?

    typealias Value = Void

    func updateValue() {
        if let itemList, let menu {
            itemList.update(menu, in: nil)
        }
    }
}

#endif
