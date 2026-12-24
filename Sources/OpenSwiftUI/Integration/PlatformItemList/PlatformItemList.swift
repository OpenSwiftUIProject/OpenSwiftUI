//
//  PlatformItemList.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: CE84B1BFBEAEAB6361605407E54625A3 (SwiftUI)

import Foundation
#if os(macOS)
import AppKit
import COpenSwiftUI
import OpenSwiftUI_SPI
#elseif os(iOS) || os(visionOS)
import COpenSwiftUI
import OpenSwiftUI_SPI
import UIKit
#endif
#if OPENSWIFTUI_LINK_COREUI
import CoreUI
#endif
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

extension View {
    func mergePlatformItems() -> MergePlatformItemsView<Self> {
        MergePlatformItemsView(content: self)
    }

    func forcePlatformItem() -> some View {
        transformPreference(PlatformItemList.Key.self) { list in
            if list.items.isEmpty {
                list.items.append(.init())
            }
        }
    }

    func platformItemSystemType(_ type: PlatformItemList.Item.SystemItem?) -> some View {
        transformPlatformItemList(LayoutPlatformItemListFlags.self) { list in
            guard let type else { return }
            for index in list.items.indices {
                list.items[index].systemItem = type
            }
        }
    }

    func platformItemToggleState(_ state: ToggleState) -> some View {
        transformPlatformItemList(LayoutPlatformItemListFlags.self) { list in
            for index in list.items.indices {
                list.items[index].toggleState = state
            }
        }
    }

    func platformItemButtonRole(_ role: ButtonRole?) -> some View {
        transformPlatformItemList(LayoutPlatformItemListFlags.self) { list in
            for index in list.items.indices {
                list.items[index].buttonRole = role
            }
        }
    }

    func platformItemIdentifier(_ identifier: String) -> some View {
        transformPreference(PlatformItemList.Key.self) { list in
            list.modify { item in
                item.platformIdentifier = identifier
            }
        }
    }

    func platformItemTint(_ tint: Color?) -> some View {
        transformPlatformItemList(LayoutPlatformItemListFlags.self) { list in
            list.modify { item in
                if item.tint == nil {
                    item.tint = tint
                }
            }
        }
    }

    func onPlatformContainerSelection(_ action: (() -> Void)?, isMomentary: Bool) -> some View {
        modifier(OnPlatformContainerSelectionModifier(action: action, isMomentary: isMomentary))
    }

    #if os(iOS) || os(visionOS)
    func platformItemKeepsMenuPresented(_ keepsMenuPresented: Bool) -> some View {
        transformPlatformItemList(SelectionPlatformItemListFlags.self) { list in
            list.modify { $0.keepsMenuPresented = keepsMenuPresented }
        }
    }
    #endif

    func platformItemLabel<Label, Flags>(_ label: Label, flags: Flags) -> some View where Label: View, Flags: PlatformItemListFlags {
        PlatformItemLabelView(flags: flags, label: label, content: self)
    }

    func platformItemHierarchicalLevel(_ level: Int) -> some View {
        transformPlatformItemList(LabelPlatformItemListFlags.self) { list in
            for index in list.items.indices {
                list.items[index].hierarchicalLevel = level
            }
        }
    }

    func transformPlatformItemList<Flags>(
        _ flags: Flags.Type,
        _ transform: @escaping (inout PlatformItemList) -> Void
    ) -> some View where Flags: PlatformItemListFlags {
        modifier(PlatformItemListTransformModifier<Flags>(transform: transform))
    }

    func platformItemChildren<Children>(
        systemItem: PlatformItemList.Item.SystemItem? = nil,
        primaryAction: (() -> Void)? = nil,
        menuIndicatorVisibility: Visibility = .automatic,
        controlSize: ControlSize = .regular,
        @ViewBuilder children: () -> Children
    ) -> some View where Children: View {
        modifier(
            PlatformItemListGeneratingViewModifier<SelectionPlatformItemListFlags, _>(
                secondaryView: children()
                    .modifier(PlatformItemListContentModifier())
                    .transformPreference(PlatformItemList.Key.self) { list in
                        var item = PlatformItemList.Item()
                        item.children = list
                        item.menuIndicatorVisibility = menuIndicatorVisibility
                        item.systemItem = systemItem
                        item.controlSize = controlSize
                        list = PlatformItemList(items: [item])
                    }
            )
        )
        .onPlatformContainerSelection(primaryAction, isMomentary: true)
    }
}

// MARK: - PlatformItemListContentModifier

struct PlatformItemListContentModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(width: 0, height: 0)
            .modifier(HiddenModifierAllowingPlatformItemList())
    }
}

// MARK: - PlatformItemListGeneratingViewModifier

private struct PlatformItemListGeneratingViewModifier<Flags, Content>: PrimitiveViewModifier, MultiViewModifier
    where Flags: PlatformItemListFlags, Content: View {
    var secondaryView: Content

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var primaryInputs = inputs
        primaryInputs.base.pushStableIndex(0)
        var outputs = body(_Graph(), primaryInputs)
        guard inputs.preferences.requiresPlatformItemList,
              inputs.platformItemListFlags.contains(Flags.flags) else {
            return outputs
        }
        let secondaryView = modifier[offset: { .of(&$0.secondaryView) }]
        var secondaryInputs = inputs.withoutGeometryDependencies
        secondaryInputs.base.pushStableIndex(1)
        secondaryInputs.preferences.remove(AccessibilityNodesKey.self)
        let secondaryOutputs = Content.makeDebuggableView(view: secondaryView, inputs: secondaryInputs)
        var visitor = PairwisePreferenceCombinerVisitor(outputs: (outputs, secondaryOutputs))
        for key in inputs.preferences.keys {
            key.visitKey(&visitor)
        }
        outputs.preferences = visitor.result.preferences
        return outputs
    }
}

// MARK: - PlatformItemLabelView

private struct PlatformItemLabelView<Flags, Label, Content>: View
    where Flags: PlatformItemListFlags, Label: View, Content: View {
    var flags: Flags

    var label: Label

    var content: Content

    var body: some View {
        content
            .mergePlatformItems()
            .modifier(
                PlatformItemListGeneratingViewModifier<Flags, _>(
                    secondaryView: label
                        .modifier(PlatformItemListContentModifier())
                        .mergePlatformItems()
                )
            )
            .transformPlatformItemList(Flags.self, applyLabel)
    }

    nonisolated private func applyLabel(_ list: inout PlatformItemList) {
        guard var item = list.items.first else {
            return
        }
        if list.items.count > 1 {
            let labelItem = list.items[1]
            item.label = labelItem.label ?? labelItem.text
        }
        list.items = [item]
    }
}

// MARK: - PlatformItemListReader

struct PlatformItemListReader<Flags, Content, Source>: PrimitiveView, UnaryView
    where Flags: PlatformItemListFlags, Content: View, Source: View {
    var content: (PlatformItemList) -> Content
    var source: ZStack<Source>

    init(
        flags: Flags.Type,
        @ViewBuilder content: @escaping (PlatformItemList) -> Content,
        @ViewBuilder source: () -> Source
    ) {
        self.content = content
        self.source = ZStack(content: source)
    }

    static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        let source = view[offset: { .of(&$0.source) }]
        var sourceInputs = inputs.withoutGeometryDependencies
        sourceInputs.preferences = PreferencesInputs(hostKeys: inputs.intern(PreferenceKeys(), id: .defaultValue))
        if Flags.flags.contains(.accessibility), inputs.preferences.contains(AccessibilityNodesKey.self) {
            sourceInputs.preferences.add(AccessibilityAttachment.Key.self)
        }
        sourceInputs.addPlatformItemListKey(flags: Flags.self, editOperation: .replace)
        sourceInputs[IsPlatformItemListSourceInput.self] = true
        let outputs = ZStack<Source>.makeDebuggableView(view: source, inputs: sourceInputs)
        let list = outputs.preferences.platformItemList
            ?? sourceInputs.intern(PlatformItemList(items: []), id: .defaultValue)
        let child = Child(platformItemList: list, makeContent: view.value[keyPath: \.content])
        return Content.makeDebuggableView(view: _GraphValue(child), inputs: inputs)
    }

    private struct Child: Rule {
        @Attribute var platformItemList: PlatformItemList
        @Attribute var makeContent: (PlatformItemList) -> Content

        var value: Content {
            withObservation { makeContent(platformItemList) }
        }
    }
}

// MARK: - OnPlatformContainerSelectionModifier

struct OnPlatformContainerSelectionModifier: ViewModifier {
    var action: (() -> Void)?
    var isMomentary: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.keyboardShortcut) private var shortcut
    @Environment(\.springLoadingBehavior) private var springLoadingBehavior

    init(action: (() -> Void)?, isMomentary: Bool) {
        self.action = action
        self.isMomentary = isMomentary
    }

    func body(content: Content) -> some View {
        content.mergePlatformItems()
            .transformPlatformItemList(SelectionPlatformItemListFlags.self) { list in
                precondition(list.items.count == 1, "A single item is expected after mergePlatformItems")
                var item = list.items[0]
                if let action {
                    item.selectionBehavior = .init(
                        isMomentary: isMomentary,
                        isContainerSelection: true,
                        onSelect: isEnabled ? action : nil,
                        springLoadingBehavior: springLoadingBehavior
                    )
                    item.isEnabled = isEnabled
                    item.keyboardShortcut = shortcut
                }
                list = PlatformItemList(items: [item])
            }
    }
}

// MARK: - MergePlatformItemsView

struct MergePlatformItemsView<Content>: PrimitiveView, UnaryView where Content: View {
    var content: Content

    static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        var outputs = Content.makeDebuggableView(view: view[offset: { .of(&$0.content) }], inputs: inputs)
        if inputs.preferences.requiresPlatformItemList {
            outputs.preferences.platformItemList = Attribute(Transform(
                view: view.value,
                list: .init(outputs.preferences.platformItemList)
            ))
        }
        return outputs
    }

    struct Transform: Rule {
        @Attribute var view: MergePlatformItemsView
        @OptionalAttribute var list: PlatformItemList?

        var value: PlatformItemList {
            let list = list ?? PlatformItemList(items: [])
            return PlatformItemList(items: [list.mergedContentItem])
        }
    }
}

// MARK: - PlatformItemListTransformModifier

struct PlatformItemListTransformModifier<Flags>: PrimitiveViewModifier, MultiViewModifier where Flags: PlatformItemListFlags {
    var transform: (inout PlatformItemList) -> Void

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var outputs = body(_Graph(), inputs)
        if inputs.platformItemListFlags.contains(Flags.flags),
           inputs.preferences.requiresPlatformItemList {
            outputs.preferences.platformItemList = Attribute(
                Transform(
                    modifier: modifier.value,
                    list: .init(outputs.preferences.platformItemList)
                )
            )
        }
        return outputs
    }

    private struct Transform: Rule {
        @Attribute var modifier: PlatformItemListTransformModifier
        @OptionalAttribute var list: PlatformItemList?

        var value: PlatformItemList {
            var list = list ?? .init(items: [])
            modifier.transform(&list)
            return list
        }
    }
}

// FIXME
package struct PlatformItemList {
    var items: [Item]

    // FIXME
    struct Item {
        var text: NSAttributedString?
        var secondaryText: NSAttributedString?
        var platformIdentifier: String?
        var isExternal: Bool = false
        var hierarchicalLevel: Int = -1
        #if os(macOS)
        var platformTag: Int?
        var allowsKeyEquivalentWhenHidden: Bool = false
        var isHidden: Bool = false
        var isAlternate: Bool = false
        var isAlternateDespiteNonMatchingKeyEquivalent: Bool = false
        var indentationLevel: Int = 0
        #endif
        var imageColorResolver: ImageColorResolver?
        var isEnabled: Bool = true
        var resolvedImage: Image.Resolved?
        var namedResolvedImage: Image.NamedResolved?
        var systemItem: SystemItem?
        var selectionBehavior: SelectionBehavior?
        var keyboardShortcut: KeyboardShortcut?
        var onHover: ((Bool) -> ())?
        var buttonRole: ButtonRole?
        var accessibility: Accessibility?
        var secondaryNavigationBehavior: SecondaryNavigationBehavior?
        var label: NSAttributedString?
        var tooltip: String?
        var badge: String?
        var children: PlatformItemList?
        var labelGroupChildren: PlatformItemList?
        var menuIndicatorVisibility: Visibility?
        var controlSize: ControlSize?
        var toggleState: ToggleState?
        var commandOperation: CommandOperation?
        var scaleDownMenuImage: Bool = false
        #if os(iOS) || os(visionOS)
        var keepsMenuPresented: Bool = false
        #endif
        var isPopUpButton: Bool?
        var menuOrder: MenuOrder = .automatic
        var tint: Color?

        init(
            text: NSAttributedString? = nil,
            image: Image.Resolved? = nil,
            selectionBehavior: SelectionBehavior? = nil,
            accessibility: Accessibility? = nil,
            tint: Color? = nil,
            imageColorResolver: ImageColorResolver? = nil
        ) {
            self.text = text
            self.imageColorResolver = imageColorResolver
            self.resolvedImage = image
            self.selectionBehavior = selectionBehavior
            self.accessibility = accessibility
            self.tint = tint
        }

        init(systemItem: SystemItem) {
            self.systemItem = systemItem
        }

        struct SelectionBehavior {
            var isMomentary: Bool = true
            var isContainerSelection: Bool = false
            var yieldsToContainerSelection: Bool = false
            var isPickerOption: Bool = false
            var visualStyle: VisualStyle = .plain
            var onSelect: (() -> Void)?
            var onDeselect: (() -> Void)?
            #if os(macOS)
            var onActivate: ((NSEvent?) -> Bool)?
            #else
            var onActivate: ((Void?) -> Bool)?
            #endif
            #if canImport(ObjectiveC)
            var platformSelector: Selector?
            #endif
            var springLoadingBehavior: SpringLoadingBehavior = .automatic

            enum VisualStyle: Hashable {
                case plain
                case checkmark
                case selected
            }
        }

        struct SecondaryNavigationBehavior {}

        struct Accessibility {
            var properties: AccessibilityProperties
            var environment: EnvironmentValues
        }

        struct ImageColorResolver {
            var shapeStyle: AnyShapeStyle
        }

        enum SystemItem {
            // TODO
            case palette(PaletteSelectionEffect)
            case textField(PlatformTextFieldCoordinator)
            case divider
            case spacer
            case section
            case labelGroup
            case controlGroup
            case helpLink
            case button
            case menu
        }
    }

    var mergedContentItem: Item {
        if items.count == 1 { return items[0] }

        var result = Item()
        var labelGroupChildren: [Item] = []
        var previousLevel = -1
        var promotedPreviousItem = false
        for var item in items {
            let level = item.hierarchicalLevel
            if promotedPreviousItem {
                previousLevel -= 1
                item.hierarchicalLevel -= 1
            }
            let isChild = previousLevel >= 0 && item.hierarchicalLevel == previousLevel + 1
            previousLevel = level
            promotedPreviousItem = false
            if isChild {
                if result.text == nil, item.text != nil {
                    promotedPreviousItem = true
                } else if result.resolvedImage == nil, item.hasPlatformImage {
                    promotedPreviousItem = true
                } else {
                    labelGroupChildren.append(item)
                    continue
                }
            }
            result.mergeContent(from: item)
        }
        if !labelGroupChildren.isEmpty {
            result.labelGroupChildren = .init(items: labelGroupChildren)
            result.systemItem = .labelGroup
        }
        return result
    }

    mutating func modify(_ body: (inout Item) -> Void) {
        for index in items.indices {
            body(&items[index])
        }
    }

    fileprivate struct Key: PreferenceKey {
        static let defaultValue: PlatformItemList = .init(items: [])

        static func reduce(value: inout PlatformItemList, nextValue: () -> PlatformItemList) {
            value.items.append(contentsOf: nextValue().items)
        }
    }
}

extension PlatformItemList.Item {
    fileprivate var hasPlatformImage: Bool {
        guard let resolvedImage else { return false }
        if resolvedImage.basePlatformItemImage != nil { return true }
        #if os(macOS) || os(iOS) || os(visionOS)
        if image != nil { return true }
        #endif
        let graphicsImage = resolvedImage.image
        return graphicsImage.render(at: graphicsImage.size) != nil
    }

    fileprivate mutating func mergeContent(from item: Self) {
        if text == nil {
            text = item.text
        } else if secondaryText == nil {
            secondaryText = item.text
        }
        buttonRole = buttonRole ?? item.buttonRole
        resolvedImage = resolvedImage ?? item.resolvedImage
        imageColorResolver = imageColorResolver ?? item.imageColorResolver
        namedResolvedImage = namedResolvedImage ?? item.namedResolvedImage
        children = children ?? item.children
        labelGroupChildren = labelGroupChildren ?? item.labelGroupChildren
        systemItem = systemItem ?? item.systemItem
        tint = tint ?? item.tint
        label = label ?? item.label
        platformIdentifier = platformIdentifier ?? item.platformIdentifier
        tooltip = tooltip ?? item.tooltip
        badge = badge ?? item.badge
        controlSize = controlSize ?? item.controlSize
        if let next = item.accessibility {
            if accessibility == nil {
                accessibility = next
            } else {
                accessibility?.properties.merge(with: next.properties)
            }
        }
        if menuOrder == .automatic {
            menuOrder = item.menuOrder
        }
        #if os(macOS)
        menuIndicatorVisibility = menuIndicatorVisibility ?? item.menuIndicatorVisibility
        if indentationLevel == 0 {
            indentationLevel = item.indentationLevel
        }
        #else
        isPopUpButton = isPopUpButton ?? item.isPopUpButton
        #endif
    }

    #if os(macOS)
    var image: NSImage? {
        if let image = resolvedImage?.basePlatformItemImage as? NSImage { return image }
        if let named = namedResolvedImage {
            switch named.location {
            case let .bundle(bundle):
                return bundle.image(forResource: named.name)
            case .system, .privateSystem:
                return named.location.findName(named.environment.symbolVariants, base: named.name) {
                    NSImage(systemSymbolName: $0, accessibilityDescription: nil)
                }
            }
        }
        guard let resolvedImage else { return nil }
        switch resolvedImage.image.contents {
        case let .cgImage(image):
            return NSImage(cgImage: image, size: resolvedImage.size)
        #if OPENSWIFTUI_LINK_COREUI
        case let .vectorGlyph(vectorGlyph):
            guard let glyph = vectorGlyph.glyph else { return nil }
            switch vectorGlyph.location {
            case .system, .privateSystem:
                if let symbol = NSImage(systemSymbolName: glyph.name, accessibilityDescription: nil) {
                    return symbol
                }
            case .bundle:
                break
            }
            return glyph.image.map { NSImage(cgImage: $0, size: resolvedImage.size) }
        #endif
        default:
            return nil
        }
    }

    var resolvedMenuItemImage: NSImage? {
        let shouldTint: Bool
        if tint != nil {
            if isLinkedOnOrAfter(.v6_4) {
                shouldTint = true
            } else if case .palette = systemItem {
                shouldTint = true
            } else {
                shouldTint = false
            }
        } else {
            shouldTint = false
        }
        guard shouldTint, let tint else {
            return image
        }
        return image?._image(byApplyingTintColor: NSColor(tint))
    }

    func applyAccessibilityProperties(
        to element: PlatformAccessibilityElement,
        textAttribute: NSAccessibility.Attribute
    ) {
        NSAccessibilitySetOverridesAlwaysTakePrecedence(element, true)
        if let effectiveText = accessibilityEffectiveText {
            if textAttribute == .description {
                _ = element.setAccessibilityLockedOverride(for: .description, source: .openSwiftUI, effectiveText.string)
                _ = element.setAccessibilityLockedOverride(for: .attributedDescription, source: .openSwiftUI, effectiveText)
            } else {
                _ = element.setAccessibilityLockedOverride(for: textAttribute, source: .openSwiftUI, effectiveText.string)
            }
        } else {
            if textAttribute == .description {
                _ = element.releaseAccessibilityLock(for: .description, source: .openSwiftUI)
                _ = element.releaseAccessibilityLock(for: .attributedDescription, source: .openSwiftUI)
            } else {
                _ = element.releaseAccessibilityLock(for: textAttribute, source: .openSwiftUI)
            }
        }
        guard let accessibility, accessibility.environment.accessibilityEnabled else {
            return
        }
        let traits = accessibility.properties.traits
        var resolvedTraits: AXOpenSwiftUITraits = .none
        for trait in AccessibilityTrait.allCases where trait.isInteractionUITrait && traits[trait, default: false] {
            if let uiTrait = trait.uiTrait {
                resolvedTraits = AXOpenSwiftUITraits(rawValue: resolvedTraits.rawValue | uiTrait.rawValue)
            }
        }
        _ = element._accessibilitySetOverrideValue(resolvedTraits.rawValue, for: .traits)
        if let identifierStorage = accessibility.properties.identifierStorage,
           let value = identifierStorage.value {
            if element.accessibilityLockSource(for: .identifier) == .none || identifierStorage.placement == .assign {
                _ = element._accessibilitySetOverrideValue(value, for: .identifier)
            }
        }
        let hints = accessibility.properties.hints
        if !hints.isEmpty {
            let help = AccessibilityCore.textsResolvedToPlainText(hints, in: accessibility.environment)
            _ = element._accessibilitySetOverrideValue(help, for: .help)
        }
    }

    #elseif os(iOS) || os(visionOS)
    var image: UIImage? {
        if let image = resolvedImage?.basePlatformItemImage as? UIImage { return image }
        if let named = namedResolvedImage {
            switch named.location {
            case let .bundle(bundle):
                return UIImage(named: named.name, in: bundle, compatibleWith: nil)
            case .system, .privateSystem:
                return named.location.findName(named.environment.symbolVariants, base: named.name) {
                    UIImage(systemName: $0)
                }
            }
        }
        guard let resolvedImage else { return nil }
        switch resolvedImage.image.contents {
        case let .cgImage(image):
            return UIImage(cgImage: image, scale: resolvedImage.image.scale, orientation: .up)
        #if OPENSWIFTUI_LINK_COREUI
        case let .vectorGlyph(vectorGlyph):
            guard let glyph = vectorGlyph.glyph else { return nil }
            switch vectorGlyph.location {
            case .system:
                if let symbol = UIImage(systemName: glyph.name) {
                    return symbol
                }
            case .privateSystem:
                if let symbol = UIImage(_systemName: glyph.name) {
                    return symbol
                }
            case .bundle:
                break
            }
            return glyph.image.map { UIImage(cgImage: $0, scale: resolvedImage.image.scale, orientation: .up) }
        #endif
        default:
            return nil
        }
    }

    var resolvedMenuItemImage: UIImage? {
        let shouldTint: Bool
        if tint != nil {
            if isLinkedOnOrAfter(.v6_4) {
                shouldTint = true
            } else if case .palette = systemItem {
                shouldTint = true
            } else {
                shouldTint = false
            }
        } else {
            shouldTint = false
        }
        guard shouldTint, let tint else {
            return image
        }
        let configuration = UIImage.SymbolConfiguration(paletteColors: [UIColor(tint)])
        return image?.withConfiguration(configuration)
    }

    func applyAccessibilityProperties(to element: PlatformAccessibilityElement) {
        if let effectiveText = accessibilityEffectiveText {
            element.accessibilityAttributedLabel = effectiveText
        }
        guard let accessibility, accessibility.environment.accessibilityEnabled else {
            return
        }
        if let identifierStorage = accessibility.properties.identifierStorage,
           let value = identifierStorage.value {
            (element as? any UIAccessibilityIdentification)?.accessibilityIdentifier = value
        }
        let traits = accessibility.properties.traits
        var resolvedTraits = UIAccessibilityTraits()
        for trait in AccessibilityTrait.allCases where trait.isInteractionUITrait && traits[trait, default: false] {
            if let uiTrait = trait.uiTrait {
                resolvedTraits.insert(UIAccessibilityTraits(rawValue: uiTrait.rawValue))
            }
        }
        element.accessibilityTraits.formUnion(resolvedTraits)
        let hints = accessibility.properties.hints
        if !hints.isEmpty {
            element.accessibilityHint = AccessibilityCore.textsResolvedToPlainText(
                hints,
                in: accessibility.environment
            )
        }
        element.accessibilityElementsHidden = accessibility.properties.visibility.resolvesToHidden
    }
    #endif

    #if os(macOS) || os(iOS) || os(visionOS)
    struct ConfigurationIdentifier: Hashable {
        var hasResolvedImage: Bool
        var hasSubmenu: Bool
        var isSeparator: Bool
        var platformIdentifier: String?
        var text: NSAttributedString?
        #if os(macOS)
        var isAlternate: Bool
        var platformTag: Int?
        var scaleDownMenuImage: Bool
        #elseif os(iOS) || os(visionOS)
        var secondaryText: NSAttributedString?

        var identifier: String {
            if let platformIdentifier {
                return platformIdentifier
            }
            var result = ""
            if let text {
                result.append(text.string)
            }
            if let secondaryText {
                result.append(secondaryText.string)
            }
            if result.isEmpty {
                return "org.openswiftuiproject.openswiftui.menu.dynamic.\(UUID().uuidString)"
            }
            return result
        }
        #endif
    }

    var configurationIdentifier: ConfigurationIdentifier {
        let isSeparator = if case .divider = systemItem { true } else { false }
        #if os(macOS)
        return ConfigurationIdentifier(
            hasResolvedImage: resolvedImage != nil,
            hasSubmenu: children != nil,
            isSeparator: isSeparator,
            platformIdentifier: platformIdentifier,
            text: text,
            isAlternate: isAlternate,
            platformTag: platformTag,
            scaleDownMenuImage: scaleDownMenuImage
        )
        #elseif os(iOS) || os(visionOS)
        return ConfigurationIdentifier(
            hasResolvedImage: resolvedImage != nil,
            hasSubmenu: children != nil,
            isSeparator: isSeparator,
            platformIdentifier: platformIdentifier,
            text: text,
            secondaryText: labelGroupChildren?.items.first?.text
        )
        #endif
    }
    #endif
}

extension PreferencesInputs {
    @inline(__always)
    var requiresPlatformItemList: Bool {
        get {
            contains(PlatformItemList.Key.self)
        }
        set {
            if newValue {
                add(PlatformItemList.Key.self)
            } else {
                remove(PlatformItemList.Key.self)
            }
        }
    }
}

extension PreferencesOutputs {
    @inline(__always)
    var platformItemList: Attribute<PlatformItemList>? {
        get { self[PlatformItemList.Key.self] }
        set { self[PlatformItemList.Key.self] = newValue }
    }

    @inline(__always)
    mutating func writePlatformItemList(
        inputs: PreferencesInputs,
        value: @autoclosure () -> Attribute<PlatformItemList>
    ) {
        makePreferenceWriter(
            inputs: inputs,
            key: PlatformItemList.Key.self,
            value: value()
        )
    }
}

extension _ViewInputs {
    mutating func addPlatformItemListKey<Flags>(
        flags: Flags.Type,
        editOperation: PlatformItemListFlagsSet.EditOperation? = nil
    ) where Flags: PlatformItemListFlags {
        preferences.requiresPlatformItemList = true
        requestedTextRepresentation = PlatformItemListTextRepresentable.self
        requestedImageRepresentation = PlatformItemListImageRepresentable.self
        requestedNamedImageRepresentation = PlatformItemListNamedImageRepresentable.self
        requestedSpacerRepresentation = PlatformItemListSpacerRepresentable.self
        requestedDividerRepresentation = PlatformItemListDividerRepresentable.self
        requestedViewThatFitsRepresentation = PlatformItemListViewThatFitsRepresentable.self
        requestedHiddenRepresentation = PlatformItemListHiddenRepresentable.self
        requestedDynamicHiddenRepresentation = PlatformItemListDynamicHiddenRepresentable.self
        switch editOperation {
        case .replace:
            platformItemListFlags = Flags.flags
        case .formUnion:
            platformItemListFlags.formUnion(Flags.flags)
        case nil:
            break
        }
    }
}

extension _ViewOutputs {
    mutating func transformPlatformItemList(
        inputs: _ViewInputs,
        transform: @autoclosure () -> Attribute<(inout PlatformItemList) -> Void>
    ) {
        preferences.makePreferenceTransformer(
            inputs: inputs.preferences,
            key: PlatformItemList.Key.self,
            transform: transform()
        )
    }
}

// MARK: - PlatformItemListDynamicHiddenRepresentable

struct PlatformItemListDynamicHiddenRepresentable: PlatformDynamicHiddenRepresentable {
    static func shouldMakeRepresentation(inputs: _ViewInputs) -> Bool {
        inputs.preferences.requiresPlatformItemList
    }

    static func makeRepresentation(
        inputs: _ViewInputs,
        modifier: Attribute<DynamicHiddenModifier>,
        outputs: inout _ViewOutputs
    ) {
        outputs.preferences.makePreferenceTransformer(
            inputs: inputs.preferences,
            key: PlatformItemList.Key.self,
            transform: Attribute(PlatformItemListTransform(modifier: modifier))
        )
    }

    private struct PlatformItemListTransform: Rule {
        @Attribute var modifier: DynamicHiddenModifier

        var value: (inout PlatformItemList) -> Void {
            { list in
                guard modifier.isHidden else {
                    return
                }
                guard !modifier.allowedKeys.contains(.platformItemList) else {
                    return
                }
                list.items = []
            }
        }
    }
}

// MARK: - PlatformItemListHiddenRepresentable

struct PlatformItemListHiddenRepresentable: PlatformHiddenRepresentable {
    static func makeRepresentation(
        inputs: inout _ViewInputs,
        allowedKeys: AllowedPreferenceKeysWhileHidden
    ) {
        if !allowedKeys.contains(.platformItemList) {
            inputs.preferences.requiresPlatformItemList = false
        }
    }
}

// MARK: - PlatformItemListViewThatFitsRepresentable

struct PlatformItemListViewThatFitsRepresentable: PlatformViewThatFitsRepresentable {
    static func shouldMakeRepresentation(inputs: _ViewInputs) -> Bool {
        inputs.preferences.requiresPlatformItemList
            && inputs.platformItemListFlags.contains(.viewThatFits)
    }

    static func makeRepresentation(
        inputs: _ViewInputs,
        state: SizeFittingState,
        outputs: inout _ViewOutputs
    ) {
        outputs.preferences.makePreferenceTransformer(
            inputs: inputs.preferences,
            key: PlatformItemList.Key.self,
            transform: Attribute(FittingChildrenPlatformItemList(state: state))
        )
    }

    private struct FittingChildrenPlatformItemList: Rule, AsyncAttribute {
        let state: SizeFittingState

        var value: (inout PlatformItemList) -> Void {
            { list in
                list.items = []
                var children = PlatformItemList(items: [])
                state.applyChildren(selectLast: false) { outputs, _ in
                    if let childList = outputs.preferences.platformItemList {
                        children.items.append(childList.value.mergedContentItem)
                    }
                    return false
                }
                var item = PlatformItemList.Item()
                item.children = children
                list.items = [item]
            }
        }
    }
}

// MARK: - PlatformItemListDividerRepresentable

struct PlatformItemListDividerRepresentable: PlatformDividerRepresentable {
    static func shouldMakeRepresentation(inputs: _ViewInputs) -> Bool {
        inputs.preferences.requiresPlatformItemList
            && inputs.platformItemListFlags.contains(.layout)
    }

    static func makeRepresentation(inputs: _ViewInputs, outputs: inout _ViewOutputs) {
        outputs.preferences.writePlatformItemList(
            inputs: inputs.preferences,
            value: GraphHost.currentHost.intern(
                PlatformItemList(items: [.init(systemItem: .divider)]),
                for: Divider.self,
                id: .placeholder
            )
        )
    }
}

// MARK: - PlatformItemListSpacerRepresentable

struct PlatformItemListSpacerRepresentable: PlatformSpacerRepresentable {
    static func shouldMakeRepresentation(inputs: _ViewInputs) -> Bool {
        inputs.preferences.requiresPlatformItemList
            && inputs.platformItemListFlags.contains(.layout)
    }

    static func makeRepresentation(inputs: _ViewInputs, outputs: inout _ViewOutputs) {
        outputs.preferences.writePlatformItemList(
            inputs: inputs.preferences,
            value: GraphHost.currentHost.intern(
                PlatformItemList(items: [.init(systemItem: .spacer)]),
                for: Spacer.self,
                id: .placeholder
            )
        )
    }
}

// MARK: - PlatformItemListNamedImageRepresentable

struct PlatformItemListNamedImageRepresentable: PlatformNamedImageRepresentable {
    static func shouldMakeRepresentation(inputs: _ViewInputs) -> Bool {
        inputs.preferences.requiresPlatformItemList
            && inputs.platformItemListFlags.contains(.namedImage)
    }

    static func makeRepresentation(
        inputs: _ViewInputs,
        context: Attribute<PlatformNamedImageRepresentableContext>,
        outputs: inout _ViewOutputs
    ) {
        outputs.preferences.makePreferenceTransformer(
            inputs: inputs.preferences,
            key: PlatformItemList.Key.self,
            transform: Attribute(NamedResolvedRule(context: context))
        )
    }

    private struct NamedResolvedRule: Rule, AsyncAttribute {
        @Attribute var context: PlatformNamedImageRepresentableContext

        var value: (inout PlatformItemList) -> Void {
            let resolutionContext = ImageResolutionContext(environment: context.environment)
            let namedResolvedImage = context.image.resolveNamedImage(in: resolutionContext)
            return { list in
                list.modify { item in
                    if item.resolvedImage != nil {
                        item.namedResolvedImage = namedResolvedImage
                    }
                }
            }
        }
    }
}

// MARK: - PlatformItemListImageRepresentable

struct PlatformItemListImageRepresentable: PlatformImageRepresentable {
    static func shouldMakeRepresentation(inputs: _ViewInputs) -> Bool {
        inputs.preferences.requiresPlatformItemList
            && inputs.platformItemListFlags.contains(.image)
    }

    static func makeRepresentation(
        inputs: _ViewInputs,
        context: Attribute<PlatformImageRepresentableContext>,
        outputs: inout _ViewOutputs
    ) {
        outputs.preferences.writePlatformItemList(
            inputs: inputs.preferences,
            value: Attribute(PlatformRepresentation(context: context))
        )
    }

    private struct PlatformRepresentation: Rule, AsyncAttribute {
        @Attribute var context: PlatformImageRepresentableContext

        var value: PlatformItemList {
            PlatformItemList(
                items: [
                    .init(
                        image: context.image,
                        tint: context.tintColor,
                        imageColorResolver: context.foregroundStyle.map {
                            .init(shapeStyle: $0)
                        }
                    )
                ]
            )
        }
    }
}

// MARK: - PlatformItemListTextRepresentable

struct PlatformItemListTextRepresentable: PlatformTextRepresentable {
    static func shouldMakeRepresentation(inputs: _ViewInputs) -> Bool {
        inputs.preferences.requiresPlatformItemList
            && inputs.platformItemListFlags.contains(.text)
    }

    static func representationOptions(inputs: _ViewInputs) -> PlatformTextRepresentationOptions {
        inputs.includesStyledText ? .includeStyledText : []
    }

    static func makeRepresentation(
        inputs: _ViewInputs,
        context: Attribute<PlatformTextRepresentableContext>,
        outputs: inout _ViewOutputs
    ) {
        outputs.preferences.writePlatformItemList(
            inputs: inputs.preferences,
            value: Attribute(PlatformRepresentation(context: context))
        )
    }

    private struct PlatformRepresentation: Rule, AsyncAttribute {
        @Attribute var context: PlatformTextRepresentableContext

        var value: PlatformItemList {
            PlatformItemList(
                items: [
                    .init(
                        text: context.text
                    )
                ]
            )
        }
    }
}

// MARK: - IsPlatformItemListSourceInput

struct IsPlatformItemListSourceInput: ViewInput {
    static var defaultValue: Bool { false }
}

// MARK: - IsPlatformItemListSourcePredicate

struct IsPlatformItemListSourcePredicate: ViewInputPredicate {
    static func evaluate(inputs: _GraphInputs) -> Bool {
        inputs[IsPlatformItemListSourceInput.self]
    }
}

#if os(macOS)
extension NSMenu {
    func prepareForReuse() {
        guard let index = supermenu?.indexOfItem(withSubmenu: self),
              index != -1 else {
            return
        }
        supermenu?.item(at: index)?.submenu = nil
    }
}
#endif
