//
//  SystemSegmentedControl.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

import Foundation
@_spi(Private)
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - SystemSegmentItem

struct SystemSegmentItem {
    var base: PlatformItemList.Item

    var accessibilityIdentifier: String? {
        base.accessibility?.properties.identifierStorage?.value
    }

    var accessibilityHint: String? {
        guard let accessibility = base.accessibility else {
            return nil
        }
        return AccessibilityCore.textsResolvedToPlainText(
            accessibility.properties.hints,
            in: accessibility.environment
        )
    }
}

#if os(iOS) || os(visionOS) || os(macOS)
extension SystemSegmentItem: Hashable {
    static func == (lhs: Self, rhs: Self) -> Bool {
        guard lhs.base.text?.string == rhs.base.text?.string,
              lhs.base.image === rhs.base.image,
              lhs.base.accessibility?.resolvedPlainTextLabel == rhs.base.accessibility?.resolvedPlainTextLabel,
              lhs.base.accessibility?.properties.identifierStorage == rhs.base.accessibility?.properties.identifierStorage,
              lhs.base.isEnabled == rhs.base.isEnabled,
              lhs.base.keyboardShortcut == rhs.base.keyboardShortcut else {
            return false
        }
        #if os(macOS)
        return lhs.base.tooltip == rhs.base.tooltip
        #else
        return true
        #endif
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(base.text?.string)
        hasher.combine(base.image)
        hasher.combine(base.isEnabled)
        hasher.combine(base.keyboardShortcut)
        #if os(macOS)
        hasher.combine(base.tooltip)
        #endif
    }
}

extension PlatformItemList.Item {
    var accessibilityEffectiveText: NSAttributedString? {
        // TODO: AccessibilityCore.textsResolvedToAttributedText / resolveAttributedTextAttributes
        if let resolvedLabel = accessibility?.resolvedPlainTextLabel {
            return NSAttributedString(string: resolvedLabel)
        }
        return text
    }
}

extension PlatformItemList.Item.Accessibility {
    var resolvedPlainTextLabel: String? {
        guard let labelStorage = properties.labelStorage else {
            return nil
        }
        return AccessibilityCore.textsResolvedToPlainText(
            labelStorage.texts,
            in: environment
        )
    }
}
#else

// MARK: - Fallback SystemSegmentedControlStyle

extension AnySegmentedControlStyle {
    static let `default` = Self(SystemSegmentedControlStyle())
}

private struct SystemSegmentedControlStyle: SegmentedControlStyle {
    func body(configuration: ResolvedSegmentedControl) -> some View {
        HStack {
            ForEach(configuration.segments) { segment in
                Button {
                    configuration.selectedIndex.wrappedValue = configuration.segments.firstIndex { $0.id == segment.id }
                } label: {
                    segment
                }
                .disabled(!segment[IsSelectionEnabledTraitKey.self])
            }
        }
    }
}
#endif
