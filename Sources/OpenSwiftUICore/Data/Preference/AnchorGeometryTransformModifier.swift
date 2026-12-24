//
//  AnchorGeometryTransformModifier.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: BD71D9DECDF8EA24E4690188D97B7E65 (SwiftUICore?)

import OpenAttributeGraphShims
import OpenCoreGraphicsShims

// MARK: - View + transformAnchorGeometry

extension View {
    package nonisolated func transformAnchorGeometry<K>(
        key _: K.Type = K.self,
        transform: @escaping (inout K.Value, AnchorGeometry) -> Void
    ) -> some View where K: PreferenceKey {
        modifier(AnchorGeometryTransformModifier<K>(clientTransform: transform))
    }
}

// MARK: - AnchorGeometryTransformModifier

private struct AnchorGeometryTransformModifier<Key>: ViewModifier, MultiViewModifier, PrimitiveViewModifier where Key: PreferenceKey {
    var clientTransform: (inout Key.Value, AnchorGeometry) -> Void

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var outputs = body(_Graph(), inputs)
        if inputs.needsGeometry {
            outputs.preferences.makePreferenceTransformer(
                inputs: inputs.preferences,
                key: Key.self,
                transform: Attribute(
                    AnchorGeometryTransform(
                        modifier: modifier.value,
                        position: inputs.animatedPosition(),
                        size: inputs.animatedCGSize(),
                        transform: inputs.transform
                    )
                )
            )
        }
        return outputs
    }
}

// MARK: - AnchorGeometryTransform

private struct AnchorGeometryTransform<Key>: Rule, AsyncAttribute, CustomStringConvertible where Key: PreferenceKey {
    @Attribute var modifier: AnchorGeometryTransformModifier<Key>
    @Attribute var position: ViewOrigin
    @Attribute var size: CGSize
    @Attribute var transform: ViewTransform

    var value: (inout Key.Value) -> Void {
        let transform = modifier.clientTransform
        return { value in
            let geometry = AnchorGeometry(
                position: $position,
                size: $size,
                transform: $transform
            )
            transform(&value, geometry)
        }
    }

    var description: String {
        "AnchorGeometryTransform: \(Key.readableName)"
    }
}
