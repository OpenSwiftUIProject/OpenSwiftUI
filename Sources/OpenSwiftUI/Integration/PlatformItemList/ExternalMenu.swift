//
//  ExternalMenu.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 9AE2F4DF31782C626A94F938DF7FFAD1 (SwiftUI)

#if os(macOS)
import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - ExternalMenu

struct ExternalMenu: PrimitiveView, UnaryView, PlatformItemRepresentable {
    var systemName: String
    var titleKey: LocalizedStringKey?

    init(systemName: String, titleKey: LocalizedStringKey? = nil) {
        self.systemName = systemName
        self.titleKey = titleKey
    }

    nonisolated static func _makeView(
        view: _GraphValue<Self>,
        inputs: _ViewInputs
    ) -> _ViewOutputs {
        var outputs = _ViewOutputs()
        let representation = PlatformItemRepresentation(
            menu: view.value,
            environment: inputs.environment,
            tracker: PropertyList.Tracker()
        )
        outputs.preferences.writePlatformItemList(
            inputs: inputs.preferences,
            value: Attribute(representation)
        )
        return outputs
    }

    func makePlatformItemListItem(environment: EnvironmentValues) -> PlatformItemList.Item {
        resolve(in: environment)
    }

    private func resolve(in environment: EnvironmentValues) -> PlatformItemList.Item {
        var item = PlatformItemList.Item()
        item.platformIdentifier = systemName
        item.isExternal = true
        if let titleKey {
            let resolved = titleKey.resolve(in: environment, table: "MainMenu", bundle: .openSwiftUI)
            item.text = NSAttributedString(string: resolved)
        }
        return item
    }

    private struct PlatformItemRepresentation: StatefulRule {
        @Attribute var menu: ExternalMenu
        @Attribute var environment: EnvironmentValues
        let tracker: PropertyList.Tracker

        typealias Value = PlatformItemList

        mutating func updateValue() {
            let (menu, menuChanged) = $menu.changedValue()
            let (env, envChanged) = $environment.changedValue()
            let needsUpdate: Bool
            if menuChanged || !hasValue {
                needsUpdate = true
            } else if envChanged, tracker.hasDifferentUsedValues(env.plist) {
                needsUpdate = true
            } else {
                needsUpdate = false
            }
            guard needsUpdate else {
                return
            }
            tracker.reset()
            let trackedEnv = EnvironmentValues(env.plist, tracker: tracker)
            value = PlatformItemList(items: [menu.resolve(in: trackedEnv)])
        }
    }
}
#endif
