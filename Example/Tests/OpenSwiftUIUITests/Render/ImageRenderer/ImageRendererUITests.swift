//
//  ImageRendererUITests.swift
//  OpenSwiftUIUITests

import SnapshotTesting
import Testing
@testable import TestingHost

@MainActor
@Suite(.snapshots(record: .never, diffTool: diffTool))
struct ImageRendererUITests {
    @Test
    func award() {
        openSwiftUIAssertSnapshot(
            of: ImageRendererExample(),
            size: CGSize(width: 220, height: 310)
        )
    }

    @Test
    func gradientEllipse() {
        openSwiftUIAssertSnapshot(
            of: RenderedImageExample(),
            size: CGSize(width: 320, height: 220)
        )
    }
}
