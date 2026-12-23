//
//  TextInputSuggestions.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by List and TextInputSuggestionsListStyle)
//  ID: 5D3A7576E00F3309999F70325D6ACFD5 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - View + textInputSuggestions

@available(OpenSwiftUI_v6_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(visionOS, unavailable)
@available(watchOS, unavailable)
extension View {
    /// Configures the text input suggestions for this view.
    ///
    /// You can suggest text completions during a text input operation by
    /// providing a collection of view to this modifier. The interface presents
    /// the suggestion views as a list of choices when someone activates the
    /// text editing interface.
    ///
    /// Associate a string with each suggestion view by adding the
    /// ``View/textInputCompletion(_:)`` modifier to the view.
    ///
    /// Use `Label` to get platform-standard visual representations of
    /// suggestion text accompanied with images, and `Section` for labelled
    /// sections of results.
    ///
    /// For example, you can suggest addresses by displaying the venue name, and
    /// provide the corresponding address as a text completion in each case:
    ///
    ///     TextField("Location", text: $addressText)
    ///         .textInputSuggestions {
    ///             Text("The Fillmore")
    ///                 .textInputCompletion("1805 Geary Blvd, San Francisco")
    ///             Text("The Catalyst")
    ///                 .textInputCompletion("1011 Pacific Ave, Santa Cruz")
    ///             Text("Rio Theatre")
    ///                 .textInputCompletion("1205 Soquel Ave, Santa Cruz")
    ///         }
    ///
    /// When someone chooses a suggestion, OpenSwiftUI replaces the text in the
    /// text field with the text completion string. If you omit the text
    /// completion modifier for a particular suggestion view, OpenSwiftUI displays
    /// the suggestion, but the suggestion view doesn’t react to taps or clicks.
    ///
    /// You can update the suggestions that you provide as conditions change.
    ///
    /// For example, you can specify an array of suggestions that you store
    /// in a model:
    ///
    ///     TextField("Location", text: $addressText)
    ///         .textInputSuggestions {
    ///             ForEach(model.suggestedVenues) { venue in
    ///                 Label(venue.name, image: venue.image)
    ///                     .textInputCompletion(venue.address)
    ///             }
    ///         }
    ///
    /// If the model’s `suggestedVenues` begins as an empty array, the interface
    /// doesn’t display any suggestions to start. You can then provide logic
    /// that updates the array based on some condition. For example, you might
    /// update the completions based on the current text. Note that certain
    /// events or actions, like when someone moves a macOS window, might dismiss
    /// the suggestion view.
    ///
    /// - Parameters:
    ///   - suggestions: A view builder that produces content that
    ///     populates a list of suggestions.
    nonisolated public func textInputSuggestions<S>(
        @ViewBuilder _ suggestions: () -> S
    ) -> some View where S: View {
        textInputSuggestions(isEnabled: true, suggestions)
    }

    /// Configures the text input suggestions for this view.
    ///
    /// You can suggest text completions during a text input operation by
    /// providing data to this modifier. The interface presents the suggestion
    /// views as a list of choices when someone activates the text editing
    /// interface.
    ///
    /// Associate a string with each suggestion view by adding the
    /// ``View/textInputCompletion(_:)`` modifier to the view.
    ///
    /// Use `Label` to get platform-standard visual representations of
    /// suggestion text accompanied with images, and `Section` for labelled
    /// sections of results.
    ///
    /// - Parameters:
    ///   - data: The data that is used to create views dynamically.
    ///   - id: The key path to the provided data's identifier.
    ///   - content: The view builder that creates views dynamically.
    nonisolated public func textInputSuggestions<Data, ID, Content>(
        _ data: Data,
        id: KeyPath<Data.Element, ID>,
        @ViewBuilder content: @escaping (Data.Element) -> Content
    ) -> some View where Data: RandomAccessCollection, ID: Hashable, Content: View {
        textInputSuggestions(isEnabled: !data.isEmpty) {
            ForEach(data, id: id, content: content)
        }
    }

    /// Configures the text input suggestions for this view.
    ///
    /// You can suggest text completions during a text input operation by
    /// providing data to this modifier. The interface presents the suggestion
    /// views as a list of choices when someone activates the text editing
    /// interface.
    ///
    /// Associate a string with each suggestion view by adding the
    /// ``View/textInputCompletion(_:)`` modifier to the view.
    ///
    /// Use `Label` to get platform-standard visual representations of
    /// suggestion text accompanied with images, and `Section` for labelled
    /// sections of results.
    ///
    /// - Parameters:
    ///   - data: The data that is used to create views dynamically.
    ///   - content: The view builder that creates views dynamically.
    nonisolated public func textInputSuggestions<Data, Content>(
        _ data: Data,
        @ViewBuilder content: @escaping (Data.Element) -> Content
    ) -> some View where Data: RandomAccessCollection, Content: View, Data.Element: Identifiable {
        textInputSuggestions(data, id: \.id, content: content)
    }
}

extension View {
    nonisolated func textInputSuggestions<S>(
        isEnabled: Bool,
        @ViewBuilder _ suggestions: () -> S
    ) -> some View where S: View {
        modifier(TextInputSuggestionsModifier(isEnabled: isEnabled, suggestions: suggestions()))
    }
}

// MARK: - TextInputSuggestionsModifier

struct TextInputSuggestionsModifier<S>: ViewModifier where S: View {
    var isEnabled: Bool
    var suggestions: S

    nonisolated init(isEnabled: Bool, suggestions: S) {
        self.isEnabled = isEnabled
        self.suggestions = suggestions
    }

    func body(content: Content) -> some View {
        content
            .viewAlias(EnvironmentValues.TextInputSuggestions.self) {
                isEnabled ? suggestions : nil
            }
            .input(HasTextInputSuggestions.self)
    }
}

// MARK: - OnChangeOfSuggestionsModifier

struct OnChangeOfSuggestionsModifier: ViewModifier, PrimitiveViewModifier {
    @Binding var hasSuggestions: Bool?

    nonisolated init(hasSuggestions: Binding<Bool?>) {
        self._hasSuggestions = hasSuggestions
    }

    nonisolated static func _makeView(
        modifier: _GraphValue<OnChangeOfSuggestionsModifier>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        body(_Graph(), inputs)
    }

    nonisolated static func _makeViewList(
        modifier: _GraphValue<OnChangeOfSuggestionsModifier>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        var inputs = inputs
        inputs.base.pushStyleContext(.textInputSuggestions)
        let outputs = body(_Graph(), inputs)
        let updater = Attribute(
            UpdateBinding(
                modifier: modifier.value,
                list: outputs.makeAttribute(inputs: inputs),
                phase: inputs.base.phase
            )
        )
        updater.flags = .transactional
        return outputs
    }

    private struct UpdateBinding: StatefulRule {
        @Attribute var modifier: OnChangeOfSuggestionsModifier
        @Attribute var list: any ViewList
        @Attribute var phase: _GraphInputs.Phase
        var lastIsEmpty: Bool? = nil
        var lastResetSeed: UInt32 = 0
        var cycleDetector = UpdateCycleDetector()

        typealias Value = Void

        mutating func updateValue() {
            if phase.resetSeed != lastResetSeed {
                lastResetSeed = phase.resetSeed
                cycleDetector.reset()
            }
            let isEmpty = list.isEmpty
            defer {
                lastIsEmpty = isEmpty
            }
            guard !hasValue || lastIsEmpty != isEmpty else {
                return
            }
            if cycleDetector.dispatch(label: "Suggestions Count") {
                let binding = Graph.withoutUpdate {
                    modifier.$hasSuggestions
                }
                Update.enqueueAction(reason: nil) {
                    if binding.wrappedValue != !isEmpty {
                        binding.wrappedValue = !isEmpty
                    }
                }
            }
        }
    }
}

// MARK: - EnvironmentValues.TextInputSuggestions

extension EnvironmentValues {
    nonisolated struct TextInputSuggestions: ViewAlias {
        nonisolated init() {}
    }

    private struct InputTextKey: EnvironmentKey {
        static let defaultValue: Binding<String>? = nil
    }

    var inputText: Binding<String>? {
        get { self[InputTextKey.self] }
        set { self[InputTextKey.self] = newValue }
    }
}

// MARK: - TextInputSuggestions

struct TextInputSuggestions<Content>: View where Content: View {
    @Binding var selection: ViewIdentity?
    var content: Content

    nonisolated init(
        selection: Binding<ViewIdentity?>,
        @ViewBuilder content: () -> Content
    ) {
        self._selection = selection
        self.content = content()
    }

    var body: some View {
        // TODO: List, TransformListStackBehavior, TextInputSuggestionsListStyle.
        #if os(macOS)
        content
            .environment(\.effectiveFormStyle, nil)
            .styleContext(.textInputSuggestions)
        #else
        content
            .styleContext(.textInputSuggestions)
        #endif
    }
}

// MARK: - HasTextInputSuggestions

struct HasTextInputSuggestions: ViewInputBoolFlag {}
