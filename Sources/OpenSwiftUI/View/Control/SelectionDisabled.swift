//
//  SelectionDisabled.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by TableRowContent)

public import OpenSwiftUICore

// MARK: - View + SelectionDisabled

extension View {
    /// Controls whether the view can be selected in a container.
    @available(OpenSwiftUI_v5_0, *)
    @_alwaysEmitIntoClient
    nonisolated public func selectionDisabled(_ isDisabled: Bool = true) -> some View {
        _trait(IsSelectionEnabledTraitKey.self, !isDisabled)
    }
}

// MARK: - TableRowContent + SelectionDisabled

// TODO: Add TableRowContent.selectionDisabled(_:) when TableRowContent is available.

// MARK: - IsSelectionEnabledTraitKey

@available(OpenSwiftUI_v5_0, *)
@usableFromInline
struct IsSelectionEnabledTraitKey: _ViewTraitKey {
    @usableFromInline
    static let defaultValue: Bool = true

    @usableFromInline
    typealias Value = Bool
}

@available(*, unavailable)
extension IsSelectionEnabledTraitKey: Sendable {}
