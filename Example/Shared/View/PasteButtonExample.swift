//
//  PasteButtonExample.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif
import UniformTypeIdentifiers

struct PasteButtonExample: View {
    @State private var pastedText: String

    init(pastedText: String = "") {
        _pastedText = State(initialValue: pastedText)
    }

    var body: some View {
        HStack {
            PasteButton(payloadType: String.self) { strings in
                pastedText = strings[0]
            }
            Divider()
            Text(pastedText)
            Spacer()
        }
        .padding()
    }
}

struct PasteButtonLabelStyleExample: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PasteButton(payloadType: String.self) { _ in }
                .labelStyle(.automatic)
            PasteButton(payloadType: String.self) { _ in }
                .labelStyle(.titleAndIcon)
            PasteButton(payloadType: String.self) { _ in }
                .labelStyle(.titleOnly)
            PasteButton(payloadType: String.self) { _ in }
                .labelStyle(.iconOnly)
        }
        .padding()
    }
}

struct PasteButtonAppearanceExample: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PasteButton(payloadType: String.self) { _ in }
                .buttonBorderShape(.automatic)
            PasteButton(payloadType: String.self) { _ in }
                .buttonBorderShape(.capsule)
            PasteButton(payloadType: String.self) { _ in }
                .buttonBorderShape(.roundedRectangle)
            PasteButton(payloadType: String.self) { _ in }
                .buttonBorderShape(.roundedRectangle(radius: 12))
            PasteButton(payloadType: String.self) { _ in }
                .tint(.orange)
            PasteButton(supportedContentTypes: [.plainText]) { _ in }
                .tint(.purple)
        }
        .padding()
    }
}

#Preview("PasteButtonExample") {
    PasteButtonExample()
}

#Preview("PasteButtonLabelStyleExample") {
    PasteButtonLabelStyleExample()
}

#Preview("PasteButtonAppearanceExample") {
    PasteButtonAppearanceExample()
}
