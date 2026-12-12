//
//  PlatformItemGroup.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 0A72AE40C9AC080D8B731273B5B3D795 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - PlatformItemGroup

struct PlatformItemGroup<Content>: PrimitiveView, UnaryView where Content: PlatformItemListRepresentable {
    let content: Content

    init(@PlatformItemListBuilder content: () -> Content) {
        self.content = content()
    }

    nonisolated static func _makeView(
        view: _GraphValue<Self>,
        inputs: _ViewInputs
    ) -> _ViewOutputs {
        var outputs = _ViewOutputs()
        let representation = PlatformItemListRepresentation(
            group: view.value,
            environment: inputs.environment,
            tracker: PropertyList.Tracker()
        )
        outputs.preferences.writePlatformItemList(
            inputs: inputs.preferences,
            value: Attribute(representation)
        )
        return outputs
    }

    private struct PlatformItemListRepresentation: StatefulRule {
        @Attribute var group: PlatformItemGroup<Content>
        @Attribute var environment: EnvironmentValues
        let tracker: PropertyList.Tracker

        typealias Value = PlatformItemList

        mutating func updateValue() {
            let (group, groupChanged) = $group.changedValue()
            let (env, envChanged) = $environment.changedValue()
            let needsUpdate: Bool
            if groupChanged || !hasValue {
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
            value = group.content.makePlatformItemList(environment: trackedEnv)
        }
    }
}
