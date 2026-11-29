//
//  MeshGradientTests.swift
//  OpenSwiftUICoreTests

@testable import OpenSwiftUICore
import Testing

struct MeshGradientTests {
    @Test
    @MainActor
    func shapeStyleResolvesMeshAndFallsBackToBackground() throws {
        let mesh = MeshGradient(
            width: 2,
            height: 2,
            points: [[0, 0], [1, 0], [0, 1], [1, 1]],
            colors: [.red, .red, .blue, .blue],
            background: .green,
            colorSpace: .perceptual
        )
        let style: any ShapeStyle = mesh
        let environment = EnvironmentValues()
        var shape = _ShapeStyle_Shape(operation: .resolveStyle(name: .foreground, levels: 0..<1))
        style._apply(to: &shape)

        guard case let .paint(base) = shape.stylePack[.foreground, 0].fill else {
            Issue.record("Expected a mesh paint")
            return
        }
        let paint = try #require(base.as(type: MeshGradient._Paint.self))
        #expect(paint.flags.rawValue == 0x13)
        #expect(paint.isOpaque)
        #expect(!paint.isCALayerCompatible)
        mesh.withResolvedColors(in: environment) { colors in
            #expect(Array(colors) == paint.colors)
        }

        shape = _ShapeStyle_Shape(operation: .fallbackColor(level: 0))
        style._apply(to: &shape)
        guard case let .color(color) = shape.result else {
            Issue.record("Expected the background color")
            return
        }
        #expect(color == .green)
    }

    @Test
    func fillAnimationInterpolatesPositionsAndOpacity() throws {
        let start = MeshGradient._Paint(
            locations: .points([[0, 0], [1, 0]]),
            colors: [.clear, .clear],
            background: .clear,
            width: 2,
            height: 1,
            flags: .smoothsColors
        )
        #expect(start.isClear)
        var end = start
        end.locations = .points([[0, 0], [1, 1]])
        end.colors[1].opacity = 1
        end.background.opacity = 1

        var fill = _ShapeStyle_Pack.Fill.paint(_AnyResolvedPaint(start))
        let endFill = _ShapeStyle_Pack.Fill.paint(_AnyResolvedPaint(end))
        var delta = endFill.animatableData - fill.animatableData
        delta.scale(by: 0.5)
        fill.animatableData += delta

        guard case let .paint(base) = fill else {
            Issue.record("Expected the interpolated mesh paint")
            return
        }
        let paint = try #require(base.as(type: MeshGradient._Paint.self))
        #expect(paint.locations == .points([[0, 0], [1, 0.5]]))
        #expect(paint.colors[1].opacity == 0.5)
        #expect(paint.background.opacity == 0.5)
        #expect(paint.flags == .smoothsColors)
        #expect(!paint.isOpaque)
        #expect(!paint.isClear)
    }

    @Test
    func bezierAnimationPreservesLocationShape() {
        let point = MeshGradient.BezierPoint(
            position: [0, 1],
            leadingControlPoint: [2, 3],
            topControlPoint: [4, 5],
            trailingControlPoint: [6, 7],
            bottomControlPoint: [8, 9]
        )
        var paint = MeshGradient._Paint(
            locations: .bezierPoints([point]), colors: [], background: .clear, width: 1, height: 1, flags: []
        )
        var data = paint.animatableData
        #expect(data.first.elements == [0, 1, 2, 3, 4, 5, 6, 7, 8, 9])

        data.first.elements.removeLast()
        paint.animatableData = data
        #expect(paint.locations == .bezierPoints([point]))

        data.first.elements.append(10)
        paint.animatableData = data
        var expected = point
        expected.bottomControlPoint.y = 10
        #expect(paint.locations == .bezierPoints([expected]))
    }

    @Test(arguments: [ArchivedViewInput.DeploymentVersion.v5, .v6])
    func archiveUsesPaintSupportedByDeploymentVersion(version: ArchivedViewInput.DeploymentVersion) throws {
        let background = Color.Resolved(linearRed: 1, linearGreen: 0, linearBlue: 0, opacity: 1)
        let point = MeshGradient.BezierPoint(
            position: [0, 1],
            leadingControlPoint: [2, 3],
            topControlPoint: [4, 5],
            trailingControlPoint: [6, 7],
            bottomControlPoint: [8, 9]
        )
        let paint = MeshGradient._Paint(
            locations: .bezierPoints([point]),
            colors: [.clear],
            background: background,
            width: 1,
            height: 1,
            flags: .init(rawValue: 0x8000_0003)
        )
        let data = try ProtobufEncoder.encoding { encoder in
            encoder.userInfo[ArchivedViewCore.archiveOptionsKey] = ArchivedViewInput.Value(deploymentVersion: version)
            try CodableResolvedPaint(_AnyResolvedPaint(paint)).encode(to: &encoder)
        }
        var decoder = ProtobufDecoder(data)
        let decoded = try CodableResolvedPaint(from: &decoder)
        if version == .v5 {
            #expect(data.first == 0x0a)
            #expect(decoded.base.as(type: Color.Resolved.self) == background)
        } else {
            #expect(data.first == 0x4a)
            #expect(decoded.base.as(type: MeshGradient._Paint.self) == paint)
        }
    }
}
