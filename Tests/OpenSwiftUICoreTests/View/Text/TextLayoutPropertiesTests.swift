//
//  TextLayoutPropertiesTests.swift
//  OpenSwiftUICoreTests

import Foundation
@_spi(Private) @testable import OpenSwiftUICore
import Testing

struct TextLayoutPropertiesTests {
    @Test
    func archivePreservesFormattingAndFlags() throws {
        var properties = TextLayoutProperties()
        properties.truncationMode = .middle
        properties.lineLimit = 4
        properties.lowerLineLimit = 1
        properties.minScaleFactor = 0.5
        properties.lineSpacing = -2
        properties.maximumLineHeight = 32
        properties.minimumLineHeight = 8
        properties.hyphenationFactor = 0.25
        properties.bodyHeadOutdent = -4
        properties.pixelLength = 0.5
        properties.multilineTextAlignment = .center
        properties.layoutDirection = .rightToLeft
        properties.transitionStyle = .animatedWidget
        properties.writingMode = .verticalRightToLeft
        properties.widthIsFlexible = true
        properties.textSizing = .adjustsForOversizedCharacters
        properties.sizeFitting = true
        properties.hyphenationDisabled = true

        let archive = Data([
            0x08, 3, 0x10, 8, 0x18, 2,
            0x25, 0, 0, 0, 0x3f, 0x2d, 0, 0, 0, 0xc0,
            0x3d, 0, 0, 0, 0x42, 0x45, 0, 0, 0, 0x41,
            0x4d, 0, 0, 0x80, 0x3e, 0x55, 0, 0, 0x80, 0xc0,
            0x5d, 0, 0, 0, 0x3f, 0x60, 2, 0x68, 1,
            0x72, 2, 0x12, 0, 0x80, 1, 1, 0x88, 1, 1,
            0x90, 1, 2, 0x98, 1, 1, 0xa0, 1, 1,
        ])
        #expect(try ProtobufEncoder.encoding(properties) == archive)
        var decoder = ProtobufDecoder(archive)
        let decoded = try TextLayoutProperties(from: &decoder)
        #expect(decoded == properties)
    }

    @Test
    func lineLimitsDistinguishZeroFromUnlimited() throws {
        var properties = TextLayoutProperties()
        properties.lineLimit = .max
        #expect(try ProtobufEncoder.encoding(properties).isEmpty)
        properties.lineLimit = 0
        properties.lowerLineLimit = -1
        let data = try ProtobufEncoder.encoding(properties)
        #expect(data == Data([0x10, 0, 0x18, 1]))
        var decoder = ProtobufDecoder(data)
        let decoded = try TextLayoutProperties(from: &decoder)
        #expect(decoded.lineLimit == 0)
        #expect(decoded.lowerLineLimit == -1)
    }

    @Test
    func lineHeightMultipleIsEncodeOnly() throws {
        var properties = TextLayoutProperties()
        properties.lineHeightMultiple = 1.5
        let data = try ProtobufEncoder.encoding(properties)
        #expect(data == Data([0x35, 0, 0, 0xc0, 0x3f]))
        var decoder = ProtobufDecoder(data)
        let decoded = try TextLayoutProperties(from: &decoder)
        #expect(decoded.lineHeightMultiple == 0)
    }

    @Test
    func unknownValuesUseDefaultsAndPreserveFollowingFields() throws {
        var decoder = ProtobufDecoder(Data([
            0x08, 9, 0x60, 9, 0x78, 1, 0x80, 1, 9, 0x90, 1, 9, 0x10, 6,
        ]))
        let properties = try TextLayoutProperties(from: &decoder)
        #expect(properties.truncationMode == .tail)
        #expect(properties.multilineTextAlignment == .leading)
        #expect(properties.writingMode == .horizontalTopToBottom)
        #expect(properties.textSizing == .standard)
        #expect(properties.lineLimit == 3)
    }
}
