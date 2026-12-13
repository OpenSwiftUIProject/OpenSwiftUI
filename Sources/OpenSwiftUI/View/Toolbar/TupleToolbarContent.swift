//
//  TupleToolbarContent.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: D57D00FACFA4354EC6F97E9A77EB866E (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - Group + ToolbarContent

@available(OpenSwiftUI_v2_0, *)
extension Group: PrimitiveToolbarContent, ToolbarContent where Content: ToolbarContent {
    /// Creates a group of toolbar content instances.
    ///
    /// - Parameter content: A ``OpenSwiftUI/ToolbarContentBuilder`` that produces
    /// the toolbar content instances to group.
    nonisolated public init(@ToolbarContentBuilder content: () -> Content) {
        self = Self._make(content: content())
    }

    @available(OpenSwiftUI_v4_0, *)
    nonisolated public static func _makeToolbar(
        content: _GraphValue<Self>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        Content._makeToolbar(
            content: content[offset: { .of(&$0.content) }],
            inputs: inputs
        )
    }

    nonisolated public static func _makeContent(
        content: _GraphValue<Self>,
        inputs: _GraphInputs,
        resolved: inout _ToolbarItemList
    ) {
        Content._makeContent(
            content: content[offset: { .of(&$0.content) }],
            inputs: inputs,
            resolved: &resolved
        )
    }
}

@available(OpenSwiftUI_v2_0, *)
extension Group: CustomizableToolbarContent where Content: CustomizableToolbarContent {
    /// Creates a group of customizable toolbar content instances.
    ///
    /// - Parameter content: A ``OpenSwiftUI/ToolbarContentBuilder`` that produces
    /// the customizable toolbar content instances to group.
    public init(@ToolbarContentBuilder content: () -> Content) {
        self = Self._make(content: content())
    }
}

// MARK: - TupleToolbarContent

@available(OpenSwiftUI_v2_0, *)
@usableFromInline
struct TupleToolbarContent<T> {
    var value: T

    @usableFromInline
    init(_ value: T) {
        self.value = value
    }
}

@available(OpenSwiftUI_v2_0, *)
extension TupleToolbarContent: CustomizableToolbarContent {
    @usableFromInline
    var body: Never {
        return _openSwiftUIUnreachableCode()
    }

    @available(OpenSwiftUI_v4_0, *)
    @usableFromInline
    nonisolated static func _makeToolbar(
        content: _GraphValue<TupleToolbarContent<T>>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        let tupleType = TupleType(T.self)
        let description = ToolbarContentDescriptor.tupleDescription(tupleType)
        var makeList = Visitor(content: content, inputs: inputs)
        for (index, conformance) in description.contentTypes {
            makeList.offset = tupleType.elementOffset(at: index)
            conformance.visitType(visitor: &makeList)
        }
        var combiner = MultiPreferenceCombinerVisitor(
            outputs: makeList.outputs.map(\.preferences),
            result: .init()
        )
        for key in inputs.preferences.keys {
            key.visitKey(&combiner)
        }
        return _ToolbarOutputs(
            preferences: combiner.result,
            nextImplicitID: makeList.outputs.first?.nextImplicitID ?? inputs.implicitID
        )
    }

    @usableFromInline
    nonisolated static func _makeContent(
        content: _GraphValue<TupleToolbarContent<T>>,
        inputs: _GraphInputs,
        resolved: inout _ToolbarItemList
    ) {
        _openSwiftUIEmptyStub()
    }

    private struct Visitor: ToolbarContentTypeVisitor {
        var content: _GraphValue<TupleToolbarContent<T>>
        var inputs: _ToolbarInputs
        var offset: Int = 0
        var indexOffset: Int = 0
        var outputs: [_ToolbarOutputs] = []

        init(content: _GraphValue<TupleToolbarContent<T>>, inputs: _ToolbarInputs) {
            self.content = content
            self.inputs = inputs
        }

        mutating func visit<Content>(type: Content.Type) where Content: ToolbarContent {
            var childInputs = inputs
            childInputs.implicitID += indexOffset
            let output = Content._makeToolbar(
                content: _GraphValue(content.value.unsafeOffset(at: offset, as: Content.self)),
                inputs: childInputs
            )
            indexOffset &+= output.nextImplicitID
            outputs.append(output)
        }
    }
}

@available(*, unavailable)
extension TupleToolbarContent: Sendable {}
