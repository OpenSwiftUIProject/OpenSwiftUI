//
//  DisplayListEncodingTests.swift
//  OpenSwiftUICoreTests

import Foundation
@_spi(Private)
@testable import OpenSwiftUICore
import Testing

@MainActor
struct DisplayListEncodingTests {
    @Test
    func emptyList() throws {
        let data = try ProtobufEncoder.encoding(DisplayList())
        #expect(data.isEmpty)
    }

    @Test(arguments: [
        (UInt32(0), Data([0x0a, 0x02, 0x1a, 0x00])),
        (UInt32(127), Data([0x0a, 0x04, 0x1a, 0x00, 0x20, 0x7f])),
        (UInt32(128), Data([0x0a, 0x05, 0x1a, 0x00, 0x20, 0x80, 0x01])),
        (UInt32.max, Data([0x0a, 0x08, 0x1a, 0x00, 0x20, 0xff, 0xff, 0xff, 0xff, 0x0f])),
    ])
    func emptyItemRetainsFrameAndIdentity(identity: UInt32, expected: Data) throws {
        let list = DisplayList([item(.empty, identity: identity)])
        let data = try ProtobufEncoder.encoding(list)
        #expect(data == expected)
    }

    @Test(arguments: [0, 1, 42])
    func itemVersionIsNotSerialized(version: Int) throws {
        let list = DisplayList([item(.empty, version: version)])
        let data = try ProtobufEncoder.encoding(list)
        #expect(data == Data([0x0a, 0x02, 0x1a, 0x00]))
    }

    @Test
    func frameComponentsKeepTheirFieldOrder() throws {
        let list = DisplayList([item(
            .empty,
            frame: CGRect(x: 1, y: 2, width: 3, height: 4)
        )])
        let data = try ProtobufEncoder.encoding(list)
        #expect(data == Data([
            0x0a, 0x16, 0x1a, 0x14,
            0x0d, 0x00, 0x00, 0x80, 0x3f,
            0x15, 0x00, 0x00, 0x00, 0x40,
            0x1d, 0x00, 0x00, 0x40, 0x40,
            0x25, 0x00, 0x00, 0x80, 0x40,
        ]))
    }

    @Test
    func itemsKeepTheirOrder() throws {
        let list = DisplayList([
            item(.empty, identity: 2),
            item(.empty, identity: 1),
        ])
        let data = try ProtobufEncoder.encoding(list)
        #expect(data == Data([
            0x0a, 0x04, 0x1a, 0x00, 0x20, 0x02,
            0x0a, 0x04, 0x1a, 0x00, 0x20, 0x01,
        ]))
    }

    @Test
    func identityEffectKeepsEmptyChildList() throws {
        let list = DisplayList(item(.effect(.identity, .init())))
        let data = try ProtobufEncoder.encoding(list)
        #expect(data == Data([0x0a, 0x06, 0x12, 0x02, 0x12, 0x00, 0x1a, 0x00]))
    }

    @Test
    func nestedListRetainsChildFrameAndIdentity() throws {
        let child = DisplayList([item(.empty, identity: 2)])
        let list = DisplayList(item(.effect(.identity, child), identity: 1))
        let data = try ProtobufEncoder.encoding(list)
        #expect(data == Data([
            0x0a, 0x0e,
            0x12, 0x08, 0x12, 0x06, 0x0a, 0x04, 0x1a, 0x00, 0x20, 0x02,
            0x1a, 0x00, 0x20, 0x01,
        ]))
    }

    @Test
    func emptyStatesKeepTheirMessage() throws {
        let list = DisplayList(item(.states([])))
        let data = try ProtobufEncoder.encoding(list)
        #expect(data == Data([0x0a, 0x04, 0x2a, 0x00, 0x1a, 0x00]))
    }

    @Test
    func statesKeepTheirOrderAndEmptyLists() throws {
        var first = StrongHash()
        first.words.0 = 1
        var second = StrongHash()
        second.words.0 = 2
        let list = DisplayList(item(.states([
            (first, .init()),
            (second, .init()),
        ])))
        let data = try ProtobufEncoder.encoding(list)
        #expect(data == Data([
            0x0a, 0x3c, 0x2a, 0x38,
            0x0a, 0x1a, 0x0a, 0x16, 0x0a, 0x14,
            0x01, 0x00, 0x00, 0x00,
            0x00, 0x00, 0x00, 0x00,
            0x00, 0x00, 0x00, 0x00,
            0x00, 0x00, 0x00, 0x00,
            0x00, 0x00, 0x00, 0x00,
            0x12, 0x00,
            0x0a, 0x1a, 0x0a, 0x16, 0x0a, 0x14,
            0x02, 0x00, 0x00, 0x00,
            0x00, 0x00, 0x00, 0x00,
            0x00, 0x00, 0x00, 0x00,
            0x00, 0x00, 0x00, 0x00,
            0x00, 0x00, 0x00, 0x00,
            0x12, 0x00, 0x1a, 0x00,
        ]))
    }

    @Test(arguments: [
        (DisplayList.Content.Value.color(.black), Data([0x0a, 0x00])),
        (.placeholder(id: .none), Data([0x42, 0x00])),
        (.placeholder(id: .init(decodedValue: 7)), Data([0x42, 0x02, 0x08, 0x07])),
        (.shape(Path(), _AnyResolvedPaint(Color.Resolved.black), .init()), Data([
            0x1a, 0x06, 0x0a, 0x00, 0x12, 0x02, 0x0a, 0x00,
        ])),
        (.flattened(.init(), .zero, .init()), Data([0x32, 0x02, 0x0a, 0x00])),
        (.chameleonColor(fallback: .black, filters: []), Data([0x62, 0x00])),
        (.chameleonColor(fallback: .black, filters: [.brightness(0), .luminanceToAlpha]), Data([
            0x62, 0x06, 0x12, 0x00, 0x12, 0x02, 0x52, 0x00,
        ])),
        (.backdrop(.init(scale: 0, color: .clear, filters: [])), Data([
            0x5a, 0x07, 0x12, 0x05, 0x25, 0x00, 0x00, 0x00, 0x00,
        ])),
        (.platformView(EmptyViewFactory()), Data([0x4a, 0x00])),
        (.platformLayer(EmptyViewFactory()), Data([0x52, 0x00])),
        (.view(EmptyViewFactory()), Data([0x3a, 0x00])),
    ] as [(DisplayList.Content.Value, Data)])
    func contentWireRepresentations(value: DisplayList.Content.Value, expected: Data) throws {
        let data = try ProtobufEncoder.encoding(value)
        #expect(data == expected)
    }

    @Test(arguments: [
        (UInt16(0), Data([
            0x0a, 0x08, 0x0a, 0x04, 0x0a, 0x02, 0x42, 0x00, 0x1a, 0x00,
        ])),
        (UInt16(1), Data([
            0x0a, 0x0a, 0x0a, 0x06, 0x0a, 0x02, 0x42, 0x00, 0x10, 0x01, 0x1a, 0x00,
        ])),
    ])
    func contentSeedOmitsZero(seed: UInt16, expected: Data) throws {
        let list = DisplayList(item(.content(.init(
            .placeholder(id: .none),
            seed: .init(decodedValue: seed)
        ))))
        let data = try ProtobufEncoder.encoding(list)
        #expect(data == expected)
    }

    @Test
    func flattenedContentEncodesItsChildAndOrigin() throws {
        let child = DisplayList([item(.empty, identity: 2)])
        let value = DisplayList.Content.Value.flattened(child, CGPoint(x: 1, y: 0), .init())
        let data = try ProtobufEncoder.encoding(value)
        #expect(data == Data([
            0x32, 0x0f,
            0x0a, 0x06, 0x0a, 0x04, 0x1a, 0x00, 0x20, 0x02,
            0x12, 0x05, 0x0d, 0x00, 0x00, 0x80, 0x3f,
        ]))
    }

    @Test(arguments: [
        (DisplayList.Effect.identity, Data()),
        (.geometryGroup, Data([0x0a, 0x00])),
        (.compositingGroup, Data([0x12, 0x00])),
        (.opacity(0), Data([0x1d, 0x00, 0x00, 0x00, 0x00])),
        (.opacity(0.5), Data([0x1d, 0x00, 0x00, 0x00, 0x3f])),
        (.blendMode(.normal), Data([0x22, 0x02, 0x08, 0x00])),
        (.properties([]), Data([0x50, 0x00])),
        (.backdropGroup(false), Data([0x78, 0x00])),
        (.backdropGroup(true), Data([0x78, 0x01])),
        (.platform(.identity), Data([0x8a, 0x01, 0x00])),
        (.transform(.affine(.identity)), Data([0x3a, 0x00])),
        (.transform(.projection(.init())), Data([0x42, 0x00])),
        (.mask(.init()), Data([0x32, 0x02, 0x0a, 0x00])),
        (.clip(Path(), .init()), Data([0x2a, 0x02, 0x0a, 0x00])),
    ] as [(DisplayList.Effect, Data)])
    func basicEffectWireRepresentations(effect: DisplayList.Effect, expected: Data) throws {
        let data = try ProtobufEncoder.encoding(effect)
        #expect(data == expected)
    }

    @Test(arguments: [
        (DisplayList.Effect.filter(.brightness(0)), Data([0x4a, 0x00])),
        (.filter(.saturation(1)), Data([0x4a, 0x09, 0x39, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x3f])),
        (.filter(.blur(.init())), Data([0x4a, 0x02, 0x0a, 0x00])),
        (.filter(.projection(.init())), Data([0x4a, 0x02, 0x1a, 0x00])),
        (.filter(.averageColor), Data([0x4a, 0x03, 0x82, 0x01, 0x00])),
        (.filter(.luminanceToAlpha), Data([0x4a, 0x02, 0x52, 0x00])),
        (.filter(.colorMatrix(.init(), premultiplied: false)), Data([0x4a, 0x02, 0x22, 0x00])),
        (.filter(.colorMatrix(.init(), premultiplied: true)), Data([0x4a, 0x05, 0x22, 0x00, 0x98, 0x01, 0x01])),
    ] as [(DisplayList.Effect, Data)])
    func filterEffectWireRepresentations(effect: DisplayList.Effect, expected: Data) throws {
        let data = try ProtobufEncoder.encoding(effect)
        #expect(data == expected)
    }

    @Test(arguments: [
        (DisplayList.Effect.contentTransition(.init()), Data([0x82, 0x01, 0x00])),
        (.contentTransition(.init(transition: .identity)), Data([0x82, 0x01, 0x06, 0x0a, 0x04, 0x0a, 0x02, 0x0a, 0x00])),
        (.interpolatorAnimation(.init(value: nil, animation: nil)), Data([0xa2, 0x01, 0x00])),
    ] as [(DisplayList.Effect, Data)])
    func animationEffectWireRepresentations(effect: DisplayList.Effect, expected: Data) throws {
        let data = try ProtobufEncoder.encoding(effect)
        #expect(data == expected)
    }

    @Test
    func maskEncodesChildListAndOptions() throws {
        let child = DisplayList([item(.empty, identity: 2)])
        let effect = DisplayList.Effect.mask(child, .inverse)
        let data = try ProtobufEncoder.encoding(effect)
        #expect(data == Data([
            0x32, 0x0a,
            0x0a, 0x06, 0x0a, 0x04, 0x1a, 0x00, 0x20, 0x02,
            0x10, 0x01,
        ]))
    }

    @Test
    func clipEncodesNondefaultFillStyleAndOptions() throws {
        let effect = DisplayList.Effect.clip(Path(), .init(eoFill: true, antialiased: false), .inverse)
        let data = try ProtobufEncoder.encoding(effect)
        #expect(data == Data([
            0x2a, 0x0a, 0x0a, 0x00,
            0x12, 0x04, 0x08, 0x01, 0x10, 0x00,
            0x18, 0x01,
        ]))
    }

    @Test(arguments: [
        (Path(), Data()),
        (Path(CGRect.zero), Data([0x0a, 0x00])),
        (Path(ellipseIn: .zero), Data([0x12, 0x00])),
        (Path(roundedRect: CGRect(x: 0, y: 0, width: 4, height: 2), cornerRadius: 1, style: .circular), Data([
            0x1a, 0x18,
            0x0a, 0x0a, 0x1d, 0x00, 0x00, 0x80, 0x40, 0x25, 0x00, 0x00, 0x00, 0x40,
            0x12, 0x0a, 0x0d, 0x00, 0x00, 0x80, 0x3f, 0x15, 0x00, 0x00, 0x80, 0x3f,
        ])),
    ])
    func primitivePathWireRepresentations(path: Path, expected: Data) throws {
        let data = try ProtobufEncoder.encoding(path)
        #expect(data == expected)
    }

    @Test(arguments: [
        (ContentTransition.default, Data([0x0a, 0x00])),
        (.identity, Data([0x0a, 0x02, 0x0a, 0x00])),
        (.opacity, Data([0x0a, 0x02, 0x12, 0x00])),
        (.interpolate, Data([0x0a, 0x02, 0x1a, 0x00])),
    ])
    func contentTransitionWireRepresentations(transition: ContentTransition, expected: Data) throws {
        let data = try ProtobufEncoder.encoding(transition)
        #expect(data == expected)
    }

    @Test
    func luminanceCurveKeepsPackedValueOrder() throws {
        let curve = GraphicsFilter.LuminanceCurve(curve: .init((1, 2, 3, 4)), amount: 0)
        let data = try ProtobufEncoder.encoding(curve)
        #expect(data == Data([
            0x0a, 0x10,
            0x00, 0x00, 0x80, 0x3f,
            0x00, 0x00, 0x00, 0x40,
            0x00, 0x00, 0x40, 0x40,
            0x00, 0x00, 0x80, 0x40,
        ]))
    }

    @Test(arguments: [false, true])
    func archiveEffectIsRejected(hasIDs: Bool) throws {
        let ids: DisplayList.ArchiveIDs? = hasIDs
            ? .init(uuid: UUID(), stableIDs: .init())
            : nil
        #expect(throws: ProtobufEncoder.EncodingError.self) {
            try ProtobufEncoder.encoding(DisplayList.Effect.archive(ids))
        }
    }

    @Test
    func coreAnimationFilterBlendModeIsRejected() {
        let effect = DisplayList.Effect.blendMode(.caFilter(NSObject()))
        #expect(throws: ProtobufEncoder.EncodingError.self) {
            try ProtobufEncoder.encoding(effect)
        }
    }

    private func item(
        _ value: DisplayList.Item.Value,
        frame: CGRect = .zero,
        identity: UInt32 = 0,
        version: Int = 0
    ) -> DisplayList.Item {
        .init(
            value,
            frame: frame,
            identity: .init(decodedValue: identity),
            version: .init(decodedValue: version)
        )
    }
}
