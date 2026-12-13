//
//  SelectionTypeModifiers.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: E64D6BCC46683FFB4BDFBD3A47C476DF (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - View + contextMenu(forSelectionType:menu:primaryAction:)

@available(OpenSwiftUI_v4_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension View {
    /// Adds an item-based context menu to a view.
    ///
    /// You can add an item-based context menu to a container that supports
    /// selection, like a ``List`` or a ``Table``. In the closure that you
    /// use to define the menu, you receive a collection of items that
    /// depends on the selection state of the container and the location where
    /// the person clicks or taps to activate the menu. The collection contains:
    ///
    /// * The selected item or items, when people initiate the context menu
    ///   from any selected item.
    /// * Nothing, if people tap or click to activate the context menu from
    ///   an empty part of the container. This is true even when one or more
    ///   items is currently selected.
    ///
    /// You can vary the menu contents according to the number of selected
    /// items. For example, the following code has a list that defines an
    /// empty area menu, a single item menu, and a multi-item menu:
    ///
    ///     struct ContextMenuItemExample: View {
    ///         var items: [Item]
    ///         @State private var selection = Set<Item.ID>()
    ///
    ///         var body: some View {
    ///             List(selection: $selection) {
    ///                 ForEach(items) { item in
    ///                     Text(item.name)
    ///                 }
    ///             }
    ///             .contextMenu(forSelectionType: Item.ID.self) { items in
    ///                 if items.isEmpty { // Empty area menu.
    ///                     Button("New Item") { }
    ///
    ///                 } else if items.count == 1 { // Single item menu.
    ///                     Button("Copy") { }
    ///                     Button("Delete", role: .destructive) { }
    ///
    ///                 } else { // Multi-item menu.
    ///                     Button("Copy") { }
    ///                     Button("New Folder With Selection") { }
    ///                     Button("Delete Selected", role: .destructive) { }
    ///                 }
    ///             }
    ///         }
    ///     }
    ///
    /// The above example assumes that the `Item` type conforms to the
    /// [Identifiable](https://developer.apple.com/documentation/swift/identifiable)
    /// protocol, and relies on the associated `ID` type for both selection
    /// and context menu presentation.
    ///
    /// If you add the modifier to a view hierarchy that doesn't have a
    /// container that supports selection, the context menu never activates.
    /// To add a context menu that doesn't depend on selection behavior, use
    /// ``View/contextMenu(menuItems:)``. To add a context menu to a specific
    /// row in a table, use ``TableRowContent/contextMenu(menuItems:)``.
    ///
    /// ### Add a primary action
    ///
    /// Optionally, you can add a custom primary action to the context menu. In
    /// macOS, a single click on a row in a selectable container selects that
    /// row, and a double click performs the primary action. In iOS and iPadOS,
    /// tapping on the row activates the primary action. To select a row
    /// without performing an action, either enter edit mode or hold
    /// shift or command on a keyboard while tapping the row.
    ///
    /// For example, you can modify the context menu from the previous example
    /// so that double clicking the row on macOS opens a new window for
    /// selected items. Get the ``OpenWindowAction`` from the environment:
    ///
    ///     @Environment(\.openWindow) private var openWindow
    ///
    /// Then call ``EnvironmentValues/openWindow`` from inside the
    /// `primaryAction` closure for each item:
    ///
    ///     .contextMenu(forSelectionType: Item.ID.self) { items in
    ///         // ...
    ///     } primaryAction: { items in
    ///         for item in items {
    ///             openWindow(value: item)
    ///         }
    ///     }
    ///
    /// The open window action depends on the declaration of a ``WindowGroup``
    /// scene in your ``App`` that responds to the `Item` type:
    ///
    ///     WindowGroup("Item Detail", for: Item.self) { $item in
    ///         // ...
    ///     }
    ///
    /// - Parameters:
    ///   - itemType: The identifier type of the items. Ensure that this
    ///     matches the container's selection type.
    ///   - menu: A closure that produces the menu. A single parameter to the
    ///     closure contains the set of items to act on. An empty set indicates
    ///     menu activation over the empty area of the selectable container,
    ///     while a non-empty set indicates menu activation over selected items.
    ///     Use controls like ``Button``, ``Picker``, and ``Toggle`` to define
    ///     the menu items. You can also create submenus using ``Menu``, or
    ///     group items with ``Section``. You can deactivate the context menu
    ///     by returning nothing from the closure.
    ///   - primaryAction: A closure that defines the action to perform in
    ///     response to the primary interaction. A single parameter to the
    ///     closure contains the set of items to act on.
    ///
    /// - Returns: A view that can display an item-based context menu.
    nonisolated public func contextMenu<I, M>(
        forSelectionType itemType: I.Type = I.self,
        @ViewBuilder menu: @escaping (Set<I>) -> M,
        primaryAction: ((Set<I>) -> Void)? = nil
    ) -> some View where I: Hashable, M: View {
        modifier(SelectionMenuModifier<I, _> { menu($0).styleContext(.menu) })
            .modifier(SelectionActionModifier<I>(action: primaryAction))
    }

    @_spi(_)
    @_disfavoredOverload
    nonisolated public func contextMenu<I, M>(
        forSelectionType itemType: I.Type = I.self,
        @ViewBuilder menu: @escaping (Set<I>) -> M
    ) -> some View where I: Hashable, M: View {
        modifier(SelectionMenuModifier<I, _> { menu($0).styleContext(.menu) })
    }

    @_spi(_)
    @available(*, deprecated, renamed: "contextMenu(forSelectionType:menu:)")
    nonisolated public func contextMenu<I, M>(
        presenting itemType: I.Type = I.self,
        @ViewBuilder menu: @escaping (Set<I>) -> M
    ) -> some View where I: Hashable, M: View {
        contextMenu(forSelectionType: itemType, menu: menu, primaryAction: nil)
    }
}

// MARK: - View + selectionDisabled(for:_:)

extension View {
    @_spi(DoNotImport)
    @available(OpenSwiftUI_v5_0, *)
    @available(tvOS, unavailable)
    nonisolated public func selectionDisabled<S>(
        for selectionType: S.Type = S.self,
        _ isDisabled: @escaping (S) -> Bool
    ) -> some View where S: Hashable {
        modifier(SelectionEnabledModifier<S> { !isDisabled($0) })
    }
}

// MARK: - View + contextAction(forSelectionType:action:)

extension View {
    @_spi(_)
    @available(OpenSwiftUI_v4_0, *)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    nonisolated public func contextAction<I>(
        forSelectionType type: I.Type = I.self,
        action: @escaping (Set<I>) -> Void
    ) -> some View where I: Hashable {
        modifier(SelectionActionModifier<I>(action: action))
    }
}

// MARK: - SelectionBasedStorage

struct SelectionBasedStorage<Item> where Item: Hashable {
    @OptionalAttribute var menu: ((Set<Item>) -> PlatformItemList)?
    @OptionalAttribute var editMenu: ((Item) -> PlatformItemList)?
    @OptionalAttribute var action: (((Set<Item>) -> Void)?)?
    @OptionalAttribute var isSelectionEnabled: ((Item) -> Bool)?
}

// MARK: - WeakSelectionBasedStorage

struct WeakSelectionBasedStorage<Item> where Item: Hashable {
    @WeakAttribute var menu: ((Set<Item>) -> PlatformItemList)?
    @WeakAttribute var editMenu: ((Item) -> PlatformItemList)?
    @WeakAttribute var action: (((Set<Item>) -> Void)?)?
    @WeakAttribute var isSelectionEnabled: ((Item) -> Bool)?

    init() {
        _openSwiftUIEmptyStub()
    }

    init(_ storage: SelectionBasedStorage<Item>) {
        _menu = WeakAttribute(storage.$menu)
        _editMenu = WeakAttribute(storage.$editMenu)
        _action = WeakAttribute(storage.$action)
        _isSelectionEnabled = WeakAttribute(storage.$isSelectionEnabled)
    }
}

// MARK: - _GraphInputs + SelectionBasedStorage

extension _GraphInputs {
    private struct SelectionBasedStorageKey<Item>: GraphInput where Item: Hashable {
        static var defaultValue: SelectionBasedStorage<Item> {
            SelectionBasedStorage()
        }
    }

    func selectionStorage<Item>(forType _: Item.Type) -> SelectionBasedStorage<Item> where Item: Hashable {
        self[SelectionBasedStorageKey<Item>.self]
    }

    mutating func setSelectionStorage<Item>(
        _ storage: SelectionBasedStorage<Item>,
        forType _: Item.Type
    ) where Item: Hashable {
        self[SelectionBasedStorageKey<Item>.self] = storage
    }
}

// MARK: - SelectionMenuModifier

private struct SelectionMenuModifier<Item, MenuContent>: ViewModifier where Item: Hashable, MenuContent: View {
    var menuContent: (Set<Item>) -> MenuContent

    func body(content: Content) -> some View {
        #if os(iOS) || os(visionOS)
        // TODO: Apply sharingPickerHost() (SharingPickerHostModifier).
        content.modifier(SelectionMenuModifierCore(menuContent: menuContent))
        #else
        content.modifier(SelectionMenuModifierCore(menuContent: menuContent))
        #endif
    }
}

// MARK: - SelectionMenuModifierCore

private struct SelectionMenuModifierCore<Item, MenuContent>: _GraphInputsModifier, PrimitiveViewModifier where Item: Hashable, MenuContent: View {
    var menuContent: (Set<Item>) -> MenuContent

    static func _makeInputs(modifier: _GraphValue<Self>, inputs: inout _GraphInputs) {
        var viewInputs = _ViewInputs(withoutGeometry: inputs)
        viewInputs.addPlatformItemListKey(flags: AllPlatformItemListFlags.self)
        let child = Attribute(
            Child(
                subgraph: Subgraph.current!,
                modifier: modifier.value,
                inputs: viewInputs
            )
        )
        var storage = inputs.selectionStorage(forType: Item.self)
        storage.$menu = child
        inputs.setSelectionStorage(storage, forType: Item.self)
    }

    struct Child: Rule {
        var subgraph: Subgraph
        @Attribute var modifier: SelectionMenuModifierCore<Item, MenuContent>
        var inputs: _ViewInputs

        var value: (Set<Item>) -> PlatformItemList {
            { selection in
                Graph.withoutUpdate {
                    subgraph.apply {
                        let view = modifier.menuContent(selection)
                        let graphValue = _GraphValue(Attribute(value: view))
                        let outputs = MenuContent._makeView(view: graphValue, inputs: inputs)
                        return outputs.preferences.platformItemList?.value ?? PlatformItemList(items: [])
                    }
                }
            }
        }
    }
}

// MARK: - SelectionActionModifier

private struct SelectionActionModifier<Item>: _GraphInputsModifier, PrimitiveViewModifier where Item: Hashable {
    var action: ((Set<Item>) -> Void)?

    static func _makeInputs(modifier: _GraphValue<Self>, inputs: inout _GraphInputs) {
        var storage = inputs.selectionStorage(forType: Item.self)
        storage.$action = modifier.value[keyPath: \.action]
        inputs.setSelectionStorage(storage, forType: Item.self)
    }
}

// MARK: - SelectionEnabledModifier

private struct SelectionEnabledModifier<Item>: _GraphInputsModifier, PrimitiveViewModifier where Item: Hashable {
    var isEnabled: (Item) -> Bool

    static func _makeInputs(modifier: _GraphValue<Self>, inputs: inout _GraphInputs) {
        var storage = inputs.selectionStorage(forType: Item.self)
        storage.$isSelectionEnabled = modifier.value[keyPath: \.isEnabled]
        inputs.setSelectionStorage(storage, forType: Item.self)
    }
}
