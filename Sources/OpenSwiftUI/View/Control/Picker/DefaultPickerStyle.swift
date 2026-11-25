//
//  DefaultPickerStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: D8A85CE5088174839D2B6AF4358FAE29 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - PickerStyle + Automatic

@available(OpenSwiftUI_v1_0, *)
extension PickerStyle where Self == DefaultPickerStyle {
    /// The default picker style, based on the picker's context.
    ///
    /// How a picker using the default picker style appears largely depends on
    /// the platform and the view type in which it appears. For example, in a
    /// standard view, the default picker styles by platform are:
    ///
    /// * On iOS and watchOS the default is a wheel.
    /// * On macOS, the default is a pop-up button.
    /// * On tvOS, the default is a segmented control.
    ///
    /// The default picker style may also take into account other factors — like
    /// whether the picker appears in a container view — when setting the
    /// appearance of a picker.
    ///
    /// You can override a picker’s style. To apply the default style to a
    /// picker, or to a view that contains pickers, use the
    /// ``View/pickerStyle(_:)`` modifier.
    @_alwaysEmitIntoClient
    public static var automatic: DefaultPickerStyle { .init() }
}

// MARK: - DefaultPickerStyle

/// The default picker style, based on the picker's context.
///
/// You can also use ``PickerStyle/automatic`` to construct this style.
@available(OpenSwiftUI_v1_0, *)
public struct DefaultPickerStyle: PickerStyle {
    /// Creates a default picker style.
    public init() {
        _openSwiftUIEmptyStub()
    }

    public static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    public static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }

    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<DefaultPickerStyle, SelectionValue>

        var value: some View {
            #if os(macOS)
            ResolvedPicker(configuration: base.configuration)
                .pickerStyle(ToolbarPickerStyle(), in: .toolbar)
                .pickerStyle(MenuPickerStyle(), in: .menu)
                .pickerStyle(MenuPickerStyle(), if: InterfaceIdiomPredicate<MacInterfaceIdiom>.self)
            #elseif os(iOS) || os(visionOS)
            ResolvedPicker(configuration: base.configuration)
                .pickerStyle(ListMenuPickerStyle(), in: .hostingConfiguration)
                .pickerStyle(ListMenuPickerStyle(), if: UseMenuPickerStyleInList.self)
                .pickerStyle(NavigationLinkPickerStyle(), in: .groupedList)
                .pickerStyle(NavigationLinkPickerStyle(), in: .insetGroupedList)
                .pickerStyle(NavigationLinkPickerStyle(), in: .sidebarList)
                .pickerStyle(NavigationLinkPickerStyle(), in: .groupedForm)
                .pickerStyle(InlinePickerStyle(), in: .menu)
                .pickerStyle(MenuPickerStyle(), if: UseMenuPickerStyleInToolbar.self)
                .pickerStyle(SegmentedPickerStyle(), in: .toolbar)
                .pickerStyle(MenuPickerStyle(), if: Semantics.IOSPickerIsMenuByDefault.self)
                .pickerStyle(WheelPickerStyle())
            #else
            _openSwiftUIPlatformUnimplementedFailure()
            #endif
        }
    }
}

@available(*, unavailable)
extension DefaultPickerStyle: Sendable {}

// MARK: - UseMenuPickerStyleInToolbar

private struct UseMenuPickerStyleInToolbar: ViewInputPredicate {
    static func evaluate(inputs: _GraphInputs) -> Bool {
        StyleContextAcceptsPredicate<ToolbarStyleContext>.evaluate(inputs: inputs)
            && Semantics.IOSPickerIsMenuByDefault.isEnabled
    }
}

// MARK: - UseMenuPickerStyleInList

struct UseMenuPickerStyleInList: ViewInputPredicate {
    static func evaluate(inputs: _GraphInputs) -> Bool {
        (StyleContextAcceptsPredicate<AnyListStyleContext>.evaluate(inputs: inputs)
            || StyleContextAcceptsPredicate<GroupedFormStyleContext>.evaluate(inputs: inputs))
            && Semantics.IOSPickerIsMenuByDefaultInList.isEnabled
    }
}
