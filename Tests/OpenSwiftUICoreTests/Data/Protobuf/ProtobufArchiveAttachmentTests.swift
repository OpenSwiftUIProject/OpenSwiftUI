//
//  ProtobufArchiveAttachmentTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

struct ProtobufArchiveAttachmentTests {
    @Test(arguments: [false, true])
    func producerFailureDoesNotWriteOrCache(useWriter: Bool) throws {
        let writer = DataArchiveWriter()
        let data = ProtobufEncoder.encoding { encoder in
            if useWriter {
                encoder.userInfo[ArchiveWriter.writerKey] = writer
            }
            #expect(throws: ProducerError.failed) {
                try encoder.encodeAttachedValue(key: "image") {
                    throw ProducerError.failed
                }
            }
        }
        #expect(data.isEmpty)
        var calls = 0
        let retry = try ProtobufEncoder.encoding { encoder in
            if useWriter {
                encoder.userInfo[ArchiveWriter.writerKey] = writer
            }
            try encoder.encodeAttachedValue(key: "image") {
                calls += 1
                return Data([0xAB])
            }
        }
        #expect(calls == 1)
        #expect(retry.hexString == (useWriter ? "0800" : "1201ab"))
    }

    @Test(arguments: [false, true])
    func consumerFailureDoesNotWriteReferenceOrCache(useWriter: Bool) throws {
        let writer = DataArchiveWriter()
        let data = ProtobufEncoder.encoding { encoder in
            if useWriter {
                encoder.userInfo[ArchiveWriter.writerKey] = writer
            }
            #expect(throws: ProducerError.failed) {
                try encoder.encodeAttachedValue(key: "document", encoder: { consumer in
                    try writeArchiveFixture(to: consumer)
                    throw ProducerError.failed
                })
            }
        }
        #expect(data.isEmpty)
        var calls = 0
        let retry = try ProtobufEncoder.encoding { encoder in
            if useWriter {
                encoder.userInfo[ArchiveWriter.writerKey] = writer
            }
            try encoder.encodeAttachedValue(key: "document") {
                calls += 1
                return Data([0xAB])
            }
        }
        #expect(calls == 1)
        #expect(retry.hexString == (useWriter ? "0800" : "1201ab"))
    }

    private enum ProducerError: Error, Equatable {
        case failed
    }
}
