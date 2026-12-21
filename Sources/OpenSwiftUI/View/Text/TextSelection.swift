//
//  TextSelection.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 9576BA52EBB0A23B857337740A747798 (SwiftUI)

public import OpenSwiftUICore

// MARK: - TextSelection

/// Represents a selection of text.
///
/// A selection is either an insertion point (e.g. a cursor in the text), a
/// selection over a range of text or on macOS, multiple selections.
///
/// This is frequently used to represent selection of text in a `TextField` or
/// `TextEditor`. The following example shows a text editor that leverages
/// text selection to offer live suggestions based on the current selection.
///
///     struct SuggestionTextEditor: View {
///         @State var text: String = ""
///         @State var selection: TextSelection? = nil
///
///         var body: some View {
///             VStack {
///                 TextEditor(text: $text, selection: $selection)
///                 // A helper view that offers live suggestions based on selection.
///                 SuggestionsView(
///                     substrings: getSubstrings(text: text, indices: selection?.indices))
///             }
///         }
///
///         private func getSubstrings(
///             text: String, indices: TextSelection.Indices?
///         ) -> [Substring] {
///             // Resolve substrings representing the current selection...
///         }
///     }
///
///     struct SuggestionsView: View { ... }
///
/// You can also use the ``View/textSelectionAffinity(_:)`` modifier to specify
/// a selection affinity on the given hierarchy:
///
///     struct SuggestionTextEditor: View {
///         @State var text: String = ""
///         @State var selection: TextSelection? = nil
///
///         var body: some View {
///             VStack {
///                 TextEditor(text: $text, selection: $selection)
///                 // A helper view that offers live suggestions based on selection.
///                 SuggestionsView(
///                     substrings: getSubstrings(text: text, indices: selection?.indices))
///             }
///             .textSelectionAffinity(.upstream)
///         }
///
///         private func getSubstrings(
///             text: String, indices: TextSelection.Indices?
///         ) -> [Substring] {
///             // Resolve substrings representing the current selection...
///         }
///     }
///
///     struct SuggestionsView: View { ... }
@available(OpenSwiftUI_v6_0, *)
public struct TextSelection: Equatable, Hashable {
    /// The indices of the current selection.
    public enum Indices: Equatable, Hashable {
        /// The range of the single selection. This may also an represent
        /// insertion points if `range.lowerBound == range.upperBound`.
        case selection(Range<String.Index>)

        /// The range-set of the selections.
        case multiSelection(RangeSet<String.Index>)
    }

    /// Return the current text selection indices.
    public var indices: TextSelection.Indices

    /// Return the selection affinity of the selection.
    public internal(set) var affinity: TextSelectionAffinity

    /// Create a single selection with a given range.
    ///
    /// - Parameters:
    ///   - range: A range of `String.Index` representing the selection.
    public init(range: Range<String.Index>) {
        self.indices = .selection(range)
        self.affinity = .automatic
    }

    /// Create multiple selections with a given range-set.
    ///
    /// - Parameters:
    ///   - ranges: A range-set of `String.Index` representing the selection.
    public init(ranges: RangeSet<String.Index>) {
        self.indices = .multiSelection(ranges)
        self.affinity = .automatic
    }

    /// Create a selection at a given insertion point.
    ///
    /// - Parameters:
    ///   - insertionPoint: A`String.Index` representing the insertion point.
    public init(insertionPoint: String.Index) {
        self.indices = .selection(insertionPoint ..< insertionPoint)
        self.affinity = .automatic
    }

    /// Return `true` if the selection is an insertion point.
    ///
    /// An insertion point effectively represents a range that contains no
    /// characters, indicating a location in the string. This location refers
    /// to the point in the text where new characters will be inserted.
    /// In other words, it represents cases when the start and end index are equal.
    public var isInsertion: Bool {
        switch indices {
        case let .selection(range):
            range.isEmpty
        case .multiSelection:
            false
        }
    }

    var range: Range<String.Index>? {
        switch indices {
        case let .selection(range):
            range
        case let .multiSelection(ranges):
            ranges.ranges.last
        }
    }
}

@available(*, unavailable)
extension TextSelection: Sendable {}

@available(*, unavailable)
extension TextSelection.Indices: Sendable {}

// MARK: - View + textSelectionAffinity

@available(OpenSwiftUI_v6_0, *)
extension View {
    /// Sets the direction of a selection or cursor relative to a text character.
    ///
    /// Use this modifier when you need to handle line breaks in a specific way,
    /// alter cursor movement or deal with bidirectional text (text that
    /// contains both LTR and RTL scripts, like English and Arabic combined).
    ///
    /// Selection affinity also determines whether, for example, the insertion
    /// point appears after the last character on a line or before the first
    /// character on the following line in cases where text wraps across line boundaries.
    ///
    /// Given the scenario `hello|مرحبا`, where `|` represents the cursor & `مرحبا`
    /// represents "hello" in Arabic, the ambiguity arises because:
    ///
    /// - If the cursor is associated with the end of the English word, it would be
    ///   as if you're continuing to type in English (LTR).
    /// - If the cursor is associated with the beginning of the Arabic word, it would
    ///   also be as if you're continuing to type in Arabic (RTL).
    ///
    /// This modifier helps resolve this ambiguity by determining the
    /// direction or association of the cursor relative to the surrounding text.
    ///
    /// The following example shows how you would specify a specific selection
    /// affinity on the given hierarchy:
    ///
    ///     struct SuggestionTextEditor: View {
    ///         @State var text: String = ""
    ///         @State var selection: TextSelection? = nil
    ///
    ///         var body: some View {
    ///             VStack {
    ///                 TextEditor(text: $text, selection: $selection)
    ///                 // A helper view that offers live suggestions based on selection.
    ///                 SuggestionsView(
    ///                     substrings: getSubstrings(text: text, indices: selection?.indices))
    ///             }
    ///             .textSelectionAffinity(.upstream)
    ///         }
    ///
    ///         private func getSubstrings(
    ///             text: String, indices: TextSelection.Indices?
    ///         ) -> [Substring] {
    ///             // Resolve substrings representing the current selection...
    ///         }
    ///     }
    ///
    ///     struct SuggestionsView: View { ... }
    ///
    /// - Parameter affinity: The text selection affinity strategy to apply.
    ///
    /// - Returns: A view that uses the specified selection affinity strategy.
    nonisolated public func textSelectionAffinity(_ affinity: TextSelectionAffinity) -> some View {
        environment(\.textSelectionAffinity, affinity)
    }
}

// MARK: - TextSelectionAffinity

/// A representation of the direction or association of a selection or cursor
/// relative to a text character. This concept becomes much more prominent
/// when dealing with bidirectional text (text that contains both LTR and RTL
/// scripts, like English and Arabic combined).
///
/// This type also determines whether, for example, the insertion point appears
/// after the last character on a line or before the first character on the
/// following line in cases where text wraps across line boundaries.
///
/// Given the scenario `hello|مرحبا`, where `|` represents the cursor & `مرحبا`
/// represents "hello" in Arabic, the ambiguity arises because:
///
/// - If the cursor is associated with the end of the English word, it would be
///   as if you're continuing to type in English (LTR).
/// - If the cursor is associated with the beginning of the Arabic word, it would
///   also be as if you're continuing to type in Arabic (RTL).
///
/// `TextSelectionAffinity` helps resolve this ambiguity by determining the
/// direction or association of the cursor relative to the surrounding text.
///
/// You can configure the selection affinity on a given hierarchy by using the
/// ``View/textSelectionAffinity(_:)`` modifier:
///
///     struct SuggestionTextEditor: View {
///         @State var text: String = ""
///         @State var selection: TextSelection? = nil
///
///         var body: some View {
///             VStack {
///                 TextEditor(text: $text, selection: $selection)
///                 // A helper view that offers live suggestions based on selection.
///                 SuggestionsView(
///                     substrings: getSubstrings(text: text, indices: selection?.indices))
///             }
///             .textSelectionAffinity(.upstream)
///         }
///
///         private func getSubstrings(
///             text: String, indices: TextSelection.Indices?
///         ) -> [Substring] {
///             // Resolve substrings representing the current selection...
///         }
///     }
///
///     struct SuggestionsView: View { ... }
@available(OpenSwiftUI_v6_0, *)
public enum TextSelectionAffinity: Equatable, Hashable {
    /// A selection affinity determined by the framework based on the
    /// current context.
    case automatic

    /// An upstream selection affinity. In this case, the cursor is associated
    /// with the character immediately before it.
    ///
    /// In the context of our example  `hello|مرحبا`, with an upstream affinity,
    /// the cursor would be associated with the "o" from "hello". If you were
    /// to type in English, the characters would continue to be added after the "o" in "hello".
    case upstream

    /// An downstream selection affinity. In this case, the cursor is associated
    /// with the character immediately after it.
    ///
    /// In the context of our example `hello|مرحبا`, with a downstream affinity,
    /// the cursor would be associated with the first character of "مرحبا".
    /// If you were to type in Arabic, the characters would be added before the "م"
    /// in "مرحبا", since Arabic is written right-to-left.
    case downstream
}

@available(*, unavailable)
extension TextSelectionAffinity: Sendable {}

// MARK: - EnvironmentValues + textSelectionAffinity

@available(OpenSwiftUI_v6_0, *)
extension EnvironmentValues {
    private struct TextSelectionAffinityKey: EnvironmentKey {
        static let defaultValue: TextSelectionAffinity = .automatic
    }

    /// A representation of the direction or association of a selection or cursor
    /// relative to a text character. This concept becomes much more prominent
    /// when dealing with bidirectional text (text that contains both LTR and RTL
    /// scripts, like English and Arabic combined).
    ///
    /// You can configure the selection affinity on a given hierarchy by using
    /// the ``View/textSelectionAffinity(_:)`` modifier.
    public var textSelectionAffinity: TextSelectionAffinity {
        get { self[TextSelectionAffinityKey.self] }
        set { self[TextSelectionAffinityKey.self] = newValue }
    }
}
