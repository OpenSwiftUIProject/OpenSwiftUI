//
//  TextFieldMenuIndicator.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: ABD92E5D62C7FF1805FB92A5368254D4 (SwiftUI)

#if os(macOS)
import Foundation
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - ComboBoxIndicatorWidgetDefinition

struct ComboBoxIndicatorWidgetDefinition {
    enum Variant {
        case normal
        case form
        case toolbar
    }

    struct Metrics {
        var width: CGFloat
    }

    var variant: Variant
    var isPressed: Bool
    var isEnabled: Bool
    var appearsActive: Bool
    var displayScale: CGFloat
    var controlSize: ControlSize
    var layoutDirection: LayoutDirection

    var metrics: Metrics {
        switch controlSize {
        case .mini:
            Metrics(width: 9.0)
        case .small:
            Metrics(width: 12.0)
        case .regular, .large, .extraLarge:
            Metrics(width: 16.0)
        }
    }
}

// TODO: ApplyMenuIndicatorAccessoryModifier (Blocked by HasTextInputSuggestions)
#endif
