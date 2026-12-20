//
//  AccessibilityNode.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 2F6327E72581B7F866C81F7546545BE8 (SwiftUI)

import Dispatch
import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUI_SPI
import struct OpenSwiftUICore.UniqueID
#if canImport(UIKit)
import UIKit
#endif

#if canImport(UIKit)
typealias AccessibilityNodeBase = UIResponder
#else
typealias AccessibilityNodeBase = NSObject
#endif

// MARK: - AccessibilityNode [TBA]

class AccessibilityNode: AccessibilityNodeBase {
    let id = UniqueID()

    var version = DisplayList.Version()

    var children: [AccessibilityNode] = []

    weak var bridgedChild: AccessibilityNode?

    var bridgedChildren: [AccessibilityNode] {
        bridgedChild?.children ?? []
    }

    weak var parent: AccessibilityNode?

    weak var viewRendererHost: (any ViewRendererHost)?

    var isFromDisplayList: Bool

    var environment: EnvironmentValues

    private var attachmentsStorage: [AccessibilityAttachmentStorage] = []

    private var cachedCombinedAttachment: AccessibilityAttachment?

    var platformElementPropertiesDirty = true

    #if canImport(UIKit)
    var platformRotorStorage: [String: UIAccessibilityCustomRotor] = [:]
    #elseif os(macOS)
    var platformRotorStorage: [String: CustomRotorStorage] = [:]
    #endif

    var cachedIsPlaceholderOrIgnored: Bool?

    var relationshipScope: AccessibilityRelationshipScope?

    override convenience init() {
        self.init(viewRendererHost: nil, isFromDisplayList: false)
    }

    init(viewRendererHost: (any ViewRendererHost)?, isFromDisplayList: Bool) {
        self.viewRendererHost = viewRendererHost
        self.isFromDisplayList = isFromDisplayList
        environment = EnvironmentValues()
        environment.configureForPlatform(traitCollection: nil)
        super.init()
    }

    var representedElement: PlatformAccessibilityElement {
        platformElement ?? self
    }

    var platformElement: PlatformAccessibilityElement? {
        for storage in attachmentsStorage.reversed() {
            if let element = storage.attachment.platformElement {
                return element
            }
        }
        return nil
    }

    var properties: AccessibilityProperties {
        attachment.properties
    }

    private var attachment: AccessibilityAttachment {
        if let cachedCombinedAttachment {
            return cachedCombinedAttachment
        }
        let attachment = AccessibilityAttachment.combine(attachmentsStorage.map(\.attachment))
        cachedCombinedAttachment = attachment
        platformElementPropertiesDirty = true
        return attachment
    }

    func updatePlatformProperties() {
        if platformElement != nil {
            // TODO: Apply platform properties and relationships to the element.
            _openSwiftUIUnimplementedWarning()
        }
        switch explicitVisibility ?? .container {
        case .container, .containerElement:
            for child in children {
                child.updatePlatformProperties()
            }
        case .element, .hidden:
            break
        }
    }

    func addAttachment(
        _ attachment: AccessibilityAttachment,
        isInPlatformItemList: Bool,
        token: AccessibilityAttachmentToken?
    ) {
        scheduleNotifyForAttachmentAddition(of: attachment)
        attachmentsStorage.append(.init(attachment: attachment, geometry: nil, token: token))
        cachedCombinedAttachment = nil
        platformElementPropertiesDirty = true
    }

    func removeAttachment(isInPlatformItemList: Bool, token: AccessibilityAttachmentToken?) {
        guard let storage = attachmentsStorage.first(where: { $0.token == token }) else {
            return
        }
        scheduleNotifyForAttachmentChange(from: storage.attachment, to: nil)
        attachmentsStorage.removeAll { $0.token == token }
        cachedCombinedAttachment = nil
        platformElementPropertiesDirty = true
    }

    func attachmentIndex(of token: AccessibilityAttachmentToken?) -> Int? {
        guard let token else {
            return attachmentsStorage.isEmpty ? nil : 0
        }
        return attachmentsStorage.firstIndex { $0.token == token }
    }

    func removeAttachments(after token: AccessibilityAttachmentToken) {
        guard let index = attachmentIndex(of: token) else {
            return
        }
        // The matching attachment is part of the suffix to remove.
        let removed = attachmentsStorage[index...]
        attachmentsStorage.removeSubrange(index...)
        scheduleNotifyForAttachmentChange(from: .combine(removed.map(\.attachment)), to: nil)
        cachedCombinedAttachment = nil
        platformElementPropertiesDirty = true
    }

    func hasAttachment(token: AccessibilityAttachmentToken?) -> Bool {
        attachmentsStorage.contains { $0.token == token }
    }

    func updateAttachment(
        _ attachment: AccessibilityAttachment,
        isInPlatformItemList: Bool,
        token: AccessibilityAttachmentToken?,
        merge: Bool
    ) -> Bool {
        guard let index = attachmentIndex(of: token) else {
            return false
        }
        let previous = attachmentsStorage[index].attachment
        guard previous != attachment else {
            return false
        }
        var previousProperties = previous.properties
        var newProperties = attachment.properties
        var needsNotification = true
        if !previousProperties.actions.isEmpty,
           previousProperties.actions.count == newProperties.actions.count {
            previousProperties.actions = []
            newProperties.actions = []
            needsNotification = previousProperties != newProperties
        }
        if needsNotification {
            scheduleNotifyForAttachmentChange(from: previous, to: attachment)
        }
        if merge {
            attachmentsStorage[index].attachment.merge(with: attachment)
        } else {
            attachmentsStorage[index].attachment = attachment
        }
        cachedCombinedAttachment = nil
        platformElementPropertiesDirty = true
        return needsNotification
    }

    func updateChildren(_ children: [AccessibilityNode]) {
        let changedIDs = Set(self.children.map(\.id)).symmetricDifference(children.map(\.id))
        let fullReplacement = !self.children.isEmpty
            && changedIDs.count == self.children.count + children.count
        for child in children {
            child.parent = self
        }
        for child in self.children where changedIDs.contains(child.id) {
            child.parent = nil
        }
        self.children = children
        switch impliedVisibility(consideringParent: true, with: nil) {
        case .container, .containerElement:
            if !changedIDs.isEmpty {
                scheduleNotifyForChildrenChange(fullReplacement: fullReplacement)
            }
        case .element, .hidden:
            break
        }
    }

    func updateSize(_ size: CGSize, token: AccessibilityAttachmentToken?) {
        guard let index = attachmentIndex(of: token) else { return }
        if attachmentsStorage[index].geometry == nil {
            attachmentsStorage[index].geometry = AccessibilityGeometryStorage(for: self)
        }
        attachmentsStorage[index].geometry?.updateSize(size)
    }

    func updateTransform(_ transform: ViewTransform, token: AccessibilityAttachmentToken?) {
        guard let index = attachmentIndex(of: token) else { return }
        if attachmentsStorage[index].geometry == nil {
            attachmentsStorage[index].geometry = AccessibilityGeometryStorage(for: self)
        }
        attachmentsStorage[index].geometry?.updateTransform(transform)
    }

    func updatePath(_ path: Path, token: AccessibilityAttachmentToken?) {
        guard let index = attachmentIndex(of: token) else { return }
        if attachmentsStorage[index].geometry == nil {
            attachmentsStorage[index].geometry = AccessibilityGeometryStorage(for: self)
        }
        attachmentsStorage[index].geometry?.updatePath(path)
    }

    func updateViewResponders(_ responders: [ViewResponder], token: AccessibilityAttachmentToken?) {
        guard let index = attachmentIndex(of: token) else { return }
        if attachmentsStorage[index].geometry == nil {
            attachmentsStorage[index].geometry = AccessibilityGeometryStorage(for: self)
        }
        attachmentsStorage[index].geometry?.updateViewResponders(responders)
    }

    func updateEnvironment(_ environment: EnvironmentValues) {
        var environment = environment
        environment.configureForPlatform(traitCollection: nil)
        self.environment = environment
        cachedIsPlaceholderOrIgnored = nil
    }

    func sendAction(_ action: AccessibilityActionKind) -> Bool {
        sendAction(AccessibilityVoidAction(kind: action))
    }

    func sendAction<A>(_ action: A) -> Bool where A: AccessibilityAction, A.Value == Void {
        sendAction(action, value: ())
    }

    func sendAction<A>(_ action: A, value: A.Value) -> Bool where A: AccessibilityAction {
        guard isEnabled else { return false }
        var actions = properties.actions
        if let action = action as? AccessibilityVoidAction, action.kind == .default {
            actions.reverse()
        }
        var performed = false
        for candidate in actions {
            switch candidate.perform(action: action, value: value) {
            case .success:
                viewRendererHost?.render(targetTimestamp: nil)
                return true
            case .passive:
                performed = true
            case .failure(true):
                continue
            case .failure(false):
                return false
            }
        }
        if performed {
            viewRendererHost?.render(targetTimestamp: nil)
        }
        return performed
    }

    func sendAction(named name: String) -> Bool {
        guard isEnabled else { return false }
        var performed = false
        for action in properties.actions {
            guard let text = action.name,
                  AccessibilityCore.textResolvedToPlainText(text, in: environment) == name else {
                continue
            }
            switch action.perform(value: ()) {
            case .success:
                viewRendererHost?.render(targetTimestamp: nil)
                return true
            case .passive:
                performed = true
            case .failure(true):
                continue
            case .failure(false):
                return false
            }
        }
        if performed {
            viewRendererHost?.render(targetTimestamp: nil)
        }
        return performed
    }

    var hasAnyAction: Bool {
        !properties.actions.isEmpty
    }

    func hasAction(_ action: AccessibilityActionKind) -> Bool {
        hasAction(AccessibilityVoidAction(kind: action))
    }

    func hasAction<A>(_ action: A) -> Bool where A: AccessibilityAction {
        properties.actions.contains { $0.matches(action) }
    }

    var namedActions: [AnyAccessibilityAction.Resolved] {
        var resolved: [AnyAccessibilityAction.Resolved] = []
        var seenHashes: Set<Int> = []
        for action in properties.actions {
            guard let nameText = action.name,
                  let attributedName = AccessibilityCore.textResolvedToAttributedText(
                      nameText,
                      in: environment
                  ),
                  attributedName.length > 0 else {
                continue
            }
            let hash = attributedName.hashValue
            guard !seenHashes.contains(hash) else {
                continue
            }
            seenHashes.insert(hash)
            let category: String?
            switch action.category?.category {
            case let .named(name):
                category = AccessibilityCore.textResolvedToPlainText(name, in: environment)
            case .edit:
                #if canImport(UIKit)
                category = UIAccessibilityCustomAction.editCategory
                #else
                category = nil
                #endif
            case .default, nil:
                category = nil
            }
            resolved.append(.init(name: attributedName, category: category, image: nil))
        }
        return resolved
    }

    var traits: AccessibilityNullableOptionSet<AccessibilityTraitSet> {
        if let cachedCombinedAttachment {
            return cachedCombinedAttachment.properties.traits
        }
        var traits = AccessibilityNullableOptionSet<AccessibilityTraitSet>()
        for storage in attachmentsStorage.reversed() {
            traits.merge(with: storage.attachment.properties.traits)
        }
        return traits
    }

    var impliedTraits: AXOpenSwiftUITraits {
        let traits = properties.traits
        var result: AXOpenSwiftUITraits = .none
        for action in properties.actions {
            if let role = action.impliedRole(for: traits) {
                #if os(macOS)
                if let roleTraits = role.resolved.traits {
                    result = AXOpenSwiftUITraits(rawValue: result.rawValue | roleTraits.rawValue)
                }
                #else
                result = AXOpenSwiftUITraits(rawValue: result.rawValue | role.resolved.traits.rawValue)
                #endif
            }
        }
        if let value = properties.value,
           let role = value.impliedRole(for: traits) {
            #if os(macOS)
            if let roleTraits = role.resolved.traits {
                result = AXOpenSwiftUITraits(rawValue: result.rawValue | roleTraits.rawValue)
            }
            #else
            result = AXOpenSwiftUITraits(rawValue: result.rawValue | role.resolved.traits.rawValue)
            #endif
        }
        return result
    }

    var resolvedTraits: AXOpenSwiftUITraits {
        let traits = properties.traits
        var result: AXOpenSwiftUITraits
        switch impliedVisibility(consideringParent: false, with: nil) {
        case .element:
            result = impliedTraits
            for trait in AccessibilityTrait.allCases where trait.isElementUITrait || trait.isContainerUITrait {
                if traits[trait, default: false], let uiTrait = trait.uiTrait {
                    result = AXOpenSwiftUITraits(rawValue: result.rawValue | uiTrait.rawValue)
                }
            }
        case .container, .containerElement:
            result = .none
            for trait in AccessibilityTrait.allCases where trait.isContainerUITrait {
                if traits[trait, default: false], let uiTrait = trait.uiTrait {
                    result = AXOpenSwiftUITraits(rawValue: result.rawValue | uiTrait.rawValue)
                }
            }
        case .hidden:
            result = .none
        }
        if !isEnabled {
            result = AXOpenSwiftUITraits(rawValue: result.rawValue | AXOpenSwiftUITraits.notEnabled.rawValue)
        }
        if let touchInfo = properties.touchInfo {
            touchInfo.resolve(into: &result, for: traits)
        }
        #if canImport(UIKit)
        if let explicit = properties.uiKitTraits {
            result = AXOpenSwiftUITraits(rawValue: (result.rawValue & ~explicit.removed.rawValue) | explicit.added.rawValue)
        }
        #endif
        return result
    }

    #if os(iOS) || os(visionOS)
    var resolvedContainerType: UIAccessibilityContainerType? {
        if properties.dataSeriesConfiguration != nil {
            return .dataTable
        }
        if let tableContext = properties.tableContext {
            switch tableContext {
            case .table:
                return .dataTable
            default:
                break
            }
        }
        if impliedVisibility(consideringParent: true, with: nil) == .container,
           properties.traits[.isTabBar, default: false] {
            return .landmark
        }
        return nil
    }
    #endif

    var contentPath: Path? {
        for storage in attachmentsStorage.reversed() {
            if let path = storage.geometry?.path {
                return path
            }
        }
        return nil
    }

    var globalFrame: CGRect? {
        for storage in attachmentsStorage.reversed() {
            if let frame = storage.geometry?.frame {
                return frame
            }
        }
        return nil
    }

    private func contentFrameFromChildren(
        with visibility: AccessibilityVisibility.Resolved
    ) -> CGRect? {
        var path = Path()
        for child in children {
            guard let frame = child.contentFrame(with: visibility) else {
                continue
            }
            path.accessibilityUnion(Path(frame))
        }
        guard !path.isEmpty else {
            return nil
        }
        return path.boundingRect.standardized
    }

    func contentFrame(
        with parentVisibility: AccessibilityVisibility.Resolved? = nil
    ) -> CGRect? {
        let visibility = impliedVisibility(consideringParent: true, with: parentVisibility)
        switch visibility {
        case .container, .containerElement:
            return globalFrame ?? contentFrameFromChildren(with: visibility)
        case .element, .hidden:
            if let contentPath {
                return contentPath.boundingRect.standardized
            }
            return globalFrame ?? contentFrameFromChildren(with: visibility)
        }
    }

    var visibility: AccessibilityVisibilityStorage {
        if let cachedCombinedAttachment {
            return cachedCombinedAttachment.properties.visibility
        }
        var visibility = AccessibilityVisibilityStorage()
        for storage in attachmentsStorage.reversed() {
            visibility.merge(with: storage.attachment.properties.visibility)
        }
        return visibility
    }

    func visibilityIgnoringAttachment(with token: AccessibilityAttachmentToken) -> AccessibilityVisibilityStorage {
        var visibility = AccessibilityVisibilityStorage()
        for storage in attachmentsStorage.reversed() where storage.token != token {
            visibility.merge(with: storage.attachment.properties.visibility)
        }
        return visibility
    }

    var automationVisibility: AccessibilityVisibilityStorage {
        if let cachedCombinedAttachment {
            return cachedCombinedAttachment.properties.automationVisibility ?? .init()
        }
        var visibility = AccessibilityVisibilityStorage()
        for storage in attachmentsStorage.reversed() {
            if let value = storage.attachment.properties.automationVisibility {
                visibility.merge(with: value)
            }
        }
        return visibility
    }

    var explicitVisibility: AccessibilityVisibility.Resolved? {
        visibility.resolved
    }

    func impliedVisibility(
        consideringParent: Bool,
        with parentVisibility: AccessibilityVisibility.Resolved?
    ) -> AccessibilityVisibility.Resolved {
        let explicit = explicitVisibility
        if explicit == .hidden { return .hidden }
        if let parent {
            let inherited = parentVisibility
                ?? parent.impliedVisibility(consideringParent: consideringParent, with: nil)
            if inherited == .hidden { return .hidden }
            if consideringParent, inherited == .element, parent.platformElement == nil {
                return .hidden
            }
        }
        if isPlaceholderOrIgnored { return .hidden }
        if let explicit { return explicit }
        return children.isEmpty && bridgedChildren.isEmpty ? .element : .container
    }

    var isEnabled: Bool {
        environment.isEnabled
    }

    var isPlaceholderOrIgnored: Bool {
        if let cachedIsPlaceholderOrIgnored {
            return cachedIsPlaceholderOrIgnored
        }
        let result = (traits[.isStaticText, default: false] || traits[.isImage, default: false])
            && environment.redactionReasons.contains(.placeholder)
        cachedIsPlaceholderOrIgnored = result
        return result
    }

    var locale: Locale {
        properties.locale ?? environment.locale
    }

    var isLabel: Bool {
        if traits[.isLabel, default: false] { return true }
        guard let relationshipScope else { return false }
        return !relationshipScope.nodes(
            for: .labeledPair(.label),
            of: self,
            returning: .labeledPair(.content)
        ).isEmpty
    }

    var sortPriority: Double? {
        if let cachedCombinedAttachment {
            return cachedCombinedAttachment.properties.sortPriority
        }
        for storage in attachmentsStorage.reversed() {
            if let priority = storage.attachment.properties.sortPriority {
                return priority
            }
        }
        return nil
    }

    var resolvedAttributedValue: NSAttributedString? {
        let type = properties.value?.value?.type
        if let value = resolvedAttributedTexts(
            properties.value?.valueDescription,
            includeDefaultAttributes: type != .disclosure && type != .toggle
        ) {
            return value
        }
        return resolvedAttributedTexts(
            resolvedToggleValue?.valueDescription,
            includeDefaultAttributes: false
        )
    }

    var resolvedPlainTextValue: String? {
        resolvedPlainTexts(properties.value?.valueDescription)
            ?? resolvedPlainTexts(resolvedToggleValue?.valueDescription)
    }

    var resolvedAttributedHint: NSAttributedString? {
        resolvedAttributedTexts(properties.hints.isEmpty ? nil : properties.hints)
    }

    var resolvedPlainTextHint: String? {
        resolvedPlainTexts(properties.hints)
    }

    var resolvedAttributedLabel: NSAttributedString? {
        resolvedAttributedTexts(properties.labelStorage?.texts)
    }

    var resolvedPlainTextLabel: String? {
        resolvedPlainTexts(properties.labelStorage?.texts)
    }

    #if os(iOS) || os(visionOS)
    var currentLinkRotor: UIKitAccessibilityLinkRotorBridge? {
        get {
            // TODO: Read the stored link rotor.
            _openSwiftUIUnimplementedFailure()
        }
        set {
            // TODO: Store the link rotor.
            _openSwiftUIUnimplementedFailure()
        }
    }

    @objc(_accessibilityBoundsForRange:)
    func _accessibilityBounds(for range: NSRange) -> CGRect {
        // TODO: Resolve text bounds and convert them to screen coordinates.
        _openSwiftUIUnimplementedFailure()
    }
    #endif

    var resolvedToggleValue: AccessibilityValueStorage? {
        guard properties.traits[.isToggle, default: false] else { return nil }
        return AccessibilityValueStorage(AccessibilityToggleValue(
            properties.traits[.isSelected, default: false] ? .on : .off
        ))
    }

    #if os(macOS)
    enum ResolvedActivationPoint {
        case global(CGPoint)
        case screen(CGPoint)
    }

    func resolvedDragDropPoint(for location: AccessibilityActivationPoint.Location) -> ResolvedActivationPoint? {
        // TODO: Resolve explicit, child, and implicit activation points.
        _openSwiftUIUnimplementedFailure()
    }

    @objc dynamic func accessibilityFrame() -> CGRect {
        // TODO: Convert the node's content frame to screen coordinates.
        _openSwiftUIUnimplementedWarning()
        return .zero
    }

    @objc dynamic func accessibilityActivationPoint() -> CGPoint {
        // TODO: Resolve the node's activation point in screen coordinates.
        _openSwiftUIUnimplementedWarning()
        return .zero
    }

    @objc func accessibilityFrameForRange(_ range: NSRange) -> CGRect {
        // TODO: Resolve text bounds and convert them to screen coordinates.
        _openSwiftUIUnimplementedFailure()
    }

    @objc func accessibilityStringForRange(_ range: NSRange) -> String? {
        // TODO: Resolve the exposed text and extract the requested range.
        _openSwiftUIUnimplementedFailure()
    }
    #endif

    var isFromArchive: Bool {
        attachmentsStorage.contains {
            if case .identifier = $0.token { return true }
            return false
        }
    }

    func resolvedAttributedTexts(
        _ texts: [Text]?,
        includeDefaultAttributes: Bool = true,
        separator: Text = Text.Accessibility.comma
    ) -> NSAttributedString? {
        guard let texts else { return nil }
        return AccessibilityCore.textsResolvedToAttributedText(
            texts,
            in: environment,
            includeDefaultAttributes: includeDefaultAttributes,
            updateResolvableAttributes: isFromArchive,
            resolveSuffix: properties.textLayoutProperties != nil,
            idiom: _GraphInputs.defaultInterfaceIdiom,
            separator: resolvedPlainText(separator) ?? ", "
        )
    }

    func resolvedPlainText(_ text: Text?) -> String? {
        guard let text else { return nil }
        return AccessibilityCore.textResolvedToPlainText(
            text,
            in: environment,
            updateResolvableAttributes: true,
            resolveSuffix: properties.textLayoutProperties != nil
        )
    }

    func resolvedPlainTexts(_ texts: [Text]?, separator: Text = Text.Accessibility.comma) -> String? {
        guard let texts, !texts.isEmpty else { return nil }
        return AccessibilityCore.textsResolvedToPlainText(
            texts,
            in: environment,
            updateResolvableAttributes: true,
            idiom: _GraphInputs.defaultInterfaceIdiom,
            separator: resolvedPlainText(separator) ?? ", "
        )
    }

    var resolvedIsInteractive: Bool? {
        if let interactive = properties[trait: .isInteractive] { return interactive }
        guard isEnabled else { return false }
        if hasAnyAction { return true }
        return properties[trait: .isSingleSiblingWithGesture, default: false] ? true : nil
    }

    var subgraph: Subgraph? {
        // TODO: Resolve the subgraph from attachment tokens.
        _openSwiftUIUnimplementedFailure()
    }

    #if canImport(UIKit)
    override var next: UIResponder? {
        parent ?? viewRendererHost as? UIView
    }
    #endif

    private func scheduleNotifyForAttachmentAddition(of attachment: AccessibilityAttachment) {
        guard attachment.properties.traits[.isModal, default: false],
              impliedVisibility(consideringParent: true, with: nil) != .hidden else {
            return
        }
        #if os(iOS) || os(visionOS)
        guard viewRendererHost is UIView else { return }
        let notification = AccessibilityCore.Notification.ScreenChanged(
            nextElement: nil,
            updateImmediately: false
        )
        DispatchQueue.main.async {
            notification.post()
        }
        #elseif os(macOS)
        guard let host = viewRendererHost as? NSView else { return }
        let notification = AccessibilityCore.Notification.ScreenChanged(
            sourceElement: host,
            nextElement: nil,
            updateImmediately: false
        )
        DispatchQueue.main.async {
            notification.post()
        }
        #else
        _openSwiftUIPlatformUnimplementedWarning()
        #endif
    }

    private func scheduleNotifyForAttachmentChange(
        from previous: AccessibilityAttachment,
        to attachment: AccessibilityAttachment?
    ) {
        // TODO: Compute attachment notifications and post them on the main queue.
        _openSwiftUIUnimplementedWarning()
    }

    private func scheduleNotifyForChildrenChange(fullReplacement: Bool) {
        // TODO: Schedule AccessibilityCore.ScreenChanged or LayoutChanged.
        _openSwiftUIUnimplementedWarning()
    }

    func accessibilityCustomAttribute(_ name: String) -> Any? {
        properties.customAttributes?[name]?.axRepresentation()
    }
}

private struct AccessibilityAttachmentStorage {
    var attachment: AccessibilityAttachment
    var geometry: AccessibilityGeometryStorage?
    let token: AccessibilityAttachmentToken?
}

// MARK: - AccessibilityActivationPoint + Resolved Description

extension AccessibilityActivationPoint {
    enum InteractionKind {
        case drag
        case drop
    }

    func resolvedDescription(
        for node: AccessibilityNode,
        in environment: EnvironmentValues,
        kind: InteractionKind,
        resolveLabel: Bool
    ) -> Text {
        guard resolveLabel,
              case let .verbatim(value) = description.storage,
              value == AccessibilityActivationKind.defaultDescriptor,
              let label = node.properties.labelStorage,
              let text = AccessibilityCore.textsResolvedToPlainText(
                label.texts,
                in: environment,
                updateResolvableAttributes: false,
                idiom: _GraphInputs.defaultInterfaceIdiom,
                separator: ", "
              ),
              !text.isEmpty else {
            return description
        }
        switch kind {
        case .drag: return Text.Accessibility.drag(text)
        case .drop: return Text.Accessibility.drop(text)
        }
    }
}
