//
//  TypeSelect.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 0104F36CF6D69217097E681BB55E6CC0 (SwiftUI)

#if os(macOS)
import Foundation
import OpenSwiftUICore

// MARK: - ImplicitTypeSelectEquivalentModifier

struct ImplicitTypeSelectEquivalentModifier: ViewModifier {
    var value: String

    func body(content: Content) -> some View {
        content.modifier(
            PlatformItemListTransformModifier<TextPlatformItemListFlags> { list in
                var item = list.mergedContentItem
                item.text = NSAttributedString(string: value)
                list.items = [item]
            }
            .requiring(AnyListStyleContext(), or: .table)
        )
    }
}
#endif
