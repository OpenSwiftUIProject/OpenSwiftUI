//
//  AppKitServicesRequestorTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import COpenSwiftUI
import Foundation
import OpenAttributeGraphShims
@testable import OpenSwiftUI
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing
import UniformTypeIdentifiers

@MainActor
@Suite(.serialized, .tags(.aigc))
struct AppKitServicesRequestorTests {
    @Test
    func validatingServiceItemInitChecksTypesAndHandlers() {
        let exportOnly = ServiceItemHandler(
            contentTypes: [.utf8PlainText],
            onExport: { [] },
            onImport: nil
        )
        #expect(
            AppKitServicesRequestor(
                validatingServiceItem: exportOnly,
                sendType: .string,
                returnType: nil
            ) != nil
        )
        #expect(
            AppKitServicesRequestor(
                validatingServiceItem: exportOnly,
                sendType: .pdf,
                returnType: nil
            ) == nil
        )
        #expect(
            AppKitServicesRequestor(
                validatingServiceItem: exportOnly,
                sendType: nil,
                returnType: .string
            ) == nil
        )
        #expect(
            AppKitServicesRequestor(
                validatingServiceItem: exportOnly,
                sendType: nil,
                returnType: nil
            ) != nil
        )

        let importOnly = ServiceItemHandler(
            contentTypes: [.utf8PlainText],
            onExport: nil,
            onImport: { _ in true }
        )
        #expect(
            AppKitServicesRequestor(
                validatingServiceItem: importOnly,
                sendType: nil,
                returnType: .string
            ) != nil
        )
        #expect(
            AppKitServicesRequestor(
                validatingServiceItem: importOnly,
                sendType: .string,
                returnType: nil
            ) == nil
        )

        let readWrite = ServiceItemHandler(
            contentTypes: [.utf8PlainText],
            onExport: { [] },
            onImport: { _ in true }
        )
        #expect(
            AppKitServicesRequestor(
                validatingServiceItem: readWrite,
                sendType: .string,
                returnType: .string
            ) != nil
        )
        #expect(
            AppKitServicesRequestor(
                validatingServiceItem: readWrite,
                sendType: .string,
                returnType: .png
            ) == nil
        )
    }

    @Test
    func writeSelectionWritesPasteboardObjectsForMatchingTypes() {
        let payload = Data("service export".utf8)
        let handler = ServiceItemHandler(
            contentTypes: [.utf8PlainText],
            onExport: {
                let provider = NSItemProvider()
                provider.registerDataRepresentation(
                    forTypeIdentifier: UTType.utf8PlainText.identifier,
                    visibility: .all
                ) { completion in
                    completion(payload, nil)
                    return nil
                }
                return [provider]
            },
            onImport: nil
        )
        let requestor = AppKitServicesRequestor(serviceItem: handler)
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }

        #expect(requestor.writeSelection(to: pasteboard, types: [.pdf]) == false)

        pasteboard.clearContents()
        let wroteModern = Semantics.v6_1.test {
            requestor.writeSelection(to: pasteboard, types: [.string])
        }
        #expect(wroteModern == true)
        #expect(pasteboard.data(forType: .string) == payload)

        pasteboard.clearContents()
        let wroteLegacy = Semantics.v6.test {
            requestor.writeSelection(to: pasteboard, types: [.string])
        }
        #expect(wroteLegacy == true)
        #expect(pasteboard.data(forType: .string) == payload)

        let emptyExportRequestor = AppKitServicesRequestor(
            serviceItem: ServiceItemHandler(
                contentTypes: [.utf8PlainText],
                onExport: { [] },
                onImport: nil
            )
        )
        #expect(emptyExportRequestor.writeSelection(to: pasteboard, types: [.string]) == false)
    }

    @Test
    func readSelectionAndSelectionItemsBridgeItemProviders() throws {
        let first = NSItemProvider(object: "one" as NSString)
        let second = NSItemProvider(object: "two" as NSString)
        var importedCounts: [Int] = []

        let handler = ServiceItemHandler(
            contentTypes: [.utf8PlainText],
            onExport: { [first, second] },
            onImport: { providers in
                importedCounts.append(providers.count)
                return true
            }
        )
        let requestor = AppKitServicesRequestor(serviceItem: handler)
        #expect(requestor.canReadSelectionFromItems == true)

        let selectionItems = requestor.selectionItems
        #expect(selectionItems.count == 2)
        let wrappedFirst = try #require(selectionItems[0] as? [NSItemProvider])
        let wrappedSecond = try #require(selectionItems[1] as? [NSItemProvider])
        #expect(wrappedFirst.count == 1)
        #expect(wrappedFirst[0] === first)
        #expect(wrappedSecond.count == 1)
        #expect(wrappedSecond[0] === second)

        requestor.readSelection(fromItems: ["not-a-provider"])
        #expect(importedCounts == [])

        requestor.readSelection(fromItems: ["ignored", first, second])
        #expect(importedCounts == [2])

        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        pasteboard.clearContents()
        pasteboard.setString("from pasteboard", forType: .string)
        #expect(requestor.readSelection(from: pasteboard) == true)
        #expect(importedCounts == [2, 1])

        let exportOnly = AppKitServicesRequestor(
            serviceItem: ServiceItemHandler(
                contentTypes: [.utf8PlainText],
                onExport: nil,
                onImport: nil
            )
        )
        #expect(exportOnly.canReadSelectionFromItems == false)
        #expect(exportOnly.selectionItems.isEmpty == true)
        #expect(exportOnly.readSelection(from: pasteboard) == false)
    }

    @Test
    func transferablesLoadsTransferableValuesSynchronously() {
        let first = NSItemProvider()
        first.register("hello")
        let second = NSItemProvider()
        second.register("world")

        let values = NSItemProvider.transferables(type: String.self, from: [first, second])
        #expect(values == ["hello", "world"])
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func hostingViewServicesRequestorUsesExportedServiceItem() {
        let host = NSHostingView(rootView: EmptyView())
        #expect(host.validRequestor(forSendType: .string, returnType: nil) == nil)
        #expect(host.servicesRequestor == nil)

        var focusedValues = FocusedValues()
        focusedValues.exportedServiceItem = ServiceItemHandler(
            contentTypes: [.utf8PlainText],
            onExport: { [NSItemProvider(object: "hosted" as NSString)] },
            onImport: { _ in true }
        )
        host.focusedValues = focusedValues

        #expect(host.validRequestor(forSendType: .string, returnType: .string) is AppKitServicesRequestor)
        #expect(host.validRequestor(forSendType: .pdf, returnType: nil) == nil)
        #expect(host.servicesRequestor is AppKitServicesRequestor)
    }
}
#endif
