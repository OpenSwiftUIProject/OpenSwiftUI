//
//  SectionPickerStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 0A5C908589279E3F4C99C4D9FFDF7787 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - SectionPickerStyle

struct SectionPickerStyle: PickerStyle {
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
        @Attribute var base: _PickerValue<SectionPickerStyle, SelectionValue>

        var value: some View {
            Group(subviews: base.configuration.content.sectionStyle(MenuPickerOptionSectionStyle(), in: .menu)) {
                SectionPicker(configuration: base.configuration, children: $0)
            }
        }
    }
}

// MARK: - SectionPicker

struct SectionPicker<SelectionValue>: View where SelectionValue: Hashable {
    @Environment(\.labelsVisibility) var labelsVisibility
    var configuration: PickerStyleConfiguration<SelectionValue>
    var children: SubviewsCollection

    var body: some View {
        let content = PickerContentView(selection: configuration.multiSelection, items: children)
            #if os(iOS) || os(visionOS)
            .toggleStyle(CheckmarkToggleStyle())
            #endif
        return StaticIf(in: .menu) {
            Section { content } header: { styledMenuHeader }
        } else: {
            Section { content } header: { styledHeader }
        }
    }

    @ViewBuilder
    private var styledMenuHeader: some View {
        #if os(macOS)
        styledHeader
        #else
        StaticIf(AllowSectionPickerLabels.self) {
            styledHeader
        } else: {
            labelsVisibility == .visible ? styledHeader : nil
        }
        #endif
    }

    @ViewBuilder
    private var styledHeader: some View {
        if labelsVisibility != .hidden {
            configuration.label
        }
    }
}

// MARK: - AllowSectionPickerLabels

private struct AllowSectionPickerLabels: ViewInputBoolFlag {}
