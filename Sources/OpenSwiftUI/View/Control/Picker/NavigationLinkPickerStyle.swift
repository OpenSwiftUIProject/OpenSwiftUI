//
//  NavigationLinkPickerStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: DE82FA60EC7A32A5F4EFD675A5D449D6 (SwiftUI)

public import OpenSwiftUICore

// MARK: - PickerStyle + NavigationLink [TBA]

@available(OpenSwiftUI_v4_0, *)
@available(macOS, unavailable)
extension PickerStyle where Self == NavigationLinkPickerStyle {
    /// A picker style represented by a navigation link that presents the options
    /// by pushing a List-style picker view.
    ///
    /// In navigation stacks, prefer the default ``PickerStyle/menu`` style.
    /// Consider the navigation link style when you have a large number of
    /// options or your design is better expressed by pushing onto a stack.
    ///
    /// To apply this style to a picker, or to a view that contains pickers,
    /// use the ``View/pickerStyle(_:)`` modifier.
    @_alwaysEmitIntoClient
    public static var navigationLink: NavigationLinkPickerStyle { .init() }
}

// MARK: - NavigationLinkPickerStyle [TBA]

/// A picker style represented by a navigation link that presents the options
/// by pushing a List-style picker view.
///
/// In navigation stacks, prefer the default ``PickerStyle/menu`` style.
/// Consider the navigation link style when you have a large number of
/// options or your design is better expressed by pushing onto a stack.
///
/// You can also use ``PickerStyle/navigationLink`` to construct this style.
@available(OpenSwiftUI_v4_0, *)
@available(macOS, unavailable)
public struct NavigationLinkPickerStyle: PickerStyle {
    var labelAxis: Axis?

    /// Creates a navigation link picker style.
    public init() {
        labelAxis = nil
    }

    public static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        // TODO: Requires NavigationLink and picker navigation content.
        _openSwiftUIUnimplementedFailure()
    }

    public static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        // TODO: Requires NavigationLink and picker navigation content.
        _openSwiftUIUnimplementedFailure()
    }
}

@available(*, unavailable)
extension NavigationLinkPickerStyle: Sendable {}
