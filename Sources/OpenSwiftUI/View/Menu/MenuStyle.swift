//
//  MenuStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - MenuStyle

/// A type that applies standard interaction behavior and a custom appearance
/// to all menus within a view hierarchy.
///
/// To configure the current menu style for a view hierarchy, use the
/// ``View/menuStyle(_:)`` modifier.
@available(OpenSwiftUI_v2_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
@preconcurrency
@MainActor
public protocol MenuStyle {
    /// A view that represents the body of a menu.
    associatedtype Body: View

    /// Creates a view that represents the body of a menu.
    ///
    /// - Parameter configuration: The properties of the menu.
    ///
    /// The system calls this method for each ``Menu`` instance in a view
    /// hierarchy where this style is the current menu style.
    @ViewBuilder
    @MainActor
    @preconcurrency
    func makeBody(configuration: Self.Configuration) -> Self.Body

    /// The properties of a menu.
    typealias Configuration = MenuStyleConfiguration
}

// MARK: - MenuStyleConfiguration

/// A configuration of a menu.
///
/// Use the ``Menu/init(_:)`` initializer of ``Menu`` to create an
/// instance using the current menu style, which you can modify to create a
/// custom style.
///
/// For example, the following code creates a new, custom style that adds a red
/// border to the current menu style:
///
///     struct RedBorderMenuStyle: MenuStyle {
///         func makeBody(configuration: Configuration) -> some View {
///             Menu(configuration)
///                 .border(Color.red)
///         }
///     }
@available(OpenSwiftUI_v2_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
public struct MenuStyleConfiguration {
    /// A type-erased label of a menu.
    @MainActor
    @preconcurrency
    public struct Label: ViewAlias {
        public typealias Body = Never

        nonisolated package init() {
            _openSwiftUIEmptyStub()
        }
    }

    /// A type-erased content of a menu.
    @MainActor
    @preconcurrency
    public struct Content: ViewAlias {
        public typealias Body = Never

        nonisolated package init() {
            _openSwiftUIEmptyStub()
        }
    }

    @_spi(Private)
    public var label: Label {
        Label()
    }

    @_spi(Private)
    public var content: Content {
        Content()
    }

    @_spi(Private)
    public var primaryAction: (() -> Void)?

    @_spi(Private)
    public var onPresentationChanged: ((Bool) -> Void)?

    nonisolated init(
        primaryAction: (() -> Void)? = nil,
        onPresentationChanged: ((Bool) -> Void)? = nil
    ) {
        self.primaryAction = primaryAction
        self.onPresentationChanged = onPresentationChanged
    }
}

@available(*, unavailable)
extension MenuStyleConfiguration: Sendable {}

@available(*, unavailable)
extension MenuStyleConfiguration.Label: Sendable {}

@available(*, unavailable)
extension MenuStyleConfiguration.Content: Sendable {}

// MARK: - View + menuStyle

@available(OpenSwiftUI_v2_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension View {
    /// Sets the style for menus within this view.
    ///
    /// To set a specific style for all menu instances within a view, use the
    /// `menuStyle(_:)` modifier:
    ///
    ///     Menu("PDF") {
    ///         Button("Open in Preview", action: openInPreview)
    ///         Button("Save as PDF", action: saveAsPDF)
    ///     }
    ///     .menuStyle(ButtonMenuStyle())
    ///
    nonisolated public func menuStyle<S>(_ style: S) -> some View where S: MenuStyle {
        modifier(MenuStyleModifier(style: style))
    }

    func menuStyle<S, Context>(_ style: S, in context: Context) -> some View where S: MenuStyle, Context: StyleContext {
        modifier(MenuStyleModifier(style: style).requiring(Context.self))
    }
}

// MARK: - ResolvedMenuStyle

struct ResolvedMenuStyle: StyleableView {
    static var defaultStyleModifier: MenuStyleModifier<DefaultMenuStyle> {
        MenuStyleModifier(style: DefaultMenuStyle())
    }

    var configuration: MenuStyleConfiguration

    var body: some View {
        Menu(configuration)
            .accessibilityConfiguration(AccessibilityMenuModifier(configuration: configuration))
    }
}

// MARK: - MenuStyleModifier

struct MenuStyleModifier<Style>: StyleModifier where Style: MenuStyle {
    var style: Style

    init(style: Style) {
        self.style = style
    }

    func styleBody(configuration: MenuStyleConfiguration) -> Style.Body {
        style.makeBody(configuration: configuration)
    }
}

// MARK: - AccessibilityMenuModifier

struct AccessibilityMenuModifier<Content>: AccessibilityConfigurationModifier where Content: View {
    var configuration: MenuStyleConfiguration

    func body(content: Content) -> some View {
        #if os(macOS)
        var view = content.accessibility(
            AccessibilityProperties.TraitsKey.self,
            .init(adding: [.isButton, .isPopupButton])
        )
        #else
        var view = content
            .accessibilityShowsLargeContentViewer(.placeholder) {
                configuration.label
            }
            .accessibilityCombinedElement(
                options: .includeHiddenChild,
                ignoredTraits: [.isImage, .isStaticText]
            )
            .accessibilityAddTraits([.isButton, .isPopupButton])
        #endif
        if let primaryAction = configuration.primaryAction {
            view = view.accessibilityAction(.default, primaryAction)
        }
        return view
    }
}
