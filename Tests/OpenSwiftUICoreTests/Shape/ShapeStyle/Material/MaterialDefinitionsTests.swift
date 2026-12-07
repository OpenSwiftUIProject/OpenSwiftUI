//
//  MaterialDefinitionsTests.swift
//  OpenSwiftUICoreTests

#if os(macOS)
import Foundation
import Numerics
import OpenSwiftUICore
import Testing

struct MaterialDefinitionsTests {
    private struct LayerCollector: MaterialLayerVisitor {
        var layers: [AnyMaterialLayer] = []

        mutating func visit<L>(layer: L) where L: MaterialLayer {
            layers.append(AnyMaterialLayer(
                content: layer.content,
                opacity: layer.opacity,
                blendMode: layer.blendMode
            ))
        }
    }

    @Test
    func resolvesMacMaterialLayersFromBundledDefinitions() {
        var environment = EnvironmentValues()
        environment.colorScheme = .light

        let regular = Material(.regular).resolve(in: environment)
        var regularVisitor = LayerCollector()
        regular.visitLayers(&regularVisitor)
        #expect(regularVisitor.layers.count == 3)
        #expect(regularVisitor.layers[0].blendMode == .normal)
        #expect(regularVisitor.layers[1].blendMode == GraphicsBlendMode(.darken))
        #expect(regularVisitor.layers[2].opacity.isApproximatelyEqual(to: 0.05))

        var increasedContrastEnvironment = environment
        increasedContrastEnvironment._colorSchemeContrast = .increased
        let highContrast = Material(.regular).resolve(in: increasedContrastEnvironment)
        var highContrastVisitor = LayerCollector()
        highContrast.visitLayers(&highContrastVisitor)
        #expect(highContrastVisitor.layers.count == 1)
        #expect(highContrastVisitor.layers[0].opacity == 1)
        #expect(highContrastVisitor.layers[0].blendMode == .normal)
    }
}
#endif
