//
//  ArchiveReaderTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

struct ArchiveReaderTests {
    @Test
    func emptyArchive() throws {
        let reader = try DataArchiveReader(data: #require(Data(hexString: "00000000711a56d1")))
        #expect(reader.startIndex == 0)
        #expect(reader.endIndex == 0)
        #expect(reader.isEmpty)
    }

    @Test
    func readsFixedAttachmentTable() throws {
        let data = try #require(Data(hexString:
            "00000000000000000000000000000000" +
            "ab000000000000000000000000000000" +
            "cdef0000000000000000000000000000" +
            "10000000000000000100000000000000" +
            "20000000000000000200000000000000" +
            "02000000711a56d1"))
        let reader = try DataArchiveReader(data: data)
        #expect(reader.count == 2)
        #expect(reader[0] == Data([0xAB]))
        #expect(reader[1] == Data([0xCD, 0xEF]))
        #expect(Array(reader.reversed()) == [Data([0xCD, 0xEF]), Data([0xAB])])
    }

    @Test(arguments: [
        "",
        "00000000",
        "00000000711a56d100",
        "0000000000000000",
        "01000000711a56d1",
        "ffffffff711a56d1",
        "ffffffffffffffff010000000000000001000000711a56d1",
        "0000000000000000010000000000000001000000711a56d1",
        "0100000000000000000000000000000001000000711a56d1",
    ])
    func rejectsMalformedArchive(hex: String) throws {
        let data = try #require(Data(hexString: hex))
        #expect(throws: (any Error).self) { try DataArchiveReader(data: data) }
    }

    @Test
    func acceptsEmptyAttachmentAtTableBoundary() throws {
        let data = try #require(Data(hexString:
            "0000000000000000000000000000000001000000711a56d1"))
        let reader = try DataArchiveReader(data: data)
        #expect(reader.count == 1)
        #expect(reader[0].isEmpty)
    }

    @Test
    func acceptsOverlappingUnalignedAttachments() throws {
        let data = try #require(Data(hexString:
            "aabbccddeeff1122" +
            "01000000000000000300000000000000" +
            "02000000000000000200000000000000" +
            "02000000711a56d1"))
        let reader = try DataArchiveReader(data: data)
        #expect(reader[0] == Data([0xBB, 0xCC, 0xDD]))
        #expect(reader[1] == Data([0xCC, 0xDD]))
    }

    @Test
    func validatesEveryAttachment() throws {
        let data = try #require(Data(hexString:
            "aabbccddeeff1122" +
            "00000000000000000100000000000000" +
            "08000000000000000100000000000000" +
            "02000000711a56d1"))
        #expect(throws: (any Error).self) { try DataArchiveReader(data: data) }
    }

    @Test
    func attachmentRetainsDataReader() throws {
        let writer = DataArchiveWriter()
        #expect(try writer.addAttachment(data: Data(repeating: 0xAB, count: 64)) == 0)
        var reader: DataArchiveReader? = try DataArchiveReader(data: writer.finalizeData())
        weak var owner = reader
        var attachment: Data? = reader?[0]
        reader = nil
        #expect(owner != nil)
        #expect(attachment == Data(repeating: 0xAB, count: 64))
        attachment = nil
        #expect(owner == nil)
    }

    @Test(arguments: [32, 32768])
    func fileAttachmentOutlivesReaderAndHandle(size: Int) throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let writer = try FileArchiveWriter(url: url)
        #expect(try writer.addAttachment(data: Data(repeating: 0xAB, count: size)) == 0)
        try writer.finalize()
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        try file.seek(toOffset: 8)
        var reader: FileArchiveReader? = try FileArchiveReader(file: file)
        #expect(try file.offset() == UInt64(size + 40))
        weak var owner = reader
        var attachment: Data? = reader?[0]
        reader = nil
        try file.close()
        try FileManager.default.removeItem(at: url)
        #expect(owner != nil)
        #expect(attachment?.count == size)
        #expect(attachment?.first == 0xAB)
        #expect(attachment?.last == 0xAB)
        attachment = nil
        #expect(owner == nil)
    }

    @Test
    func fileURLAndMissingFile() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(throws: (any Error).self) { try FileArchiveReader(url: url) }
        try #require(Data(hexString: "00000000711a56d1")).write(to: url)
        #expect(try FileArchiveReader(url: url).isEmpty)
    }
}
