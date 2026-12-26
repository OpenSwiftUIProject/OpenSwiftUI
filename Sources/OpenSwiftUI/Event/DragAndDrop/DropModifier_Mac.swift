//
//  DropModifier_Mac.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 9FEAD73C8B0BC1AFBEE663AAA2C9BA4C (SwiftUI)

#if os(macOS)

import Foundation
import OpenSwiftUICore

// MARK: - DragAndDropUtility

struct DragAndDropUtility {
    protocol FileSystemItem {
        init(url: URL)
    }

    class File: FileSystemItem {
        var url: URL

        var path: String {
            url.path
        }

        var fileManager: FileManager = .default
        var removed: Bool = true

        required init(url: URL) {
            self.url = url
        }

        func remove() throws {
            try fileManager.removeItem(at: url)
            removed = true
        }
    }

    final class Directory: File {
        convenience init(
            suffix: String,
            identifier: UUID = UUID(),
            searchPath: FileManager.SearchPathDirectory = .cachesDirectory,
            fileManager: FileManager = .default
        ) {
            do {
                let url = try fileManager.url(
                    for: searchPath,
                    in: .userDomainMask,
                    appropriateFor: nil,
                    create: true
                ).appendingPathComponent(
                    "org.OpenSwiftUIProject.OpenSwiftUI.\(suffix)-\(identifier.uuidString)",
                    isDirectory: true
                )
                self.init(url: url)
            } catch {
                Log.internalWarning("Failed to construct a directory URL in \(searchPath):\n\(error)")
                self.init(url: URL(fileURLWithPath: identifier.uuidString))
            }
        }

        func create() throws {
            try fileManager.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
            removed = false
        }
    }

    static func copy(at srcURL: URL, to dstURL: URL) -> (any Error)? {
        do {
            try FileManager.default.copyItem(at: srcURL, to: dstURL)
            return nil
        } catch {
            Log.externalWarning("Failed copying file from \(srcURL.path) to \(dstURL.path).Error: \(error)")
            return error
        }
    }
}

#endif
