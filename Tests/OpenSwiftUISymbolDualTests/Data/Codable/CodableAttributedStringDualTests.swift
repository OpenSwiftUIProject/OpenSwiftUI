//
//  CodableAttributedStringDualTests.swift
//  OpenSwiftUISymbolDualTests

#if canImport(SwiftUI, _underlyingVersion: 6.5.4)
#if os(macOS)
import AppKit
#elseif os(iOS) || os(visionOS)
import UIKit
#endif
import CoreGraphics
import Foundation
@testable import OpenSwiftUICore
import OpenSwiftUI_SPI
import OpenSwiftUITestsSupport
import Testing
import UIFoundation_Private

// MARK: - @_silgen_name declarations

extension CodableAttributedString {
    @_silgen_name("OpenSwiftUITestStub_CodableAttributedStringEncode")
    func swiftUI_encode(to encoder: inout ProtobufEncoder) throws

    @_silgen_name("OpenSwiftUITestStub_CodableAttributedStringDecode")
    init(swiftUI_from decoder: inout ProtobufDecoder) throws
}

// MARK: - CodableAttributedString Dual Tests

@Suite(.tags(.aigc))
struct CodableAttributedStringDualTests {
    @Test(
        arguments: [
            ("empty", NSAttributedString(string: ""), ""),
            ("plain", NSAttributedString(string: "hi"), "0a02686912021002"),
            (
                "baselineOffset",
                NSAttributedString(string: "hi", attributes: [.kitBaselineOffset: CGFloat(1.5)]),
                "0a026869120710023d0000c03f"
            ),
            (
                "kern",
                NSAttributedString(string: "hi", attributes: [.kitKern: CGFloat(2.0)]),
                "0a026869120710024500000040"
            ),
            (
                "tracking",
                NSAttributedString(string: "hi", attributes: [.kitTracking: CGFloat(0.5)]),
                "0a026869120710024d0000003f"
            ),
            (
                "strikethrough",
                NSAttributedString(string: "hi", attributes: [.kitStrikethroughStyle: 1]),
                "0a026869120410025002"
            ),
            (
                "underline",
                NSAttributedString(string: "hi", attributes: [.kitUnderlineStyle: 1]),
                "0a026869120410026002"
            ),
            (
                "foregroundColor",
                NSAttributedString(
                    string: "hi",
                    attributes: [.kitForegroundColor: Color.Resolved(red: 1, green: 0, blue: 0, opacity: 1).kitColor]
                ),
                "0a0268691209100222050d0000803f"
            ),
            (
                "underlineColor",
                NSAttributedString(
                    string: "hi",
                    attributes: [.kitUnderlineColor: Color.Resolved(red: 1, green: 0, blue: 0, opacity: 1).kitColor]
                ),
                "0a026869120910026a050d0000803f"
            ),
            (
                "languageIdentifier",
                NSAttributedString(string: "hi", attributes: [.languageIdentifier: "ja"]),
                "0a026869120610027a026a61"
            ),
            (
                "textScale",
                NSAttributedString(string: "hi", attributes: [._textScale: "secondary"]),
                "0a026869120e1002f201097365636f6e64617279"
            ),
        ] as [(String, NSAttributedString, String)]
    )
    func scalarAndColorAttributes(label: String, value: NSAttributedString, hexString: String) throws {
        let codable = CodableAttributedString(value)
        try codable.assertEncodingParity(expectedHex: hexString)
        try codable.assertDecodingParity(hexString: hexString)
    }

    @Test
    func strikethroughColorEncodingParity() throws {
        let value = NSAttributedString(
            string: "hi",
            attributes: [.kitStrikethroughColor: Color.Resolved(red: 1, green: 0, blue: 0, opacity: 1).kitColor]
        )
        let expectedHex = "0a026869120910025a050d0000803f"
        let codable = CodableAttributedString(value)
        try codable.assertEncodingParity(expectedHex: expectedHex)
        // OpenSwiftUI decodes tag 11 into `.kitStrikethroughColor` (fixing a key mismatch in 6.5.4).
        let decoded = try CodableAttributedString.decode(hexString: expectedHex)
        #expect(decoded.base == value)
    }

    @Test
    func paragraphStyleParity() throws {
        let style = NSMutableParagraphStyle()
        style.horizontalAlignment = .center
        style.fullyJustified = true
        style.lineBreakMode = .byWordWrapping
        style.lineBreakStrategy = .pushOut
        style.lineSpacing = 4
        style.lineHeightMultiple = 1.5
        style.maximumLineHeight = 24
        style.minimumLineHeight = 12
        style.hyphenationFactor = 0.5
        style.allowsDefaultTighteningForTruncation = true
        style.baseWritingDirection = .rightToLeft
        style.spansAllLines = true
        style.compositionLanguage = .japanese

        let value = NSAttributedString(string: "hi", attributes: [.kitParagraphStyle: style])
        let codable = CodableAttributedString(value)
        let openData = try codable.encodeData()
        let swiftUIData = try codable.swiftUI_encodeData()
        #expect(openData.hexString == swiftUIData.hexString)

        var openDecoder = ProtobufDecoder(openData)
        let openDecoded = try CodableAttributedString(from: &openDecoder).base
        var swiftUIDecoder = ProtobufDecoder(swiftUIData)
        let swiftUIDecoded = try CodableAttributedString(swiftUI_from: &swiftUIDecoder).base
        #expect(openDecoded == swiftUIDecoded)

        let decodedStyle = try #require(openDecoded.attribute(.kitParagraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)
        #expect(decodedStyle.fullyJustified == true)
        #expect(decodedStyle.horizontalAlignment == .left)
        #expect(decodedStyle.lineBreakMode == .byWordWrapping)
        #expect(decodedStyle.lineBreakStrategy == .pushOut)
        #expect(decodedStyle.lineSpacing == 4)
        #expect(decodedStyle.lineHeightMultiple == 1.5)
        #expect(decodedStyle.maximumLineHeight == 24)
        #expect(decodedStyle.minimumLineHeight == 12)
        #expect(decodedStyle.hyphenationFactor == 0.5)
        #expect(decodedStyle.allowsDefaultTighteningForTruncation == true)
        #expect(decodedStyle.baseWritingDirection == .rightToLeft)
        #expect(decodedStyle.spansAllLines == true)
        #expect(decodedStyle.compositionLanguage == .japanese)
    }

    @Test
    func shadowParity() throws {
        let color = Color.Resolved(red: 0, green: 0, blue: 1, opacity: 1).kitColor
        let validShadow = try #require(CoreMakeNSShadow(color: color, offsetX: 2, offsetY: 4, blurRadius: 6))
        let validValue = NSAttributedString(string: "hi", attributes: [.kitShadow: validShadow])
        let validCodable = CodableAttributedString(validValue)
        let openData = try validCodable.encodeData()
        let swiftUIData = try validCodable.swiftUI_encodeData()
        #expect(openData.hexString == swiftUIData.hexString)

        var openDecoder = ProtobufDecoder(openData)
        let openDecoded = try CodableAttributedString(from: &openDecoder).base
        var swiftUIDecoder = ProtobufDecoder(swiftUIData)
        let swiftUIDecoded = try CodableAttributedString(swiftUI_from: &swiftUIDecoder).base
        #expect(openDecoded == swiftUIDecoded)

        // Negative shadow offsets are ignored by both implementations.
        let negativeShadow = try #require(CoreMakeNSShadow(color: color, offsetX: -1, offsetY: 2, blurRadius: 3))
        let negativeValue = CodableAttributedString(NSAttributedString(string: "hi", attributes: [.kitShadow: negativeShadow]))
        try negativeValue.assertEncodingParity(expectedHex: "0a02686912021002")
    }

    @Test
    func textAttachmentContentsParity() throws {
        let attachment = NSTextAttachment(data: Data([0xde, 0xad, 0xbe, 0xef]), ofType: "public.data")
        let value = NSAttributedString(string: "\u{FFFC}", attributes: [.kitAttachment: attachment])
        let codable = CodableAttributedString(value)
        let openData = try codable.encodeData()
        let swiftUIData = try codable.swiftUI_encodeData()
        #expect(openData.hexString == swiftUIData.hexString)

        var openDecoder = ProtobufDecoder(openData)
        let openDecoded = try CodableAttributedString(from: &openDecoder).base
        var swiftUIDecoder = ProtobufDecoder(swiftUIData)
        let swiftUIDecoded = try CodableAttributedString(swiftUI_from: &swiftUIDecoder).base
        let openAttachment = try #require(openDecoded.attribute(.kitAttachment, at: 0, effectiveRange: nil) as? NSTextAttachment)
        let swiftUIAttachment = try #require(swiftUIDecoded.attribute(.kitAttachment, at: 0, effectiveRange: nil) as? NSTextAttachment)
        #expect(openAttachment.contents == Data([0xde, 0xad, 0xbe, 0xef]))
        #expect(openAttachment.contents == swiftUIAttachment.contents)
    }

    @Test(
        arguments: [
            ("punctuationFalse", NSAttributedString.Key.coreAXSpeechPunctuation, false as Any),
            ("punctuationTrue", NSAttributedString.Key.coreAXSpeechPunctuation, true as Any),
            ("spellOutFalse", NSAttributedString.Key.coreAXSpeechSpellOut, false as Any),
            ("spellOutTrue", NSAttributedString.Key.coreAXSpeechSpellOut, true as Any),
            ("pitchZero", NSAttributedString.Key.coreAXSpeechPitch, 0.0 as Any),
            ("pitchPositive", NSAttributedString.Key.coreAXSpeechPitch, 1.25 as Any),
            ("announcementPriority", NSAttributedString.Key.coreAXSpeechAnnouncementPriority, "UIAccessibilityPriorityHigh" as Any),
            ("speechLanguage", NSAttributedString.Key.coreAXSpeechLanguage, "en-US" as Any),
            ("ipaNotation", NSAttributedString.Key.coreAXSpeechIPANotation, "həˈloʊ" as Any),
            ("headingLevelZero", NSAttributedString.Key.coreAXTextHeadingLevel, UInt(0) as Any),
            ("headingLevelThree", NSAttributedString.Key.coreAXTextHeadingLevel, UInt(3) as Any),
            ("textualContext", NSAttributedString.Key.coreAXTextualContext, "UIAccessibilityTextualContextSourceCode" as Any),
            ("durationMMSSFalse", NSAttributedString.Key.coreAXDurationTimeMMSS, false as Any),
            ("durationMMSSTrue", NSAttributedString.Key.coreAXDurationTimeMMSS, true as Any),
        ] as [(String, NSAttributedString.Key, Any)]
    )
    func accessibilityAttributeParity(label: String, key: NSAttributedString.Key, attributeValue: Any) throws {
        let attributed = NSAttributedString(string: "hi", attributes: [key: attributeValue])
        let codable = CodableAttributedString(attributed)
        let openData = try codable.encodeData()
        let swiftUIData = try codable.swiftUI_encodeData()
        #expect(openData.hexString == swiftUIData.hexString)

        var openDecoder = ProtobufDecoder(openData)
        let openDecoded = try CodableAttributedString(from: &openDecoder).base
        var swiftUIDecoder = ProtobufDecoder(swiftUIData)
        let swiftUIDecoded = try CodableAttributedString(swiftUI_from: &swiftUIDecoder).base
        #expect(openDecoded == swiftUIDecoded)
    }
}

// MARK: - SwiftUI Dual Test Helpers

private extension CodableAttributedString {
    func encodeData() throws -> Data {
        try ProtobufEncoder.encoding { encoder in
            try encode(to: &encoder)
        }
    }

    func swiftUI_encodeData() throws -> Data {
        try ProtobufEncoder.encoding { encoder in
            try swiftUI_encode(to: &encoder)
        }
    }

    static func decode(hexString: String) throws -> CodableAttributedString {
        guard let data = Data(hexString: hexString) else {
            throw ProtobufDecoder.DecodingError.failed
        }
        var decoder = ProtobufDecoder(data)
        return try CodableAttributedString(from: &decoder)
    }

    func assertEncodingParity(expectedHex: String) throws {
        let openData = try encodeData()
        let swiftUIData = try swiftUI_encodeData()
        #expect(openData.hexString == expectedHex)
        #expect(swiftUIData.hexString == expectedHex)
    }

    func assertDecodingParity(hexString: String) throws {
        guard let data = Data(hexString: hexString) else {
            throw ProtobufDecoder.DecodingError.failed
        }
        var openDecoder = ProtobufDecoder(data)
        let openDecoded = try CodableAttributedString(from: &openDecoder)
        var swiftUIDecoder = ProtobufDecoder(data)
        let swiftUIDecoded = try CodableAttributedString(swiftUI_from: &swiftUIDecoder)
        #expect(openDecoded.base == base)
        #expect(swiftUIDecoded.base == base)
    }
}

#endif
