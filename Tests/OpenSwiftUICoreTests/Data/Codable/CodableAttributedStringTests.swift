//
//  CodableAttributedStringTests.swift
//  OpenSwiftUICoreTests

#if os(macOS)
import AppKit
#elseif os(iOS) || os(visionOS)
import UIKit
#endif
#if canImport(Darwin)
import CoreGraphics
import CoreText
#endif
import CoreText_Private
import Foundation
@testable import OpenSwiftUICore
#if canImport(Darwin)
import OpenSwiftUI_SPI
#endif
import OpenSwiftUITestsSupport
import Testing
#if canImport(Darwin)
import UIFoundation_Private
#endif

@Suite(.tags(.aigc))
struct CodableAttributedStringTests {
    @Test
    func multipleRunsAndRangeClamping() throws {
        let source = NSMutableAttributedString(string: "hello world")
        source.addAttribute(.kitKern, value: CGFloat(1.5), range: NSRange(location: 0, length: 5))
        source.addAttribute(.kitTracking, value: CGFloat(2.0), range: NSRange(location: 6, length: 5))

        let data = try ProtobufEncoder.encoding { encoder in
            try CodableAttributedString(source).encode(to: &encoder)
        }
        var decoder = ProtobufDecoder(data)
        let decoded = try CodableAttributedString(from: &decoder).base
        #expect(decoded == source)
    }

    @Test
    func preferredBundleLanguageSuppressionAndRestoration() throws {
        let source = NSAttributedString(string: "hi", attributes: [.languageIdentifier: "en"])
        let matchingData = try ProtobufEncoder.encoding { encoder in
            encoder.userInfo[ArchivedViewCore.preferredBundleLanguageKey] = "en"
            try CodableAttributedString(source).encode(to: &encoder)
        }
        // Tag 15 is omitted when the language matches `preferredBundleLanguage`.
        #expect(matchingData.hexString == "0a02686912021002")

        var decoder = ProtobufDecoder(matchingData)
        decoder.userInfo[ArchivedViewCore.preferredBundleLanguageKey] = "en"
        let decoded = try CodableAttributedString(from: &decoder).base
        #expect(decoded.attribute(.languageIdentifier, at: 0, effectiveRange: nil) as? String == "en")

        // When the language differs from `preferredBundleLanguage`, tag 15 is emitted.
        let differentData = try ProtobufEncoder.encoding { encoder in
            encoder.userInfo[ArchivedViewCore.preferredBundleLanguageKey] = "en"
            let french = NSAttributedString(string: "hi", attributes: [.languageIdentifier: "fr"])
            try CodableAttributedString(french).encode(to: &encoder)
        }
        #expect(differentData.hexString == "0a026869120610027a026672")
    }

    @Test
    func preferredCompositionLanguageDefault() throws {
        let style = NSMutableParagraphStyle()
        style.horizontalAlignment = .left
        style.lineBreakMode = .byTruncatingTail
        style.lineBreakStrategy = .standard
        style.allowsDefaultTighteningForTruncation = false
        style.compositionLanguage = .japanese

        let source = NSAttributedString(string: "hi", attributes: [.kitParagraphStyle: style])
        let data = try ProtobufEncoder.encoding { encoder in
            encoder.userInfo[ArchivedViewCore.preferredCompositionLanguage] = CTCompositionLanguage.japanese
            try CodableAttributedString(source).encode(to: &encoder)
        }
        // All paragraph fields match defaults (including compositionLanguage == .japanese), so message 5 is empty.
        #expect(data.hexString == "0a026869120410022a00")

        var decoder = ProtobufDecoder(data)
        decoder.userInfo[ArchivedViewCore.preferredCompositionLanguage] = CTCompositionLanguage.japanese
        let decoded = try CodableAttributedString(from: &decoder).base
        let decodedStyle = try #require(decoded.attribute(.kitParagraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)
        #expect(decodedStyle.compositionLanguage == .japanese)
    }

    @Test
    func accessibilityEnumWireEncodingAndCoreAXLabel() throws {
        let source = NSAttributedString(
            string: "hi",
            attributes: [
                .coreAXSpeechAnnouncementPriority: AccessibilityAnnouncementPriority.high,
                .coreAXTextualContext: AccessibilityTextContentType.console,
                .coreAXLabel: "greeting",
            ]
        )
        let data = try ProtobufEncoder.encoding { encoder in
            try CodableAttributedString(source).encode(to: &encoder)
        }
        var decoder = ProtobufDecoder(data)
        let decoded = try CodableAttributedString(from: &decoder).base
        #expect(
            decoded.attribute(.coreAXSpeechAnnouncementPriority, at: 0, effectiveRange: nil) as? String
                == "UIAccessibilityPriorityHigh"
        )
        #expect(
            decoded.attribute(.coreAXTextualContext, at: 0, effectiveRange: nil) as? String
                == "UIAccessibilityTextualContextConsole"
        )
        #expect(
            decoded.attribute(.coreAXLabel, at: 0, effectiveRange: nil) as? String
                == "greeting"
        )
    }

    @Test
    func decodingErrorCases() throws {
        // Tag 31 inside Range (wire field = (31 << 3) | 0 = 0xf8 0x01, value 0x01) throws unsupportedAttribute.
        let unsupportedHex = "0a02686912051002f80101"
        let unsupportedData = try #require(Data(hexString: unsupportedHex))
        var unsupportedDecoder = ProtobufDecoder(unsupportedData)
        #expect(throws: (any Error).self) {
            _ = try CodableAttributedString(from: &unsupportedDecoder)
        }

        // Overflowing location + length inside Range throws DecodingError.failed.
        let overflowData = try ProtobufEncoder.encoding { encoder in
            try encoder.stringField(1, "hi")
            try encoder.messageField(2) { rangeEncoder in
                rangeEncoder.uintField(1, UInt(Int.max))
                rangeEncoder.uintField(2, 1)
            }
        }
        var overflowDecoder = ProtobufDecoder(overflowData)
        #expect(throws: ProtobufDecoder.DecodingError.failed) {
            _ = try CodableAttributedString(from: &overflowDecoder)
        }
    }

    @Test
    func resolvableAttributeAndLegacySegmentRoundTrip() throws {
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        let end = Date(timeIntervalSinceReferenceDate: 2_000)
        let progress = ResolvableProgress(interval: start ... end, countdown: true)
        let source = NSAttributedString(
            string: "50%",
            attributes: [ResolvableProgress.attribute: progress]
        )

        let data = try ProtobufEncoder.encoding { encoder in
            try CodableAttributedString(source).encode(to: &encoder)
        }
        var decoder = ProtobufDecoder(data)
        let decoded = try CodableAttributedString(from: &decoder).base
        let decodedProgress = try #require(
            decoded.attribute(ResolvableProgress.attribute, at: 0, effectiveRange: nil) as? ResolvableProgress
        )
        #expect(decodedProgress == progress)
        let segment = try #require(
            decoded.attribute(.resolvableTextSegment, at: 0, effectiveRange: nil) as? ResolvableTextSegmentAttribute.Value
        )
        #expect(segment.resolvableAttributeKey == ResolvableProgress.attribute)
    }

    #if canImport(Darwin)
    @Test
    func fontAndImageAttachmentRoundTrip() throws {
        let font = CTFontCreateWithName("Helvetica" as CFString, 15, nil)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let context = try #require(
            CGContext(
                data: nil,
                width: 2,
                height: 2,
                bitsPerComponent: 8,
                bytesPerRow: 8,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
        )
        let cgImage = try #require(context.makeImage())
        let platformImage = CorePlatformImage(system: .default, cgImage: cgImage, scale: 2, orientation: 0)
        let attachment = NSTextAttachment()
        _NSTextAttachmentSetImage(attachment, platformImage.kitImage)

        let source = NSMutableAttributedString(string: "a\u{FFFC}")
        source.addAttribute(.kitFont, value: font, range: NSRange(location: 0, length: 1))
        source.addAttribute(.kitAttachment, value: attachment, range: NSRange(location: 1, length: 1))

        let data = try ProtobufEncoder.encoding { encoder in
            try CodableAttributedString(source).encode(to: &encoder)
        }
        var decoder = ProtobufDecoder(data)
        let decoded = try CodableAttributedString(from: &decoder).base

        let decodedFontObj = try #require(decoded.attribute(.kitFont, at: 0, effectiveRange: nil))
        let decodedFont = try #require(CTFont.make(platformFont: decodedFontObj as AnyObject))
        #expect(CTFontGetSize(decodedFont) == 15)
        #expect(CTFontCopyPostScriptName(decodedFont) as String == "Helvetica")

        let decodedAttachment = try #require(decoded.attribute(.kitAttachment, at: 1, effectiveRange: nil) as? NSTextAttachment)
        let decodedImageObj = try #require(_NSTextAttachmentGetImage(decodedAttachment))
        let decodedPlatformImage = CorePlatformImage(system: .default, kitImage: decodedImageObj)
        #expect(decodedPlatformImage.cgImage?.width == 2)
        #expect(decodedPlatformImage.cgImage?.height == 2)
    }

    @Test
    func emptyAttachmentThrowsInvalidAttachment() throws {
        let source = NSAttributedString(string: "\u{FFFC}", attributes: [.kitAttachment: NSTextAttachment()])
        #expect(throws: (any Error).self) {
            _ = try ProtobufEncoder.encoding { encoder in
                try CodableAttributedString(source).encode(to: &encoder)
            }
        }
    }
    #endif
}
