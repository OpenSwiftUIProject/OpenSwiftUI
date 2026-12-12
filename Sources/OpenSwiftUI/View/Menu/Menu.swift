//
//  Menu.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#if canImport(DeveloperToolsSupport)
public import DeveloperToolsSupport
#endif
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - Menu

/// A control for presenting a menu of actions.
///
/// The following example presents a menu of three buttons and a submenu, which
/// contains three buttons of its own.
///
///     Menu("Actions") {
///         Button("Duplicate", action: duplicate)
///         Button("Rename", action: rename)
///         Button("Delete…", action: delete)
///         Menu("Copy") {
///             Button("Copy", action: copy)
///             Button("Copy Formatted", action: copyFormatted)
///             Button("Copy Library Path", action: copyPath)
///         }
///     }
///
/// You can create the menu's title with a ``LocalizedStringKey``, as seen in
/// the previous example, or with a view builder that creates multiple views,
/// such as an image and a text view:
///
///     Menu {
///         Button("Open in Preview", action: openInPreview)
///         Button("Save as PDF", action: saveAsPDF)
///     } label: {
///         Label("PDF", systemImage: "doc.fill")
///     }
///
/// To support subtitles on menu items, initialize your `Button` with a view
/// builder that creates multiple `Text` views where the first text represents
/// the title and the second text represents the subtitle. The same approach
/// applies to other controls such as `Toggle`:
///
///     Menu {
///         Button(action: openInPreview) {
///             Text("Open in Preview")
///             Text("View the document in Preview")
///         }
///         Button(action: saveAsPDF) {
///             Text("Save as PDF")
///             Text("Export the document as a PDF file")
///         }
///     } label: {
///         Label("PDF", systemImage: "doc.fill")
///     }
///
/// > Note: This behavior does not apply to buttons outside of a menu's content.
///
/// ### Primary action
///
/// Menus can be created with a custom primary action. The primary action will
/// be performed when the user taps or clicks on the body of the control, and
/// the menu presentation will happen on a secondary gesture, such as on
/// long press or on click of the menu indicator. The following example creates
/// a menu that adds bookmarks, with advanced options that are presented in a
/// menu.
///
///     Menu {
///         Button(action: addCurrentTabToReadingList) {
///             Label("Add to Reading List", systemImage: "eyeglasses")
///         }
///         Button(action: bookmarkAll) {
///             Label("Add Bookmarks for All Tabs", systemImage: "book")
///         }
///         Button(action: show) {
///             Label("Show All Bookmarks", systemImage: "books.vertical")
///         }
///     } label: {
///         Label("Add Bookmark", systemImage: "book")
///     } primaryAction: {
///         addBookmark()
///     }
///
/// ### Styling menus
///
/// Use the ``View/menuStyle(_:)`` modifier to change the style of all menus
/// in a view. The following example shows how to apply a custom style:
///
///     Menu("Editing") {
///         Button("Set In Point", action: setInPoint)
///         Button("Set Out Point", action: setOutPoint)
///     }
///     .menuStyle(EditingControlsMenuStyle())
///
@available(OpenSwiftUI_v2_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
public struct Menu<Label, Content>: View where Label: View, Content: View {
    var label: Label
    var content: Content
    var primaryAction: (() -> Void)?
    var onPresentationChanged: ((Bool) -> Void)?

    @MainActor
    @preconcurrency
    public var body: some View {
        ResolvedMenuStyle(
            configuration: MenuStyleConfiguration(
                primaryAction: primaryAction,
                onPresentationChanged: onPresentationChanged
            )
        )
        .viewAlias(MenuStyleConfiguration.Label.self) {
            label
        }
        .viewAlias(MenuStyleConfiguration.Content.self) {
            content.styleContext(.menu)
        }
        .menuStyle(PlatformItemListMenuStyle(), in: .menu)
        #if os(macOS)
        .dynamicToolbarStyleContext()
        .allowsWindowActivationEvents(true)
        #else
        // TODO: Apply SharingPickerHostModifier.
        #endif
    }
}

@available(*, unavailable)
extension Menu: Sendable {}

// MARK: - Menu Initializers

@available(OpenSwiftUI_v2_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension Menu {
    /// Creates a menu with a custom label.
    ///
    /// - Parameters:
    ///     - content: A group of menu items.
    ///     - label: A view describing the content of the menu.
    nonisolated public init(
        @ViewBuilder content: () -> Content,
        @ViewBuilder label: () -> Label
    ) {
        self.label = label()
        self.content = content()
        self.primaryAction = nil
        self.onPresentationChanged = nil
    }

    /// Creates a menu that generates its label from a localized string key.
    ///
    /// - Parameters:
    ///     - titleKey: The key for the link's localized title, which describes
    ///         the contents of the menu.
    ///     - content: A group of menu items.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        @ViewBuilder content: () -> Content
    ) where Label == Text {
        self.init(content: content) {
            Text(titleKey)
        }
    }

    /// Creates a menu that generates its label from a string.
    ///
    /// - Parameters:
    ///     - title: A string that describes the contents of the menu.
    ///     - content: A group of menu items.
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        @ViewBuilder content: () -> Content
    ) where Label == Text, S: StringProtocol {
        self.init(content: content) {
            Text(title)
        }
    }
}

@available(OpenSwiftUI_v3_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension Menu {
    /// Creates a menu with a custom primary action and custom label.
    ///
    /// - Parameters:
    ///   - content: A group of menu items.
    ///   - label: A view describing the content of the menu.
    ///   - primaryAction: The action to perform on primary
    ///     interaction with the menu.
    nonisolated public init(
        @ViewBuilder content: () -> Content,
        @ViewBuilder label: () -> Label,
        primaryAction: @escaping () -> Void
    ) {
        self.label = label()
        self.content = content()
        self.primaryAction = primaryAction
        self.onPresentationChanged = nil
    }

    /// Creates a menu with a custom primary action that generates its label
    /// from a localized string key.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the link's localized title, which describes
    ///     the contents of the menu.
    ///   - content: A group of menu items.
    ///   - primaryAction: The action to perform on primary
    ///     interaction with the menu.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        @ViewBuilder content: () -> Content,
        primaryAction: @escaping () -> Void
    ) where Label == Text {
        self.init(content: content, label: { Text(titleKey) }, primaryAction: primaryAction)
    }

    /// Creates a menu with a custom primary action that generates its label
    /// from a string.
    ///
    /// To create the label with a localized string key, use
    /// `Menu(_:content:primaryAction:)` instead.
    ///
    /// - Parameters:
    ///   - title: A string that describes the contents of the menu.
    ///   - content: A group of menu items.
    ///   - primaryAction: The action to perform on primary
    ///     interaction with the menu.
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        @ViewBuilder content: () -> Content,
        primaryAction: @escaping () -> Void
    ) where Label == Text, S: StringProtocol {
        self.init(content: content, label: { Text(title) }, primaryAction: primaryAction)
    }
}

@available(OpenSwiftUI_v2_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension Menu where Label == OpenSwiftUI.Label<Text, Image> {
    /// Creates a menu that generates its label from a localized string key
    /// and system image.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the link's localized title, which describes
    ///     the contents of the menu.
    ///   - systemImage: The name of the image resource to lookup.
    ///   - content: A group of menu items.
    @_alwaysEmitIntoClient
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) {
        self.init {
            content()
        } label: {
            OpenSwiftUI.Label(titleKey, systemImage: systemImage)
        }
    }

    /// Creates a menu that generates its label from a string and system image.
    ///
    /// - Parameters:
    ///   - title: A string that describes the contents of the menu.
    ///   - systemImage: The name of the image resource to lookup.
    ///   - content: A group of menu items.
    @_alwaysEmitIntoClient
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) where S: StringProtocol {
        self.init {
            content()
        } label: {
            OpenSwiftUI.Label(title, systemImage: systemImage)
        }
    }

    /// Creates a menu with a custom primary action that generates its label
    /// from a localized string key and system image.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the link's localized title, which describes
    ///     the contents of the menu.
    ///   - systemImage: The name of the image resource to lookup.
    ///   - content: A group of menu items.
    ///   - primaryAction: The action to perform on primary
    ///     interaction with the menu.
    @available(OpenSwiftUI_v3_0, *)
    @available(OpenSwiftUI_tvOS_v5_0, *)
    @available(watchOS, unavailable)
    @_alwaysEmitIntoClient
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        systemImage: String,
        @ViewBuilder content: () -> Content,
        primaryAction: @escaping () -> Void
    ) {
        self.init {
            content()
        } label: {
            OpenSwiftUI.Label(titleKey, systemImage: systemImage)
        } primaryAction: {
            primaryAction()
        }
    }
}

#if canImport(DeveloperToolsSupport)
@available(OpenSwiftUI_v5_0, *)
@available(watchOS, unavailable)
extension Menu where Label == OpenSwiftUI.Label<Text, Image> {
    /// Creates a menu that generates its label from a localized string key
    /// and image resource.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the link's localized title, which describes
    ///     the contents of the menu.
    ///   - image: The name of the image resource to lookup.
    ///   - content: A group of menu items.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        image: ImageResource,
        @ViewBuilder content: () -> Content
    ) {
        self.init {
            content()
        } label: {
            OpenSwiftUI.Label(titleKey, image: image)
        }
    }

    /// Creates a menu that generates its label from a string and
    /// image resource.
    ///
    /// - Parameters:
    ///   - title: A string that describes the contents of the menu.
    ///   - image: The name of the image resource to lookup.
    ///   - content: A group of menu items.
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        image: ImageResource,
        @ViewBuilder content: () -> Content
    ) where S: StringProtocol {
        self.init {
            content()
        } label: {
            OpenSwiftUI.Label(title, image: image)
        }
    }

    /// Creates a menu with a custom primary action that generates its label
    /// from a localized string key.
    ///
    /// - Parameters:
    ///   - titleKey: The key for the link's localized title, which describes
    ///     the contents of the menu.
    ///   - image: The name of the image resource to lookup.
    ///   - content: A group of menu items.
    ///   - primaryAction: The action to perform on primary
    ///     interaction with the menu.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        image: ImageResource,
        @ViewBuilder content: () -> Content,
        primaryAction: @escaping () -> Void
    ) {
        self.init {
            content()
        } label: {
            OpenSwiftUI.Label(titleKey, image: image)
        } primaryAction: {
            primaryAction()
        }
    }
}
#endif

@_spi(Private)
@available(OpenSwiftUI_v5_0, *)
@available(watchOS, unavailable)
extension Menu {
    @_spi(Private)
    nonisolated public init(
        onPresentationChanged: @escaping (Bool) -> Void,
        @ViewBuilder content: () -> Content,
        @ViewBuilder label: () -> Label
    ) {
        self.label = label()
        self.content = content()
        self.primaryAction = nil
        self.onPresentationChanged = onPresentationChanged
    }

    @_spi(Private)
    nonisolated public init(
        onPresentationChanged: @escaping (Bool) -> Void,
        @ViewBuilder content: () -> Content,
        @ViewBuilder label: () -> Label,
        primaryAction: @escaping () -> Void
    ) {
        self.label = label()
        self.content = content()
        self.primaryAction = primaryAction
        self.onPresentationChanged = onPresentationChanged
    }
}

// MARK: - Menu + MenuStyleConfiguration

@available(OpenSwiftUI_v2_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension Menu where Label == MenuStyleConfiguration.Label, Content == MenuStyleConfiguration.Content {
    /// Creates a menu based on a style configuration.
    ///
    /// Use this initializer within the ``MenuStyle/makeBody(configuration:)``
    /// method of a ``MenuStyle`` instance to create an instance of the menu
    /// being styled. This is useful for custom menu styles that modify the
    /// current menu style.
    ///
    /// For example, the following code creates a new, custom style that adds a
    /// red border around the current menu style:
    ///
    ///     struct RedBorderMenuStyle: MenuStyle {
    ///         func makeBody(configuration: Configuration) -> some View {
    ///             Menu(configuration)
    ///                 .border(Color.red)
    ///         }
    ///     }
    ///
    nonisolated public init(_ configuration: MenuStyleConfiguration) {
        self.label = configuration.label
        self.content = configuration.content
        self.primaryAction = configuration.primaryAction
        self.onPresentationChanged = configuration.onPresentationChanged
    }
}
