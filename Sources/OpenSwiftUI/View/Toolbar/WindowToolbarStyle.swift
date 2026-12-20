//
//  WindowToolbarStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 2E1763F29582B40676AFBCD6CC82217B (SwiftUI)

import OpenSwiftUICore

// MARK: - WindowToolbarConfiguration

struct WindowToolbarConfiguration: Equatable {
    var titleMode: ToolbarTitleDisplayMode?
    var titleVisibility: Visibility?
    var labelStyle: ToolbarLabelStyle.Data?
}

extension EnvironmentValues {
    private struct WindowToolbarConfigurationKey: EnvironmentKey {
        static let defaultValue = WindowToolbarConfiguration()
    }

    var windowToolbarConfiguration: WindowToolbarConfiguration {
        get { self[WindowToolbarConfigurationKey.self] }
        set { self[WindowToolbarConfigurationKey.self] = newValue }
    }
}
