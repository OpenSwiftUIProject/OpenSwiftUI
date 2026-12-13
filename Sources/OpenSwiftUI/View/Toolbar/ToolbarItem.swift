//
//  ToolbarItem.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 0318F9E71D1B630C28E63B9A7E7B941C (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - ToolbarItem

/// A model that represents an item which can be placed in the toolbar
/// or navigation bar.
@available(OpenSwiftUI_v2_0, *)
public struct ToolbarItem<ID, Content>: PrimitiveToolbarContent, ToolbarContent where Content: View {
    var identifier: ID
    var placement: ToolbarItemPlacement
    var content: Content
    var showsByDefault: Bool
    var isEmpty: Bool
    var defaultItemKind: ToolbarDefaultItemKind?

    @available(OpenSwiftUI_v4_0, *)
    nonisolated public static func _makeToolbar(
        content: _GraphValue<ToolbarItem<ID, Content>>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        let viewContent = _GraphValue(
            MakeView(content: content[offset: { .of(&$0.content) }].value)
        )
        let placement = content[offset: { .of(&$0.placement) }].value
        let viewList = makeViewList(
            placement: placement,
            content: viewContent,
            inputs: inputs
        )
        let entries = Attribute(
            ToolbarMakeEntries(
                placement: placement,
                toolbarItem: content.value,
                viewList: viewList,
                inputs: inputs
            )
        )
        return makeToolbarOutputs(
            placement: placement,
            entries: entries,
            inputs: inputs
        )
    }

    nonisolated public static func _makeContent(
        content: _GraphValue<ToolbarItem<ID, Content>>,
        inputs: _GraphInputs,
        resolved: inout _ToolbarItemList
    ) {
        _openSwiftUIEmptyStub()
    }

    public typealias Body = Never

    private struct MakeView: Rule {
        @Attribute var content: Content

        var value: some View {
            content
        }
    }
}

@available(*, unavailable)
extension ToolbarItem: Sendable {}

// MARK: - ToolbarItem Initializers

@available(OpenSwiftUI_v2_0, *)
extension ToolbarItem where ID == () {
    /// Creates a toolbar item with the specified placement and content.
    ///
    /// - Parameters:
    ///   - placement: Which section of the toolbar
    ///     the item should be placed in.
    ///   - content: The content of the item.
    nonisolated public init(
        placement: ToolbarItemPlacement = .automatic,
        @ViewBuilder content: () -> Content
    ) {
        self.init(placement: placement, content: content())
    }

    nonisolated init(
        placement: ToolbarItemPlacement = .automatic,
        content: Content
    ) {
        self.identifier = ()
        self.placement = placement
        self.content = content
        self.showsByDefault = true
        self.isEmpty = Content.self == EmptyView.self
        self.defaultItemKind = nil
    }
}

@available(OpenSwiftUI_v2_0, *)
extension ToolbarItem: CustomizableToolbarContent where ID == String {
    /// Creates a toolbar item with the specified placement and content,
    /// which allows for user customization.
    ///
    /// - Parameters:
    ///   - id: A unique identifier for this item.
    ///   - placement: Which section of the toolbar
    ///     the item should be placed in.
    ///   - content: The content of the item.
    @_alwaysEmitIntoClient
    nonisolated public init(
        id: String,
        placement: ToolbarItemPlacement = .automatic,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            id: id,
            placement: placement,
            showsByDefault: true,
            content: content
        )
    }

    /// Creates a toolbar item with the specified placement and content,
    /// which allows for user customization.
    ///
    /// - Parameters:
    ///   - id: A unique identifier for this item.
    ///   - placement: Which section of the toolbar
    ///     the item should be placed in.
    ///   - showsByDefault: Whether the item appears by default in the toolbar,
    ///     or only shows if the user explicitly adds it via customization.
    ///   - content: The content of the item.
    @available(iOS, deprecated: 100000.0, message: "Use the CustomizableToolbarContent/defaultCustomization(_:options) modifier with a value of .hidden")
    @available(macOS, deprecated: 100000.0, message: "Use the CustomizableToolbarContent/defaultCustomization(_:options) modifier with a value of .hidden")
    @available(tvOS, deprecated: 100000.0, message: "Use the CustomizableToolbarContent/defaultCustomization(_:options) modifier with a value of .hidden")
    @available(watchOS, deprecated: 100000.0, message: "Use the CustomizableToolbarContent/defaultCustomization(_:options) modifier with a value of .hidden")
    nonisolated public init(
        id: String,
        placement: ToolbarItemPlacement = .automatic,
        showsByDefault: Bool,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            id: id,
            placement: placement,
            showsByDefault: showsByDefault,
            isEmpty: Content.self == EmptyView.self,
            defaultItemKind: nil,
            content: content
        )
    }

    nonisolated init(
        id: String,
        placement: ToolbarItemPlacement = .automatic,
        showsByDefault: Bool = true,
        isEmpty: Bool = false,
        defaultItemKind: ToolbarDefaultItemKind? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.identifier = id
        self.placement = placement
        self.content = content()
        self.showsByDefault = showsByDefault
        self.isEmpty = isEmpty
        self.defaultItemKind = defaultItemKind
    }
}

@available(OpenSwiftUI_v2_0, *)
extension ToolbarItem: Identifiable where ID: Hashable {
    public var id: ID {
        identifier
    }
}

// MARK: - ToolbarContent Helpers

@available(OpenSwiftUI_v2_0, *)
extension ToolbarContent {
    @available(OpenSwiftUI_v4_0, *)
    nonisolated static func makeViewList<V>(
        placement: Attribute<ToolbarItemPlacement>,
        content: _GraphValue<V>,
        inputs: _ToolbarInputs
    ) -> Attribute<any ViewList> where V: View {
        var listInputs = _ViewListInputs(inputs.base)
        listInputs.options.insert([.requiresDepthAndSections, .requiresNonEmptyGroupParent])
        listInputs.base.environment = Attribute(
            ToolbarPlacementEnvironment(
                placement: placement,
                inputs: inputs.base
            )
        )
        let outputs = V.makeDebuggableViewList(view: content, inputs: listInputs)
        return outputs.makeAttribute(inputs: listInputs)
    }

    @available(OpenSwiftUI_v4_0, *)
    nonisolated static func makeToolbarOutputs(
        placement: Attribute<ToolbarItemPlacement>,
        entries: Attribute<[ToolbarStorage.Entry]>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        var preferences = PreferencesOutputs()
        preferences.makePreferenceTransformer(
            inputs: inputs.preferences,
            key: ToolbarContentKey.self,
            transform: Attribute(PreferenceTransform(placement: placement, entries: entries))
        )
        return _ToolbarOutputs(
            preferences: preferences,
            nextImplicitID: inputs.implicitID + 1
        )
    }
}

// MARK: - ToolbarMakeEntries

@available(OpenSwiftUI_v4_0, *)
struct ToolbarMakeEntries: StatefulRule {
    @Attribute var placement: ToolbarItemPlacement
    @Attribute var isEmpty: Bool
    @Attribute var viewList: any ViewList
    @Attribute var preferenceBridge: PreferenceBridge
    @Attribute var phase: _GraphInputs.Phase
    var continuationMode: ToolbarViewListVisitor.ContinuationMode
    @OptionalAttribute var identifier: String??
    @OptionalAttribute var showsByDefault: Bool?
    @OptionalAttribute var behavior: ToolbarCustomizationBehavior?
    @OptionalAttribute var defaultVisibility: Visibility?
    @OptionalAttribute var isHidden: Bool?
    @OptionalAttribute var options: ToolbarCustomizationOptions?
    @OptionalAttribute var defaultItemKind: ToolbarDefaultItemKind??
    var subgraph: Subgraph
    var implicitID: Int
    var helper = ViewIdentity.Tracker()

    typealias Value = [ToolbarStorage.Entry]

    init<ID, Content>(
        placement: Attribute<ToolbarItemPlacement>,
        toolbarItem: Attribute<ToolbarItem<ID, Content>>,
        viewList: Attribute<any ViewList>,
        inputs: _ToolbarInputs
    ) where Content: View {
        let item = _GraphValue(toolbarItem)
        self._placement = placement
        self._isEmpty = item[offset: { .of(&$0.isEmpty) }].value
        self._viewList = viewList
        self._preferenceBridge = inputs.$preferenceBridge
        self._phase = inputs.base.phase
        self.continuationMode = .item
        self._identifier = OptionalAttribute(
            ID.self == String.self
                ? Attribute(ToString(base: item[offset: { .of(&$0.identifier) }].value))
                : nil
        )
        self._showsByDefault = OptionalAttribute(item[offset: { .of(&$0.showsByDefault) }].value)
        self._behavior = OptionalAttribute(inputs.base.toolbarCustomizationBehavior)
        self._defaultVisibility = OptionalAttribute(inputs.base.toolbarCustomizationVisibility)
        self._isHidden = OptionalAttribute()
        self._options = OptionalAttribute(inputs.base.toolbarCustomizationOptions)
        self._defaultItemKind = OptionalAttribute(item[offset: { .of(&$0.defaultItemKind) }].value)
        self.subgraph = Subgraph.current!
        self.implicitID = inputs.implicitID
    }

    init<Content>(
        placement: Attribute<ToolbarItemPlacement>,
        toolbarItemGroup: Attribute<ToolbarItemGroup<Content>>,
        viewList: Attribute<any ViewList>,
        inputs: _ToolbarInputs
    ) where Content: View {
        let group = _GraphValue(toolbarItemGroup)
        self._placement = placement
        self._isEmpty = group[offset: { .of(&$0.isEmpty) }].value
        self._viewList = viewList
        self._preferenceBridge = inputs.$preferenceBridge
        self._phase = inputs.base.phase
        self.continuationMode = .group
        self._identifier = OptionalAttribute()
        self._showsByDefault = OptionalAttribute()
        self._behavior = OptionalAttribute()
        self._defaultVisibility = OptionalAttribute()
        self._isHidden = OptionalAttribute()
        self._options = OptionalAttribute()
        self._defaultItemKind = OptionalAttribute()
        self.subgraph = Subgraph.current!
        self.implicitID = inputs.implicitID
    }

    var resolvedDefaultVisibility: Visibility {
        if let defaultVisibility, defaultVisibility != .automatic {
            return defaultVisibility
        }
        if let showsByDefault {
            return showsByDefault ? .visible : .hidden
        }
        return defaultVisibility ?? .automatic
    }

    mutating func updateValue() {
        guard !isEmpty else {
            value = []
            return
        }
        let children = _VariadicView.Children(viewList, contentSubgraph: subgraph)
        var visitor = ToolbarViewListVisitor(
            implicitID: implicitID,
            placement: placement.role,
            defaultItemKind: defaultItemKind ?? nil,
            behavior: behavior?.role ?? .default,
            defaultVisibility: resolvedDefaultVisibility,
            isHidden: isHidden ?? false,
            options: options ?? [],
            preferenceBridge: WeakBox(preferenceBridge),
            continuationMode: continuationMode,
            identifier: identifier ?? nil
        )
        children.content.visitAll(applying: &visitor)
        visitor.finalizeGroup()

        let (id, _) = helper.update(for: phase)
        var outputs = visitor.outputs
        for index in outputs.indices {
            outputs[index].bindID(id)
        }
        value = outputs
    }
}

// MARK: - PreferenceTransform

private struct PreferenceTransform: Rule {
    @Attribute var placement: ToolbarItemPlacement
    @Attribute var entries: [ToolbarStorage.Entry]

    var value: (inout ToolbarStorage) -> Void {
        let entries = entries
        return { storage in
            guard !entries.isEmpty else { return }
            storage.entries.append(contentsOf: entries)
        }
    }
}

// MARK: - ToString

private struct ToString<Base>: Rule {
    @Attribute var base: Base

    var value: String? {
        base as? String
    }
}
