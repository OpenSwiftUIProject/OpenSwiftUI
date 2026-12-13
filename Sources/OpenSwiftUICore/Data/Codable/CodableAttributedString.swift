//
//  CodableAttributedString.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 3C93C430CC5ED2F702DA0C4F8C84B538 (SwiftUICore)

package import CoreText_Private
package import Foundation
package import OpenCoreGraphicsShims
import OpenRenderBoxShims
package import UIFoundation_Private
#if canImport(Darwin)
package import CoreText
#endif

// MARK: - CodableAttributedString

package struct CodableAttributedString {
    package struct Range {
        fileprivate enum Error: Swift.Error {
            case unsupportedAttribute
        }

        package var extent: NSRange
        package var attributes: [NSAttributedString.Key: Any]
    }

    package var base: NSAttributedString

    package init(_ base: NSAttributedString) {
        self.base = base
    }
}

extension CodableAttributedString: ProtobufMessage {
    package func encode(to encoder: inout ProtobufEncoder) throws {
        try encoder.stringField(1, base.string)
        let string = NSMutableAttributedString(attributedString: base)
        ResolvableTextSegmentAttribute.toggleAttributes(in: string)
        var ranges: [Range] = []
        string.enumerateAttributes(in: string.range) { attributes, extent, _ in
            ranges.append(Range(extent: extent, attributes: attributes))
        }
        for range in ranges {
            try encoder.messageField(2, range)
        }
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        var string = ""
        var ranges: [Range] = []
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1: string = try decoder.stringField(field)
            case 2: ranges.append(try decoder.messageField(field))
            default: try decoder.skipField(field)
            }
        }
        let result = NSMutableAttributedString(string: string)
        let extent = result.range
        for range in ranges {
            result.addAttributes(range.attributes, range: NSIntersectionRange(range.extent, extent))
        }
        ResolvableTextSegmentAttribute.toggleAttributes(in: result)
        _ = result.resolveUpdateSchedule(recalculate: true)
        self.init(result)
    }
}

extension CodableAttributedString.Range: ProtobufMessage {
    package func encode(to encoder: inout ProtobufEncoder) throws {
        encoder.uintField(1, UInt(extent.location))
        encoder.uintField(2, UInt(extent.length))
        var language = encoder.preferredBundleLanguage
        var resolvable: (any ResolvableStringAttributeRepresentation)?
        var textSegment: ResolvableTextSegmentAttribute.Value?
        for (key, value) in attributes {
            switch key {
            case .kitParagraphStyle:
                guard let style = value as? NSParagraphStyle else { break }
                try encoder.messageField(5, CodableNSParagraphStyle(style))
            case .kitBaselineOffset:
                guard let value = value as? CGFloat else { break }
                encoder.cgFloatField(7, value)
            case .kitKern:
                guard let value = value as? CGFloat else { break }
                encoder.cgFloatField(8, value)
            case .kitTracking:
                guard let value = value as? CGFloat else { break }
                encoder.cgFloatField(9, value)
            case .kitStrikethroughStyle:
                guard let value = value as? Int, value != 0 else { break }
                encoder.intField(10, value)
            case .kitUnderlineStyle:
                guard let value = value as? Int, value != 0 else { break }
                encoder.intField(12, value)
            case .languageIdentifier:
                guard let value = value as? String else { break }
                language = value
            case ResolvableDateInterval.attribute,
                 ResolvableAbsoluteDate.attribute,
                 ResolvableCurrentDate.attribute,
                 ResolvableTimer.attribute,
                 ResolvableProgress.attribute,
                 TimeDataFormatting.attribute:
                guard let value = value as? any ResolvableStringAttributeRepresentation else { break }
                resolvable = value
            case .resolvableAttributeConfiguration:
                break
            case .resolvableTextSegment:
                guard let value = value as? ResolvableTextSegmentAttribute.Value else { break }
                textSegment = value
            case .coreAXSpeechPunctuation:
                guard let value = value as? Bool else { break }
                encoder.boolField(21, value, defaultValue: nil)
            case .coreAXSpeechSpellOut:
                guard let value = value as? Bool else { break }
                encoder.boolField(22, value, defaultValue: nil)
            case .coreAXSpeechPitch:
                guard let value = value as? Double else { break }
                encoder.doubleField(23, value, defaultValue: nil)
            case .coreAXSpeechAnnouncementPriority:
                if let priority = value as? AccessibilityAnnouncementPriority {
                    try encoder.stringField(24, priority.codableWireValue)
                } else if let string = value as? String {
                    try encoder.stringField(24, string)
                }
            case .coreAXSpeechLanguage:
                guard let value = value as? String else { break }
                try encoder.stringField(25, value)
            case .coreAXSpeechIPANotation:
                guard let value = value as? String else { break }
                try encoder.stringField(26, value)
            case .coreAXTextHeadingLevel:
                guard let value = value as? UInt else { break }
                encoder.uintField(27, value)
            case .coreAXTextualContext:
                if let context = value as? AccessibilityTextContentType {
                    try encoder.stringField(28, context.codableWireValue)
                } else if let string = value as? String {
                    try encoder.stringField(28, string)
                }
            case .coreAXLabel:
                guard let value = value as? String else { break }
                try encoder.stringField(29, value)
            case ._textScale:
                guard let value = value as? String else { break }
                try encoder.stringField(30, value)
            case .coreAXDurationTimeMMSS:
                guard let value = value as? Bool else { break }
                encoder.boolField(32, value, defaultValue: nil)
            #if canImport(Darwin)
            case .kitFont:
                guard let font = CTFont.make(platformFont: value as AnyObject) else { break }
                try encoder.messageField(3) { encoder in
                    try encoder.encodeAttachedMessage(CodablePlatformFont(font))
                }
            case .kitForegroundColor:
                guard let color = Color.Resolved(platformColor: value as AnyObject) else { break }
                try encoder.messageField(4, color)
            case .kitAttachment:
                guard let attachment = value as? NSTextAttachment else { break }
                try encoder.messageField(6, CodableTextAttachment(attachment))
            case .kitStrikethroughColor:
                guard let color = Color.Resolved(platformColor: value as AnyObject) else { break }
                try encoder.messageField(11, color)
            case .kitUnderlineColor:
                guard let color = Color.Resolved(platformColor: value as AnyObject) else { break }
                try encoder.messageField(13, color)
            case .kitShadow:
                guard let shadow = value as? NSObject,
                      let style = ResolvedShadowStyle(nsShadow: shadow) else {
                    break
                }
                try encoder.messageField(14, style)
            case .adaptiveImageGlyph:
                if #available(macOS 15, iOS 18, visionOS 2, *),
                   let glyph = value as? NSAdaptiveImageGlyph {
                    try encoder.messageField(36, CodableAdaptiveImageGlyph(glyph))
                }
            #endif
            default:
                break
            }
        }
        if let language, language != encoder.preferredBundleLanguage {
            try encoder.stringField(15, language)
        }
        if resolvable != nil || textSegment != nil {
            try Self.encodeResolvable(resolvable, textSegment: textSegment, to: &encoder)
        }
    }

    private static func encodeResolvable(
        _ resolvable: (any ResolvableStringAttributeRepresentation)?,
        textSegment: ResolvableTextSegmentAttribute.Value?,
        to encoder: inout ProtobufEncoder
    ) throws {
        func encode<T: ResolvableStringAttributeRepresentation>(
            _ value: T,
            to encoder: inout ProtobufEncoder
        ) throws {
            let tag: UInt
            switch T.attribute {
            case ResolvableDateInterval.attribute: tag = 16
            case ResolvableAbsoluteDate.attribute: tag = 17
            case ResolvableCurrentDate.attribute: tag = 18
            case ResolvableTimer.attribute: tag = 19
            case ResolvableProgress.attribute: tag = 33
            case TimeDataFormatting.attribute: tag = 35
            default:
                Log.internalWarning("Ignoring NSAttributedString key \(T.attribute)")
                return
            }
            try encoder.codableField(tag, EncodingWrapper(value: value))
            if let configurable = value as? any ConfigurationBasedResolvableStringAttributeRepresentation {
                try encoder.codableField(20, configurable.invalidationConfiguration)
            }
        }

        if let resolvable {
            let version = encoder.archiveOptions.deploymentVersion
            let representation = resolvable.representation(for: version)
            try encode(representation, to: &encoder)
        }
        if let textSegment {
            try encoder.codableField(34, textSegment)
        }
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        var location = 0
        var length = 0
        var attributes: [NSAttributedString.Key: Any] = [:]
        var language = decoder.preferredBundleLanguage
        var resolvableAttributeKey: NSAttributedString.Key?

        func initializeResolvable<F: ResolvableStringAttributeFamily>(
            _ family: F.Type,
            field: ProtobufDecoder.Field
        ) throws {
            let wrapper: DecodingWrapper<F> = try decoder.codableField(field)
            if let resolvable = wrapper.resolvable {
                attributes[F.attribute] = resolvable
                resolvableAttributeKey = F.attribute
            }
        }

        while let field = try decoder.nextField() {
            switch field.tag {
            case 1: location = Int(try decoder.uintField(field))
            case 2: length = Int(try decoder.uintField(field))
            case 5: attributes[.kitParagraphStyle] = (try decoder.messageField(field) as CodableNSParagraphStyle).base
            case 7: attributes[.kitBaselineOffset] = try decoder.cgFloatField(field)
            case 8: attributes[.kitKern] = try decoder.cgFloatField(field)
            case 9: attributes[.kitTracking] = try decoder.cgFloatField(field)
            case 10: attributes[.kitStrikethroughStyle] = NSNumber(value: try decoder.intField(field))
            case 12: attributes[.kitUnderlineStyle] = NSNumber(value: try decoder.intField(field))
            case 15: language = try decoder.stringField(field)
            case 16: try initializeResolvable(ResolvableDateInterval.self, field: field)
            case 17: try initializeResolvable(ResolvableAbsoluteDate.self, field: field)
            case 18: try initializeResolvable(ResolvableCurrentDate.self, field: field)
            case 19: try initializeResolvable(ResolvableTimer.self, field: field)
            case 20: try decoder.skipField(field)
            case 21: attributes[.coreAXSpeechPunctuation] = try decoder.boolField(field)
            case 22: attributes[.coreAXSpeechSpellOut] = try decoder.boolField(field)
            case 23: attributes[.coreAXSpeechPitch] = try decoder.doubleField(field)
            case 24: attributes[.coreAXSpeechAnnouncementPriority] = try decoder.stringField(field)
            case 25: attributes[.coreAXSpeechLanguage] = try decoder.stringField(field)
            case 26: attributes[.coreAXSpeechIPANotation] = try decoder.stringField(field)
            case 27: attributes[.coreAXTextHeadingLevel] = try decoder.uintField(field)
            case 28: attributes[.coreAXTextualContext] = try decoder.stringField(field)
            case 29: attributes[.coreAXLabel] = try decoder.stringField(field)
            case 30: attributes[._textScale] = try decoder.stringField(field)
            case 31: throw Error.unsupportedAttribute
            case 32: attributes[.coreAXDurationTimeMMSS] = try decoder.boolField(field)
            case 33: try initializeResolvable(ResolvableProgress.self, field: field)
            case 34: attributes[.resolvableTextSegment] = try decoder.codableField(field) as ResolvableTextSegmentAttribute.Value
            case 35: try initializeResolvable(TimeDataFormatting.self, field: field)
            #if canImport(Darwin)
            case 3:
                let font: CodablePlatformFont = try decoder.messageField(field) { decoder in
                    try decoder.decodeAttachedMessage()
                }
                attributes[.kitFont] = font.base
            case 4: attributes[.kitForegroundColor] = (try decoder.messageField(field) as Color.Resolved).kitColor
            case 6: attributes[.kitAttachment] = (try decoder.messageField(field) as CodableTextAttachment).base
            case 11: attributes[.kitStrikethroughColor] = (try decoder.messageField(field) as Color.Resolved).kitColor
            case 13: attributes[.kitUnderlineColor] = (try decoder.messageField(field) as Color.Resolved).kitColor
            case 14: attributes.setShadow(shadowStyle: try decoder.messageField(field))
            case 36:
                if #available(macOS 15, iOS 18, visionOS 2, *) {
                    attributes[.adaptiveImageGlyph] = (try decoder.messageField(field) as CodableAdaptiveImageGlyph).base
                } else {
                    try decoder.skipField(field)
                }
            #endif
            default: try decoder.skipField(field)
            }
        }
        if let language {
            attributes[.languageIdentifier] = language
        }
        guard !location.addingReportingOverflow(length).overflow else {
            throw ProtobufDecoder.DecodingError.failed
        }
        if let resolvableAttributeKey {
            if var segment = attributes[.resolvableTextSegment] as? ResolvableTextSegmentAttribute.Value {
                segment.resolvableAttributeKey = resolvableAttributeKey
                attributes[.resolvableTextSegment] = segment
            } else {
                attributes[.resolvableTextSegment] = ResolvableTextSegmentAttribute.legacySegment(
                    resolvableAttributeKey: resolvableAttributeKey,
                    length: length
                )
            }
        }
        self.init(extent: NSRange(location: location, length: length), attributes: attributes)
    }
}

extension CodableAttributedString.Range {
    package struct EncodingWrapper<Value>: Encodable where Value: ResolvableStringAttributeRepresentation {
        let value: Value

        package func encode(to encoder: any Encoder) throws {
            try Value.encode(value, to: encoder)
        }
    }

    fileprivate struct DecodingWrapper<Family>: Decodable where Family: ResolvableStringAttributeFamily {
        let resolvable: (any ResolvableStringAttribute)?

        init(from decoder: any Decoder) throws {
            resolvable = try Family.decode(from: decoder)
        }
    }
}

extension AccessibilityAnnouncementPriority {
    fileprivate var codableWireValue: String {
        switch self {
        case .low: "UIAccessibilityPriorityLow"
        case .default: "UIAccessibilityPriorityDefault"
        case .high: "UIAccessibilityPriorityHigh"
        }
    }
}

extension AccessibilityTextContentType {
    fileprivate var codableWireValue: String {
        switch rawValue {
        case .plain: ""
        case .console: "UIAccessibilityTextualContextConsole"
        case .fileSystem: "UIAccessibilityTextualContextFileSystem"
        case .messaging: "UIAccessibilityTextualContextMessaging"
        case .narrative: "UIAccessibilityTextualContextNarrative"
        case .sourceCode: "UIAccessibilityTextualContextSourceCode"
        case .spreadsheet: "UIAccessibilityTextualContextSpreadsheet"
        case .wordProcessing: "UIAccessibilityTextualContextWordProcessing"
        }
    }
}

// MARK: - ArchivedViewCore + Preferred Language Keys

extension ArchivedViewCore {
    package static let preferredBundleLanguageKey = CodingUserInfoKey(
        rawValue: "org.OpenSwiftUIProject.OpenSwiftUI.PreferredBundleLanguageKey"
    )!

    package static let preferredCompositionLanguage = CodingUserInfoKey(
        rawValue: "org.OpenSwiftUIProject.OpenSwiftUI.PreferredCompositionLanguageKey"
    )!
}

extension ProtobufEncoder {
    package var preferredBundleLanguage: String? {
        userInfo[ArchivedViewCore.preferredBundleLanguageKey] as? String
    }

    package var preferredCompositionLanguage: CTCompositionLanguage {
        userInfo[ArchivedViewCore.preferredCompositionLanguage] as? CTCompositionLanguage ?? .unset
    }
}

extension ProtobufDecoder {
    package var preferredBundleLanguage: String? {
        userInfo[ArchivedViewCore.preferredBundleLanguageKey] as? String
    }

    package var preferredCompositionLanguage: CTCompositionLanguage {
        userInfo[ArchivedViewCore.preferredCompositionLanguage] as? CTCompositionLanguage ?? .unset
    }
}

// MARK: - CodableNSParagraphStyle

private struct CodableNSParagraphStyle: ProtobufMessage {
    var base: NSParagraphStyle

    init(_ base: NSParagraphStyle) {
        self.base = base
    }

    func encode(to encoder: inout ProtobufEncoder) throws {
        let alignment: UInt
        if base.fullyJustified {
            alignment = 3
        } else {
            switch base.horizontalAlignment {
            case .right: alignment = 1
            case .center: alignment = 2
            default: alignment = 0
            }
        }
        encoder.uintField(1, alignment)
        encoder.uintField(
            2,
            UInt(base.lineBreakMode.rawValue),
            defaultValue: UInt(NSLineBreakMode.byTruncatingTail.rawValue)
        )
        encoder.uintField(
            3,
            base.lineBreakStrategy.rawValue,
            defaultValue: NSLineBreakStrategy.standard.rawValue
        )
        encoder.cgFloatField(4, base.lineSpacing)
        encoder.cgFloatField(5, base.lineHeightMultiple)
        encoder.cgFloatField(6, base.maximumLineHeight, defaultValue: MaximumLineHeightKey.defaultValue)
        encoder.cgFloatField(7, base.minimumLineHeight, defaultValue: MinimumLineHeightKey.defaultValue)
        encoder.floatField(8, base.hyphenationFactor)
        encoder.boolField(9, base.allowsDefaultTighteningForTruncation)
        encoder.intField(
            10,
            base.baseWritingDirection.rawValue,
            defaultValue: NSWritingDirection.natural.rawValue
        )
        encoder.boolField(11, base.spansAllLines)
        encoder.uintField(
            12,
            UInt(base.compositionLanguage.rawValue),
            defaultValue: UInt(encoder.preferredCompositionLanguage.rawValue)
        )
    }

    init(from decoder: inout ProtobufDecoder) throws {
        let style = NSMutableParagraphStyle()
        style.horizontalAlignment = .left
        style.lineBreakMode = .byTruncatingTail
        style.lineBreakStrategy = .standard
        style.allowsDefaultTighteningForTruncation = false
        style.compositionLanguage = NSCompositionLanguage(rawValue: decoder.preferredCompositionLanguage.rawValue) ?? .unset

        var alignment: UInt?
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                alignment = try decoder.uintField(field)
            case 2:
                if let mode = NSLineBreakMode(rawValue: numericCast(try decoder.uintField(field))) {
                    style.lineBreakMode = mode
                }
            case 3:
                style.lineBreakStrategy = NSLineBreakStrategy(rawValue: try decoder.uintField(field))
            case 4:
                style.lineSpacing = try decoder.cgFloatField(field)
            case 5:
                style.lineHeightMultiple = try decoder.cgFloatField(field)
            case 6:
                style.maximumLineHeight = try decoder.cgFloatField(field)
            case 7:
                style.minimumLineHeight = try decoder.cgFloatField(field)
            case 8:
                style.hyphenationFactor = try decoder.floatField(field)
            case 9:
                style.allowsDefaultTighteningForTruncation = try decoder.boolField(field)
            case 10:
                if let direction = NSWritingDirection(rawValue: try decoder.intField(field)) {
                    style.baseWritingDirection = direction
                }
            case 11:
                style.spansAllLines = try decoder.boolField(field)
            case 12:
                let rawValue = try decoder.uintField(field)
                if let rawUInt8 = UInt8(exactly: rawValue),
                   let language = NSCompositionLanguage(rawValue: rawUInt8) {
                    style.compositionLanguage = language
                }
            default:
                try decoder.skipField(field)
            }
        }
        if let alignment {
            switch alignment {
            case 1:
                style.horizontalAlignment = .right
                style.fullyJustified = false
            case 2:
                style.horizontalAlignment = .center
                style.fullyJustified = false
            case 3:
                style.horizontalAlignment = .left
                style.fullyJustified = true
            default:
                style.horizontalAlignment = .left
                style.fullyJustified = false
            }
        }
        self.init(style)
    }
}

// MARK: - CodablePlatformFont

#if canImport(Darwin)
package struct CodablePlatformFont: CodableByProtobuf, Hashable {
    package var base: CTFont

    package init(_ base: CTFont) {
        self.base = base
    }

    private enum Error: Swift.Error {
        case invalidFont
    }

    struct DataKey: Hashable {
        var font: CTFont
    }

    private static func fontDescriptor(
        from descriptors: [CTFontDescriptor],
        matching name: String,
        with attributes: [CFString: Any]
    ) -> CTFontDescriptor? {
        guard !descriptors.isEmpty else {
            return nil
        }
        guard let matched = descriptors.first(where: { descriptor in
            guard let attrName = CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) as? String else {
                return false
            }
            return attrName == name
        }) else {
            return nil
        }
        if attributes.isEmpty {
            return matched
        }
        return CTFontDescriptorCreateCopyWithAttributes(matched, attributes as CFDictionary)
    }

    package func encode(to encoder: inout ProtobufEncoder) throws {
        let descriptor = CTFontCopyFontDescriptor(base)
        if CTFontIsSystemUIFont(base) {
            if let textStyle = CTFontGetTextStyle(base) as String? {
                try encoder.stringField(5, textStyle)
                if let sizeCategory = CTFontDescriptorCopyAttribute(descriptor, kCTFontSizeCategoryAttribute) as? NSNumber {
                    encoder.uintField(6, sizeCategory.uintValue)
                }
                let platform: UInt32
                if let attr = CTFontDescriptorCopyAttribute(descriptor, kCTFontTextStylePlatformAttribute) as? NSNumber {
                    platform = attr.uint32Value
                } else {
                    platform = CTFontDescriptorGetDefaultTextStylePlatform()
                }
                encoder.uintField(16, UInt(platform), defaultValue: nil)
                if let traits = CTFontDescriptorCopyAttribute(descriptor, kCTFontTextStyleTraitsAttribute) as? NSDictionary {
                    try encoder.messageField(8, CodableFontTraits(traits))
                }
            } else {
                let options = CTFontDescriptorGetOptions(descriptor)
                encoder.uintField(4, UInt(options.rawValue))
                guard let name = CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) as? String else {
                    throw Error.invalidFont
                }
                try encoder.stringField(3, name)
            }
        } else {
            if !CTFontDescriptorIsAppleFont(descriptor) {
                let options = encoder.archiveOptions
                let urlKey = options.customFontURLs ? kCTFontReferenceURLAttribute : kCTFontURLAttribute
                guard let attr = CTFontDescriptorCopyAttribute(descriptor, urlKey) else {
                    throw Error.invalidFont
                }
                let cfURL = attr as! CFURL
                guard CFURLCopyScheme(cfURL) == ("file" as CFString) else {
                    throw Error.invalidFont
                }
                if options.customFontURLs {
                    try encoder.messageField(2, cfURL as URL)
                } else {
                    try encoder.messageField(1) { encoder in
                        try encoder.encodeAttachedValue(key: DataKey(font: base)) {
                            try Data(contentsOf: cfURL as URL)
                        }
                    }
                }
            }
            guard let name = CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) as? String else {
                throw Error.invalidFont
            }
            try encoder.stringField(3, name)
        }

        encoder.cgFloatField(7, CTFontGetSize(base))
        if let features = CTFontDescriptorCopyAttribute(descriptor, kCTFontFeatureSettingsAttribute) {
            try encoder.codableField(9, JSONCodable(features))
        }
        if let variations = CTFontDescriptorCopyAttribute(descriptor, kCTFontCodableVariationAttribute) as? [Int: CGFloat],
           !variations.isEmpty {
            let stringKeyed = variations.reduce(into: [String: CGFloat]()) { result, entry in
                result[String(entry.key)] = entry.value
            }
            try encoder.codableField(10, JSONCodable(stringKeyed))
        }
        if let tracking = CTFontDescriptorCopyAttribute(descriptor, kCTFontUnscaledTrackingAttribute) as? CGFloat {
            encoder.doubleField(11, Double(tracking))
        }
        if let fallbackOption = CTFontDescriptorCopyAttribute(descriptor, kCTFontFallbackOptionAttribute) as? Int {
            encoder.uintField(12, UInt(fallbackOption))
        }
        if let language = CTFontDescriptorCopyAttribute(descriptor, kCTFontDescriptorLanguageAttribute) as? String {
            try encoder.stringField(13, language)
        }
        if let lineHeightRatio = CTFontDescriptorCopyAttribute(descriptor, kCTFontLanguageAwareLineHeightRatioAttribute) as? CGFloat {
            encoder.doubleField(14, Double(lineHeightRatio))
        }
        if let lineSpacing = CTFontDescriptorCopyAttribute(descriptor, kCTFontLineSpacingOverrideAttribute) as? CGFloat {
            encoder.cgFloatField(15, lineSpacing)
        }
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        var fontData: Data?
        var fontURL: URL?
        var name: String?
        var options: CTFontDescriptorOptions = []
        var textStyle: String?
        var sizeCategory: UInt = 0
        var size: CGFloat = 0
        var attributes: [CFString: Any] = [:]

        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                fontData = try decoder.messageField(field) { decoder in
                    try decoder.decodeAttachedValue(as: Data.self) { $0 }
                }
            case 2:
                fontURL = try decoder.messageField(field)
            case 3:
                name = try decoder.stringField(field)
            case 4:
                options = CTFontDescriptorOptions(rawValue: try decoder.uint32Field(field))
            case 5:
                textStyle = try decoder.stringField(field)
            case 6:
                sizeCategory = try decoder.uintField(field)
            case 7:
                size = try decoder.cgFloatField(field)
            case 8:
                let traits: CodableFontTraits = try decoder.messageField(field)
                attributes[kCTFontTraitsAttribute] = traits.base
            case 9:
                let features: JSONCodable<CFArray> = try decoder.codableField(field)
                attributes[kCTFontFeatureSettingsAttribute] = features.base
            case 10:
                let stringKeyed: JSONCodable<[String: Double]> = try decoder.codableField(field)
                var variations: [Int: CGFloat] = [:]
                for (key, value) in stringKeyed.base {
                    if let intKey = Int(key) {
                        variations[intKey] = CGFloat(value)
                    }
                }
                attributes[kCTFontVariationAttribute] = variations
            case 11:
                attributes[kCTFontUnscaledTrackingAttribute] = try decoder.doubleField(field)
            case 12:
                attributes[kCTFontFallbackOptionAttribute] = Int(try decoder.uintField(field))
            case 13:
                attributes[kCTFontDescriptorLanguageAttribute] = try decoder.stringField(field)
            case 14:
                attributes[kCTFontLanguageAwareLineHeightRatioAttribute] = try decoder.doubleField(field)
            case 15:
                attributes[kCTFontLineSpacingOverrideAttribute] = try decoder.cgFloatField(field)
            case 16:
                attributes[kCTFontTextStylePlatformAttribute] = try decoder.uint32Field(field)
            default:
                try decoder.skipField(field)
            }
        }

        let descriptor: CTFontDescriptor
        if let fontData {
            if attributes[kCTFontVariationAttribute] != nil,
               let singleDescriptor = CTFontManagerCreateFontDescriptorFromData(fontData as CFData) {
                descriptor = CTFontDescriptorCreateCopyWithAttributes(singleDescriptor, attributes as CFDictionary)
            } else if let name,
                      let descriptors = CTFontManagerCreateFontDescriptorsFromData(fontData as CFData) as? [CTFontDescriptor],
                      let matched = Self.fontDescriptor(from: descriptors, matching: name, with: attributes) {
                descriptor = matched
            } else {
                throw Error.invalidFont
            }
        } else if let fontURL {
            guard let name,
                  let descriptors = CTFontManagerCreateFontDescriptorsFromURL(fontURL as CFURL) as? [CTFontDescriptor],
                  let matched = Self.fontDescriptor(from: descriptors, matching: name, with: attributes)
            else {
                throw Error.invalidFont
            }
            descriptor = matched
        } else if let textStyle {
            let category = CTFontDescriptorGetContentSizeCategoryFromIndex(CFIndex(sizeCategory))
            descriptor = CTFontDescriptorCreateWithTextStyleAndAttributes(
                textStyle as CFString,
                category,
                attributes as CFDictionary
            )
        } else {
            if var fontName = name {
                #if os(macOS)
                if fontName.hasPrefix(".SFUI") {
                    fontName = ".SFNS" + fontName.dropFirst(".SFUI".count)
                }
                #else
                if fontName.hasPrefix(".SFNS") {
                    fontName = ".SFUI" + fontName.dropFirst(".SFNS".count)
                }
                #endif
                attributes[kCTFontNameAttribute] = fontName
            }
            descriptor = CTFontDescriptorCreateWithAttributesAndOptions(attributes as CFDictionary, options)
        }
        base = CTFontCreateWithFontDescriptor(descriptor, size, nil)
    }
}

// MARK: - CodableCGFont

package struct CodableCGFont: ProtobufMessage {
    package var base: CGFont

    package init(_ base: CGFont) {
        self.base = base
    }

    private enum Error: Swift.Error {
        case invalidFont
    }

    package func encode(to encoder: inout ProtobufEncoder) throws {
        let font = CTFontCreateWithGraphicsFont(base, 1, nil, nil)
        try encoder.messageField(4) { encoder in
            try encoder.encodeAttachedMessage(CodablePlatformFont(font))
        }
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        var font: CGFont?
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                let platformFont: CodablePlatformFont = try decoder.messageField(field)
                font = CTFontCopyGraphicsFont(platformFont.base, nil)
            case 2:
                font = try decoder.messageField(field) { decoder in
                    try decoder.decodeAttachedValue(as: CGFont?.self) { data in
                        guard let provider = CGDataProvider(data: data as CFData) else {
                            return nil
                        }
                        return CGFont(provider)
                    }
                }
            case 3:
                font = try decoder.messageField(field) { decoder in
                    try decoder.decodeAttachedValue(as: CGFont?.self) { data in
                        ORBDecoderCreateCGFontWithData(data)
                    }
                }
            case 4:
                let platformFont: CodablePlatformFont = try decoder.messageField(field) { decoder in
                    try decoder.decodeAttachedMessage()
                }
                font = CTFontCopyGraphicsFont(platformFont.base, nil)
            default:
                try decoder.skipField(field)
            }
        }
        guard let font else {
            throw Error.invalidFont
        }
        base = font
    }
}

// MARK: - CodableFontTraits

private struct CodableFontTraits: ProtobufMessage {
    var base: NSDictionary

    init(_ base: NSDictionary) {
        self.base = base
    }

    func encode(to encoder: inout ProtobufEncoder) throws {
        if let symbolic = base[kCTFontSymbolicTrait] as? NSNumber {
            encoder.uintField(1, symbolic.uintValue, defaultValue: nil)
        }
        if let weight = base[kCTFontWeightTrait] as? NSNumber {
            encoder.floatField(2, weight.floatValue, defaultValue: nil)
        }
        if let width = base[kCTFontWidthTrait] as? NSNumber {
            encoder.floatField(3, width.floatValue, defaultValue: nil)
        }
        if let slant = base[kCTFontSlantTrait] as? NSNumber {
            encoder.floatField(4, slant.floatValue, defaultValue: nil)
        }
        if let design = base[kCTFontUIFontDesignTrait] as? String {
            try encoder.stringField(5, design)
        }
        if let gradeKey = kCTFontGradeTrait,
           let grade = base[gradeKey] as? NSNumber {
            encoder.floatField(6, grade.floatValue, defaultValue: nil)
        }
    }

    init(from decoder: inout ProtobufDecoder) throws {
        let traits = NSMutableDictionary()
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                traits[kCTFontSymbolicTrait] = try decoder.uintField(field)
            case 2:
                traits[kCTFontWeightTrait] = try decoder.floatField(field)
            case 3:
                traits[kCTFontWidthTrait] = try decoder.floatField(field)
            case 4:
                traits[kCTFontSlantTrait] = try decoder.floatField(field)
            case 5:
                traits[kCTFontUIFontDesignTrait] = try decoder.stringField(field)
            case 6:
                if let gradeKey = kCTFontGradeTrait {
                    traits[gradeKey] = try decoder.floatField(field)
                } else {
                    _ = try decoder.floatField(field)
                }
            default:
                try decoder.skipField(field)
            }
        }
        base = traits
    }
}

// MARK: - CodableTextAttachment

private struct CodableTextAttachment: ProtobufMessage {
    enum Error: Swift.Error {
        case invalidAttachment
    }

    var base: NSTextAttachment

    init(_ base: NSTextAttachment) {
        self.base = base
    }

    func encode(to encoder: inout ProtobufEncoder) throws {
        if let image = _NSTextAttachmentGetImage(base) {
            try encoder.messageField(1, CodablePlatformImage(image))
        } else if let contents = _NSTextAttachmentGetContents(base) {
            try encoder.messageField(2, contents)
        } else {
            #if os(macOS)
            if isAppKitBased(),
               let cell = _NSTextAttachmentGetAttachmentCell(base) as? any ProtobufMessage {
                func project<T: ProtobufMessage>(_ cell: T) throws {
                    try encoder.messageField(3, cell)
                }
                try project(cell)
                return
            }
            #endif
            throw Error.invalidAttachment
        }
    }

    init(from decoder: inout ProtobufDecoder) throws {
        let attachment = NSTextAttachment()
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                let image: CodablePlatformImage = try decoder.messageField(field)
                _NSTextAttachmentSetImage(attachment, image.kitImage)
            case 2:
                attachment.contents = try decoder.messageField(field) as Data
            case 3:
                #if os(macOS)
                if isAppKitBased(),
                   let cellType = CoreGlue2.shared.codableAttachmentCellType.value {
                    func project<T: ProtobufMessage>(_ type: T.Type) throws {
                        let cell: T = try decoder.messageField(field)
                        _NSTextAttachmentSetAttachmentCell(attachment, cell as AnyObject)
                    }
                    try project(cellType)
                } else {
                    try decoder.skipField(field)
                }
                #else
                try decoder.skipField(field)
                #endif
            default:
                try decoder.skipField(field)
            }
        }
        self.init(attachment)
    }
}

// MARK: - CodableAdaptiveImageGlyph

@available(macOS 15, iOS 18, visionOS 2, *)
private struct CodableAdaptiveImageGlyph: ProtobufMessage {
    enum Error: Swift.Error {
        case invalidAdaptiveImageGlyph
    }

    var base: NSAdaptiveImageGlyph

    init(_ base: NSAdaptiveImageGlyph) {
        self.base = base
    }

    func encode(to encoder: inout ProtobufEncoder) throws {
        try encoder.messageField(1, base.imageContent)
    }

    init(from decoder: inout ProtobufDecoder) throws {
        var glyph: NSAdaptiveImageGlyph?
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                let data: Data = try decoder.messageField(field)
                glyph = NSAdaptiveImageGlyph(imageContent: data)
            default:
                try decoder.skipField(field)
            }
        }
        guard let glyph else {
            throw Error.invalidAdaptiveImageGlyph
        }
        self.init(glyph)
    }
}
#endif
