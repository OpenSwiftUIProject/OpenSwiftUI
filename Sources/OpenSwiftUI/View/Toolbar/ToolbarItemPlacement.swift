//
//  ToolbarItemPlacement.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: BDAE41249ADF3713C65D038D62F49795 (SwiftUI)

import OpenAttributeGraphShims
public import OpenSwiftUICore

// MARK: - ToolbarItemPlacement

/// A structure that defines the placement of a toolbar item.
///
/// There are two types of placements:
/// - Semantic placements, such as ``ToolbarItemPlacement/principal`` and
///   ``ToolbarItemPlacement/navigation``, denote the intent of the
///   item being added. OpenSwiftUI determines the appropriate placement for
///   the item based on this intent and its surrounding context, like the
///   current platform.
/// - Positional placements, such as
///   ``ToolbarItemPlacement/navigationBarLeading``, denote a precise
///   placement for the item, usually for a particular platform.
///
/// In iOS, iPadOS, and macOS, the system uses the space available to the
/// toolbar when determining how many items to render in the toolbar. If not
/// all items fit in the available space, an overflow menu may be created
/// and remaining items placed in that menu.
@available(OpenSwiftUI_v2_0, *)
public struct ToolbarItemPlacement {
    var role: Role

    // TODO: Add the remaining public placements and placement queries.

    enum Role: Hashable {
        case primaryAction(Visibility)
        case accessoryBar(AnyHashable)
        case automatic
        case principal
        case navigation
        case secondaryAction
        case status
        case confirmationAction
        case cancellationAction
        case destructiveAction
        case keyboard
        case navigationBarLeading
        case navigationBarTrailing
        case bottomBar
        case largeNavigationTitleAccessory
        case tabBarLeading
        case tabBarTrailing
        case tabSidebar
        case bottomOrnament
        case navigationBarTitle
        case defaultNavigationBarLeading
        case _implicitNavigation
        case _implicitSidebarLeading
        case _navigationBarTrailing
        case _navigationBarLeading
        case search
        case _tabViewSidebarOverflowMenu
        case _tabViewSidebarBottomBar
        case marker
    }
}

@available(*, unavailable)
extension ToolbarItemPlacement: Sendable {}

// MARK: - EnvironmentValues + ToolbarItemPlacement

extension EnvironmentValues {
    var toolbarItemPlacement: ToolbarItemPlacement.Role {
        get { self[ToolbarItemPlacementKey.self] }
        set { self[ToolbarItemPlacementKey.self] = newValue }
    }
}

private struct ToolbarItemPlacementKey: EnvironmentKey {
    static let defaultValue = ToolbarItemPlacement.Role.automatic
}

extension CachedEnvironment.ID {
    static let toolbarItemPlacement = CachedEnvironment.ID()
}

#if os(macOS)
// MARK: - _GraphInputs + ToolbarItemPlacement

extension _GraphInputs {
    var toolbarItemPlacement: Attribute<ToolbarItemPlacement.Role> {
        mapEnvironment(id: .toolbarItemPlacement, \.toolbarItemPlacement)
    }
}
#endif
