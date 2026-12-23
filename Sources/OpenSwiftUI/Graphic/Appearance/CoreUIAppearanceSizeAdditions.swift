//
//  CoreUIAppearanceSizeAdditions.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#if os(macOS) && OPENSWIFTUI_LINK_COREUI
import CoreUI
import OpenSwiftUICore

extension ControlSize {
    var coreUIControlSize: CFString {
        switch self {
        case .mini:
            kCUISizeMini
        case .small:
            kCUISizeSmall
        case .regular:
            kCUISizeRegular
        case .large, .extraLarge:
            kCUISizeLarge
        }
    }
}
#endif
