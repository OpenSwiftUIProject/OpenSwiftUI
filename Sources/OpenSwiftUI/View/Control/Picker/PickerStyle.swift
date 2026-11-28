//
//  PickerStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: C0971D6B8A5FF9F4D88F3BC1A96ED172 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - PickerStyle

/// A type that specifies the appearance and interaction of all pickers within
/// a view hierarchy.
@available(OpenSwiftUI_v1_0, *)
public protocol PickerStyle {
    /// Builds the appearance and interaction content for a picker.
    ///
    /// All picker styles need to:
    /// * Include the ``PickerStyle/label`` of the configuration in some way.
    /// * Display the selected ``PickerStyle/content`` that corresponds to
    /// `selection.value`.
    /// * Enable selection from the complete set of options in
    /// ``PickerStyle/content``.
    static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable

    /// All picker styles need to:
    /// * Include the ``PickerStyle/label`` of the configuration in some way.
    /// * Display the selected ``PickerStyle/content`` that corresponds to
    /// `selection.value`.
    /// * Enable selection from the complete set of options in
    /// ``PickerStyle/content``.
    static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable
}

// MARK: - _PickerValue

@available(OpenSwiftUI_v1_0, *)
public struct _PickerValue<Style, SelectionValue> where Style: PickerStyle, SelectionValue: Hashable {
    var style: Style
    var configuration: PickerStyleConfiguration<SelectionValue>

    @_spi(UIFrameworks)
    @available(OpenSwiftUI_v6_0, *)
    public var label: some View {
        PickerStyleConfiguration<SelectionValue>.Label()
    }

    @_spi(UIFrameworks)
    @available(OpenSwiftUI_v6_0, *)
    public var content: some View {
        PickerStyleConfiguration<SelectionValue>.Content()
    }

    @_spi(UIFrameworks)
    @available(OpenSwiftUI_v6_0, *)
    public var selection: Binding<SelectionValue> {
        configuration.$selection
    }

    struct Init1: Rule {
        @Attribute var base: ResolvedPicker<SelectionValue>
        var style: Style

        var value: _PickerValue {
            _PickerValue(style: style, configuration: base.configuration)
        }
    }

    struct Init2: Rule {
        @Attribute var base: ResolvedPicker<SelectionValue>
        @Attribute var style: Style

        var value: _PickerValue {
            _PickerValue(style: style, configuration: base.configuration)
        }
    }
}

@available(*, unavailable)
extension _PickerValue: Sendable {}

// MARK: - View + PickerStyle

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Sets the style for pickers within this view.
    nonisolated public func pickerStyle<S>(_ style: S) -> some View where S: PickerStyle {
        modifier(PickerStyleWriter(style: style))
    }

    func pickerStyle<S, C>(_ style: S, in context: C) -> some View where S: PickerStyle, C: StyleContext {
        modifier(PickerStyleWriter(style: style).requiring(C.self))
    }

    func pickerStyle<P, S>(_ style: S, if predicate: P.Type) -> some View where P: ViewInputPredicate, S: PickerStyle {
        modifier(PickerStyleWriter(style: style).requiring(predicate))
    }
}

// MARK: - PickerStyleConfiguration

struct PickerStyleConfiguration<SelectionValue> where SelectionValue: Hashable {
    struct Label: ViewAlias {}
    struct Content: ViewAlias {}
    struct CurrentValueLabel: ViewAlias {}

    @Binding var selection: SelectionValue
    var multiSelection: [Binding<SelectionValue>]
    var currentValueLabel: CurrentValueLabel?

    var label: Label { Label() }
    var content: Content { Content() }

    init(selection: [Binding<SelectionValue>]) {
        _selection = Binding(flattening: selection)
        multiSelection = selection
        currentValueLabel = nil
    }

    #if os(macOS)
    func selectedIndices(children: SubviewsCollection) -> [Int] {
        selectedBoundIndices(children: children).compactMap { $0.wrappedValue }
    }
    #endif

    func selectedBoundIndices(children: SubviewsCollection) -> [Binding<Int?>] {
        multiSelection.map { children.base.tagIndex($0) }
    }
}

// MARK: - ResolvedPicker

struct ResolvedPicker<SelectionValue>: PrimitiveView where SelectionValue: Hashable {
    var configuration: PickerStyleConfiguration<SelectionValue>

    nonisolated static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        if let style = inputs[PickerStyleInput.self] {
            return style.type.makeView(view: view, style: style, inputs: inputs)
        } else {
            return makeView(view: view, style: DefaultPickerStyle(), inputs: inputs)
        }
    }

    nonisolated static func _makeViewList(view: _GraphValue<Self>, inputs: _ViewListInputs) -> _ViewListOutputs {
        if let style = inputs[PickerStyleInput.self] {
            return style.type.makeViewList(view: view, style: style, inputs: inputs)
        } else {
            return makeViewList(view: view, style: DefaultPickerStyle(), inputs: inputs)
        }
    }

    nonisolated private static func makeView<S>(
        view: _GraphValue<Self>,
        style: S,
        inputs: _ViewInputs
    ) -> _ViewOutputs where S: PickerStyle {
        let value = _GraphValue(_PickerValue<S, SelectionValue>.Init1(base: view.value, style: style))
        return S._makeView(value: value, inputs: inputs)
    }

    nonisolated private static func makeViewList<S>(
        view: _GraphValue<Self>,
        style: S,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where S: PickerStyle {
        let value = _GraphValue(_PickerValue<S, SelectionValue>.Init1(base: view.value, style: style))
        return S._makeViewList(value: value, inputs: inputs)
    }
}

// MARK: - PickerStyleWriter

struct PickerStyleWriter<Style>: PrimitiveViewModifier, _GraphInputsModifier where Style: PickerStyle {
    var style: Style

    nonisolated static func _makeInputs(modifier: _GraphValue<Self>, inputs: inout _GraphInputs) {
        inputs[PickerStyleInput.self] = AnyStyle(
            type: StyleType<Style>.self,
            value: modifier.value[offset: { .of(&$0.style) }].identifier
        )
    }
}

private struct PickerStyleInput: ViewInput {
    static let defaultValue: AnyStyle? = nil
}

private struct AnyStyle {
    let type: any AnyStyleType.Type
    let value: AnyAttribute
}

private protocol AnyStyleType {
    static func makeView<SelectionValue>(
        view: _GraphValue<ResolvedPicker<SelectionValue>>,
        style: AnyStyle,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable

    static func makeViewList<SelectionValue>(
        view: _GraphValue<ResolvedPicker<SelectionValue>>,
        style: AnyStyle,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable
}

private struct StyleType<Style>: AnyStyleType where Style: PickerStyle {
    static func makeView<SelectionValue>(
        view: _GraphValue<ResolvedPicker<SelectionValue>>,
        style: AnyStyle,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let value = _GraphValue(_PickerValue<Style, SelectionValue>.Init2(
            base: view.value,
            style: Attribute(identifier: style.value)
        ))
        return Style._makeView(value: value, inputs: inputs)
    }

    static func makeViewList<SelectionValue>(
        view: _GraphValue<ResolvedPicker<SelectionValue>>,
        style: AnyStyle,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let value = _GraphValue(_PickerValue<Style, SelectionValue>.Init2(
            base: view.value,
            style: Attribute(identifier: style.value)
        ))
        return Style._makeViewList(value: value, inputs: inputs)
    }
}
