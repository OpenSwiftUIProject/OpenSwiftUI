//
//  ResponderLink.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 66266628344E804F963A1B48602AADC9 (SwiftUI)

#if os(macOS)
import Foundation
import ObjectiveC
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - ResponderLink

struct ResponderLink: PrimitiveView, UnaryView, PlatformItemRepresentable {
    var selector: Selector
    var titleKey: LocalizedStringKey
    var shortcut: KeyboardShortcut?
    var isAlternate: Bool
    var isHidden: Bool
    var allowsKeyEquivalentWhenHidden: Bool

    init(
        _ selector: Selector,
        titleKey: LocalizedStringKey,
        shortcut: KeyboardShortcut? = nil,
        isAlternate: Bool = false,
        isHidden: Bool = false,
        allowsKeyEquivalentWhenHidden: Bool = false
    ) {
        self.selector = selector
        self.titleKey = titleKey
        self.shortcut = shortcut
        self.isAlternate = isAlternate
        self.isHidden = isHidden
        self.allowsKeyEquivalentWhenHidden = allowsKeyEquivalentWhenHidden
    }

    nonisolated static func _makeView(
        view: _GraphValue<Self>,
        inputs: _ViewInputs
    ) -> _ViewOutputs {
        var outputs = _ViewOutputs()
        let representation = PlatformItemRepresentation(
            link: view.value,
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
        let resolvedTitle = titleKey.resolve(in: environment, table: "MainMenu", bundle: .openSwiftUI)
        var item = PlatformItemList.Item(
            text: NSAttributedString(string: resolvedTitle),
            selectionBehavior: PlatformItemList.Item.SelectionBehavior(
                platformSelector: selector
            )
        )
        item.keyboardShortcut = shortcut
        item.isAlternate = isAlternate
        item.isHidden = isHidden
        item.allowsKeyEquivalentWhenHidden = allowsKeyEquivalentWhenHidden
        return item
    }

    private struct PlatformItemRepresentation: StatefulRule {
        @Attribute var link: ResponderLink
        @Attribute var environment: EnvironmentValues
        let tracker: PropertyList.Tracker

        typealias Value = PlatformItemList

        mutating func updateValue() {
            let (link, linkChanged) = $link.changedValue()
            let (env, envChanged) = $environment.changedValue()
            let needsUpdate: Bool
            if linkChanged || !hasValue {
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
            value = PlatformItemList(items: [link.resolve(in: trackedEnv)])
        }
    }
}
#endif
