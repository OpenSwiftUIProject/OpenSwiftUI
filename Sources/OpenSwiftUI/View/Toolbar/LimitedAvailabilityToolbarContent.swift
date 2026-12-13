//
//  LimitedAvailabilityToolbarContent.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: EADA7BFC4BEA65B524D8BEFFEAAA69A7 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - LimitedAvailabilityToolbarContent

@available(OpenSwiftUI_v5_5, *)
@usableFromInline
@frozen
struct LimitedAvailabilityToolbarContent {
    let storage: LimitedAvailabilityToolbarContentStorageBase

    @usableFromInline
    init(erasing content: some ToolbarContent) {
        storage = LimitedAvailabilityToolbarContentStorage(content)
    }
}

@available(OpenSwiftUI_v5_5, *)
extension LimitedAvailabilityToolbarContent: PrimitiveToolbarContent, CustomizableToolbarContent {
    public var body: Never {
        return _openSwiftUIUnreachableCode()
    }

    nonisolated public static func _makeToolbar(
        content: _GraphValue<LimitedAvailabilityToolbarContent>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        let outputs = _ToolbarOutputs(
            preferences: inputs.preferences.makeIndirectOutputs(),
            nextImplicitID: inputs.implicitID
        )
        let indirectOutputs = Attribute(
            IndirectOutputs(
                content: content.value,
                parentGraph: Subgraph.current!,
                inputs: inputs,
                outputs: outputs,
                childSubgraph: nil
            )
        )
        outputs.preferences.setIndirectDependency(indirectOutputs.identifier)
        return outputs
    }

    private struct IndirectOutputs: StatefulRule {
        @Attribute var content: LimitedAvailabilityToolbarContent
        var parentGraph: Subgraph
        var inputs: _ToolbarInputs
        var outputs: _ToolbarOutputs
        var childSubgraph: Subgraph?

        typealias Value = Void

        mutating func updateValue() {
            guard childSubgraph == nil else { return }
            let child = Subgraph(graph: parentGraph.graph)
            childSubgraph = child
            parentGraph.addChild(child)
            child.apply {
                var inputs = inputs
                inputs.base.copyCaches()
                let childOutputs = content.storage._makeToolbar(
                    content: _GraphValue($content),
                    inputs: inputs
                )
                outputs.preferences.attachIndirectOutputs(to: childOutputs.preferences)
            }
        }
    }
}

@available(*, unavailable)
extension LimitedAvailabilityToolbarContent: Sendable {}

// MARK: - LimitedAvailabilityToolbarContentStorageBase

@available(OpenSwiftUI_v5_5, *)
@usableFromInline
class LimitedAvailabilityToolbarContentStorageBase {
    func _makeToolbar(
        content: _GraphValue<LimitedAvailabilityToolbarContent>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        _openSwiftUIBaseClassAbstractMethod()
    }
}

@available(*, unavailable)
extension LimitedAvailabilityToolbarContentStorageBase: Sendable {}

// MARK: - LimitedAvailabilityToolbarContentStorage

@available(OpenSwiftUI_v5_5, *)
final class LimitedAvailabilityToolbarContentStorage<Content>: LimitedAvailabilityToolbarContentStorageBase
where Content: ToolbarContent {
    let content: Content

    init(_ content: Content) {
        self.content = content
    }

    override func _makeToolbar(
        content: _GraphValue<LimitedAvailabilityToolbarContent>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        Content._makeToolbar(
            content: _GraphValue(Child(content: content.value)),
            inputs: inputs
        )
    }

    struct Child: Rule {
        @Attribute var content: LimitedAvailabilityToolbarContent

        var value: Content {
            (content.storage as! SelfStorage).content
        }

        private typealias SelfStorage = LimitedAvailabilityToolbarContentStorage<Content>
    }
}
