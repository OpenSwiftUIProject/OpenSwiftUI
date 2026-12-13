//
//  ProtobufArchiveTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

struct ProtobufArchiveTests {
    @Test
    func resolvesArchiveFromUserInfoRawKeys() throws {
        let writer = DataArchiveWriter()
        let data = try ProtobufEncoder.encoding { encoder in
            let key = try #require(CodingUserInfoKey(rawValue: "org.OpenSwiftUIProject.OpenSwiftUI.ArchiveWriter"))
            encoder.userInfo[key] = writer
            try encoder.encodeAttachedValue(key: "data") { Data([0xAB, 0xCD]) }
        }
        #expect(data.hexString == "0800")

        let reader = try DataArchiveReader(data: writer.finalizeData())
        let cache = ArchiveReader.Cache([:])
        var decoder = ProtobufDecoder(data)
        let readerKey = try #require(CodingUserInfoKey(rawValue: "org.OpenSwiftUIProject.OpenSwiftUI.ArchiveReader"))
        let cacheKey = try #require(CodingUserInfoKey(rawValue: "org.OpenSwiftUIProject.OpenSwiftUI.ArchiveReader.cache"))
        decoder.userInfo[readerKey] = reader
        decoder.userInfo[cacheKey] = cache
        let value = try decoder.decodeAttachedValue(as: String.self) { $0.hexString }
        #expect(value == "abcd")
        #expect(cache.value[0] as? String == "abcd")
    }

    @Test
    func inlineValueDoesNotNeedReader() throws {
        var decoder = ProtobufDecoder(Data([0x12, 2, 0xAB, 0xCD, 0x18, 1]))
        let value = try decoder.decodeAttachedValue(as: String.self) { $0.hexString }
        #expect(value == "abcd")
    }

    @Test
    func repeatedReferenceUsesSharedCache() throws {
        let reader = try makeReader()
        let cache = ArchiveReader.Cache([:])
        var calls = 0
        for _ in 0..<2 {
            var decoder = ProtobufDecoder(Data([8, 0]))
            decoder.userInfo[ArchiveReader.readerKey] = reader
            decoder.userInfo[ArchiveReader.cacheKey] = cache
            let value = try decoder.decodeAttachedValue(as: String.self) {
                calls += 1
                return $0.hexString
            }
            #expect(value == "abcd")
        }
        #expect(calls == 1)
        #expect(cache.value[0] as? String == "abcd")
    }

    @Test(arguments: [false, true])
    func missingReaderOrCacheCannotResolveReference(includeReader: Bool) throws {
        var decoder = ProtobufDecoder(Data([8, 0]))
        if includeReader {
            decoder.userInfo[ArchiveReader.readerKey] = try makeReader()
        } else {
            decoder.userInfo[ArchiveReader.cacheKey] = ArchiveReader.Cache([0: "cached"])
        }
        #expect(throws: ProtobufDecoder.DecodingError.failed) {
            try decoder.decodeAttachedValue(as: String.self) { _ in "unexpected" }
        }
    }

    @Test
    func missingCachePreservesPriorInlineValue() throws {
        var decoder = ProtobufDecoder(Data([0x12, 1, 0xCD, 8, 0]))
        decoder.userInfo[ArchiveReader.readerKey] = try makeReader()
        #expect(try decoder.decodeAttachedValue(as: String.self) { $0.hexString } == "cd")
    }

    @Test
    func cachedTypeMismatchDoesNotRegenerate() throws {
        var decoder = ProtobufDecoder(Data([8, 0]))
        decoder.userInfo[ArchiveReader.readerKey] = try makeReader()
        decoder.userInfo[ArchiveReader.cacheKey] = ArchiveReader.Cache([0: 42])
        var called = false
        #expect(throws: ProtobufDecoder.DecodingError.failed) {
            try decoder.decodeAttachedValue(as: String.self) { _ in
                called = true
                return "unexpected"
            }
        }
        #expect(!called)
    }

    @Test
    func generatorFailureIsNotCached() throws {
        let cache = ArchiveReader.Cache([:])
        var decoder = ProtobufDecoder(Data([8, 0]))
        decoder.userInfo[ArchiveReader.readerKey] = try makeReader()
        decoder.userInfo[ArchiveReader.cacheKey] = cache
        #expect(throws: Failure.content) {
            try decoder.decodeAttachedValue(as: String.self) { _ in throw Failure.content }
        }
        #expect(cache.value.isEmpty)
    }

    @Test
    func missingValueFails() {
        var decoder = ProtobufDecoder(Data())
        #expect(throws: ProtobufDecoder.DecodingError.failed) {
            try decoder.decodeAttachedValue(as: String.self) { $0.hexString }
        }
    }

    @Test
    func generatedOptionalNilIsAValue() throws {
        var decoder = ProtobufDecoder(Data([0x12, 0]))
        let value = try decoder.decodeAttachedValue(as: String?.self) { _ in nil }
        #expect(value == nil)
    }

    @Test
    func generatedOptionalNilIsCached() throws {
        let cache = ArchiveReader.Cache([:])
        let reader = try makeReader()
        var calls = 0
        for _ in 0..<2 {
            var decoder = ProtobufDecoder(Data([8, 0]))
            decoder.userInfo[ArchiveReader.readerKey] = reader
            decoder.userInfo[ArchiveReader.cacheKey] = cache
            let value = try decoder.decodeAttachedValue(as: String?.self) { _ in
                calls += 1
                return nil
            }
            #expect(value == nil)
        }
        #expect(calls == 1)
        #expect(cache.value.count == 1)
    }

    private func makeReader() throws -> DataArchiveReader {
        let writer = DataArchiveWriter()
        _ = try writer.addAttachment(data: Data([0xAB, 0xCD]))
        return try DataArchiveReader(data: writer.finalizeData())
    }

    private enum Failure: Error { case content }

    @Test
    func consumerWithoutWriterEncodesInline() throws {
        let data = try ProtobufEncoder.encoding {
            try $0.encodeAttachedValue(key: "pdf", encoder: writeArchiveFixture)
        }
        var decoder = ProtobufDecoder(data)
        let prefix = try decoder.decodeAttachedValue(as: String.self) {
            String(decoding: $0.prefix(5), as: UTF8.self)
        }
        #expect(prefix == "%PDF-")
    }

    @Test
    func consumerCacheSkipsRepeatedEncoderAndDataProducer() throws {
        let writer = DataArchiveWriter()
        let data = try ProtobufEncoder.encoding {
            $0.userInfo[ArchiveWriter.writerKey] = writer
            try $0.encodeAttachedValue(key: "pdf", encoder: writeArchiveFixture)
            try $0.encodeAttachedValue(key: "pdf", encoder: { _ in throw Failure.content })
            try $0.encodeAttachedValue(key: "pdf", data: { throw Failure.content })
        }
        #expect(data.hexString == "080008000800")
        let reader = try DataArchiveReader(data: writer.finalizeData())
        #expect(reader.count == 1)
        #expect(String(decoding: reader[0].prefix(5), as: UTF8.self) == "%PDF-")
    }

    @Test
    func failedConsumerIsNotCached() throws {
        let writer = DataArchiveWriter()
        #expect(throws: Failure.content) {
            try ProtobufEncoder.encoding {
                $0.userInfo[ArchiveWriter.writerKey] = writer
                try $0.encodeAttachedValue(key: "pdf", encoder: { _ in throw Failure.content })
            }
        }
        let data = try ProtobufEncoder.encoding {
            $0.userInfo[ArchiveWriter.writerKey] = writer
            try $0.encodeAttachedValue(key: "pdf", encoder: writeArchiveFixture)
        }
        #expect(data.hexString == "0800")
        let reader = try DataArchiveReader(data: writer.finalizeData())
        #expect(reader.count == 1)
    }
}
