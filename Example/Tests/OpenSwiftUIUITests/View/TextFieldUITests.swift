//
//  TextFieldUITests.swift
//  OpenSwiftUIUITests

import Foundation
import SnapshotTesting
import Testing
@testable import TestingHost

@MainActor
@Suite(.snapshots(record: .never, diffTool: diffTool))
struct TextFieldUITests {
    @Test(arguments: ["", "mruiz2@icloud.com"])
    func usernameEcho(username: String) {
        openSwiftUIAssertSnapshot(
            of: TextFieldExample(username: username),
            size: .init(width: 320, height: 100),
            named: username.isEmpty ? "empty" : "filled"
        )
    }

    @Test(arguments: [false, true])
    func formattedName(populated: Bool) {
        let components = populated
            ? PersonNameComponents(givenName: "Maria", familyName: "Ruiz")
            : PersonNameComponents()
        openSwiftUIAssertSnapshot(
            of: FormattedTextFieldExample(nameComponents: components),
            size: .init(width: 320, height: 120),
            named: populated ? "populated" : "empty"
        )
    }

    @Test(arguments: ["", "mruiz2"])
    func promptAndLabel(username: String) {
        openSwiftUIAssertSnapshot(
            of: PromptTextFieldExample(username: username),
            size: .init(width: 320, height: 100),
            named: username.isEmpty ? "empty" : "filled"
        )
    }

    @Test(arguments: TextFieldStyleCase.allCases)
    func styles(style: TextFieldStyleCase) {
        openSwiftUIAssertSnapshot(
            of: StyledTextFieldExample(givenName: "Maria", familyName: "")
                .textFieldStyleCase(style),
            size: .init(width: 320, height: 120),
            named: "\(style)"
        )
    }

    @Test(arguments: [false, true])
    func multilineAxis(populated: Bool) {
        let notes = populated ? "Line 1\nLine 2\nLine 3" : ""
        openSwiftUIAssertSnapshot(
            of: MultilineTextFieldExample(notes: notes),
            size: .init(width: 320, height: 140),
            named: populated ? "populated" : "empty"
        )
    }

    @Test(arguments: [TextAlignment.leading, .center, .trailing])
    func multilineTextAlignment(alignment: TextAlignment) {
        openSwiftUIAssertSnapshot(
            of: StyledTextFieldExample(givenName: "Maria", familyName: "Ruiz")
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(alignment),
            size: .init(width: 320, height: 120),
            named: "\(alignment)"
        )
    }

    @Test
    func labelsHidden() {
        openSwiftUIAssertSnapshot(
            of: PromptTextFieldExample(username: "Maria").labelsHidden(),
            size: .init(width: 320, height: 100)
        )
    }

    @Test
    func disabled() {
        openSwiftUIAssertSnapshot(
            of: StyledTextFieldExample(givenName: "Maria", familyName: "Ruiz")
                .textFieldStyle(.roundedBorder)
                .disabled(true),
            size: .init(width: 320, height: 120)
        )
    }

    @Test(arguments: [.mini, .small, .regular, .large, .extraLarge] as [ControlSize])
    func controlSizes(size: ControlSize) {
        openSwiftUIAssertSnapshot(
            of: PromptTextFieldExample(username: "Maria")
                .textFieldStyle(.roundedBorder)
                .controlSize(size),
            size: .init(width: 320, height: 100),
            named: "\(size)"
        )
    }

    #if os(macOS)
    @Test(arguments: [Visibility.automatic, .visible, .hidden])
    func suggestionsMenuIndicator(visibility: Visibility) {
        openSwiftUIAssertSnapshot(
            of: TextInputSuggestionsExample(addressText: "The Fillmore")
                .menuIndicator(visibility),
            size: .init(width: 320, height: 80),
            named: "\(visibility)"
        )
    }
    #endif
}

// MARK: - TextFieldStyleCase

enum TextFieldStyleCase: String, CaseIterable, CustomStringConvertible {
    case automatic
    case plain
    case roundedBorder
    #if os(macOS)
    case squareBorder
    #endif

    var description: String { rawValue }
}

extension View {
    @ViewBuilder
    fileprivate func textFieldStyleCase(_ style: TextFieldStyleCase) -> some View {
        switch style {
        case .automatic: textFieldStyle(.automatic)
        case .plain: textFieldStyle(.plain)
        case .roundedBorder: textFieldStyle(.roundedBorder)
        #if os(macOS)
        case .squareBorder: textFieldStyle(.squareBorder)
        #endif
        }
    }
}
