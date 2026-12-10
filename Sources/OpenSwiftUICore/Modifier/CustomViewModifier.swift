//
//  CustomViewModifier.swift
//  OpenSwiftUICore
//
//  Audited for 6.0.87
//  Status: Complete
//  ID: 0EAFD5A78D9C0B607C3C0964CF3A3038 (SwiftUI)
//  ID: 2BA0A33A15B7F322F46AFB9D0D1A262D (SwiftUICore)

package import OpenAttributeGraphShims

// MARK: - _ViewModifier_Content

@available(OpenSwiftUI_v1_0, *)
public struct _ViewModifier_Content<Modifier>: PrimitiveView where Modifier: ViewModifier {
    fileprivate let bindingID: UniqueID

    nonisolated public static func _makeView(
        view: _GraphValue<Self>,
        inputs: _ViewInputs
    ) -> _ViewOutputs {
        if inputs.base.isModifierBodyShadowed(Self.self) {
            return makeDynamicView(metadata: (), view: view, inputs: inputs)
        }
        return providerMakeView(inputs: inputs)
    }

    nonisolated public static func _makeViewList(
        view: _GraphValue<Self>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs {
        if inputs.base.isModifierBodyShadowed(Self.self) {
            return makeDynamicViewList(metadata: (), view: view, inputs: inputs)
        }
        return providerMakeViewList(inputs: inputs)
    }

    @available(OpenSwiftUI_v2_0, *)
    nonisolated public static func _viewListCount(
        inputs: _ViewListCountInputs,
        body: (_ViewListCountInputs) -> Int?
    ) -> Int? {
        nil
    }

    @available(OpenSwiftUI_v2_0, *)
    @_alwaysEmitIntoClient
    nonisolated public static func _viewListCount(inputs: _ViewListCountInputs) -> Int? {
        _viewListCount(inputs: inputs) { _ in nil }
    }
}

extension _ViewModifier_Content: DynamicView {
    package static var canTransition: Bool { false }

    package func childInfo(metadata: ()) -> (any Any.Type, UniqueID?) {
        (Self.self, bindingID)
    }

    package func makeChildView(metadata: (), view: Attribute<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        Self.providerMakeView(inputs: inputs, bindingID: bindingID)
    }

    package func makeChildViewList(metadata: (), view: Attribute<Self>, inputs: _ViewListInputs) -> _ViewListOutputs {
        Self.providerMakeViewList(inputs: inputs, bindingID: bindingID)
    }
}

// MARK: - PlaceholderContentView

/// A placeholder used to construct an inline modifier, transition, or other
/// helper type.
///
/// You don't use this type directly. Instead OpenSwiftUI creates this type on
/// your behalf.
@available(OpenSwiftUI_v5_0, *)
public struct PlaceholderContentView<Value>: View {
    package init() {}

    nonisolated public static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        providerMakeView(inputs: inputs)
    }

    nonisolated public static func _makeViewList(view: _GraphValue<Self>, inputs: _ViewListInputs) -> _ViewListOutputs {
        providerMakeViewList(inputs: inputs)
    }

    nonisolated public static func _viewListCount(inputs: _ViewListCountInputs) -> Int? {
        #if OPENSWIFTUI_SUPPORT_2025_API
        // TODO: inputs.cachedViewListCount(type: Self.self)
        return nil
        #else
        providerViewListCount(inputs: inputs)
        #endif
    }

    public typealias Body = Never
}

@available(*, unavailable)
extension PlaceholderContentView: Sendable {}

extension _ViewInputs {
    package mutating func pushModifierBody<Token>(_ type: Token.Type, body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs) {
        append(BodyInputElement.view(body), to: BodyInput<Token>.self)
    }
}
extension _ViewListInputs {
    package mutating func pushModifierBody<Token>(_ type: Token.Type, body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs) {
        base.append(BodyInputElement.list(body), to: BodyInput<Token>.self)
    }
}

@available(*, unavailable)
extension _ViewModifier_Content: Sendable {}

// MARK: - ViewModifier + Extension

@available(OpenSwiftUI_v1_0, *)
extension ViewModifier {
    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        makeView(modifier: modifier, inputs: inputs, body: body)
    }

    nonisolated public static func _makeViewList(
        modifier: _GraphValue<Self>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        makeViewList(modifier: modifier, inputs: inputs, body: body)
    }

    @available(OpenSwiftUI_v2_0, *)
    nonisolated public static func _viewListCount(
        inputs: _ViewListCountInputs,
        body: (_ViewListCountInputs) -> Int?
    ) -> Int? {
        viewListCount(inputs: inputs, body: body)
    }

    nonisolated package static func makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        let fields = DynamicPropertyCache.fields(of: Self.self)
        var inputs = inputs
        let (view, buffer, bindingID) = makeBody(modifier: modifier, inputs: &inputs.base, fields: fields)
        inputs.append(.view(body, bindingID: bindingID), to: BodyInput<Content>.self)
        let outputs = Body.makeDebuggableView(view: view, inputs: inputs)
        if let buffer {
            buffer.traceMountedProperties(to: modifier, fields: fields)
        }
        return outputs
    }
    
    nonisolated package static func makeViewList(
        modifier: _GraphValue<Self>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        let fields = DynamicPropertyCache.fields(of: Self.self)
        var inputs = inputs
        let (view, buffer, bindingID) = makeBody(modifier: modifier, inputs: &inputs.base, fields: fields)
        inputs.base.append(.list(body, bindingID: bindingID), to: BodyInput<Content>.self)
        let outputs = Body.makeDebuggableViewList(view: view, inputs: inputs)
        if let buffer {
            buffer.traceMountedProperties(to: modifier, fields: fields)
        }
        return outputs
    }
    
    nonisolated package static func viewListCount(
        inputs: _ViewListCountInputs,
        body: (_ViewListCountInputs) -> Int?
    ) -> Int? {
        withoutActuallyEscaping(body) { escapingBody in
            var inputs = inputs
            inputs.append(escapingBody, to: BodyCountInput<Self>.self)
            return Body._viewListCount(inputs: inputs)
        }
    }
    
    nonisolated private static func makeBody(
        modifier: _GraphValue<Self>,
        inputs: inout _GraphInputs,
        fields: DynamicPropertyCache.Fields
    ) -> (_GraphValue<Body>, _DynamicPropertyBuffer?, UniqueID) {
        precondition(
            Metadata(Self.self).isValueType,
            "view modifiers must be value types: \(Self.self)"
        )
        let bindingID = inputs[Semantics.ViewModifierContentKeepsBinding.self] ? UniqueID() : .invalid
        let accessor = ModifierBodyAccessor<Self>(bindingID: bindingID)
        let (body, buffer) = accessor.makeBody(container: modifier, inputs: &inputs, fields: fields)
        return (body, buffer, bindingID)
    }
}

// MARK: - ViewModifierContentProvider

private protocol ViewModifierContentProvider: PrimitiveView {}

extension _ViewModifier_Content: ViewModifierContentProvider {}
extension PlaceholderContentView: ViewModifierContentProvider {}

extension ViewModifierContentProvider {
    nonisolated fileprivate static func providerMakeView(
        inputs: _ViewInputs,
        bindingID: UniqueID = .invalid
    ) -> _ViewOutputs {
        let graphInputs = inputs.base
        var inputs = inputs
        guard let body = inputs.base.popModifierBody(Self.self, bindingID: bindingID) else {
            return _ViewOutputs()
        }
        switch body {
        case let .view(makeViewBody, _):
            return makeViewBody(_Graph(), inputs)
        case let .list(makeViewListBody, _):
            return .multiView(inputs: inputs) {
                makeViewListBody($0, .init($1.base, options: graphInputs.viewListOptions))
            }
        }
    }

    nonisolated fileprivate static func providerMakeViewList(
        inputs: _ViewListInputs,
        bindingID: UniqueID = .invalid
    ) -> _ViewListOutputs {
        var inputs = inputs
        guard let body = inputs.base.popModifierBody(Self.self, bindingID: bindingID) else {
            return .emptyViewList(inputs: inputs)
        }
        switch body {
        case let .view(makeViewBody, _):
            return .unaryViewList(
                viewType: Self.self,
                inputs: inputs
            ) {
                makeViewBody(_Graph(), $0)
            }
        case let .list(makeViewListBody, _):
            return makeViewListBody(_Graph(), inputs)
        }
    }

    #if !OPENSWIFTUI_SUPPORT_2025_API
    nonisolated fileprivate static func providerViewListCount(
        inputs: _ViewListCountInputs
    ) -> Int? {
        var inputs = inputs
        guard let input = inputs.popLast(BodyCountInput<Self>.self) else {
            return 0
        }
        guard !inputs.customModifierTypes.contains(ObjectIdentifier(Self.self)) else {
            return nil
        }
        inputs.customModifierTypes.append(ObjectIdentifier(Self.self))
        return input(inputs)
    }
    #endif
}

extension _GraphInputs {
    fileprivate func isModifierBodyShadowed<Token>(_: Token.Type) -> Bool {
        guard case let .node(body, rest) = self[BodyInput<Token>.self] else {
            return false
        }
        return body.bindingID != .invalid && !rest.isEmpty
    }

    fileprivate mutating func popModifierBody<Token>(_: Token.Type, bindingID: UniqueID) -> BodyInputElement? {
        let key = BodyInput<Token>.self
        guard bindingID != .invalid else {
            return popLast(key)
        }
        var stack = self[key]
        while let body = stack.pop() {
            if body.bindingID == bindingID {
                // Run the content builder with the remaining bindings from its original scope.
                self[key] = stack
                return body
            }
        }
        return nil
    }

    @inline(__always)
    var containsNonEmptyBodyStack: Bool {
        var set: Set<Metadata> = []
        let descriptor = Metadata(BodyInput<Void>.self).nominalDescriptor
        var isEmptyStack = true
        if let elements = customInputs.elements {
            return elements.forEach(
                filter: .init()
            ) { element, stop in
                let element = element.takeUnretainedValue()
                let type = Metadata(element.keyType)
                guard type.nominalDescriptor == descriptor else {
                    return
                }
                let _ = set.insert(type)
                let value = element.value(as: Stack<BodyInputElement>.self)
                isEmptyStack = value.isEmpty
                guard isEmptyStack else {
                    ReuseTrace.traceReusePreventedFailure(element.keyType)
                    Log.graphReuse("Input \(element.keyType) is preventing reuse")
                    stop = true
                    return
                }
            }
        }
        return !isEmptyStack
    }
}

// MARK: - BodyInput

private struct BodyInput<V>: ViewInput {
    static var defaultValue: Stack<BodyInputElement> { Stack() }
}

// MARK: - BodyInputElement

private enum BodyInputElement: GraphReusable, Equatable {
    typealias MakeViewBody = (_Graph, _ViewInputs) -> _ViewOutputs
    typealias MakeViewListBody = (_Graph, _ViewListInputs) -> _ViewListOutputs

    case view(MakeViewBody, bindingID: UniqueID = .invalid)
    case list(MakeViewListBody, bindingID: UniqueID = .invalid)

    var bindingID: UniqueID {
        switch self {
        case let .view(_, id), let .list(_, id): id
        }
    }

    static var isTriviallyReusable: Bool { false }

    func makeReusable(indirectMap: IndirectAttributeMap) {
        return
    }

    func tryToReuse(by other: BodyInputElement, indirectMap: IndirectAttributeMap, testOnly: Bool) -> Bool {
        guard bindingID == other.bindingID else {
            return false
        }
        switch (self, other) {
        case let (.view(body, _), .view(otherBody, _)):
            return _SemanticFeature_v5.isEnabled || compareValues(body, otherBody)
        case let (.list(body, _), .list(otherBody, _)):
            return _SemanticFeature_v5.isEnabled || compareValues(body, otherBody)
        default:
            ReuseTrace.traceReuseInternalFailure()
            return false
        }
    }

    static func == (lhs: BodyInputElement, rhs: BodyInputElement) -> Bool {
        guard lhs.bindingID == rhs.bindingID else {
            return false
        }
        return switch (lhs, rhs) {
        case let (.view(lhsBody, _), .view(rhsBody, _)):
            compareValues(lhsBody, rhsBody)
        case let (.list(lhsBody, _), .list(rhsBody, _)):
            compareValues(lhsBody, rhsBody)
        default:
            false
        }
    }
}

// MARK: - BodyCountInput

private struct BodyCountInput<V>: ViewInput {
    static var defaultValue: Stack<(_ViewListCountInputs) -> Int?> { .init() }
}

// MARK: - ModifierBodyAccessor

private struct ModifierBodyAccessor<Modifier>: BodyAccessor where Modifier: ViewModifier {
    typealias Container = Modifier

    typealias Body = Modifier.Body

    let bindingID: UniqueID

    func updateBody(of container: Container, changed: Bool) {
        guard changed else {
            return
        }
        setBody {
            container.body(content: .init(bindingID: bindingID))
        }
    }
}
