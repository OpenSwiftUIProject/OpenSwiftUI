//
//  PasteButtonUITests.swift
//  OpenSwiftUIUITests

import Foundation
import SnapshotTesting
import Testing
@testable import TestingHost
#if os(iOS) || os(visionOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif
import UniformTypeIdentifiers

@MainActor
@Suite(.serialized, .tags(.localization), .snapshots(record: .never, diffTool: diffTool))
struct PasteButtonUITests {
    @Test(arguments: [false, true])
    func docCExample(hasPasteboardText: Bool) {
        withPasteboardString(hasPasteboardText ? "Pasted text" : nil) {
            openSwiftUIAssertSnapshot(
                of: PasteButtonExample(pastedText: hasPasteboardText ? "Pasted text" : ""),
                size: .init(width: 320, height: 80),
                named: hasPasteboardText ? "populated" : "empty"
            )
        }
    }

    @Test
    func labelStyles() {
        withPasteboardString("Pasted text") {
            openSwiftUIAssertSnapshot(
                of: PasteButtonLabelStyleExample(),
                size: .init(width: 240, height: 220)
            )
        }
    }

    @Test(arguments: [false, true])
    func appearance(isDisabled: Bool) {
        withPasteboardString("Pasted text") {
            openSwiftUIAssertSnapshot(
                of: PasteButtonAppearanceExample()
                    .disabled(isDisabled),
                size: .init(width: 240, height: 320),
                named: isDisabled ? "disabled" : "enabled"
            )
        }
    }

    @Test(arguments: [ColorScheme.light, .dark])
    func colorScheme(colorScheme: ColorScheme) {
        withPasteboardString("Pasted text") {
            openSwiftUIAssertSnapshot(
                of: PasteButtonExample(pastedText: "Pasted text")
                    .background(colorScheme == .dark ? Color.black : Color.white)
                    .environment(\.colorScheme, colorScheme),
                size: .init(width: 320, height: 80),
                named: colorScheme == .dark ? "dark" : "light"
            )
        }
    }

    #if os(iOS)
    @Test
    func uiPasteControlConfiguration() throws {
        try withPasteboardString("Pasted text") {
            let labelControls = hostedPasteControls(
                of: PasteButtonLabelStyleExample(),
                size: .init(width: 240, height: 220)
            )
            try #require(labelControls.count == 4)
            #expect(labelControls.map(\.configuration.displayMode) == [
                .iconAndLabel,
                .iconAndLabel,
                .labelOnly,
                .iconOnly,
            ])
            #expect(labelControls.allSatisfy {
                $0.target != nil
                    && $0.isEnabled
                    && $0.contentHuggingPriority(for: .horizontal) == .defaultHigh
                    && $0.contentHuggingPriority(for: .vertical) == .defaultHigh
            })

            let appearanceControls = hostedPasteControls(
                of: PasteButtonAppearanceExample().disabled(true),
                size: .init(width: 240, height: 320)
            )
            try #require(appearanceControls.count == 6)
            #expect(appearanceControls.map(\.configuration.cornerStyle) == [
                .medium,
                .capsule,
                .medium,
                .dynamic,
                .medium,
                .medium,
            ])
            #expect(appearanceControls[3].configuration.cornerRadius == 12)
            #expect(appearanceControls[4].tintColor != nil)
            #expect(appearanceControls[5].tintColor != nil)
            #expect(appearanceControls[5].target?.pasteConfiguration?.acceptableTypeIdentifiers == [UTType.plainText.identifier])
            #expect(appearanceControls[5].target?.canPaste?([NSItemProvider(object: "Hello" as NSString)]) == true)
            #expect(appearanceControls.allSatisfy { !$0.isEnabled })
        }
    }
    #endif
}

#if os(iOS)
@MainActor
private func hostedPasteControls<V: View>(of view: V, size: CGSize) -> [UIPasteControl] {
    let controller = PlatformHostingController(rootView: view)
    let window = UIWindow(frame: CGRect(origin: .zero, size: size))
    window.rootViewController = controller
    window.makeKeyAndVisible()
    controller.view.frame = CGRect(origin: .zero, size: size)
    controller.view.setNeedsLayout()
    controller.view.layoutIfNeeded()
    let controls = collectPasteControls(in: controller.view)
    window.rootViewController = nil
    window.isHidden = true
    return controls
}

@MainActor
private func collectPasteControls(in view: UIView) -> [UIPasteControl] {
    var result: [UIPasteControl] = []
    if let pasteControl = view as? UIPasteControl {
        result.append(pasteControl)
    }
    for subview in view.subviews {
        result.append(contentsOf: collectPasteControls(in: subview))
    }
    return result
}
#endif

private func withPasteboardString(_ value: String?, perform body: () throws -> Void) rethrows {
    #if os(iOS) || os(visionOS)
    let pasteboard = UIPasteboard.general
    let savedItems = pasteboard.items
    defer {
        pasteboard.items = savedItems
    }
    if let value {
        pasteboard.string = value
    } else {
        pasteboard.items = []
    }
    #elseif os(macOS)
    let pasteboard = NSPasteboard.general
    let savedItems: [[NSPasteboard.PasteboardType: Data]] = (pasteboard.pasteboardItems ?? []).map { item in
        var dataByType: [NSPasteboard.PasteboardType: Data] = [:]
        for type in item.types {
            if let data = item.data(forType: type) {
                dataByType[type] = data
            }
        }
        return dataByType
    }
    defer {
        pasteboard.clearContents()
        if !savedItems.isEmpty {
            let restored = savedItems.map { dataByType -> NSPasteboardItem in
                let item = NSPasteboardItem()
                for (type, data) in dataByType {
                    item.setData(data, forType: type)
                }
                return item
            }
            pasteboard.writeObjects(restored)
        }
    }
    pasteboard.clearContents()
    if let value {
        pasteboard.setString(value, forType: .string)
    }
    #endif
    try body()
}
