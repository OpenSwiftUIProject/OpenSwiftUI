//
//  Menu.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Empty

@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

@available(OpenSwiftUI_v2_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
public struct Menu<Label, Content>: View where Label: View, Content: View {
    var label: Label
    var content: Content
    @State private var isPresented = false

    /// Creates a menu with a custom label.
    ///
    /// - Parameters:
    ///     - content: A group of menu items.
    ///     - label: A view describing the content of the menu.
    nonisolated public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {
        self.content = content()
        self.label = label()
    }

    /// Creates a menu that generates its label from a localized string key.
    ///
    /// - Parameters:
    ///     - titleKey: The key for the link's localized title, which describes
    ///         the contents of the menu.
    ///     - content: A group of menu items.
    nonisolated public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: () -> Content) where Label == Text {
        self.init(content: content) { Text(titleKey) }
    }

    /// Creates a menu that generates its label from a string.
    ///
    /// - Parameters:
    ///     - title: A string that describes the contents of the menu.
    ///     - content: A group of menu items.
    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, @ViewBuilder content: () -> Content) where Label == Text, S: StringProtocol {
        self.init(content: content) { Text(title) }
    }

    public var body: some View {
        EmptyView()
    }
}

@available(*, unavailable)
extension Menu: Sendable {}
