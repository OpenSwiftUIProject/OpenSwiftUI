//
//  NavigationDocumentBox.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

import Foundation
import OpenSwiftUICore

// MARK: - TitleDocumentProvider

protocol TitleDocumentProvider {
    func makeContent() -> TitleDocumentContent?
}

// MARK: - NavigationDocumentBox

class AnyNavigationDocumentBox {
    func makeContent() -> TitleDocumentContent? {
        _openSwiftUIBaseClassAbstractMethod()
    }
}

final class NavigationDocumentBox<Provider>: AnyNavigationDocumentBox where Provider: TitleDocumentProvider {
    let base: Provider

    init(_ base: Provider) {
        self.base = base
    }

    override func makeContent() -> TitleDocumentContent? {
        base.makeContent()
    }
}

// MARK: - TitleDocumentContent

enum TitleDocumentContent {
    case url(URL)
    #if canImport(Darwin)
    case itemProvider(ItemProvider)

    struct ItemProvider {
        var base: NSItemProvider
        var preview: AnySharePreview?
    }
    #endif
}

// MARK: - AnySharePreview

#if canImport(Darwin)
struct AnySharePreview {
    var title: Text?
    var image: () -> NSItemProvider?
    var icon: () -> NSItemProvider?
    var metadata: Any?
}
#endif
