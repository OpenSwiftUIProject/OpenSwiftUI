//
//  SegmentedControlStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 91E7AEBCDB420089F26D4B9E701F51D3 (SwiftUI)

import OpenSwiftUICore

// MARK: - SegmentedControlStyle

protocol SegmentedControlStyle {
    associatedtype Body: View

    @ViewBuilder
    func body(configuration: ResolvedSegmentedControl) -> Body
}

// MARK: - View + segmentedControlStyle

#if os(macOS)
extension View {
    func segmentedControlStyle(_ style: AnySegmentedControlStyle) -> some View {
        environment(\.segmentedControlStyle, style)
    }
}
#endif

// MARK: - EnvironmentValues + segmentedControlStyle

extension EnvironmentValues {
    var segmentedControlStyle: AnySegmentedControlStyle {
        get { self[SegmentedControlStyleKey.self] }
        set { self[SegmentedControlStyleKey.self] = newValue }
    }
}

// MARK: - SegmentedControlStyleKey

private struct SegmentedControlStyleKey: EnvironmentKey {
    static let defaultValue = AnySegmentedControlStyle.default
}
