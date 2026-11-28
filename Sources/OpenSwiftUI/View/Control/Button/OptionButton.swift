//
//  OptionButton.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 7CAF9A9E3EC5E560AA15EDD14CFFB121 (SwiftUI)

#if os(macOS)
import COpenSwiftUI
#endif
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - OptionButton

struct OptionButton<Label>: View where Label: View {
    var label: Label
    var isSelected: ToggleState
    var onSelect: () -> Void

    init(_ label: Label, isSelected: ToggleState, onSelect: @escaping () -> Void) {
        self.label = label
        self.isSelected = isSelected
        self.onSelect = onSelect
    }

    init<Value>(_ label: Label, representedValue: Value, selection: [Binding<Value>]) where Value: Equatable {
        self.init(label, isSelected: ToggleState.stateFor(item: representedValue, in: selection)) {
            for binding in selection {
                binding.wrappedValue = representedValue
            }
        }
    }

    var body: some View {
        #if os(macOS)
        Button(action: onSelect) {
            label.buttonStyle(.automatic)
        }
        .buttonStyle(RadioButtonStyle(isSelected: isSelected))
        .accessibilityConfiguration(AccessibilityToggleModifier.Radio(isSelected))
        #else
        EmptyView()
        #endif
    }
}

#if os(macOS)
// MARK: - RadioButtonStyle

private struct RadioButtonStyle: ButtonStyle {
    var isSelected: ToggleState
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused

    func makeBody(configuration: Configuration) -> some View {
        LabeledContent {
            Radio(
                isSelected: isSelected,
                isPressed: configuration.isPressed,
                isEnabled: isEnabled,
                isFocused: isFocused
            )
            .contentShape(Rectangle())
            .alignmentGuide(.firstTextBaseline) { $0[.bottom] }
            .fixedSize()
        } label: {
            configuration.label
        }
        .styleContext(FormBoxStyleContext(), if: StyleContextAcceptsPredicate<RadioGroupStyleContext>())
        .contentShape(Rectangle())
        .focusable(false, onFocusChange: { _ in })
        .transformPreference(PreferredDisabledFocusEffectKey.self) { $0 = true }
    }
}

// MARK: - Radio

private struct Radio: NSViewRepresentable {
    let isSelected: ToggleState
    let isPressed: Bool
    let isEnabled: Bool
    let isFocused: Bool

    func makeNSView(context: Context) -> FocusRingNSButton {
        let view = FocusRingNSButton(radioButtonWithTitle: "", target: nil, action: nil)
        view.imagePosition = .imageOnly
        view.ignoreHitTest = true
        view.setAccessibilityElement(false)
        view.cell?.setAccessibilityElement(false)
        view.allowsMixedState = true
        return view
    }

    func updateNSView(_ nsView: FocusRingNSButton, context: Context) {
        nsView.state = switch isSelected {
        case .on: .on
        case .off: .off
        case .mixed: .mixed
        }
        nsView.isEnabled = isEnabled
        nsView.canShowFocusRing = isSelected == .on
        nsView.focused = isFocused
        nsView.highlight(isPressed)
    }
}
#endif
