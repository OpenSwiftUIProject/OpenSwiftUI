//
//  AccessibilityViewGraph.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 794874A26465BAE571CD09D8CAF4396A (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - AccessibilityHost

protocol AccessibilityHost {
    func accessibilityDidChange(nodes: () -> [AccessibilityNode])
}

// MARK: - AccessibilityViewGraph

struct AccessibilityViewGraph: ViewGraphFeature {
    var relationshipScope: AccessibilityRelationshipScope?
    var rootNodes: WeakAttribute<AccessibilityNodeList> = .init()
    var lastVersion: DisplayList.Version = .init()
    var wasReadSinceLastUpdate: Bool = false
    var pendingFocusStore: AccessibilityFocusStore?
    var needsFocusUpdate: Bool = false

    mutating func modifyViewInputs(inputs: inout _ViewInputs, graph: ViewGraph) {
        inputs.needsAccessibility = true
        inputs.preferences.add(AccessibilityNodesKey.self)
        inputs.textAccessibilityProvider = OpenSwiftUITextAccessibilityProvider.self
        inputs.imageAccessibilityProvider = OpenSwiftUIImageAccessibilityProvider.self
        inputs.privacyReductionAccessibilityProvider = OpenSwiftUIPrivacyReductionAccessibilityProvider.self
        inputs.layoutAccessibilityProvider = OpenSwiftUILayoutAccessibilityProvider.self
        inputs.gestureAccessibilityProvider = OpenSwiftUIGestureAccessibilityProvider.self
        inputs.opacityAccessibilityProvider = OpenSwiftUIOpacityAccessibilityProvider.self
        if graph.requestedOutputs.isSuperset(of: .layout) {
            inputs.needsAccessibilityGeometry = true
            inputs.needsAccessibilityViewResponders = true
        }
        if inputs[AccessibilityRelationshipScope.self] == nil {
            inputs[AccessibilityRelationshipScope.self] = AccessibilityRelationshipScope()
        }
        relationshipScope = inputs[AccessibilityRelationshipScope.self]
    }

    mutating func modifyViewOutputs(outputs: inout _ViewOutputs, inputs: _ViewInputs, graph _: ViewGraph) {
        var inputs = inputs
        inputs.needsAccessibilityViewResponders = false
        let modifier = _GraphValue(Attribute(value: AccessibilityContainerModifier(behavior: .host)))
        outputs.accessibilityNodes = AccessibilityContainerModifier.makeAccessibilityTransform(
            modifier: modifier,
            inputs: inputs,
            outputs: outputs
        )
        rootNodes = WeakAttribute(outputs.accessibilityNodes)
    }

    mutating func uninstantiate(graph _: ViewGraph) {
        rootNodes = .init()
        relationshipScope = nil
    }

    func needsUpdate(graph: ViewGraph) -> Bool {
        if graph.accessibilityEnabled,
           wasReadSinceLastUpdate,
           let list = rootNodes.value,
           list.version != lastVersion {
            return true
        }
        return pendingFocusStore != nil || needsFocusUpdate
    }

    mutating func update(graph: ViewGraph) {
        if let store = pendingFocusStore {
            graph.setAccessibilityFocusStore(store)
            pendingFocusStore = nil
        }
        if needsFocusUpdate {
            if graph.accessibilityEnabled {
                if let host = graph.delegate?.as((any ViewRendererHost).self) {
                    #if os(macOS)
                    AccessibilityFocus.updateCurrentFocusIfNeeded()
                    #endif
                    let focus = AccessibilityFocus.currentFocus.filtered(for: host)
                    graph.setAccessibilityFocus(focus)
                }
            } else {
                graph.setAccessibilityFocus(AccessibilityFocus())
            }
            needsFocusUpdate = false
        }
        if wasReadSinceLastUpdate, let list = rootNodes.value {
            postUpdate(graph: graph, list: list)
        }
    }

    private mutating func postUpdate(graph: ViewGraph, list: AccessibilityNodeList) {
        guard lastVersion != list.version else { return }
        lastVersion = list.version
        wasReadSinceLastUpdate = false
        graph.delegate?.as((any AccessibilityHost).self)?.accessibilityDidChange {
            wasReadSinceLastUpdate = true
            return list.nodes
        }
    }

    fileprivate mutating func readAndUpdate(graph: ViewGraph) -> [AccessibilityNode] {
        guard let list = rootNodes.value else {
            return []
        }
        wasReadSinceLastUpdate = true
        postUpdate(graph: graph, list: list)
        return list.nodes
    }
}

// MARK: - ViewGraph + AccessibilityViewGraph

extension ViewGraph {
    func setPendingAccessibilityFocusStore(_ store: AccessibilityFocusStore) {
        Update.ensure {
            guard let feature = self[AccessibilityViewGraph.self] else {
                return
            }
            feature.pointee.pendingFocusStore = store
            setNeedsUpdate(mayDeferUpdate: true, values: .focusStore)
            delegate?.requestUpdate(after: 0)
        }
    }

    func setAccessibilityFocusNeedsUpdate() {
        Update.ensure {
            guard let feature = self[AccessibilityViewGraph.self] else {
                return
            }
            feature.pointee.needsFocusUpdate = true
            setNeedsUpdate(mayDeferUpdate: true, values: .focusedValues)
            delegate?.requestUpdate(after: 0)
        }
    }
}

// MARK: - ViewRendererHost + accessibilityNodes

extension ViewRendererHost {
    var accessibilityNodes: [AccessibilityNode] {
        updateViewGraph { graph in
            Update.assertIsActive()
            graph.instantiateIfNeeded()
            return graph[AccessibilityViewGraph.self]?.pointee.readAndUpdate(graph: graph) ?? []
        }
    }
}

// MARK: - Accessibility Providers

struct OpenSwiftUITextAccessibilityProvider: TextAccessibilityProvider {
    static func makeView(
        content: StyledTextContentView,
        text: Text,
        resolved: ResolvedStyledText
    ) -> some View {
        AccessibilityStaticTextModifier(
            configuration: .init(
                label: text,
                layoutProperties: resolved.layoutProperties,
                isDynamic: resolved.isDynamic,
                isEmpty: resolved.isEmpty
            )
        )
        .body(content: content)
        .accessibilityShowsLargeContentViewer(.placeholder) {
            resolved.accessibilityText
        }
    }
}

struct OpenSwiftUIImageAccessibilityProvider: ImageAccessibilityProvider {
    static func makeView(image: Image, resolved: Image.Resolved) -> some View {
        AccessibilityImageModifier(
            configuration: .init(
                image: image,
                isDecorative: resolved.decorative,
                label: resolved.label
            )
        )
        .body(content: resolved)
    }
}

struct OpenSwiftUIPrivacyReductionAccessibilityProvider: PrivacyReductionAccessibilityProvider {
    struct Modifier: ViewModifier {
        var shouldRedact: Bool

        func body(content: Content) -> some View {
            content.accessibilityHidden(shouldRedact)
        }
    }

    static func makeModifier(shouldRedact: Bool) -> Modifier {
        Modifier(shouldRedact: shouldRedact)
    }
}

struct OpenSwiftUILayoutAccessibilityProvider: LayoutAccessibilityProvider {
    static func makeAccessibility(inputs: _ViewInputs, outputs: inout _ViewOutputs) {
        if let nodes = makeAccessibilityLayoutScrollableTransform(
            isLazy: false,
            role: nil,
            placedSubviews: .init(),
            inputs: inputs,
            outputs: outputs
        ) {
            outputs.accessibilityNodes = nodes
        }
    }
}

struct OpenSwiftUIGestureAccessibilityProvider: GestureAccessibilityProvider {
    static func makeGesture(
        mask: @autoclosure () -> Attribute<GestureMask>,
        inputs: _ViewInputs,
        outputs: inout _ViewOutputs
    ) {
        guard inputs.preferences.requiresAccessibilityNodes else { return }
        let modifier = _GraphValue(Attribute(AccessibilityGestureAttachment(mask: mask())))
        outputs.accessibilityNodes = AccessibilityGestureModifier.makeAccessibilityPropertiesTransform(
            modifier: modifier,
            inputs: inputs,
            outputs: outputs
        )
    }
}

struct OpenSwiftUIOpacityAccessibilityProvider: OpacityAccessibilityProvider {
    static func makeOpacity(
        effect: @autoclosure () -> Attribute<_OpacityEffect>,
        inputs: _ViewInputs,
        outputs: inout _ViewOutputs
    ) {
        guard inputs.preferences.requiresAccessibilityNodes else { return }
        let modifier = _GraphValue(Attribute(AccessibilityOpacityAttachment(effect: effect())))
        outputs.accessibilityNodes = AccessibilityOpacityModifier.makeAccessibilityPropertiesTransform(
            modifier: modifier,
            inputs: inputs,
            outputs: outputs
        )
    }
}

// MARK: - AccessibilityGestureAttachment & Modifier

struct AccessibilityGestureAttachment: Rule {
    @Attribute var mask: GestureMask

    var value: AccessibilityGestureModifier {
        AccessibilityGestureModifier(mask: mask)
    }
}

struct AccessibilityGestureModifier: AccessibilityViewModifier {
    let mask: GestureMask

    static var options: AccessibilityModifierOptions { [] }

    func willCreateNode(for _: [AccessibilityNode]) -> Bool { false }

    func initialAttachment(for nodes: [AccessibilityNode]) -> AccessibilityAttachment {
        let visibleNodes = nodes.filter { !$0.visibility.resolvesToHidden }
        if mask == .none || visibleNodes.count > 1 {
            return .properties(
                AccessibilityProperties(
                    AccessibilityProperties.TraitsKey.self,
                    .init(removing: .isSingleSiblingWithGesture)
                )
            )
        } else if (mask == .gesture || mask == .all), visibleNodes.count == 1 {
            return .properties(
                AccessibilityProperties(
                    AccessibilityProperties.TraitsKey.self,
                    .init(adding: .isSingleSiblingWithGesture)
                )
            )
        } else {
            return AccessibilityAttachment()
        }
    }

    func updatedAttachment(
        for _: AccessibilityAttachmentToken,
        nodes: [AccessibilityNode],
        atIndex index: Int
    ) -> AccessibilityAttachment {
        guard !nodes[index].visibility.resolvesToHidden else {
            return AccessibilityAttachment()
        }
        return initialAttachment(for: nodes)
    }

    func createOrUpdateNode(
        viewRendererHost _: (any ViewRendererHost)?,
        existingNode _: AccessibilityNode?
    ) -> AccessibilityNode {
        _openSwiftUIUnreachableCode()
    }

    static func makeAccessibilityViewModifier(
        modifier _: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        body(_Graph(), inputs)
    }

    var supportsPlaceholders: Bool { false }
}

// MARK: - AccessibilityOpacityAttachment & Modifier

struct AccessibilityOpacityAttachment: Rule {
    @Attribute var effect: _OpacityEffect

    var value: AccessibilityOpacityModifier {
        AccessibilityOpacityModifier(opacity: effect.opacity)
    }
}

struct AccessibilityOpacityModifier: AccessibilityViewModifier {
    let opacity: Double

    static var options: AccessibilityModifierOptions { [] }

    func willCreateNode(for _: [AccessibilityNode]) -> Bool { false }

    func initialAttachment(for _: [AccessibilityNode]) -> AccessibilityAttachment {
        guard opacity < ViewResponder.minOpacityForHitTest else {
            return AccessibilityAttachment()
        }
        return .properties(
            AccessibilityProperties(
                AccessibilityProperties.VisibilityKey.self,
                .init(implying: .transparent)
            )
        )
    }

    func updatedAttachment(
        for _: AccessibilityAttachmentToken,
        nodes: [AccessibilityNode],
        atIndex _: Int
    ) -> AccessibilityAttachment {
        initialAttachment(for: nodes)
    }

    func createOrUpdateNode(
        viewRendererHost _: (any ViewRendererHost)?,
        existingNode _: AccessibilityNode?
    ) -> AccessibilityNode {
        _openSwiftUIUnreachableCode()
    }

    static func makeAccessibilityViewModifier(
        modifier _: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        body(_Graph(), inputs)
    }

    var supportsPlaceholders: Bool { false }
}
