//
//  ProtobufMessageTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenSwiftUICore
import Testing

struct ProtobufMessageTests {
    @Test(arguments: [Data(), Data([0x10, 1])])
    func missingLocaleIdentifierUsesCurrentLocale(_ data: Data) throws {
        var decoder = ProtobufDecoder(data)
        #expect(try Locale(from: &decoder) == .current)
    }

    @Test
    func explicitEmptyLocaleIdentifier() throws {
        var decoder = ProtobufDecoder(Data([0x0A, 0]))
        #expect(try Locale(from: &decoder) == Locale(identifier: ""))
    }
}
