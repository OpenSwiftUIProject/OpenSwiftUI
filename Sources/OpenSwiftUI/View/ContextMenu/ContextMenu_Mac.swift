//
//  ContextMenu_Mac.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 18122B69CF10F5082C15C55BA29D42C6 (SwiftUI)

#if os(macOS)
import AppKit
import COpenSwiftUI
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - ContextMenuResponder

final class ContextMenuResponder: DefaultLayoutViewResponder {
    var isPresented: Binding<Bool>?
    private var _itemList: WeakAttribute<PlatformItemList>
    private var menuChangeDetector: Attribute<Void>?
    var menu: NSMenu?
    lazy var delegate: AppKitMenuDelegate = AppKitMenuDelegate()
    var keyboardPresentationDisabled: Bool = false
    var accessibilityNodes: [AccessibilityNode] = []

    init(inputs: _ViewInputs, itemList: Attribute<PlatformItemList>) {
        _itemList = WeakAttribute(itemList)
        super.init(inputs: inputs)
    }

    var items: PlatformItemList {
        Update.ensure { _itemList.wrappedValue } ?? PlatformItemList(items: [])
    }

    func makePlatformContextMenu() -> NSMenu? {
        if items.items.isEmpty {
            menu = nil
        } else {
            let menu = NSMenu(title: "")
            menu.autoenablesItems = false
            menu.items = items.menuItems
            self.menu = menu
        }
        return menu
    }

    func updatePresentation(_ isPresented: Binding<Bool>?) {
        self.isPresented = isPresented
        guard let isPresented, let menu, menu.isMenuWindowVisible else {
            return
        }
        if !isPresented.wrappedValue {
            menu.cancelTracking()
        }
    }

    func startTrackingUpdates() {
        Update.begin()
        defer { Update.end() }
        if let menuChangeDetector {
            menuChangeDetector.flags.insert(.transactional)
            menuChangeDetector.mutateBody(
                as: UpdateVisibleAppKitMenuInteraction.self,
                invalidating: true
            ) { body in
                body.menu = self.menu
            }
        } else {
            guard let itemList = _itemList.attribute else {
                return
            }
            Graph.withoutUpdate {
                itemList.subgraph.apply {
                    let detector = Attribute(
                        UpdateVisibleAppKitMenuInteraction(
                            menu: menu,
                            itemList: _itemList
                        )
                    )
                    menuChangeDetector = detector
                    detector.flags = .transactional
                }
            }
        }
    }

    // MARK: - ContextMenuResponder.AppKitMenuDelegate

    final class AppKitMenuDelegate: NSObject, NSMenuDelegate {
        var menuResponder: ContextMenuResponder?

        override init() {
            super.init()
        }

        func menuWillOpen(_ menu: NSMenu) {
            menuResponder?.startTrackingUpdates()
            menuResponder?.isPresented?.wrappedValue = true
        }

        func menuDidClose(_ menu: NSMenu) {
            menuResponder?.menuChangeDetector?.flags.remove(.transactional)
            menuResponder?.isPresented?.wrappedValue = false
        }
    }
}

// MARK: - ContextMenuModifier

struct ContextMenuModifier<MenuView>: ViewModifier where MenuView: View {
    var menuView: MenuView
    var isPresented: Binding<Bool>?
    @Environment(\.contextMenuKeyboardPresentationDisabled) private var keyboardPresentationDisabled: Bool

    nonisolated init(menuView: MenuView, isPresented: Binding<Bool>? = nil) {
        self.menuView = menuView
        self.isPresented = isPresented
    }

    func body(content: Content) -> some View {
        content.modifier(
            ContextMenuModifierCore(
                menuView: menuView,
                isPresented: isPresented,
                keyboardPresentationDisabled: keyboardPresentationDisabled
            )
        )
    }
}

// MARK: - ContextMenuEvent

struct ContextMenuEvent: SpatialEventType, HitTestableEventType, Equatable {
    var timestamp: Time
    var binding: EventBinding?
    var location: CGPoint
    var globalLocation: CGPoint

    var phase: EventPhase {
        .ended
    }

    var radius: CGFloat {
        0
    }
}

// MARK: - ContextMenuModifierCore

struct ContextMenuModifierCore<MenuView>: PrimitiveViewModifier, MultiViewModifier where MenuView: View {
    var menuView: MenuView
    var isPresented: Binding<Bool>?
    var keyboardPresentationDisabled: Bool

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var outputs = body(_Graph(), inputs)
        let itemList = Attribute(
            PlatformItemListGenerator(
                content: modifier.value[offset: { .of(&$0.menuView) }],
                inputs: inputs,
                inputsIncludeGeometry: true
            )
        )
        let responder = ContextMenuResponder(inputs: inputs, itemList: itemList)

        func makeResponderOutputs(_ inputs: _ViewInputs) -> _ViewOutputs {
            if inputs.preferences.requiresViewResponders {
                outputs.preferences.viewResponders = Attribute(
                    ContextMenuFilter(
                        isPresented: modifier.value[offset: { .of(&$0.isPresented) }],
                        keyboardPresentationDisabled: modifier.value[offset: { .of(&$0.keyboardPresentationDisabled) }],
                        children: outputs.viewResponders(),
                        responder: responder
                    )
                )
            }
            return outputs
        }

        if inputs.preferences.requiresAccessibilityNodes {
            var properties = AccessibilityProperties()
            let action = AnyAccessibilityAction(
                AccessibilityActionStorage(
                    action: AccessibilityVoidAction(kind: .showMenu),
                    category: nil,
                    label: nil,
                    image: nil
                ) { [weak responder] _ in
                    guard let responder else {
                        return false
                    }
                    for node in responder.accessibilityNodes {
                        guard let menu = responder.makePlatformContextMenu() else {
                            continue
                        }
                        let frame = node.accessibilityFrame()
                        guard frame != .zero else {
                            continue
                        }
                        let activationPoint = node.accessibilityActivationPoint()
                        let point = activationPoint == .zero ? frame.center : activationPoint
                        guard let view = node.viewRendererHost as? NSView,
                              let window = view.window,
                              let event = NSEvent.mouseEvent(
                                  with: .rightMouseDown,
                                  location: window.convertPoint(fromScreen: point),
                                  modifierFlags: [],
                                  timestamp: 0,
                                  windowNumber: window.windowNumber,
                                  context: nil,
                                  eventNumber: 0,
                                  clickCount: 1,
                                  pressure: 1
                              ) else {
                            continue
                        }
                        NSMenu.popUpContextMenu(menu, with: event, for: view)
                        return .passive
                    }
                    return false
                },
                bridged: false
            )
            properties.actions = [action]
            outputs = AccessibilityAttachmentModifier._makeView(
                modifier: _GraphValue(Attribute(value: AccessibilityAttachmentModifier(properties))),
                inputs: inputs
            ) { _, inputs in
                makeResponderOutputs(inputs)
            }
            outputs.accessibilityNodes = Attribute(
                AccessibilityContextMenuTransform(
                    accessibilityEnabled: inputs.base.accessibilityEnabled,
                    nodeList: OptionalAttribute(outputs.accessibilityNodes),
                    responder: responder
                )
            )
            return outputs
        }

        return makeResponderOutputs(inputs)
    }
}

// MARK: - AccessibilityContextMenuTransform

private struct AccessibilityContextMenuTransform: Rule {
    @Attribute var accessibilityEnabled: Bool
    @OptionalAttribute var nodeList: AccessibilityNodeList?
    let responder: ContextMenuResponder

    var value: AccessibilityNodeList {
        guard accessibilityEnabled else {
            return AccessibilityNodesKey.defaultValue
        }
        let list = nodeList ?? AccessibilityNodesKey.defaultValue
        responder.accessibilityNodes = list.nodes
        return list
    }
}

// MARK: - ContextMenuFilter

private struct ContextMenuFilter: StatefulRule {
    @Attribute var isPresented: Binding<Bool>?
    @Attribute var keyboardPresentationDisabled: Bool
    @Attribute var children: [ViewResponder]
    let responder: ContextMenuResponder

    typealias Value = [ViewResponder]

    mutating func updateValue() {
        responder.updateChildren($children.changedValue())
        responder.updatePresentation(isPresented)
        responder.keyboardPresentationDisabled = keyboardPresentationDisabled
        if !hasValue {
            value = [responder]
        }
    }
}
#endif
