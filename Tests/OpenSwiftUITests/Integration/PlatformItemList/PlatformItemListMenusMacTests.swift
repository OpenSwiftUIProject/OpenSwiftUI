//
//  PlatformItemListMenusMacTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly) import OpenSwiftUICore
import Testing

@MainActor
struct PlatformItemListMenusMacTests {
    @Test
    func incrementalDiffReusesMatchedMenuItemsAndUpdatesCallbacks() throws {
        _ = NSApplication.shared
        var events: [String] = []
        let initial = PlatformItemList(items: [
            .init(
                text: NSAttributedString(string: "Open"),
                selectionBehavior: .init(onSelect: { events.append("open-1") })
            ),
            .init(systemItem: .divider),
            .init(
                text: NSAttributedString(string: "Close"),
                selectionBehavior: .init(onSelect: { events.append("close") })
            ),
        ])
        let menu = OpenSwiftUIMenu(title: "File")
        initial.update(menu)

        #expect(menu.items.map { $0.isSeparatorItem ? "-" : $0.title } == ["Open", "-", "Close"])
        let openItem = try #require(menu.items.first as? OpenSwiftUIMenuItem)
        let closeItem = try #require(menu.items.last as? OpenSwiftUIMenuItem)
        menu.performActionForItem(at: 0)
        #expect(events == ["open-1"])

        let updated = PlatformItemList(items: [
            .init(
                text: NSAttributedString(string: "Open"),
                selectionBehavior: .init(onSelect: { events.append("open-2") })
            ),
            .init(
                text: NSAttributedString(string: "Save"),
                selectionBehavior: .init(onSelect: { events.append("save") })
            ),
            .init(systemItem: .divider),
            .init(
                text: NSAttributedString(string: "Close"),
                selectionBehavior: .init(onSelect: { events.append("close-2") })
            ),
        ])
        updated.update(menu)

        #expect(menu.items.map { $0.isSeparatorItem ? "-" : $0.title } == ["Open", "Save", "-", "Close"])
        #expect(menu.items.first === openItem)
        #expect(menu.items.last === closeItem)
        menu.performActionForItem(at: 0)
        menu.performActionForItem(at: 1)
        menu.performActionForItem(at: 3)
        #expect(events == ["open-1", "open-2", "save", "close-2"])
    }

    @Test
    func flattensSectionsAndPrependsPullDownPlaceholder() throws {
        var section = PlatformItemList.Item(systemItem: .section)
        section.text = NSAttributedString(
            string: "Recent",
            attributes: [.foregroundColor: NSColor.secondaryLabelColor]
        )
        section.children = PlatformItemList(items: [
            .init(
                text: NSAttributedString(string: "Doc.txt"),
                selectionBehavior: .init(onSelect: {})
            ),
        ])

        let menu = OpenSwiftUIMenu(title: "PullDown")
        PlatformItemList(items: [section]).update(menu, in: .pullDown)

        #expect(menu.items.map { $0.isSeparatorItem ? "-" : $0.title } == ["-", "-", "Recent", "Doc.txt", "-"])
        if #available(macOS 14.0, *) {
            #expect(menu.items[2].isSectionHeader)
            #expect(menu.items[2].attributedTitle == nil)
        }
    }

    @Test
    @available(macOS 14.0, *)
    func appliesSubtitleBadgeLocalizationAndPaletteImages() throws {
        let dot = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)!
        let resolved = Image(nsImage: dot).resolve(in: ImageResolutionContext(environment: EnvironmentValues()))
        var item = PlatformItemList.Item(
            text: NSAttributedString(string: "Flag"),
            image: resolved,
            selectionBehavior: .init(isPickerOption: true)
        )
        item.systemItem = .palette(.custom)
        item.badge = "3"
        item.labelGroupChildren = PlatformItemList(items: [
            .init(text: NSAttributedString(string: "Secondary")),
        ])
        item.keyboardShortcut = KeyboardShortcut("]", modifiers: .command, localization: .withoutMirroring)

        let menuItem = try #require(PlatformItemList(items: [item]).menuItems.first as? OpenSwiftUIMenuItem)
        #expect(menuItem.isPickerOption)
        #expect(!menuItem.isEnabled)
        #expect(menuItem.image == nil)
        #expect(menuItem.onStateImage === dot)
        #expect(menuItem.offStateImage === dot)
        #expect(menuItem.allowsAutomaticKeyEquivalentLocalization)
        #expect(!menuItem.allowsAutomaticKeyEquivalentMirroring)
        if #available(macOS 14.4, *) {
            #expect(menuItem.subtitle == "Secondary")
        }
        #expect(menuItem.badge?.stringValue == "3")

        item.badge = nil
        item.keyboardShortcut = KeyboardShortcut("]", modifiers: .command, localization: .custom)
        let refreshed = item.update(menuItem)
        #expect(refreshed === menuItem)
        #expect(!menuItem.allowsAutomaticKeyEquivalentLocalization)
        #expect(!menuItem.allowsAutomaticKeyEquivalentMirroring)
        #expect(menuItem.badge == nil)
    }

    @Test
    func ignoresLanguageIdentifierWhenDeterminingAttributedTitle() throws {
        let languageOnly = NSAttributedString(
            string: "Plain",
            attributes: [.languageIdentifier: "en"]
        )
        let styled = NSAttributedString(
            string: "Styled",
            attributes: [
                .languageIdentifier: "en",
                .foregroundColor: NSColor.systemBlue,
            ]
        )
        let items = PlatformItemList(items: [
            .init(text: languageOnly),
            .init(text: styled),
        ]).menuItems

        #expect(items.count == 2)
        #expect(items[0].title == "Plain")
        #expect(items[0].attributedTitle == nil)
        #expect(items[1].title == "Styled")
        #expect(items[1].attributedTitle == styled)
    }
}
#endif
