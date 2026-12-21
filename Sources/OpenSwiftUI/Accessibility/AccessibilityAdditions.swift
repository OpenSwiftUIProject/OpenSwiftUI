//
//  AccessibilityAdditions.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: F0090706A080B6CC8EC7D33D6ADC922D (SwiftUI)

import Foundation
import OpenCoreGraphicsShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUI_SPI
import libAccessibilityPrivate
#if canImport(ObjectiveC)
import ObjectiveC
#endif
import COpenSwiftUI

// MARK: - NSObject + AccessibilityNode

#if canImport(ObjectiveC)
@objc(OpenSwiftUIAccessibilityPrivate)
#endif
extension NSObject {
    var accessibilityNodeForPlatformElement: AccessibilityNode? {
        get {
            #if canImport(ObjectiveC)
            objc_getAssociatedObject(
                self,
                &accessibilityNodeForPlatformElementKey
            ) as? AccessibilityNode
            #else
            _openSwiftUIPlatformUnimplementedFailure()
            #endif
        }
        set {
            #if canImport(ObjectiveC)
            objc_setAssociatedObject(
                self,
                &accessibilityNodeForPlatformElementKey,
                newValue,
                .OBJC_ASSOCIATION_ASSIGN
            )
            #else
            _openSwiftUIPlatformUnimplementedFailure()
            #endif
        }
    }
}

private var accessibilityNodeForPlatformElementKey: UInt8 = 0

// MARK: - AccessibilityCore + Traversal

extension AccessibilityCore {
    struct TraversalOptions: OptionSet {
        var rawValue: UInt8

        static let forAutomation = TraversalOptions(rawValue: 1 << 0)
        static let sorted = TraversalOptions(rawValue: 1 << 1)
        static let flattenIgnored = TraversalOptions(rawValue: 1 << 2)
        static let sortByPriority = TraversalOptions(rawValue: 1 << 3)
    }

    static func queryFilter(
        elements: [AccessibilityNode],
        options: TraversalOptions
    ) -> [AccessibilityNode] {
        var result = elements
        if options.contains(.sortByPriority) {
            result = result.enumerated()
                .sorted { lhs, rhs in
                    let lp = lhs.element.sortPriority ?? 0
                    let rp = rhs.element.sortPriority ?? 0
                    if lp != rp {
                        return lp > rp
                    }
                    return lhs.offset < rhs.offset
                }
                .map(\.element)
        }
        if options.contains(.forAutomation) {
            result = result.filter { !$0.automationVisibility.resolvesToHidden }
        } else {
            result = result.filter { !$0.visibility.resolvesToHidden && !$0.isPlaceholderOrIgnored }
            let modalElements = result.filter { $0.traits[.isModal, default: false] }
            if !modalElements.isEmpty {
                result = modalElements
            }
        }
        if options.contains(.flattenIgnored) {
            result = result.flatMap { node -> [AccessibilityNode] in
                if node.visibility[.ignored, default: false] {
                    return queryChildren(element: node, options: options)
                }
                return [node]
            }
        }
        return result
    }

    static func queryChildren(
        element: AccessibilityNode,
        options: TraversalOptions
    ) -> [AccessibilityNode] {
        let visibility: AccessibilityVisibility.Resolved?
        let layoutDirection: LayoutDirection?
        if options.contains(.forAutomation) {
            visibility = nil
            layoutDirection = nil
        } else {
            let resolved = element.impliedVisibility(consideringParent: true, with: nil)
            switch resolved {
            case .container:
                visibility = resolved
                layoutDirection = nil
            case .containerElement:
                visibility = resolved
                layoutDirection = element.environment.layoutDirection
            case .element, .hidden:
                return []
            }
        }
        var children = element.children
        if options.contains(.sorted) {
            children = children.sorted(
                with: layoutDirection,
                explicitPriorityOnly: false,
                parentVisibility: visibility
            )
        }
        return queryFilter(elements: children, options: options)
    }
}

// MARK: - Sequence + AccessibilityNode Sorting

extension Sequence where Element == AccessibilityNode {
    func sorted(
        with layoutDirection: LayoutDirection?,
        explicitPriorityOnly: Bool,
        parentVisibility: AccessibilityVisibility.Resolved?
    ) -> [AccessibilityNode] {
        sorted { lhs, rhs in
            let lp = lhs.sortPriority ?? 0
            let rp = rhs.sortPriority ?? 0
            if lp != rp {
                return lp > rp
            }
            guard !explicitPriorityOnly else {
                return false
            }
            let lhsGlobal = lhs.globalFrame
            let rhsGlobal = rhs.globalFrame
            let lhsFrame: CGRect
            let rhsFrame: CGRect
            let usedContentFrame: Bool
            if let lhsGlobal, let rhsGlobal {
                lhsFrame = lhsGlobal
                rhsFrame = rhsGlobal
                usedContentFrame = false
            } else {
                guard let lf = lhsGlobal ?? lhs.contentFrame(with: parentVisibility),
                      let rf = rhsGlobal ?? rhs.contentFrame(with: parentVisibility) else {
                    return false
                }
                lhsFrame = lf
                rhsFrame = rf
                usedContentFrame = true
            }
            let direction: LayoutDirection?
            if let layoutDirection {
                direction = layoutDirection
            } else if lhs.environment.layoutDirection == rhs.environment.layoutDirection {
                direction = lhs.environment.layoutDirection
            } else {
                direction = nil
            }
            let comparison = lhsFrame.compare(to: rhsFrame, layoutDirection: direction)
            if comparison == .orderedSame, !usedContentFrame,
               let lf = lhs.contentFrame(with: parentVisibility),
               let rf = rhs.contentFrame(with: parentVisibility) {
                return lf.compare(to: rf, layoutDirection: direction) == .orderedAscending
            }
            return comparison == .orderedAscending
        }
    }
}

// MARK: - CGRect + Accessibility Comparison

extension CGRect {
    func compare(to other: CGRect, layoutDirection: LayoutDirection?) -> ComparisonResult {
        if minY < other.midY, midY < other.maxY {
            // Horizontally aligned rows (overlapping vertically).
            if let layoutDirection {
                if minX < other.minX, maxX < other.maxX {
                    return layoutDirection == .rightToLeft ? .orderedDescending : .orderedAscending
                }
                if other.minX < minX, other.maxX < maxX {
                    return layoutDirection == .rightToLeft ? .orderedAscending : .orderedDescending
                }
                if width == other.width, height == other.height {
                    return .orderedSame
                }
            }
            if minY < other.minY { return .orderedAscending }
            if minY > other.minY { return .orderedDescending }
            if maxY < other.maxY { return .orderedAscending }
            if maxY > other.maxY { return .orderedDescending }
            return .orderedSame
        }
        if other.minY < midY, other.midY < maxY {
            return .orderedDescending
        }
        if minY < other.minY { return .orderedAscending }
        if minY > other.minY { return .orderedDescending }
        if maxY < other.maxY { return .orderedAscending }
        if maxY > other.maxY { return .orderedDescending }
        return .orderedSame
    }
}

// MARK: - Array + PlatformAccessibilityElement Merging

extension Array where Element == PlatformAccessibilityElement {
    func merge(
        with other: [PlatformAccessibilityElement],
        options: AccessibilityCore.TraversalOptions
    ) -> [PlatformAccessibilityElement] {
        guard !other.isEmpty else {
            return self
        }
        guard !isEmpty else {
            return other
        }
        var result = self
        if !options.contains(.sorted) {
            result.append(contentsOf: other)
            return result
        }
        #if canImport(UIKit)
        for element in other {
            if let index = result.firstIndex(where: { $0.compareGeometry(to: element) == .orderedDescending }) {
                result.insert(element, at: index)
            } else {
                result.append(element)
            }
        }
        #elseif os(macOS)
        func accessibilityFrame(of element: PlatformAccessibilityElement) -> CGRect {
            if let node = element as? AccessibilityNode {
                return node.accessibilityFrame()
            }
            if let rect = element.valueForAttribute(._NSAccessibilityFrameAttribute, asType: NSValue.self)?.rectValue {
                return rect
            }
            return .zero
        }
        for element in other {
            let elementFrame = accessibilityFrame(of: element)
            if let index = result.firstIndex(where: {
                let lhsFrame = accessibilityFrame(of: $0)
                // AppKit screen coordinates have origin at bottom-left, so higher maxY is visually above.
                let flippedLhs = CGRect(x: lhsFrame.minX, y: -lhsFrame.maxY, width: lhsFrame.width, height: lhsFrame.height)
                let flippedRhs = CGRect(x: elementFrame.minX, y: -elementFrame.maxY, width: elementFrame.width, height: elementFrame.height)
                return flippedLhs.compare(to: flippedRhs, layoutDirection: .leftToRight) == .orderedDescending
            }) {
                result.insert(element, at: index)
            } else {
                result.append(element)
            }
        }
        #else
        result.append(contentsOf: other)
        #endif
        return result
    }
}

// MARK: - ViewRendererHost + Accessibility Focus Containment

extension ViewRendererHost {
    func shouldNotifyForAccessibilityFocus(of element: PlatformAccessibilityElement) -> Bool {
        containsAccessibilityElement(element)
    }
}

// MARK: - AccessibilityTraitStorage + AXAutomationType

private let automationTypeMap: [(AccessibilityTrait, AXAutomationType)] = [
    (.isToggle, .toggle),
    (.isRadioButton, .radioButton),
    (.isRadioGroup, .radioGroup),
    (.isPopupButton, .popUpButton),
    (.isControlGroup, .segmentedControl),
    (.isCheckbox, .checkBox),
    (.isSwitch, .switch),
    (.isLink, .link),
    (.isButton, .button),
    (.isHeader, .staticText),
    (.isSearchField, .searchField),
    (.isImage, .image),
    (.isKeyboardKey, .key),
    (.isStaticText, .staticText),
    (.isSummaryElement, .staticText),
    (.isModal, .alert),
]

extension AccessibilityNullableOptionSet where T == AccessibilityTraitSet {
    var automationType: AXAutomationType? {
        for (trait, type) in automationTypeMap {
            if self[trait, default: false] {
                return type
            }
        }
        return nil
    }
}
