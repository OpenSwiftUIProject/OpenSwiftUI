//
//  DisplayListDecodingTests.swift
//  OpenSwiftUICoreTests

import Foundation
@_spi(Private)
@testable import OpenSwiftUICore
import Testing

@MainActor
struct DisplayListDecodingTests {
    @Test
    func nestedStatesRebuildFeaturesAndProperties() throws {
        let mask = DisplayList(item(.effect(.properties(.privacySensitive), .init()), id: 3))
        let content = DisplayList(item(.content(.init(
            .placeholder(id: .init(decodedValue: 7)),
            seed: .init(decodedValue: 42)
        )), id: 4))
        let masked = DisplayList(item(.effect(.mask(mask, .inverse), content), id: 2))
        var key = StrongHash()
        key.words.0 = 5
        let original = DisplayList(item(.states([(.init(), .init()), (key, masked)]), id: 1))
        let data = try ProtobufEncoder.encoding(original)
        var decoder = ProtobufDecoder(data)
        let list = try DisplayList(from: &decoder)
        #expect(try ProtobufEncoder.encoding(list) == data)
        #expect(list.features == [.states, .required, .views])
        #expect(list.properties == .privacySensitive)
        #expect(list.version > original.version)
        var identities: [UInt32] = []
        list.forEachIdentity { identity, _ in identities.append(identity.value) }
        #expect(identities == [1, 2, 3, 4])
    }

    @Test
    func flattenedContentReadsUnsignedFlags() throws {
        let data = Data([0x32, 0x08, 0x0a, 0x00, 0x1a, 0x04, 0x18, 0x03, 0x20, 0x06])
        var decoder = ProtobufDecoder(data)
        let content = try DisplayList.Content.Value(from: &decoder)
        guard case let .flattened(_, _, options) = content else {
            Issue.record("Expected flattened content.")
            return
        }
        #expect(options.flags == [.isAccelerated, .isOpaque])
        #expect(try ProtobufEncoder.encoding(content) == data)
    }

    @Test
    func skipsUnknownFieldsBetweenItems() throws {
        var decoder = ProtobufDecoder(Data([
            0x0a, 0x02, 0x20, 0x03,
            0x12, 0x02, 0x20, 0x02,
            0x0a, 0x02, 0x20, 0x01,
        ]))
        let list = try DisplayList(from: &decoder)
        #expect(list.items.map(\.identity.value) == [3, 1])
    }

    @Test(arguments: [
        Data([0x0a, 0x02, 0x12, 0x02, 0x0a, 0x00]),
        Data([0x0a, 0x02, 0x08, 0x00]),
        Data([0x0a] + Array(repeating: UInt8.max, count: 9) + [0x01]),
    ])
    func rejectsInvalidItemMessages(data: Data) {
        #expect(throws: ProtobufDecoder.DecodingError.self) {
            var decoder = ProtobufDecoder(data)
            _ = try DisplayList(from: &decoder)
        }
    }

    @Test(arguments: [Data([0x1a, 0x00]), Data([0x22, 0x00])])
    func rejectsShapesWithoutPaintAndTextWithoutPayload(data: Data) {
        #expect(throws: ProtobufDecoder.DecodingError.self) {
            var decoder = ProtobufDecoder(data)
            _ = try DisplayList.Content.Value(from: &decoder)
        }
    }

    private func item(_ value: DisplayList.Item.Value, id: UInt32) -> DisplayList.Item {
        .init(value, frame: .zero, identity: .init(decodedValue: id), version: .init())
    }
}
