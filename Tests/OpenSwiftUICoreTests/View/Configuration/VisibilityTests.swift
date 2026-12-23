//
//  VisibilityTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenSwiftUICore
import Testing

struct VisibilityTests {
    @Test(arguments: [
        (Visibility.automatic, 0),
        (Visibility.visible, 1),
        (Visibility.hidden, 2),
    ])
    func rawValueRoundTrip(visibility: Visibility, rawValue: Int) {
        #expect(visibility.rawValue == rawValue)
        #expect(Visibility(rawValue: rawValue) == visibility)
    }

    @Test(arguments: [-1, 3, 99])
    func invalidRawValueReturnsNil(rawValue: Int) {
        #expect(Visibility(rawValue: rawValue) == nil)
    }

    @Test(arguments: [
        (Visibility.automatic, "0"),
        (Visibility.visible, "1"),
        (Visibility.hidden, "2"),
    ])
    func codableVisibilityRoundTrip(visibility: Visibility, expectedJSON: String) throws {
        let encoder = JSONEncoder()
        let data = try encoder.encode(visibility.codingProxy)
        #expect(String(data: data, encoding: .utf8) == expectedJSON)

        let decoder = JSONDecoder()
        let decoded = try decoder.decode(CodableVisibility.self, from: data)
        #expect(decoded.base == visibility)
        #expect(Visibility.unwrap(codingProxy: decoded) == visibility)
    }

    @Test(arguments: ["-1", "3", "42"])
    func codableVisibilityUnknownValueFallsBackToAutomatic(json: String) throws {
        let data = Data(json.utf8)
        let decoded = try JSONDecoder().decode(CodableVisibility.self, from: data)
        #expect(decoded.base == .automatic)
    }
}
