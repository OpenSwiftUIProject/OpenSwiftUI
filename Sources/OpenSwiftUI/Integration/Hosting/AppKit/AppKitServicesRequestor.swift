//
//  AppKitServicesRequestor.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 0102CFBF9890897FA12102B4BB261313 (SwiftUI)

#if os(macOS)

import AppKit
import COpenSwiftUI
import Foundation
import UniformTypeIdentifiers

class AppKitServicesRequestor: NSObject, NSServicesRequestor {
    private var serviceItem: ServiceItemHandler

    init(serviceItem: ServiceItemHandler) {
        self.serviceItem = serviceItem
        super.init()
    }

    init?(
        validatingServiceItem serviceItem: ServiceItemHandler,
        sendType: NSPasteboard.PasteboardType?,
        returnType: NSPasteboard.PasteboardType?
    ) {
        if let sendType {
            guard serviceItem.onExport != nil,
                  let sendContentType = sendType.contentType,
                  serviceItem.contentTypes.contains(sendContentType) else {
                return nil
            }
        }
        if let returnType {
            guard serviceItem.onImport != nil,
                  let returnContentType = returnType.contentType,
                  serviceItem.contentTypes.contains(returnContentType) else {
                return nil
            }
        }
        self.serviceItem = serviceItem
        super.init()
    }

    @objc
    func writeSelection(
        to pboard: NSPasteboard,
        types: [NSPasteboard.PasteboardType]
    ) -> Bool {
        guard types.contains(where: { type in
            guard let contentType = type.contentType else {
                return false
            }
            return serviceItem.contentTypes.contains(contentType)
        }) else {
            return false
        }
        guard let onExport = serviceItem.onExport else {
            return false
        }
        let itemProviders = onExport()
        guard !itemProviders.isEmpty else {
            return false
        }
        _ = pboard.writeObjects(itemProviders.map(\.pasteboardWriter))
        return true
    }

    @objc
    func readSelection(from pboard: NSPasteboard) -> Bool {
        guard let itemProviders = pboard.itemProviders,
              let onImport = serviceItem.onImport else {
            return false
        }
        return onImport(itemProviders)
    }

    @objc
    var selectionItems: [Any] {
        serviceItem.onExport?().map { [$0] } ?? []
    }

    @objc
    var canReadSelectionFromItems: Bool {
        serviceItem.onImport != nil
    }

    @objc
    func readSelection(fromItems items: [Any]) {
        let itemProviders = items.compactMap { $0 as? NSItemProvider }
        guard let onImport = serviceItem.onImport, !itemProviders.isEmpty else {
            return
        }
        _ = onImport(itemProviders)
    }
}

#endif
