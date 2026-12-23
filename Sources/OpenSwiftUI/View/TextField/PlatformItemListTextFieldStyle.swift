//
//  PlatformItemListTextFieldStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: F5F69C036D71EFF6D6C6B9149A31864C (SwiftUI)

import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - PlatformItemListTextFieldStyle

struct PlatformItemListTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<_TextFieldStyleLabel>) -> some View {
        PlatformItemsReader(for: TextPlatformItemsStrategy()) { item in
            PlatformItemListWriter(configuration: configuration, label: item)
        } source: {
            if let prompt = configuration.prompt {
                prompt
            } else {
                _TextFieldStyleLabel()
            }
        }
    }

    // MARK: - PlatformItemListWriter

    private struct PlatformItemListWriter: PrimitiveView, UnaryView {
        var configuration: TextField<_TextFieldStyleLabel>
        var label: PlatformItem

        static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
            var inputs = inputs
            inputs.addPlatformItemListKey(flags: AllPlatformItemListFlags.self, editOperation: .formUnion)
            let transform = TransformPlatformItems(
                configuration: view[offset: { .of(&$0.configuration) }].value,
                label: view[offset: { .of(&$0.label) }].value,
                environment: inputs.environment
            )
            var outputs = _ViewOutputs()
            outputs.transformPlatformItemList(
                inputs: inputs,
                transform: Attribute(transform)
            )
            return outputs
        }

        // MARK: - TransformPlatformItems

        struct TransformPlatformItems: StatefulRule {
            @Attribute var configuration: TextField<_TextFieldStyleLabel>
            @Attribute var label: PlatformItem
            @Attribute var environment: EnvironmentValues
            let tracker = PropertyList.Tracker()
            lazy var coordinator = PlatformTextFieldCoordinator(configuration: configuration)
            var lastText: String?

            typealias Value = (inout PlatformItemList) -> Void

            mutating func updateValue() {
                let coordinator = coordinator
                let (label, labelChanged) = $label.changedValue()
                let (configuration, configurationChanged) = $configuration.changedValue()
                let (environment, environmentChanged) = $environment.changedValue()
                let envChanged = environmentChanged && tracker.hasDifferentUsedValues(environment.plist)
                let text = self.configuration.state.displayText
                let textMatches = lastText == text
                let configOrLabelChanged = configurationChanged || labelChanged
                if configOrLabelChanged || !hasValue {
                    coordinator.configuration = configuration
                    coordinator.label = label
                }
                if envChanged || !hasValue {
                    tracker.reset()
                    coordinator.environment = EnvironmentValues(environment.plist, tracker: tracker)
                }
                if configOrLabelChanged || envChanged || !hasValue {
                    coordinator.update()
                }
                if !hasValue || !textMatches {
                    value = { list in
                        var item = PlatformItemList.Item()
                        item.systemItem = .textField(coordinator)
                        if !text.isEmpty {
                            item.text = NSAttributedString(string: text)
                        } else if let title = label.content?.text, title.length > 0 {
                            item.text = title
                        }
                        list.items.append(item)
                    }
                }
                lastText = text
            }
        }
    }
}
