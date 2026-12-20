//
//  PlatformEnvironment.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: C3D4386B65791FA87065FFB821A7CBCF (SwiftUI)

import COpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import UIFoundation_Private
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif
#if os(iOS) || os(visionOS)
typealias TraitCollection = UITraitCollection
#elseif os(macOS)
typealias TraitCollection = Void
#else
typealias TraitCollection = Void
#endif

// MARK: - Environment + Platform

extension EnvironmentValues {
    static let configuredForPlatform: EnvironmentValues = {
        var env = EnvironmentValues(PropertyList())
        env._configureForPlatform(traitCollection: nil)
        return env
    }()

    mutating func configureForPlatform(traitCollection: TraitCollection?) {
        if plist.isIdentical(to: Self.configuredForPlatform.plist) {
            guard traitCollection != nil else {
                return
            }
            plist = .init()
        }
        if plist.isEmpty, traitCollection == nil {
            plist = Self.configuredForPlatform.plist
        } else {
            _configureForPlatform(traitCollection: traitCollection)
        }
    }

    private mutating func _configureForPlatform(traitCollection: TraitCollection?) {
        defaultAccentColorProvider = OpenSwiftUIDefaultAccentColorProvider.self
        #if OPENSWIFTUI_LINK_COREUI
        cuiNamedColorProvider = KitCoreUINamedColorProvider.self
        #endif
        accessibilityTextAttributeResolver = OpenSwiftUIAccessibilityTextResolver()
        #if os(macOS)
        fallbackFontProvider = OpenSwiftUIFallbackFontProvider()
        systemAccentValueProvider = MacSystemAccentValueProvider.self
        #endif
        resolvedTextProvider = OpenSwiftUIResolvedTextProvider.self
        hasSystemOpenURLAction = true
        #if os(iOS) || os(visionOS)
        bridgedEnvironmentResolver = UITraitBridgedEnvironmentResolver.self
        #if OPENSWIFTUI_LINK_COREUI
        let idiom = traitCollection?.userInterfaceIdiom ?? UIDevice.current.userInterfaceIdiom
        cuiAssetIdiom = _CUIIdiomForIdiom(idiom).rawValue
        cuiAssetSubtype = Int(_CUISubtypeForIdiom(idiom).rawValue)
        cuiAssetMatchTypes = CatalogAssetMatchType.defaultValue(idiom: _CUIIdiomForIdiom(idiom).rawValue)
        #endif
        #endif
    }
}

// FIXME
import Foundation

struct OpenSwiftUIAccessibilityTextResolver: AccessibilityTextAttributeResolver {
    func resolveDefaultAttributes(
        _ attributes: inout [NSAttributedString.Key: Any]
    ) {
        #if canImport(UIKit)
        if let font = attributes[.font] as? UIFont {
            attributes[.coreAXFontName] = font.fontName
            attributes[.coreAXFontSize] = font.pointSize
            attributes[.coreAXFontFamily] = font.familyName
        }
        if let color = attributes[.foregroundColor] as? UIColor {
            attributes[.coreAXForegroundColor] = color.cgColor
        }
        if attributes[.strikethroughStyle] != nil {
            attributes[.coreAXStrikethrough] = true
        }
        if attributes[.underlineStyle] != nil {
            attributes[.coreAXUnderline] = true
        }
        if let paragraphStyle = attributes[.paragraphStyle] as? NSParagraphStyle {
            attributes[.coreAXAlignment] = paragraphStyle.alignment.rawValue
        }
        if let attachment = attributes[.attachment] as? NSTextAttachment {
            attributes[.coreAXAttachment] = attachment
        }
        if let link = attributes[.link] {
            attributes[.coreAXLink] = link
        }
        #elseif canImport(AppKit)
        if let font = attributes[.font] as? NSFont {
            attributes[.coreAXFontName] = font.fontName
            attributes[.coreAXFontSize] = font.pointSize
            attributes[.coreAXFontFamily] = font.familyName
        }
        if let color = attributes[.foregroundColor] as? NSColor {
            attributes[.coreAXForegroundColor] = color.cgColor
        }
        if attributes[.strikethroughStyle] != nil {
            attributes[.coreAXStrikethrough] = true
        }
        if attributes[.underlineStyle] != nil {
            attributes[.coreAXUnderline] = true
        }
        if let paragraphStyle = attributes[.paragraphStyle] as? NSParagraphStyle {
            attributes[.coreAXAlignment] = paragraphStyle.alignment.rawValue
        }
        if let attachment = attributes[.attachment] as? NSTextAttachment {
            attributes[.coreAXAttachment] = attachment
        }
        if let link = attributes[.link] {
            attributes[.coreAXLink] = link
        }
        #endif
    }

    func resolveTextStyleAttributes(
        _ attributes: inout [NSAttributedString.Key: Any],
        textStyle: Text.Style,
        environment: EnvironmentValues
    ) {
        guard let accessibility = textStyle.accessibility else {
            return
        }
        if let contentType = accessibility.contentType {
            attributes[.coreAXTextualContext] = contentType.rawValue
        }
        if let headingLevel = accessibility.headingLevel {
            attributes[.coreAXTextHeadingLevel] = headingLevel.rawValue
        }
        if let label = accessibility.label {
            attributes[.coreAXLabel] = label.resolveString(in: environment)
        }
        if let durationTimeMMSS = accessibility.durationTimeMMSS {
            attributes[.coreAXDurationTimeMMSS] = durationTimeMMSS
        }
    }

    func resolveAccessibilitySpeechAttributes(
        into attributes: inout [NSAttributedString.Key: Any],
        speechAttr: AccessibilitySpeechAttributes,
        environment: EnvironmentValues,
        includeDefaultAttributes: Bool
    ) {
        if let priority = speechAttr.announcementsPriority {
            attributes[.coreAXSpeechAnnouncementPriority] = priority.platformRawValue
        }
        if let alwaysIncludesPunctuation = speechAttr.alwaysIncludesPunctuation {
            attributes[.coreAXSpeechPunctuation] = alwaysIncludesPunctuation
        }
        if let spellsOutCharacters = speechAttr.spellsOutCharacters {
            attributes[.coreAXSpeechSpellOut] = spellsOutCharacters
        }
        if let adjustedPitch = speechAttr.adjustedPitch {
            attributes[.coreAXSpeechPitch] = adjustedPitch + 1.0
        }
        if let phonetic = speechAttr.phoneticRepresentation {
            attributes[.coreAXSpeechIPANotation] = phonetic
        }
        if includeDefaultAttributes,
           attributes[.coreAXSpeechLanguage] == nil,
           let languageCode = environment.locale.bcp47LanguageCode {
            attributes[.coreAXSpeechLanguage] = languageCode
        }
    }
}

struct OpenSwiftUIResolvedTextProvider: ResolvedTextProvider {
    static func defaultLinkColor(
        for environment: EnvironmentValues
    ) -> Color {
        .accentColor
    }

    static func updateImageTextAttachment(
        in attachment: NSTextAttachment,
        image: Image.Resolved
    ) {
        _openSwiftUIUnimplementedWarning()
    }

    static func updateWidgetTextAttachment(
        _ attachment: NSTextAttachment,
        namedImage: Image.NamedResolved
    ) {
        _openSwiftUIUnimplementedWarning()
    }
}

#if os(macOS)
struct OpenSwiftUIFallbackFontProvider: FallbackFontProvider {
    func makeFont(in env: EnvironmentValues) -> Font {
        Font._system(controlSize: env.controlSize)
    }
}

extension Font {
    static func _system(controlSize: ControlSize) -> Font {
        let size = NSFont.systemFontSize(for: NSControl.ControlSize(controlSize))
        return Font.system(size: size)
    }
}

// ID: F50FEC7433F4F726B3FD7F77709599DA
private struct TouchbarFallbackFontProvider: FallbackFontProvider {
    func makeFont(in env: EnvironmentValues) -> Font {
        Font.system(size: 15.0)
    }
}
#endif
