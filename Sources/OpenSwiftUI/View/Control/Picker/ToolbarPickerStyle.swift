//
//  ToolbarPickerStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 2F8434182D57E5E20577D0DFF5E6C8C4 (SwiftUI)

#if os(macOS)
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - ToolbarPickerStyle

struct ToolbarPickerStyle: PickerStyle {
    static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let placement = inputs.base.toolbarItemPlacement
        let body = _GraphValue(Body(base: value.value, placement: placement))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let placement = inputs.base.toolbarItemPlacement
        let body = _GraphValue(Body(base: value.value, placement: placement))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }

    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<ToolbarPickerStyle, SelectionValue>
        @Attribute var placement: ToolbarItemPlacement.Role

        @ViewBuilder
        var value: some View {
            let picker = ResolvedPicker(configuration: base.configuration)
            switch placement {
            case .accessoryBar:
                picker.pickerStyle(AccessoryBarPickerStyle())
            case .bottomBar:
                picker.pickerStyle(BorderlessMenuPickerStyle())
            default:
                picker.pickerStyle(MenuPickerStyle())
            }
        }
    }
}

// MARK: - InlineToolbarPickerStyle

struct InlineToolbarPickerStyle: PickerStyle {
    static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let placement = inputs.base.toolbarItemPlacement
        let body = _GraphValue(Body(base: value.value, placement: placement))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let placement = inputs.base.toolbarItemPlacement
        let body = _GraphValue(Body(base: value.value, placement: placement))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }

    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<InlineToolbarPickerStyle, SelectionValue>
        @Attribute var placement: ToolbarItemPlacement.Role

        @ViewBuilder
        var value: some View {
            let picker = ResolvedPicker(configuration: base.configuration)
            switch placement {
            case .accessoryBar:
                picker.pickerStyle(InlineAccessoryBarPickerStyle())
            case .bottomBar:
                picker.pickerStyle(SegmentedPickerStyle())
            default:
                picker.pickerStyle(SegmentedPickerStyle())
            }
        }
    }
}
#endif
