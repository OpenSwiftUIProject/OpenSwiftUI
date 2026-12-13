//
//  AnchorTransformModifier.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 20D0369F86E898C6A2F4023AD8B598C6 (SwiftUICore)

package import OpenAttributeGraphShims
package import OpenCoreGraphicsShims

// MARK: - View + transformAnchorPreference

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Sets a value for the specified preference key, the value is a
    /// function of the key's current value and a geometry value tied
    /// to the current coordinate space, allowing readers of the value
    /// to convert the geometry to their local coordinates.
    ///
    /// - Parameters:
    ///   - key: the preference key type.
    ///   - value: the geometry value in the current coordinate space.
    ///   - transform: the function to produce the preference value.
    ///
    /// - Returns: a new version of the view that writes the preference.
    @inlinable
    nonisolated public func transformAnchorPreference<A, K>(
        key _: K.Type = K.self,
        value: Anchor<A>.Source,
        transform: @escaping (inout K.Value, Anchor<A>) -> Void
    ) -> some View where K: PreferenceKey {
        modifier(_AnchorTransformModifier<A, K>(anchor: value, transform: transform))
    }

    @_spi(Private)
    @available(OpenSwiftUI_v4_0, *)
    @_alwaysEmitIntoClient
    nonisolated public func transformAnchorPreference<A, K>(
        key: K.Type,
        unanimatedValue value: Anchor<A>.Source,
        transform: @escaping (inout K.Value, Anchor<A>) -> Void
    ) -> some View where K: PreferenceKey {
        modifier(_AnchorTransformModifier2<A, K>(anchor: value, transform: transform))
    }
}

// MARK: - _AnchorTransformModifier

@available(OpenSwiftUI_v1_0, *)
@frozen
public struct _AnchorTransformModifier<AnchorValue, Key>: ViewModifier, MultiViewModifier, PrimitiveViewModifier where Key: PreferenceKey {
    public var anchor: Anchor<AnchorValue>.Source

    public var transform: (inout Key.Value, Anchor<AnchorValue>) -> Void

    public typealias Body = Never

    @inlinable
    nonisolated public init(
        anchor: Anchor<AnchorValue>.Source,
        transform: @escaping (inout Key.Value, Anchor<AnchorValue>) -> Void
    ) {
        self.anchor = anchor
        self.transform = transform
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        makeView(modifier: modifier, inputs: inputs, animated: true, body: body)
    }

    nonisolated static func makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        animated: Bool,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var outputs = body(_Graph(), inputs)
        if inputs.needsGeometry {
            let position = animated ? inputs.animatedPosition() : inputs.position
            let size = animated ? inputs.animatedCGSize() : inputs.size.cgSize
            outputs.preferences.makePreferenceTransformer(
                inputs: inputs.preferences,
                key: Key.self,
                transform: Attribute(
                    AnchorTransform(
                        modifier: modifier.value,
                        position: position,
                        size: size,
                        transform: inputs.transform
                    )
                )
            )
        }
        return outputs
    }
}

@available(*, unavailable)
extension _AnchorTransformModifier: Sendable {}

// MARK: - _AnchorTransformModifier2

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
@frozen
public struct _AnchorTransformModifier2<AnchorValue, Key>: ViewModifier, MultiViewModifier, PrimitiveViewModifier where Key: PreferenceKey {
    @usableFromInline
    var base: _AnchorTransformModifier<AnchorValue, Key>

    public typealias Body = Never

    @_alwaysEmitIntoClient
    nonisolated init(
        anchor: Anchor<AnchorValue>.Source,
        transform: @escaping (inout Key.Value, Anchor<AnchorValue>) -> Void
    ) {
        base = .init(anchor: anchor, transform: transform)
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        _AnchorTransformModifier.makeView(
            modifier: modifier[offset: { .of(&$0.base) }],
            inputs: inputs,
            animated: false,
            body: body
        )
    }
}

@_spi(Private)
@available(*, unavailable)
extension _AnchorTransformModifier2: Sendable {}

// MARK: - AnchorTransform

private struct AnchorTransform<A, B>: Rule, AsyncAttribute, CustomStringConvertible where B: PreferenceKey {
    @Attribute var modifier: _AnchorTransformModifier<A, B>
    @Attribute var position: ViewOrigin
    @Attribute var size: CGSize
    @Attribute var transform: ViewTransform

    var value: (inout B.Value) -> Void {
        let modifier = modifier
        return { value in
            let geometry = AnchorGeometry(
                position: $position,
                size: $size,
                transform: $transform
            )
            let anchor = modifier.anchor.prepare(geometry: geometry)
            modifier.transform(&value, anchor)
        }
    }

    var description: String {
        "AnchorTransform: \(B.readableName)"
    }
}
