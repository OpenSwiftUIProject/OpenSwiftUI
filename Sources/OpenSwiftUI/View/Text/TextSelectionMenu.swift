//
//  TextSelectionMenu.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 2A47F18162CC7FB78088E76A741AF7D6 (SwiftUI)

#if os(iOS) || os(visionOS)

import OpenCoreGraphicsShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - View + textSelectionMenu

extension View {
    func textSelectionMenu(
        text: ResolvedStyledText,
        isPresented: Binding<Bool>,
        anchor: Anchor<CGRect>.Source
    ) -> some View {
        modifier(
            TextSelectionMenuModifier(
                text: text,
                isPresented: isPresented,
                anchor: anchor
            )
        )
    }
}

// MARK: - TextSelectionMenuModifier

private struct TextSelectionMenuModifier: ViewModifier {
    @IdentityLink var id: ViewIdentity
    var text: ResolvedStyledText
    @Binding var isPresented: Bool
    var anchor: Anchor<CGRect>.Source

    func body(content: Content) -> some View {
        content.transformAnchorPreference(
            key: EditMenuPresentation.Key.self,
            value: Anchor.Source(isPresented ? anchor : nil)
        ) { value, anchor in
            value = isPresented && value == nil
                ? EditMenuPresentation(
                    id: id,
                    kind: .textSelection(text),
                    isPresented: $isPresented,
                    anchor: anchor
                )
                : nil
        }
    }
}

#endif
