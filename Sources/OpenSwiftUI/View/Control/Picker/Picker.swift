//
//  Picker.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: A416B71D5DC194C14C66720CB55B8C75 (SwiftUI)

public import OpenSwiftUICore

// MARK: - Picker

/// A control for selecting a value from a set of labeled options.
@available(OpenSwiftUI_v1_0, *)
public struct Picker<Label, SelectionValue, Content>: View where Label: View, SelectionValue: Hashable, Content: View {
    var selection: [Binding<SelectionValue>]
    var label: Label
    var content: Content
    var currentValueLabel: AnyView?

    public var body: some View {
        ResolvedPicker(configuration: PickerStyleConfiguration(selection: selection))
            .viewAlias(PickerStyleConfiguration<SelectionValue>.Label.self) { label }
            .viewAlias(PickerStyleConfiguration<SelectionValue>.Content.self) { content }
            .optionalViewAlias(PickerStyleConfiguration<SelectionValue>.CurrentValueLabel.self) {
                currentValueLabel
            }
            #if os(macOS)
            .dynamicToolbarStyleContext()
            .allowsWindowActivationEvents(true)
            #endif
    }

    nonisolated private init(
        selection: Binding<SelectionValue>,
        content: Content,
        label: Label
    ) {
        self.selection = [selection]
        self.label = label
        self.content = content
        currentValueLabel = nil
    }

    nonisolated private init<C>(
        selection: C,
        content: Content,
        label: Label
    ) where C: Collection, C.Element == Binding<SelectionValue> {
        self.selection = selection.compactMap { $0 }
        self.label = label
        self.content = content
        currentValueLabel = nil
    }

    nonisolated private init(
        selection: Binding<SelectionValue>,
        content: Content,
        label: Label,
        currentValueLabel: some View
    ) {
        self.init(selection: selection, content: content, label: label)
        self.currentValueLabel = AnyView(currentValueLabel)
    }

    nonisolated private init<C>(
        selection: C,
        content: Content,
        label: Label,
        currentValueLabel: some View
    ) where C: Collection, C.Element == Binding<SelectionValue> {
        self.init(selection: selection, content: content, label: label)
        self.currentValueLabel = AnyView(currentValueLabel)
    }
}

@available(*, unavailable)
extension Picker: Sendable {}

// MARK: - Picker + Selection

@available(OpenSwiftUI_v1_0, *)
extension Picker {
    /// Creates a picker that displays a custom label.
    ///
    /// If the wrapped values of the collection passed to `sources` are not all
    /// the same, some styles render the selection in a mixed state. The
    /// specific presentation depends on the style.  For example, a Picker
    /// with a menu style uses dashes instead of checkmarks to indicate the
    /// selected values.
    ///
    /// In the following example, a picker in a document inspector controls the
    /// thickness of borders for the currently-selected shapes, which can be of
    /// any number.
    ///
    ///     enum Thickness: String, CaseIterable, Identifiable {
    ///         case thin
    ///         case regular
    ///         case thick
    ///
    ///         var id: String { rawValue }
    ///     }
    ///
    ///     struct Border {
    ///         var color: Color
    ///         var thickness: Thickness
    ///     }
    ///
    ///     @State private var selectedObjectBorders = [
    ///         Border(color: .black, thickness: .thin),
    ///         Border(color: .red, thickness: .thick)
    ///     ]
    ///
    ///     Picker(
    ///         sources: $selectedObjectBorders,
    ///         selection: \.thickness
    ///     ) {
    ///         ForEach(Thickness.allCases) { thickness in
    ///             Text(thickness.rawValue)
    ///         }
    ///     } label: {
    ///         Text("Border Thickness")
    ///     }
    ///
    /// - Parameters:
    ///     - sources: A collection of values used as the source for displaying
    ///       the Picker's selection.
    ///     - selection: The key path of the values that determines the
    ///       currently-selected options. When a user selects an option from the
    ///       picker, the values at the key path of all items in the `sources`
    ///       collection are updated with the selected option.
    ///     - content: A view that contains the set of options.
    ///     - label: A view that describes the purpose of selecting an option.
    @available(OpenSwiftUI_v4_0, *)
    nonisolated public init<C>(
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder label: () -> Label
    ) where C: RandomAccessCollection {
        self.init(
            selection: sources.lazy.map { $0[keyPath: selection] },
            content: content(),
            label: label()
        )
    }

    /// Creates a picker that displays a custom label.
    ///
    /// - Parameters:
    ///     - selection: A binding to a property that determines the
    ///       currently-selected option.
    ///     - content: A view that contains the set of options.
    ///     - label: A view that describes the purpose of selecting an option.
    @_alwaysEmitIntoClient
    nonisolated public init(
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder label: () -> Label
    ) {
        self.init(selection: selection, label: label(), content: content)
    }

    /// Creates a picker that displays a custom label.
    ///
    /// - Parameters:
    ///     - selection: A binding to a property that determines the
    ///       currently-selected option.
    ///     - label: A view that describes the purpose of selecting an option.
    ///     - content: A view that contains the set of options.
    @available(iOS, deprecated: 100000.0, renamed: "Picker(selection:content:label:)")
    @available(macOS, deprecated: 100000.0, renamed: "Picker(selection:content:label:)")
    @available(tvOS, deprecated: 100000.0, renamed: "Picker(selection:content:label:)")
    @available(watchOS, deprecated: 100000.0, renamed: "Picker(selection:content:label:)")
    @available(visionOS, deprecated: 100000.0, renamed: "Picker(selection:content:label:)")
    nonisolated public init(
        selection: Binding<SelectionValue>,
        label: Label,
        @ViewBuilder content: () -> Content
    ) {
        self.init(selection: selection, content: content(), label: label)
    }
}

// MARK: - Picker + CurrentValueLabel

@available(OpenSwiftUI_v6_0, *)
extension Picker {
    /// Creates a picker that displays a custom label and a custom value
    /// label where applicable.
    ///
    /// The following example shows a picker with a current value label that
    /// only displays the title of the currently selected song:
    ///
    ///     struct Song: Identifiable, Hashable {
    ///         let id = UUID()
    ///         let title: String
    ///         let artist: String
    ///         let genre: String
    ///     }
    ///
    ///     private let songs: [Song] = [ /* songs */]
    ///
    ///     @State private var selectedSong: Song? = nil
    ///
    ///     var body: some View {
    ///         NavigationStack {
    ///             List {
    ///                 Picker(selection: $selectedSong) {
    ///                     ForEach(songs) { song in
    ///                         VStack(alignment: .leading) {
    ///                             Text(song.title)
    ///                                 .bold()
    ///                             Text(song.artist)
    ///                             Text(song.genre)
    ///                                 .foregroundColor(.secondary)
    ///                                 .font(.caption)
    ///                         }
    ///                         .tag(song as Song?)
    ///                     }
    ///                 } label: {
    ///                     Text("Request a song")
    ///                 } currentValueLabel: {
    ///                     Text(selectedSong?.title ?? "No selection")
    ///                 }
    ///             }
    ///             .pickerStyle(.navigationLink)
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///    - selection: A binding to a property that determines the
    ///       currently-selected option.
    ///    - content: A view that contains the set of options.
    ///    - label: A view that describes the purpose of selecting an option.
    ///    - currentValueLabel: A view that represents the current value of the picker.
    nonisolated public init(
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder label: () -> Label,
        @ViewBuilder currentValueLabel: () -> some View
    ) {
        self.init(
            selection: selection,
            content: content(),
            label: label(),
            currentValueLabel: currentValueLabel()
        )
    }

    /// Creates a picker that displays a custom label and current value label
    /// where applicable.
    ///
    /// If the wrapped values of the collection passed to `sources` are not all
    /// the same, some styles render the selection in a mixed state. The
    /// specific presentation depends on the style.  For example, a Picker
    /// with a menu style uses dashes instead of checkmarks to indicate the
    /// selected values.
    ///
    /// In the following example, a picker in a document inspector controls the
    /// thickness of borders for the currently selected shapes.
    ///
    ///     enum Thickness: String, CaseIterable, Identifiable {
    ///         case thin
    ///         case regular
    ///         case thick
    ///
    ///         var id: String { rawValue }
    ///     }
    ///
    ///     struct Border {
    ///         var color: Color
    ///         var thickness: Thickness
    ///     }
    ///
    ///     @State private var selectedObjectBorders = [
    ///         Border(color: .black, thickness: .thin),
    ///         Border(color: .red, thickness: .thick)
    ///     ]
    ///
    ///     Picker(
    ///         sources: $selectedObjectBorders,
    ///         selection: \.thickness
    ///     ) {
    ///         ForEach(Thickness.allCases) { thickness in
    ///             Text(thickness.rawValue)
    ///         }
    ///     } currentValueLabel: {
    ///          switch selectedObjectBorders.count {
    ///             case 0: Text("None")
    ///             case 1: Text(selectedObjectBorders[0].thickness.rawValue)
    ///             default: Text("Multiple")
    ///          }
    ///     } label: {
    ///         Text("Border Thickness")
    ///     }
    ///
    /// - Parameters:
    ///    - sources: A collection of values used as the source for displaying
    ///      the Picker's selection.
    ///    - selection: The key path of the values that determines the
    ///      currently-selected options. When a user selects an option from the
    ///      picker, the values at the key path of all items in the `sources`
    ///      collection are updated with the selected option.
    ///    - content: A view that contains the set of options.
    ///    - currentValueLabel: A view that represents the current value of the picker.
    ///    - label: A view that describes the purpose of selecting an option.
    nonisolated public init<C>(
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder label: () -> Label,
        @ViewBuilder currentValueLabel: () -> some View
    ) where C: RandomAccessCollection {
        self.init(
            selection: sources.lazy.map { $0[keyPath: selection] },
            content: content(),
            label: label(),
            currentValueLabel: currentValueLabel()
        )
    }
}

// MARK: - Picker + Text

@available(OpenSwiftUI_v1_0, *)
extension Picker where Label == Text {
    /// Creates a picker that generates its label from a localized string key.
    ///
    /// - Parameters:
    ///     - titleKey: A localized string key that describes the purpose of
    ///       selecting an option.
    ///     - selection: A binding to a property that determines the
    ///       currently-selected option.
    ///     - content: A view that contains the set of options.
    ///
    /// This initializer creates a ``Text`` view on your behalf, and treats the
    /// localized key similar to ``Text/init(_:tableName:bundle:comment:)``. See
    /// ``Text`` for more information about localizing strings.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            selection: selection,
            content: content,
            label: { Text(titleKey) }
        )
    }

    @_spi(_)
    @available(iOS, introduced: 16.0, deprecated: 16.0, message: "Use Picker.init(_:sources:selection:content).")
    @available(macOS, introduced: 13.0, deprecated: 13.0, message: "Use Picker.init(_:sources:selection:content).")
    @available(tvOS, introduced: 16.0, deprecated: 16.0, message: "Use Picker.init(_:sources:selection:content).")
    @available(watchOS, introduced: 9.0, deprecated: 9.0, message: "Use Picker.init(_:sources:selection:content).")
    nonisolated public init<C>(
        _ titleKey: LocalizedStringKey,
        selection: C,
        @ViewBuilder content: () -> Content
    ) where C: Collection, C.Element == Binding<SelectionValue> {
        self.init(selection: selection, content: content(), label: Text(titleKey))
    }

    /// Creates a picker that generates its label from a localized string key.
    ///
    /// If the wrapped values of the collection passed to `sources` are not all
    /// the same, some styles render the selection in a mixed state. The
    /// specific presentation depends on the style.  For example, a Picker
    /// with a menu style uses dashes instead of checkmarks to indicate the
    /// selected values.
    ///
    /// In the following example, a picker in a document inspector controls the
    /// thickness of borders for the currently-selected shapes, which can be of
    /// any number.
    ///
    ///     enum Thickness: String, CaseIterable, Identifiable {
    ///         case thin
    ///         case regular
    ///         case thick
    ///
    ///         var id: String { rawValue }
    ///     }
    ///
    ///     struct Border {
    ///         var color: Color
    ///         var thickness: Thickness
    ///     }
    ///
    ///     @State private var selectedObjectBorders = [
    ///         Border(color: .black, thickness: .thin),
    ///         Border(color: .red, thickness: .thick)
    ///     ]
    ///
    ///     Picker(
    ///         "Border Thickness",
    ///         sources: $selectedObjectBorders,
    ///         selection: \.thickness
    ///     ) {
    ///         ForEach(Thickness.allCases) { thickness in
    ///             Text(thickness.rawValue)
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///     - titleKey: A localized string key that describes the purpose of
    ///       selecting an option.
    ///     - sources: A collection of values used as the source for displaying
    ///       the Picker's selection.
    ///     - selection: The key path of the values that determines the
    ///       currently-selected options. When a user selects an option from the
    ///       picker, the values at the key path of all items in the `sources`
    ///       collection are updated with the selected option.
    ///     - content: A view that contains the set of options.
    ///
    /// This initializer creates a ``Text`` view on your behalf, and treats the
    /// localized key similar to ``Text/init(_:tableName:bundle:comment:)``. See
    /// ``Text`` for more information about localizing strings.
    @available(OpenSwiftUI_v4_0, *)
    nonisolated public init<C>(
        _ titleKey: LocalizedStringKey,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content
    ) where C: RandomAccessCollection {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { Text(titleKey) }
        )
    }

    /// Creates a picker that generates its label from a string.
    ///
    /// - Parameters:
    ///     - title: A string that describes the purpose of selecting an option.
    ///     - selection: A binding to a property that determines the
    ///       currently-selected option.
    ///     - content: A view that contains the set of options.
    ///
    /// This initializer creates a ``Text`` view on your behalf. See ``Text`` for more
    /// information about localizing strings.
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content
    ) where S: StringProtocol {
        self.init(
            selection: selection,
            content: content,
            label: { Text(title) }
        )
    }

    @_spi(_)
    @available(iOS, introduced: 16.0, deprecated: 16.0, message: "Use Picker.init(_:sources:selection:content).")
    @available(macOS, introduced: 13.0, deprecated: 13.0, message: "Use Picker.init(_:sources:selection:content).")
    @available(tvOS, introduced: 16.0, deprecated: 16.0, message: "Use Picker.init(_:sources:selection:content).")
    @available(watchOS, introduced: 9.0, deprecated: 9.0, message: "Use Picker.init(_:sources:selection:content).")
    @_disfavoredOverload
    nonisolated public init<C, S>(
        _ title: S,
        selection: C,
        @ViewBuilder content: () -> Content
    ) where C: RandomAccessCollection, S: StringProtocol, C.Element == Binding<SelectionValue> {
        self.init(selection: selection, content: content(), label: Text(title))
    }

    /// Creates a picker bound to a collection of bindings that generates its
    /// label from a string.
    ///
    /// If the wrapped values of the collection passed to `sources` are not all
    /// the same, some styles render the selection in a mixed state. The
    /// specific presentation depends on the style.  For example, a Picker
    /// with a menu style uses dashes instead of checkmarks to indicate the
    /// selected values.
    ///
    /// In the following example, a picker in a document inspector controls the
    /// thickness of borders for the currently-selected shapes, which can be of
    /// any number.
    ///
    ///     enum Thickness: String, CaseIterable, Identifiable {
    ///         case thin
    ///         case regular
    ///         case thick
    ///
    ///         var id: String { rawValue }
    ///     }
    ///
    ///     struct Border {
    ///         var color: Color
    ///         var thickness: Thickness
    ///     }
    ///
    ///     @State private var selectedObjectBorders = [
    ///         Border(color: .black, thickness: .thin),
    ///         Border(color: .red, thickness: .thick)
    ///     ]
    ///
    ///     Picker(
    ///         "Border Thickness",
    ///         sources: $selectedObjectBorders,
    ///         selection: \.thickness
    ///     ) {
    ///         ForEach(Thickness.allCases) { thickness in
    ///             Text(thickness.rawValue)
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///     - title: A string that describes the purpose of selecting an option.
    ///     - sources: A collection of values used as the source for displaying
    ///       the Picker's selection.
    ///     - selection: The key path of the values that determines the
    ///       currently-selected options. When a user selects an option from the
    ///       picker, the values at the key path of all items in the `sources`
    ///       collection are updated with the selected option.
    ///     - content: A view that contains the set of options.
    ///
    /// This initializer creates a ``Text`` view on your behalf. See ``Text`` for more
    /// information about localizing strings.
    @available(OpenSwiftUI_v4_0, *)
    @_disfavoredOverload
    nonisolated public init<C, S>(
        _ title: S,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content
    ) where C: RandomAccessCollection, S: StringProtocol {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { Text(title) }
        )
    }
}

// MARK: - Picker + Text + CurrentValueLabel

@available(OpenSwiftUI_v6_0, *)
extension Picker where Label == Text {
    /// Creates a picker that generates its label from a localized string key
    /// and accepts a custom current value label.
    ///
    /// - Parameters:
    ///    - titleKey: A localized string key that describes the purpose of
    ///      selecting an option.
    ///    - selection: A binding to a property that determines the
    ///      currently-selected option.
    ///    - content: A view that contains the set of options.
    ///    - currentValueLabel: A view that represents the current value of the picker.
    ///
    /// This initializer creates a ``Text`` view on your behalf, and treats the
    /// localized key similar to ``Text/init(_:tableName:bundle:comment:)``. See
    /// ``Text`` for more information about localizing strings.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) {
        self.init(
            selection: selection,
            content: content,
            label: { Text(titleKey) },
            currentValueLabel: currentValueLabel
        )
    }

    /// Creates a picker that generates its label from a localized string key
    /// and accepts a custom current value label.
    ///
    /// If the wrapped values of the collection passed to `sources` are not all
    /// the same, some styles render the selection in a mixed state. The
    /// specific presentation depends on the style.  For example, a Picker
    /// with a menu style uses dashes instead of checkmarks to indicate the
    /// selected values.
    ///
    /// In the following example, a picker in a document inspector controls the
    /// thickness of borders for the currently-selected shapes.
    ///
    ///     enum Thickness: String, CaseIterable, Identifiable {
    ///         case thin
    ///         case regular
    ///         case thick
    ///
    ///         var id: String { rawValue }
    ///     }
    ///
    ///     struct Border {
    ///         var color: Color
    ///         var thickness: Thickness
    ///     }
    ///
    ///     @State private var selectedObjectBorders = [
    ///         Border(color: .black, thickness: .thin),
    ///         Border(color: .red, thickness: .thick)
    ///     ]
    ///
    ///     Picker(
    ///         "Border Thickness",
    ///         sources: $selectedObjectBorders,
    ///         selection: \.thickness
    ///     ) {
    ///         ForEach(Thickness.allCases) { thickness in
    ///             Text(thickness.rawValue)
    ///         }
    ///     } currentValueLabel: {
    ///          switch selectedObjectBorders.count {
    ///             case 0: Text("None")
    ///             case 1: Text(selectedObjectBorders[0].thickness.rawValue)
    ///             default: Text("Multiple")
    ///          }
    ///     }
    ///
    /// - Parameters:
    ///    - titleKey: A localized string key that describes the purpose of
    ///      selecting an option.
    ///    - sources: A collection of values used as the source for displaying
    ///      the Picker's selection.
    ///    - selection: The key path of the values that determines the
    ///      currently-selected options. When a user selects an option from the
    ///      picker, the values at the key path of all items in the `sources`
    ///      collection are updated with the selected option.
    ///    - content: A view that contains the set of options.
    ///    - currentValueLabel: A view that represents the current value of the picker.
    ///
    /// This initializer creates a ``Text`` view on your behalf, and treats the
    /// localized key similar to ``Text/init(_:tableName:bundle:comment:)``. See
    /// ``Text`` for more information about localizing strings.
    nonisolated public init<C>(
        _ titleKey: LocalizedStringKey,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) where C: RandomAccessCollection {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { Text(titleKey) },
            currentValueLabel: currentValueLabel
        )
    }

    /// Creates a picker that generates its label from a string and accepts a
    /// custom current value label.
    ///
    /// - Parameters:
    ///    - title: A string that describes the purpose of selecting an option.
    ///    - selection: A binding to a property that determines the
    ///      currently-selected option.
    ///    - content: A view that contains the set of options.
    ///    - currentValueLabel: A view that represents the current value of the picker.
    ///
    /// This initializer creates a ``Text`` view on your behalf. See ``Text`` for more
    /// information about localizing strings.
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) where S: StringProtocol {
        self.init(
            selection: selection,
            content: content,
            label: { Text(title) },
            currentValueLabel: currentValueLabel
        )
    }

    /// Creates a picker bound to a collection of bindings that generates its
    /// label from a string and accepts a custom current value label.
    ///
    /// If the wrapped values of the collection passed to `sources` are not all
    /// the same, some styles render the selection in a mixed state. The
    /// specific presentation depends on the style.  For example, a Picker
    /// with a menu style uses dashes instead of checkmarks to indicate the
    /// selected values.
    ///
    /// In the following example, a picker in a document inspector controls the
    /// thickness of borders for the currently-selected shapes, which can be of
    /// any number.
    ///
    ///     enum Thickness: String, CaseIterable, Identifiable {
    ///         case thin
    ///         case regular
    ///         case thick
    ///
    ///         var id: String { rawValue }
    ///     }
    ///
    ///     struct Border {
    ///         var color: Color
    ///         var thickness: Thickness
    ///     }
    ///
    ///     @State private var selectedObjectBorders = [
    ///         Border(color: .black, thickness: .thin),
    ///         Border(color: .red, thickness: .thick)
    ///     ]
    ///
    ///     Picker(
    ///         "Border Thickness",
    ///         sources: $selectedObjectBorders,
    ///         selection: \.thickness
    ///     ) {
    ///         ForEach(Thickness.allCases) { thickness in
    ///             Text(thickness.rawValue)
    ///         }
    ///     } currentValueLabel: {
    ///          switch selectedObjectBorders.count {
    ///             case 0: Text("None")
    ///             case 1: Text(selectedObjectBorders[0].thickness.rawValue)
    ///             default: Text("Multiple")
    ///          }
    ///     }
    ///
    /// - Parameters:
    ///    - title: A string that describes the purpose of selecting an option.
    ///    - sources: A collection of values used as the source for displaying
    ///      the Picker's selection.
    ///    - selection: The key path of the values that determines the
    ///      currently-selected options. When a user selects an option from the
    ///      picker, the values at the key path of all items in the `sources`
    ///      collection are updated with the selected option.
    ///    - content: A view that contains the set of options.
    ///    - currentValueLabel: A view that represents the current value of the picker.
    ///
    /// This initializer creates a ``Text`` view on your behalf. See ``Text`` for more
    /// information about localizing strings.
    @_disfavoredOverload
    nonisolated public init<C, S>(
        _ title: S,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) where C: RandomAccessCollection, S: StringProtocol {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { Text(title) },
            currentValueLabel: currentValueLabel
        )
    }
}

// MARK: - Picker + SystemImage

@available(OpenSwiftUI_v2_0, *)
extension Picker where Label == OpenSwiftUI.Label<Text, Image> {
    /// Creates a picker that generates its label from a localized string key
    /// and system image.
    ///
    /// - Parameters:
    ///     - titleKey: A localized string key that describes the purpose of
    ///       selecting an option.
    ///     - systemImage: The name of the image resource to lookup.
    ///     - selection: A binding to a property that determines the
    ///       currently-selected option.
    ///     - content: A view that contains the set of options.
    ///
    /// This initializer creates a ``Text`` view on your behalf, and treats the
    /// localized key similar to ``Text/init(_:tableName:bundle:comment:)``. See
    /// ``Text`` for more information about localizing strings.
    @_alwaysEmitIntoClient
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        systemImage: String,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(titleKey, systemImage: systemImage) }
        )
    }

    /// Creates a picker that generates its label from a localized string key.
    ///
    /// If the wrapped values of the collection passed to `sources` are not all
    /// the same, some styles render the selection in a mixed state. The
    /// specific presentation depends on the style.  For example, a Picker
    /// with a menu style uses dashes instead of checkmarks to indicate the
    /// selected values.
    ///
    /// In the following example, a picker in a document inspector controls the
    /// thickness of borders for the currently-selected shapes, which can be of
    /// any number.
    ///
    ///     enum Thickness: String, CaseIterable, Identifiable {
    ///         case thin
    ///         case regular
    ///         case thick
    ///
    ///         var id: String { rawValue }
    ///     }
    ///
    ///     struct Border {
    ///         var color: Color
    ///         var thickness: Thickness
    ///     }
    ///
    ///     @State private var selectedObjectBorders = [
    ///         Border(color: .black, thickness: .thin),
    ///         Border(color: .red, thickness: .thick)
    ///     ]
    ///
    ///     Picker(
    ///         "Border Thickness",
    ///         sources: $selectedObjectBorders,
    ///         selection: \.thickness
    ///     ) {
    ///         ForEach(Thickness.allCases) { thickness in
    ///             Text(thickness.rawValue)
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///     - titleKey: A localized string key that describes the purpose of
    ///       selecting an option.
    ///     - systemImage: The name of the image resource to lookup.
    ///     - sources: A collection of values used as the source for displaying
    ///       the Picker's selection.
    ///     - selection: The key path of the values that determines the
    ///       currently-selected options. When a user selects an option from the
    ///       picker, the values at the key path of all items in the `sources`
    ///       collection are updated with the selected option.
    ///     - content: A view that contains the set of options.
    @available(OpenSwiftUI_v4_0, *)
    @_alwaysEmitIntoClient
    nonisolated public init<C>(
        _ titleKey: LocalizedStringKey,
        systemImage: String,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content
    ) where C: RandomAccessCollection, C.Element == Binding<SelectionValue> {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(titleKey, systemImage: systemImage) }
        )
    }

    /// Creates a picker that generates its label from a string and
    /// system image.
    ///
    /// - Parameters:
    ///     - title: A string that describes the purpose of selecting an option.
    ///     - systemImage: The name of the image resource to lookup.
    ///     - selection: A binding to a property that determines the
    ///       currently-selected option.
    ///     - content: A view that contains the set of options.
    @_alwaysEmitIntoClient
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        systemImage: String,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content
    ) where S: StringProtocol {
        self.init(
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(title, systemImage: systemImage) }
        )
    }

    /// Creates a picker bound to a collection of bindings that generates its
    /// label from a string.
    ///
    /// If the wrapped values of the collection passed to `sources` are not all
    /// the same, some styles render the selection in a mixed state. The
    /// specific presentation depends on the style.  For example, a Picker
    /// with a menu style uses dashes instead of checkmarks to indicate the
    /// selected values.
    ///
    /// In the following example, a picker in a document inspector controls the
    /// thickness of borders for the currently-selected shapes, which can be of
    /// any number.
    ///
    ///     enum Thickness: String, CaseIterable, Identifiable {
    ///         case thin
    ///         case regular
    ///         case thick
    ///
    ///         var id: String { rawValue }
    ///     }
    ///
    ///     struct Border {
    ///         var color: Color
    ///         var thickness: Thickness
    ///     }
    ///
    ///     @State private var selectedObjectBorders = [
    ///         Border(color: .black, thickness: .thin),
    ///         Border(color: .red, thickness: .thick)
    ///     ]
    ///
    ///     Picker(
    ///         "Border Thickness",
    ///         sources: $selectedObjectBorders,
    ///         selection: \.thickness
    ///     ) {
    ///         ForEach(Thickness.allCases) { thickness in
    ///             Text(thickness.rawValue)
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///     - title: A string that describes the purpose of selecting an option.
    ///     - systemImage: The name of the image resource to lookup.
    ///     - sources: A collection of values used as the source for displaying
    ///       the Picker's selection.
    ///     - selection: The key path of the values that determines the
    ///       currently-selected options. When a user selects an option from the
    ///       picker, the values at the key path of all items in the `sources`
    ///       collection are updated with the selected option.
    ///     - content: A view that contains the set of options.
    @available(OpenSwiftUI_v4_0, *)
    @_alwaysEmitIntoClient
    @_disfavoredOverload
    nonisolated public init<C, S>(
        _ title: S,
        systemImage: String,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content
    ) where C: RandomAccessCollection, S: StringProtocol, C.Element == Binding<SelectionValue> {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(title, systemImage: systemImage) }
        )
    }
}

// MARK: - Picker + SystemImage + CurrentValueLabel

@available(OpenSwiftUI_v6_0, *)
extension Picker where Label == OpenSwiftUI.Label<Text, Image> {
    /// Creates a picker that accepts a custom current value label and
    /// generates its label from a localized string key and system image.
    ///
    /// - Parameters:
    ///    - titleKey: A localized string key that describes the purpose of
    ///      selecting an option.
    ///    - systemImage: The name of the image resource to lookup.
    ///    - selection: A binding to a property that determines the
    ///      currently-selected option.
    ///    - content: A view that contains the set of options.
    ///    - currentValueLabel: A view that represents the current value of the picker.
    ///
    /// This initializer creates a ``Text`` view on your behalf, and treats the
    /// localized key similar to ``Text/init(_:tableName:bundle:comment:)``. See
    /// ``Text`` for more information about localizing strings.
    @_alwaysEmitIntoClient
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        systemImage: String,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) {
        self.init(
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(titleKey, systemImage: systemImage) },
            currentValueLabel: currentValueLabel
        )
    }

    /// Creates a picker that accepts a custom current value label and
    /// generates its label from a localized string key.
    ///
    /// - Parameters:
    ///    - titleKey: A localized string key that describes the purpose of
    ///      selecting an option.
    ///    - systemImage: The name of the image resource to lookup.
    ///    - sources: A collection of values used as the source for displaying
    ///      the Picker's selection.
    ///    - selection: The key path of the values that determines the
    ///      currently-selected options. When a user selects an option from the
    ///      picker, the values at the key path of all items in the `sources`
    ///      collection are updated with the selected option.
    ///    - content: A view that contains the set of options.
    ///    - currentValueLabel: A view that represents the current value of the picker.
    @_alwaysEmitIntoClient
    nonisolated public init<C>(
        _ titleKey: LocalizedStringKey,
        systemImage: String,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) where C: RandomAccessCollection, C.Element == Binding<SelectionValue> {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(titleKey, systemImage: systemImage) },
            currentValueLabel: currentValueLabel
        )
    }

    /// Creates a picker that accepts a custom current value and generates its
    /// label from a string and system image.
    ///
    /// - Parameters:
    ///    - title: A string that describes the purpose of selecting an option.
    ///    - systemImage: The name of the image resource to lookup.
    ///    - selection: A binding to a property that determines the
    ///      currently-selected option.
    ///    - content: A view that contains the set of options.
    ///    - currentValueLabel: A view that represents the current value of the picker.
    @_alwaysEmitIntoClient
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        systemImage: String,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) where S: StringProtocol {
        self.init(
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(title, systemImage: systemImage) },
            currentValueLabel: currentValueLabel
        )
    }

    /// Creates a picker bound to a collection of bindings that accepts a
    /// custom current value label and generates its label from a string.
    ///
    /// - Parameters:
    ///    - title: A string that describes the purpose of selecting an option.
    ///    - systemImage: The name of the image resource to lookup.
    ///    - sources: A collection of values used as the source for displaying
    ///      the Picker's selection.
    ///    - selection: The key path of the values that determines the
    ///      currently-selected options. When a user selects an option from the
    ///      picker, the values at the key path of all items in the `sources`
    ///      collection are updated with the selected option.
    ///    - content: A view that contains the set of options.
    ///    - currentValueLabel: A view that represents the current value of the picker.
    @_alwaysEmitIntoClient
    @_disfavoredOverload
    nonisolated public init<C, S>(
        _ title: S,
        systemImage: String,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) where C: RandomAccessCollection, S: StringProtocol, C.Element == Binding<SelectionValue> {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(title, systemImage: systemImage) },
            currentValueLabel: currentValueLabel
        )
    }
}

#if canImport(DeveloperToolsSupport)

// MARK: - Picker + ImageResource

@available(OpenSwiftUI_v5_0, *)
extension Picker where Label == OpenSwiftUI.Label<Text, Image> {
    /// Creates a picker that generates its label from a localized string key
    /// and image resource
    ///
    /// - Parameters:
    ///   - titleKey: A localized string key that describes the purpose of
    ///     selecting an option.
    ///   - image: The name of the image resource to lookup.
    ///   - selection: A binding to a property that determines the
    ///     currently-selected option.
    ///   - content: A view that contains the set of options.
    ///
    /// This initializer creates a ``Text`` view on your behalf, and treats the
    /// localized key similar to ``Text/init(_:tableName:bundle:comment:)``. See
    /// ``Text`` for more information about localizing strings.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        image: ImageResource,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(titleKey, image: image) }
        )
    }

    /// Creates a picker that generates its label from a localized string key
    /// and image resource.
    ///
    /// If the wrapped values of the collection passed to `sources` are not all
    /// the same, some styles render the selection in a mixed state. The
    /// specific presentation depends on the style.  For example, a Picker
    /// with a menu style uses dashes instead of checkmarks to indicate the
    /// selected values.
    ///
    /// In the following example, a picker in a document inspector controls the
    /// thickness of borders for the currently-selected shapes, which can be of
    /// any number.
    ///
    ///     enum Thickness: String, CaseIterable, Identifiable {
    ///         case thin
    ///         case regular
    ///         case thick
    ///
    ///         var id: String { rawValue }
    ///     }
    ///
    ///     struct Border {
    ///         var color: Color
    ///         var thickness: Thickness
    ///     }
    ///
    ///     @State private var selectedObjectBorders = [
    ///         Border(color: .black, thickness: .thin),
    ///         Border(color: .red, thickness: .thick)
    ///     ]
    ///
    ///     Picker(
    ///         "Border Thickness",
    ///         sources: $selectedObjectBorders,
    ///         selection: \.thickness
    ///     ) {
    ///         ForEach(Thickness.allCases) { thickness in
    ///             Text(thickness.rawValue)
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - titleKey: A localized string key that describes the purpose of
    ///     selecting an option.
    ///   - image: The name of the image resource to lookup.
    ///   - sources: A collection of values used as the source for displaying
    ///      he Picker's selection.
    ///   - selection: The key path of the values that determines the
    ///     currently-selected options. When a user selects an option from the
    ///     picker, the values at the key path of all items in the `sources`
    ///     collection are updated with the selected option.
    ///   - content: A view that contains the set of options.
    nonisolated public init<C>(
        _ titleKey: LocalizedStringKey,
        image: ImageResource,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content
    ) where C: RandomAccessCollection, C.Element == Binding<SelectionValue> {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(titleKey, image: image) }
        )
    }

    /// Creates a picker that generates its label from a string and
    /// image resource.
    ///
    /// - Parameters:
    ///   - title: A string that describes the purpose of selecting an option.
    ///   - systemImage: The name of the image resource to lookup.
    ///   - selection: A binding to a property that determines the
    ///     currently-selected option.
    ///   - content: A view that contains the set of options.
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        image: ImageResource,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content
    ) where S: StringProtocol {
        self.init(
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(title, image: image) }
        )
    }

    /// Creates a picker bound to a collection of bindings that generates its
    /// label from a string and image resource.
    ///
    /// If the wrapped values of the collection passed to `sources` are not all
    /// the same, some styles render the selection in a mixed state. The
    /// specific presentation depends on the style.  For example, a Picker
    /// with a menu style uses dashes instead of checkmarks to indicate the
    /// selected values.
    ///
    /// In the following example, a picker in a document inspector controls the
    /// thickness of borders for the currently-selected shapes, which can be of
    /// any number.
    ///
    ///     enum Thickness: String, CaseIterable, Identifiable {
    ///         case thin
    ///         case regular
    ///         case thick
    ///
    ///         var id: String { rawValue }
    ///     }
    ///
    ///     struct Border {
    ///         var color: Color
    ///         var thickness: Thickness
    ///     }
    ///
    ///     @State private var selectedObjectBorders = [
    ///         Border(color: .black, thickness: .thin),
    ///         Border(color: .red, thickness: .thick)
    ///     ]
    ///
    ///     Picker(
    ///         "Border Thickness",
    ///         sources: $selectedObjectBorders,
    ///         selection: \.thickness
    ///     ) {
    ///         ForEach(Thickness.allCases) { thickness in
    ///             Text(thickness.rawValue)
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - title: A string that describes the purpose of selecting an option.
    ///   - image: The name of the image resource to lookup.
    ///   - sources: A collection of values used as the source for displaying
    ///     the Picker's selection.
    ///   - selection: The key path of the values that determines the
    ///     currently-selected options. When a user selects an option from the
    ///     picker, the values at the key path of all items in the `sources`
    ///     collection are updated with the selected option.
    ///   - content: A view that contains the set of options.
    @_disfavoredOverload
    nonisolated public init<C, S>(
        _ title: S,
        image: ImageResource,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content
    ) where C: RandomAccessCollection, S: StringProtocol, C.Element == Binding<SelectionValue> {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(title, image: image) }
        )
    }
}

// MARK: - Picker + ImageResource + CurrentValueLabel

@available(OpenSwiftUI_v6_0, *)
extension Picker where Label == OpenSwiftUI.Label<Text, Image> {
    /// Creates a picker that accepts a custom current value label and
    /// generates its label from a localized string key and image resource
    ///
    /// - Parameters:
    ///   - titleKey: A localized string key that describes the purpose of
    ///     selecting an option.
    ///   - image: The name of the image resource to lookup.
    ///   - selection: A binding to a property that determines the
    ///     currently-selected option.
    ///   - content: A view that contains the set of options.
    ///   - currentValueLabel: A view that represents the current value of the picker.
    ///
    /// This initializer creates a ``Text`` view on your behalf, and treats the
    /// localized key similar to ``Text/init(_:tableName:bundle:comment:)``. See
    /// ``Text`` for more information about localizing strings.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        image: ImageResource,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) {
        self.init(
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(titleKey, image: image) },
            currentValueLabel: currentValueLabel
        )
    }

    /// Creates a picker that accepts a custom current value label generates
    /// its label from a localized string key and image resource.
    ///
    /// - Parameters:
    ///   - titleKey: A localized string key that describes the purpose of
    ///     selecting an option.
    ///   - image: The name of the image resource to lookup.
    ///   - sources: A collection of values used as the source for displaying
    ///      he Picker's selection.
    ///   - selection: The key path of the values that determines the
    ///     currently-selected options. When a user selects an option from the
    ///     picker, the values at the key path of all items in the `sources`
    ///     collection are updated with the selected option.
    ///   - content: A view that contains the set of options.
    ///   - currentValueLabel: A view that represents the current value of the picker.
    nonisolated public init<C>(
        _ titleKey: LocalizedStringKey,
        image: ImageResource,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) where C: RandomAccessCollection, C.Element == Binding<SelectionValue> {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(titleKey, image: image) },
            currentValueLabel: currentValueLabel
        )
    }

    /// Creates a picker that accepts a custom current value and generates its
    /// label from a string and image resource.
    ///
    /// - Parameters:
    ///   - title: A string that describes the purpose of selecting an option.
    ///   - systemImage: The name of the image resource to lookup.
    ///   - selection: A binding to a property that determines the
    ///     currently-selected option.
    ///   - content: A view that contains the set of options.
    ///   - currentValueLabel: A view that represents the current value of the picker.
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        image: ImageResource,
        selection: Binding<SelectionValue>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) where S: StringProtocol {
        self.init(
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(title, image: image) },
            currentValueLabel: currentValueLabel
        )
    }

    /// Creates a picker bound to a collection of bindings that accepts a
    /// custom current value label and generates its label from a string and
    /// image resource.
    ///
    /// - Parameters:
    ///   - title: A string that describes the purpose of selecting an option.
    ///   - image: The name of the image resource to lookup.
    ///   - sources: A collection of values used as the source for displaying
    ///     the Picker's selection.
    ///   - selection: The key path of the values that determines the
    ///     currently-selected options. When a user selects an option from the
    ///     picker, the values at the key path of all items in the `sources`
    ///     collection are updated with the selected option.
    ///   - content: A view that contains the set of options.
    ///   - currentValueLabel: A view that represents the current value of the picker.
    @_disfavoredOverload
    nonisolated public init<C, S>(
        _ title: S,
        image: ImageResource,
        sources: C,
        selection: KeyPath<C.Element, Binding<SelectionValue>>,
        @ViewBuilder content: () -> Content,
        @ViewBuilder currentValueLabel: () -> some View
    ) where C: RandomAccessCollection, S: StringProtocol, C.Element == Binding<SelectionValue> {
        self.init(
            sources: sources,
            selection: selection,
            content: content,
            label: { OpenSwiftUI.Label(title, image: image) },
            currentValueLabel: currentValueLabel
        )
    }
}
#endif

// MARK: - Picker + PickerBuilder

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
extension Picker {
    nonisolated public init<C>(
        selection: Binding<SelectionValue>,
        @PickerBuilder<SelectionValue> content: () -> C,
        @ViewBuilder label: () -> Label
    ) where Content == PickerBuilder<SelectionValue>.Content<C>, C: PickerContent {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.Content<C>(content()),
            label: label()
        )
    }

    nonisolated public init<C, Selection>(
        selection: Selection,
        @PickerBuilder<SelectionValue> content: () -> C,
        @ViewBuilder label: () -> Label
    ) where Content == PickerBuilder<SelectionValue>.Content<C>, C: PickerContent, Selection: RandomAccessCollection, Selection.Element == Binding<SelectionValue> {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.Content<C>(content()),
            label: label()
        )
    }

    nonisolated public init<C, Footer>(
        selection: Binding<SelectionValue>,
        @PickerBuilder<SelectionValue> content: () -> C,
        @ViewBuilder label: () -> Label,
        @ViewBuilder footer: () -> Footer
    ) where Content == PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>, C: PickerContent, Footer: View {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>(content: content(), footer: footer()),
            label: label()
        )
    }

    nonisolated public init<C, Footer, Selection>(
        selection: Selection,
        @PickerBuilder<SelectionValue> content: () -> C,
        @ViewBuilder label: () -> Label,
        @ViewBuilder footer: () -> Footer
    ) where Content == PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>, C: PickerContent, Footer: View, Selection: RandomAccessCollection, Selection.Element == Binding<SelectionValue> {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>(content: content(), footer: footer()),
            label: label()
        )
    }
}

// MARK: - Picker + Text + PickerBuilder

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
extension Picker where Label == Text {
    @_disfavoredOverload
    nonisolated public init<C, S>(
        _ title: S,
        selection: Binding<SelectionValue>,
        @PickerBuilder<SelectionValue> content: () -> C
    ) where Content == PickerBuilder<SelectionValue>.Content<C>, C: PickerContent, S: StringProtocol {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.Content<C>(content()),
            label: Text(title)
        )
    }

    @_disfavoredOverload
    nonisolated public init<C, S, Selection>(
        _ title: S,
        selection: Selection,
        @PickerBuilder<SelectionValue> content: () -> C
    ) where Content == PickerBuilder<SelectionValue>.Content<C>, C: PickerContent, S: StringProtocol, Selection: RandomAccessCollection, Selection.Element == Binding<SelectionValue> {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.Content<C>(content()),
            label: Text(title)
        )
    }

    nonisolated public init<C>(
        _ titleKey: LocalizedStringKey,
        selection: Binding<SelectionValue>,
        @PickerBuilder<SelectionValue> content: () -> C
    ) where Content == PickerBuilder<SelectionValue>.Content<C>, C: PickerContent {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.Content<C>(content()),
            label: Text(titleKey)
        )
    }

    nonisolated public init<C, Selection>(
        _ titleKey: LocalizedStringKey,
        selection: Selection,
        @PickerBuilder<SelectionValue> content: () -> C
    ) where Content == PickerBuilder<SelectionValue>.Content<C>, C: PickerContent, Selection: RandomAccessCollection, Selection.Element == Binding<SelectionValue> {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.Content<C>(content()),
            label: Text(titleKey)
        )
    }

    @_disfavoredOverload
    nonisolated public init<C, S, Footer>(
        _ title: S,
        selection: Binding<SelectionValue>,
        @PickerBuilder<SelectionValue> content: () -> C,
        @ViewBuilder footer: () -> Footer
    ) where Content == PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>, C: PickerContent, S: StringProtocol, Footer: View {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>(content: content(), footer: footer()),
            label: Text(title)
        )
    }

    @_disfavoredOverload
    nonisolated public init<C, S, Footer, Selection>(
        _ title: S,
        selection: Selection,
        @PickerBuilder<SelectionValue> content: () -> C,
        @ViewBuilder footer: () -> Footer
    ) where Content == PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>, C: PickerContent, S: StringProtocol, Footer: View, Selection: RandomAccessCollection, Selection.Element == Binding<SelectionValue> {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>(content: content(), footer: footer()),
            label: Text(title)
        )
    }

    nonisolated public init<C, Footer>(
        _ titleKey: LocalizedStringKey,
        selection: Binding<SelectionValue>,
        @PickerBuilder<SelectionValue> content: () -> C,
        @ViewBuilder footer: () -> Footer
    ) where Content == PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>, C: PickerContent, Footer: View {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>(content: content(), footer: footer()),
            label: Text(titleKey)
        )
    }

    nonisolated public init<C, Footer, Selection>(
        _ titleKey: LocalizedStringKey,
        selection: Selection,
        @PickerBuilder<SelectionValue> content: () -> C,
        @ViewBuilder footer: () -> Footer
    ) where Content == PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>, C: PickerContent, Footer: View, Selection: RandomAccessCollection, Selection.Element == Binding<SelectionValue> {
        self.init(
            selection: selection,
            content: PickerBuilder<SelectionValue>.ContentWithFooter<C, Footer>(content: content(), footer: footer()),
            label: Text(titleKey)
        )
    }
}
