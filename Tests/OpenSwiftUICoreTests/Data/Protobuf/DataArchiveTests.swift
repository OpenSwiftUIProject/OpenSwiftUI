//
//  DataArchiveTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

struct DataArchiveTests {
    @Test(arguments: [
        (Data(), ""),
        (Data([0xAB, 0xCD]), "1202abcd"),
    ])
    func inlineData(payload: Data, expected: String) throws {
        let encoded = try ProtobufEncoder.encoding(payload)
        #expect(encoded.hexString == expected)
        var decoder = ProtobufDecoder(encoded)
        #expect(try Data(from: &decoder) == payload)
    }

    @Test
    func attachmentsRoundTripAndDeduplicate() throws {
        let writer = DataArchiveWriter()
        let messages = try [Data([0xAB]), Data([0xCD]), Data([0xAB])].map { payload in
            try ProtobufEncoder.encoding { encoder in
                encoder.userInfo[ArchiveWriter.writerKey] = writer
                try payload.encode(to: &encoder)
            }
        }
        #expect(messages.map(\.hexString) == ["0800", "0801", "0800"])

        let reader = try DataArchiveReader(data: writer.finalizeData())
        #expect(reader.count == 2)
        let decoded = try messages.map { message in
            var decoder = ProtobufDecoder(message)
            decoder.userInfo[ArchiveReader.readerKey] = reader
            return try Data(from: &decoder)
        }
        #expect(decoded == [Data([0xAB]), Data([0xCD]), Data([0xAB])])
    }

    @Test(arguments: ["0800", "1201ff0800"])
    func missingReaderReturnsEmptyData(message: String) throws {
        var decoder = ProtobufDecoder(Data(hexString: message)!)
        #expect(try Data(from: &decoder) == Data())
    }

    @Test
    func wrongTypedUserInfoUsesFallbacks() throws {
        let encoded = try ProtobufEncoder.encoding { encoder in
            encoder.userInfo[ArchiveWriter.writerKey] = "invalid writer"
            try Data([0xAB]).encode(to: &encoder)
        }
        #expect(encoded.hexString == "1201ab")

        var decoder = ProtobufDecoder(Data([0x08, 0x00]))
        decoder.userInfo[ArchiveReader.readerKey] = "invalid reader"
        #expect(try Data(from: &decoder) == Data())
    }

    @Test(arguments: ["0801", "1201ff0801", "08ffffffffffffffff7f"])
    func invalidAttachmentIndexReturnsEmptyData(message: String) throws {
        let writer = DataArchiveWriter()
        _ = try writer.addAttachment(data: Data([0xAB]))
        let reader = try DataArchiveReader(data: writer.finalizeData())
        var decoder = ProtobufDecoder(Data(hexString: message)!)
        decoder.userInfo[ArchiveReader.readerKey] = reader
        #expect(try Data(from: &decoder) == Data())
    }

    @Test(arguments: ["0880808080808080808001", "08ffffffffffffffffff01"])
    func attachmentIndexMustFitInt(message: String) {
        var decoder = ProtobufDecoder(Data(hexString: message)!)
        #expect(throws: ProtobufDecoder.DecodingError.self) {
            try Data(from: &decoder)
        }
    }

    @Test(arguments: [
        ("08001201ff", Data([0xFF])),
        ("1201ff0800", Data([0xAB])),
        ("08001801", Data([0xAB])),
        ("0a020100", Data([0xAB])),
        ("08001200", Data()),
    ])
    func lastRecognizedFieldWins(message: String, expected: Data) throws {
        let writer = DataArchiveWriter()
        _ = try writer.addAttachment(data: Data([0xAB]))
        let reader = try DataArchiveReader(data: writer.finalizeData())
        var decoder = ProtobufDecoder(Data(hexString: message)!)
        decoder.userInfo[ArchiveReader.readerKey] = reader
        #expect(try Data(from: &decoder) == expected)
    }
}
