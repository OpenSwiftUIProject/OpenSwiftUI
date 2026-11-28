//
//  SegmentedPickerStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 5BC41B951DD0F9DF4651D9166E291732 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - PickerStyle + Segmented

@available(OpenSwiftUI_v1_0, *)
@available(watchOS, unavailable)
extension PickerStyle where Self == SegmentedPickerStyle {
    /// A picker style that presents the options in a segmented control.
    ///
    /// Use this style when there are two to five options. Consider using
    /// ``PickerStyle/menu`` when there are more than five options.
    ///
    /// For each option's label, use sentence-style capitalization without
    /// ending punctuation, like a period or colon.
    ///
    /// To apply this style to a picker, or to a view that contains pickers, use
    /// the ``View/pickerStyle(_:)`` modifier.
    @_alwaysEmitIntoClient
    public static var segmented: SegmentedPickerStyle { .init() }
}

// MARK: - SegmentedPickerStyle

/// A picker style that presents the options in a segmented control.
///
/// You can also use ``PickerStyle/segmented`` to construct this style.
@available(OpenSwiftUI_v1_0, *)
@available(watchOS, unavailable)
public struct SegmentedPickerStyle: PickerStyle {
    /// Creates a segmented picker style.
    public init() {
        _openSwiftUIEmptyStub()
    }

    nonisolated public static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    nonisolated public static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }

    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<SegmentedPickerStyle, SelectionValue>

        var value: some View {
            ResolvedPicker(configuration: base.configuration)
                .pickerStyle(PalettePickerStyle(), in: .menu)
                .pickerStyle(ResolvedSegmentedPickerStyle())
        }
    }
}

@available(*, unavailable)
extension SegmentedPickerStyle: Sendable {}

// MARK: - ResolvedSegmentedPickerStyle

private struct ResolvedSegmentedPickerStyle: PickerStyle {
    nonisolated static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    nonisolated static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }

    struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<ResolvedSegmentedPickerStyle, SelectionValue>

        var value: some View {
            let configuration = base.configuration
            let control = _SegmentedControl(configuration: configuration) { configuration.content }
            #if os(macOS)
            return LabeledContent { control } label: { configuration.label }
            #else
            return control
            #endif
        }
    }
}
