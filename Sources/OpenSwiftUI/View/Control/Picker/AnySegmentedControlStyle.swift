//
//  AnySegmentedControlStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 75C503F9FA0DAB6927D8027C1FEBACD2 (SwiftUI)

import OpenSwiftUICore

// MARK: - AnySegmentedControlStyle

struct AnySegmentedControlStyle: SegmentedControlStyle {
    private let box: AnyStyleBox

    init<S: SegmentedControlStyle>(_ style: S) {
        box = StyleBox(base: style)
    }

    func body(configuration: ResolvedSegmentedControl) -> AnyView {
        box.body(configuration: configuration)
    }
}

// MARK: - AnyStyleBox

private class AnyStyleBox {
    func body(configuration: ResolvedSegmentedControl) -> AnyView {
        _openSwiftUIUnreachableCode()
    }
}

// MARK: - StyleBox

private final class StyleBox<S: SegmentedControlStyle>: AnyStyleBox {
    let base: S

    init(base: S) {
        self.base = base
    }

    override func body(configuration: ResolvedSegmentedControl) -> AnyView {
        AnyView(base.body(configuration: configuration))
    }
}
