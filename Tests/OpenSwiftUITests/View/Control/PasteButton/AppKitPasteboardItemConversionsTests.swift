//
//  AppKitPasteboardItemConversionsTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import Foundation
@testable import OpenSwiftUI
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing
import UniformTypeIdentifiers

@MainActor
@Suite(.serialized, .tags(.aigc))
struct AppKitPasteboardItemConversionsTests {
    @Test
    func dragAndDropUtilityDirectoryLifecycleAndCopy() throws {
        let id = UUID()
        let directory = DragAndDropUtility.Directory(suffix: "TestDrag", identifier: id)
        #expect(directory.removed == true)
        #expect(directory.url.lastPathComponent == "org.OpenSwiftUIProject.OpenSwiftUI.TestDrag-\(id.uuidString)")
        #expect(directory.path == directory.url.path)

        try directory.create()
        #expect(directory.removed == false)
        #expect(FileManager.default.fileExists(atPath: directory.path) == true)

        let sourceURL = directory.url.appendingPathComponent("source.txt")
        let destURL = directory.url.appendingPathComponent("dest.txt")
        try Data("hello".utf8).write(to: sourceURL)

        let copyError = DragAndDropUtility.copy(at: sourceURL, to: destURL)
        #expect(copyError == nil)
        #expect(try Data(contentsOf: destURL) == Data("hello".utf8))

        let missingURL = directory.url.appendingPathComponent("missing.txt")
        let missingError = DragAndDropUtility.copy(
            at: missingURL,
            to: directory.url.appendingPathComponent("dest2.txt")
        )
        #expect(missingError != nil)

        try directory.remove()
        #expect(directory.removed == true)
        #expect(FileManager.default.fileExists(atPath: directory.path) == false)
    }

    @Test
    func pasteboardWriterEmptyProviderUsesPrivateDefaultDragType() {
        let provider = NSItemProvider()
        let writer = Semantics.v6_1.test { provider.pasteboardWriter }
        let item = writer as? NSPasteboardItem
        #expect(item != nil)
        #expect(item?.types == [.privateDefaultDragType])
        #expect(item?.data(forType: .privateDefaultDragType) == Data())

        let legacyWriter = Semantics.v6.test { provider.pasteboardWriter }
        #expect(legacyWriter is ItemProviderWrapper)
    }

    @Test
    func pasteboardWriterPlainTextUsesPasteboardItemAndProvidesData() {
        let provider = NSItemProvider()
        let payload = Data("OpenSwiftUI pasteboard".utf8)
        provider.registerDataRepresentation(forTypeIdentifier: UTType.utf8PlainText.identifier, visibility: .all) { completion in
            completion(payload, nil)
            return nil
        }

        let writer = Semantics.v6_1.test { provider.pasteboardWriter }
        #expect((writer is NSFilePromiseProvider) == false)
        #expect((writer is NSPasteboardItem) == true)

        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        pasteboard.clearContents()
        #expect(pasteboard.writeObjects([writer]) == true)
        #expect(pasteboard.data(forType: .string) == payload)
    }

    @Test
    func pasteboardWriterDataTypeUsesFilePromiseProviderAndWritesFile() throws {
        let provider = NSItemProvider()
        provider.suggestedName = "sample"
        let pngBytes = Data([0x89, 0x50, 0x4E, 0x47])
        provider.registerDataRepresentation(forTypeIdentifier: UTType.png.identifier, visibility: .all) { completion in
            completion(pngBytes, nil)
            return nil
        }

        let writer = Semantics.v6_1.test { provider.pasteboardWriter }
        let promise = try #require(writer as? NSFilePromiseProvider)
        #expect(promise.fileType == UTType.png.identifier)

        let delegate = try #require(promise.delegate)
        let fileName = delegate.filePromiseProvider(promise, fileNameForType: UTType.png.identifier)
        #expect(fileName == "sample.png")

        let urlFileName = delegate.filePromiseProvider(promise, fileNameForType: UTType.url.identifier)
        #expect(urlFileName == "sample.webloc")

        let tempDir = DragAndDropUtility.Directory(suffix: "PromiseWrite")
        try tempDir.create()
        defer { try? tempDir.remove() }
        let destURL = tempDir.url.appendingPathComponent(fileName)

        let semaphore = DispatchSemaphore(value: 0)
        var writeError: (any Error)?
        delegate.filePromiseProvider(promise, writePromiseTo: destURL) { error in
            writeError = error
            semaphore.signal()
        }
        #expect(semaphore.wait(timeout: .now() + 5) == .success)
        #expect(writeError == nil)
        #expect(try Data(contentsOf: destURL) == pngBytes)

        final class InvalidFileTypePromiseProvider: NSFilePromiseProvider {
            override var fileType: String {
                get { "" }
                set {}
            }
        }
        let invalidPromise = InvalidFileTypePromiseProvider()
        let invalidSemaphore = DispatchSemaphore(value: 0)
        var invalidError: (any Error)?
        delegate.filePromiseProvider(invalidPromise, writePromiseTo: destURL) { error in
            invalidError = error
            invalidSemaphore.signal()
        }
        #expect(invalidSemaphore.wait(timeout: .now() + 5) == .success)
        let nsError = try #require(invalidError as NSError?)
        #expect(nsError.domain == NSItemProvider.errorDomain)
        #expect(nsError.code == NSItemProvider.ErrorCode.itemUnavailableError.rawValue)
    }

    @Test
    func pasteboardWriterOpenInPlaceFileReplacesPromiseWithFileURL() throws {
        let tempDir = DragAndDropUtility.Directory(suffix: "InPlace")
        try tempDir.create()
        defer { try? tempDir.remove() }
        let fileURL = tempDir.url.appendingPathComponent("image.png")
        try Data([0x89, 0x50, 0x4E, 0x47]).write(to: fileURL)

        let provider = NSItemProvider()
        provider.registerFileRepresentation(
            for: .png,
            visibility: .all,
            openInPlace: true
        ) { completion in
            completion(fileURL, true, nil)
            return nil
        }

        let writer = Semantics.v6_1.test { provider.pasteboardWriter }
        let item = try #require(writer as? NSPasteboardItem)
        #expect(item.types == [.fileURL])

        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        pasteboard.clearContents()
        #expect(pasteboard.writeObjects([item]) == true)
        #expect(pasteboard.data(forType: .fileURL) == fileURL.dataRepresentation)
    }

    @Test
    func itemProviderWrapperWritableTypesOptionsAndPropertyList() {
        let provider = NSItemProvider()
        let payload = Data("wrapped".utf8)
        provider.registerDataRepresentation(forTypeIdentifier: UTType.utf8PlainText.identifier, visibility: .all) { completion in
            completion(payload, nil)
            return nil
        }

        let wrapper = ItemProviderWrapper(provider)
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }

        #expect(wrapper.writableTypes(for: pasteboard) == [.string])
        #expect(wrapper.writingOptions(forType: .URL, pasteboard: pasteboard) == [])
        #expect(wrapper.writingOptions(forType: .fileURL, pasteboard: pasteboard) == [])
        #expect(wrapper.writingOptions(forType: .string, pasteboard: pasteboard) == .promised)
        #expect(wrapper.pasteboardPropertyList(forType: .string) as? Data == payload)
    }

    @Test
    func pasteboardWritingUnionCombinesItems() {
        let first = NSPasteboardItem()
        first.setData(Data("first".utf8), forType: .string)

        let secondProvider = NSItemProvider()
        let secondData = Data([1, 2, 3])
        secondProvider.registerDataRepresentation(forTypeIdentifier: UTType.png.identifier, visibility: .all) { completion in
            completion(secondData, nil)
            return nil
        }
        let second = ItemProviderWrapper(secondProvider)

        let union = NSPasteboardWritingUnion(items: [first, second])
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }

        #expect(union.writableTypes(for: pasteboard) == [.string, .png])
        #expect(union.writingOptions(forType: .png, pasteboard: pasteboard) == .promised)
        #expect(union.writingOptions(forType: .pdf, pasteboard: pasteboard) == [])
        #expect(union.pasteboardPropertyList(forType: .string) as? Data == Data("first".utf8))
        #expect(union.pasteboardPropertyList(forType: .png) as? Data == secondData)
        #expect(union.pasteboardPropertyList(forType: .pdf) == nil)
    }
}
#endif
