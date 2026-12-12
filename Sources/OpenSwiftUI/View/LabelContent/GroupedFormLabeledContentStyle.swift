//
//  GroupedFormLabeledContentStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Partial
//  ID: 0481B0D26895C528738CA5BBB60A8193 (SwiftUI)

import OpenSwiftUICore

// MARK: TopAlignedFormValueKey

struct TopAlignedFormValueKey: LayoutValueKey {
    static let defaultValue: Bool = false
}

// MARK: - ReducedGroupedFormRowBottomPaddingLayoutKey

struct ReducedGroupedFormRowBottomPaddingLayoutKey: LayoutValueKey {
    static let defaultValue: Bool = false
}

// MARK: - View + requiresHorizontalLabeledContentLayout

extension View {
    func requiresHorizontalLabeledContentLayout(_ value: Bool) -> some View {
        environment(\.requireHorizontalLabelContentLayout, value)
    }
}

private struct RequireHorizontalLabelContentLayoutKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    fileprivate var requireHorizontalLabelContentLayout: Bool {
        get { self[RequireHorizontalLabelContentLayoutKey.self] }
        set { self[RequireHorizontalLabelContentLayoutKey.self] = newValue }
    }
}
