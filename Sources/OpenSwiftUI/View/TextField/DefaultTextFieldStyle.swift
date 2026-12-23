//
//  DefaultTextFieldStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - TextFieldStyle + automatic

@available(OpenSwiftUI_v1_0, *)
extension TextFieldStyle where Self == DefaultTextFieldStyle {
    /// The default text field style, based on the text field's context.
    ///
    /// The default style represents the recommended style based on the
    /// current platform and the text field's context within the view hierarchy.
    @_alwaysEmitIntoClient
    public static var automatic: DefaultTextFieldStyle {
        .init()
    }
}

// MARK: - DefaultTextFieldStyle

/// The default text field style, based on the text field's context.
///
/// You can also use ``TextFieldStyle/automatic`` to construct this style.
@available(OpenSwiftUI_v1_0, *)
public struct DefaultTextFieldStyle: TextFieldStyle {
    public init() {}

    public func _body(configuration: TextField<Self._Label>) -> _Body {
        _Body(configuration: configuration)
    }

    @MainActor
    @preconcurrency
    public struct _Body: View {
        var configuration: TextField<_TextFieldStyleLabel>

        @MainActor
        @preconcurrency
        public var body: some View {
            #if os(macOS)
            configuration
                .modifier(
                    TextFieldStyleModifier(style: PlatformItemListTextFieldStyle())
                        .requiring(IsPlatformItemListSourcePredicate.self)
                )
                .modifier(
                    TextFieldStyleModifier(style: PlainTextFieldStyle())
                        .requiring(AnyListStyleContext.self)
                )
                .modifier(
                    TextFieldStyleModifier(style: PlainTextFieldStyle())
                        .requiring(TableStyleContext.self)
                )
                .modifier(
                    TextFieldStyleModifier(style: GroupedFormTextFieldStyle())
                        .requiring(GroupedFormStyleContext.self)
                )
                .modifier(
                    TextFieldStyleModifier(style: AutomaticBorderTextFieldStyle())
                )
            #else
            configuration
                .modifier(
                    TextFieldStyleModifier(style: PlatformItemListTextFieldStyle())
                        .requiring(IsPlatformItemListSourcePredicate.self)
                )
                .modifier(
                    TextFieldStyleModifier(style: PlainTextFieldStyle())
                )
            #endif
        }
    }
}

@available(*, unavailable)
extension DefaultTextFieldStyle: Sendable {}

@available(*, unavailable)
extension DefaultTextFieldStyle._Body: Sendable {}
