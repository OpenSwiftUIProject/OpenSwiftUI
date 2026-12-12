//
//  PullDownMenuBridge.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 526145E1437DCE83E285B1A0C15797F7 (SwiftUI)

#if os(macOS)

import AppKit
import COpenSwiftUI
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - PullDownMenuBridge

private let verticalMenuOffset: CGFloat = 5.0

final class PullDownMenuBridge<RootView>: NSObject where RootView: View {
    weak var host: NSHostingView<RootView>?
    private var lastMenuSeed: VersionSeed = .empty
    private var activePresentedMenu: NSMenu?

    func addPreferences(to viewGraph: ViewGraph) {
        viewGraph.addPreference(PullDownMenuPresentation.Key.self)
    }

    func preferencesDidChange(_ values: PreferenceValues) {
        let pref = values[PullDownMenuPresentation.Key.self]
        guard !pref.seed.matches(lastMenuSeed) else {
            return
        }
        lastMenuSeed = pref.seed
        guard let presentation = pref.value.first else {
            return
        }
        present(presentation)
    }

    func relativePosition(for anchor: Anchor<CGRect>) -> CGRect {
        guard let host else {
            return .zero
        }
        return anchor.convert(to: host.viewGraph.transform)
    }

    private func present(_ presentation: PullDownMenuPresentation) {
        guard activePresentedMenu == nil, presentation.subgraph.isValid else {
            return
        }
        let menu = NSMenu(title: "")
        activePresentedMenu = menu
        onNextMainRunLoop { [weak self] in
            guard let self, self.activePresentedMenu == menu else {
                return
            }
            guard presentation.subgraph.isValid else {
                self.activePresentedMenu = nil
                return
            }
            Update.begin()
            let (items, controlSize, layoutDirection) = Graph.withoutUpdate {
                (
                    presentation.items.value,
                    presentation.controlSize.value,
                    presentation.layoutDirection.value
                )
            }
            let anchor = Graph.withoutUpdate {
                presentation.anchorSource.prepare(geometry: presentation.geom)
            }
            let rect = self.relativePosition(for: anchor)
                .inset(by: EdgeInsets(-verticalMenuOffset, edges: .vertical))
            let fontSize = NSFont.systemFontSize(for: NSControl.ControlSize(controlSize))
            let font = NSFont.menuFont(ofSize: fontSize)
            menu.autoenablesItems = false
            menu.items = items.menuItems
            menu.font = font
            Update.end()

            guard let host = self.host else {
                self.activePresentedMenu = nil
                presentation.onDismiss()
                return
            }
            let flags: UInt = layoutDirection == .rightToLeft ? 0x22 : 0x2
            menu._popUpMenu(
                relativeTo: rect,
                in: host,
                width: rect.width,
                flags: flags,
                selectedItemIndexProvider: { -1 }
            )
            self.activePresentedMenu = nil
            presentation.onDismiss()
        }
    }
}

#endif
