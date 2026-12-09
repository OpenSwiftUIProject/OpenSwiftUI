//
//  CachedEnvironmentTests.swift
//  OpenSwiftUICoreTests

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly) import OpenSwiftUICore
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
struct CachedEnvironmentTests {
    @Test
    func attribute() {
        let graph = Graph(shared: Graph())
        let globalSubgraph = Subgraph(graph: graph)
        Subgraph.current = globalSubgraph
        defer { Subgraph.current = nil }
        var env = CachedEnvironment(.init(value: .init()))
        let attribute1 = env.attribute(id: .layoutDirection) { $0.layoutDirection }
        let attribute2 = env.attribute(id: .layoutDirection) { $0.layoutDirection }
        #expect(attribute1 == attribute2)
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func animatedFrameProjectionCache() {
        let graph = Graph(shared: Graph())
        let subgraph = Subgraph(graph: graph)
        Subgraph.current = subgraph
        defer { Subgraph.current = nil }

        let base = _GraphInputs(
            time: Attribute(value: Time.zero),
            phase: Attribute(value: _GraphInputs.Phase()),
            environment: Attribute(value: EnvironmentValues()),
            transaction: Attribute(value: Transaction())
        )
        var inputs = _ViewInputs(
            base,
            position: Attribute(value: ViewOrigin.zero),
            size: Attribute(value: ViewSize.zero),
            transform: Attribute(value: ViewTransform()),
            containerPosition: Attribute(value: ViewOrigin.zero),
            hostPreferenceKeys: Attribute(value: PreferenceKeys())
        )
        inputs.needsGeometry = true

        let position1 = inputs.animatedPosition()
        let size1 = inputs.animatedSize()
        let cgSize1 = inputs.animatedCGSize()

        let position2 = inputs.animatedPosition()
        let size2 = inputs.animatedSize()
        let cgSize2 = inputs.animatedCGSize()

        #expect(position1 == position2)
        #expect(size1 == size2)
        #expect(cgSize1 == cgSize2)
    }
}
