//
//  MetalShaderUITests.swift
//  OpenSwiftUIUITests

import Foundation
import SnapshotTesting
import Testing
@testable import TestingHost

@MainActor
@Suite(.snapshots(record: .never, diffTool: diffTool))
struct MetalShaderUITests {
    private static let snapshotSize = CGSize(width: 280, height: 100)

    @Test(
        arguments: [
            (.color, "color"),
            (.distortion, "distortion"),
            (.layer, "layer"),
        ] as [(MetalShaderEffectDemo.Effect, String)],
        [false, true]
    )
    func shaderEffect(
        _ testCase: (MetalShaderEffectDemo.Effect, String),
        usesVisualEffect: Bool
    ) {
        let (effect, name) = testCase
        let path = usesVisualEffect ? "visual" : "view"
        openSwiftUIAssertSnapshot(
            of: MetalShaderEffectDemo(
                effect: effect,
                usesVisualEffect: usesVisualEffect
            ),
            drawHierarchyInKeyWindow: true,
            size: Self.snapshotSize,
            testName: "\(path)_\(name)"
        )
    }

    @Test(arguments: [false, true])
    func disabledShaderEffect(usesVisualEffect: Bool) {
        let path = usesVisualEffect ? "visual" : "view"
        openSwiftUIAssertSnapshot(
            of: MetalShaderEffectDemo(
                effect: .color,
                isEnabled: false,
                usesVisualEffect: usesVisualEffect
            ),
            drawHierarchyInKeyWindow: true,
            size: Self.snapshotSize,
            testName: "\(path)_disabled"
        )
    }

    @Test
    func shapeStyle() {
        openSwiftUIAssertSnapshot(
            of: MetalShaderShapeStyleDemo(),
            drawHierarchyInKeyWindow: true,
            size: Self.snapshotSize
        )
    }

    @Test
    func canvasShading() {
        openSwiftUIAssertSnapshot(
            of: MetalShaderCanvasShadingDemo(),
            drawHierarchyInKeyWindow: true,
            size: Self.snapshotSize
        )
    }

    @Test(
        arguments: [
            (.color, "color"),
            (.distortion, "distortion"),
            (.layer, "layer"),
        ] as [(MetalShaderCanvasFilterDemo.Filter, String)]
    )
    func canvasFilter(_ testCase: (MetalShaderCanvasFilterDemo.Filter, String)) {
        let (filter, name) = testCase
        openSwiftUIAssertSnapshot(
            of: MetalShaderCanvasFilterDemo(filter: filter),
            drawHierarchyInKeyWindow: true,
            size: Self.snapshotSize,
            testName: "canvas_filter_\(name)"
        )
    }
}
