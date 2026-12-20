//
//  UIKitAccessibilityElement.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 3C7AF504FA4CEF7EE494A3E79973D8BB (SwiftUI)

#if os(iOS) || os(visionOS)
import Accessibility
import COpenSwiftUI
import Foundation
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUI_SPI
import UIKit
import libAccessibilityPrivate

// MARK: - AccessibilityNode + UIAccessibility

extension AccessibilityNode: UIAccessibilityIdentification {
    override var isAccessibilityElement: Bool {
        get {
            switch impliedVisibility(consideringParent: false, with: nil) {
            case .element:
                true
            case .containerElement, .container, .hidden:
                false
            }
        }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityTraits: UIAccessibilityTraits {
        get {
            var rawValue = resolvedTraits.rawValue
            if let platformElement {
                rawValue |= platformElement.accessibilityTraits.rawValue
            }
            return UIAccessibilityTraits(rawValue: rawValue)
        }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityLabel: String? {
        get { resolvedPlainTextLabel }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityAttributedLabel: NSAttributedString? {
        get { resolvedAttributedLabel }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityUserInputLabels: [String]! {
        get {
            guard let labels = properties.inputLabels else {
                return super.accessibilityUserInputLabels
            }
            return labels.map {
                AccessibilityCore.textResolvedToPlainText($0, in: environment)
            }
        }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityAttributedUserInputLabels: [NSAttributedString]! {
        get {
            guard let labels = properties.inputLabels else {
                return super.accessibilityAttributedUserInputLabels
            }
            return labels.compactMap {
                AccessibilityCore.textResolvedToAttributedText($0, in: environment)
            }
        }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityValue: String? {
        get { resolvedPlainTextValue }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityAttributedValue: NSAttributedString? {
        get { resolvedAttributedValue }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityHint: String? {
        get { resolvedPlainTextHint }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityAttributedHint: NSAttributedString? {
        get { resolvedAttributedHint }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityLanguage: String? {
        get { properties.locale?.bcp47LanguageCode ?? super.accessibilityLanguage }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityTextualContext: UIAccessibilityTextualContext? {
        get {
            properties.textContentType?.platformValue ?? super.accessibilityTextualContext
        }
        set { _openSwiftUIEmptyStub() }
    }

    @objc var accessibilityIdentifier: String? {
        get { properties.identifierStorage?.value }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityFrame: CGRect {
        get {
            guard let frame = contentFrame(with: nil),
                  let view = viewRendererHost as? UIView,
                  let window = view.window else {
                return super.accessibilityFrame
            }
            return UIAccessibility.convertToScreenCoordinates(frame, in: window)
        }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityPath: UIBezierPath? {
        get {
            guard let contentPath else {
                return super.accessibilityPath
            }
            let bezierPath = UIBezierPath(cgPath: contentPath.cgPath)
            guard let view = viewRendererHost as? UIView,
                  let window = view.window else {
                return super.accessibilityPath
            }
            return UIAccessibility.convertToScreenCoordinates(bezierPath, in: window)
        }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityElements: [Any]? {
        get {
            AccessibilityCore.queryChildren(element: self, options: .sorted)
                .map(\.representedElement)
        }
        set { _openSwiftUIEmptyStub() }
    }

    @objc var _accessibilityNodeChildrenUnsorted: [Any]? {
        AccessibilityCore.queryChildren(element: self, options: [])
            .map(\.representedElement)
    }

    override var automationElements: [Any]? {
        get {
            AccessibilityCore.queryChildren(element: self, options: .forAutomation)
                .map(\.representedElement)
        }
        set { _openSwiftUIEmptyStub() }
    }

    override func accessibilityContainer() -> Any? {
        if let parent = accessibilityParent(options: []) {
            return parent
        }
        if let host = viewRendererHost {
            return host
        }
        return super.accessibilityContainer()
    }

    private func accessibilityParent(
        options: AccessibilityCore.TraversalOptions
    ) -> Any? {
        if let parent {
            if !options.contains(.forAutomation), parent.visibility[.host, default: false] {
                return parent.accessibilityParent(options: options)
            }
            // TODO: Return scrollView.host when HostingScrollView is implemented.
            return parent
        }
        if let view = viewRendererHost as? UIView,
           visibility[.host, default: false] {
            return view
        }
        return nil
    }

    override var accessibilityActivationPoint: CGPoint {
        get {
            // TODO: Resolve explicit/child activationPoint once AccessibilityNode.activationPoint is implemented.
            let frame = accessibilityFrame
            return CGPoint(
                x: frame.origin.x + frame.width * 0.5,
                y: frame.origin.y + frame.height * 0.5
            )
        }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityViewIsModal: Bool {
        get { properties[trait: .isModal] ?? super.accessibilityViewIsModal }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityElementsHidden: Bool {
        get {
            impliedVisibility(consideringParent: false, with: nil) == .hidden
        }
        set { _openSwiftUIEmptyStub() }
    }

    override var shouldGroupAccessibilityChildren: Bool {
        get {
            switch impliedVisibility(consideringParent: true, with: nil) {
            case .container, .containerElement:
                true
            case .element, .hidden:
                false
            }
        }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityContainerType: UIAccessibilityContainerType {
        get { resolvedContainerType ?? super.accessibilityContainerType }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityRespondsToUserInteraction: Bool {
        get { resolvedIsInteractive ?? super.accessibilityRespondsToUserInteraction }
        set { _openSwiftUIEmptyStub() }
    }

    override var accessibilityCustomActions: [UIAccessibilityCustomAction]? {
        get {
            let actions = namedActions.map { resolved in
                UIAccessibilityCustomAction(attributedName: resolved.name) { [weak self] _ in
                    self?.sendAction(named: resolved.name.string) ?? false
                }
            }
            return actions.isEmpty ? nil : actions
        }
        set { _openSwiftUIEmptyStub() }
    }

    override func accessibilityActivate() -> Bool {
        sendAction(.default)
    }

    @objc func _accessibilitySupportsActivateAction() -> Bool {
        hasAction(.default)
    }

    override func accessibilityIncrement() {
        _ = sendAction(AccessibilityAdjustableAction(continuous: false), value: .increment)
    }

    override func accessibilityDecrement() {
        _ = sendAction(AccessibilityAdjustableAction(continuous: false), value: .decrement)
    }

    override func accessibilityPerformEscape() -> Bool {
        sendAction(.escape)
    }

    @objc func _accessibilityCanPerformEscapeAction() -> Bool {
        hasAction(.escape)
    }

    @objc func _accessibilitySortPriority() -> Int {
        guard let sortPriority = properties.sortPriority else {
            return 0
        }
        let clamped = min(max(sortPriority, Double(Int.min)), Double(Int.max))
        return Int(clamped)
    }

    @objc var _accessibilityIsHostNode: Bool {
        visibility[.host, default: false]
    }

    @objc var _accessibilityNodeRepresentedElement: Any? {
        platformElement
    }

    override func _accessibilityAutomationType() -> AXAutomationType {
        let traits = properties.traits
        if let explicit = properties.explicitAutomationType {
            return explicit
        }
        if let value = properties.value,
           let role = value.impliedRole(for: traits),
           let type = role.resolved.automationType {
            return type
        }
        for action in properties.actions {
            if let role = action.impliedRole(for: traits),
               let type = role.resolved.automationType {
                return type
            }
        }
        if let type = traits.automationType {
            return type
        }
        if NSClassFromString("AXUIKitGlue") != nil {
            return super._accessibilityAutomationType()
        }
        return .unknown
    }

    @objc func _accessibilityRoleDescription() -> String? {
        resolvedPlainText(properties.roleDescription)
    }
}

// MARK: - AccessibilityTextContentType + UIAccessibilityTextualContext

extension AccessibilityTextContentType {
    var platformValue: UIAccessibilityTextualContext? {
        switch rawValue {
        case .plain: nil
        case .console: .console
        case .fileSystem: .fileSystem
        case .messaging: .messaging
        case .narrative: .narrative
        case .sourceCode: .sourceCode
        case .spreadsheet: .spreadsheet
        case .wordProcessing: .wordProcessing
        }
    }
}
#endif
