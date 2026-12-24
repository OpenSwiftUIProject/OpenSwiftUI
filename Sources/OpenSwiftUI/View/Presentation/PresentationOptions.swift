//
//  PresentationOptions.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 71331E1C6C76BEBE543E8AAF4D013EB6 (SwiftUI?)

import OpenSwiftUICore

// MARK: - EnvironmentValues + popoverAutomaticallyDismissesWhenScrolledOutOfView

#if OPENSWIFTUI_XCFRAMEWORK_BUILD
extension EnvironmentValues {
    var popoverAutomaticallyDismissesWhenScrolledOutOfView: Bool? {
        get { self[__Key_popoverAutomaticallyDismissesWhenScrolledOutOfView.self] }
        set { self[__Key_popoverAutomaticallyDismissesWhenScrolledOutOfView.self] = newValue }
    }

    private struct __Key_popoverAutomaticallyDismissesWhenScrolledOutOfView: EnvironmentKey {
        static var defaultValue: Bool? { nil }
    }
}
#else
extension EnvironmentValues {
    @Entry var popoverAutomaticallyDismissesWhenScrolledOutOfView: Bool?
}
#endif
