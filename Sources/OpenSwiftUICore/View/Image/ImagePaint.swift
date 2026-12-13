//
//  ImagePaint.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

public import Foundation

// MARK: - ShapeStyle + ImagePaint

@available(OpenSwiftUI_v1_0, *)
extension ShapeStyle where Self == ImagePaint {
    /// A shape style that fills a shape by repeating a region of an image.
    ///
    /// For information about how to use shape styles, see ``ShapeStyle``.
    ///
    /// - Parameters:
    ///   - image: The image to be drawn.
    ///   - sourceRect: A unit-space rectangle defining how much of the source
    ///     image to draw. The results are undefined if `sourceRect` selects
    ///     areas outside the `[0, 1]` range in either axis.
    ///   - scale: A scale factor applied to the image during rendering.
    @_alwaysEmitIntoClient
    public static func image(
        _ image: Image,
        sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1),
        scale: CGFloat = 1
    ) -> ImagePaint {
        .init(image: image, sourceRect: sourceRect, scale: scale)
    }
}

// MARK: - ImagePaint

/// A shape style that fills a shape by repeating a region of an image.
///
/// You can also use ``ShapeStyle/image(_:sourceRect:scale:)`` to construct this
/// style.
@available(OpenSwiftUI_v1_0, *)
@frozen
public struct ImagePaint: Paint {
    /// The image to be drawn.
    public var image: Image

    /// A unit-space rectangle defining how much of the source image to draw.
    ///
    /// The results are undefined if this rectangle selects areas outside the
    /// `[0, 1]` range in either axis.
    public var sourceRect: CGRect

    /// A scale factor applied to the image while being drawn.
    public var scale: CGFloat

    /// Creates a shape-filling shape style.
    ///
    /// - Parameters:
    ///   - image: The image to be drawn.
    ///   - sourceRect: A unit-space rectangle defining how much of the source
    ///     image to draw. The results are undefined if `sourceRect` selects
    ///     areas outside the `[0, 1]` range in either axis.
    ///   - scale: A scale factor applied to the image during rendering.
    public init(
        image: Image,
        sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1),
        scale: CGFloat = 1
    ) {
        self.image = image
        self.sourceRect = sourceRect
        self.scale = scale
    }

    package struct _Paint: ResolvedPaint {
        package var image: GraphicsImage

        package var sourceRect: CGRect

        package var scale: CGFloat

        package init(image: GraphicsImage, sourceRect: CGRect, scale: CGFloat) {
            self.image = image
            self.sourceRect = sourceRect
            self.scale = scale
        }

        package static var leafProtobufTag: CodableResolvedPaint.Tag? {
            .image
        }
    }

    package func resolvePaint(in environment: EnvironmentValues) -> ImagePaint._Paint {
        var image = image.resolve(in: ImageResolutionContext(environment: environment)).image
        if image.isTemplate {
            image.maskColor = Color.foreground.resolve(in: environment)
        }
        let size = image.size
        return _Paint(
            image: image,
            sourceRect: sourceRect.scaledBy(x: size.width, y: size.height),
            scale: scale
        )
    }

    func fallbackColor(in environment: EnvironmentValues) -> Color? {
        nil
    }

    @available(*, deprecated, message: "obsolete")
    @_alwaysEmitIntoClient
    nonisolated public static func _makeView<S>(
        view: _GraphValue<_ShapeView<S, ImagePaint>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where S: Shape {
        _ShapeView<S, Self>._makeView(view: view, inputs: inputs)
    }
}

// MARK: - ImagePaint._Paint

@available(OpenSwiftUI_v1_0, *)
extension ImagePaint._Paint {
    package func draw(
        path: Path,
        style: PathDrawingStyle,
        in ctx: GraphicsContext,
        bounds: CGRect?
    ) {
        let origin = (bounds ?? path.boundingRect).origin
        let size = image.size
        let sourceRect = sourceRect.scaledBy(
            x: size.width == 0 ? 1 : 1 / size.width,
            y: size.height == 0 ? 1 : 1 / size.height
        )
        ctx.draw(
            path,
            with: .tiledImage(
                image,
                origin: origin,
                sourceRect: sourceRect,
                scale: scale
            ),
            style: style
        )
    }

    package var isClear: Bool { false }

    package var isOpaque: Bool { false }
}

// MARK: - ImagePaint._Paint + ProtobufMessage

@available(OpenSwiftUI_v1_0, *)
extension ImagePaint._Paint: ProtobufMessage {
    package func encode(to encoder: inout ProtobufEncoder) throws {
        try encoder.messageField(1, image)
        try encoder.messageField(2, sourceRect, defaultValue: .zero)
        encoder.cgFloatField(3, scale)
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        var image: GraphicsImage?
        var sourceRect: CGRect = .zero
        var scale: CGFloat = 1
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1: image = try decoder.messageField(field)
            case 2: sourceRect = try decoder.messageField(field)
            case 3: scale = try decoder.cgFloatField(field)
            default: try decoder.skipField(field)
            }
        }
        guard let image else {
            throw ProtobufDecoder.DecodingError.failed
        }
        self.init(image: image, sourceRect: sourceRect, scale: scale)
    }
}
