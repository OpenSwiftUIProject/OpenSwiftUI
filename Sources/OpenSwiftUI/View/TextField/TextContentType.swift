//
//  TextContentType.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: A57426BCAFBA56247D99DE71B3917628 (SwiftUI)

public import OpenSwiftUICore
#if os(iOS) || os(visionOS)
public import UIKit
#elseif os(macOS)
public import AppKit
#endif

// MARK: - View + textContentType

#if os(iOS) || os(visionOS)
extension View {
    /// Sets the text content type for this view, which the system uses to
    /// offer suggestions while the user enters text on an iOS or tvOS device.
    ///
    /// Use this method to set the content type for input text.
    /// For example, you can configure a ``TextField`` for the entry of email
    /// addresses:
    ///
    ///     TextField("Enter your email", text: $emailAddress)
    ///         .textContentType(.emailAddress)
    ///
    /// - Parameter textContentType: One of the content types available in the
    ///   [UITextContentType](https://developer.apple.com/documentation/uikit/uitextcontenttype)
    ///   structure that identify the semantic meaning expected for a text-entry
    ///   area. These include support for email addresses, location names, URLs,
    ///   and telephone numbers, to name just a few.
    @available(OpenSwiftUI_v1_0, *)
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @inlinable
    nonisolated public func textContentType(_ textContentType: UITextContentType?) -> some View {
        environment(\.textContentType, textContentType?.rawValue)
    }
}
#elseif os(macOS)
extension View {
    /// Sets the text content type for this view, which the system uses to
    /// offer suggestions while the user enters text on macOS.
    ///
    /// Use this method to set the content type for input text.
    /// For example, you can configure a ``TextField`` for the entry of a
    /// username:
    ///
    ///     TextField("Enter your username", text: $username)
    ///         .textContentType(.username)
    ///
    /// - Parameter textContentType: One of the content types available in the
    ///   [NSTextContentType](https://developer.apple.com/documentation/appkit/nstextcontenttype)
    ///   structure that identify the semantic meaning expected for a text-entry
    ///   area.
    @available(OpenSwiftUI_v2_0, *)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    @inlinable
    nonisolated public func textContentType(_ textContentType: NSTextContentType?) -> some View {
        environment(\.textContentType, textContentType?.rawValue)
    }
}
#endif

// MARK: - EnvironmentValues + textContentType

@available(OpenSwiftUI_v1_0, *)
extension EnvironmentValues {
    @usableFromInline
    var textContentType: String? {
        get { self[TextContentTypeKey.self] }
        set { self[TextContentTypeKey.self] = newValue }
    }
}

private struct TextContentTypeKey: EnvironmentKey {
    static let defaultValue: String? = nil
}
