//
//  NSAttributedString+Accessibility.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 2BDB458C6E5F105189088F0894A913CC (SwiftUICore)

package import Foundation

// MARK: - Accessibility + Text resolve [WIP]

extension AccessibilityCore {
    package static func textResolvesToEmpty(
        _ text: Text,
        in environment: EnvironmentValues
    ) -> Bool {
        guard let storedAccessibilityLabel = text.storedAccessibilityLabel else {
            return text.resolvesToEmpty(in: environment, with: .includeAccessibility)
        }
        return textResolvesToEmpty(storedAccessibilityLabel, in: environment)
    }

    package static func textsResolveToEmpty(
        _ texts: [Text],
        in environment: EnvironmentValues
    ) -> Bool {
        texts.allSatisfy { textResolvesToEmpty($0, in: environment) }
    }

    package static func textResolvedToPlainText(
        _ text: Text,
        in environment: EnvironmentValues,
        updateResolvableAttributes: Bool = false,
        resolveSuffix: Bool = false,
        idiom: AnyInterfaceIdiom? = nil
    ) -> String {
        guard let storedAccessibilityLabel = text.storedAccessibilityLabel else {
            _openSwiftUIUnimplementedFailure()
        }
        return textResolvedToPlainText(
            storedAccessibilityLabel,
            in: environment,
            updateResolvableAttributes: updateResolvableAttributes,
            resolveSuffix: resolveSuffix,
            idiom: idiom
        )
    }

    package static func textsResolvedToPlainText(
        _ texts: [Text],
        in environment: EnvironmentValues,
        updateResolvableAttributes: Bool = false,
        resolveSuffix: Bool = false,
        idiom: AnyInterfaceIdiom? = nil,
        separator: String = ", "
    ) -> String? {
        _openSwiftUIUnimplementedWarning()
        return nil
    }

    package static func textResolvedToAttributedText(
        _ text: Text,
        in environment: EnvironmentValues,
        includeResolvableAttributes: Bool = false,
        includeDefaultAttributes: Bool = true,
        updateResolvableAttributes: Bool = true,
        resolveSuffix: Bool = false,
        idiom: AnyInterfaceIdiom? = nil
    ) -> NSAttributedString? {
        _openSwiftUIUnimplementedWarning()
        return nil
    }

    @discardableResult
    package static func resolveAttributedTextAttributes(
        in string: inout NSAttributedString,
        environment: EnvironmentValues,
        includeResolvableAttributes: Bool = false
    ) -> Bool {
        _openSwiftUIUnimplementedWarning()
        return false
    }

    package static func resolveAttributedTextAttributes(
        _ attributes: inout [NSAttributedString.Key: Any],
        environment: EnvironmentValues
    ) {
        environment.accessibilityTextAttributeResolver?
            .resolveDefaultAttributes(&attributes)
    }

    package static func resolveAccessibilitySpeechAttributes(
        into attributes: inout [NSAttributedString.Key: Any],
        speechAttr: AccessibilitySpeechAttributes,
        environment: EnvironmentValues,
        includeDefaultAttributes: Bool = true
    ) {
        environment.accessibilityTextAttributeResolver?
            .resolveAccessibilitySpeechAttributes(
                into: &attributes,
                speechAttr: speechAttr,
                environment: environment,
                includeDefaultAttributes: includeDefaultAttributes
            )
    }

    package static func textsResolvedToAttributedText(
        _ texts: [Text],
        in environment: EnvironmentValues,
        includeResolvableAttributes: Bool = false,
        includeDefaultAttributes: Bool = true,
        updateResolvableAttributes: Bool = true,
        resolveSuffix: Bool = false,
        idiom: AnyInterfaceIdiom? = nil,
        separator: String = ", "
    ) -> NSAttributedString? {
        var resolvedTexts = texts.compactMap {
            textResolvedToAttributedText(
                $0,
                in: environment,
                includeResolvableAttributes: includeResolvableAttributes,
                includeDefaultAttributes: includeDefaultAttributes,
                updateResolvableAttributes: updateResolvableAttributes,
                resolveSuffix: resolveSuffix,
                idiom: idiom
            )
        }
        guard !resolvedTexts.isEmpty else {
            return nil
        }
        let result = NSMutableAttributedString()
        while !resolvedTexts.isEmpty {
            let text = resolvedTexts.removeFirst()
            guard text.length > 0 else {
                continue
            }
            if result.length > 0 {
                result.append(NSAttributedString(string: separator))
            }
            result.append(text)
        }
        return result
    }
}

extension Text {
    package func accessibilityResolvedText(
        in environment: EnvironmentValues,
        idiom: AnyInterfaceIdiom? = nil
    ) -> AccessibilityText? {
        AccessibilityText(self, environment: environment, idiom: idiom)
    }
}

// MARK: - Text.Style + AccessibilityTextAttributes

extension Text.Style {
    package func resolveAccessibilityTextAttributes(
        into attributes: inout [NSAttributedString.Key: Any],
        environment: EnvironmentValues
    ) {
        environment.accessibilityTextAttributeResolver?
            .resolveTextStyleAttributes(
                &attributes,
                textStyle: self,
                environment: environment
            )
        AccessibilityCore.resolveAttributedTextAttributes(
            &attributes,
            environment: environment
        )
    }
}

// MARK: - AccessibilityTextAttributeResolver

package protocol AccessibilityTextAttributeResolver {
    func resolveDefaultAttributes(
        _: inout [NSAttributedString.Key: Any]
    )

    func resolveTextStyleAttributes(
        _: inout [NSAttributedString.Key: Any],
        textStyle: Text.Style,
        environment: EnvironmentValues
    )

    func resolveAccessibilitySpeechAttributes(
        into attributes: inout [NSAttributedString.Key: Any],
        speechAttr: AccessibilitySpeechAttributes,
        environment: EnvironmentValues,
        includeDefaultAttributes: Bool
    )
}

extension EnvironmentValues {
    private struct AccessibilityTextAttributeResolverKey: EnvironmentKey {
        static let defaultValue: (any AccessibilityTextAttributeResolver)? = nil
    }

    package var accessibilityTextAttributeResolver: (any AccessibilityTextAttributeResolver)? {
        get { self[AccessibilityTextAttributeResolverKey.self] }
        set { self[AccessibilityTextAttributeResolverKey.self] = newValue }
    }
}

// MARK: - NSAttributedString + AX [WIP]

extension NSAttributedString {
    convenience package init(axAttributedString: String) {
        _openSwiftUIUnimplementedFailure()
    }
}

// MARK: - AX AttributedString Keys

extension NSAttributedString.Key {
    package static var coreAXForegroundColor: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilityTokenForegroundColor") : .init("AXForegroundColor")
    }

    package static var coreAXFontName: NSAttributedString.Key {
        .init("UIAccessibilityTokenFontName")
    }

    package static var coreAXFontSize: NSAttributedString.Key {
        .init("UIAccessibilityTokenFontSize")
    }

    package static var coreAXFontFamily: NSAttributedString.Key {
        .init("UIAccessibilityTokenFontFamily")
    }

    package static var coreAXStrikethrough: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilityTokenStrikethrough") : .init("AXStrikethrough")
    }

    package static var coreAXUnderline: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilityTokenUnderline") : .init("AXUnderline")
    }

    package static var coreAXAlignment: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilityTokenParagraphAlignment") : .init("AXATextAlignmentValue")
    }

    package static var coreAXAttachment: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilityTokenAttachment") : .init("AXAttachment")
    }

    package static var coreAXLink: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilityTokenLink") : .init("AXLink")
    }

    package static var coreAXTextHeadingLevel: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilityTextAttributeHeadingLevel") : .init("AXHeadingLevel")
    }

    package static var coreAXSpeechPitch: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilitySpeechAttributePitch") : .init("AXPitch")
    }

    package static var coreAXSpeechPunctuation: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilitySpeechAttributePunctuation") : .init("AXPunctuation")
    }

    package static var coreAXSpeechSpellOut: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilitySpeechAttributeSpellOut") : .init("AXSpellOut")
    }

    package static var coreAXSpeechIPANotation: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilitySpeechAttributeIPANotation") : .init("AXIPANotation")
    }

    package static var coreAXTextualContext: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilityTextAttributeContext") : .init("AXTextualContext")
    }

    package static var coreAXSpeechAnnouncementPriority: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilitySpeechAttributeAnnouncementPriority") : .init("AXAnnouncementPriority")
    }

    package static var coreAXSpeechLanguage: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilitySpeechAttributeLanguage") : .init("AXLanguage")
    }

    package static let coreAXLabel: NSAttributedString.Key = .init("OpenSwiftUI.accessibilityLabel")

    package static var coreAXDurationTimeMMSS: NSAttributedString.Key {
        isUIKitBased() ? .init("UIAccessibilityTokenDurationTimeMMSS") : .init("AXTokenDurationTimeMMSS")
    }
}

extension NSAttributedString.Key {
    package var isAccessibilityAttribute: Bool {
        rawValue.hasPrefix(isUIKitBased() ? "UIAccessibility" : "AX")
    }
}
