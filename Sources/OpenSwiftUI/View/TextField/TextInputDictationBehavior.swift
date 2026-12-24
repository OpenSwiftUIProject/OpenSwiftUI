//
//  TextInputDictationBehavior.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

// MARK: - TextInputDictationBehavior

/// A behavior that determines whether a search field offers dictation, and
/// what starts it.
///
/// Pass a value of this type to the ``View/searchDictationBehavior(_:)``
/// modifier. Search fields use ``automatic`` unless you choose otherwise.
///
/// The following example keeps the dictation microphone in the search field,
/// but waits for someone to select it before listening:
///
///     NavigationStack {
///         RecipeList(matching: query)
///     }
///     .searchable(text: $query)
///     .searchDictationBehavior(.inline(activation: .onSelect))
///
/// On visionOS you can remove the microphone from the field entirely with
/// ``preventDictation``.
@available(OpenSwiftUI_v5_0, *)
@available(macOS, unavailable)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
public struct TextInputDictationBehavior: Equatable, Sendable {
    enum Storage: Equatable {
        case inline(TextInputDictationActivation)
        case automatic
        case preventDictation
    }

    var storage: Storage

    /// A platform-appropriate default text input dictation behavior.
    ///
    /// The automatic behavior uses a ``TextInputDictationActivation`` value of
    /// ``TextInputDictationActivation/onLook`` for visionOS apps and
    /// ``TextInputDictationActivation/onSelect`` for iOS apps.
    public static let automatic = TextInputDictationBehavior(storage: .automatic)

    /// Adds a dictation microphone in the search bar.
    public static func inline(
        activation: TextInputDictationActivation
    ) -> TextInputDictationBehavior {
        TextInputDictationBehavior(storage: .inline(activation))
    }
}

// Keep availability on the extension so Swift does not stub the initializer on visionOS.
@available(OpenSwiftUI_v5_1, *)
@available(iOS, unavailable)
@available(macOS, unavailable)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
extension TextInputDictationBehavior {
    /// Prevents the search bar from having a dictation microphone.
    public static let preventDictation = TextInputDictationBehavior(storage: .preventDictation)
}

// MARK: - TextInputDictationActivation

/// A configuration that determines what starts dictation in a search field.
///
/// Pass a value of this type to
/// ``TextInputDictationBehavior/inline(activation:)`` when you want to keep the
/// dictation microphone in a search field but choose how someone begins
/// speaking:
///
///     NavigationStack {
///         RecipeList(matching: query)
///     }
///     .searchable(text: $query)
///     .searchDictationBehavior(.inline(activation: .onLook))
///
/// On visionOS, ``onLook`` starts dictation as soon as someone looks at the
/// field. Choose ``onSelect`` instead when speaking early would be disruptive.
@available(OpenSwiftUI_v5_0, *)
@available(macOS, unavailable)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
public struct TextInputDictationActivation: Equatable, Sendable {
    enum Role: Hashable {
        case onSelect
        case onLook
    }

    var role: Role

    /// A configuration that activates dictation when someone selects the
    /// microphone.
    public static let onSelect = TextInputDictationActivation(role: .onSelect)

    /// A configuration that activates dictation when someone selects the
    /// microphone or looks at the entry field.
    public static let onLook = TextInputDictationActivation(role: .onLook)
}
