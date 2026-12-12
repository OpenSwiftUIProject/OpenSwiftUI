//
//  MainMenuItem.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 2FE715328DFA99758831C5558EF7B782 (SwiftUI)

import Foundation
import OpenSwiftUICore

// MARK: - MainMenuItem

struct MainMenuItem {
    var name: String
    var id: Identifier
    var groups: [CommandAccumulator.Result]

    enum Identifier: Hashable {
        case app
        case file
        case edit
        case format
        case view
        case window
        case help
        case dock
        case custom(UUID)
        case invalid
        case root
    }

    struct Content: View {
        var item: MainMenuItem

        var body: some View {
            ForEach(item.groups.indices, id: \.self) { index in
                item.groups[index].viewContent
                #if os(macOS)
                if index != item.groups.endIndex - 1 {
                    Divider()
                }
                #endif
            }
        }
    }

    fileprivate struct Template {
        let name: String
        let id: Identifier
        let options: Options
        let expectedPlacements: [CommandGroupPlacement]

        struct Options: OptionSet {
            let rawValue: Int

            static let includeWhenEmpty = Self(rawValue: 1 << 0)
        }

        init(
            name: String,
            id: Identifier,
            options: Options = [],
            expectedPlacements: () -> [CommandGroupPlacement]
        ) {
            self.name = name
            self.id = id
            self.options = options
            self.expectedPlacements = expectedPlacements()
        }
    }
}

// MARK: - _ResolvedCommands

extension _ResolvedCommands {
    static let fileItem = Text(
        "File", tableName: "MainMenu", bundle: .openSwiftUI,
        comment: "Title of top level File main menu"
    )

    static let editItem = Text(
        "Edit", tableName: "MainMenu", bundle: .openSwiftUI,
        comment: "Title of top level Edit main menu"
    )

    static let formatItem = Text(
        "Format", tableName: "MainMenu", bundle: .openSwiftUI,
        comment: "Title of top level Format main menu"
    )

    static let viewItem = Text(
        "View", tableName: "MainMenu", bundle: .openSwiftUI,
        comment: "Title of top level View main menu"
    )

    static let windowItem = Text(
        "Window", tableName: "MainMenu", bundle: .openSwiftUI,
        comment: "Title of top level Window main menu"
    )

    static let helpItem = Text(
        "Help", tableName: "MainMenu", bundle: .openSwiftUI,
        comment: "Title of top level Help main menu"
    )

    func mainMenuItems(env: EnvironmentValues) -> [MainMenuItem] {
        let templates: [MainMenuItem.Template] = [
            [
                .init(name: currentAppName(), id: .app) {
                    [.appInfo, .appSettings, .systemServices, .appVisibility, .appTermination]
                },
                .init(name: Self.fileItem.resolveString(in: env), id: .file) {
                    [.newItem, .saveItem, .importExport, .printItem]
                },
                .init(name: Self.editItem.resolveString(in: env), id: .edit) {
                    [.undoRedo, .pasteboard, .textEditing]
                },
                .init(name: Self.formatItem.resolveString(in: env), id: .format) {
                    [.textFormatting]
                },
                .init(name: Self.viewItem.resolveString(in: env), id: .view, options: .includeWhenEmpty) {
                    #if os(macOS)
                    [.toolbar, .defaultUtilityWindows, .sidebar]
                    #else
                    [.toolbar, .sidebar]
                    #endif
                },
            ],
            topLevelCommands.map { box in
                .init(
                    name: box.placement.name.resolveString(in: env),
                    id: .custom(box.placement.id)
                ) {
                    [box.placement]
                }
            },
            [
                .init(name: Self.windowItem.resolveString(in: env), id: .window) {
                    #if os(macOS)
                    [.windowSize, .singleWindowList, .windowList, .windowArrangement]
                    #else
                    [.windowSize, .windowArrangement]
                    #endif
                },
                .init(name: Self.helpItem.resolveString(in: env), id: .help) {
                    [.help]
                },
            ],
        ].flatMap { $0 }

        return templates.compactMap { template in
            let accumulators = template.expectedPlacements.compactMap {
                storage[CommandGroupPlacementBox(placement: $0)]
            }
            guard !accumulators.isEmpty || template.options.contains(.includeWhenEmpty) else {
                return nil
            }
            return MainMenuItem(
                name: template.name,
                id: template.id,
                groups: accumulators.map(\.result)
            )
        }
    }
}
