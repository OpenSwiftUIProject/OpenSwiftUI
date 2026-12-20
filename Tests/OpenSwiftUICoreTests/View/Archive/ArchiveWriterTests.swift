//
//  ArchiveWriterTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenCoreGraphicsShims
@_spi(Private) @testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

struct ArchiveWriterTests {
    @Test
    func emptyArchive() throws {
        let writer = DataArchiveWriter()
        #expect(try writer.finalizeData().hexString == "00000000711a56d1")
        #expect(try writer.finalizeData().hexString == "00000000711a56d1")
    }

    @Test
    func finalizationIsIdempotent() throws {
        let writer = DataArchiveWriter()
        _ = try writer.addAttachment(data: Data([0xAB]))
        let expected =
            "00000000000000000000000000000000" +
            "ab000000000000000000000000000000" +
            "10000000000000000100000000000000" +
            "01000000711a56d1"
        try writer.finalize()
        #expect(try writer.finalizeData().hexString == expected)
        try writer.finalize()
        #expect(try writer.finalizeData().hexString == expected)
    }

    @Test
    func typedBufferAppendsAllBytes() throws {
        let writer = DataArchiveWriter()
        let buffer = [UInt16(0x2211).littleEndian, UInt16(0x4433).littleEndian]
        try buffer.withUnsafeBufferPointer { try writer.append($0) }
        try writer.append(UnsafeBufferPointer<UInt16>(start: nil, count: 0))
        #expect(try writer.finalizeData().hexString == "1122334400000000711a56d1")
    }

    @Test
    func attachmentLayoutAndDeduplication() throws {
        let writer = DataArchiveWriter()
        #expect(try writer.addAttachment(data: Data([0xAB])) == 0)
        #expect(try writer.addAttachment(data: Data([0xAB])) == 0)
        #expect(try writer.addAttachment(data: Data([0xCD, 0xEF])) == 1)
        #expect(try writer.finalizeData().hexString ==
            "00000000000000000000000000000000" +
            "ab000000000000000000000000000000" +
            "cdef0000000000000000000000000000" +
            "10000000000000000100000000000000" +
            "20000000000000000200000000000000" +
            "02000000711a56d1")
    }

    @Test
    func emptyAttachment() throws {
        let writer = DataArchiveWriter()
        #expect(try writer.addAttachment(data: Data()) == 0)
        #expect(try writer.addAttachment(data: Data()) == 0)
        #expect(try writer.finalizeData().hexString ==
            "00000000000000000000000000000000" +
            "10000000000000000000000000000000" +
            "01000000711a56d1")
    }

    @Test
    func streamedDuplicateIsRemoved() throws {
        let writer = DataArchiveWriter()
        #expect(try writer.addAttachment(data: Data([1, 2])) == 0)
        #expect(try writer.addAttachment { writer in
            try writer.append(Data([1]))
            try [UInt8(2)].withUnsafeBufferPointer { try writer.append($0) }
        } == 0)
        #expect(try writer.addAttachment(data: Data([3])) == 1)
        #expect(try writer.finalizeData().hexString ==
            "00000000000000000000000000000000" +
            "01020000000000000000000000000000" +
            "03000000000000000000000000000000" +
            "10000000000000000200000000000000" +
            "20000000000000000100000000000000" +
            "02000000711a56d1")
    }

    @Test
    func suppliedHashStillInvokesContent() throws {
        let writer = DataArchiveWriter()
        let hash = StrongHash(of: Data([1]))
        #expect(try writer.addAttachment(data: Data([1])) == 0)
        var called = false
        #expect(try writer.addAttachment(hash: hash) { writer in
            called = true
            try writer.append(Data(repeating: 2, count: 33))
        } == 0)
        #expect(called)
        #expect(try writer.finalizeData().count == 56)
    }

    private enum Failure: Error { case content }

    @Test
    func failedContentPreservesPartialBytes() throws {
        let writer = DataArchiveWriter()
        #expect(throws: Failure.content) {
            try writer.addAttachment { writer in
                try writer.append(Data([0xAB]))
                throw Failure.content
            }
        }
        #expect(try writer.finalizeData().hexString ==
            "00000000000000000000000000000000ab00000000711a56d1")
    }

    @Test
    func inlineAndCachedProtobufAttachments() throws {
        let inline = try ProtobufEncoder.encoding {
            try $0.encodeAttachedValue(key: "value") { Data([0xAB]) }
        }
        #expect(inline.hexString == "1201ab")
        let writer = DataArchiveWriter()
        var calls = 0
        let encoded = try ProtobufEncoder.encoding {
            $0.userInfo[ArchiveWriter.writerKey] = writer
            for _ in 0..<2 {
                try $0.encodeAttachedValue(key: "value") {
                    calls += 1
                    return Data([0xAB])
                }
            }
        }
        #expect(encoded.hexString == "08000800")
        #expect(calls == 1)
        #expect(try writer.finalizeData().count == 56)
    }

    @Test
    func fileArchiveTruncatesDuplicatesAndCloses() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(repeating: 0xFF, count: 512).write(to: url)
        let writer = try FileArchiveWriter(url: url)
        #expect(try writer.addAttachment(data: Data([0xAB])) == 0)
        #expect(try writer.addAttachment(hash: StrongHash(of: Data([0xAB]))) {
            try $0.append(Data(repeating: 0xCD, count: 100))
        } == 0)
        try writer.finalize()
        try writer.finalize()
        #expect(try Data(contentsOf: url).hexString ==
            "00000000000000000000000000000000" +
            "ab000000000000000000000000000000" +
            "10000000000000000100000000000000" +
            "01000000711a56d1")
    }

    @Test
    func fileArchiveMatchesDataAfterDuplicateRewind() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(repeating: 0xFF, count: 512).write(to: url)
        let fileWriter = try FileArchiveWriter(url: url)
        let dataWriter = DataArchiveWriter()
        for writer in [fileWriter, dataWriter] as [ArchiveWriter] {
            #expect(try writer.addAttachment(data: Data([1, 2])) == 0)
            #expect(try writer.addAttachment { writer in
                try writer.append(Data([1]))
                try writer.append(Data([2]))
            } == 0)
            #expect(try writer.addAttachment(data: Data([3])) == 1)
            try writer.finalize()
        }
        let result = try Data(contentsOf: url)
        #expect(result.hexString ==
            "00000000000000000000000000000000" +
            "01020000000000000000000000000000" +
            "03000000000000000000000000000000" +
            "10000000000000000200000000000000" +
            "20000000000000000100000000000000" +
            "02000000711a56d1")
        #expect(try dataWriter.finalizeData() == result)
    }

    @Test
    func fileWriteFailurePropagates() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        try Data().write(to: url)
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let writer = FileArchiveWriter(file: file)
        #expect(throws: (any Error).self) { try writer.addAttachment(data: Data([1])) }
    }

    @Test
    func failedProtobufValueIsNotCached() throws {
        let writer = DataArchiveWriter()
        #expect(throws: Failure.content) {
            try ProtobufEncoder.encoding {
                $0.userInfo[ArchiveWriter.writerKey] = writer
                try $0.encodeAttachedValue(key: "value") { throw Failure.content }
            }
        }
        let encoded = try ProtobufEncoder.encoding {
            $0.userInfo[ArchiveWriter.writerKey] = writer
            try $0.encodeAttachedValue(key: "value") { Data([1]) }
            try $0.encodeAttachedValue(key: "next") { Data([2]) }
        }
        #expect(encoded.hexString == "08000801")
    }

    @Test
    func missingParentDirectoryFailsToOpen() {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("archive")
        #expect(throws: (any Error).self) { try FileArchiveWriter(url: url) }
    }

    @Test
    func fileFinalizeClosesHandle() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        try Data().write(to: url)
        let file = try FileHandle(forWritingTo: url)
        let writer = FileArchiveWriter(file: file)
        try writer.finalize()
        #expect(throws: (any Error).self) { try file.write(contentsOf: Data([1])) }
    }

    @Test
    func proxyAndKeyCacheShareAttachments() throws {
        let writer = DataArchiveWriter()
        let proxy = ArchivedViewStateProxy(writer: writer)
        #expect(try proxy.addAttachment(data: Data([0xAB])) == 0)
        let encoded = try ProtobufEncoder.encoding {
            $0.userInfo[ArchiveWriter.writerKey] = writer
            try $0.encodeAttachedValue(key: "first") { Data([0xAB]) }
            try $0.encodeAttachedValue(key: "second") { Data([0xAB]) }
        }
        #expect(encoded.hexString == "08000800")
        let cached = try ProtobufEncoder.encoding {
            $0.userInfo[ArchiveWriter.writerKey] = writer
            try $0.encodeAttachedValue(key: "first") { throw Failure.content }
        }
        #expect(cached.hexString == "0800")
        #expect(try writer.finalizeData().count == 56)
    }

    @Test
    func consumerProducesAttachment() throws {
        let writer = DataArchiveWriter()
        let proxy = ArchivedViewStateProxy(writer: writer)
        #expect(try proxy.addAttachment { consumer in
            try writeArchiveFixture(to: consumer)
        } == 0)
        let archive = try writer.finalizeData()
        #expect(String(decoding: archive[16..<21], as: UTF8.self) == "%PDF-")
        #expect(archive.suffix(8).hexString == "01000000711a56d1")
    }

    @Test
    func consumerPropagatesFirstWriteError() throws {
        let writer = FailingWriter()
        #expect(throws: Failure.content) {
            try writer.withDataConsumer { try writeArchiveFixture(to: $0) }
        }
        #expect(writer.calls > 0)
    }

    @Test
    func consumerBodyErrorTakesPrecedence() throws {
        let writer = FailingWriter()
        #expect(throws: ConsumerFailure.body) {
            try writer.withDataConsumer {
                try writeArchiveFixture(to: $0)
                throw ConsumerFailure.body
            }
        }
        #expect(writer.calls > 0)
    }

    private enum ConsumerFailure: Error { case body, subsequentWrite }

    private final class FailingWriter: ArchiveWriter {
        var calls = 0

        override func append<T>(_ buffer: UnsafeBufferPointer<T>) throws {
            calls += 1
            if calls == 1 { throw Failure.content }
            throw ConsumerFailure.subsequentWrite
        }
    }
}

func writeArchiveFixture(to consumer: CGDataConsumer) throws {
    #if canImport(CoreGraphics)
    var box = CGRect(x: 0, y: 0, width: 10, height: 10)
    let context = try #require(CGContext(consumer: consumer, mediaBox: &box, nil))
    context.beginPDFPage(nil)
    context.fill(box)
    context.endPDFPage()
    context.closePDF()
    #else
    for chunk in ["%PDF-", "1.7"] {
        try Array(chunk.utf8).withUnsafeBytes { bytes in
            let count = CGDataConsumerPutBytes(consumer, bytes.baseAddress!, bytes.count)
            try #require(count == bytes.count)
        }
    }
    #endif
}
