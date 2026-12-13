//
//  CodableAttributedString.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 3C93C430CC5ED2F702DA0C4F8C84B538 (SwiftUICore)

package import Foundation
package import OpenCoreGraphicsShims
import OpenRenderBoxShims
#if canImport(Darwin)
package import CoreText
import CoreText_Private
#endif

// MARK: - CodableAttributedString [WIP]

package struct CodableAttributedString {
    package struct Range {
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
        _openSwiftUIUnimplementedFailure()
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        _openSwiftUIUnimplementedFailure()
    }
}

extension CodableAttributedString.Range: ProtobufMessage {
    package func encode(to encoder: inout ProtobufEncoder) throws {
        _openSwiftUIUnimplementedFailure()
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        _openSwiftUIUnimplementedFailure()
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
#endif
