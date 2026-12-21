//
//  AppKitAccessibilityElement.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: CC31634E213D464AA8E11A9F2D302912 (SwiftUI)

#if os(macOS)
import AppKit
import COpenSwiftUI
import Foundation
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUI_SPI

// MARK: - AccessibilityNode + Label / Value Exposure

extension AccessibilityNode {
    enum LabelExposedAs {
        case label
        case value
    }

    enum ValueDescriptionExposedAs {
        case value
        case valueDescription
    }

    var labelExposedAs: LabelExposedAs {
        guard resolvedRole(forPlatformElement: false) == .staticText else {
            return .label
        }
        if properties.value?.platformValue != nil {
            return .label
        }
        if let valueTexts = properties.value?.description.text, !valueTexts.isEmpty {
            return .label
        }
        return .value
    }

    var valueExposedAs: ValueDescriptionExposedAs {
        if properties.value?.platformValue != nil {
            return .valueDescription
        }
        return .value
    }
}

// MARK: - AccessibilityNode + NSAccessibilityElementProtocol

extension AccessibilityNode: NSAccessibilityElementProtocol {
    func convertToScreenCoordinates(_ rect: CGRect) -> CGRect? {
        guard let view = viewRendererHost as? NSView,
              let window = view.window else {
            return nil
        }
        var adjusted = rect
        if _SemanticFeature_v3.isEnabled {
            adjusted.origin.y = window.frame.height - adjusted.origin.y - adjusted.height
        }
        return window.convertToScreen(adjusted)
    }

    @objc func accessibilityParent() -> Any? {
        let parentElement: Any?
        if let parent {
            parentElement = parent.representedElement
        } else if let view = viewRendererHost as? NSView,
                  visibility[.host, default: false] {
            parentElement = view
        } else {
            parentElement = nil
        }
        guard let parentElement else {
            return nil
        }
        let options = AccessibilityCore.TraversalOptions.defaultOptions(for: self)
        return AccessibilityCore.unignoredAncestor(of: parentElement, options: options)
    }

    @objc func accessibilityWindow() -> Any? {
        if let view = viewRendererHost as? NSView {
            return view.window
        }
        return nil
    }

    @objc func accessibilityShouldUseUniqueId() -> Bool {
        true
    }

    @objc var accessibilitySupportsOverriddenAttributes: Bool {
        false
    }

    @objc func isAccessibilityElement() -> Bool {
        switch impliedVisibility(consideringParent: true, with: nil) {
        case .element, .containerElement:
            true
        case .container, .hidden:
            false
        }
    }

    @objc func isAccessibilityEnabled() -> Bool {
        environment.isEnabled
    }

    @objc func isAccessibilitySelected() -> Bool {
        properties[trait: .isSelected, default: false]
    }

    @objc func accessibilityContainerType() -> NSAccessibilityContainerType {
        properties.dataSeriesConfiguration != nil ? .dataTable : .none
    }

    var impliedRole: NSAccessibility.Role {
        let traits = properties.traits
        if let value = properties.value,
           let role = value.impliedRole(for: traits)?.resolved.role {
            return role
        }
        for action in properties.actions {
            if let role = action.impliedRole(for: traits)?.resolved.role {
                return role
            }
        }
        if let role = traits.role {
            return role
        }
        switch impliedVisibility(consideringParent: true, with: nil) {
        case .container, .containerElement:
            return .group
        case .element, .hidden:
            return .unknown
        }
    }

    func resolvedRole(forPlatformElement: Bool) -> NSAccessibility.Role {
        if let explicit = properties.role {
            return explicit
        }
        if !forPlatformElement,
           let role = platformElement?.knownRepresentedElement.valueForAttribute(.role, asType: NSAccessibility.Role.self) {
            return role
        }
        let role = impliedRole
        guard let resolvedVisibility = visibility.resolved else {
            return role
        }
        switch resolvedVisibility {
        case .container, .containerElement:
            if role == .tabGroup
                || role == .radioGroup
                || role == .splitGroup
                || role == NSAccessibility.Role(rawValue: "AXOpaqueProviderGroup") {
                return role
            }
            return .group
        case .element, .hidden:
            return role
        }
    }

    func resolvedSubrole(forPlatformElement: Bool) -> NSAccessibility.Subrole? {
        if let explicit = properties.subrole, !explicit.rawValue.isEmpty {
            return explicit
        }
        if !forPlatformElement,
           let subrole = platformElement?.knownRepresentedElement.valueForAttribute(.subrole, asType: NSAccessibility.Subrole.self) {
            return subrole
        }
        let traits = properties.traits
        if let value = properties.value,
           let subrole = value.impliedRole(for: traits)?.resolved.subrole {
            return subrole
        }
        for action in properties.actions {
            if let subrole = action.impliedRole(for: traits)?.resolved.subrole {
                return subrole
            }
        }
        return traits.subrole
    }

    @objc func accessibilityRole() -> NSAccessibility.Role? {
        resolvedRole(forPlatformElement: false)
    }

    @objc func accessibilitySubrole() -> NSAccessibility.Subrole? {
        resolvedSubrole(forPlatformElement: false)
    }

    @objc func accessibilityRoleDescription() -> String? {
        if let custom = properties.roleDescription,
           let description = resolvedPlainText(custom),
           !description.isEmpty {
            return description
        }
        if let role = accessibilityRole() {
            return role.description(with: accessibilitySubrole())
        }
        return nil
    }

    var labelsToResolve: [Text]? {
        guard let texts = properties.labelStorage?.texts, !texts.isEmpty else {
            return nil
        }
        guard labelExposedAs == .label else {
            return nil
        }
        return texts
    }

    @objc func accessibilityLabel() -> String? {
        if let labels = labelsToResolve {
            return resolvedAttributedTexts(labels, includeDefaultAttributes: true)?.string
        }
        return platformElement?.knownRepresentedElement.valueForAttribute(.description, asType: String.self)
    }

    @objc func accessibilityAttributedLabel() -> NSAttributedString? {
        guard let labels = labelsToResolve else {
            return nil
        }
        return resolvedAttributedTexts(labels, includeDefaultAttributes: true)
    }

    var valueToResolve: AccessibilityValueStorage.Resolved? {
        if let value = properties.value, value.platformValue != nil {
            return .typed(value)
        }
        if let texts = properties.value?.description.text, !texts.isEmpty, valueExposedAs == .value {
            return .texts(texts)
        }
        if let texts = properties.labelStorage?.texts, !texts.isEmpty, labelExposedAs == .value {
            return .texts(texts)
        }
        if let toggleValue = resolvedToggleValue {
            return .typed(toggleValue)
        }
        return nil
    }

    var resolvedValue: Any? {
        guard let valueToResolve else {
            return nil
        }
        switch valueToResolve {
        case let .typed(storage):
            return storage.platformValue
        case let .texts(texts):
            return resolvedAttributedTexts(texts, includeDefaultAttributes: true)?.string
        }
    }

    @objc func accessibilityValue() -> Any? {
        if let value = resolvedValue {
            return value
        }
        return platformElement?.knownRepresentedElement.valueForAttribute(.value, asType: Any.self)
    }

    @objc func setAccessibilityValue(_ accessibilityValue: Any?) {
        _openSwiftUIEmptyStub()
    }

    @objc func accessibilityValueDescription() -> String? {
        guard valueExposedAs == .valueDescription,
              let texts = properties.value?.description.text,
              !texts.isEmpty else {
            return nil
        }
        return resolvedAttributedTexts(texts, includeDefaultAttributes: true)?.string
    }

    @objc func accessibilityHelp() -> String? {
        resolvedPlainTextHint
    }

    @objc func accessibilityUserInputLabels() -> [String]? {
        guard let labels = properties.inputLabels else {
            return nil
        }
        let resolved = labels.compactMap { resolvedPlainText($0) }.filter { !$0.isEmpty }
        return resolved.isEmpty ? nil : resolved
    }

    @objc func accessibilityAttributedUserInputLabels() -> [NSAttributedString]? {
        guard let labels = properties.inputLabels else {
            return nil
        }
        let resolved = labels.compactMap {
            AccessibilityCore.textResolvedToAttributedText($0, in: environment)
        }.filter { $0.length > 0 }
        return resolved.isEmpty ? nil : resolved
    }

    @objc func accessibilityIdentifier() -> String {
        properties.identifierStorage?.value ?? ""
    }

    @objc func accessibilityFrame() -> NSRect {
        if visibility[.host, default: false],
           let view = viewRendererHost as? NSView {
            return view.accessibilityFrame()
        }
        guard let frame = contentFrame(with: nil),
              let screenFrame = convertToScreenCoordinates(frame) else {
            return .zero
        }
        return screenFrame
    }

    @objc func accessibilityPath() -> CGPath? {
        guard let contentPath,
              let view = viewRendererHost as? NSView,
              let window = view.window else {
            return nil
        }
        let windowFrame = window.frame
        var transform: CGAffineTransform
        if _SemanticFeature_v3.isEnabled {
            transform = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: windowFrame.origin.x, ty: windowFrame.origin.y + windowFrame.height)
        } else {
            transform = CGAffineTransform(translationX: windowFrame.origin.x, y: windowFrame.origin.y)
        }
        return contentPath.cgPath.copy(using: &transform)
    }

    @objc func accessibilityActivationPoint() -> NSPoint {
        let frame = accessibilityFrame()
        return NSPoint(
            x: frame.origin.x + frame.width * 0.5,
            y: frame.origin.y + frame.height * 0.5
        )
    }

    func platformChildren(
        options: AccessibilityCore.TraversalOptions
    ) -> [PlatformAccessibilityElement] {
        let showAll = NSAccessibilityShouldShowAllObjectsForAccessibility()
        if !options.contains(.sorted),
           impliedVisibility(consideringParent: true, with: nil) == .container {
            let children = AccessibilityCore.queryChildren(element: self, options: options)
            return filterPlatformChildren(children, options: options, showAll: showAll)
        }
        let children = AccessibilityCore.queryChildren(element: self, options: options)
        return filterPlatformChildren(children, options: options, showAll: showAll)
    }

    private func filterPlatformChildren(
        _ nodes: [AccessibilityNode],
        options: AccessibilityCore.TraversalOptions,
        showAll: Bool
    ) -> [PlatformAccessibilityElement] {
        var result: [PlatformAccessibilityElement] = []
        result.reserveCapacity(nodes.count)
        for node in nodes {
            let element = node.representedElement
            if showAll || options.contains(.forAutomation) {
                result.append(element)
            } else if options.contains(.sorted),
                      let unignored = NSAccessibilityUnignoredChildrenInNavigationOrder([element]) as? [PlatformAccessibilityElement] {
                result.append(contentsOf: unignored)
            } else if let unignored = NSAccessibility.unignoredChildren(from: [element]) as? [PlatformAccessibilityElement] {
                result.append(contentsOf: unignored)
            }
        }
        return result
    }

    @objc func accessibilityChildren() -> [Any]? {
        let options = AccessibilityCore.TraversalOptions.defaultOptions(for: self)
        return platformChildren(options: options)
    }

    @objc func accessibilityChildrenInNavigationOrder() -> [any NSAccessibilityElementProtocol]? {
        var options = AccessibilityCore.TraversalOptions.defaultOptions(for: self)
        options.insert(.sorted)
        return platformChildren(options: options).compactMap { $0 as? any NSAccessibilityElementProtocol }
    }

    @objc override var _accessibilityAllowsAutomationElements: Bool {
        get {
            if let host = viewRendererHost as? NSObject {
                return host._accessibilityAllowsAutomationElements
            }
            return false
        }
        set {}
    }

    @objc override func accessibilityHitTest(_ point: NSPoint) -> Any? {
        AccessibilityCore.hitTest(for: self, at: point)
    }

    // MARK: - Actions

    @objc func accessibilityPerformPress() -> Bool {
        sendAction(.default)
    }

    @objc func accessibilityPerformCancel() -> Bool {
        sendAction(.escape)
    }

    @objc func accessibilityPerformShowMenu() -> Bool {
        sendAction(.showMenu)
    }

    @objc func accessibilityPerformDelete() -> Bool {
        sendAction(.delete)
    }

    @objc func accessibilityPerformIncrement() -> Bool {
        sendAction(AccessibilityAdjustableAction(continuous: false), value: .increment)
    }

    @objc func accessibilityPerformDecrement() -> Bool {
        sendAction(AccessibilityAdjustableAction(continuous: false), value: .decrement)
    }

    @objc func accessibilityCustomActions() -> [NSAccessibilityCustomAction]? {
        let actions = namedActions.map { resolved in
            NSAccessibilityCustomAction(name: resolved.name.string) { [weak self] in
                self?.sendAction(named: resolved.name.string) ?? false
            }
        }
        return actions.isEmpty ? nil : actions
    }

    @objc override func accessibilityActionNames() -> [NSAccessibility.Action] {
        var actions: [NSAccessibility.Action] = []
        if hasAction(.default) {
            actions.append(.press)
        }
        if hasAction(.escape) {
            actions.append(.cancel)
        }
        if hasAction(.showMenu) {
            actions.append(.showMenu)
        }
        if hasAction(.delete) {
            actions.append(.delete)
        }
        if hasAction(AccessibilityAdjustableAction(continuous: false)) {
            actions.append(.increment)
            actions.append(.decrement)
        }
        return actions
    }

    @objc override func accessibilityPerformAction(_ action: NSAccessibility.Action) {
        switch action {
        case .press:
            _ = accessibilityPerformPress()
        case .cancel:
            _ = accessibilityPerformCancel()
        case .showMenu:
            _ = accessibilityPerformShowMenu()
        case .delete:
            _ = accessibilityPerformDelete()
        case .increment:
            _ = accessibilityPerformIncrement()
        case .decrement:
            _ = accessibilityPerformDecrement()
        default:
            break
        }
    }

    // MARK: - Focus

    private var focusItemForViewItem: FocusItem? {
        guard let host = viewRendererHost,
              let rootResponder = host.responderNode else {
            return nil
        }
        let targetID = properties.focusViewItemID
        var matchedItem: FocusItem?
        rootResponder.visitFocusResponders { responder in
            if responder.focusAccessibilityNode === self
                || (targetID != nil && responder.viewItem?.id == targetID),
               let item = responder.focusItem,
               item.isFocusable {
                matchedItem = item
                return .cancel
            }
            return .next
        }
        return matchedItem
    }

    @objc func isAccessibilityFocused() -> Bool {
        if let host = viewRendererHost?.as((any FocusHost).self),
           let focusedItem = host.focusedItem {
            if let responder = focusedItem.responder as? any FocusResponder,
               responder.focusAccessibilityNode === self {
                return true
            }
            if let item = focusItemForViewItem,
               item == focusedItem {
                return true
            }
        }
        if let element = platformElement,
           element.valueForAttribute(.focused, asType: Bool.self) == true {
            return true
        }
        return false
    }

    @objc func setAccessibilityFocused(_ focused: Bool) {
        guard focused, isAccessibilityEnabled() else {
            return
        }
        guard let host = viewRendererHost?.as((any FocusHost).self),
              let item = focusItemForViewItem,
              item.isFocusable else {
            return
        }
        host.focus(item: item)
    }
}
#endif
