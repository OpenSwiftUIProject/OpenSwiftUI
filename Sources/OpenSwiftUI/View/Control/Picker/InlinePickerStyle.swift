//
//  InlinePickerStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 2F0675E7B561D677861DF93C97CE943B (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - PickerStyle + Inline

@available(OpenSwiftUI_v2_0, *)
extension PickerStyle where Self == InlinePickerStyle {
    /// A `PickerStyle` where each option is displayed inline with other views
    /// in the current container.
    @_alwaysEmitIntoClient
    public static var inline: InlinePickerStyle { .init() }
}

// MARK: - InlinePickerStyle

/// A `PickerStyle` where each option is displayed inline with other views in
/// the current container.
///
/// You can also use ``PickerStyle/inline`` to construct this style.
@available(OpenSwiftUI_v2_0, *)
public struct InlinePickerStyle: PickerStyle {
    /// Creates an inline picker style.
    public init() {
        _openSwiftUIEmptyStub()
    }

    public static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(
            base: value.value,
            interfaceIdiom: inputs.base.interfaceIdiom
        ))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    public static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(
            base: value.value,
            interfaceIdiom: inputs.base.interfaceIdiom
        ))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }

    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<InlinePickerStyle, SelectionValue>
        var interfaceIdiom: AnyInterfaceIdiom

        var value: some View {
            #if os(macOS)
            ResolvedPicker(configuration: base.configuration)
                .pickerStyle(SectionPickerStyle(), in: .menu)
                .pickerStyle(InlineAccessoryBarPickerStyle(), if: ButtonStylePredicate<AccessoryBarButtonStyle>.self)
                .pickerStyle(InlineAccessoryBarActionPickerStyle(), if: ButtonStylePredicate<AccessoryBarActionButtonStyle>.self)
                .pickerStyle(InlineToolbarPickerStyle(), in: .toolbar)
                .pickerStyle(_RadioGroupPickerStyle(), if: InterfaceIdiomPredicate<MacInterfaceIdiom>.self)
            #elseif os(iOS) || os(visionOS)
            ResolvedPicker(configuration: base.configuration)
                .pickerStyle(SectionPickerStyle(), in: .menu)
                .pickerStyle(SegmentedPickerStyle(), in: .toolbar)
                .pickerStyle(SectionPickerStyle(), if: ShouldUseListSectionInlinePickerStyle.self)
                .pickerStyle(WheelPickerStyle())
            #else
            _openSwiftUIPlatformUnimplementedFailure()
            #endif
        }
    }
}

@available(*, unavailable)
extension InlinePickerStyle: Sendable {}

#if os(iOS) || os(visionOS)
// MARK: - ShouldUseListSectionInlinePickerStyle

private struct ShouldUseListSectionInlinePickerStyle: ViewInputPredicate {
    static func evaluate(inputs: _GraphInputs) -> Bool {
        if StyleContextAcceptsPredicate<AnyListStyleContext>.evaluate(inputs: inputs) {
            return Semantics.ListSectionInlinePickerStyle.isEnabled
        } else if inputs.accepts(GroupedFormStyleContext()) {
            return Semantics.FormSectionInlinePickerStyle.isEnabled
        } else {
            return false
        }
    }
}
#endif
