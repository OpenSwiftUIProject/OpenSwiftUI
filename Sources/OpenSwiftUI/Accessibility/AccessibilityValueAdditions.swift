//
//  AccessibilityValueAdditions.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

import OpenSwiftUICore
#if os(macOS)
import AppKit
#endif
import OpenSwiftUI_SPI

// MARK: - AccessibilityValueStorage + Implied Role

extension AccessibilityValueStorage {
    func impliedRole(for traits: AccessibilityTraitStorage) -> AccessibilityRole? {
        guard let type = value?.type else {
            return nil
        }
        switch type {
        case .disclosure:
            if traits[.isHeader, default: false] {
                return nil
            }
            #if os(macOS)
            return AccessibilityRole(resolved: .init(
                role: .disclosureTriangle,
                subrole: nil,
                traits: .none
            ))
            #else
            return AccessibilityRole(resolved: .init(
                traits: .none,
                automationType: .disclosureTriangle
            ))
            #endif
        case .toggle:
            if traits[.isRadioButton, default: false] {
                let radioButtonTraits = AXOpenSwiftUITraits(
                    rawValue: AXOpenSwiftUITraits.button.rawValue | AXOpenSwiftUITraits.radioButton.rawValue
                )
                #if os(macOS)
                return AccessibilityRole(resolved: .init(
                    role: .radioButton,
                    subrole: nil,
                    traits: radioButtonTraits
                ))
                #else
                return AccessibilityRole(resolved: .init(
                    traits: radioButtonTraits,
                    automationType: .radioButton
                ))
                #endif
            }
            guard traits[.isToggle] == nil else {
                return nil
            }
            if traits[.isCheckbox, default: false] {
                #if os(macOS)
                return AccessibilityRole(resolved: .init(
                    role: .checkBox,
                    subrole: nil,
                    traits: .toggle
                ))
                #else
                return AccessibilityRole(resolved: .init(
                    traits: .toggle,
                    automationType: .checkBox
                ))
                #endif
            }
            if traits[.isSwitch, default: false] {
                #if os(macOS)
                return AccessibilityRole(resolved: .init(
                    role: .checkBox,
                    subrole: .switch,
                    traits: .toggle
                ))
                #else
                return AccessibilityRole(resolved: .init(
                    traits: .toggle,
                    automationType: .switch
                ))
                #endif
            }
            if traits[.isButton, default: true] {
                let toggleButtonTraits = AXOpenSwiftUITraits(
                    rawValue: AXOpenSwiftUITraits.toggle.rawValue | AXOpenSwiftUITraits.button.rawValue
                )
                #if os(macOS)
                return AccessibilityRole(resolved: .init(
                    role: .checkBox,
                    subrole: .toggle,
                    traits: toggleButtonTraits
                ))
                #else
                return AccessibilityRole(resolved: .init(
                    traits: toggleButtonTraits,
                    automationType: .toggle
                ))
                #endif
            }
            return nil
        case .slider:
            #if os(macOS)
            return AccessibilityRole(resolved: .init(
                role: .slider,
                subrole: nil,
                traits: .adjustable
            ))
            #else
            return AccessibilityRole(resolved: .init(
                traits: .adjustable,
                automationType: .slider
            ))
            #endif
        case .stepper:
            #if os(macOS)
            return AccessibilityRole(resolved: .init(
                role: .incrementor,
                subrole: nil,
                traits: .adjustable
            ))
            #else
            return AccessibilityRole(resolved: .init(
                traits: .adjustable,
                automationType: .stepper
            ))
            #endif
        case .progress:
            #if os(macOS)
            return AccessibilityRole(resolved: .init(
                role: isBounded ? .progressIndicator : .busyIndicator,
                subrole: nil,
                traits: .none
            ))
            #else
            return AccessibilityRole(resolved: .init(
                traits: .none,
                automationType: isBounded ? .progressIndicator : .activityIndicator
            ))
            #endif
        default:
            return nil
        }
    }
}

// MARK: - View + AccessibilityValue

extension View {
    func accessibilityValue(
        _ storage: AccessibilityValueStorage
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility(AccessibilityProperties.ValueKey.self, storage)
    }
}

// MARK: - ModifiedContent + AccessibilityValue

extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    func accessibilityValue(
        _ storage: AccessibilityValueStorage
    ) -> ModifiedContent<Content, Modifier> {
        update(AccessibilityProperties.ValueKey.self, combining: storage)
    }

    func accessibilityValue<V>(
        _ value: V,
        description: Text? = nil
    ) -> ModifiedContent<Content, Modifier> where V: AccessibilityValue, V: Codable {
        accessibilityValue(AccessibilityValueStorage(value, description: description))
    }
}

// MARK: - AccessibilitySetValueAction

struct AccessibilitySetValueAction: AccessibilityAction {
    typealias Value = AccessibilityNumber

    func impliedRole(for traits: AccessibilityTraitStorage) -> AccessibilityRole? {
        nil
    }
}

extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    func accessibilitySetValueAction(
        _ handler: @escaping (AccessibilityNumber) -> Void
    ) -> ModifiedContent<Content, Modifier> {
        accessibilityAction(AccessibilitySetValueAction(), handler)
    }
}
