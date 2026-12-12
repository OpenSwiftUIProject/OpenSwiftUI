//
//  DefaultMenuStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by ToolbarMenuStyle)

@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - MenuStyle + DefaultMenuStyle

@available(OpenSwiftUI_v2_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension MenuStyle where Self == DefaultMenuStyle {
    /// The default menu style, based on the menu's context.
    ///
    /// The default menu style can vary by platform. By default, macOS uses the
    /// bordered button style.
    ///
    /// If you create a menu inside a container, the style resolves to the
    /// recommended style for menus inside that container for that specific
    /// platform. For example, a menu nested within another menu will resolve to
    /// a submenu:
    ///
    ///     Menu("Edit") {
    ///         Menu("Arrange") {
    ///             Button("Bring to Front", action: moveSelectionToFront)
    ///             Button("Send to Back", action: moveSelectionToBack)
    ///         }
    ///         Button("Delete", action: deleteSelection)
    ///     }
    ///
    /// You can override a menu's style. To apply the default style to a menu,
    /// or to a view that contains a menu, use the ``View/menuStyle(_:)``
    /// modifier.
    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public static var automatic: DefaultMenuStyle {
        .init()
    }
}

// MARK: - DefaultMenuStyle

/// The default menu style, based on the menu's context.
///
/// You can also use ``MenuStyle/automatic`` to construct this style.
@available(OpenSwiftUI_v2_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
public struct DefaultMenuStyle: MenuStyle {
    /// Creates a default menu style.
    nonisolated public init() {
        _openSwiftUIEmptyStub()
    }

    @MainActor
    @preconcurrency
    public func makeBody(configuration: Configuration) -> some View {
        Menu(configuration)
            // TODO: ToolbarMenuStyle in ToolbarStyleContext.
            .menuStyle(PlatformItemListMenuStyle(), in: .swipeActions)
            #if os(macOS)
            .menuStyle(ButtonMenuStyle(), in: SidebarSectionActionStyleContext())
            #endif
            .menuStyle(PlatformFallbackMenuStyle())
    }
}

@available(*, unavailable)
extension DefaultMenuStyle: Sendable {}

// MARK: - PlatformFallbackMenuStyle

struct PlatformFallbackMenuStyle: MenuStyle {
    func makeBody(configuration: Configuration) -> some View {
        Menu(configuration)
            .modifier(
                MenuStyleModifier(style: ButtonMenuStyle())
                    .requiring(_SemanticFeature_v4.self)
            )
            #if os(macOS)
            .menuStyle(BorderedButtonMenuStyle())
            #endif
            .menuStyle(BorderlessButtonMenuStyle())
    }
}
