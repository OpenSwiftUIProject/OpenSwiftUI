//
//  ContextMenu.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 83B8AB5E16A0CA89BD62714CBC262E04 (SwiftUI)

public import OpenSwiftUICore

// MARK: - View + contextMenu(menuItems:)

@available(OpenSwiftUI_v1_0, *)
@available(OpenSwiftUI_tvOS_v2_0, *)
@available(watchOS, deprecated: 7.0)
extension View {
    /// Adds a context menu to a view.
    ///
    /// Use this modifier to add a context menu to a view in your app's
    /// user interface. Compose the menu by returning controls like ``Button``,
    /// ``Toggle``, and ``Picker`` from the `menuItems` closure. You can also
    /// use ``Menu`` to define submenus or ``Section`` to group items.
    ///
    /// The following example creates a ``Text`` view that has a context menu
    /// with two buttons:
    ///
    ///     Text("Turtle Rock")
    ///         .padding()
    ///         .contextMenu {
    ///             Button {
    ///                 // Add this item to a list of favorites.
    ///             } label: {
    ///                 Label("Add to Favorites", systemImage: "heart")
    ///             }
    ///             Button {
    ///                 // Open Maps and center it on this item.
    ///             } label: {
    ///                 Label("Show in Maps", systemImage: "mappin")
    ///             }
    ///         }
    ///
    /// When someone activates the context menu with an action like touch and
    /// hold in iOS or iPadOS, the system displays the menu next to the content:
    ///
    /// ![A screenshot of a context menu showing two menu items: Add to
    /// Favorites, and Show in Maps.](View-contextMenu-1-iOS)
    ///
    /// The system dismisses the menu if someone makes a selection, or taps
    /// or clicks outside the menu.
    ///
    /// To customize the default preview, apply a
    /// ``View/contentShape(_:_:eoFill:)`` with a
    /// ``ContentShapeKinds/contextMenuPreview`` kind. For example, you can
    /// change the preview's corner radius or use a nested view as the preview.
    ///
    /// > Note: This view modifier produces a context menu on macOS, but that
    /// platform doesn't display a preview.
    ///
    /// If you want to show a different preview, you can use
    /// ``View/contextMenu(menuItems:preview:)``. To add a context menu to a
    /// container that supports selection, like a ``List`` or a ``Table``, and
    /// to distinguish between menu activation on a selection and
    /// activation in an empty area of the container, use
    /// ``View/contextMenu(forSelectionType:menu:primaryAction:)``.
    ///
    /// - Parameter menuItems: A closure that produces the menu's contents. You
    ///   can deactivate the context menu by returning nothing from the closure.
    ///
    /// - Returns: A view that can display a context menu.
    nonisolated public func contextMenu<MenuItems>(
        @ViewBuilder menuItems: () -> MenuItems
    ) -> some View where MenuItems: View {
        #if canImport(Darwin)
        modifier(
            ContextMenuModifier(
                menuView: ZStack {
                    menuItems()
                        .styleContext(.menu)
                }
            )
        )
        #else
        _openSwiftUIUnimplementedWarning()
        return self
        #endif
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    nonisolated public func contextMenu<MenuItems>(
        isPresented: Binding<Bool>,
        @ViewBuilder menuItems: () -> MenuItems
    ) -> some View where MenuItems: View {
        #if os(macOS)
        modifier(
            ContextMenuModifier(
                menuView: ZStack {
                    menuItems()
                        .styleContext(.menu)
                },
                isPresented: isPresented
            )
        )
        #else
        contextMenu(menuItems: menuItems)
        #endif
    }
}

// MARK: - View + contextMenu(menuItems:preview:)

@available(OpenSwiftUI_v4_0, *)
@available(watchOS, unavailable)
extension View {
    /// Adds a context menu with a custom preview to a view.
    ///
    /// When you use this modifer to add a context menu to a view in your
    /// app's user interface, the system displays the custom preview beside the
    /// menu.
    /// Compose the menu by returning controls like ``Button``, ``Toggle``, and
    /// ``Picker`` from the `menuItems` closure. You can also use ``Menu`` to
    /// define submenus or ``Section`` to group items.
    ///
    /// Define the custom preview by returning a view from the `preview`
    /// closure. The system sizes the preview to match the size of its content.
    /// For example, you can add a two button context menu to a ``Text`` view,
    /// and use an ``Image`` as the preview:
    ///
    ///     Text("Turtle Rock")
    ///         .padding()
    ///         .contextMenu {
    ///             Button {
    ///                 // Add this item to a list of favorites.
    ///             } label: {
    ///                 Label("Add to Favorites", systemImage: "heart")
    ///             }
    ///             Button {
    ///                 // Open Maps and center it on this item.
    ///             } label: {
    ///                 Label("Show in Maps", systemImage: "mappin")
    ///             }
    ///         } preview: {
    ///             Image("turtlerock") // Loads the image from an asset catalog.
    ///         }
    ///
    /// When someone activates the context menu with an action like touch and
    /// hold in iOS or iPadOS, the system displays the image and the menu:
    ///
    /// ![A screenshot of a context menu with two buttons that are labeled
    /// Add to Favorites, and Show in Maps. An image of a Joshua Tree appears
    /// above the menu.](View-contextMenu-2-iOS)
    ///
    /// To customize the lift preview, shown while the system transitions
    /// to show your custom `preview`, apply a ``View/contentShape(_:_:eoFill:)``
    /// with a ``ContentShapeKinds/contextMenuPreview`` kind. For example, you
    /// can change the lift preview's corner radius or use a nested view as the
    /// lift preview.
    ///
    /// > Note: This view modifier produces a context menu on macOS, but that
    /// platform doesn't display the preview.
    ///
    /// If you don't need a preview, use ``View/contextMenu(menuItems:)``
    /// instead. If you want to add a context menu to a container that supports
    /// selection, like a ``List`` or a ``Table``, and you want to distinguish
    /// between menu activation on a selection and activation in an empty area
    /// of the container, use
    /// ``View/contextMenu(forSelectionType:menu:primaryAction:)``.
    ///
    /// - Parameters:
    ///   - menuItems: A closure that produces the menu's contents. You can
    ///     deactivate the context menu by returning nothing from the closure.
    ///   - preview: A view that the system displays along with the menu.
    ///
    /// - Returns: A view that can display a context menu with a preview.
    nonisolated public func contextMenu<M, P>(
        @ViewBuilder menuItems: () -> M,
        @ViewBuilder preview: () -> P
    ) -> some View where M: View, P: View {
        #if os(iOS) || os(visionOS)
        modifier(
            ContextMenuPreviewModifier(
                menuView: ZStack {
                    menuItems()
                        .styleContext(.menu)
                },
                preview: preview(),
                hidePreview: false,
                previewAction: nil
            )
        )
        #else
        contextMenu(menuItems: menuItems)
        #endif
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    nonisolated public func contextMenu<M, P, D>(
        @ViewBuilder menuItems: () -> M,
        @ViewBuilder preview: () -> P,
        @ViewBuilder previewDestination: () -> D
    ) -> some View where M: View, P: View, D: View {
        #if os(iOS) || os(visionOS)
        modifier(
            ContextMenuPreviewDestinationModifier(
                menuView: ZStack {
                    menuItems()
                        .styleContext(.menu)
                },
                preview: preview(),
                destination: previewDestination()
            )
        )
        #else
        contextMenu(menuItems: menuItems)
        #endif
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    nonisolated public func contextMenu<M, P>(
        @ViewBuilder menuItems: () -> M,
        @ViewBuilder preview: () -> P,
        previewAction: @escaping () -> Void
    ) -> some View where M: View, P: View {
        #if os(iOS) || os(visionOS)
        modifier(
            ContextMenuPreviewModifier(
                menuView: ZStack {
                    menuItems()
                        .styleContext(.menu)
                },
                preview: preview(),
                hidePreview: false,
                previewAction: .closure(previewAction)
            )
        )
        #else
        contextMenu(menuItems: menuItems)
        #endif
    }
}

// MARK: - View + contextMenu(_:)

@available(OpenSwiftUI_v1_0, *)
@available(iOS, deprecated: 100000.0, message: "Use `contextMenu(menuItems:)` instead.")
@available(macOS, deprecated: 100000.0, message: "Use `contextMenu(menuItems:)` instead.")
@available(tvOS, unavailable)
@available(watchOS, deprecated: 7.0)
@available(visionOS, deprecated: 100000.0, message: "Use `contextMenu(menuItems:)` instead.")
extension View {
    /// Adds a context menu to the view.
    ///
    /// Use this method to attach a specified context menu to a view.
    /// You can make the context menu unavailable by conditionally passing `nil`
    /// as the value for the `contextMenu`.
    ///
    /// The example below creates a ``ContextMenu`` that contains two items and
    /// passes them into the modifier. The Boolean value `shouldShowMenu`,
    /// which defaults to `true`, controls the context menu availability:
    ///
    ///     private let menuItems = ContextMenu {
    ///         Button {
    ///             // Add this item to a list of favorites.
    ///         } label: {
    ///             Label("Add to Favorites", systemImage: "heart")
    ///         }
    ///         Button {
    ///             // Open Maps and center it on this item.
    ///         } label: {
    ///             Label("Show in Maps", systemImage: "mappin")
    ///         }
    ///     }
    ///
    ///     private struct ContextMenuMenuItems: View {
    ///         @State private var shouldShowMenu = true
    ///
    ///         var body: some View {
    ///             Text("Turtle Rock")
    ///                 .contextMenu(shouldShowMenu ? menuItems : nil)
    ///         }
    ///     }
    ///
    /// ![A screenshot of a context menu showing two menu items: Add to
    /// Favorites, and Show in Maps.](View-contextMenu-1-iOS)
    ///
    /// To customize the default preview, apply a
    /// ``View/contentShape(_:_:eoFill:)`` with a
    /// ``ContentShapeKinds/contextMenuPreview`` kind. For example, you can
    /// change the preview's corner radius or use a nested view as the preview.
    ///
    /// - Parameter contextMenu: A context menu container for views that you
    ///   present as menu items in a context menu.
    ///
    /// - Returns: A view that can show a context menu.
    nonisolated public func contextMenu<MenuItems>(
        _ contextMenu: ContextMenu<MenuItems>?
    ) -> some View where MenuItems: View {
        #if canImport(Darwin)
        modifier(
            ContextMenuModifier(
                menuView: Group {
                    if let contextMenu {
                        ZStack {
                            contextMenu.content
                                .styleContext(.menu)
                        }
                    }
                }
            )
        )
        #else
        _openSwiftUIUnimplementedWarning()
        return self
        #endif
    }
}

// MARK: - ContextMenu

/// A container for views that you present as menu items in a context menu.
///
/// A context menu view allows you to present a situationally specific menu
/// that enables taking actions relevant to the current task.
///
/// You can create a context menu by first defining a `ContextMenu` container
/// with the controls that represent the actions that people can take,
/// and then using the ``View/contextMenu(_:)`` view modifier to apply the
/// menu to a view.
///
/// The example below creates and applies a two item context menu container
/// to a ``Text`` view. The Boolean value `shouldShowMenu`, which defaults to
/// true, controls the availability of context menu:
///
///     private let menuItems = ContextMenu {
///         Button {
///             // Add this item to a list of favorites.
///         } label: {
///             Label("Add to Favorites", systemImage: "heart")
///         }
///         Button {
///             // Open Maps and center it on this item.
///         } label: {
///             Label("Show in Maps", systemImage: "mappin")
///         }
///     }
///
///     private struct ContextMenuMenuItems: View {
///         @State private var shouldShowMenu = true
///
///         var body: some View {
///             Text("Turtle Rock")
///                 .contextMenu(shouldShowMenu ? menuItems : nil)
///         }
///     }
///
/// ![A screenshot of a context menu showing two menu items: Add to
/// Favorites, and Show in Maps.](View-contextMenu-1-iOS)
@available(OpenSwiftUI_v1_0, *)
@available(iOS, deprecated: 100000.0, message: "Use `contextMenu(menuItems:)` instead.")
@available(macOS, deprecated: 100000.0, message: "Use `contextMenu(menuItems:)` instead.")
@available(tvOS, unavailable)
@available(watchOS, deprecated: 7.0)
@available(visionOS, deprecated: 100000.0, message: "Use `contextMenu(menuItems:)` instead.")
public struct ContextMenu<MenuItems> where MenuItems: View {
    var content: MenuItems

    /// Creates a context menu.
    public init(@ViewBuilder menuItems: () -> MenuItems) {
        content = menuItems()
    }
}

@available(*, unavailable)
extension ContextMenu: Sendable {}

// MARK: - ContextMenuKeyboardPresentationDisabled

extension View {
    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    nonisolated public func contextMenuKeyboardPresentationDisabled(_ disabled: Bool) -> some View {
        environment(\.contextMenuKeyboardPresentationDisabled, disabled)
    }
}

#if OPENSWIFTUI_XCFRAMEWORK_BUILD
extension EnvironmentValues {
    var contextMenuKeyboardPresentationDisabled: Bool {
        get { self[__Key_contextMenuKeyboardPresentationDisabled.self] }
        set { self[__Key_contextMenuKeyboardPresentationDisabled.self] = newValue }
    }

    private struct __Key_contextMenuKeyboardPresentationDisabled: EnvironmentKey {
        static var defaultValue: Bool { false }
    }
}
#else
extension EnvironmentValues {
    @Entry var contextMenuKeyboardPresentationDisabled: Bool = false
}
#endif
