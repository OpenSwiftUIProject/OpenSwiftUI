//
//  PasteHelper.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 558C192B3FC00B92C62BB866D28ADC13 (SwiftUI)

#if canImport(Darwin)

#if os(macOS)
import AppKit
#endif
import CoreTransferable
import Foundation
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
#if canImport(os)
import os.log
#endif
#if os(iOS) || os(visionOS)
import UIKit
#endif
import UniformTypeIdentifiers

// MARK: - PasteHelper

struct PasteHelper {
    let supportedContentTypes: [UTType]

    let validatingDataHandler: ([NSItemProvider]) -> (() -> Void)?

    init(
        supportedContentTypes: [UTType],
        payloadAction: @escaping ([NSItemProvider]) -> Void
    ) {
        self.supportedContentTypes = supportedContentTypes
        self.validatingDataHandler = { itemProviders in
            { payloadAction(itemProviders) }
        }
    }

    init<Payload>(
        supportedContentTypes: [UTType],
        validator: @escaping ([NSItemProvider]) -> Payload?,
        payloadAction: @escaping (Payload) -> Void
    ) {
        self.supportedContentTypes = supportedContentTypes
        self.validatingDataHandler = { itemProviders in
            guard let payload = validator(itemProviders) else {
                return nil
            }
            return { payloadAction(payload) }
        }
    }

    init<T>(onPaste: @escaping ([T]) -> Void) where T: Transferable {
        self.supportedContentTypes = T.readableContentTypes
        self.validatingDataHandler = { itemProviders in
            {
                let itemProvidersBox = AtomicBox(wrappedValue: itemProviders)
                Task.detached {
                    var items: [T] = []
                    for provider in itemProvidersBox.wrappedValue {
                        if let item = try? await provider.loadTransferable(for: T.self) {
                            items.append(item)
                        }
                    }
                    if !items.isEmpty {
                        Task { @MainActor in
                            onPaste(items)
                        }
                    }
                }
            }
        }
    }

    var validatedPasteHandler: (() -> Void)? {
        let supportedTypes = supportedContentTypes.map(\.identifier)
        #if os(iOS) || os(visionOS)
        let pasteboard = UIPasteboard.general
        guard let itemSet = pasteboard.itemSet(withPasteboardTypes: supportedTypes) else {
            return nil
        }
        let itemProviders: [NSItemProvider] = itemSet.compactMap { index in
            let indexSet = IndexSet(integer: index)
            guard let pasteboardTypes = pasteboard.types(forItemSet: indexSet)?.first else {
                return nil
            }
            let availableTypes = pasteboardTypes.compactMap(UTType.init)
            guard let type = availableType(from: availableTypes) else {
                return nil
            }
            let itemProvider = NSItemProvider()
            itemProvider.registerDataRepresentation(for: type, visibility: .all) { completionHandler in
                let data = pasteboard.data(forPasteboardType: type.identifier, inItemSet: indexSet)?.first
                completionHandler(data, nil)
                return nil
            }
            return itemProvider
        }
        #elseif os(macOS)
        guard let pasteboardItems = NSPasteboard.general.pasteboardItems else {
            return nil
        }
        let itemProviders: [NSItemProvider] = pasteboardItems.compactMap { item in
            guard let availableType = item.availableType(
                from: supportedTypes.map(NSPasteboard.PasteboardType.init(rawValue:))
            ) else {
                return nil
            }
            let itemProvider = NSItemProvider()
            itemProvider.registerDataRepresentation(
                forTypeIdentifier: availableType.rawValue,
                visibility: .all
            ) { completionHandler in
                completionHandler(item.data(forType: availableType), nil)
                return nil
            }
            return itemProvider
        }
        #endif
        guard !itemProviders.isEmpty else {
            return nil
        }
        return validatingDataHandler(itemProviders)
    }

    private func availableType(from availableTypes: [UTType]) -> UTType? {
        if let exactMatch = supportedContentTypes.first(where: { availableTypes.contains($0) }) {
            return exactMatch
        }
        for supportedType in supportedContentTypes {
            for availableType in availableTypes {
                if availableType.conforms(to: supportedType) {
                    return availableType
                }
            }
        }
        return nil
    }

    func canPaste(_ itemProviders: [NSItemProvider]? = nil) -> Bool {
        #if os(iOS) || os(visionOS)
        let itemProviders = itemProviders ?? UIPasteboard.general.itemProviders
        #elseif os(macOS)
        guard let itemProviders = itemProviders ?? NSPasteboard.general.itemProviders else {
            return false
        }
        #endif
        let availableTypes = itemProviders.flatMap(\.registeredContentTypes)
        return switch availableType(from: availableTypes) {
        case .some: true
        case .none: false
        }
    }
}

#if os(iOS) || os(visionOS)

// MARK: - PasteHelper.ConfigurationSupport

extension PasteHelper {
    final class ConfigurationSupport: NSObject, UIPasteConfigurationSupporting {
        var pasteConfiguration: UIPasteConfiguration?

        var pasteHelper: PasteHelper? {
            didSet {
                let supportedContentTypes = pasteHelper!.supportedContentTypes
                guard supportedContentTypes != oldValue?.supportedContentTypes else {
                    return
                }
                pasteConfiguration = UIPasteConfiguration(
                    acceptableTypeIdentifiers: supportedContentTypes.map(\.identifier)
                )
            }
        }

        func canPaste(_ itemProviders: [NSItemProvider]) -> Bool {
            pasteHelper!.canPaste(itemProviders)
        }

        func paste(itemProviders: [NSItemProvider]) {
            pasteHelper!.validatingDataHandler(itemProviders)?()
        }
    }
}

#endif

// MARK: - Transferable + ReadableContentTypes

extension Transferable {
    // `CoreTransferable.Transferable.importedContentTypes()` (introduced in
    // iOS 18.2 / macOS 15.2 / tvOS 18.2 / watchOS 11.2 / visionOS 2.2) is the
    // public API wrapper that forwards directly to `readableContentTypes`
    // (available since iOS 16.0 / macOS 13.0 / tvOS 16.0 / watchOS 9.0 / visionOS 1.0).
    static var readableContentTypes: [UTType] {
        if #available(iOS 18.2, macOS 15.2, tvOS 18.2, watchOS 11.2, visionOS 2.2, *) {
            importedContentTypes()
        } else {
            _readableContentTypes
        }
    }

    private static var _readableContentTypes: [UTType] {
        @_silgen_name("$s16CoreTransferable0B0PAAE20readableContentTypesSay22UniformTypeIdentifiers6UTTypeVGvgZ")
        get
    }

    static var writableContentTypes: [UTType] {
        if #available(iOS 18.2, macOS 15.2, tvOS 18.2, watchOS 11.2, visionOS 2.2, *) {
            exportedContentTypes()
        } else {
            _writableContentTypes
        }
    }

    private static var _writableContentTypes: [UTType] {
        @_silgen_name("$s16CoreTransferable0B0PAAE20writableContentTypesSay22UniformTypeIdentifiers6UTTypeVGvgZ")
        get
    }
}

// MARK: - NSItemProvider + Transferable

extension NSItemProvider {
    func loadTransferable<T>(for type: T.Type) async throws -> T where T: Transferable {
        try await withCheckedThrowingContinuation { continuation in
            _ = loadTransferable(type: T.self) { result in
                switch result {
                case let .success(value):
                    continuation.resume(returning: value)
                case let .failure(error):
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    static func transferables<T>(type: T.Type, from itemProviders: [NSItemProvider]) -> [T] where T: Transferable {
        let results = AtomicBox(wrappedValue: [T?](repeating: nil, count: itemProviders.count))
        let semaphore = DispatchSemaphore(value: 0)
        for (index, itemProvider) in itemProviders.enumerated() {
            _ = itemProvider.loadTransferable(type: T.self) { result in
                switch result {
                case let .success(value):
                    results.wrappedValue[index] = value
                case let .failure(error):
                    #if OPENSWIFTUI_SWIFT_LOG
                    Log.runtimeIssues("Error loading %s: %@", [_typeName(T.self, qualified: false), error as NSError])
                    #else
                    os_log(.fault, log: Log.runtimeIssuesLog, "Error loading %s: %@", _typeName(T.self, qualified: false), error as NSError)
                    #endif
                }
                semaphore.signal()
            }
            semaphore.wait()
        }
        return results.wrappedValue.compactMap { $0 }
    }
}

#endif
