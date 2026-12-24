//
//  TextFieldLabelDisplayMode.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 634239DC8F595126B123D978E1958C96 (SwiftUI)

@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - ResolvedTextFieldLabelDisplayMode

enum ResolvedTextFieldLabelDisplayMode: Hashable {
    case automatic
    case leadingField
    case prompt
}

// MARK: - TextFieldLabelDisplayMode

protocol TextFieldLabelDisplayMode {
    static var resolved: ResolvedTextFieldLabelDisplayMode { get }
}

struct AutomaticTextFieldLabelDisplayMode: TextFieldLabelDisplayMode {
    static var resolved: ResolvedTextFieldLabelDisplayMode {
        .automatic
    }
}

struct LeadingFieldTextFieldLabelDisplayMode: TextFieldLabelDisplayMode {
    static var resolved: ResolvedTextFieldLabelDisplayMode {
        .leadingField
    }
}

struct FormTextFieldLabelDisplayMode: TextFieldLabelDisplayMode {
    static var resolved: ResolvedTextFieldLabelDisplayMode {
        #if os(macOS)
        isLinkedOnOrAfter(.v3) ? .leadingField : .automatic
        #else
        .automatic
        #endif
    }
}

// MARK: - HasTextFieldLabelDisplayMode

struct HasTextFieldLabelDisplayMode<Mode>: ViewInputPredicate where Mode: TextFieldLabelDisplayMode {
    static func evaluate(inputs: _GraphInputs) -> Bool {
        inputs.textFieldLabelDisplayMode == Mode.resolved
    }
}

// MARK: - TextFieldLabelDisplayModeModifier

private struct TextFieldLabelDisplayModeModifier<Mode>: PrimitiveViewModifier, _GraphInputsModifier where Mode: TextFieldLabelDisplayMode {
    static func _makeInputs(modifier: _GraphValue<Self>, inputs: inout _GraphInputs) {
        inputs.textFieldLabelDisplayMode = Mode.resolved
    }
}

// MARK: - _GraphInputs + textFieldLabelDisplayMode

extension _GraphInputs {
    private struct TextFieldLabelDisplayModeKey: GraphInput {
        static var defaultValue: ResolvedTextFieldLabelDisplayMode {
            .automatic
        }
    }

    var textFieldLabelDisplayMode: ResolvedTextFieldLabelDisplayMode {
        get { self[TextFieldLabelDisplayModeKey.self] }
        set { self[TextFieldLabelDisplayModeKey.self] = newValue }
    }
}

// MARK: - View + textFieldLabelDisplayMode

extension View {
    func textFieldLabelDisplayMode<Mode>(_ mode: Mode) -> some View where Mode: TextFieldLabelDisplayMode {
        modifier(TextFieldLabelDisplayModeModifier<Mode>())
    }
}
