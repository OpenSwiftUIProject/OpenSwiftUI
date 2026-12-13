//
//  ViewInputsBinding.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: B0ED1B0780F8D44EDE768B14B582636A (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - View + bindInputs

extension View {
    /// Captures this view and its current graph inputs as a ``BoundInputsView``
    /// and passes it to `transform`.
    ///
    /// Use this modifier when another part of the view hierarchy needs to host
    /// `self` while preserving the graph inputs—such as environment values and
    /// transactions—from the declaration site.
    ///
    /// - Parameter transform: A closure that receives a ``BoundInputsView``
    ///   bound to `self` and returns the resulting view.
    /// - Returns: A view produced by `transform` with access to the captured
    ///   ``BoundInputsView``.
    func bindInputs<Result>(
        transform: @escaping (BoundInputsView) -> Result
    ) -> some View where Result: View {
        ViewInputsBinding(content: self, transform: transform)
    }
}

// MARK: - ViewInputsBinding

/// A primitive view that captures its content and graph inputs into a
/// ``BoundInputsView`` for a transform closure to host elsewhere.
///
/// Each instance allocates a stable child identity and passes a
/// ``BoundInputsView`` referencing the content attribute, its owning subgraph,
/// and the captured `_GraphInputs` into ``transform`` inside an observed rule.
struct ViewInputsBinding<Content, Result>: PrimitiveView, UnaryView, View where Content: View, Result: View {
    var content: Content
    var transform: (BoundInputsView) -> Result

    nonisolated static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        let child = Child(
            view: view.value,
            content: view[offset: { .of(&$0.content) }].value,
            contentSubgraph: .current!,
            inputs: inputs.base,
            childID: UniqueID()
        )
        return Result.makeDebuggableView(view: _GraphValue(child), inputs: inputs)
    }

    private struct Child: Rule, AsyncAttribute {
        @Attribute var view: ViewInputsBinding<Content, Result>
        @Attribute var content: Content
        var contentSubgraph: Subgraph
        var inputs: _GraphInputs
        var childID: UniqueID

        var value: Result {
            withObservation {
                $view.syncMainIfReferences { view in
                    view.transform(
                        BoundInputsView(
                            _GraphValue($content),
                            childID: childID,
                            subgraph: contentSubgraph,
                            inputs: inputs
                        )
                    )
                }
            }
        }
    }
}

// MARK: - ViewFactory

private protocol ViewFactoryProtocol {
    static func makeView(view: AnyAttribute, inputs: _ViewInputs) -> _ViewOutputs
}

private struct ViewFactory<Content>: ViewFactoryProtocol where Content: View {
    static func makeView(view: AnyAttribute, inputs: _ViewInputs) -> _ViewOutputs {
        Content.makeDebuggableView(view: _GraphValue(Attribute(identifier: view)), inputs: inputs)
    }
}

// MARK: - BoundInputsView

/// A view that presents content elsewhere in the hierarchy while keeping it
/// connected to its source.
///
/// For example, a toolbar can display search suggestions that a view declares
/// in another part of the hierarchy. The host merges the source's graph inputs,
/// including its environment and transaction, with its own when it builds the
/// child. The child tracks changes to the source attribute and is removed when
/// the source subgraph becomes invalid.
struct BoundInputsView: PrimitiveView, UnaryView, View {
    private var factory: any ViewFactoryProtocol.Type
    var content: AnyAttribute
    var childID: UniqueID
    var contentSubgraph: Subgraph
    var inputs: _GraphInputs

    /// Binds a child to a source attribute and its graph inputs.
    ///
    /// - Parameters:
    ///   - content: The source attribute that supplies the view.
    ///   - childID: The identity of the hosted child. Keep this ID stable when
    ///     the attribute's value changes. Use a new ID to bind a different
    ///     attribute or replace the source inputs.
    ///   - subgraph: The subgraph that owns the source attribute.
    ///   - inputs: The graph inputs at the point where the content is declared.
    init<V>(
        _ content: _GraphValue<V>,
        childID: UniqueID,
        subgraph: Subgraph,
        inputs: _GraphInputs
    ) where V: View {
        factory = ViewFactory<V>.self
        self.content = content.value.identifier
        self.childID = childID
        contentSubgraph = subgraph
        self.inputs = inputs
    }

    nonisolated static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        let outputs = inputs.makeIndirectOutputs()
        let info = Attribute(Info(view: view.value, inputs: inputs, outputs: outputs, parentSubgraph: .current!))
        outputs.setIndirectDependency(info.identifier)
        return outputs
    }

    private struct Info: StatefulRule, ObservedAttribute, AsyncAttribute {
        @Attribute var view: BoundInputsView
        var inputs: _ViewInputs
        var outputs: _ViewOutputs
        let parentSubgraph: Subgraph
        var lastChildID: UniqueID?
        var lastSubgraph: Subgraph?
        var lastContent = AnyOptionalAttribute()
        var contentObserver: (Subgraph, Int)?

        typealias Value = Void

        mutating func updateValue() {
            let view = view
            guard lastChildID != view.childID else { return }
            eraseItem()
            lastChildID = view.childID
            let source = view.contentSubgraph
            guard source.isValid else { return }

            let child = Subgraph(graph: parentSubgraph.graph)
            parentSubgraph.addChild(child)
            if source !== parentSubgraph {
                source.addSecondaryChild(child)
            }
            child.apply {
                var inputs = inputs
                inputs.copyCaches()
                inputs.base.merge(view.inputs)
                let childOutputs = view.factory.makeView(view: view.content, inputs: inputs)
                outputs.attachIndirectOutputs(to: childOutputs)
            }
            lastSubgraph = child
            lastContent = AnyOptionalAttribute(view.content)
            if source.graph !== child.graph {
                let observer = source.addObserver { [parentSubgraph, attribute] in
                    guard parentSubgraph.isValid else { return }
                    attribute.mutateBody(as: Self.self, invalidating: false) { info in
                        info.contentObserver = nil
                        info.eraseItem()
                    }
                }
                contentObserver = (source, observer)
            }
        }

        private mutating func eraseItem() {
            guard let child = lastSubgraph else { return }
            lastSubgraph = nil
            outputs.detachIndirectOutputs()
            child.willInvalidate(isInserted: true)
            child.invalidate()
            destroy()
        }

        mutating func destroy() {
            if let (source, observer) = contentObserver {
                source.removeObserver(observer)
                contentObserver = nil
            }
            lastContent = AnyOptionalAttribute()
        }
    }
}
