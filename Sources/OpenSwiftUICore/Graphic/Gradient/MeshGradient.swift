//
//  MeshGradient.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

package import Foundation
package import OpenRenderBoxShims

// MARK: - MeshGradient

/// A two-dimensional gradient defined by a grid of colored vertices.
///
/// Each vertex has a position and four Bézier control points. The control
/// points define the tangents toward its leading, top, trailing, and bottom
/// neighbors. Vertices at the boundary use only the control points for their
/// existing neighbors. You can supply the control points or let the mesh infer
/// them from neighboring positions.
///
/// The renderer forms Bézier patches between vertices and interpolates the
/// colors across each patch. Use ``smoothsColors`` to control whether color
/// interpolation is cubic or linear.
///
///     MeshGradient(width: 3, height: 3, points: [
///         .init(0, 0), .init(0.5, 0), .init(1, 0),
///         .init(0, 0.5), .init(0.5, 0.5), .init(1, 0.5),
///         .init(0, 1), .init(0.5, 1), .init(1, 1)
///     ], colors: [
///         .red, .purple, .indigo,
///         .orange, .white, .blue,
///         .yellow, .green, .mint
///     ])
@available(OpenSwiftUI_v6_0, *)
nonisolated public struct MeshGradient: UnaryView, Paint, Equatable, Sendable {
    /// The geometry of the vertices in a mesh gradient.
    public enum Locations: Equatable, Sendable {
        /// Vertex positions with control points inferred from their neighbors.
        case points([SIMD2<Float>])

        /// Vertex positions with explicit Bézier control points.
        case bezierPoints([BezierPoint])
    }

    /// The colors of the vertices in a mesh gradient.
    public enum Colors: Equatable, Sendable {
        /// Vertex colors that resolve in the environment.
        case colors([Color])

        /// Vertex colors that have already been resolved to sRGB.
        case resolvedColors([Color.Resolved])
    }

    /// A vertex position and its four surrounding Bézier control points.
    @frozen
    public struct BezierPoint: Equatable, Sendable {
        /// The position of the vertex.
        public var position: SIMD2<Float>

        /// The Bézier control point for the vertex's leading edge.
        public var leadingControlPoint: SIMD2<Float>

        /// The Bézier control point for the vertex's top edge.
        public var topControlPoint: SIMD2<Float>

        /// The Bézier control point for the vertex's trailing edge.
        public var trailingControlPoint: SIMD2<Float>

        /// The Bézier control point for the vertex's bottom edge.
        public var bottomControlPoint: SIMD2<Float>

        /// Creates a vertex with explicit Bézier control points.
        ///
        /// - Parameters:
        ///   - position: The position of the vertex in the gradient's
        ///     coordinate space.
        ///   - leadingControlPoint: The control point for the leading edge.
        ///   - topControlPoint: The control point for the top edge.
        ///   - trailingControlPoint: The control point for the trailing edge.
        ///   - bottomControlPoint: The control point for the bottom edge.
        @_alwaysEmitIntoClient
        public init(position: SIMD2<Float>, leadingControlPoint: SIMD2<Float>, topControlPoint: SIMD2<Float>,
                    trailingControlPoint: SIMD2<Float>, bottomControlPoint: SIMD2<Float>) {
            self.position = position
            self.leadingControlPoint = leadingControlPoint
            self.topControlPoint = topControlPoint
            self.trailingControlPoint = trailingControlPoint
            self.bottomControlPoint = bottomControlPoint
        }
    }

    /// The number of vertices per row.
    public var width: Int

    /// The number of vertices per column.
    public var height: Int

    /// The vertex locations. The array must contain `width * height` elements.
    public var locations: Locations

    /// The vertex colors. The array must contain `width * height` elements.
    public var colors: Colors

    /// The color that fills the area outside the mesh.
    public var background: Color

    /// Whether to use cubic interpolation for the vertex colors.
    public var smoothsColors: Bool

    /// The color space in which to interpolate vertex colors.
    public var colorSpace: Gradient.ColorSpace

    /// Creates a mesh gradient from a grid of colored vertices.
    ///
    /// - Parameters:
    ///   - width: The number of vertices per row.
    ///   - height: The number of vertices per column.
    ///   - locations: The `width * height` vertex locations.
    ///   - colors: The `width * height` vertex colors.
    ///   - background: The color that fills the area outside the mesh.
    ///   - smoothsColors: Whether to use cubic interpolation for vertex colors.
    ///   - colorSpace: The color space in which to interpolate vertex colors.
    public init(
        width: Int,
        height: Int,
        locations: Locations,
        colors: Colors,
        background: Color = .clear,
        smoothsColors: Bool = true,
        colorSpace: Gradient.ColorSpace = .device
    ) {
        self.width = width
        self.height = height
        self.locations = locations
        self.colors = colors
        self.background = background
        self.smoothsColors = smoothsColors
        self.colorSpace = colorSpace
    }

    /// Creates a mesh gradient with control points inferred from vertex positions.
    ///
    /// - Parameters:
    ///   - width: The number of vertices per row.
    ///   - height: The number of vertices per column.
    ///   - points: The `width * height` vertex positions.
    ///   - colors: The `width * height` vertex colors.
    ///   - background: The color that fills the area outside the mesh.
    ///   - smoothsColors: Whether to use cubic interpolation for vertex colors.
    ///   - colorSpace: The color space in which to interpolate vertex colors.
    @_alwaysEmitIntoClient
    public init(
        width: Int,
        height: Int,
        points: [SIMD2<Float>],
        colors: [Color],
        background: Color = .clear,
        smoothsColors: Bool = true,
        colorSpace: Gradient.ColorSpace = .device
    ) {
        self.init(
            width: width,
            height: height,
            locations: .points(points),
            colors: .colors(colors),
            background: background,
            smoothsColors: smoothsColors,
            colorSpace: colorSpace
        )
    }

    /// Creates a mesh gradient with inferred control points and resolved sRGB
    /// colors.
    ///
    /// - Parameters:
    ///   - width: The number of vertices per row.
    ///   - height: The number of vertices per column.
    ///   - points: The `width * height` vertex positions.
    ///   - resolvedColors: The `width * height` resolved vertex colors.
    ///   - background: The color that fills the area outside the mesh.
    ///   - smoothsColors: Whether to use cubic interpolation for vertex colors.
    ///   - colorSpace: The color space in which to interpolate vertex colors.
    @_alwaysEmitIntoClient
    public init(
        width: Int,
        height: Int,
        points: [SIMD2<Float>],
        resolvedColors: [Color.Resolved],
        background: Color = .clear,
        smoothsColors: Bool = true,
        colorSpace: Gradient.ColorSpace = .device
    ) {
        self.init(
            width: width,
            height: height,
            locations: .points(points),
            colors: .resolvedColors(resolvedColors),
            background: background,
            smoothsColors: smoothsColors,
            colorSpace: colorSpace
        )
    }

    /// Creates a mesh gradient with explicit Bézier control points.
    ///
    /// - Parameters:
    ///   - width: The number of vertices per row.
    ///   - height: The number of vertices per column.
    ///   - bezierPoints: The `width * height` vertices with their control points.
    ///   - colors: The `width * height` vertex colors.
    ///   - background: The color that fills the area outside the mesh.
    ///   - smoothsColors: Whether to use cubic interpolation for vertex colors.
    ///   - colorSpace: The color space in which to interpolate vertex colors.
    @_alwaysEmitIntoClient
    public init(
        width: Int,
        height: Int,
        bezierPoints: [BezierPoint],
        colors: [Color],
        background: Color = .clear,
        smoothsColors: Bool = true,
        colorSpace: Gradient.ColorSpace = .device
    ) {
        self.init(
            width: width,
            height: height,
            locations: .bezierPoints(bezierPoints),
            colors: .colors(colors),
            background: background,
            smoothsColors: smoothsColors,
            colorSpace: colorSpace
        )
    }

    /// Creates a mesh gradient with explicit Bézier control points and resolved
    /// sRGB colors.
    ///
    /// - Parameters:
    ///   - width: The number of vertices per row.
    ///   - height: The number of vertices per column.
    ///   - bezierPoints: The `width * height` vertices with their control points.
    ///   - resolvedColors: The `width * height` resolved vertex colors.
    ///   - background: The color that fills the area outside the mesh.
    ///   - smoothsColors: Whether to use cubic interpolation for vertex colors.
    ///   - colorSpace: The color space in which to interpolate vertex colors.
    @_alwaysEmitIntoClient
    public init(
        width: Int,
        height: Int,
        bezierPoints: [BezierPoint],
        resolvedColors: [Color.Resolved],
        background: Color = .clear,
        smoothsColors: Bool = true,
        colorSpace: Gradient.ColorSpace = .device
    ) {
        self.init(
            width: width,
            height: height,
            locations: .bezierPoints(bezierPoints),
            colors: .resolvedColors(resolvedColors),
            background: background,
            smoothsColors: smoothsColors,
            colorSpace: colorSpace
        )
    }

    package struct _Paint {
        package var locations: Locations
        package var colors: [Color.Resolved]
        package var background: Color.Resolved
        package var width: Int
        package var height: Int
        package var flags: ORBMeshGradientFlags

        package init(
            locations: Locations,
            colors: [Color.Resolved],
            background: Color.Resolved,
            width: Int,
            height: Int,
            flags: ORBMeshGradientFlags
        ) {
            self.locations = locations
            self.colors = colors
            self.background = background
            self.width = width
            self.height = height
            self.flags = flags
        }
    }

    package func resolvePaint(in environment: EnvironmentValues) -> _Paint {
        let count = width * height
        let resolvedColors: [Color.Resolved]
        switch colors {
        case let .colors(colors):
            var resolved = Array(repeating: Color.Resolved.clear, count: count)
            resolved.withUnsafeMutableBufferPointer { buffer in
                for (index, color) in colors.prefix(count).enumerated() {
                    buffer[index] = color.resolve(in: environment)
                }
            }
            resolvedColors = resolved
        case let .resolvedColors(colors):
            resolvedColors = colors
        }
        let resolvedBackground = background.resolve(in: environment)
        var flags: ORBMeshGradientFlags
        switch colorSpace.base {
        case .device: flags = []
        case .linear: flags = .linearColor
        case .perceptual: flags = .perceptualColor
        }
        if smoothsColors {
            flags.insert(.smoothsColors)
        }
        return _Paint(
            locations: locations,
            colors: resolvedColors,
            background: resolvedBackground,
            width: width,
            height: height,
            flags: flags
        )
    }

    package func withResolvedColors(
        in environment: EnvironmentValues,
        _ body: (UnsafeBufferPointer<Color.Resolved>) -> Void
    ) {
        switch colors {
        case let .colors(colors):
            let count = width * height
            withUnsafeTemporaryAllocation(of: Color.Resolved.self, capacity: count) { buffer in
                for (index, color) in colors.prefix(count).enumerated() {
                    buffer[index] = color.resolve(in: environment)
                }
                body(UnsafeBufferPointer(buffer))
            }
        case let .resolvedColors(colors):
            colors.withUnsafeBufferPointer(body)
        }
    }

    package func fallbackColor(in environment: EnvironmentValues) -> Color? {
        background
    }
}

// MARK: - MeshGradient._Paint

extension MeshGradient._Paint: ResolvedPaint {
    package func draw(path: Path, style: PathDrawingStyle, in context: GraphicsContext, bounds: CGRect?) {
        context.draw(path, with: .meshGradient(self, bounds ?? path.boundingRect), style: style)
    }

    package var isClear: Bool {
        background.opacity == 0 && colors.allSatisfy { $0.opacity == 0 }
    }

    package var isOpaque: Bool {
        background.opacity == 1 && colors.allSatisfy { $0.opacity == 1 }
    }

    package var isCALayerCompatible: Bool { false }

    package typealias AnimatableData = AnimatablePair<
        AnimatableArray<Float>,
        AnimatablePair<AnimatableArray<Color.Resolved.AnimatableData>, Color.Resolved.AnimatableData>
    >

    package var animatableData: AnimatableData {
        get { AnimatablePair(locations.animatableData, AnimatablePair(colors.animatableData, background.animatableData)) }
        set {
            colors.animatableData = newValue.second.first
            locations.animatableData = newValue.first
            background.animatableData = newValue.second.second
        }
    }

    package static var leafProtobufTag: CodableResolvedPaint.Tag? { .meshGradient }
}

// MARK: - MeshGradient._Paint + ProtobufMessage

extension MeshGradient._Paint: ProtobufMessage {
    package func encodePaint(to encoder: inout ProtobufEncoder) throws {
        if encoder.archiveOptions.deploymentVersion < .v6 {
            try encoder.messageField(CodableResolvedPaint.Tag.color, background)
        } else {
            try encoder.messageField(CodableResolvedPaint.Tag.meshGradient, self)
        }
    }

    package func encode(to encoder: inout ProtobufEncoder) throws {
        try encoder.messageField(1, locations)
        for color in colors {
            try encoder.messageField(2, color)
        }
        try encoder.messageField(3, background, defaultValue: .clear)
        if width > 0 {
            encoder.uintField(4, UInt(width))
        }
        if height > 0 {
            encoder.uintField(5, UInt(height))
        }
        encoder.uintField(6, UInt(flags.rawValue))
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        self.init(locations: .points([]), colors: [], background: .clear, width: 0, height: 0, flags: [])
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                locations = try decoder.messageField(field)
            case 2:
                colors.append(try decoder.messageField(field))
            case 3:
                background = try decoder.messageField(field)
            case 4:
                if let value = Int(exactly: try decoder.uintField(field)) {
                    width = value
                }
            case 5:
                if let value = Int(exactly: try decoder.uintField(field)) {
                    height = value
                }
            case 6:
                flags = .init(rawValue: try decoder.uint32Field(field))
            default:
                try decoder.skipField(field)
            }
        }
    }
}

// MARK: - MeshGradient.Locations

extension MeshGradient.Locations {
    fileprivate var animatableData: AnimatableArray<Float> {
        get {
            var values: [Float] = []
            switch self {
            case let .points(points):
                values.reserveCapacity(points.count * 2)
                for point in points {
                    values.append(point.x)
                    values.append(point.y)
                }
            case let .bezierPoints(points):
                values.reserveCapacity(points.count * 10)
                for point in points {
                    values.append(point.position.x)
                    values.append(point.position.y)
                    values.append(point.leadingControlPoint.x)
                    values.append(point.leadingControlPoint.y)
                    values.append(point.topControlPoint.x)
                    values.append(point.topControlPoint.y)
                    values.append(point.trailingControlPoint.x)
                    values.append(point.trailingControlPoint.y)
                    values.append(point.bottomControlPoint.x)
                    values.append(point.bottomControlPoint.y)
                }
            }
            return AnimatableArray(values)
        }
        set {
            let values = newValue.elements
            switch self {
            case var .points(points):
                guard values.count == points.count * 2 else { return }
                for index in points.indices {
                    points[index].x = values[index * 2]
                    points[index].y = values[index * 2 + 1]
                }
                self = .points(points)
            case var .bezierPoints(points):
                guard values.count == points.count * 10 else { return }
                for index in points.indices {
                    let offset = index * 10
                    points[index].position.x = values[offset]
                    points[index].position.y = values[offset + 1]
                    points[index].leadingControlPoint.x = values[offset + 2]
                    points[index].leadingControlPoint.y = values[offset + 3]
                    points[index].topControlPoint.x = values[offset + 4]
                    points[index].topControlPoint.y = values[offset + 5]
                    points[index].trailingControlPoint.x = values[offset + 6]
                    points[index].trailingControlPoint.y = values[offset + 7]
                    points[index].bottomControlPoint.x = values[offset + 8]
                    points[index].bottomControlPoint.y = values[offset + 9]
                }
                self = .bezierPoints(points)
            }
        }
    }
}

// MARK: - MeshGradient.Locations + ProtobufMessage

extension MeshGradient.Locations: ProtobufMessage {
    package func encode(to encoder: inout ProtobufEncoder) throws {
        switch self {
        case let .points(points):
            for point in points {
                encoder.messageField(1) { encoder in
                    encoder.floatField(1, point.x)
                    encoder.floatField(2, point.y)
                }
            }
        case let .bezierPoints(points):
            for point in points {
                encoder.messageField(2) { encoder in
                    withUnsafePointer(to: point) { pointer in
                        let components = UnsafeRawPointer(pointer).assumingMemoryBound(to: Float.self)
                        for index in 0 ..< 10 {
                            encoder.floatField(UInt(index + 1), components[index])
                        }
                    }
                }
            }
        }
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        var points: [SIMD2<Float>] = []
        var bezierPoints: [MeshGradient.BezierPoint] = []
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                let point: SIMD2<Float> = try decoder.messageField(field) { decoder in
                    var point = SIMD2<Float>.zero
                    while let field = try decoder.nextField() {
                        switch field.tag {
                        case 1: point.x = try decoder.floatField(field)
                        case 2: point.y = try decoder.floatField(field)
                        default: try decoder.skipField(field)
                        }
                    }
                    return point
                }
                points.append(point)
            case 2:
                let point: MeshGradient.BezierPoint = try decoder.messageField(field) { decoder in
                    var point = MeshGradient.BezierPoint(
                        position: .zero,
                        leadingControlPoint: .zero,
                        topControlPoint: .zero,
                        trailingControlPoint: .zero,
                        bottomControlPoint: .zero
                    )
                    try withUnsafeMutablePointer(to: &point) { pointer in
                        let components = UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: Float.self)
                        while let field = try decoder.nextField() {
                            switch field.tag {
                            case 1 ... 10: components[Int(field.tag) - 1] = try decoder.floatField(field)
                            default: try decoder.skipField(field)
                            }
                        }
                    }
                    return point
                }
                bezierPoints.append(point)
            default:
                try decoder.skipField(field)
            }
        }
        self = bezierPoints.isEmpty ? .points(points) : .bezierPoints(bezierPoints)
    }
}
