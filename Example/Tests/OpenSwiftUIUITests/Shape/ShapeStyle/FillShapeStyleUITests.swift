//
//  FillShapeStyleUITests.swift
//  OpenSwiftUIUITests

import SnapshotTesting
import Testing
@testable import TestingHost

@MainActor
@Suite(.snapshots(record: .never, diffTool: diffTool))
struct FillShapeStyleUITests {
    @Test(arguments: [ColorScheme.light, .dark])
    func fillLevels(colorScheme: ColorScheme) {
        openSwiftUIAssertSnapshot(
            of: FillShapeStyleExample()
                .environment(\.colorScheme, colorScheme),
            size: CGSize(width: 240, height: 260),
            named: colorScheme == .dark ? "dark" : "light"
        )
    }

    @Test(arguments: [ColorScheme.light, .dark])
    func fillOnMaterial(colorScheme: ColorScheme) {
        openSwiftUIAssertSnapshot(
            of: FillShapeStyleMaterialExample()
                .environment(\.colorScheme, colorScheme),
            drawHierarchyInKeyWindow: true,
            size: CGSize(width: 240, height: 180),
            named: colorScheme == .dark ? "dark" : "light"
        )
    }
}
