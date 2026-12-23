//
//  TextFieldExample.swift
//  Shared

import Foundation
#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

struct TextFieldExample: View {
    @State private var username: String
    @FocusState private var emailFieldIsFocused: Bool

    init(username: String = "") {
        _username = State(initialValue: username)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField(
                "User name (email address)",
                text: $username
            )
            .focused($emailFieldIsFocused)
            #if !os(macOS)
            .textInputAutocapitalization(.never)
            #endif
            .disableAutocorrection(true)
            .border(.secondary)

            Text(username)
                .foregroundColor(emailFieldIsFocused ? .red : .blue)
        }
        .padding()
    }
}

struct FormattedTextFieldExample: View {
    @State private var nameComponents: PersonNameComponents

    init(nameComponents: PersonNameComponents = PersonNameComponents()) {
        _nameComponents = State(initialValue: nameComponents)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField(
                "Proper name",
                value: $nameComponents,
                format: .name(style: .medium)
            )
            .disableAutocorrection(true)
            .border(.secondary)

            Text(nameComponents.debugDescription)
        }
        .padding()
    }
}

struct PromptTextFieldExample: View {
    @State private var username: String

    init(username: String = "") {
        _username = State(initialValue: username)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField(text: $username, prompt: Text("Required")) {
                Text("Username")
            }
        }
        .padding()
    }
}

struct StyledTextFieldExample: View {
    @State private var givenName: String
    @State private var familyName: String

    init(givenName: String = "", familyName: String = "") {
        _givenName = State(initialValue: givenName)
        _familyName = State(initialValue: familyName)
    }

    var body: some View {
        VStack(spacing: 12) {
            TextField(
                "Given Name",
                text: $givenName
            )
            .disableAutocorrection(true)
            TextField(
                "Family Name",
                text: $familyName
            )
            .disableAutocorrection(true)
        }
        .padding()
    }
}

struct MultilineTextFieldExample: View {
    @State private var notes: String

    init(notes: String = "") {
        _notes = State(initialValue: notes)
    }

    var body: some View {
        TextField("Notes", text: $notes, axis: .vertical)
            .lineLimit(2...4)
            .textFieldStyle(.roundedBorder)
            .padding()
    }
}

#if os(macOS)
struct TextInputSuggestionsExample: View {
    @State private var addressText: String

    init(addressText: String = "") {
        _addressText = State(initialValue: addressText)
    }

    var body: some View {
        TextField("Location", text: $addressText)
            .textInputSuggestions {
                Text("The Fillmore")
                    .textInputCompletion("1805 Geary Blvd, San Francisco")
                Text("The Catalyst")
                    .textInputCompletion("1011 Pacific Ave, Santa Cruz")
                Text("Rio Theatre")
                    .textInputCompletion("1205 Soquel Ave, Santa Cruz")
            }
            .padding()
    }
}
#endif

#Preview("Username") {
    TextFieldExample()
}

#Preview("Formatted name") {
    FormattedTextFieldExample(
        nameComponents: PersonNameComponents(
            givenName: "Maria",
            familyName: "Ruiz"
        )
    )
}

#Preview("Prompt") {
    PromptTextFieldExample()
}

#Preview("Rounded border") {
    StyledTextFieldExample()
        .textFieldStyle(.roundedBorder)
}

#Preview("Plain") {
    StyledTextFieldExample()
        .textFieldStyle(.plain)
}

#Preview("Multiline") {
    MultilineTextFieldExample(notes: "Line 1\nLine 2\nLine 3")
}

#if os(macOS)
#Preview("Square border") {
    StyledTextFieldExample()
        .textFieldStyle(.squareBorder)
}

#Preview("Suggestions") {
    TextInputSuggestionsExample()
}

#Preview("Suggestions with menu indicator") {
    TextInputSuggestionsExample()
        .menuIndicator(.visible)
}
#endif
