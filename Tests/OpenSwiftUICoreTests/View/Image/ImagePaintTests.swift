//
//  ImagePaintTests.swift
//  OpenSwiftUICoreTests

import Foundation
@testable import OpenSwiftUICore
import Testing

private struct StubImageProvider: ImageProvider {
    var graphicsImage: GraphicsImage

    func resolve(in context: ImageResolutionContext) -> Image.Resolved {
        Image.Resolved(image: graphicsImage, decorative: true, label: nil)
    }

    func resolveNamedImage(in context: ImageResolutionContext) -> Image.NamedResolved? {
        nil
    }
}

@MainActor
struct ImagePaintTests {
    private func makeImage(
        scale: CGFloat = 2,
        pixelSize: CGSize = CGSize(width: 40, height: 20),
        orientation: Image.Orientation = .up,
        isTemplate: Bool = false
    ) -> Image {
        Image(StubImageProvider(graphicsImage: GraphicsImage(
            contents: .color(.red),
            scale: scale,
            unrotatedPixelSize: pixelSize,
            orientation: orientation,
            isTemplate: isTemplate
        )))
    }

    @Test
    func shapeStyleFactoryDefaults() {
        let image = makeImage()
        let style: ImagePaint = .image(image)
        #expect(style.image == image)
        #expect(style.sourceRect == CGRect(x: 0, y: 0, width: 1, height: 1))
        #expect(style.scale == 1)
    }

    @Test
    func resolvePaintScalesSourceRectAndTintsTemplate() {
        var environment = EnvironmentValues()
        environment.foregroundStyle = .init(Color.blue)

        let original = ImagePaint(
            image: makeImage(scale: 2, pixelSize: CGSize(width: 40, height: 20), orientation: .left),
            sourceRect: CGRect(x: 0.25, y: 0.5, width: 0.5, height: 0.25),
            scale: 3
        ).resolvePaint(in: environment)
        // Rotated .left size is (20 / 2, 40 / 2) = (10, 20)
        #expect(original.sourceRect == CGRect(x: 2.5, y: 10, width: 5, height: 5))
        #expect(original.scale == 3)
        #expect(original.image.maskColor == nil)

        let template = ImagePaint(image: makeImage(isTemplate: true)).resolvePaint(in: environment)
        #expect(template.image.maskColor == Color.blue.resolve(in: environment))

        let nullPaint = ImagePaint(image: makeImage(), sourceRect: .null).resolvePaint(in: environment)
        #expect(nullPaint.sourceRect.isNull)

        let infinitePaint = ImagePaint(image: makeImage(), sourceRect: .infinite).resolvePaint(in: environment)
        #expect(infinitePaint.sourceRect.isInfinite)
    }

    @Test
    func applyAndResolvedPaintProperties() throws {
        let style = ImagePaint(image: makeImage(), scale: 2)

        var fallbackShape = _ShapeStyle_Shape(operation: .fallbackColor(level: 0))
        style._apply(to: &fallbackShape)
        guard case .none = fallbackShape.result else {
            Issue.record("Expected ImagePaint fallbackColor to leave result unchanged")
            return
        }

        var resolveShape = _ShapeStyle_Shape(
            operation: .resolveStyle(name: .foreground, levels: 0..<1),
            bounds: CGRect(x: 4, y: 8, width: 20, height: 10)
        )
        style._apply(to: &resolveShape)
        guard case let .paint(anyPaint) = resolveShape.stylePack[.foreground, 0].fill else {
            Issue.record("Expected resolved paint fill")
            return
        }
        let anchored = try #require(anyPaint.as(type: AnchoredResolvedPaint<ImagePaint._Paint>.self))
        #expect(anchored.bounds == CGRect(x: 4, y: 8, width: 20, height: 10))
        #expect(anchored.paint.isClear == false)
        #expect(anchored.paint.isOpaque == false)
        #expect(anchored.paint.resolvedGradient == nil)
        #expect(anchored.paint.isCALayerCompatible == true)
        #expect(ImagePaint._Paint.leafProtobufTag == .image)
    }

    @Test
    func decodeWithoutImageFieldThrows() throws {
        let data = try ProtobufEncoder.encoding { encoder in
            try encoder.messageField(2, CGRect(x: 1, y: 2, width: 3, height: 4))
            encoder.cgFloatField(3, 2)
        }
        var decoder = ProtobufDecoder(data)
        #expect(throws: ProtobufDecoder.DecodingError.self) {
            _ = try ImagePaint._Paint(from: &decoder)
        }
    }
}
