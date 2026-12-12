//
//  CommandFlag.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 8CA450E42E2AFC68A9A1CEB51C79EBE5 (SwiftUI)

import OpenAttributeGraphShims
import OpenSwiftUICore

// MARK: - CommandFlag

struct CommandFlag: Hashable {
    let id: Int

    init() {
        defer { Self.nextID &+= 1 }
        self.id = Self.nextID
    }

    private static var nextID: Int = 0

    #if os(macOS)
    static let standardWindowing: CommandFlag = CommandFlag()
    #endif

    static let printing: CommandFlag = CommandFlag()
}

// MARK: - WithCommandFlag

struct WithCommandFlag<Content>: PrimitiveCommands where Content: Commands {
    var flag: CommandFlag

    var content: Content

    init(_ flag: CommandFlag, @CommandsBuilder content: () -> Content) {
        self.flag = flag
        self.content = content()
    }

    static func _makeCommands(
        content: _GraphValue<Self>,
        inputs: _CommandsInputs
    ) -> _CommandsOutputs {
        var outputs = Content._makeCommands(
            content: content[offset: { .of(&$0.content) }],
            inputs: inputs
        )
        if inputs.preferences.requiresCommandsList {
            outputs.preferences.commandsList = Attribute(
                SetFlag(
                    container: content.value,
                    list: .init(outputs.preferences.commandsList),
                )
            )
        }
        return outputs
    }

    private struct SetFlag: Rule {
        @Attribute var container: WithCommandFlag
        @OptionalAttribute var list: CommandsList?

        var value: CommandsList {
            var list = list ?? .init(items: [])
            list.items.append(.init(value: .flag(container.flag), version: .init(forUpdate: ())))
            return list
        }
    }
}
