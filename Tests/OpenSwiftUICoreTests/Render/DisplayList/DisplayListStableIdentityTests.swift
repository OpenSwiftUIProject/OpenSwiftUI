//
//  DisplayListStableIdentityTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import Testing

struct DisplayListStableIdentityTests {
    @Test
    func formUnionKeepsExistingIdentity() {
        let key = DisplayList.Identity(decodedValue: 1)
        var first = DisplayList.StableIdentityMap()
        var second = DisplayList.StableIdentityMap()
        first[key] = .init(hash: .init(of: 1), serial: 1)
        second[key] = .init(hash: .init(of: 2), serial: 2)

        first.formUnion(second)

        #expect(first[key] == .init(hash: .init(of: 1), serial: 1))
    }

    @Test
    func childHashIncludesParent() {
        let root = DisplayList.StableIdentityScope(root: .init())
        let child = DisplayList.StableIdentityScope(id: UInt64(7), parent: root)
        let nested = DisplayList.StableIdentityScope(id: UInt64(7), parent: child)
        var expected = StrongHash()
        expected.words = (0xaa4e6020, 0x4624da25, 0x616119e9, 0xb85b5528, 0xcd68cfa0)
        #expect(child.hash == expected)
        #expect(nested.hash != child.hash)
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    @MainActor
    func scopesShareTheRootAndInvalidateCachedLookups() {
        let graph = ViewGraph(rootViewType: EmptyView.self)
        graph.globalSubgraph.apply {
            var inputs = _ViewInputs(withoutGeometry: graph.graphInputs)
            let root = DisplayList.StableIdentityRoot()
            let key = DisplayList.Identity(decodedValue: 1)
            #expect(inputs.base.stableIDScope == nil)
            inputs.configureStableIDs(root: root)
            #expect(inputs.base.stableIDScope != nil)
            #expect(root[key] == nil)

            var child = inputs
            child.base.pushStableIndex(7)
            child.pushIdentity(key)
            let next = child.makeStableIdentity()
            #expect(root[key] == .init(hash: next.hash, serial: 1))
            #expect(next.serial == 2)
            #expect(inputs.makeStableIdentity() == .init(hash: .init(of: "root"), serial: 1))

            child.pushIdentity(key)
            #expect(root[key] == .init(hash: next.hash, serial: 3))
        }
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    @MainActor
    func expiredScopeDoesNotHideItsReplacement() {
        let graph = ViewGraph(rootViewType: EmptyView.self)
        graph.globalSubgraph.apply {
            var inputs = _ViewInputs(withoutGeometry: graph.graphInputs)
            let root = DisplayList.StableIdentityRoot()
            let key = DisplayList.Identity(decodedValue: 1)
            inputs.configureStableIDs(root: root)
            let subgraph = Subgraph(graph: graph.graph)
            var old = inputs
            subgraph.apply {
                old.base.pushStableID("old")
                old.pushIdentity(key)
            }
            #expect(root[key] != nil)
            subgraph.invalidate()
            #expect(old.base.stableIDScope == nil)

            inputs.base.pushStableID("new")
            inputs.pushIdentity(key)
            #expect(root[key]?.hash == inputs.makeStableIdentity().hash)
        }
    }

    @Test
    func mapWireFormat() throws {
        var hash = StrongHash()
        hash.words = (1, 2, 3, 4, 5)
        var map = DisplayList.StableIdentityMap()
        map[.init(decodedValue: 128)] = .init(hash: hash, serial: 128)
        let data = try ProtobufEncoder.encoding(map)
        #expect(data == Data([
            0x0a, 0x20, 0x08, 0x80, 0x01, 0x12, 0x1b, 0x0a, 0x16, 0x0a, 0x14,
            1, 0, 0, 0, 2, 0, 0, 0, 3, 0, 0, 0, 4, 0, 0, 0, 5, 0, 0, 0,
            0x10, 0x80, 0x01,
        ]))
        var decoder = ProtobufDecoder(data)
        let decoded = try DisplayList.StableIdentityMap(from: &decoder)
        #expect(decoded.map == map.map)
    }

    @Test
    func explicitZeroKeyDecodesButIsOmittedOnWrite() throws {
        var decoder = ProtobufDecoder(Data([0x0a, 0x04, 0x08, 0x00, 0x12, 0x00]))
        let map = try DisplayList.StableIdentityMap(from: &decoder)
        #expect(map[.none] == .init(hash: .init(), serial: 0))

        let data = try ProtobufEncoder.encoding(map)
        #expect(data == Data([0x0a, 0x1a, 0x12, 0x18, 0x0a, 0x16, 0x0a, 0x14]) + Data(count: 20))
    }

    @Test
    func mapSkipsUnknownFieldsAndKeepsLastEntry() throws {
        var decoder = ProtobufDecoder(Data([
            0x18, 0x01,
            0x0a, 0x06, 0x08, 0x01, 0x12, 0x02, 0x10, 0x02,
            0x0a, 0x08, 0x12, 0x02, 0x18, 0x03, 0x18, 0x04, 0x08, 0x01,
        ]))
        let decoded = try DisplayList.StableIdentityMap(from: &decoder)
        #expect(decoded[.init(decodedValue: 1)] == .init(hash: .init(), serial: 0))
    }

    @Test(arguments: [
        Data([0x0a, 0x02, 0x08, 0x01]),
        Data([0x0a, 0x02, 0x12, 0x00]),
    ])
    func mapRejectsIncompleteEntries(data: Data) {
        var decoder = ProtobufDecoder(data)
        #expect(throws: ProtobufDecoder.DecodingError.failed) {
            try DisplayList.StableIdentityMap(from: &decoder)
        }
    }
}
