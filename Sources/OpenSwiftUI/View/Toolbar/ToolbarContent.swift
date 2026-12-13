//
//  ToolbarContent.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: D85CF067A1CF5CCE6DC4601E2EB15CA3 (SwiftUI)

import COpenSwiftUI
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - ToolbarContent

/// Conforming types represent items that can be placed in various locations
/// in a toolbar.
///
/// A type conforming to this protocol inherits `@preconcurrency @MainActor`
/// isolation from the protocol if the conformance is included in the type's
/// base declaration:
///
///     struct MyCustomType: ToolbarContent {
///         // `@preconcurrency @MainActor` isolation by default
///     }
///
/// Isolation to the main actor is the default, but it's not required. Declare
/// the conformance in an extension to opt out of main actor isolation:
///
///     extension MyCustomType: ToolbarContent {
///         // `nonisolated` by default
///     }
@available(OpenSwiftUI_v2_0, *)
@MainActor
@preconcurrency
public protocol ToolbarContent {
    /// The type of content representing the body of this toolbar content.
    associatedtype Body: ToolbarContent

    /// The composition of content that comprise the toolbar content.
    @ToolbarContentBuilder
    @MainActor
    @preconcurrency
    var body: Body { get }

    @available(OpenSwiftUI_v4_0, *)
    nonisolated static func _makeToolbar(
        content: _GraphValue<Self>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs

    nonisolated static func _makeContent(
        content: _GraphValue<Self>,
        inputs: _GraphInputs,
        resolved: inout _ToolbarItemList
    )
}

// MARK: - CustomizableToolbarContent

/// Conforming types represent items that can be placed in various locations
/// in a customizable toolbar.
@available(OpenSwiftUI_v2_0, *)
public protocol CustomizableToolbarContent: ToolbarContent where Body: CustomizableToolbarContent {}

// MARK: - ToolbarContent Default Implementations

@available(OpenSwiftUI_v2_0, *)
extension ToolbarContent {
    nonisolated public static func _makeContent(
        content: _GraphValue<Self>,
        inputs: _GraphInputs,
        resolved: inout _ToolbarItemList
    ) {
        MainActor.assumeIsolatedIfLinkedOnOrAfter(.v6) {
            let body = _GraphValue(Attribute(Focus(root: content.value, keyPath: \.body)))
            Body._makeContent(content: body, inputs: inputs, resolved: &resolved)
        }
    }
}

@available(OpenSwiftUI_v4_0, *)
extension ToolbarContent {
    nonisolated public static func _makeToolbar(
        content: _GraphValue<Self>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        let fields = DynamicPropertyCache.fields(of: Self.self)
        var inputs = inputs
        let (body, buffer) = makeBody(toolbar: content, inputs: &inputs.base, fields: fields)
        defer {
            buffer?.traceMountedProperties(to: content, fields: fields)
        }
        return Body._makeToolbar(content: body, inputs: inputs)
    }

    nonisolated private static func makeBody(
        toolbar: _GraphValue<Self>,
        inputs: inout _GraphInputs,
        fields: DynamicPropertyCache.Fields
    ) -> (_GraphValue<Body>, _DynamicPropertyBuffer?) {
        if isLinkedOnOrAfter(.v4) {
            precondition(
                Metadata(Self.self).isValueType,
                "toolbar content must be value types: \(Self.self)"
            )
        }
        let accessor = ToolbarContentBodyAccessory<Self>()
        return accessor.makeBody(container: toolbar, inputs: &inputs, fields: fields)
    }
}

// MARK: - PrimitiveToolbarContent

@available(OpenSwiftUI_v2_0, *)
extension Never: ToolbarContent, CustomizableToolbarContent {}

@available(OpenSwiftUI_v2_0, *)
protocol PrimitiveToolbarContent: ToolbarContent {}

@available(OpenSwiftUI_v2_0, *)
extension PrimitiveToolbarContent {
    public var body: Never {
        _openSwiftUIUnreachableCode()
    }
}

// MARK: - _ToolbarInputs

@available(OpenSwiftUI_v4_0, *)
public struct _ToolbarInputs {
    var base: _GraphInputs
    var preferences: PreferencesInputs
    var implicitID: Int
    @Attribute var preferenceBridge: PreferenceBridge
}

@available(*, unavailable)
extension _ToolbarInputs: Sendable {}

// MARK: - _ToolbarOutputs

@available(OpenSwiftUI_v4_0, *)
public struct _ToolbarOutputs {
    var preferences: PreferencesOutputs
    var nextImplicitID: Int
}

@available(*, unavailable)
extension _ToolbarOutputs: Sendable {}

// MARK: - _ToolbarItemList

@available(OpenSwiftUI_v2_0, *)
public struct _ToolbarItemList {
    var inputs: _ToolbarInputs
    var outputs: _ToolbarOutputs
}

@available(*, unavailable)
extension _ToolbarItemList: Sendable {}

// MARK: - ToolbarContentBuilder

/// Constructs a toolbar item set from multi-expression closures.
@available(OpenSwiftUI_v2_0, *)
@resultBuilder
public struct ToolbarContentBuilder {
    @_alwaysEmitIntoClient
    public static func buildExpression<Content>(_ content: Content) -> Content where Content: ToolbarContent {
        content
    }

    public static func buildBlock<Content>(_ content: Content) -> some ToolbarContent where Content: ToolbarContent {
        content
    }

    @_alwaysEmitIntoClient
    public static func buildExpression<Content>(
        _ content: Content
    ) -> Content where Content: CustomizableToolbarContent {
        content
    }

    public static func buildBlock<Content>(
        _ content: Content
    ) -> some CustomizableToolbarContent where Content: CustomizableToolbarContent {
        content
    }

    @available(*, unavailable, message: "this expression does not conform to 'ToolbarContent' or 'CustomizableToolbarContent'")
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public static func buildExpression(_ invalid: Any) -> some CustomizableToolbarContent {
        fatalError()
    }
}

@available(*, unavailable)
extension ToolbarContentBuilder: Sendable {}

// MARK: - ToolbarContentBuilder + TupleToolbarContent

@available(OpenSwiftUI_v2_0, *)
extension ToolbarContentBuilder {
    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1>(
        _ c0: C0,
        _ c1: C1
    ) -> some ToolbarContent
    where C0: ToolbarContent, C1: ToolbarContent {
        TupleToolbarContent<(C0, C1)>((c0, c1))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2
    ) -> some ToolbarContent
    where C0: ToolbarContent, C1: ToolbarContent, C2: ToolbarContent {
        TupleToolbarContent<(C0, C1, C2)>((c0, c1, c2))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3
    ) -> some ToolbarContent
    where C0: ToolbarContent, C1: ToolbarContent, C2: ToolbarContent, C3: ToolbarContent {
        TupleToolbarContent<(C0, C1, C2, C3)>((c0, c1, c2, c3))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4
    ) -> some ToolbarContent
    where C0: ToolbarContent, C1: ToolbarContent, C2: ToolbarContent, C3: ToolbarContent, C4: ToolbarContent {
        TupleToolbarContent<(C0, C1, C2, C3, C4)>((c0, c1, c2, c3, c4))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4,
        _ c5: C5
    ) -> some ToolbarContent
    where
        C0: ToolbarContent,
        C1: ToolbarContent,
        C2: ToolbarContent,
        C3: ToolbarContent,
        C4: ToolbarContent,
        C5: ToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3, C4, C5)>((c0, c1, c2, c3, c4, c5))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4,
        _ c5: C5,
        _ c6: C6
    ) -> some ToolbarContent
    where
        C0: ToolbarContent,
        C1: ToolbarContent,
        C2: ToolbarContent,
        C3: ToolbarContent,
        C4: ToolbarContent,
        C5: ToolbarContent,
        C6: ToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3, C4, C5, C6)>((c0, c1, c2, c3, c4, c5, c6))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4,
        _ c5: C5,
        _ c6: C6,
        _ c7: C7
    ) -> some ToolbarContent
    where
        C0: ToolbarContent,
        C1: ToolbarContent,
        C2: ToolbarContent,
        C3: ToolbarContent,
        C4: ToolbarContent,
        C5: ToolbarContent,
        C6: ToolbarContent,
        C7: ToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3, C4, C5, C6, C7)>((c0, c1, c2, c3, c4, c5, c6, c7))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7, C8>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4,
        _ c5: C5,
        _ c6: C6,
        _ c7: C7,
        _ c8: C8
    ) -> some ToolbarContent
    where
        C0: ToolbarContent,
        C1: ToolbarContent,
        C2: ToolbarContent,
        C3: ToolbarContent,
        C4: ToolbarContent,
        C5: ToolbarContent,
        C6: ToolbarContent,
        C7: ToolbarContent,
        C8: ToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3, C4, C5, C6, C7, C8)>((c0, c1, c2, c3, c4, c5, c6, c7, c8))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7, C8, C9>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4,
        _ c5: C5,
        _ c6: C6,
        _ c7: C7,
        _ c8: C8,
        _ c9: C9
    ) -> some ToolbarContent
    where
        C0: ToolbarContent,
        C1: ToolbarContent,
        C2: ToolbarContent,
        C3: ToolbarContent,
        C4: ToolbarContent,
        C5: ToolbarContent,
        C6: ToolbarContent,
        C7: ToolbarContent,
        C8: ToolbarContent,
        C9: ToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3, C4, C5, C6, C7, C8, C9)>((c0, c1, c2, c3, c4, c5, c6, c7, c8, c9))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1>(
        _ c0: C0,
        _ c1: C1
    ) -> some CustomizableToolbarContent
    where C0: CustomizableToolbarContent, C1: CustomizableToolbarContent {
        TupleToolbarContent<(C0, C1)>((c0, c1))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2
    ) -> some CustomizableToolbarContent
    where C0: CustomizableToolbarContent, C1: CustomizableToolbarContent, C2: CustomizableToolbarContent {
        TupleToolbarContent<(C0, C1, C2)>((c0, c1, c2))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3
    ) -> some CustomizableToolbarContent
    where
        C0: CustomizableToolbarContent,
        C1: CustomizableToolbarContent,
        C2: CustomizableToolbarContent,
        C3: CustomizableToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3)>((c0, c1, c2, c3))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4
    ) -> some CustomizableToolbarContent
    where
        C0: CustomizableToolbarContent,
        C1: CustomizableToolbarContent,
        C2: CustomizableToolbarContent,
        C3: CustomizableToolbarContent,
        C4: CustomizableToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3, C4)>((c0, c1, c2, c3, c4))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4,
        _ c5: C5
    ) -> some CustomizableToolbarContent
    where
        C0: CustomizableToolbarContent,
        C1: CustomizableToolbarContent,
        C2: CustomizableToolbarContent,
        C3: CustomizableToolbarContent,
        C4: CustomizableToolbarContent,
        C5: CustomizableToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3, C4, C5)>((c0, c1, c2, c3, c4, c5))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4,
        _ c5: C5,
        _ c6: C6
    ) -> some CustomizableToolbarContent
    where
        C0: CustomizableToolbarContent,
        C1: CustomizableToolbarContent,
        C2: CustomizableToolbarContent,
        C3: CustomizableToolbarContent,
        C4: CustomizableToolbarContent,
        C5: CustomizableToolbarContent,
        C6: CustomizableToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3, C4, C5, C6)>((c0, c1, c2, c3, c4, c5, c6))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4,
        _ c5: C5,
        _ c6: C6,
        _ c7: C7
    ) -> some CustomizableToolbarContent
    where
        C0: CustomizableToolbarContent,
        C1: CustomizableToolbarContent,
        C2: CustomizableToolbarContent,
        C3: CustomizableToolbarContent,
        C4: CustomizableToolbarContent,
        C5: CustomizableToolbarContent,
        C6: CustomizableToolbarContent,
        C7: CustomizableToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3, C4, C5, C6, C7)>((c0, c1, c2, c3, c4, c5, c6, c7))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7, C8>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4,
        _ c5: C5,
        _ c6: C6,
        _ c7: C7,
        _ c8: C8
    ) -> some CustomizableToolbarContent
    where
        C0: CustomizableToolbarContent,
        C1: CustomizableToolbarContent,
        C2: CustomizableToolbarContent,
        C3: CustomizableToolbarContent,
        C4: CustomizableToolbarContent,
        C5: CustomizableToolbarContent,
        C6: CustomizableToolbarContent,
        C7: CustomizableToolbarContent,
        C8: CustomizableToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3, C4, C5, C6, C7, C8)>((c0, c1, c2, c3, c4, c5, c6, c7, c8))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7, C8, C9>(
        _ c0: C0,
        _ c1: C1,
        _ c2: C2,
        _ c3: C3,
        _ c4: C4,
        _ c5: C5,
        _ c6: C6,
        _ c7: C7,
        _ c8: C8,
        _ c9: C9
    ) -> some CustomizableToolbarContent
    where
        C0: CustomizableToolbarContent,
        C1: CustomizableToolbarContent,
        C2: CustomizableToolbarContent,
        C3: CustomizableToolbarContent,
        C4: CustomizableToolbarContent,
        C5: CustomizableToolbarContent,
        C6: CustomizableToolbarContent,
        C7: CustomizableToolbarContent,
        C8: CustomizableToolbarContent,
        C9: CustomizableToolbarContent
    {
        TupleToolbarContent<(C0, C1, C2, C3, C4, C5, C6, C7, C8, C9)>((c0, c1, c2, c3, c4, c5, c6, c7, c8, c9))
    }
}

// MARK: - ToolbarContentTypeVisitor

protocol ToolbarContentTypeVisitor {
    mutating func visit<Content>(type: Content.Type) where Content: ToolbarContent
}

// MARK: - EmptyToolbarContent

@available(OpenSwiftUI_v2_0, *)
struct EmptyToolbarContent: PrimitiveToolbarContent {
    @available(OpenSwiftUI_v4_0, *)
    nonisolated static func _makeToolbar(
        content: _GraphValue<Self>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        _ToolbarOutputs(preferences: .init(), nextImplicitID: inputs.implicitID)
    }
}

// MARK: - ToolbarContentDescriptor

struct ToolbarContentDescriptor: TupleDescriptor {
    static var typeCache: [ObjectIdentifier: TupleTypeDescription<ToolbarContentDescriptor>] = [:]

    static var descriptor: UnsafeRawPointer {
        _toolbarContentProtocolDescriptor()
    }
}

// MARK: - TypeConformance + ToolbarContentDescriptor

extension TypeConformance where P == ToolbarContentDescriptor {
    func visitType<V>(visitor: UnsafeMutablePointer<V>) where V: ToolbarContentTypeVisitor {
        visitor.pointee.visit(type: unsafeExistentialMetatype((any ToolbarContent.Type).self))
    }
}

// MARK: - ToolbarContentBodyAccessory

private struct ToolbarContentBodyAccessory<Content>: BodyAccessor where Content: ToolbarContent {
    typealias Container = Content
    typealias Body = Content.Body

    func updateBody(of container: Content, changed: Bool) {
        guard changed else { return }
        setBody {
            container.body
        }
    }
}
