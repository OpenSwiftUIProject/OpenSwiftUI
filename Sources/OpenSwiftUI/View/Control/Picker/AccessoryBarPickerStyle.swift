//
//  AccessoryBarPickerStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: B6DF7A99919043D183724471FBF08A76 (SwiftUI)

#if os(macOS)
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - InlineAccessoryBarActionPickerStyle

struct InlineAccessoryBarActionPickerStyle: PickerStyle {
    static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }

    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<InlineAccessoryBarActionPickerStyle, SelectionValue>

        var value: some View {
            Group(subviews: base.configuration.content) { children in
                InlineAccessoryBarActionPicker(configuration: base.configuration, children: children)
            }
        }
    }
}

// MARK: - InlineAccessoryBarPickerStyle

struct InlineAccessoryBarPickerStyle: PickerStyle {
    static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }

    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<InlineAccessoryBarPickerStyle, SelectionValue>

        var value: some View {
            Group(subviews: base.configuration.content) { children in
                InlineAccessoryBarPicker(configuration: base.configuration, children: children)
            }
        }
    }
}

// MARK: - AccessoryBarPickerStyle

struct AccessoryBarPickerStyle: PickerStyle {
    static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }

    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<AccessoryBarPickerStyle, SelectionValue>

        var value: some View {
            Group(subviews: base.configuration.content) { children in
                PopUpButton(
                    children: children,
                    configuration: base.configuration,
                    menuButtonStyle: .accessoryBar
                )
                .labelsHidden()
            }
        }
    }
}

// MARK: - InlineAccessoryBarActionPicker

private struct InlineAccessoryBarActionPicker<SelectionValue>: View where SelectionValue: Hashable {
    var configuration: PickerStyleConfiguration<SelectionValue>
    var children: SubviewsCollection

    var body: some View {
        LabeledContent {
            HStack(spacing: 2) {
                PickerContentView(selection: configuration.multiSelection, items: children)
                    .toggleStyle(ButtonToggleStyle())
                    .buttonStyle(AccessoryBarActionButtonStyle())
            }
        } label: {
            configuration.label.foregroundStyle(.secondary)
        }
        .labelsHidden()
    }
}

// MARK: - InlineAccessoryBarPicker

private struct InlineAccessoryBarPicker<SelectionValue>: View where SelectionValue: Hashable {
    var configuration: PickerStyleConfiguration<SelectionValue>
    var children: SubviewsCollection

    var body: some View {
        LabeledContent {
            HStack(spacing: 2) {
                PickerContentView(selection: configuration.multiSelection, items: children)
                    .toggleStyle(ButtonToggleStyle())
                    .buttonStyle(AccessoryBarButtonStyle())
            }
        } label: {
            configuration.label.foregroundStyle(.secondary)
        }
        .labelsHidden()
    }
}
#endif
