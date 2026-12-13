//
//  ContextMenu_PhoneTV.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 32895F3BF4B43C337D96231B48286DCE (SwiftUI)

#if os(iOS) || os(visionOS)
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import UIKit

// MARK: - ContextMenuResponder

class ContextMenuResponder: ContextMenuResponderBase {
    var previewProvider: (() -> UIViewController?)? { nil }

    var previewAction: WeakAttribute<ContextMenuPreviewAction?>?
    private var menuChangeDetector: Attribute<Void>?

    func startTrackingUpdates(interaction: UIContextMenuInteraction) {
        Update.begin()
        defer { Update.end() }
        if let menuChangeDetector {
            menuChangeDetector.flags.insert(.transactional)
            menuChangeDetector.mutateBody(
                as: UpdateContextMenuInteraction.self,
                invalidating: true
            ) { $0.menuInteraction = interaction }
        } else {
            guard let subgraph = _itemList.attribute?.subgraph else {
                return
            }
            subgraph.apply {
                let detector = Graph.withoutUpdate {
                    let rule = UpdateContextMenuInteraction(
                        menuInteraction: interaction,
                        itemList: WeakAttribute(_itemList.attribute)
                    )
                    rule.updateValue()
                    return Attribute(rule)
                }
                menuChangeDetector = detector
                detector.flags = .transactional
            }
        }
    }

    func stopTrackingUpdates() {
        guard let menuChangeDetector else {
            return
        }
        menuChangeDetector.flags.remove(.transactional)
    }
}

// MARK: - ContextMenuResponderBase

class ContextMenuResponderBase: UIViewSnapshotResponder {
    fileprivate final var _itemList: WeakAttribute<PlatformItemList> = .init()
    final var id: ViewIdentity = .invalid

    init(
        inputs: _ViewInputs,
        space: UniqueID,
        itemList: Attribute<PlatformItemList>,
        displayList: Attribute<DisplayList>
    ) {
        _itemList = WeakAttribute(itemList)
        super.init(inputs: inputs, space: space, displayList: displayList)
    }

    override var contentShapeKind: ContentShapeKinds {
        .contextMenuPreview
    }

    final var items: PlatformItemList {
        Update.ensure { _itemList.wrappedValue } ?? PlatformItemList(items: [])
    }
}

// MARK: - ActiveContextMenu

struct ActiveContextMenu: Hashable {
    var id: ViewIdentity
    var isPortaled: Bool
}

// MARK: - ContextMenuModifier

struct ContextMenuModifier<MenuView>: MultiViewModifier where MenuView: View {
    @IdentityLink private var id: ViewIdentity
    @Environment(\.activeContextMenu) private var activeContextMenu: ActiveContextMenu
    @Environment(\.menuOrder) private var menuOrder: MenuOrder
    var menuView: MenuView

    nonisolated init(menuView: MenuView) {
        self.menuView = menuView
    }

    func body(content: Content) -> some View {
        let base = content
            .modifier(
                ContextMenuModifierCore(
                    menuView: menuView,
                    id: id,
                    menuOrder: menuOrder
                )
            )
            .environment(\.presentingContextMenu, activeContextMenu.id == id)
        return StaticIf(ProvidesContextMenuInteraction.self) {
            base
        } else: {
            base
                .modifier(
                    OpacityRendererEffect(
                        isHidden: activeContextMenu.id == id && !activeContextMenu.isPortaled
                    )
                )
                .portalGroup(kind: .contextMenu, id: id)
        }
        // TODO: Apply SharingPickerHostModifier.
    }
}

// MARK: - ActiveContextMenuKey

struct ActiveContextMenuKey: EnvironmentKey {
    static var defaultValue: ActiveContextMenu {
        ActiveContextMenu(id: .invalid, isPortaled: false)
    }
}

extension EnvironmentValues {
    var activeContextMenu: ActiveContextMenu {
        get { self[ActiveContextMenuKey.self] }
        set { self[ActiveContextMenuKey.self] = newValue }
    }
}

// MARK: - MenuOrderPreferenceKey

struct MenuOrderPreferenceKey: HostPreferenceKey {
    static var defaultValue: MenuOrder { .automatic }

    static func reduce(value: inout MenuOrder, nextValue: () -> MenuOrder) {
        guard value == .automatic else {
            return
        }
        value = nextValue()
    }
}

// MARK: - HasContextMenuKey

struct HasContextMenuKey: HostPreferenceKey {
    static var defaultValue: Bool { false }

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

// MARK: - ContextMenuModifierCore

private struct ContextMenuModifierCore<MenuView>: PrimitiveViewModifier, MultiViewModifier where MenuView: View {
    var menuView: MenuView
    var id: ViewIdentity
    var menuOrder: MenuOrder

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        let requiresViewResponders = inputs.preferences.requiresViewResponders
        let requiresPlatformItemList = inputs.preferences.requiresPlatformItemList
        guard requiresViewResponders || requiresPlatformItemList else {
            return body(_Graph(), inputs)
        }
        let providesContextMenuInteraction = inputs[ProvidesContextMenuInteraction.self]
        let space = UniqueID()
        var outputs = {
            var childInputs = inputs
            childInputs[HasContextMenuInteractionKey.self] = true
            if requiresViewResponders {
                childInputs.transform = Attribute(
                    UIViewSnapshotResponder.Transform(
                        transform: inputs.transform,
                        position: inputs.position,
                        space: space
                    )
                )
            }
            return body(_Graph(), childInputs)
        }()
        let itemList = Attribute(
            PlatformItemListGenerator(
                content: modifier.value[offset: { .of(&$0.menuView) }],
                inputs: inputs,
                inputsIncludeGeometry: true
            )
        )
        if requiresViewResponders, let displayList = outputs[DisplayList.Key.self] {
            let filter = ContextMenuResponderFilter(
                modifier: modifier.value,
                inputs: inputs,
                outputs: outputs,
                responder: ContextMenuResponder(
                    inputs: inputs,
                    space: space,
                    itemList: itemList,
                    displayList: displayList
                )
            )
            outputs[ViewRespondersKey.self] = Attribute(filter)
            if !providesContextMenuInteraction {
                outputs.preferences.makePreferenceWriter(
                    inputs: inputs.preferences,
                    key: HasContextMenuKey.self,
                    value: inputs.intern(true, id: .trueValue)
                )
            }
            // TODO: On visionOS, transform ContextMenuPresentation.Key before writing the menu order.
            outputs.preferences.makePreferenceWriter(
                inputs: inputs.preferences,
                key: MenuOrderPreferenceKey.self,
                value: modifier.value[offset: { .of(&$0.menuOrder) }]
            )
        }
        if !isLinkedOnOrAfter(.v3) {
            let flags = inputs.platformItemListFlags
            outputs.transformPlatformItemList(
                inputs: inputs,
                transform: Attribute(
                    AttachMenuPlatformItemList(menuContent: itemList, flags: flags)
                )
            )
        }
        return outputs
    }

    // MARK: - ContextMenuModifierCore.AttachMenuPlatformItemList

    struct AttachMenuPlatformItemList: Rule {
        @Attribute var menuContent: PlatformItemList
        var flags: PlatformItemListFlagsSet

        var value: (inout PlatformItemList) -> Void {
            { list in
                var item = list.mergedContentItem
                item.children = menuContent
                if flags.contains(.selection) {
                    item.selectionBehavior = list.items
                        .first { $0.selectionBehavior != nil }?
                        .selectionBehavior
                }
                list = PlatformItemList(items: [item])
            }
        }
    }
}

// MARK: - HasContextMenuInteractionKey

private struct HasContextMenuInteractionKey: ViewInputBoolFlag {}

// MARK: - ContextMenuResponderFilter

private struct ContextMenuResponderFilter: StatefulRule {
    @Attribute var id: ViewIdentity
    @Attribute var children: [ViewResponder]
    @Attribute var position: CGPoint
    @Attribute var transform: ViewTransform
    @Attribute var size: ViewSize
    @Attribute var containerPosition: CGPoint
    @Attribute var isEnabled: Bool
    // TODO: On visionOS, read the preview mode and menu alignment from the environment.
    let responder: ContextMenuResponder

    init<MenuView>(
        modifier: Attribute<ContextMenuModifierCore<MenuView>>,
        inputs: _ViewInputs,
        outputs: _ViewOutputs,
        responder: ContextMenuResponder
    ) where MenuView: View {
        _id = modifier[offset: { .of(&$0.id) }]
        _children = outputs.viewResponders()
        _position = inputs.animatedPosition()
        _transform = inputs.transform
        _size = inputs.animatedSize()
        _containerPosition = inputs.containerPosition
        _isEnabled = inputs.isEnabled
        self.responder = responder
    }

    typealias Value = [ViewResponder]

    mutating func updateValue() {
        let (position, positionChanged) = $position.changedValue()
        let (size, sizeChanged) = $size.changedValue()
        if positionChanged || sizeChanged || !hasValue {
            responder.baseSize = size.value
            responder.basePosition = position
        }
        responder.id = id
        responder.baseTransform = WeakAttribute($transform)
        responder._allowsHitTesting = isEnabled
        responder.updateChildren($children.changedValue())
        let containerPosition = containerPosition
        responder.displayListPosition = CGPoint(
            x: position.x - containerPosition.x,
            y: position.y - containerPosition.y
        )
        if !hasValue {
            value = [responder]
        }
    }
}
#endif
