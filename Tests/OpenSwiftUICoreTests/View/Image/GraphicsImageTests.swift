//
//  GraphicsImageTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenCoreGraphicsShims
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

struct GraphicsImageTests {
    @Test
    func emptyRoundTrip() throws {
        let empty = GraphicsImage(
            contents: nil,
            scale: 1,
            unrotatedPixelSize: .zero,
            orientation: .up,
            isTemplate: false
        )
        try empty.testPBEncoding(hexString: "3200")
        try empty.testPBDecoding(hexString: "3200")
        try empty.testPBDecoding(hexString: "")
    }

    @Test
    func colorAndMetadataRoundTrip() throws {
        var image = GraphicsImage(
            contents: .color(Color.Resolved(linearRed: 0.25, linearGreen: 0.5, linearBlue: 0.75, opacity: 0.8)),
            scale: 3,
            unrotatedPixelSize: CGSize(width: 60, height: 30),
            orientation: .rightMirrored,
            isTemplate: true,
            resizingInfo: Image.ResizingInfo(
                capInsets: EdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4),
                mode: .tile
            ),
            antialiased: false,
            interpolation: .high
        )
        image.allowedDynamicRange = .standard

        let data = try ProtobufEncoder.encoding(image)
        var decoder = ProtobufDecoder(data)
        let decoded = try GraphicsImage(from: &decoder)
        #expect(decoded == image)
    }

    #if canImport(Darwin)
    @Test
    func cgImageRoundTrip() throws {
        let context = try #require(CGImage.context(2, 2, prefersMask: false))
        context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        let cgImage = try #require(context.makeImage())

        let image = GraphicsImage(
            contents: .cgImage(cgImage),
            scale: 2,
            unrotatedPixelSize: cgImage.size,
            orientation: .down,
            isTemplate: false
        )
        let data = try ProtobufEncoder.encoding(image)
        var decoder = ProtobufDecoder(data)
        let decoded = try GraphicsImage(from: &decoder)
        #expect(decoded.scale == 2)
        #expect(decoded.unrotatedPixelSize == CGSize(width: 2, height: 2))
        #expect(decoded.orientation == .down)
        guard case let .cgImage(decodedCGImage) = decoded.contents else {
            Issue.record("Expected decoded GraphicsImage to contain a CGImage")
            return
        }
        #expect(decodedCGImage.width == 2)
        #expect(decodedCGImage.height == 2)
    }

    @Test
    func codableCGImageRejectsInvalidData() throws {
        let badData = try ProtobufEncoder.encoding { encoder in
            encoder.dataField(2, Data([0xDE, 0xAD, 0xBE, 0xEF]))
        }
        var decoder = ProtobufDecoder(badData)
        #expect(throws: (any Error).self) {
            _ = try CodableCGImage(from: &decoder)
        }
    }
    #endif
}
