//
//  MaskEffectUITests.swift
//  OpenSwiftUIUITests

import SnapshotTesting
import Testing
@testable import TestingHost

@MainActor
@Suite(.snapshots(record: .never, diffTool: diffTool))
struct MaskEffectUITests {
    @Test
    func rectangleOpacity() {
        openSwiftUIAssertSnapshot(
            of: MaskExample(),
            drawHierarchyInKeyWindow: true
        )
    }
}
