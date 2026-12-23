//
//  TextInputCustomizations.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 358223D01E778F87FED5B25B5CFE864D (SwiftUI)

public import OpenSwiftUICore
#if os(iOS) || os(visionOS)
public import UIKit
#endif

#if os(iOS) || os(visionOS)

// MARK: - View + keyboardType

extension View {
    /// Sets the keyboard type for this view.
    ///
    /// Use `keyboardType(_:)` to specify the keyboard type to use for text
    /// entry. A number of different keyboard types are available to meet
    /// specialized input needs, such as entering email addresses or phone
    /// numbers.
    ///
    /// The example below presents a ``TextField`` to input an email address.
    /// Setting the text field's keyboard type to `.emailAddress` ensures the
    /// user can only enter correctly formatted email addresses.
    ///
    ///     TextField("someone@example.com", text: $emailAddress)
    ///         .keyboardType(.emailAddress)
    ///
    /// There are several different kinds of specialized keyboard types
    /// available though the
    /// [UIKeyboardType](https://developer.apple.com/documentation/uikit/uikeyboardtype) enumeration. To
    /// specify the default system keyboard type, use `.default`.
    ///
    /// ![A screenshot showing the use of a specialized keyboard type with a
    /// text field.](OpenSwiftUI-View-keyboardType)
    ///
    /// - Parameter type: One of the keyboard types defined in the
    /// [UIKeyboardType](https://developer.apple.com/documentation/uikit/uikeyboardtype) enumeration.
    @available(OpenSwiftUI_v1_0, *)
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    nonisolated public func keyboardType(_ type: UIKeyboardType) -> some View {
        environment(\.keyboardType, KeyboardType(type: type))
    }
}

// MARK: - KeyboardType

@_spi(Private)
@available(OpenSwiftUI_v3_0, *)
@available(macOS, unavailable)
public struct KeyboardType {
    var type: UIKeyboardType

    public static let none = KeyboardType(type: .default)

    public static let asciiCapable = KeyboardType(type: .asciiCapable)

    public static let numbersAndPunctuation = KeyboardType(type: .numbersAndPunctuation)

    public static let url = KeyboardType(type: .URL)

    public static let numberPad = KeyboardType(type: .numberPad)

    public static let phonePad = KeyboardType(type: .phonePad)

    public static let namePhonePad = KeyboardType(type: .namePhonePad)

    public static let emailAddress = KeyboardType(type: .emailAddress)

    public static let decimalPad = KeyboardType(type: .decimalPad)

    public static let webSearch = KeyboardType(type: .webSearch)

    public static let asciiCapableNumberPad = KeyboardType(type: .asciiCapableNumberPad)
}

@_spi(Private)
@available(*, unavailable)
extension KeyboardType: Sendable {}

@_spi(Private)
@available(OpenSwiftUI_v3_0, *)
@available(macOS, unavailable)
extension EnvironmentValues {
    public var keyboardType: KeyboardType {
        get { self[KeyboardTypeKey.self] }
        set { self[KeyboardTypeKey.self] = newValue }
    }
}

struct KeyboardTypeKey: EnvironmentKey {
    static let defaultValue: KeyboardType = .none
}

// MARK: - TextInputDictation

@_spi(Private)
@available(OpenSwiftUI_v5_0, *)
public struct TextInputDictation: Equatable {
    var isEnabled: Bool
    var forceSpelling: Bool
    var preferOnline: Bool

    public static let disabled = TextInputDictation(
        isEnabled: false,
        forceSpelling: false,
        preferOnline: false
    )

    public static func enabled(
        forceSpelling: Bool = false,
        preferOnline: Bool = false
    ) -> TextInputDictation {
        TextInputDictation(
            isEnabled: true,
            forceSpelling: forceSpelling,
            preferOnline: preferOnline
        )
    }

    fileprivate struct Key: EnvironmentKey {
        static let defaultValue: TextInputDictation? = nil
    }
}

@_spi(Private)
@available(*, unavailable)
extension TextInputDictation: Sendable {}

extension EnvironmentValues {
    var textInputDictation: TextInputDictation? {
        get { self[TextInputDictation.Key.self] }
        set { self[TextInputDictation.Key.self] = newValue }
    }
}

@_spi(Private)
@available(OpenSwiftUI_v5_0, *)
@available(macOS, unavailable)
extension View {
    nonisolated public func textInputDictation(_ dictation: TextInputDictation?) -> some View {
        transformEnvironment(\.textInputDictation) { value in
            if let dictation {
                value = dictation
            }
        }
    }
}

// MARK: - View + autocapitalization

extension View {
    /// Sets whether to apply auto-capitalization to this view.
    ///
    /// Use `autocapitalization(_:)` when you need to automatically capitalize
    /// words, sentences, or other text like proper nouns.
    ///
    /// In example below, as the user enters text each word is automatically
    /// capitalized:
    ///
    ///     TextField("Last, First", text: $fullName)
    ///         .autocapitalization(UITextAutocapitalizationType.words)
    ///
    /// The [UITextAutocapitalizationType](https://developer.apple.com/documentation/uikit/uitextautocapitalizationtype)
    /// enumeration defines the available capitalization modes. The default is
    /// [UITextAutocapitalizationType.sentences](https://developer.apple.com/documentation/uikit/uitextautocapitalizationtype/sentences).
    ///
    /// - Parameter style: One of the autocapitalization modes defined in the
    /// [UITextAutocapitalizationType](https://developer.apple.com/documentation/uikit/uitextautocapitalizationtype)
    /// enumeration.
    @available(OpenSwiftUI_v1_0, *)
    @available(iOS, deprecated: 100000.0, message: "use textInputAutocapitalization(_:)")
    @available(macOS, unavailable)
    @available(tvOS, deprecated: 100000.0, message: "use textInputAutocapitalization(_:)")
    @available(watchOS, unavailable)
    @available(visionOS, deprecated: 100000.0, message: "use textInputAutocapitalization(_:)")
    nonisolated public func autocapitalization(_ style: UITextAutocapitalizationType) -> some View {
        textInputAutocapitalization(TextInputAutocapitalization(style))
    }
}

// MARK: - TextInputAutocapitalization

@available(OpenSwiftUI_v3_0, *)
@available(macOS, unavailable)
@available(watchOS, unavailable)
extension TextInputAutocapitalization {
    /// Creates a new ``TextInputAutocapitalization`` struct from a
    /// `UITextAutocapitalizationType` enum.
    public init?(_ type: UITextAutocapitalizationType) {
        switch type {
        case .none: self = .never
        case .words: self = .words
        case .sentences: self = .sentences
        case .allCharacters: self = .characters
        @unknown default: return nil
        }
    }
}

@available(OpenSwiftUI_v3_0, *)
@available(macOS, unavailable)
extension View {
    /// Sets how often the shift key in the keyboard is automatically enabled.
    ///
    /// Use `textInputAutocapitalization(_:)` when you need to automatically
    /// capitalize words, sentences, or other text like proper nouns.
    ///
    /// In example below, as the user enters text the shift key is
    /// automatically enabled before every word:
    ///
    ///     TextField("Last, First", text: $fullName)
    ///         .textInputAutocapitalization(.words)
    ///
    /// The ``TextInputAutocapitalization`` struct defines the available
    /// autocapitalizing behavior. Providing `nil` to  this view modifier does
    /// not change the autocapitalization behavior. The default is
    /// ``TextInputAutocapitalization/sentences``.
    ///
    /// - Parameter autocapitalization: One of the capitalizing behaviors
    /// defined in the ``TextInputAutocapitalization`` struct or nil.
    nonisolated public func textInputAutocapitalization(
        _ autocapitalization: TextInputAutocapitalization?
    ) -> some View {
        transformEnvironment(\.textInputAutocapitalization) { value in
            if let autocapitalization {
                value = autocapitalization
            }
        }
    }
}

/// The kind of autocapitalization behavior applied during text input.
///
/// Pass an instance of `TextInputAutocapitalization` to the
/// ``View/textInputAutocapitalization(_:)`` view modifier.
@available(OpenSwiftUI_v3_0, *)
@available(macOS, unavailable)
public struct TextInputAutocapitalization: Sendable {
    enum Behavior: Hashable {
        case never
        case words
        case sentences
        case characters
    }

    var behavior: Behavior

    /// Defines an autocapitalizing behavior that will not capitalize anything.
    public static var never: TextInputAutocapitalization {
        TextInputAutocapitalization(behavior: .never)
    }

    /// Defines an autocapitalizing behavior that will capitalize the first
    /// letter of every word.
    public static var words: TextInputAutocapitalization {
        TextInputAutocapitalization(behavior: .words)
    }

    /// Defines an autocapitalizing behavior that will capitalize the first
    /// letter in every sentence.
    public static var sentences: TextInputAutocapitalization {
        TextInputAutocapitalization(behavior: .sentences)
    }

    /// Defines an autocapitalizing behavior that will capitalize every letter.
    public static var characters: TextInputAutocapitalization {
        TextInputAutocapitalization(behavior: .characters)
    }
}

extension EnvironmentValues {
    var textInputAutocapitalization: TextInputAutocapitalization {
        get { self[TextInputAutocapitalizationKey.self] }
        set { self[TextInputAutocapitalizationKey.self] = newValue }
    }
}

struct TextInputAutocapitalizationKey: EnvironmentKey {
    static let defaultValue: TextInputAutocapitalization = .sentences
}

#endif

// MARK: - View + Text Field Scrolling

extension View {
    @_spi(Private)
    @available(OpenSwiftUI_v3_4, *)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    nonisolated public func textFieldScrollingDisabled(_ scrollDisabled: Bool = true) -> some View {
        environment(\.textFieldIsScrollable, !scrollDisabled)
    }
}

// MARK: - TextFieldIsScrollableKey

private struct TextFieldIsScrollableKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var textFieldIsScrollable: Bool {
        get { self[TextFieldIsScrollableKey.self] }
        set { self[TextFieldIsScrollableKey.self] = newValue }
    }
}

#if os(macOS)

// MARK: - InputSourceLocales

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension View {
    nonisolated public func inputSourceLocales(_ locales: [String]) -> some View {
        environment(\.inputSourceLocales, locales)
    }
}

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension EnvironmentValues {
    public var inputSourceLocales: [String] {
        get { self[InputSourceLocalesKey.self] }
        set { self[InputSourceLocalesKey.self] = newValue }
    }
}

struct InputSourceLocalesKey: EnvironmentKey {
    static let defaultValue: [String] = []
}

#endif

// MARK: - SubmitsOnReturn

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
@available(OpenSwiftUI_iOS_v6_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension View {
    nonisolated public func submitsOnReturn(_ submitsOnReturn: Bool = true) -> some View {
        environment(\.submitsOnReturn, submitsOnReturn)
    }
}

extension EnvironmentValues {
    var submitsOnReturn: Bool {
        get { self[SubmitsOnReturnKey.self] }
        set { self[SubmitsOnReturnKey.self] = newValue }
    }
}

struct SubmitsOnReturnKey: EnvironmentKey {
    static let defaultValue = true
}
