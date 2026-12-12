//
//  SubmenuMenuButtonStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

import OpenSwiftUICore

// MARK: - SubmenuMenuButtonStyle

@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
struct SubmenuMenuButtonStyle: MenuButtonStyle {
    func _body(configuration: _Configuration) -> some View {
        configuration.label.platformItemChildren {
            configuration.content
        }
    }
}
