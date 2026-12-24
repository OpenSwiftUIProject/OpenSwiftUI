//
//  RoundedBorderTextFieldStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

public import OpenSwiftUICore

// MARK: - TextFieldStyle + roundedBorder

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension TextFieldStyle where Self == RoundedBorderTextFieldStyle {
    /// A text field style with a system-defined rounded border.
    @_alwaysEmitIntoClient
    public static var roundedBorder: RoundedBorderTextFieldStyle {
        .init()
    }
}

// MARK: - RoundedBorderTextFieldStyle

/// A text field style with a system-defined rounded border.
///
/// You can also use ``TextFieldStyle/roundedBorder`` to construct this style.
@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct RoundedBorderTextFieldStyle: TextFieldStyle {
    public init() {}

    public func _body(configuration: TextField<Self._Label>) -> some View {
        BodyContent(configuration: configuration)
    }
}

@available(*, unavailable)
extension RoundedBorderTextFieldStyle: Sendable {}
