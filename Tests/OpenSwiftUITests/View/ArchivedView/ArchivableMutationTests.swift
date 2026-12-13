//
//  ArchivableMutationTests.swift
//  OpenSwiftUITests

import Foundation
@_spi(Private)
import OpenSwiftUI
import OpenSwiftUICore
import Testing

struct ArchivableMutationTests {
    @Test
    func handlerPreservesMutationAndTransactionAcrossEnvironmentCopies() throws {
        let data = Data(#"{"data":"AQID","stableID":{"hash":[1,2,3,4,5],"serial":6}}"#.utf8)
        let mutation = try JSONDecoder().decode(ArchivableMutation.self, from: data)
        var environment = EnvironmentValues()
        #expect(environment.archivableMutationHandler == nil)

        var received: ArchivableMutation?
        var disablesAnimations = false
        environment.archivableMutationHandler = ArchivableMutationHandler { mutation, transaction in
            received = mutation
            disablesAnimations = transaction.disablesAnimations
        }
        var copy = environment
        var replacementCalled = false
        copy.archivableMutationHandler?.action = { _, _ in replacementCalled = true }
        copy.archivableMutationHandler?.action(mutation, Transaction())
        #expect(replacementCalled)
        #expect(received == nil)

        copy.archivableMutationHandler = nil
        #expect(copy.archivableMutationHandler == nil)
        var transaction = Transaction()
        transaction.disablesAnimations = true
        environment.archivableMutationHandler?.action(mutation, transaction)
        #expect(disablesAnimations)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let result = try #require(received)
        #expect(try encoder.encode(result) == data)
    }
}
