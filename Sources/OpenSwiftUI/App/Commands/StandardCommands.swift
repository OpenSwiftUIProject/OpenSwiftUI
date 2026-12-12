//
//  StandardCommands.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: BEDCB1E4D785E6A8B20BE2140B3FA47E (SwiftUI)

#if os(macOS)
import AppKit

// MARK: - Selector + Standard Commands

extension Selector {
    static let toggleSidebar = Selector(("toggleSidebar:"))
    static let showAboutPanel = #selector(NSApplication.orderFrontStandardAboutPanel(_:))
    static let hideApplication = #selector(NSApplication.hide(_:))
    static let hideOtherApplications = #selector(NSApplication.hideOtherApplications(_:))
    static let unhideAllApplications = #selector(NSApplication.unhideAllApplications(_:))
    static let terminateApplication = #selector(NSApplication.terminate(_:))
    static let showHelp = #selector(NSApplication.showHelp(_:))
    static let closeWindow = #selector(NSWindow.performClose(_:))
    static let closeAllWindows = Selector(("closeAll:"))
    static let minimizeWindow = #selector(NSWindow.performMiniaturize(_:))
    static let zoomWindow = #selector(NSWindow.performZoom(_:))
    static let bringWindowsToFront = #selector(NSApplication.arrangeInFront(_:))
    static let undo = Selector(("undo:"))
    static let redo = Selector(("redo:"))
    static let cut = #selector(NSText.cut(_:))
    static let copy = #selector(NSText.copy(_:))
    static let paste = #selector(NSText.paste(_:))
    static let delete = #selector(NSText.delete(_:))
    static let selectAll = #selector(NSResponder.selectAll(_:))
    static let newDocument = #selector(NSDocumentController.newDocument(_:))
    static let openDocument = #selector(NSDocumentController.openDocument(_:))
    static let saveDocument = #selector(NSDocument.save(_:))
    static let duplicateDocument = #selector(NSDocument.duplicate(_:))
    static let saveAsDocument = #selector(NSDocument.saveAs(_:))
    static let renameDocument = #selector(NSDocument.rename(_:))
    static let moveDocument = #selector(NSDocument.move(_:))
    static let revertToSaved = #selector(NSDocument.revertToSaved(_:))
}
#endif
