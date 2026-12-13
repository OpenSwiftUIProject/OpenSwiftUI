//
//  ContextMenuPreview_Phone.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP (preview destination navigation)
//  ID: 5BFE48F1C13C306B05C0ADD9936E0F9D (SwiftUI)

#if os(iOS) || os(visionOS)
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import UIKit

// MARK: - ContextMenuPreviewResponder

final class ContextMenuPreviewResponder<Preview>: ContextMenuResponder where Preview: View {
    var preview: Preview? {
        didSet {
            guard let previewHost = _previewHost,
                  let preview,
                  oldValue != nil else {
                return
            }
            previewHost.rootView = preview
            Update.ensure {
                previewHost.idealSizeDidChange(
                    from: previewHost.preferredContentSize,
                    to: previewHost.host.idealSize()
                )
            }
        }
    }

    private var _previewHost: UIHostingController<Preview>?

    var previewHost: UIHostingController<Preview>? {
        if let _previewHost {
            return _previewHost
        }
        let controller = UIHostingController(rootView: preview!)
        controller.sizingOptions = [.intrinsicContentSize, .preferredContentSize]
        Update.ensure {
            controller.idealSizeDidChange(from: .zero, to: controller.host.idealSize())
        }
        _previewHost = controller
        return controller
    }

    override var previewProvider: (() -> UIViewController?)? {
        guard preview != nil else {
            return nil
        }
        return { self.previewHost }
    }

    override func extendPrintTree(string: inout String) {
        string.append("contextMenuPreview")
    }
}

// MARK: - ContextMenuPreviewAction

enum ContextMenuPreviewAction {
    case closure(() -> Void)
    case destination(isPresented: Binding<Bool>)
}

// MARK: - ContextMenuPreviewDestinationModifier

struct ContextMenuPreviewDestinationModifier<MenuView, Preview, Destination>: PrimitiveViewModifier, MultiViewModifier where MenuView: View, Preview: View, Destination: View {
    var menuView: MenuView
    var preview: Preview
    var destination: Destination

    nonisolated init(menuView: MenuView, preview: Preview, destination: Destination) {
        self.menuView = menuView
        self.preview = preview
        self.destination = destination
    }

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        Child.Value.makeDebuggableView(
            modifier: _GraphValue(Child(modifier: modifier.value)),
            inputs: inputs,
            body: body
        )
    }

    private struct Child: Rule {
        @Attribute var modifier: ContextMenuPreviewDestinationModifier

        var value: ContextMenuPreviewModifier<MenuView, Preview> {
            // TODO: Enable the destination action when NavigationAuthority supplies a stack key.
            let modifier = modifier
            return ContextMenuPreviewModifier(menuView: modifier.menuView, preview: modifier.preview)
        }
    }
}

// MARK: - ContextMenuPreviewModifier

struct ContextMenuPreviewModifier<MenuView, Preview>: MultiViewModifier where MenuView: View, Preview: View {
    @IdentityLink private var id: ViewIdentity
    @Environment(\.activeContextMenu) private var activeContextMenu: ActiveContextMenu
    var menuView: MenuView
    var preview: Preview
    var hidePreview: Bool
    var previewAction: ContextMenuPreviewAction?

    nonisolated init(
        menuView: MenuView,
        preview: Preview,
        hidePreview: Bool = false,
        previewAction: ContextMenuPreviewAction? = nil
    ) {
        self.menuView = menuView
        self.preview = preview
        self.hidePreview = hidePreview
        self.previewAction = previewAction
    }

    func body(content: Content) -> some View {
        let base = content.modifier(
            ContextMenuPreviewModifierCore(
                menuView: menuView,
                preview: preview,
                hidePreview: hidePreview,
                id: id,
                previewAction: previewAction
            )
        )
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

// MARK: - ContextMenuPreviewModifierCore

private struct ContextMenuPreviewModifierCore<MenuView, Preview>: PrimitiveViewModifier, MultiViewModifier where MenuView: View, Preview: View {
    var menuView: MenuView
    var preview: Preview
    var hidePreview: Bool
    var id: ViewIdentity
    var previewAction: ContextMenuPreviewAction?

    nonisolated init(
        menuView: MenuView,
        preview: Preview,
        hidePreview: Bool,
        id: ViewIdentity,
        previewAction: ContextMenuPreviewAction?
    ) {
        self.menuView = menuView
        self.preview = preview
        self.hidePreview = hidePreview
        self.id = id
        self.previewAction = previewAction
    }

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
        let space = UniqueID()
        var outputs = {
            var childInputs = inputs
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
            let filter = ContextMenuPreviewResponderFilter(
                modifier: modifier.value,
                children: outputs.viewResponders(),
                inputs: inputs,
                responder: ContextMenuPreviewResponder<Preview>(
                    inputs: inputs,
                    space: space,
                    itemList: itemList,
                    displayList: displayList
                )
            )
            outputs[ViewRespondersKey.self] = Attribute(filter)
            // TODO: On visionOS, transform ContextMenuPresentation.Key before writing HasContextMenuKey.
            outputs.preferences.makePreferenceWriter(
                inputs: inputs.preferences,
                key: HasContextMenuKey.self,
                value: inputs.intern(true, id: .trueValue)
            )
        }
        return outputs
    }
}

// MARK: - ContextMenuPreviewResponderFilter

private struct ContextMenuPreviewResponderFilter<MenuView, Preview>: StatefulRule where MenuView: View, Preview: View {
    @Attribute var id: ViewIdentity
    @Attribute var children: [ViewResponder]
    @Attribute var position: CGPoint
    @Attribute var transform: ViewTransform
    @Attribute var size: ViewSize
    @Attribute var containerPosition: CGPoint
    @Attribute var isEnabled: Bool
    @Attribute var preview: Preview
    @Attribute var hidePreview: Bool
    @WeakAttribute var previewAction: ContextMenuPreviewAction??
    let responder: ContextMenuPreviewResponder<Preview>

    init(
        modifier: Attribute<ContextMenuPreviewModifierCore<MenuView, Preview>>,
        children: Attribute<[ViewResponder]>,
        inputs: _ViewInputs,
        responder: ContextMenuPreviewResponder<Preview>
    ) {
        _id = modifier[offset: { .of(&$0.id) }]
        _children = children
        _position = inputs.animatedPosition()
        _transform = inputs.transform
        _size = inputs.animatedSize()
        _containerPosition = inputs.containerPosition
        _isEnabled = inputs.isEnabled
        _preview = modifier[offset: { .of(&$0.preview) }]
        _hidePreview = modifier[offset: { .of(&$0.hidePreview) }]
        _previewAction = WeakAttribute(modifier[offset: { .of(&$0.previewAction) }])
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
        responder.preview = hidePreview ? nil : preview
        responder.previewAction = WeakAttribute($previewAction)
        if !hasValue {
            value = [responder]
        }
    }
}
#endif
