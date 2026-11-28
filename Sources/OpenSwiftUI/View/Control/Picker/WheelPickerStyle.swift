//
//  WheelPickerStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 5E91DAD7777C289304EEA09268A3CC4C (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - PickerStyle + wheel

@available(OpenSwiftUI_v1_0, *)
@available(macOS, unavailable)
@available(tvOS, unavailable)
extension PickerStyle where Self == WheelPickerStyle {
    /// A picker style that presents the options in a scrollable wheel that
    /// shows the selected option and a few neighboring options.
    ///
    /// Because most options aren't visible, organize them in a predictable
    /// order, such as alphabetically.
    ///
    /// To apply this style to a picker, or to a view that contains pickers, use
    /// the ``View/pickerStyle(_:)`` modifier.
    @_alwaysEmitIntoClient
    public static var wheel: WheelPickerStyle { .init() }
}

// MARK: - WheelPickerStyle

/// A picker style that presents the options in a scrollable wheel that shows
/// the selected option and a few neighboring options.
///
/// You can also use ``PickerStyle/wheel`` to construct this style.
@available(OpenSwiftUI_v1_0, *)
@available(macOS, unavailable)
@available(tvOS, unavailable)
public struct WheelPickerStyle: PickerStyle {
    /// Sets the picker style to display an item wheel from which the user makes
    /// a selection.
    public init() {
        _openSwiftUIEmptyStub()
    }

    nonisolated public static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        #if os(iOS) || os(visionOS)
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
        #else
        _openSwiftUIUnimplementedFailure()
        #endif
    }

    nonisolated public static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        #if os(iOS) || os(visionOS)
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
        #else
        _openSwiftUIUnimplementedFailure()
        #endif
    }

    #if os(iOS) || os(visionOS)
    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<WheelPickerStyle, SelectionValue>

        var value: some View {
            WheelPicker(configuration: base.configuration)
        }
    }
    #endif
}

@available(*, unavailable)
extension WheelPickerStyle: Sendable {}

#if os(iOS) || os(visionOS)

// MARK: - WheelPicker

private struct WheelPicker<SelectionValue>: View where SelectionValue: Hashable {
    var configuration: PickerStyleConfiguration<SelectionValue>

    var body: some View {
        Group(subviews: configuration.content.verticalStackOrientation()) { subviews in
            let index = subviews.base.tagIndex(configuration.$selection)
            LabeledContent {
                WheelPicker_Phone(
                    dataSource: DataSource(subviews: subviews),
                    selection: Binding(
                        get: { [index.wrappedValue ?? 0] },
                        set: { index.wrappedValue = $0.first }
                    )
                )
            } label: {
                configuration.label
            }
            .input(AccessibilityCombinedLabeledContent.self)
            .wheelPickerLabelsHidden()
        }
    }
}

// MARK: - WheelPickerLabelsHiddenModifier

extension View {
    fileprivate func wheelPickerLabelsHidden() -> some View {
        modifier(StaticIf(Semantics.WheelPickerShouldHideLabels.self, then: WheelPickerLabelsHiddenModifier()))
    }
}

private struct WheelPickerLabelsHiddenModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.labelsHidden()
    }
}

// MARK: - DataSource

private struct DataSource: CustomWheelPickerDataSource {
    var subviews: SubviewsCollection

    var columnCount: Int { 1 }

    func rows(in column: Int) -> [WheelPickerRow<AnyHashable, Subview>] {
        subviews.map {
            WheelPickerRow(
                identifier: AnyHashable($0.id),
                cell: $0,
                isDisabled: !$0[IsSelectionEnabledTraitKey.self]
            )
        }
    }
}
#endif
