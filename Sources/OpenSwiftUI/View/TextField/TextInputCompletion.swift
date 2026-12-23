//
//  TextInputCompletion.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by DismissSearchAccessoryAction and AnyToken)

@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - View + textInputCompletion

@available(OpenSwiftUI_v6_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(visionOS, unavailable)
@available(watchOS, unavailable)
extension View {
    /// Associates a fully formed string with the value of this view when used
    /// as a text input suggestion
    ///
    /// Use this method to associate a fully formed string with a view that is
    /// within a text input suggestion list context. The system uses this value
    /// when the view is selected to replace the partial text being currently
    /// edited of the associated text field.
    ///
    ///     TextField("Location", text: $addressText)
    ///         .textInputSuggestions(isEnabled: true) {
    ///             Text("The Fillmore")
    ///                 .textInputCompletion("1805 Geary Blvd, San Francisco")
    ///             Text("The Catalyst")
    ///                 .textInputCompletion("1011 Pacific Ave, Santa Cruz")
    ///             Text("Rio Theatre")
    ///                 .textInputCompletion("1205 Soquel Ave, Santa Cruz")
    ///         }
    ///
    /// - Parameters:
    ///   - completion: A string to use as the view’s completion.
    nonisolated public func textInputCompletion(_ completion: String) -> some View {
        TextInputSuggestionCompletion(kind: .text(completion)) {
            self
        }
    }
}

// MARK: - TextInputSuggestionCompletion

struct TextInputSuggestionCompletion<Label>: View where Label: View {
    var kind: TextInputSuggestionCompletionKind
    var label: Label
    @Environment(\.inputText) private var inputText

    nonisolated init(
        kind: TextInputSuggestionCompletionKind,
        @ViewBuilder label: () -> Label
    ) {
        self.kind = kind
        self.label = label()
    }

    var body: some View {
        Button {
            switch kind {
            case let .text(text):
                inputText?.wrappedValue = text
            }
        } label: {
            label
        }
        .buttonStyle(TextInputCompletionButtonStyle(kind: kind))
        .disabled(inputText == nil)
    }
}

// MARK: - TextInputSuggestionCompletionKind

enum TextInputSuggestionCompletionKind: Equatable {
    case text(String)
    // TODO: case token(AnyToken)
}

// MARK: - TextInputCompletionButtonStyle

struct TextInputCompletionButtonStyle: PrimitiveButtonStyle {
    var kind: TextInputSuggestionCompletionKind?
    // TODO: @Environment(\.dismissSearchAccessory) private var dismissSuggestions
    @Environment(\.triggerSubmission) private var triggerSubmission

    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading) {
            HStack(alignment: .center) {
                configuration.label
            }
        }
        .transformPlatformItemList(SelectionPlatformItemListFlags.self) { list in
            var item = list.mergedContentItem
            item.selectionBehavior = PlatformItemList.Item.SelectionBehavior(
                isMomentary: true,
                onSelect: {
                    configuration.trigger()
                    triggerSubmission?(.search)
                    // TODO: dismissSuggestions()
                }
            )
            list.items = [item]
        }
    }
}
