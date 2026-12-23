//
//  TextFieldStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - TextFieldStyle

/// A specification for the appearance and interaction of a text field.
@available(OpenSwiftUI_v1_0, *)
public protocol TextFieldStyle {
    associatedtype _Body: View

    @ViewBuilder
    func _body(configuration: TextField<Self._Label>) -> Self._Body

    typealias _Label = _TextFieldStyleLabel
}

// MARK: - _TextFieldStyleLabel

@available(OpenSwiftUI_v1_0, *)
nonisolated public struct _TextFieldStyleLabel: ViewAlias {
    public typealias Body = Never

    nonisolated init() {}
}

@available(*, unavailable)
extension _TextFieldStyleLabel: Sendable {}

// MARK: - View + textFieldStyle

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Sets the style for text fields within this view.
    nonisolated public func textFieldStyle<S>(_ style: S) -> some View where S: TextFieldStyle {
        modifier(TextFieldStyleModifier(style: style))
    }
}

// MARK: - ResolvedTextFieldStyle

struct ResolvedTextFieldStyle: StyleableView {
    var configuration: TextField<_TextFieldStyleLabel>

    static var defaultStyleModifier: TextFieldStyleModifier<DefaultTextFieldStyle> {
        TextFieldStyleModifier(style: DefaultTextFieldStyle())
    }
}

// MARK: - TextFieldStyleModifier

nonisolated struct TextFieldStyleModifier<Style>: StyleModifier where Style: TextFieldStyle {
    var style: Style

    init(style: Style) {
        self.style = style
    }

    @ViewBuilder
    func styleBody(configuration: TextField<_TextFieldStyleLabel>) -> Style._Body {
        style._body(configuration: configuration)
    }
}
