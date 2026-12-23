//
//  SquareBorderTextFieldStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

public import OpenSwiftUICore

// MARK: - TextFieldStyle + squareBorder

@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension TextFieldStyle where Self == SquareBorderTextFieldStyle {
    /// A text field style with a system-defined square border.
    @_alwaysEmitIntoClient
    public static var squareBorder: SquareBorderTextFieldStyle {
        .init()
    }
}

// MARK: - SquareBorderTextFieldStyle

/// A text field style with a system-defined square border.
///
/// You can also use ``TextFieldStyle/squareBorder`` to construct this style.
@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct SquareBorderTextFieldStyle: TextFieldStyle {
    public init() {}

    public func _body(configuration: TextField<Self._Label>) -> some View {
        BodyContent(configuration: configuration)
    }

    #if !os(macOS)
    struct BodyContent: View {
        var configuration: TextField<_TextFieldStyleLabel>

        var body: some View {
            EmptyView()
        }
    }
    #endif
}

@available(*, unavailable)
extension SquareBorderTextFieldStyle: Sendable {}
