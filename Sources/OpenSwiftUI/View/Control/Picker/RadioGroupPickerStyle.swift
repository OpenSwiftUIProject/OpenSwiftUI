//
//  RadioGroupPickerStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: BE44ACA3C2CA04FDF50C9B05CC2C0476 (SwiftUI)

import OpenAttributeGraphShims
@_spi(Private)
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

#if os(macOS)
import COpenSwiftUI
#endif

// MARK: - HorizintolControlGroupingItemKey

struct HorizintolControlGroupingItemKey: LayoutValueKey {
    static let defaultValue: Bool = false
}

// MARK: - PickerStyle + RadioGroup

@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension PickerStyle where Self == RadioGroupPickerStyle {
    /// A picker style that presents the options as a group of radio buttons.
    ///
    /// Use this style when there are two to five options. Consider using
    /// ``PickerStyle/menu`` when there are more than five options.
    ///
    /// For each option's label, use sentence-style capitalization without
    /// ending punctuation, like a period or colon.
    ///
    /// To apply this style to a picker, or to a view that contains pickers, use
    /// the ``View/pickerStyle(_:)`` modifier.
    @_alwaysEmitIntoClient
    public static var radioGroup: RadioGroupPickerStyle { .init() }
}

// MARK: - RadioGroupPickerStyle

/// A picker style that presents the options as a group of radio buttons.
///
/// You can also use ``PickerStyle/radioGroup`` to construct this style.
@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct RadioGroupPickerStyle: PickerStyle {
    /// Creates a radio group picker style.
    public init() {
        _openSwiftUIEmptyStub()
    }

    public static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        #if os(macOS)
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    public static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        #if os(macOS)
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    #if os(macOS)
    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<RadioGroupPickerStyle, SelectionValue>

        var value: some View {
            RadioGroupPicker(configuration: base.configuration)
        }
    }
    #endif
}

@available(*, unavailable)
extension RadioGroupPickerStyle: Sendable {}

@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    /// Sets the style for radio group style pickers within this view to be
    /// horizontally positioned with the radio buttons inside the layout.
    ///
    /// Use `horizontalRadioGroupLayout()` to configure the visual layout of
    /// radio buttons in a ``Picker`` so that the radio buttons are arranged
    /// horizontally in the view.
    ///
    /// The example below shows two ``Picker`` controls configured as radio
    /// button groups; the first group shows the default vertical layout; the
    /// second group shows the effect of `horizontalRadioGroupLayout()` which
    /// renders the radio buttons horizontally.
    ///
    ///     struct HorizontalRadioGroupLayout: View {
    ///         @State private var selected = 1
    ///         var body: some View {
    ///             VStack(spacing: 20) {
    ///                 Picker(selection: $selected, label: Text("Favorite Color")) {
    ///                     Text("Red").tag(1)
    ///                     Text("Green").tag(2)
    ///                     Text("Blue").tag(3)
    ///                     Text("Other").tag(4)
    ///                 }
    ///                 .pickerStyle(.radioGroup)
    ///
    ///                 Picker(selection: $selected, label: Text("Favorite Color")) {
    ///                     Text("Red").tag(1)
    ///                     Text("Green").tag(2)
    ///                     Text("Blue").tag(3)
    ///                     Text("Other").tag(4)
    ///                 }
    ///                 .pickerStyle(.radioGroup)
    ///                 .horizontalRadioGroupLayout()
    ///             }
    ///             .padding(20)
    ///             .border(Color.gray)
    ///         }
    ///     }
    ///
    /// ![A screenshot showing radio button groups laid out horizontally and
    /// vertically.](OpenSwiftUI-view-horizontalRadioGroupLayout)
    nonisolated public func horizontalRadioGroupLayout() -> some View {
        #if os(macOS)
        radioGroupLayout(_HStackLayout())
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }
}

#if os(macOS)
// MARK: - _RadioGroupPickerStyle

struct _RadioGroupPickerStyle: PickerStyle {
    static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeView(view: body, inputs: inputs)
    }

    static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        let body = _GraphValue(Body(base: value.value))
        return Body<SelectionValue>.Value._makeViewList(view: body, inputs: inputs)
    }

    private struct Body<SelectionValue>: Rule where SelectionValue: Hashable {
        @Attribute var base: _PickerValue<_RadioGroupPickerStyle, SelectionValue>

        var value: some View {
            RadioGroupPicker(configuration: base.configuration)
        }
    }
}

// MARK: - RadioGroupPicker

private struct RadioGroupPicker<SelectionValue>: View where SelectionValue: Hashable {
    var configuration: PickerStyleConfiguration<SelectionValue>
    @Environment(\.layoutDirection) private var layoutDirection

    var body: some View {
        Group(subviews: configuration.content) { children in
            RadioGroupPickerView(
                selection: configuration.$selection,
                multiSelection: configuration.multiSelection,
                layoutDirection: layoutDirection,
                label: configuration.label,
                subviews: children
            )
        }
    }
}

// MARK: - RadioGroupPickerView

private struct RadioGroupPickerView<SelectionValue>: View where SelectionValue: Hashable {
    var selection: Binding<SelectionValue>
    var multiSelection: [Binding<SelectionValue>]
    var layoutDirection: LayoutDirection
    var label: PickerStyleConfiguration<SelectionValue>.Label
    var subviews: SubviewsCollection
    @FocusState private var isFocused: Bool

    var body: some View {
        ResolvedRadioGroupPicker(
            radioContent: OptionButtonCollection(subviews: subviews, selection: multiSelection),
            moveCommandAction: moveCommandAction(children: subviews)
        )
        .focused($isFocused)
        .onChange(of: selection.wrappedValue) {
            if isFocused {
                NSWindow._postActiveFirstResponderChanged()
            }
        }
        .viewAlias(ResolvedRadioGroupPicker.Label.self) { label }
    }

    func moveCommandAction(children: SubviewsCollection) -> (MoveCommandDirection) -> Void {
        { [selection, layoutDirection] direction in
            guard var index = children.base.tagIndex(selection.wrappedValue) else { return }
            let direction = Self.convert(direction, for: layoutDirection)
            repeat {
                switch direction {
                case .up, .left:
                    guard index != children.startIndex else { return }
                    index -= 1
                case .down, .right:
                    guard index != children.endIndex - 1 else { return }
                    index += 1
                }
            } while !children[index][IsSelectionEnabledTraitKey.self]
            if let tag = children[index].base.traits.tag(for: SelectionValue.self) {
                selection.wrappedValue = tag
            }
        }
    }

    static func convert(_ direction: MoveCommandDirection, for layoutDirection: LayoutDirection) -> MoveCommandDirection {
        guard layoutDirection == .rightToLeft else { return direction }
        return switch direction {
        case .left: .right
        case .right: .left
        default: direction
        }
    }
}

// MARK: - OptionButtonCollection

private class AnyOptionButtonCollection: RandomAccessCollection {
    typealias Index = Int
    typealias Element = OptionButtonElement
    typealias Indices = Range<Int>

    var startIndex: Int { _openSwiftUIBaseClassAbstractMethod() }
    var endIndex: Int { _openSwiftUIBaseClassAbstractMethod() }
    subscript(index: Int) -> Element { _openSwiftUIBaseClassAbstractMethod() }
}

private final class OptionButtonCollection<SelectionValue>: AnyOptionButtonCollection where SelectionValue: Hashable {
    let subviews: SubviewsCollection
    let selection: [Binding<SelectionValue>]

    init(subviews: SubviewsCollection, selection: [Binding<SelectionValue>]) {
        self.subviews = subviews
        self.selection = selection
    }

    override var startIndex: Int { subviews.startIndex }
    override var endIndex: Int { subviews.endIndex }

    override subscript(index: Int) -> OptionButtonElement {
        let item = subviews[index]
        let button: OptionButton<Subview>
        let isDisabled: Bool
        if let tag = item.base.traits.tag(for: SelectionValue.self) {
            button = OptionButton(item, representedValue: tag, selection: selection)
            isDisabled = !item[IsSelectionEnabledTraitKey.self]
        } else {
            button = OptionButton(item, isSelected: .off, onSelect: {})
            isDisabled = true
        }
        return OptionButtonElement(
            optionButton: button,
            isDisabled: isDisabled,
            isAuxiliaryContent: item.base.traits.isAuxiliaryContent,
            keyboardShortcut: item[KeyboardShortcutPickerOptionTraitKey.self]
        )
    }
}

// MARK: - OptionButtonElement

private struct OptionButtonElement: View {
    var optionButton: OptionButton<Subview>
    let isDisabled: Bool
    let isAuxiliaryContent: Bool
    let keyboardShortcut: KeyboardShortcut?

    var body: some View {
        if isAuxiliaryContent {
            optionButton.label
        } else {
            optionButton
                .disabled(isDisabled)
                .keyboardShortcut(keyboardShortcut)
        }
    }
}

// MARK: - RadioGroupStyle

private protocol RadioGroupStyle {
    associatedtype Body: View
    @ViewBuilder func makeBody(configuration: ResolvedRadioGroupPicker) -> Body
}

private struct RadioGroupStyleModifier<Style>: StyleModifier where Style: RadioGroupStyle {
    var style: Style

    func styleBody(configuration: ResolvedRadioGroupPicker) -> some View {
        style.makeBody(configuration: configuration)
    }
}

extension View {
    nonisolated fileprivate func radioGroupLayout<Layout>(_ layout: Layout) -> some View where Layout: _VariadicView.ViewRoot {
        radioGroupStyle(LayoutRadioGroupStyle(layout: layout))
    }

    nonisolated fileprivate func radioGroupStyle<Style>(_ style: Style) -> some View where Style: RadioGroupStyle {
        modifier(RadioGroupStyleModifier(style: style))
    }

    nonisolated fileprivate func radioGroupStyle<Style, Context>(_ style: Style, in context: Context) -> some View where Style: RadioGroupStyle, Context: StyleContext {
        modifier(RadioGroupStyleModifier(style: style).requiring(Context.self))
    }
}

// MARK: - ResolvedRadioGroupPicker

private struct ResolvedRadioGroupPicker: StyleableView {
    struct Label: ViewAlias {}
    var label = Label()
    var radioContent: AnyOptionButtonCollection
    var moveCommandAction: (MoveCommandDirection) -> Void

    var configuration: Self { self }

    static var defaultStyleModifier: RadioGroupStyleModifier<AutomaticRadioGroupStyle> {
        .init(style: AutomaticRadioGroupStyle())
    }
}

// MARK: - AutomaticRadioGroupStyle

private struct AutomaticRadioGroupStyle: RadioGroupStyle {
    func makeBody(configuration: ResolvedRadioGroupPicker) -> some View {
        configuration
            .radioGroupStyle(GroupedFormRadioGroupStyle(), in: .groupedForm)
            .radioGroupStyle(LayoutRadioGroupStyle(layout: _VStackLayout(alignment: .leading, spacing: 4)))
    }
}

// MARK: - LayoutRadioGroupStyle

private struct LayoutRadioGroupStyle<Layout>: RadioGroupStyle where Layout: _VariadicView.ViewRoot {
    var layout: Layout

    func makeBody(configuration: ResolvedRadioGroupPicker) -> some View {
        LabeledContent {
            _VariadicView.Tree(layout) {
                ForEach(configuration.radioContent.indices, id: \.self) {
                    configuration.radioContent[$0]
                }
            }
            .focusable(options: [.platformItemDrawsFocusRingMask, .preventNavigationToSubviews])
            .onMoveCommand(perform: configuration.moveCommandAction)
            .accessibilityConfiguration(AccessibilityRadioGroupModifier())
        } label: {
            configuration.label
        }
        .styleContext(RadioGroupStyleContext())
    }
}

// MARK: - GroupedFormRadioGroupStyle

private struct GroupedFormRadioGroupStyle: RadioGroupStyle {
    func makeBody(configuration: ResolvedRadioGroupPicker) -> some View {
        LabeledContent {
            ForEach(configuration.radioContent.indices, id: \.self) {
                configuration.radioContent[$0].multilineTextAlignment(.leading)
            }
            .layoutValue(key: HorizintolControlGroupingItemKey.self, value: true)
        } label: {
            configuration.label
        }
        .focusable(options: [.platformItemDrawsFocusRingMask, .preventNavigationToSubviews])
        .onMoveCommand(perform: configuration.moveCommandAction)
        .accessibilityConfiguration(AccessibilityRadioGroupModifier())
    }
}
#endif
