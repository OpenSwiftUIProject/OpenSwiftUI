//
//  MenuButton.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - MenuButton

/// A button that displays a menu containing a list of choices when pressed.
@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Use `Menu` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct MenuButton<Label, Content>: View where Label: View, Content: View {
    var label: Label
    var content: Content

    /// Creates an instance of `MenuButton` with a given label and content
    /// to present to the user.
    ///
    /// - Parameters:
    ///   - label: Describes the purpose of this `MenuButton`.
    ///   - content: The content to present to the user when the `MenuButton` is
    ///     interacted with.
    nonisolated public init(label: Label, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    @MainActor
    @preconcurrency
    public var body: some View {
        ResolvedMenuButton(configuration: _MenuButtonStyleConfiguration())
            .viewAlias(_MenuButtonStyleConfiguration.Label.self) {
                label
            }
            .viewAlias(_MenuButtonStyleConfiguration.Content.self) {
                content
            }
            .modifier(
                MenuButtonStyleWriter(style: SubmenuMenuButtonStyle())
                    .requiring(MenuStyleContext.self)
            )
    }
}

@available(*, unavailable)
extension MenuButton: Sendable {}

// MARK: - MenuButton + Text

@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Use `Menu` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension MenuButton where Label == Text {
    /// Creates an instance of `MenuButton` with a given localized title and
    /// content to be presented to the user.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the localized title of `self`, describing
    ///     its purpose.
    ///   - content: The content to present to the user when the `MenuButton` is
    ///     interacted with.
    nonisolated public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(label: Text(titleKey), content: content)
    }

    /// Creates an instance of `MenuButton` with a given title and content to
    /// be presented to the user.
    ///
    /// - Parameters:
    ///   - title: The title of `self`, describing its purpose.
    ///   - content: The content to present to the user when the `MenuButton` is
    ///     interacted with.
    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, @ViewBuilder content: () -> Content) where S: StringProtocol {
        self.init(label: Text(title), content: content)
    }
}
