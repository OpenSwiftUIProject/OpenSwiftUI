//
//  PlainTextFieldStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

public import OpenSwiftUICore

// MARK: - TextFieldStyle + plain

@available(OpenSwiftUI_v1_0, *)
extension TextFieldStyle where Self == PlainTextFieldStyle {
    /// A text field style with no decoration.
    @_alwaysEmitIntoClient
    public static var plain: PlainTextFieldStyle {
        .init()
    }
}

// MARK: - PlainTextFieldStyle

/// A text field style with no decoration.
///
/// You can also use ``TextFieldStyle/plain`` to construct this style.
@available(OpenSwiftUI_v1_0, *)
public struct PlainTextFieldStyle: TextFieldStyle {
    public init() {}

    public func _body(configuration: TextField<Self._Label>) -> some View {
        BodyContent(configuration: configuration)
    }
}

@available(*, unavailable)
extension PlainTextFieldStyle: Sendable {}
