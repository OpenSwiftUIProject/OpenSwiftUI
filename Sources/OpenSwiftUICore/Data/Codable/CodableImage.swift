//
//  CodableImage.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: A22400328CE0BC6A2F3B629E2D1C2A0E (SwiftUICore)

package import Foundation
package import OpenCoreGraphicsShims
package import OpenRenderBoxShims
#if canImport(Darwin)
import CoreGraphics_Private
import ImageIO
import ImageIO_Private
import OpenSwiftUI_SPI
import UniformTypeIdentifiers
#endif

// MARK: - CodablePlatformImage

#if canImport(Darwin)
package struct CodablePlatformImage: ProtobufMessage {
    package var base: CorePlatformImage

    package init(_ kitImage: NSObject) throws {
        base = CorePlatformImage(system: .default, kitImage: kitImage)
    }

    package var kitImage: NSObject {
        base.kitImage
    }

    private enum Error: Swift.Error {
        case invalidImage
    }

    package func encode(to encoder: inout ProtobufEncoder) throws {
        guard let cgImage = base.cgImage else {
            throw Error.invalidImage
        }
        let scale = base.scale
        let orientation = Image.Orientation(rawValue: base.imageOrientation) ?? .up
        let baselineOffset = base.baselineOffsetFromBottom
        let encodedBaselineOffset: CGFloat? = (isAppKitBased() && baselineOffset == 0) ? nil : baselineOffset
        try encoder.messageField(1, CodableCGImage(cgImage))
        encoder.cgFloatField(2, scale.rounded(), defaultValue: 1)
        encoder.enumField(3, orientation, defaultValue: .up)
        _ = encodedBaselineOffset.map { encoder.cgFloatField(4, $0) }
        encoder.boolField(5, base.isTemplate)
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        var cgImage: CGImage?
        var scale: CGFloat = 1
        var orientation: Image.Orientation = .up
        var baselineOffset: CGFloat?
        var isTemplate = false
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                let codable: CodableCGImage = try decoder.messageField(field)
                cgImage = codable.base
            case 2:
                scale = try decoder.cgFloatField(field)
            case 3:
                orientation = try decoder.enumField(field) ?? .up
            case 4:
                baselineOffset = try decoder.cgFloatField(field)
            case 5:
                isTemplate = try decoder.boolField(field)
            default:
                try decoder.skipField(field)
            }
        }
        guard var cgImage else {
            throw ProtobufDecoder.DecodingError.failed
        }
        if isAppKitBased() {
            cgImage = cgImage.applyingOrientation(orientation) ?? cgImage
        }
        let image = CorePlatformImage(
            system: .default,
            cgImage: cgImage,
            scale: scale,
            orientation: orientation.rawValue
        )
        if isAppKitBased() {
            image.isTemplate = isTemplate
            if let baselineOffset {
                let size = image.size
                image.alignmentRect = CGRect(
                    x: 0,
                    y: baselineOffset,
                    width: size.width,
                    height: size.height - baselineOffset
                )
            }
        }
        base = image
    }
}
#endif

// MARK: - CodableCGImage

package struct CodableCGImage: ProtobufMessage {
    package var base: CGImage

    package init(_ base: CGImage) {
        self.base = base
    }

    private enum Error: Swift.Error {
        case imageData
        case invalidImageType
    }

    package func encode(to encoder: inout ProtobufEncoder) throws {
        #if canImport(Darwin)
        struct Key: Hashable {
            var ident: UInt32
        }
        let key = Key(ident: CGImageGetIdentifier(base))
        let archiveHost = encoder.archiveHost
        try encoder.encodeAttachedValue(key: key) { consumer in
            let image = try archiveHost?.filteredImage(base) ?? base
            let type: UTType
            if let archiveHost {
                guard let preferredType = archiveHost.imageType(for: image) else {
                    throw Error.invalidImageType
                }
                type = preferredType
            } else {
                type = .png
            }
            try Self.export(image, to: consumer, as: type)
        }
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        #if canImport(Darwin)
        base = try decoder.decodeAttachedValue(as: CGImage.self) { data in
            try Self.import(from: data)
        }
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    #if canImport(Darwin)
    private static func `import`(from data: Data) throws -> CGImage {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else {
            throw Error.imageData
        }
        return image
    }

    private static func export(
        _ image: CGImage,
        to consumer: CGDataConsumer,
        as type: UTType
    ) throws {
        #if !OPENSWIFTUI_SWIFT_LOG
        let state = Signpost.archiving.beginInterval(
            "CodableCGImage.export",
            "typeIdentifier=\(type.identifier, attributes: "name=typeIdentifier")"
        )
        defer {
            Signpost.archiving.endInterval("CodableCGImage.export", state)
        }
        #endif
        let typeIdentifier = type.identifier as CFString
        let copy = _CGImageCreateCopyForImageIODestination(image) ?? image
        if let sourceData = CGImageCopySourceData(copy) {
            let options: [CFString: Any] = [
                kCGImageSourceTypeIdentifierHint: typeIdentifier,
                kCGImageSourceFailForDataNotMatchingHint: true,
            ]
            if let source = CGImageSourceCreateWithData(sourceData, options as CFDictionary),
               let sourceType = CGImageSourceGetType(source),
               CFEqual(sourceType, typeIdentifier) {
                CGDataConsumerPutBytes(
                    consumer,
                    CFDataGetBytePtr(sourceData),
                    CFDataGetLength(sourceData)
                )
                return
            }
        }
        guard let destination = CGImageDestinationCreateWithDataConsumer(
            consumer,
            typeIdentifier,
            1,
            nil
        ) else {
            throw Error.imageData
        }
        CGImageDestinationAddImage(destination, copy, nil)
        CGImageDestinationFinalize(destination)
    }
    #endif
}

// MARK: - CodableRBDisplayListContents

package struct CodableRBDisplayListContents: ProtobufMessage {
    package var base: any ORBDisplayListContents

    package init(_ base: any ORBDisplayListContents) {
        self.base = base
    }

    package func encode(to encoder: inout ProtobufEncoder) throws {
        #if canImport(Darwin)
        guard let writer = encoder.archiveWriter else {
            throw ProtobufEncoder.EncodingError.failed
        }
        let delegate = RBDisplayListEncoderDelegate(encoder)
        let data = try base.encodedData(for: delegate)
        let index = try writer.addAttachment(data: data)
        encoder.uintField(1, UInt(index))
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        #if canImport(Darwin)
        var index = 0
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                index = Int(try decoder.uintField(field))
            default:
                try decoder.skipField(field)
            }
        }
        guard let reader = decoder.archiveReader, index < reader.count else {
            throw ProtobufDecoder.DecodingError.failed
        }
        let data = reader[index]
        let delegate = RBDisplayListDecoderDelegate(decoder)
        guard let contents = try ORBDisplayList.decodedObject(
            with: data,
            delegate: delegate
        ) as? any ORBDisplayListContents else {
            throw ProtobufDecoder.DecodingError.failed
        }
        base = contents
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }
}

// MARK: - RBDisplayListEncoderDelegate

#if canImport(Darwin)
extension ProtobufEncoder {
    package var rbEncoderSet: ORBEncoderSet? {
        userInfo[ArchivedViewCore.rbEncoderSetKey] as? ORBEncoderSet
    }
}

package class RBDisplayListEncoderDelegate: NSObject, ORBEncoderDelegate {
    package let encoder: ProtobufEncoder

    package init(_ encoder: ProtobufEncoder) {
        self.encoder = encoder
        super.init()
    }

    package var encoderSet: ORBEncoderSet? {
        encoder.rbEncoderSet
    }

    package func encodedData(image: ORBImage) throws -> Data {
        try ProtobufEncoder.encoding { subEncoder in
            subEncoder.userInfo = encoder.userInfo
            try CodableRBImage(image).encode(to: &subEncoder)
        }
    }

    package func encodedData(cgFont: CGFont) throws -> Data {
        try ProtobufEncoder.encoding { subEncoder in
            subEncoder.userInfo = encoder.userInfo
            try CodableCGFont(cgFont).encode(to: &subEncoder)
        }
    }

    package func shouldEncodeFontSubset(cgFont: CGFont) -> Bool {
        let options = encoder.archiveOptions
        return !options.customFontURLs || options.preciseTextLayout
    }

    package func encodedFontData(data: Data, cgFont: CGFont) throws -> Data {
        try ProtobufEncoder.encoding { subEncoder in
            subEncoder.userInfo = encoder.userInfo
            try subEncoder.messageField(3, data)
        }
    }
}

// MARK: - RBDisplayListDecoderDelegate

package class RBDisplayListDecoderDelegate: NSObject, ORBDecoderDelegate {
    package let decoder: ProtobufDecoder

    private enum Error: Swift.Error {
        case invalidImage
    }

    package init(_ decoder: ProtobufDecoder) {
        self.decoder = decoder
        super.init()
    }

    package func decodedImageContents(
        data: Data,
        type: UnsafeMutablePointer<ORBImageType>
    ) throws -> AnyObject {
        var subDecoder = ProtobufDecoder(data)
        subDecoder.userInfo = decoder.userInfo
        let image = try CodableRBImage(from: &subDecoder)
        guard let contents = image.contents else {
            throw Error.invalidImage
        }
        type.pointee = image.type
        return contents
    }

    package func decodedCGFont(data: Data) throws -> CGFont {
        var subDecoder = ProtobufDecoder(data)
        subDecoder.userInfo = decoder.userInfo
        let font = try CodableCGFont(from: &subDecoder)
        return font.base
    }
}

// MARK: - CodableRBImage

private struct CodableRBImage: ProtobufMessage {
    var contents: AnyObject?
    var type: ORBImageType

    private var image: ORBImage?

    enum Error: Swift.Error {
        case invalidImage
    }

    init(_ image: ORBImage) {
        self.image = image
        self.contents = nil
        self.type = image.type
    }

    init(contents: AnyObject?, type: ORBImageType) {
        self.contents = contents
        self.type = type
        self.image = nil
    }

    func encode(to encoder: inout ProtobufEncoder) throws {
        guard let cgImage = image?.copyCGImage() else {
            throw Error.invalidImage
        }
        try encoder.messageField(1, CodableCGImage(cgImage))
    }

    init(from decoder: inout ProtobufDecoder) throws {
        var cgImage: CGImage?
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                let codable: CodableCGImage = try decoder.messageField(field)
                cgImage = codable.base
            default:
                try decoder.skipField(field)
            }
        }
        guard let cgImage else {
            throw ProtobufDecoder.DecodingError.failed
        }
        self.init(contents: cgImage, type: .cgImage)
    }
}
#endif
