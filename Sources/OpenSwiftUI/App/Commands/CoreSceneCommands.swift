//
//  CoreSceneCommands.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by AppWindowsController and DocumentGroup)
//  ID: 2205D40FE6FFBD5049DC4314504EDCE4 (SwiftUI)

#if os(macOS)
import AppKit
import COpenSwiftUI
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - CoreSceneCommands

struct CoreSceneCommands: Commands {
    var body: some Commands {
        AppCommands()
        WindowCommands()
        EditCommands()
    }

    struct AppCommands: Commands {
        var body: some Commands {
            CommandGroup(initializing: .appInfo) {
                ResponderLink(
                    .showAboutPanel,
                    titleKey: "About \(currentAppName())"
                )
            }
            CommandGroup(initializing: .systemServices) {
                ExternalMenu(
                    systemName: NSServicesMenuName,
                    titleKey: "Services"
                )
            }
            CommandGroup(initializing: .appVisibility) {
                PlatformItemGroup {
                    ResponderLink(
                        .hideApplication,
                        titleKey: "Hide \(currentAppName())",
                        shortcut: KeyboardShortcut("h", modifiers: .command)
                    )
                    ResponderLink(
                        .hideOtherApplications,
                        titleKey: "Hide Others",
                        shortcut: KeyboardShortcut("h", modifiers: [.command, .option])
                    )
                    ResponderLink(
                        .unhideAllApplications,
                        titleKey: "Show All"
                    )
                }
            }
            CommandGroup(initializing: .appTermination) {
                ResponderLink(
                    .terminateApplication,
                    titleKey: "Quit \(currentAppName())",
                    shortcut: KeyboardShortcut("q", modifiers: .command)
                )
            }
            CommandGroup(initializing: .help) {
                PlatformItemGroup {
                    ResponderLink(
                        .showHelp,
                        titleKey: "\(currentAppName()) Help",
                        shortcut: KeyboardShortcut("?", modifiers: .command)
                    )
                    ResponderLink(
                        .toggleSidebar,
                        titleKey: "Toggle Sidebar",
                        shortcut: KeyboardShortcut("s", modifiers: [.command, .option]),
                        isHidden: true,
                        allowsKeyEquivalentWhenHidden: true
                    )
                }
            }
        }
    }

    struct WindowCommands: Commands {
        var body: some Commands {
            WithCommandFlag(.standardWindowing) {
                CommandGroup(initializing: .saveItem) {
                    CloseWindowButtons()
                }
                CommandGroup(initializing: .windowSize) {
                    PlatformItemGroup {
                        ResponderLink(
                            .minimizeWindow,
                            titleKey: "Minimize",
                            shortcut: KeyboardShortcut("m", modifiers: .command)
                        )
                        ResponderLink(
                            .zoomWindow,
                            titleKey: "Zoom"
                        )
                    }
                }
                CommandGroup(initializing: .windowList) {
                    ResponderLink(
                        .bringWindowsToFront,
                        titleKey: "Bring All to Front"
                    )
                }
            }
        }
    }

    struct EditCommands: Commands {
        var body: some Commands {
            CommandGroup(initializing: .undoRedo) {
                PlatformItemGroup {
                    ResponderLink(
                        .undo,
                        titleKey: "Undo",
                        shortcut: KeyboardShortcut("z", modifiers: .command)
                    )
                    ResponderLink(
                        .redo,
                        titleKey: "Redo",
                        shortcut: KeyboardShortcut("z", modifiers: [.command, .shift])
                    )
                }
            }
            CommandGroup(initializing: .pasteboard) {
                PlatformItemGroup {
                    ResponderLink(
                        .cut,
                        titleKey: "Cut",
                        shortcut: KeyboardShortcut("x", modifiers: .command)
                    )
                    ResponderLink(
                        .copy,
                        titleKey: "Copy",
                        shortcut: KeyboardShortcut("c", modifiers: .command)
                    )
                    ResponderLink(
                        .paste,
                        titleKey: "Paste",
                        shortcut: KeyboardShortcut("v", modifiers: .command)
                    )
                    ResponderLink(
                        .delete,
                        titleKey: "Delete"
                    )
                    ResponderLink(
                        .selectAll,
                        titleKey: "Select All",
                        shortcut: KeyboardShortcut("a", modifiers: .command)
                    )
                }
            }
        }
    }

    fileprivate struct CloseWindowButtons: View {
        var body: some View {
            PlatformItemGroup {
                ResponderLink(
                    .closeWindow,
                    titleKey: "Close",
                    shortcut: KeyboardShortcut("w", modifiers: .command)
                )
                ResponderLink(
                    .closeAllWindows,
                    titleKey: "Close All",
                    shortcut: KeyboardShortcut("w", modifiers: [.option, .command]),
                    isAlternate: true
                )
            }
        }
    }
}

// MARK: - ContentSceneCommands

struct ContentSceneCommands: Commands {
    var body: some Commands {
        NewItemCommands()
        CoreSceneCommands()
        DocumentCommands()
    }

    struct NewItemCommands: Commands {
        @SwiftUICommandsSceneSummaries
        var primarySceneSummaries

        @Environment(\.sceneKeyboardShortcuts)
        var sceneKeyboardShortcuts

        private var primaryItem: SceneList.Item.Summary? {
            let items = (primarySceneSummaries.content ?? []).filter { $0.isPrimaryItem }
            return items.first
        }

        private var hasMultiplePrimaryItems: Bool {
            let items = (primarySceneSummaries.content ?? []).filter { $0.isPrimaryItem }
            return items.count > 1
        }

        private var hasDocumentGroups: Bool {
            (primarySceneSummaries.content ?? []).contains { $0.kind == .documentGroup }
        }

        private var hasWindowGroups: Bool {
            (primarySceneSummaries.content ?? []).contains { $0.kind == .windowGroup }
        }

        var body: some Commands {
            CommandGroup(initializing: .newItem) {
                if hasMultiplePrimaryItems {
                    Menu {
                        newMenuItems
                    } label: {
                        Text(
                            "New$_Window",
                            tableName: "MainMenu",
                            bundle: .openSwiftUI,
                            comment: "Name of main menu item to create new windows as a top level item in the File\nmenu. In English this appears as just 'New'"
                        )
                    }
                    openDocumentMenuItem
                } else {
                    newMenuItems
                    openDocumentMenuItem
                }
            }
        }

        @ViewBuilder
        private var newMenuItems: some View {
            if let primaryItem {
                switch primaryItem.kind {
                case .windowGroup:
                    newWindowItems
                    if hasDocumentGroups {
                        Divider()
                        newDocumentItem
                    }
                case .documentGroup:
                    newDocumentItem
                    if hasWindowGroups {
                        Divider()
                        newWindowItems
                    }
                default:
                    EmptyView()
                }
            }
        }

        @ViewBuilder
        private var newWindowItems: some View {
            ForEach(primarySceneSummaries.content ?? []) { summary in
                if case let .windowGroup(configuration) = summary.value {
                    WindowGroupMenuItem(
                        id: summary.id,
                        configuration: configuration,
                        keyboardShortcut: keyboardShortcut(for: summary.id)
                    )
                }
            }
        }

        @ViewBuilder
        private var openDocumentMenuItem: some View {
            if hasDocumentGroups {
                PlatformItemGroup {
                    ResponderLink(
                        .openDocument,
                        titleKey: "Open…",
                        shortcut: KeyboardShortcut("o", modifiers: .command)
                    )
                    ExternalMenu(systemName: NSRecentDocumentsMenuName)
                }
            }
        }

        private var newDocumentItem: some View {
            let titleKey: LocalizedStringKey = hasMultiplePrimaryItems ? "New Document" : "New$_Document"
            let shortcut: KeyboardShortcut?
            if let primaryItem, primaryItem.kind == .documentGroup {
                shortcut = keyboardShortcut(for: primaryItem.id)
            } else {
                shortcut = nil
            }
            return ResponderLink(
                .newDocument,
                titleKey: titleKey,
                shortcut: shortcut
            )
        }

        private func keyboardShortcut(for id: SceneID) -> KeyboardShortcut? {
            if let explicit = sceneKeyboardShortcuts[id] {
                return explicit
            }
            if id == primarySceneSummaries.mainSceneID {
                return KeyboardShortcut("n", modifiers: .command)
            }
            return nil
        }
    }

    struct DocumentCommands: Commands {
        @SwiftUICommandsSceneSummaries
        var primarySceneSummaries

        var body: some Commands {
            CommandGroup(replacing: .saveItem) {
                CoreSceneCommands.CloseWindowButtons()
                if (primarySceneSummaries.content ?? []).contains(where: { $0.kind == .documentGroup }) {
                    PlatformItemGroup {
                        ResponderLink(
                            .saveDocument,
                            titleKey: "Save",
                            shortcut: KeyboardShortcut("s", modifiers: .command)
                        )
                        ResponderLink(
                            .saveAsDocument,
                            titleKey: "Save As…",
                            shortcut: KeyboardShortcut("s", modifiers: [.option, .shift, .command])
                        )
                        ResponderLink(
                            .duplicateDocument,
                            titleKey: "Duplicate",
                            shortcut: KeyboardShortcut("s", modifiers: [.shift, .command]),
                            isAlternate: true
                        )
                        ResponderLink(
                            .renameDocument,
                            titleKey: "Rename…"
                        )
                        ResponderLink(
                            .moveDocument,
                            titleKey: "Move To…"
                        )
                        ResponderLink(
                            .revertToSaved,
                            titleKey: "Revert To Saved",
                            isHidden: true
                        )
                        ExternalMenu(systemName: NSRevertDocumentMenuName)
                        Divider()
                        ExternalMenu(systemName: NSShareDocumentMenuName)
                    }
                }
            }
        }
    }

    fileprivate struct WindowGroupMenuItem: View {
        // TODO: AppWindowsController
        // var windowsController: AppWindowsController
        var id: SceneID
        var configuration: WindowSceneConfiguration<WindowGroupConfigurationAttributes>
        var keyboardShortcut: KeyboardShortcut?

        var body: some View {
            Button {
                // TODO: windowsController.makeNewWindow(id: id)
            } label: {
                title
            }
            .keyboardShortcut(keyboardShortcut)
        }

        private var title: Text {
            if let title = configuration.title {
                Text(
                    "\(title) Window",
                    tableName: "MainMenu",
                    bundle: .openSwiftUI,
                    comment: "Name of 'New Window' main menu item with Scene title"
                )
            } else {
                Text(
                    "New Window",
                    tableName: "MainMenu",
                    bundle: .openSwiftUI,
                    comment: "Name of 'New Window' main menu item"
                )
            }
        }
    }
}

// MARK: - PrimarySceneSummariesInputKey

struct PrimarySceneSummariesInputKey: SceneInput {
    static let defaultValue: OptionalAttribute<[SceneList.Item.Summary]> = OptionalAttribute()
}

// MARK: - SwiftUICommandsSceneSummaries

@propertyWrapper
struct SwiftUICommandsSceneSummaries: DynamicProperty {
    var content: [SceneList.Item.Summary]?
    var mainSceneID: SceneID?

    var wrappedValue: SwiftUICommandsSceneSummaries {
        self
    }

    static func _makeProperty<V>(
        in buffer: inout _DynamicPropertyBuffer,
        container: _GraphValue<V>,
        fieldOffset: Int,
        inputs: inout _GraphInputs
    ) {
        if let attribute = inputs[PrimarySceneSummariesInputKey.self].attribute {
            buffer.append(
                Box(primarySceneSummaries: attribute),
                fieldOffset: fieldOffset
            )
        }
    }

    private struct Box: DynamicPropertyBox {
        @Attribute var primarySceneSummaries: [SceneList.Item.Summary]

        mutating func update(
            property: inout SwiftUICommandsSceneSummaries,
            phase: _GraphInputs.Phase
        ) -> Bool {
            let (summaries, changed) = $primarySceneSummaries.changedValue()
            guard changed || property.content == nil else {
                return false
            }
            property.mainSceneID = summaries.first?.id
            property.content = summaries.filter { !$0.options.contains(.commandsRemoved) }
            return true
        }
    }
}

// MARK: - AppGraph + filteredPrimarySceneSummaries

extension AppGraph {
    var filteredPrimarySceneSummaries: [SceneList.Item.Summary] {
        Update.ensure {
            guard let items = rootSceneList?.items else {
                return []
            }
            var result: [SceneList.Item.Summary] = []
            for item in items {
                let isPrimary: Bool
                switch item.value {
                case .windowGroup:
                    isPrimary = true
                case .settings, .singleWindow:
                    isPrimary = false
                }
                guard isPrimary else {
                    continue
                }
                result.append(
                    SceneList.Item.Summary(
                        id: item.id,
                        kind: item.kind,
                        value: item.value,
                        isPrimaryItem: isPrimary,
                        options: item.options
                    )
                )
            }
            return result
        }
    }
}
#endif
