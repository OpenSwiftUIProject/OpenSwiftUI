//
//  AccessibilityCoreUserSettings.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#if canImport(UIKit)
import Accessibility
import Foundation
import libAccessibilityPrivate
package import OpenSwiftUICore

extension AccessibilityCore {
    package enum UserSettings {
        package static let visualDidChangeNotifications: [Foundation.Notification.Name] = [
            UIAccessibility.differentiateWithoutColorDidChangeNotification,
            UIAccessibility.reduceTransparencyStatusDidChangeNotification,
            UIAccessibility.reduceMotionStatusDidChangeNotification,
            UIAccessibility.invertColorsStatusDidChangeNotification,
            UIAccessibility.darkerSystemColorsStatusDidChangeNotification,
            UIAccessibility.buttonShapesEnabledStatusDidChangeNotification,
            UIAccessibility.prefersCrossFadeTransitionsStatusDidChange,
            .axsIncreaseButtonLegibility,
            UILargeContentViewerInteraction.enabledStatusDidChangeNotification,
        ]

        package static let settingsNotifications: [Foundation.Notification.Name] = [
            AccessibilitySettings.animatedImagesEnabledDidChangeNotification,
            .axsPhotosensitiveMitigationEnabled,
        ]

        package static let didChangeNotifications: [Foundation.Notification.Name] = {
            var notifications = settingsNotifications
            notifications.append(contentsOf: visualDidChangeNotifications)
            notifications.append(contentsOf: AccessibilityTechnology.allCases.compactMap { technology -> Foundation.Notification.Name? in
                switch technology {
                case .voiceOver:
                    return UIAccessibility.voiceOverStatusDidChangeNotification
                case .switchControl:
                    return UIAccessibility.switchControlStatusDidChangeNotification
                case .fullKeyboardAccess:
                    return .axsFullKeyboardAccessEnabled
                case .voiceControl:
                    return .axsCommandAndControlEnabled
                case .hoverText:
                    return .axsHoverTextEnabled
                case .assistiveAccess:
                    return nil
                }
            })
            return notifications
        }()

        package static func resolve(into environment: inout EnvironmentValues) {
            environment.accessibilityDifferentiateWithoutColor = UIAccessibility.shouldDifferentiateWithoutColor
            environment.accessibilityReduceTransparency = UIAccessibility.isReduceTransparencyEnabled
            environment.accessibilityReduceMotion = UIAccessibility.isReduceMotionEnabled
            environment.accessibilityInvertColors = UIAccessibility.isInvertColorsEnabled
            environment.accessibilityPrefersCrossFadeTransitions = UIAccessibility.prefersCrossFadeTransitions
            environment.accessibilityShowButtonShapes = UIAccessibility.buttonShapesEnabled
            environment.accessibilityDimFlashingLights = _AXSPhotosensitiveMitigationEnabled()
            environment.accessibilityPlayAnimatedImages = AccessibilitySettings.animatedImagesEnabled
            environment.accessibilityEnabledTechnologies = .enabledTechnologies
            environment._accessibilityLargeContentViewerEnabled = UILargeContentViewerInteraction.isEnabled
            environment._accessibilityQuickActionsEnabled = false
            environment.accessibilityPrefersOnOffLabels = _AXSIncreaseButtonLegibility()
        }
    }
}

// MARK: - AccessibilityTechnologies + enabledTechnologies

extension AccessibilityTechnologies {
    package static var enabledTechnologies: AccessibilityTechnologies {
        let enabled = AccessibilityTechnology.allCases.filter { technology in
            switch technology {
            case .voiceOver: UIAccessibility.isVoiceOverRunning
            case .switchControl: UIAccessibility.isSwitchControlRunning
            case .fullKeyboardAccess: _AXSFullKeyboardAccessEnabled()
            case .voiceControl: _AXSCommandAndControlEnabled()
            #if os(visionOS)
            case .hoverText: false
            #else
            case .hoverText: _AXSHoverTextEnabled()
            #endif
            case .assistiveAccess: AXAssistiveAccessEnabled()
            }
        }
        return AccessibilityTechnologies(list: enabled)
    }
}

// MARK: - Private C functions

@_silgen_name("_AXSIncreaseButtonLegibility")
private func _AXSIncreaseButtonLegibility() -> Bool

@_silgen_name("_AXSCommandAndControlEnabled")
private func _AXSCommandAndControlEnabled() -> Bool

// libAccessibility does not export _AXSHoverTextEnabled on visionOS.
#if !os(visionOS)
@_silgen_name("_AXSHoverTextEnabled")
private func _AXSHoverTextEnabled() -> Bool
#endif

@_silgen_name("AXAssistiveAccessEnabled")
private func AXAssistiveAccessEnabled() -> Bool

#elseif os(macOS)
import Accessibility
import AppKit
import COpenSwiftUI
import Foundation
import libAccessibilityPrivate
package import OpenSwiftUICore

extension AccessibilityCore {
    package enum UserSettings {
        package static let visualDidChangeNotifications: [Foundation.Notification.Name] = [
            NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
        ]

        package static let settingsNotifications: [Foundation.Notification.Name] = [
            AccessibilitySettings.animatedImagesEnabledDidChangeNotification,
            .axsPhotosensitiveMitigationEnabled,
        ]

        package static let didChangeNotifications: [Foundation.Notification.Name] = {
            _ = AppKitAccessibilityNotificationBridge.shared
            var notifications = settingsNotifications
            notifications.append(contentsOf: visualDidChangeNotifications)
            notifications.append(contentsOf: AccessibilityTechnology.allCases.compactMap { technology -> Foundation.Notification.Name? in
                switch technology {
                case .voiceOver:
                    return NSWorkspace.voiceOverStatusChangedNotification
                case .switchControl:
                    return NSWorkspace.switchControlStatusChangedNotification
                case .fullKeyboardAccess:
                    return NSWorkspace.fullKeyboardAccessStatusChangedNotification
                case .voiceControl:
                    return NSWorkspace.voiceControlStatusChangedNotification
                case .hoverText:
                    return NSWorkspace.hoverTextStatusChangedNotification
                case .assistiveAccess:
                    return nil
                }
            })
            return notifications
        }()

        package static func resolve(into environment: inout EnvironmentValues) {
            let workspace = NSWorkspace.shared
            environment.accessibilityDifferentiateWithoutColor = workspace.accessibilityDisplayShouldDifferentiateWithoutColor
            environment.accessibilityReduceTransparency = workspace.accessibilityDisplayShouldReduceTransparency
            environment.accessibilityReduceMotion = workspace.accessibilityDisplayShouldReduceMotion
            environment.accessibilityInvertColors = workspace.accessibilityDisplayShouldInvertColors
            environment.accessibilityPrefersCrossFadeTransitions = workspace.accessibilityDisplayShouldReduceMotion
            environment.accessibilityShowButtonShapes = workspace.accessibilityDisplayShouldShowToolbarButtonShapes
            environment.accessibilityDimFlashingLights = _AXSPhotosensitiveMitigationEnabled()
            environment.accessibilityPlayAnimatedImages = AccessibilitySettings.animatedImagesEnabled
            environment.accessibilityEnabledTechnologies = .enabledTechnologies
            environment._accessibilityLargeContentViewerEnabled = false
            environment._accessibilityQuickActionsEnabled = false
            environment.accessibilityPrefersOnOffLabels = workspace.accessibilityDisplayShouldDifferentiateWithoutColor
            environment.accessibilityReduceHoverReveal = workspace.accessibilityDisplayShouldReduceHoverReveal
        }
    }
}
#endif
