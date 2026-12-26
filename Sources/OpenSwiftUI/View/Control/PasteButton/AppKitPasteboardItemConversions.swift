//
//  AppKitPasteboardItemConversions.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 0BC2519238CC4854E8BA774CC855AC9A (SwiftUI)

#if os(macOS)

import AppKit
import COpenSwiftUI
import Foundation
import OpenSwiftUICore
import UniformTypeIdentifiers

// MARK: - UTTagClass + LegacyPasteboard

extension UTTagClass {
    fileprivate static let legacyPasteboard = UTTagClass(rawValue: "com.apple.nspboard-type")
}

// MARK: - NSPasteboard.PasteboardType + UTType

extension NSPasteboard.PasteboardType {
    static let privateDefaultDragType = NSPasteboard.PasteboardType(
        rawValue: "org.OpenSwiftUIProject.OpenSwiftUI.private.drag-item"
    )

    var contentType: UTType? {
        UTType(rawValue) ?? UTType(tag: rawValue, tagClass: .legacyPasteboard, conformingTo: nil)
    }
}

// MARK: - NSPasteboard + ItemProvider

extension NSPasteboard {
    var itemProviders: [NSItemProvider]? {
        pasteboardItems?.compactMap { item in
            let itemProvider = NSItemProvider()
            for type in item.types {
                guard let contentType = type.contentType else {
                    continue
                }
                itemProvider.registerDataRepresentation(
                    forTypeIdentifier: contentType.identifier,
                    visibility: .all
                ) { completionHandler in
                    completionHandler(item.data(forType: type), nil)
                    return nil
                }
            }
            return itemProvider
        }
    }
}

// MARK: - NSItemProvider + PasteboardWriter

extension NSItemProvider {
    var pasteboardWriter: any NSPasteboardWriting {
        if isLinkedOnOrAfter(.v6_1) {
            PasteboardWriter.make(from: self)
        } else {
            ItemProviderWrapper(self)
        }
    }
}

// MARK: - PasteboardWriter

enum PasteboardWriter {
    fileprivate static func make(from itemProvider: NSItemProvider) -> any NSPasteboardWriting {
        guard !itemProvider.registeredContentTypes.isEmpty else {
            let pasteboardItem = NSPasteboardItem()
            pasteboardItem.setData(Data(), forType: .privateDefaultDragType)
            return pasteboardItem
        }

        var pasteboardTypes: [NSPasteboard.PasteboardType] = []
        var promiseContentType: UTType?
        var hasFileURL = false

        for contentType in itemProvider.registeredContentTypes {
            if promiseContentType == nil,
               contentType.conforms(to: .data) || contentType.conforms(to: .directory),
               contentType != .plainText,
               ![UTType.utf8PlainText, .utf16PlainText, .flatRTFD, .url].contains(where: { contentType.conforms(to: $0) }) {
                promiseContentType = contentType
            }
            pasteboardTypes.append(NSPasteboard.PasteboardType(rawValue: contentType.identifier))
            hasFileURL = hasFileURL || contentType.conforms(to: .fileURL)
        }

        let dataProvider = PasteboardDataProvider(itemProvider)

        if !hasFileURL,
           let openInPlaceType = itemProvider.registeredContentTypesForOpenInPlace.first,
           case let .success(file) = itemProvider.loadFileSystemItemSynchronously(
               for: DragAndDropUtility.File.self,
               openInPlaceType,
               inPlaceOnly: true
           ).contents {
            pasteboardTypes.append(NSPasteboard.PasteboardType(rawValue: UTType.fileURL.identifier))
            dataProvider[.fileURL] = file.url.dataRepresentation
            if let existingPromiseType = promiseContentType,
               promiseContentType == openInPlaceType {
                if let index = pasteboardTypes.firstIndex(where: { $0.rawValue == existingPromiseType.identifier }) {
                    pasteboardTypes.remove(at: index)
                }
                promiseContentType = nil
            }
        }

        if let promiseContentType {
            let filePromiseProvider = NSFilePromiseProvider(
                fileType: promiseContentType.identifier,
                delegate: dataProvider
            )
            _ = filePromiseProvider.setDataProvider(dataProvider, forTypes: pasteboardTypes)
            return filePromiseProvider
        } else {
            let pasteboardItem = NSPasteboardItem()
            pasteboardItem.setDataProvider(dataProvider, forTypes: pasteboardTypes)
            return pasteboardItem
        }
    }
}

// MARK: - PasteboardDataProvider

private final class PasteboardDataProvider: NSObject {
    let itemProvider: NSItemProvider
    private var queue = DispatchQueue(label: "OpenSwiftUI.FilePromiseDataProvider")
    private var additionalStorage: [NSPasteboard.PasteboardType: Data] = [:]
    private lazy var operationQueue = OperationQueue()
    private var temporaryDirectory: DragAndDropUtility.Directory?

    init(_ itemProvider: NSItemProvider) {
        self.itemProvider = itemProvider
        super.init()
    }
}

extension PasteboardDataProvider {
    subscript(type: NSPasteboard.PasteboardType) -> Data? {
        get {
            queue.sync {
                additionalStorage[type]
            }
        }
        set {
            queue.async { [weak self] in
                self?.additionalStorage[type] = newValue
            }
        }
    }
}

extension PasteboardDataProvider: NSPasteboardItemDataProvider {
    func pasteboard(
        _ pasteboard: NSPasteboard?,
        item: NSPasteboardItem,
        provideDataForType type: NSPasteboard.PasteboardType
    ) {
        guard let contentType = type.contentType else {
            return
        }
        if contentType == .url || contentType == .fileURL,
           let url = itemProvider.loadURLSynchronously(for: type) {
            let propertyList = (url as NSURL).pasteboardPropertyList(forType: type)
            if let data = propertyList as? NSData {
                item.setData(data as Data, forType: type)
            } else if let string = propertyList as? NSString {
                item.setString(string as String, forType: type)
            } else if let propertyList {
                item.setPropertyList(propertyList, forType: type)
            } else {
                Log.externalWarning("Loading URL for \(contentType.identifier) failed, setting empty Data to pasteboard.")
                item.setData(Data(), forType: type)
            }
        } else if case let .success(data) = itemProvider.loadDataRepresentationSynchronously(forTypeIdentifier: contentType.identifier) {
            item.setData(data, forType: type)
        } else if let data = self[type] {
            item.setData(data, forType: type)
        } else {
            Log.externalWarning("Loading Data for content type \(contentType.identifier) failed,setting empty Data to pasteboard.")
            item.setData(Data(), forType: type)
        }
    }

    func pasteboardFinishedWithDataProvider(_ pasteboard: NSPasteboard) {
        try? temporaryDirectory?.remove()
    }
}

extension PasteboardDataProvider: NSFilePromiseProviderDelegate {
    func filePromiseProvider(
        _ filePromiseProvider: NSFilePromiseProvider,
        fileNameForType fileType: String
    ) -> String {
        let suggestedName = itemProvider._sanitizedSuggestedName
        let contentType = UTType(fileType)
        let fileName: String
        if let suggestedName, !suggestedName.isEmpty {
            fileName = suggestedName
        } else if let localizedDescription = contentType?.localizedDescription, !localizedDescription.isEmpty {
            fileName = localizedDescription
        } else {
            fileName = String(localized: "Document")
        }
        if fileType == UTType.url.identifier {
            return (fileName as NSString).appendingPathExtension("webloc") ?? ""
        } else if let ext = contentType?.preferredFilenameExtension, !ext.isEmpty {
            return (fileName as NSString).appendingPathExtension(ext) ?? ""
        } else {
            return fileName
        }
    }

    func filePromiseProvider(
        _ filePromiseProvider: NSFilePromiseProvider,
        writePromiseTo url: URL,
        completionHandler: @escaping ((any Error)?) -> Void
    ) {
        Log.dragAndDrop?.debug("Requested write to \(url.path)")
        guard let contentType = UTType(filePromiseProvider.fileType) else {
            completionHandler(
                NSError(
                    domain: NSItemProvider.errorDomain,
                    code: NSItemProvider.ErrorCode.itemUnavailableError.rawValue,
                    userInfo: nil
                )
            )
            return
        }
        Log.dragAndDrop?.debug("Suggested file name to write: \(self.itemProvider._sanitizedSuggestedName ?? "nil")")
        if contentType.conforms(to: .directory) {
            let loadingResult = itemProvider.loadFileSystemItemSynchronously(
                for: DragAndDropUtility.Directory.self,
                contentType,
                inPlaceOnly: false
            )
            switch loadingResult.contents {
            case let .success(directory):
                Log.dragAndDrop?.debug("Successfully loaded directory to \(directory.url.path)")
                let error = DragAndDropUtility.copy(at: directory.url, to: url)
                temporaryDirectory = loadingResult.hostingDirectory
                completionHandler(error)
            case let .failure(error):
                Log.externalWarning("Loading directory for \(contentType.identifier) failed. Error: \(error)")
                completionHandler(error)
            }
        } else {
            let data: Data
            if contentType.conforms(to: .url),
               let loadedURL = itemProvider.loadURLSynchronously(
                   for: NSPasteboard.PasteboardType(rawValue: contentType.identifier)
               ) {
                do {
                    data = try PropertyListSerialization.data(
                        fromPropertyList: ["URL": loadedURL.absoluteString],
                        format: .binary,
                        options: 0
                    )
                } catch {
                    Log.externalWarning("Property list serialization failed for \(loadedURL.path). Error: \(error)")
                    return
                }
            } else {
                guard case let .success(loadedData) = itemProvider.loadDataRepresentationSynchronously(
                    forTypeIdentifier: contentType.identifier
                ) else {
                    return
                }
                data = loadedData
            }
            do {
                try data.write(to: url, options: .atomic)
                completionHandler(nil)
            } catch {
                Log.externalWarning("Writing data to \(url.path) failed. Error: \(error)")
                completionHandler(error)
            }
        }
    }

    func operationQueue(for filePromiseProvider: NSFilePromiseProvider) -> OperationQueue {
        operationQueue
    }
}

// MARK: - ItemProviderWrapper

class ItemProviderWrapper: NSObject, NSPasteboardWriting {
    let itemProvider: NSItemProvider

    init(_ itemProvider: NSItemProvider) {
        self.itemProvider = itemProvider
        super.init()
    }

    func writableTypes(for pasteboard: NSPasteboard) -> [NSPasteboard.PasteboardType] {
        itemProvider.registeredTypeIdentifiers.map { NSPasteboard.PasteboardType(rawValue: $0) }
    }

    func writingOptions(
        forType type: NSPasteboard.PasteboardType,
        pasteboard: NSPasteboard
    ) -> NSPasteboard.WritingOptions {
        if type == .URL || type == .fileURL {
            return []
        }
        return .promised
    }

    func pasteboardPropertyList(forType type: NSPasteboard.PasteboardType) -> Any? {
        if type == .URL || type == .fileURL {
            return itemProvider.loadURLSynchronously(for: type)
        }
        if let contentType = type.contentType,
           case let .success(data) = itemProvider.loadDataRepresentationSynchronously(forTypeIdentifier: contentType.identifier) {
            return data
        }
        return try? itemProvider.loadDataRepresentationSynchronously(forTypeIdentifier: type.rawValue).get()
    }
}

// MARK: - NSPasteboardWritingUnion

class NSPasteboardWritingUnion: NSObject, NSPasteboardWriting {
    var items: [any NSPasteboardWriting]

    init(items: [any NSPasteboardWriting]) {
        self.items = items
        super.init()
    }

    func writableTypes(for pasteboard: NSPasteboard) -> [NSPasteboard.PasteboardType] {
        items.flatMap { $0.writableTypes(for: pasteboard) }
    }

    func writingOptions(
        forType type: NSPasteboard.PasteboardType,
        pasteboard: NSPasteboard
    ) -> NSPasteboard.WritingOptions {
        items.lazy.compactMap {
            $0.writableTypes(for: pasteboard).contains(type)
                ? $0.writingOptions?(forType: type, pasteboard: pasteboard)
                : nil
        }.first ?? []
    }

    func pasteboardPropertyList(forType type: NSPasteboard.PasteboardType) -> Any? {
        items.lazy.compactMap {
            $0.pasteboardPropertyList(forType: type)
        }.first
    }
}

// MARK: - LoadingResult & LoadingError

private class LoadingResult<T> {
    var contents: Result<T, any Error>
    var hostingDirectory: DragAndDropUtility.Directory?

    init(
        contents: Result<T, any Error> = .failure(LoadingError.loadingResultNotRegistered),
        hostingDirectory: DragAndDropUtility.Directory? = nil
    ) {
        self.contents = contents
        self.hostingDirectory = hostingDirectory
    }
}

private enum LoadingError: Error, Hashable, CustomDebugStringConvertible {
    case notStarted
    case failedLoadingInPlace
    case loadingResultNotRegistered

    var debugDescription: String {
        switch self {
        case .notStarted:
            "Loading not started."
        case .failedLoadingInPlace:
            "A copy of a file loaded; in-place loading failed."
        case .loadingResultNotRegistered:
            "In place file loading result was not registered."
        }
    }
}

// MARK: - NSItemProvider + SynchronousLoading

private extension NSItemProvider {
    func loadURLSynchronously(for type: NSPasteboard.PasteboardType) -> URL? {
        guard canLoadObject(ofClass: NSURL.self) else {
            return nil
        }
        let semaphore = DispatchSemaphore(value: 0)
        var loadedURL: NSURL?
        _ = loadObject(ofClass: NSURL.self) { item, _ in
            loadedURL = (item as? any NSPasteboardWriting)?.pasteboardPropertyList(forType: type) as? NSURL
            semaphore.signal()
        }
        semaphore.wait()
        return loadedURL as? URL
    }

    func loadDataRepresentationSynchronously(forTypeIdentifier typeIdentifier: String) -> Result<Data, any Error> {
        let semaphore = DispatchSemaphore(value: 0)
        var result: Result<Data, any Error> = .failure(LoadingError.notStarted)
        _ = loadDataRepresentation(forTypeIdentifier: typeIdentifier) { data, error in
            if let error, data == nil {
                Log.log("\(error)")
                result = .failure(error)
            } else {
                result = .success(data ?? Data())
            }
            semaphore.signal()
        }
        semaphore.wait()
        return result
    }

    func loadFileSystemItemSynchronously<T: DragAndDropUtility.FileSystemItem>(
        for itemType: T.Type,
        _ contentType: UTType,
        inPlaceOnly: Bool
    ) -> LoadingResult<T> {
        let semaphore = DispatchSemaphore(value: 0)
        let result = LoadingResult<T>()
        _ = loadFileRepresentation(for: contentType, openInPlace: true) { url, isInPlace, error in
            if let url, isInPlace {
                result.contents = .success(T(url: url))
            } else if url == nil, let error {
                result.contents = .failure(error)
            } else if let url, !isInPlace, !inPlaceOnly {
                let directory = DragAndDropUtility.Directory(suffix: "Drag")
                try? directory.create()
                result.hostingDirectory = directory
                let destinationURL = directory.url.appendingPathComponent(
                    url.lastPathComponent,
                    conformingTo: contentType
                )
                if let copyError = DragAndDropUtility.copy(at: url, to: destinationURL) {
                    result.contents = .failure(copyError)
                } else {
                    // Intentionally preserves 6.5.4 behavioral parity by using the callback `url`
                    // rather than `destinationURL` after copying into `hostingDirectory`.
                    result.contents = .success(T(url: url))
                }
            } else if inPlaceOnly, !isInPlace {
                result.contents = .failure(LoadingError.failedLoadingInPlace)
            } else if let error {
                result.contents = .failure(error)
            }
            semaphore.signal()
        }
        semaphore.wait()
        return result
    }
}

#endif
