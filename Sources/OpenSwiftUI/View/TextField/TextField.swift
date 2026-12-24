//
//  TextField.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: FDE91272B58F47F15B00F2D96F2F4BB9 (SwiftUI)

import Foundation
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - TextField

/// A control that displays an editable text interface.
///
/// You create a text field with a label and a binding to a value. If the
/// value is a string, the text field updates this value continuously as the
/// user types or otherwise edits the text in the field. For non-string types,
/// it updates the value when the user commits their edits, such as by pressing
/// the Return key.
///
/// The following example shows a text field to accept a username, and a
/// ``Text`` view below it that shadows the continuously updated value
/// of `username`. The ``Text`` view changes color as the user begins and ends
/// editing. When the user submits their completed entry to the text field,
/// the ``View/onSubmit(of:_:)`` modifier calls an internal `validate(name:)`
/// method.
///
///     @State private var username: String = ""
///     @FocusState private var emailFieldIsFocused: Bool = false
///
///     var body: some View {
///         TextField(
///             "User name (email address)",
///             text: $username
///         )
///         .focused($emailFieldIsFocused)
///         .onSubmit {
///             validate(name: username)
///         }
///         .textInputAutocapitalization(.never)
///         .disableAutocorrection(true)
///         .border(.secondary)
///
///         Text(username)
///             .foregroundColor(emailFieldIsFocused ? .red : .blue)
///     }
///
/// ![A text field showing the typed email mruiz2@icloud.com, with a text
/// view below it also showing this value.](OpenSwiftUI-TextField-echoText)
///
/// The bound value doesn't have to be a string. By using a
/// [FormatStyle](https://developer.apple.com/documentation/foundation/formatstyle),
/// you can bind the text field to a nonstring type, using the format style
/// to convert the typed text into an instance of the bound type. The following
/// example uses a
/// [PersonNameComponents.FormatStyle](https://developer.apple.com/documentation/foundation/personnamecomponents/formatstyle)
/// to convert the name typed in the text field to a
/// [PersonNameComponents](https://developer.apple.com/documentation/foundation/personnamecomponents)
/// instance. A ``Text`` view below the text field shows the debug description
/// string of this instance.
///
///     @State private var nameComponents = PersonNameComponents()
///
///     var body: some View {
///         TextField(
///             "Proper name",
///             value: $nameComponents,
///             format: .name(style: .medium)
///         )
///         .onSubmit {
///             validate(components: nameComponents)
///         }
///         .disableAutocorrection(true)
///         .border(.secondary)
///         Text(nameComponents.debugDescription)
///     }
///
/// ![A text field showing the typed name Maria Ruiz, with a text view below
///  it showing the string givenName:Maria
///  familyName:Ruiz.](OpenSwiftUI-TextField-nameComponents)
///
/// ### Text field prompts
///
/// You can set an explicit prompt on the text field to guide users on what
/// text they should provide. Each text field style determines where and
/// when the text field uses a prompt and label. For example, a form on macOS
/// always places the label at the leading edge of the field and
/// uses a prompt, when available, as placeholder text within the field itself.
/// In the same context on iOS, the text field uses either the prompt or label
/// as placeholder text, depending on whether the initializer provided a prompt.
///
/// The following example shows a ``Form`` with two text fields, each of which
/// provides a prompt to indicate that the field is required, and a view builder
/// to provide a label:
///
///     Form {
///         TextField(text: $username, prompt: Text("Required")) {
///             Text("Username")
///         }
///         SecureField(text: $password, prompt: Text("Required")) {
///             Text("Password")
///         }
///     }
///
/// ![A macOS form, showing two text fields, arranged vertically, with labels to
/// the side that say Username and Password, respectively. Inside each text
/// field, the prompt text says Required.](TextField-prompt-1)
///
/// ![An iOS form, showing two text fields, arranged vertically, with prompt
/// text that says Required.](TextField-prompt-2)
///
/// ### Styling text fields
///
/// OpenSwiftUI provides a default text field style that reflects an appearance and
/// behavior appropriate to the platform. The default style also takes the
/// current context into consideration, like whether the text field is in a
/// container that presents text fields with a special style. Beyond this, you
/// can customize the appearance and interaction of text fields using the
/// ``View/textFieldStyle(_:)`` modifier, passing in an instance of
/// ``TextFieldStyle``. The following example applies the
/// ``TextFieldStyle/roundedBorder`` style to both text fields within a ``VStack``.
///
///     @State private var givenName: String = ""
///     @State private var familyName: String = ""
///
///     var body: some View {
///         VStack {
///             TextField(
///                 "Given Name",
///                 text: $givenName
///             )
///             .disableAutocorrection(true)
///             TextField(
///                 "Family Name",
///                 text: $familyName
///             )
///             .disableAutocorrection(true)
///         }
///         .textFieldStyle(.roundedBorder)
///     }
///
/// ![Two vertically-stacked text fields, with the prompt text Given Name and
/// Family Name, both with rounded
/// borders.](OpenSwiftUI-TextField-roundedBorderStyle)
@available(OpenSwiftUI_v1_0, *)
nonisolated public struct TextField<Label>: View where Label: View {
    @Binding var text: String

    var isSecure: Bool

    var label: Label

    var axis: Axis

    var prompt: Text?

    @StateOrBinding var state: TextFieldState

    var selection: Binding<TextSelection?>?

    #if os(macOS)
    @OptionalViewAlias var suggestions: EnvironmentValues.TextInputSuggestions?

    let suggestionsViewAlias = SearchFieldConfiguration.Suggestions()
    #endif

    nonisolated init(
        initialState: TextFieldState,
        text: Binding<String>,
        isSecure: Bool = false,
        prompt: Text? = nil,
        axis: Axis = .horizontal,
        selection: Binding<TextSelection?>? = nil,
        @ViewBuilder label: () -> Label
    ) {
        self._text = text
        self.isSecure = isSecure
        self.label = label()
        self.axis = axis
        self.prompt = prompt
        self._state = .state(State(wrappedValue: initialState))
        self.selection = selection
    }

    nonisolated init<OtherLabel>(
        _ other: TextField<OtherLabel>
    ) where Label == _TextFieldStyleLabel, OtherLabel: View {
        self._text = other.$text
        self.isSecure = other.isSecure
        self.label = _TextFieldStyleLabel()
        self.axis = other.axis
        self.prompt = other.prompt
        self._state = .binding(
            other.$text
                .zip(with: other.$state)
                .projecting(TextFieldStateTextProjection())
        )
        self.selection = other.selection
    }

    nonisolated init<F>(
        _ value: Binding<F.FormatInput?>,
        format: F,
        prompt: Text?,
        @ViewBuilder label: () -> Label
    ) where F: ParseableFormatStyle, F.FormatOutput == String {
        let (state, text) = TextFieldFormattingUtilities.makeStateAndText(value: value, format: format)
        self.init(
            initialState: state,
            text: text,
            prompt: prompt,
            label: label
        )
    }

    nonisolated init<F>(
        _ value: Binding<F.FormatInput>,
        format: F,
        prompt: Text?,
        @ViewBuilder label: () -> Label
    ) where F: ParseableFormatStyle, F.FormatOutput == String {
        let (state, text) = TextFieldFormattingUtilities.makeStateAndText(value: value, format: format)
        self.init(
            initialState: state,
            text: text,
            prompt: prompt,
            label: label
        )
    }

    nonisolated init<V>(
        _ value: Binding<V>,
        formatter: Formatter,
        prompt: Text?,
        onEditingChanged: ((Bool) -> Void)?,
        onCommit: (() -> Void)?,
        @ViewBuilder label: () -> Label
    ) {
        let deprecatedActions: TextFieldState.DeprecatedActions? =
            if let onEditingChanged, let onCommit {
                TextFieldState.DeprecatedActions(editingChanged: onEditingChanged, commit: onCommit)
            } else {
                nil
            }
        let (state, text) = TextFieldFormattingUtilities.makeStateAndText(
            value: value,
            formatter: formatter,
            deprecatedActions: deprecatedActions
        )
        self.init(
            initialState: state,
            text: text,
            prompt: prompt,
            label: label
        )
    }

    @MainActor
    @preconcurrency
    public var body: some View {
        #if os(macOS)
        ResolvedTextFieldStyle(configuration: TextField<_TextFieldStyleLabel>(self))
            .viewAlias(_TextFieldStyleLabel.self) {
                label
            }
            .viewAlias(if: HasTextInputSuggestions.self, SearchFieldConfiguration.Suggestions.self) {
                suggestionsList(suggestions)
            }
            .modifier(ImplicitTypeSelectEquivalentModifier(value: text))
            .allowsWindowActivationEvents(true)
        #elseif os(iOS) || os(visionOS)
        ResolvedTextFieldStyle(configuration: TextField<_TextFieldStyleLabel>(self))
            .viewAlias(_TextFieldStyleLabel.self) {
                label
            }
            .input(ProvidesEditMenuInteraction.self)
        #else
        ResolvedTextFieldStyle(configuration: TextField<_TextFieldStyleLabel>(self))
            .viewAlias(_TextFieldStyleLabel.self) {
                label
            }
        #endif
    }

    #if os(macOS)
    @MainActor
    private func suggestionsList(
        _ suggestions: EnvironmentValues.TextInputSuggestions?
    ) -> some View {
        _UnaryViewAdaptor {
            if suggestions != nil {
                TextInputSuggestions(selection: $state.selection) {
                    suggestions
                        .modifier(OnChangeOfSuggestionsModifier(hasSuggestions: $state.hasSuggestions))
                }
                .hidden(!state.isPresentingSuggestions)
            }
        }
    }
    #endif
}

@available(*, unavailable)
extension TextField: Sendable {}

// MARK: - TextField + String + Axis

extension TextField where Label == Text {
    /// Creates a text field with a preferred axis and a text label generated
    /// from a localized title string.
    ///
    /// Specify a preferred axis in which the text field should scroll
    /// its content when it does not fit in the available space. Depending
    /// on the style of the field, this axis may not be respected.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the localized title of the text field,
    ///     describing its purpose.
    ///   - text: The text to display and edit.
    ///   - axis: The axis in which to scroll text when it doesn't fit
    ///     in the available space.
    @available(OpenSwiftUI_v4_0, *)
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        text: Binding<String>,
        axis: Axis
    ) {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: nil,
            axis: axis
        ) {
            Text(titleKey)
        }
    }

    /// Creates a text field with a preferred axis and a text label generated
    /// from a localized title string.
    ///
    /// Specify a preferred axis in which the text field should scroll
    /// its content when it does not fit in the available space. Depending
    /// on the style of the field, this axis may not be respected.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the localized title of the text field,
    ///     describing its purpose.
    ///   - text: The text to display and edit.
    ///   - prompt: A `Text` representing the prompt of the text field
    ///     which provides users with guidance on what to type into the text
    ///     field.
    ///   - axis: The axis in which to scroll text when it doesn't fit
    ///     in the available space.
    @available(OpenSwiftUI_v4_0, *)
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        text: Binding<String>,
        prompt: Text?,
        axis: Axis
    ) {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt,
            axis: axis
        ) {
            Text(titleKey)
        }
    }

    /// Creates a text field with a preferred axis and a text label generated
    /// from a title string.
    ///
    /// Specify a preferred axis in which the text field should scroll
    /// its content when it does not fit in the available space. Depending
    /// on the style of the field, this axis may not be respected.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// - Parameters:
    ///   - title: The title of the text view, describing its purpose.
    ///   - text: The text to display and edit.
    ///   - axis: The axis in which to scroll text when it doesn't fit
    ///     in the available space.
    @available(OpenSwiftUI_v4_0, *)
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        text: Binding<String>,
        axis: Axis
    ) where S: StringProtocol {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: nil,
            axis: axis
        ) {
            Text(title)
        }
    }

    /// Creates a text field with a text label generated from a title string.
    ///
    /// Specify a preferred axis in which the text field should scroll
    /// its content when it does not fit in the available space. Depending
    /// on the style of the field, this axis may not be respected.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// - Parameters:
    ///   - title: The title of the text view, describing its purpose.
    ///   - text: The text to display and edit.
    ///   - prompt: A `Text` representing the prompt of the text field
    ///     which provides users with guidance on what to type into the text
    ///     field.
    ///   - axis: The axis in which to scroll text when it doesn't fit
    ///     in the available space.
    @available(OpenSwiftUI_v4_0, *)
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        text: Binding<String>,
        prompt: Text?,
        axis: Axis
    ) where S: StringProtocol {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt,
            axis: axis
        ) {
            Text(title)
        }
    }
}

extension TextField {
    /// Creates a text field with a preferred axis and a prompt generated from
    /// a `Text`.
    ///
    /// Specify a preferred axis in which the text field should scroll
    /// its content when it does not fit in the available space. Depending
    /// on the style of the field, this axis may not be respected.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// - Parameters:
    ///   - text: The text to display and edit.
    ///   - prompt: A `Text` representing the prompt of the text field
    ///     which provides users with guidance on what to type into the text
    ///     field.
    ///   - axis: The axis in which to scroll text when it doesn't fit
    ///     in the available space.
    ///   - label: A view that describes the purpose of the text field.
    @available(OpenSwiftUI_v4_0, *)
    nonisolated public init(
        text: Binding<String>,
        prompt: Text? = nil,
        axis: Axis,
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt,
            axis: axis,
            label: label
        )
    }
}

// MARK: - TextField + String + Prompt

extension TextField where Label == Text {
    /// Creates a text field with a text label generated from a localized title
    /// string.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the localized title of the text field,
    ///     describing its purpose.
    ///   - text: The text to display and edit.
    ///   - prompt: A `Text` representing the prompt of the text field
    ///     which provides users with guidance on what to type into the text
    ///     field.
    @available(OpenSwiftUI_v3_0, *)
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        text: Binding<String>,
        prompt: Text?
    ) {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt
        ) {
            Text(titleKey)
        }
    }

    /// Creates a text field with a text label generated from a title string.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// - Parameters:
    ///   - title: The title of the text view, describing its purpose.
    ///   - text: The text to display and edit.
    ///   - prompt: A `Text` representing the prompt of the text field
    ///     which provides users with guidance on what to type into the text
    ///     field.
    @available(OpenSwiftUI_v3_0, *)
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        text: Binding<String>,
        prompt: Text?
    ) where S: StringProtocol {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt
        ) {
            Text(title)
        }
    }
}

extension TextField {
    /// Creates a text field with a prompt generated from a `Text`.
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// - Parameters:
    ///   - text: The text to display and edit.
    ///   - prompt: A `Text` representing the prompt of the text field
    ///     which provides users with guidance on what to type into the text
    ///     field.
    ///   - label: A view that describes the purpose of the text field.
    @available(OpenSwiftUI_v3_0, *)
    nonisolated public init(
        text: Binding<String>,
        prompt: Text? = nil,
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt,
            label: label
        )
    }
}

// MARK: - TextField + Selection

@available(OpenSwiftUI_v6_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension TextField where Label == Text {
    /// Creates a text field with a binding to the current selection and a text
    /// label generated from a localized title string.
    ///
    /// The following example shows a text field with a binding to the current selection:
    ///
    ///     @State private var message: String = ""
    ///     @State private var selection: TextSelection? = nil
    ///
    ///     var body: some View {
    ///         TextField(
    ///             "Message",
    ///             text: $message,
    ///             selection: $selection
    ///         )
    ///     }
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the localized title of the text field,
    ///     describing its purpose.
    ///   - text: The text to display and edit.
    ///   - selection: A ``Binding`` to the variable containing the selection.
    ///   - prompt: A `Text` representing the prompt of the text field
    ///     which provides users with guidance on what to type into the text
    ///     field. Defaults to `nil`.
    ///   - axis: The axis in which to scroll text when it doesn't fit
    ///     in the available space. Defaults to `nil`.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        text: Binding<String>,
        selection: Binding<TextSelection?>,
        prompt: Text? = nil,
        axis: Axis? = nil
    ) {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt,
            axis: axis ?? .horizontal,
            selection: selection
        ) {
            Text(titleKey)
        }
    }

    /// Creates a text field with a binding to the current selection and a text
    /// label generated from a title string.
    ///
    /// The following example shows a text field with a binding to the current selection:
    ///
    ///     @State private var message: String = ""
    ///     @State private var selection: TextSelection? = nil
    ///
    ///     var body: some View {
    ///         TextField(
    ///             "Message",
    ///             text: $message,
    ///             selection: $selection
    ///         )
    ///     }
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// - Parameters:
    ///   - title: The title of the text view, describing its purpose.
    ///   - selection: A ``Binding`` to the variable containing the selection.
    ///   - text: The text to display and edit.
    ///   - prompt: A `Text` representing the prompt of the text field
    ///     which provides users with guidance on what to type into the text
    ///     field. Defaults to `nil`.
    ///   - axis: The axis in which to scroll text when it doesn't fit
    ///     in the available space. Defaults to `nil`
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        text: Binding<String>,
        selection: Binding<TextSelection?>,
        prompt: Text? = nil,
        axis: Axis? = nil
    ) where S: StringProtocol {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt,
            axis: axis ?? .horizontal,
            selection: selection
        ) {
            Text(title)
        }
    }
}

@_spi(DoNotImport)
@available(OpenSwiftUI_v6_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension TextField {
    /// Creates a text field with a binding to the current selection and a prompt generated from a `Text`.
    ///
    /// The following example shows a text field with a binding to the current selection:
    ///
    ///     @State private var message: String = ""
    ///     @State private var selection: TextSelection? = nil
    ///
    ///     var body: some View {
    ///         TextField(text: $message, selection: $selection) {
    ///             Text("Message")
    ///         }
    ///     }
    ///
    /// Use the ``View/onSubmit(of:_:)`` modifier to invoke an action
    /// whenever the user submits this text field.
    ///
    /// - Parameters:
    ///   - text: The text to display and edit.
    ///   - selection: A ``Binding`` to the variable containing the selection.
    ///   - prompt: A `Text` representing the prompt of the text field
    ///     which provides users with guidance on what to type into the text
    ///     field. Defaults to `nil`.
    ///   - axis: The axis in which to scroll text when it doesn't fit
    ///     in the available space. Defaults to `nil`.
    ///   - label: A view that describes the purpose of the text field.
    nonisolated public init(
        text: Binding<String>,
        selection: Binding<TextSelection?>,
        prompt: Text? = nil,
        axis: Axis? = nil,
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt,
            axis: axis ?? .horizontal,
            selection: selection,
            label: label
        )
    }
}

// MARK: - TextField + String (v1)

extension TextField where Label == Text {
    /// Creates a text field with a text label generated from a localized title
    /// string.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the localized title of the text field,
    ///     describing its purpose.
    ///   - text: The text to display and edit.
    @available(OpenSwiftUI_v1_0, *)
    @_alwaysEmitIntoClient
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        text: Binding<String>
    ) {
        self.init(
            titleKey,
            text: text,
            onEditingChanged: { _ in },
            onCommit: {}
        )
    }

    /// Creates a text field with a text label generated from a title string.
    ///
    /// - Parameters:
    ///   - title: The title of the text view, describing its purpose.
    ///   - text: The text to display and edit.
    @available(OpenSwiftUI_v1_0, *)
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    nonisolated public init<S>(
        _ title: S,
        text: Binding<String>
    ) where S: StringProtocol {
        self.init(
            title,
            text: text,
            onEditingChanged: { _ in },
            onCommit: {}
        )
    }
}

// MARK: - TextField + Deprecated Selection

@_spi(DoNotImport)
@available(OpenSwiftUI_v6_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension TextField where Label == Text {
    @available(iOS, deprecated: 100000.0, message: "Use the variant with Binding<TextSelection?>.")
    @available(macOS, deprecated: 100000.0, message: "Use the variant with Binding<TextSelection?>.")
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        text: Binding<String>,
        selection: Binding<TextSelection>,
        prompt: Text? = nil,
        axis: Axis? = nil
    ) {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt,
            axis: axis ?? .horizontal,
            selection: nil
        ) {
            Text(titleKey)
        }
    }

    @available(iOS, deprecated: 100000.0, message: "Use the variant with Binding<TextSelection?>.")
    @available(macOS, deprecated: 100000.0, message: "Use the variant with Binding<TextSelection?>.")
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        text: Binding<String>,
        selection: Binding<TextSelection>,
        prompt: Text? = nil,
        axis: Axis? = nil
    ) where S: StringProtocol {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt,
            axis: axis ?? .horizontal,
            selection: nil
        ) {
            Text(title)
        }
    }
}

@_spi(DoNotImport)
@available(OpenSwiftUI_v6_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension TextField {
    @available(iOS, deprecated: 100000.0, message: "Use the variant with Binding<TextSelection?>.")
    @available(macOS, deprecated: 100000.0, message: "Use the variant with Binding<TextSelection?>.")
    nonisolated public init(
        text: Binding<String>,
        selection: Binding<TextSelection>,
        prompt: Text? = nil,
        axis: Axis? = nil,
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            initialState: TextFieldState(text: text),
            text: text,
            prompt: prompt,
            axis: axis ?? .horizontal,
            selection: nil,
            label: label
        )
    }
}

// MARK: - TextField + Deprecated Editing/Commit Actions

@available(OpenSwiftUI_v1_0, *)
extension TextField where Label == Text {
    /// Creates a text field with a text label generated from a localized title
    /// string.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the localized title of the text field,
    ///     describing its purpose.
    ///   - text: The text to display and edit.
    ///   - onEditingChanged: The action to perform when the user
    ///     begins editing `text` and after the user finishes editing `text`.
    ///     The closure receives a Boolean value that indicates the editing
    ///     status: `true` when the user begins editing, `false` when they
    ///     finish.
    ///   - onCommit: An action to perform when the user performs an action
    ///     (for example, when the user presses the Return key) while the text
    ///     field has focus.
    @available(iOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(macOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(tvOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(watchOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(visionOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        text: Binding<String>,
        onEditingChanged: @escaping (Bool) -> Void,
        onCommit: @escaping () -> Void
    ) {
        self.init(
            initialState: TextFieldState(
                text: text,
                deprecatedActions: TextFieldState.DeprecatedActions(
                    editingChanged: onEditingChanged,
                    commit: onCommit
                )
            ),
            text: text,
            prompt: nil
        ) {
            Text(titleKey)
        }
    }

    /// Creates a text field with a text label generated from a localized title
    /// string.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the localized title of the text field,
    ///     describing its purpose.
    ///   - text: The text to display and edit.
    ///   - onEditingChanged: The action to perform when the user
    ///     begins editing `text` and after the user finishes editing `text`.
    ///     The closure receives a Boolean value that indicates the editing
    ///     status: `true` when the user begins editing, `false` when they
    ///     finish.
    @available(iOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(macOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(tvOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(watchOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(visionOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @_alwaysEmitIntoClient
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        text: Binding<String>,
        onEditingChanged: @escaping (Bool) -> Void
    ) {
        self.init(
            titleKey,
            text: text,
            onEditingChanged: onEditingChanged,
            onCommit: {}
        )
    }

    /// Creates a text field with a text label generated from a localized title
    /// string.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the localized title of the text field,
    ///     describing its purpose.
    ///   - text: The text to display and edit.
    ///   - onCommit: An action to perform when the user performs an action
    ///     (for example, when the user presses the Return key) while the text
    ///     field has focus.
    @available(iOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(macOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(tvOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(watchOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(visionOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @_alwaysEmitIntoClient
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        text: Binding<String>,
        onCommit: @escaping () -> Void
    ) {
        self.init(
            titleKey,
            text: text,
            onEditingChanged: { _ in },
            onCommit: onCommit
        )
    }

    /// Creates a text field with a text label generated from a title string.
    ///
    /// - Parameters:
    ///   - title: The title of the text view, describing its purpose.
    ///   - text: The text to display and edit.
    ///   - onEditingChanged: The action to perform when the user
    ///     begins editing `text` and after the user finishes editing `text`.
    ///     The closure receives a Boolean value that indicates the editing
    ///     status: `true` when the user begins editing, `false` when they
    ///     finish.
    ///   - onCommit: An action to perform when the user performs an action
    ///     (for example, when the user presses the Return key) while the text
    ///     field has focus.
    @available(iOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(macOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(tvOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(watchOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(visionOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        text: Binding<String>,
        onEditingChanged: @escaping (Bool) -> Void,
        onCommit: @escaping () -> Void
    ) where S: StringProtocol {
        self.init(
            initialState: TextFieldState(
                text: text,
                deprecatedActions: TextFieldState.DeprecatedActions(
                    editingChanged: onEditingChanged,
                    commit: onCommit
                )
            ),
            text: text,
            prompt: nil
        ) {
            Text(title)
        }
    }

    /// Creates a text field with a text label generated from a title string.
    ///
    /// - Parameters:
    ///   - title: The title of the text view, describing its purpose.
    ///   - text: The text to display and edit.
    ///   - onEditingChanged: The action to perform when the user
    ///     begins editing `text` and after the user finishes editing `text`.
    ///     The closure receives a Boolean value that indicates the editing
    ///     status: `true` when the user begins editing, `false` when they
    ///     finish.
    @available(iOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(macOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(tvOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(watchOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(visionOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    nonisolated public init<S>(
        _ title: S,
        text: Binding<String>,
        onEditingChanged: @escaping (Bool) -> Void
    ) where S: StringProtocol {
        self.init(
            title,
            text: text,
            onEditingChanged: onEditingChanged,
            onCommit: {}
        )
    }

    /// Creates a text field with a text label generated from a title string.
    ///
    /// - Parameters:
    ///   - title: The title of the text view, describing its purpose.
    ///   - text: The text to display and edit.
    ///   - onCommit: An action to perform when the user performs an action
    ///     (for example, when the user presses the Return key) while the text
    ///     field has focus.
    @available(iOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(macOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(tvOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(watchOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @available(visionOS, deprecated: 100000.0, message: "Renamed TextField.init(_:text:onEditingChanged:). Use View.onSubmit(of:_:) for functionality previously provided by the onCommit parameter. Use FocusState<T> and View.focused(_:equals:) for functionality previously provided by the onEditingChanged parameter.")
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    nonisolated public init<S>(
        _ title: S,
        text: Binding<String>,
        onCommit: @escaping () -> Void
    ) where S: StringProtocol {
        self.init(
            title,
            text: text,
            onEditingChanged: { _ in },
            onCommit: onCommit
        )
    }
}

// MARK: - TextFieldState

struct TextFieldState {
    struct FormatActions {
        var validate: (String) -> Bool
        var finalize: (String) -> String?
    }

    struct DeprecatedActions {
        var editingChanged: (Bool) -> Void
        var commit: () -> Void
    }

    var displayText: String
    var formatActions: FormatActions?
    var deprecatedActions: DeprecatedActions?
    var shouldOverrideValidation: Bool = false
    var selection: ViewIdentity?
    var hasSuggestions: Bool?
    var isPresentingSuggestions: Bool = false
    var isEditing: Bool = false

    init(
        text: Binding<String>,
        formatActions: FormatActions? = nil,
        deprecatedActions: DeprecatedActions? = nil
    ) {
        self.displayText = text.wrappedValue
        self.formatActions = formatActions
        self.deprecatedActions = deprecatedActions
    }

    mutating func endEditing() {
        shouldOverrideValidation = !isLinkedOnOrAfter(.v3)
        if let finalized = formatActions?.finalize(displayText) {
            displayText = finalized
        }
        deprecatedActions?.editingChanged(false)
        isPresentingSuggestions = false
        isEditing = false
    }

    mutating func submit() {
        shouldOverrideValidation = !isLinkedOnOrAfter(.v3)
        if let finalized = formatActions?.finalize(displayText) {
            displayText = finalized
        }
        deprecatedActions?.commit()
    }
}

// MARK: - TextFieldStateTextProjection

struct TextFieldStateTextProjection: Projection {
    func get(base: (String, TextFieldState)) -> TextFieldState {
        var state = base.1
        if base.0 != state.displayText {
            state.displayText = base.0
        }
        return state
    }

    func set(base: inout (String, TextFieldState), newValue: TextFieldState) {
        if newValue.formatActions?.validate(newValue.displayText) ?? true || newValue.shouldOverrideValidation {
            base.0 = newValue.displayText
        }
        base.1 = newValue
    }
}

// MARK: - TextFieldFormattingUtilities

enum TextFieldFormattingUtilities {
    static func makeStateAndText<F>(
        value: Binding<F.FormatInput?>,
        format: F
    ) -> (TextFieldState, Binding<String>) where F: ParseableFormatStyle, F.FormatOutput == String {
        let text = value.projecting(OptionalFormatInputToString(format: format))
        let actions = TextFieldState.FormatActions(
            validate: { _ in true },
            finalize: { input in
                guard let parsed = try? format.parseStrategy.parse(input) else {
                    return ""
                }
                return format.format(parsed)
            }
        )
        return (TextFieldState(text: text, formatActions: actions), text)
    }

    static func makeStateAndText<F>(
        value: Binding<F.FormatInput>,
        format: F
    ) -> (TextFieldState, Binding<String>) where F: ParseableFormatStyle, F.FormatOutput == String {
        let text = value.projecting(FormatInputToString(format: format))
        let actions = TextFieldState.FormatActions(
            validate: { input in
                (try? format.parseStrategy.parse(input)) != nil
            },
            finalize: { input in
                if let parsed = try? format.parseStrategy.parse(input) {
                    return format.format(parsed)
                }
                return format.format(value.wrappedValue)
            }
        )
        return (TextFieldState(text: text, formatActions: actions), text)
    }

    static func makeStateAndText<V>(
        value: Binding<V>,
        formatter: Formatter,
        deprecatedActions: TextFieldState.DeprecatedActions?
    ) -> (TextFieldState, Binding<String>) {
        let text = value.projecting(AnyToFormattedString<V>(formatter))
        let actions = TextFieldState.FormatActions(
            validate: { _ in isLinkedOnOrAfter(.v3) },
            finalize: { input in
                var current = value.wrappedValue
                AnyToFormattedString<V>.applyFormatting(to: &current, string: input, formatter: formatter)
                return formatter.string(for: current)
            }
        )
        return (TextFieldState(text: text, formatActions: actions, deprecatedActions: deprecatedActions), text)
    }
}
