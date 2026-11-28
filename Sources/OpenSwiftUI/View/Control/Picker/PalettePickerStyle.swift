//
//  PalettePickerStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 942A6A7785AC4A31FDCBCBD2421A3CBB (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

@available(OpenSwiftUI_v5_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension PickerStyle where Self == PalettePickerStyle {
    /// A picker style that presents the options as a row of compact elements.
    ///
    /// - Note: When used outside of menus, this style is rendered as a
    /// segmented picker. If that is the intended usage, consider
    /// ``PickerStyle/segmented`` instead.
    ///
    /// For each option's label, use one symbol per item, if you add more than 6 options, the picker scrolls horizontally on iOS.
    ///
    /// The following example creates a palette picker:
    ///
    ///     enum Reaction: Identifiable, CaseIterable {
    ///         case thumbsup, thumbsdown, heart, questionMark
    ///         var id: Self { self }
    ///     }
    ///
    ///     @State private var selection: Reaction? = .none
    ///
    ///     var body: some View {
    ///         Menu("Reactions") {
    ///             Picker("Palette", selection: $selection) {
    ///                 Label("Thumbs up", systemImage: "hand.thumbsup")
    ///                     .tag(Reaction.thumbsup)
    ///                 Label("Thumbs down", systemImage: "hand.thumbsdown")
    ///                     .tag(Reaction.thumbsdown)
    ///                 Label("Like", systemImage: "heart")
    ///                     .tag(Reaction.heart)
    ///                 Label("Question mark", systemImage: "questionmark")
    ///                     .tag(Reaction.questionMark)
    ///             }
    ///             .pickerStyle(.palette)
    ///             Button("Reply...") { ... }
    ///         }
    ///     }
    ///
    /// Palette pickers will display the selection of untinted SF Symbols or
    /// template images by applying the system tint. For tinted SF Symbols, a
    /// stroke is outlined around the symbol upon selection. If you would like
    /// to supply a particular image (or SF Symbol) to signify selection, we
    /// suggest using ``PaletteSelectionEffect/custom``.
    /// This deactivates any system selection behavior, allowing the provided
    /// image to solely indicate selection instead.
    ///
    /// The following example creates a palette picker that disables the
    /// system selection behaviour:
    ///
    ///     Menu {
    ///         Picker("Palettes", selection: $selection) {
    ///             ForEach(palettes) { palette in
    ///                 Label(palette.title, systemImage: selection == palette ?
    ///                       "circle.dashed.inset.filled" : "circle.fill")
    ///                 .tint(palette.tint)
    ///                 .tag(palette)
    ///             }
    ///         }
    ///         .pickerStyle(.palette)
    ///         .paletteSelectionEffect(.custom)
    ///     } label: {
    ///         ...
    ///     }
    ///
    /// If a specific SF Symbol variant is preferable instead, use
    /// ``PaletteSelectionEffect/symbolVariant(_:)``:
    ///
    ///     Menu {
    ///         Picker("Flags", selection: $selectedFlag) {
    ///             ForEach(flags) { flag in
    ///                 Label(flag.title, systemImage: "flag")
    ///                     .tint(flag.color)
    ///                     .tag(flag)
    ///             }
    ///         }
    ///         .pickerStyle(.palette)
    ///         .paletteSelectionEffect(.symbolVariant(.slash))
    ///     } label: {
    ///         ...
    ///     }
    ///
    /// To apply this style to a picker, or to a view that contains pickers, use
    /// the ``View/pickerStyle(_:)`` modifier.
    @_alwaysEmitIntoClient
    public static var palette: PalettePickerStyle { .init() }
}

/// A picker style that presents the options as a row of compact elements.
///
/// You can also use ``PickerStyle/palette`` to construct this style.
@available(OpenSwiftUI_v5_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct PalettePickerStyle: PickerStyle {
    /// Creates a palette picker style.
    public init() {
        _openSwiftUIEmptyStub()
    }

    public static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value, inputs: inputs.base))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    public static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value, inputs: inputs.base))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }

    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<PalettePickerStyle, SelectionValue>
        @Attribute var titleVisibility: Visibility
        @Attribute var effect: PaletteSelectionEffect

        init(base: Attribute<_PickerValue<PalettePickerStyle, SelectionValue>>, inputs: _GraphInputs) {
            _base = base
            _titleVisibility = inputs.mapEnvironment(id: .menuTitleVisibility) { $0.menuTitleVisibility }
            _effect = inputs.mapEnvironment(id: .paletteSelectionEffect) { $0.paletteSelectionEffect }
        }

        var value: some View {
            ResolvedPicker(configuration: base.configuration)
                .pickerStyle(MenuPickerStyle(), in: .menu)
                .environment(\.displayMenuAsPalette, true)
                .labelStyle(.titleAndIcon)
                .transformPlatformItemList(LayoutPlatformItemListFlags.self) { list in
                    if titleVisibility == .hidden {
                        list.modify { $0.text = nil }
                    }
                }
                .platformItemSystemType(.palette(effect))
                #if os(iOS) || os(visionOS)
                .transformEnvironment(\.menuActionDismissBehavior) { behavior in
                    if behavior == .automatic { behavior = .disabled }
                }
                #endif
                .pickerStyle(SegmentedPickerStyle())
        }
    }
}

@available(*, unavailable)
extension PalettePickerStyle: Sendable {}

extension CachedEnvironment.ID {
    fileprivate static let menuTitleVisibility = Self()
    fileprivate static let paletteSelectionEffect = Self()
}

extension EnvironmentValues {
    var displayMenuAsPalette: Bool {
        get { self[DisplayMenuAsPaletteKey.self] }
        set { self[DisplayMenuAsPaletteKey.self] = newValue }
    }
}

private struct DisplayMenuAsPaletteKey: EnvironmentKey {
    static let defaultValue = false
}
