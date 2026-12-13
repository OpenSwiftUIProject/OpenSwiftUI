//
//  CodableImageTests.swift
//  OpenSwiftUICoreTests

#if canImport(Darwin)
import CoreText
import Foundation
import OpenCoreGraphicsShims
import OpenRenderBoxShims
import OpenSwiftUI_SPI
@testable import OpenSwiftUICore
import Testing

#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

struct CodableImageTests {
    private static func makeTestCGImage(width: Int = 4, height: Int = 2) throws -> CGImage {
        let context = try #require(CGImage.context(width, height, prefersMask: false))
        context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width / 2, height: height))
        context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
        context.fill(CGRect(x: width / 2, y: 0, width: width - width / 2, height: height))
        return try #require(context.makeImage())
    }

    // MARK: - CGImage.applyingOrientation

    @Test
    func cgImageApplyingOrientationUpReturnsSelf() throws {
        let image = try Self.makeTestCGImage(width: 4, height: 2)
        let up = try #require(image.applyingOrientation(.up))
        #expect(up === image)
        #expect(up.width == 4)
        #expect(up.height == 2)
    }

    // MARK: - CodablePlatformImage

    @Test
    func codablePlatformImageRoundTrip() throws {
        let cgImage = try Self.makeTestCGImage(width: 4, height: 2)
        #if os(macOS)
        let nsImage = NSImage(cgImage: cgImage, size: NSSize(width: 2, height: 1))
        let original = try CodablePlatformImage(nsImage)
        original.base.isTemplate = true
        let data = try ProtobufEncoder.encoding(original)
        var decoder = ProtobufDecoder(data)
        let decoded = try CodablePlatformImage(from: &decoder)

        #expect(decoded.kitImage is NSImage)
        #expect(decoded.base.isTemplate == true)
        let decodedCGImage = try #require(decoded.base.cgImage)
        #expect(decodedCGImage.width == 4)
        #expect(decodedCGImage.height == 2)
        #elseif canImport(UIKit)
        let uiImage = UIImage(cgImage: cgImage, scale: 2, orientation: .up)
        let original = try CodablePlatformImage(uiImage)
        let data = try ProtobufEncoder.encoding(original)
        var decoder = ProtobufDecoder(data)
        let decoded = try CodablePlatformImage(from: &decoder)

        let decodedCGImage = try #require(decoded.base.cgImage)
        #expect(decodedCGImage.width == 4)
        #expect(decodedCGImage.height == 2)
        #endif
    }

    #if os(macOS)
    @Test
    func codablePlatformImageAppliesOrientationAndBaselineOnAppKit() throws {
        let cgImage = try Self.makeTestCGImage(width: 4, height: 2)
        let data = try ProtobufEncoder.encoding { encoder in
            try encoder.messageField(1, CodableCGImage(cgImage))
            encoder.cgFloatField(2, 2, defaultValue: 1)
            encoder.enumField(3, Image.Orientation.left, defaultValue: .up)
            encoder.cgFloatField(4, 0.5)
            encoder.boolField(5, true)
        }

        var decoder = ProtobufDecoder(data)
        let decoded = try CodablePlatformImage(from: &decoder)
        let decodedCGImage = try #require(decoded.base.cgImage)
        #expect(decodedCGImage.width > 0)
        #expect(decodedCGImage.height > 0)
        #expect(decoded.base.isTemplate == true)
        #expect(decoded.base.alignmentRect.origin.y == 0.5)
    }

    @Test
    func codablePlatformImageRejectsInvalidImage() throws {
        let emptyImage = NSImage()
        let codable = try CodablePlatformImage(emptyImage)
        #expect(throws: (any Error).self) {
            _ = try ProtobufEncoder.encoding(codable)
        }
    }
    #endif

    @Test
    func codablePlatformImageRejectsEmptyPayload() {
        var decoder = ProtobufDecoder(Data())
        #expect(throws: (any Error).self) {
            _ = try CodablePlatformImage(from: &decoder)
        }
    }

    // MARK: - RBDisplayListEncoderDelegate & RBDisplayListDecoderDelegate

    @Test
    func rbDisplayListDelegateEncoderSet() {
        var encoder = ProtobufEncoder()
        let defaultDelegate = RBDisplayListEncoderDelegate(encoder)
        #expect(defaultDelegate.encoderSet == nil)

        let encoderSet = ORBEncoderSet()
        encoder.userInfo[ArchivedViewCore.rbEncoderSetKey] = encoderSet
        let configuredDelegate = RBDisplayListEncoderDelegate(encoder)
        #expect(configuredDelegate.encoderSet === encoderSet)
    }

    @Test
    func rbDisplayListDelegateShouldEncodeFontSubset() {
        let ctFont = CTFontCreateWithName("Helvetica" as CFString, 12, nil)
        let cgFont = CTFontCopyGraphicsFont(ctFont, nil)

        var encoder = ProtobufEncoder()
        let defaultDelegate = RBDisplayListEncoderDelegate(encoder)
        #expect(defaultDelegate.shouldEncodeFontSubset(cgFont: cgFont) == true)

        encoder.userInfo[ArchivedViewCore.archiveOptionsKey] = ArchivedViewInput.Value(flags: [.customFontURLs])
        let customURLDelegate = RBDisplayListEncoderDelegate(encoder)
        #expect(customURLDelegate.shouldEncodeFontSubset(cgFont: cgFont) == false)

        encoder.userInfo[ArchivedViewCore.archiveOptionsKey] = ArchivedViewInput.Value(
            flags: [.customFontURLs, .preciseTextLayout]
        )
        let preciseDelegate = RBDisplayListEncoderDelegate(encoder)
        #expect(preciseDelegate.shouldEncodeFontSubset(cgFont: cgFont) == true)
    }

    @Test
    func rbDisplayListDelegateEncodedFontDataWrapsTag3() throws {
        let ctFont = CTFontCreateWithName("Helvetica" as CFString, 12, nil)
        let cgFont = CTFontCopyGraphicsFont(ctFont, nil)
        let payload = Data([0x01, 0x02, 0x03, 0x04])

        let delegate = RBDisplayListEncoderDelegate(ProtobufEncoder())
        let encoded = try delegate.encodedFontData(data: payload, cgFont: cgFont)

        var decoder = ProtobufDecoder(encoded)
        let field = try #require(try decoder.nextField())
        #expect(field.tag == 3)
        let decodedPayload: Data = try decoder.messageField(field)
        #expect(decodedPayload == payload)
    }

    @Test
    func rbDisplayListDelegateImageRoundTrip() throws {
        let cgImage = try Self.makeTestCGImage(width: 4, height: 2)
        let rbImage = ORBImage(cgImage)

        let encoderDelegate = RBDisplayListEncoderDelegate(ProtobufEncoder())
        let encoded = try encoderDelegate.encodedData(image: rbImage)

        let decoderDelegate = RBDisplayListDecoderDelegate(ProtobufDecoder(Data()))
        var decodedType = ORBImageType.mtlTexture
        let contents = try decoderDelegate.decodedImageContents(data: encoded, type: &decodedType)
        #expect(decodedType == .cgImage)
        #expect(CFGetTypeID(contents) == CGImage.typeID)
        let decodedCGImage = contents as! CGImage
        #expect(decodedCGImage.width == 4)
        #expect(decodedCGImage.height == 2)
    }

    @Test
    func rbDisplayListDelegateRejectsInvalidImageAndData() {
        let encoderDelegate = RBDisplayListEncoderDelegate(ProtobufEncoder())
        #expect(throws: (any Error).self) {
            _ = try encoderDelegate.encodedData(image: ORBImage(type: .cgImage, data: nil))
        }

        let decoderDelegate = RBDisplayListDecoderDelegate(ProtobufDecoder(Data()))
        var decodedType = ORBImageType.cgImage
        #expect(throws: (any Error).self) {
            _ = try decoderDelegate.decodedImageContents(data: Data(), type: &decodedType)
        }
    }

    @Test
    func rbDisplayListDelegateCGFontRoundTrip() throws {
        let ctFont = CTFontCreateWithName("Helvetica" as CFString, 14, nil)
        let cgFont = CTFontCopyGraphicsFont(ctFont, nil)

        let encoderDelegate = RBDisplayListEncoderDelegate(ProtobufEncoder())
        let encoded = try encoderDelegate.encodedData(cgFont: cgFont)

        let decoderDelegate = RBDisplayListDecoderDelegate(ProtobufDecoder(Data()))
        let decodedFont = try decoderDelegate.decodedCGFont(data: encoded)
        #expect(decodedFont.postScriptName as String? == cgFont.postScriptName as String?)

        #expect(throws: (any Error).self) {
            _ = try decoderDelegate.decodedCGFont(data: Data())
        }
    }

    // MARK: - CodablePlatformFont & CodableCGFont

    @Test
    func codablePlatformFontRoundTrip() throws {
        let ctFont = CTFontCreateWithName("Helvetica" as CFString, 18, nil)
        let original = CodablePlatformFont(ctFont)
        let data = try ProtobufEncoder.encoding(original)
        var decoder = ProtobufDecoder(data)
        let decoded = try CodablePlatformFont(from: &decoder)

        #expect(CTFontGetSize(decoded.base) == 18)
        #expect(CTFontCopyPostScriptName(decoded.base) as String == CTFontCopyPostScriptName(ctFont) as String)
    }

    @Test
    func codablePlatformFontWithTraitsRoundTrip() throws {
        let baseFont = CTFontCreateWithName("Helvetica" as CFString, 16, nil)
        let boldFont = try #require(
            CTFontCreateCopyWithSymbolicTraits(baseFont, 16, nil, .traitBold, .traitBold)
        )
        let data = try ProtobufEncoder.encoding(CodablePlatformFont(boldFont))
        var decoder = ProtobufDecoder(data)
        let decoded = try CodablePlatformFont(from: &decoder)

        #expect(CTFontGetSize(decoded.base) == 16)
        #expect(CTFontGetSymbolicTraits(decoded.base).contains(.traitBold))
    }

    @Test
    func codableCGFontRoundTripAndTag1Decode() throws {
        let ctFont = CTFontCreateWithName("Helvetica" as CFString, 12, nil)
        let cgFont = CTFontCopyGraphicsFont(ctFont, nil)

        // Default encoding uses tag 4 (attached CodablePlatformFont).
        let encodedTag4 = try ProtobufEncoder.encoding(CodableCGFont(cgFont))
        var decoderTag4 = ProtobufDecoder(encodedTag4)
        let decodedTag4 = try CodableCGFont(from: &decoderTag4)
        #expect(decodedTag4.base.postScriptName as String? == cgFont.postScriptName as String?)

        // Tag 1 decodes inline CodablePlatformFont.
        let encodedTag1 = try ProtobufEncoder.encoding { encoder in
            try encoder.messageField(1, CodablePlatformFont(ctFont))
        }
        var decoderTag1 = ProtobufDecoder(encodedTag1)
        let decodedTag1 = try CodableCGFont(from: &decoderTag1)
        #expect(decodedTag1.base.postScriptName as String? == cgFont.postScriptName as String?)

        // Empty payload throws.
        var emptyDecoder = ProtobufDecoder(Data())
        #expect(throws: (any Error).self) {
            _ = try CodableCGFont(from: &emptyDecoder)
        }
    }

    // MARK: - CodableRBDisplayListContents

    @Test
    func codableRBDisplayListContentsRequiresArchiveWriterAndReader() {
        let list = ORBDisplayList()
        #expect(throws: ProtobufEncoder.EncodingError.self) {
            _ = try ProtobufEncoder.encoding(CodableRBDisplayListContents(list))
        }

        var decoderWithoutReader = ProtobufDecoder(Data())
        #expect(throws: ProtobufDecoder.DecodingError.self) {
            _ = try CodableRBDisplayListContents(from: &decoderWithoutReader)
        }
    }

    @Test
    func codableRBDisplayListContentsDeduplicationAndOutOfBounds() throws {
        func makeSolidContents(color: ORBColor, width: CGFloat) -> any ORBDisplayListContents {
            let list = ORBDisplayList()
            list.contentRect = CGRect(x: 0, y: 0, width: width, height: 2)
            let fill = ORBFill()
            fill.setColor(color)
            let shape = ORBShape()
            shape.setRect(CGRect(x: 0, y: 0, width: width, height: 2))
            list.drawShape(shape, fill: fill, alpha: 1, blendMode: 0)
            return list.moveContents()
        }

        let firstContents = makeSolidContents(color: .white, width: 4)
        let secondContents = makeSolidContents(color: .black, width: 6)
        let writer = DataArchiveWriter()

        // First attachment index is 0, omitted as default value.
        let encodedFirst = try ProtobufEncoder.encoding { encoder in
            encoder.userInfo[ArchiveWriter.writerKey] = writer
            try CodableRBDisplayListContents(firstContents).encode(to: &encoder)
        }
        #expect(encodedFirst.isEmpty)

        // Encoding the same contents again deduplicates to index 0.
        let encodedFirstAgain = try ProtobufEncoder.encoding { encoder in
            encoder.userInfo[ArchiveWriter.writerKey] = writer
            try CodableRBDisplayListContents(firstContents).encode(to: &encoder)
        }
        #expect(encodedFirstAgain.isEmpty)

        // Distinct contents gets attachment index 1.
        let encodedSecond = try ProtobufEncoder.encoding { encoder in
            encoder.userInfo[ArchiveWriter.writerKey] = writer
            try CodableRBDisplayListContents(secondContents).encode(to: &encoder)
        }
        #expect(!encodedSecond.isEmpty)

        let archiveData = try writer.finalizeData()
        let reader = try DataArchiveReader(data: archiveData)
        let cache = ArchiveReader.Cache([:])

        var firstDecoder = ProtobufDecoder(encodedFirst)
        firstDecoder.userInfo[ArchiveReader.readerKey] = reader
        firstDecoder.userInfo[ArchiveReader.cacheKey] = cache
        let decodedFirst = try CodableRBDisplayListContents(from: &firstDecoder)
        #expect(decodedFirst.base.isEmpty() == false)
        #expect(decodedFirst.base.boundingRect == CGRect(x: 0, y: 0, width: 4, height: 2))

        var secondDecoder = ProtobufDecoder(encodedSecond)
        secondDecoder.userInfo[ArchiveReader.readerKey] = reader
        secondDecoder.userInfo[ArchiveReader.cacheKey] = cache
        let decodedSecond = try CodableRBDisplayListContents(from: &secondDecoder)
        #expect(decodedSecond.base.isEmpty() == false)
        #expect(decodedSecond.base.boundingRect == CGRect(x: 0, y: 0, width: 6, height: 2))

        // Out-of-bounds attachment index throws DecodingError.failed.
        let outOfBoundsPayload = ProtobufEncoder.encoding { encoder in
            encoder.uintField(1, 99)
        }
        var oobDecoder = ProtobufDecoder(outOfBoundsPayload)
        oobDecoder.userInfo[ArchiveReader.readerKey] = reader
        #expect(throws: ProtobufDecoder.DecodingError.self) {
            _ = try CodableRBDisplayListContents(from: &oobDecoder)
        }
    }

    @Test
    func codableRBDisplayListContentsImageRoundTripWithArchive() throws {
        let cgImage = try Self.makeTestCGImage(width: 4, height: 2)
        let list = ORBDisplayList()
        list.contentRect = CGRect(x: 0, y: 0, width: 4, height: 2)
        let fill = ORBFill()
        fill.setImage(
            ORBImage(cgImage),
            transform: .identity,
            interpolation: .linear,
            tint: .white,
            flags: 0
        )
        let shape = ORBShape()
        shape.setRect(CGRect(x: 0, y: 0, width: 4, height: 2))
        list.drawShape(shape, fill: fill, alpha: 1, blendMode: 0)
        let contents = list.moveContents()

        let writer = DataArchiveWriter()
        let encodedWithImage = try ProtobufEncoder.encoding { encoder in
            encoder.userInfo[ArchiveWriter.writerKey] = writer
            try CodableRBDisplayListContents(contents).encode(to: &encoder)
        }
        #expect(!encodedWithImage.isEmpty)

        let archiveData = try writer.finalizeData()
        let reader = try DataArchiveReader(data: archiveData)
        let cache = ArchiveReader.Cache([:])

        var imageDecoder = ProtobufDecoder(encodedWithImage)
        imageDecoder.userInfo[ArchiveReader.readerKey] = reader
        imageDecoder.userInfo[ArchiveReader.cacheKey] = cache
        let decodedWithImage = try CodableRBDisplayListContents(from: &imageDecoder)
        #expect(decodedWithImage.base.isEmpty() == false)
        #expect(decodedWithImage.base.boundingRect == CGRect(x: 0, y: 0, width: 4, height: 2))
    }
}
#endif
