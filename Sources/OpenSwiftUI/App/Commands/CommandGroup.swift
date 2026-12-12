//
//  CommandGroup.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: B3A3F592E699B55425F5A5625DAFF2C0 (SwiftUI)

import Foundation
import OpenAttributeGraphShims
import OpenSwiftUICore

// MARK: - CommandGroup

/// Groups of controls that you can add to existing command menus.
///
/// In macOS, OpenSwiftUI realizes command groups as collections of menu items in a
/// menu bar menu. In iOS, iPadOS, and tvOS, OpenSwiftUI creates key commands for
/// each of a group's commands that has a keyboard shortcut.
@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct CommandGroup<Content>: Commands where Content: View {
    @available(OpenSwiftUI_v3_0, *)
    nonisolated public static func _makeCommands(
        content: _GraphValue<Self>,
        inputs: _CommandsInputs
    ) -> _CommandsOutputs {
        var outputs = PreferencesOutputs()
        outputs.makePreferenceWriter(
            inputs: inputs.preferences,
            key: CommandsList.Key.self,
            value: Attribute(MakeList(commandGroup: content.value))
        )
        return .init(preferences: outputs)
    }

    private struct MakeList: Rule {
        @Attribute var commandGroup: CommandGroup

        var value: CommandsList {
            CommandsList(
                items: [
                    .init(
                        value: .operation(commandGroup.change),
                        version: DisplayList.Version(forUpdate: ())
                    ),
                ]
            )
        }
    }

    var change: CommandOperation

    /// A value describing the addition of the given views to the beginning of
    /// the indicated group.
    public init(
        before group: CommandGroupPlacement,
        @ViewBuilder addition: () -> Content
    ) {
        change = CommandOperation(
            mutation: .prepend,
            placement: group,
            content: addition()
        )
    }

    /// A value describing the addition of the given views to the end of the
    /// indicated group.
    public init(
        after group: CommandGroupPlacement,
        @ViewBuilder addition: () -> Content
    ) {
        change = CommandOperation(
            mutation: .append,
            placement: group,
            content: addition()
        )
    }

    /// A value describing the complete replacement of the contents of the
    /// indicated group with the given views.
    public init(
        replacing group: CommandGroupPlacement,
        @ViewBuilder addition: () -> Content
    ) {
        change = CommandOperation(
            mutation: .replace,
            placement: group,
            content: addition()
        )
    }

    init(
        initializing group: CommandGroupPlacement,
        @ViewBuilder content: () -> Content
    ) {
        change = CommandOperation(
            mutation: .initialize,
            placement: group,
            content: content()
        )
    }

    public var body: some Commands {
        EmptyCommands()
    }

    public func _resolve(
        into resolved: inout _ResolvedCommands
    ) {
        if let resolver = change.resolver {
            resolver(change, &resolved)
        }
    }
}

@available(*, unavailable)
extension CommandGroup: Sendable {}

// MARK: - CommandGroupPlacement

/// The standard locations that you can place new command groups relative to.
///
/// The names of these placements aren't visible in the user interface, but
/// the discussion for each placement lists the items that it includes.
@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct CommandGroupPlacement {
    let name: Text
    let id: UUID

    init(_ text: String) {
        let name = Text(verbatim: text)
        name.assertUnstyled()
        self.name = name
        self.id = UUID()
    }

    /// Placement for commands that provide information about the app,
    /// the terms of the user's license agreement, and so on.
    ///
    /// By default, this group includes the following command in macOS:
    /// * About App
    public static let appInfo = CommandGroupPlacement("App Info")

    /// Placement for commands that expose app settings and
    /// preferences.
    ///
    /// By default, this group includes the following command in macOS:
    /// * Preferences
    public static let appSettings = CommandGroupPlacement("App Settings")

    /// Placement for commands that expose services other apps provide.
    ///
    /// By default, this group includes the following command in macOS:
    /// * Services submenu (managed automatically)
    public static let systemServices = CommandGroupPlacement("System Services")

    /// Placement for commands that control the visibility of running
    /// apps.
    ///
    /// By default, this group includes the following commands in macOS:
    /// * Hide App
    /// * Hide Others
    /// * Show All
    public static let appVisibility = CommandGroupPlacement("App Visibility")

    /// Placement for commands that result in app termination.
    ///
    /// By default, this group includes the following command in macOS:
    /// * Quit App
    public static let appTermination = CommandGroupPlacement("App Termination")

    /// Placement for commands that create and open different kinds of
    /// documents.
    ///
    /// By default, this group includes the following commands in macOS:
    /// * New
    /// * Open
    /// * Open Recent submenu (managed automatically)
    public static let newItem = CommandGroupPlacement("New Item")

    /// Placement for commands that save open documents and close
    /// windows.
    ///
    /// By default, this group includes the following commands in macOS:
    /// * Close
    /// * Save
    /// * Save As/Duplicate
    /// * Revert to Saved
    public static let saveItem = CommandGroupPlacement("Save Item")

    /// Placement for commands that relate to importing and exporting
    /// data using formats that the app doesn't natively support.
    ///
    /// Empty by default in macOS.
    public static let importExport = CommandGroupPlacement("Import/Export Item")

    /// Placement for commands related to printing app content.
    ///
    /// By default, this group includes the following commands in macOS:
    /// * Page Setup
    /// * Print
    public static let printItem = CommandGroupPlacement("Print Item")

    /// Placement for commands that control the Undo Manager.
    ///
    /// By default, this group includes the following commands in macOS:
    /// * Undo
    /// * Redo
    public static let undoRedo = CommandGroupPlacement("Undo/Redo")

    /// Placement for commands that interact with the Clipboard and
    /// manipulate content that is currently selected in the app's view
    /// hierarchy.
    ///
    /// By default, this group includes the following commands in macOS:
    /// * Cut
    /// * Copy
    /// * Paste
    /// * Paste and Match Style
    /// * Delete
    /// * Select All
    public static let pasteboard = CommandGroupPlacement("Pasteboard")

    /// Placement for commands that manipulate and transform text
    /// selections.
    ///
    /// By default, this group includes the following commands in macOS:
    /// * Find submenu
    /// * Spelling and Grammar submenu
    /// * Substitutions submenu
    /// * Transformations submenu
    /// * Speech submenu
    public static let textEditing = CommandGroupPlacement("Text Editing")

    /// Placement for commands that manipulate and transform the styles
    /// applied to text selections.
    ///
    /// By default, this group includes the following commands in macOS:
    /// * Font submenu
    /// * Text submenu
    public static let textFormatting = CommandGroupPlacement("Text Formatting")

    /// Placement for commands that manipulate the toolbar.
    ///
    /// By default, this group includes the following commands in macOS:
    /// * Show/Hide Toolbar
    /// * Customize Toolbar
    public static let toolbar = CommandGroupPlacement("Toolbar")

    /// Placement for commands that control the app's sidebar and full-screen
    /// modes.
    ///
    /// By default, this group includes the following commands in macOS:
    /// * Show/Hide Sidebar
    /// * Enter/Exit Full Screen
    public static let sidebar = CommandGroupPlacement("Sidebar")

    /// Placement for commands that control the size of the window.
    ///
    /// By default, this group includes the following commands in macOS:
    /// * Minimize
    /// * Zoom
    public static let windowSize = CommandGroupPlacement("Window Size")

    /// Placement for commands that describe and reveal the app's open
    /// windows.
    ///
    /// OpenSwiftUI manages this group automatically in macOS.
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(visionOS, unavailable)
    public static let windowList = CommandGroupPlacement("Window List")

    /// Placement for commands that describe and reveal any windows that the
    /// app defines.
    @available(macOS 13.0, *)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    public static let singleWindowList = CommandGroupPlacement("Singleton Window List")

    /// Placement for commands that arrange all of an app's windows.
    ///
    /// By default, this group includes the following command in macOS:
    /// * Bring All to Front
    public static let windowArrangement = CommandGroupPlacement("Window Arrangement")

    /// Placement for commands that present documentation and helpful
    /// information to people.
    ///
    /// By default, this group includes the following command in macOS:
    /// * App Help
    public static let help = CommandGroupPlacement("Help")

    @available(iOS, unavailable)
    @available(visionOS, unavailable)
    package static let appShortcuts = CommandGroupPlacement("App Shortcuts")

    #if os(macOS)
    static let defaultUtilityWindows = CommandGroupPlacement("Utility Windows")
    #endif
}

@available(*, unavailable)
extension CommandGroupPlacement: Sendable {}

// MARK: - CommandGroupPlacementBox

struct CommandGroupPlacementBox: Hashable {
    var placement: CommandGroupPlacement

    func hash(into hasher: inout Hasher) {
        hasher.combine(placement.id)
    }

    static func == (lhs: CommandGroupPlacementBox, rhs: CommandGroupPlacementBox) -> Bool {
        lhs.placement.id == rhs.placement.id
    }
}
