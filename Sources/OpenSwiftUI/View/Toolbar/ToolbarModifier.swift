//
//  ToolbarModifier.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 4997625AA627E52E7801CB66FC37C409 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - View + toolbar(content:)

@available(OpenSwiftUI_v2_0, *)
extension View {
    /// Populates the toolbar or navigation bar with the views you provide.
    ///
    /// Use this modifier to add content to the toolbar. The toolbar modifier
    /// expects a collection of toolbar items that you can provide either by
    /// supplying a collection of views with each view wrapped in a
    /// ``ToolbarItem``, or by providing a collection of views as a
    /// ``ToolbarItemGroup``.
    ///
    /// - Parameter content: The views representing the content of the toolbar.
    nonisolated public func toolbar<Content>(
        @ViewBuilder content: () -> Content
    ) -> some View where Content: View {
        toolbar {
            ToolbarItemGroup(content: content)
        }
    }

    /// Populates the toolbar or navigation bar with the specified items.
    ///
    /// Use this modifier to add content to the toolbar. The toolbar modifier
    /// expects a collection of toolbar items that you can provide either by
    /// supplying a collection of views with each view wrapped in a
    /// ``ToolbarItem``, or by providing a collection of views as a
    /// ``ToolbarItemGroup``.
    ///
    /// - Parameter content: The items representing the content of the toolbar.
    nonisolated public func toolbar<Content>(
        @ToolbarContentBuilder content: () -> Content
    ) -> some View where Content: ToolbarContent {
        modifier(ToolbarModifier<Void, Content>(id: nil, content: content(), selection: nil))
    }

    /// Populates the toolbar or navigation bar with the specified items,
    /// allowing for user customization.
    ///
    /// Use this modifier when you want to allow the user to customize the
    /// components and layout of elements in the toolbar. The toolbar modifier
    /// expects a collection of toolbar items which you can provide either by
    /// supplying a collection of views with each view wrapped in a
    /// ``ToolbarItem``.
    ///
    /// - Parameters:
    ///   - id: A unique identifier for this toolbar.
    ///   - content: The content representing the content of the toolbar.
    nonisolated public func toolbar<Content>(
        id: String,
        @ToolbarContentBuilder content: () -> Content
    ) -> some View where Content: CustomizableToolbarContent {
        modifier(ToolbarModifier<String, Content>(id: id, content: content(), selection: nil))
    }
}

// MARK: - ToolbarModifier

@available(OpenSwiftUI_v2_0, *)
struct ToolbarModifier<ID, Content>: PrimitiveViewModifier, MultiViewModifier where Content: ToolbarContent {
    var id: String?
    var content: Content
    var selection: Binding<Int>?

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var base = inputs.base
        base.pushStyleContext(.toolbar)

        var toolbarPreferences = PreferencesInputs(hostKeys: Attribute(value: PreferenceKeys()))
        toolbarPreferences.add(ToolbarContentKey.self)
        toolbarPreferences.add(SearchContentKey.self)
        toolbarPreferences.add(NavigationPropertiesContentKey.self)

        let bridge = PreferenceBridge()
        let bridgeAttribute = ToolbarGraphUtilities.makeBridgeAttribute(bridge: bridge)

        let toolbarInputs = _ToolbarInputs(
            base: base,
            preferences: toolbarPreferences,
            implicitID: 0,
            preferenceBridge: bridgeAttribute
        )
        let toolbarOutputs = Content._makeToolbar(
            content: modifier[offset: { .of(&$0.content) }],
            inputs: toolbarInputs
        )

        var outputs = body(_Graph(), inputs)

        if let newStorage = toolbarOutputs.preferences[ToolbarContentKey.self] {
            let identifier = modifier[offset: { .of(&$0.id) }].value
            let selection = modifier[offset: { .of(&$0.selection) }].value
            outputs.preferences.makePreferenceTransformer(
                inputs: inputs.preferences,
                key: ToolbarKey.self,
                transform: Attribute(
                    TransformToolbar(
                        identifier: identifier,
                        selection: selection,
                        newStorage: newStorage
                    )
                )
            )
        }

        if let searchItem = toolbarOutputs.preferences[SearchContentKey.self] {
            outputs.preferences.makePreferenceTransformer(
                inputs: inputs.preferences,
                key: SearchKey.self,
                transform: Attribute(TransformSearch(searchItem: searchItem))
            )
        }

        if let properties = toolbarOutputs.preferences[NavigationPropertiesContentKey.self] {
            outputs.preferences.makePreferenceTransformer(
                inputs: inputs.preferences,
                key: NavigationPropertiesKey.self,
                transform: Attribute(TransformProperties(properties: properties))
            )
        }

        ToolbarGraphUtilities.wrapOutputs(&outputs, bridge: bridge, inputs: inputs)
        return outputs
    }

    private struct TransformToolbar: StatefulRule {
        @Attribute var identifier: String?
        @Attribute var selection: Binding<Int>?
        @Attribute var newStorage: ToolbarStorage

        typealias Value = (inout ToolbarStorage) -> Void

        mutating func updateValue() {
            var newStorage = newStorage
            if let identifier {
                newStorage.identifier = identifier
            }
            if let selection {
                newStorage.selection = selection
            }
            value = { storage in
                var options: ToolbarStorage.MergeOptions = .prepend
                if !storage.shouldPlaceDefaultNavigationItems {
                    options.insert(.excludeDefaultNavigationLeading)
                }
                if !_SemanticFeature_v4.isEnabled {
                    options.insert(.replaceMatchingPlacements)
                }
                storage.merge(newStorage, options: options)
            }
        }
    }

    private struct TransformSearch: Rule {
        @Attribute var searchItem: ToolbarStorage.SearchItem?

        var value: (inout ToolbarStorage.SearchItem?) -> Void {
            let searchItem = searchItem
            return { value in
                if value == nil {
                    value = searchItem
                }
            }
        }
    }

    private struct TransformProperties: Rule {
        @Attribute var properties: ToolbarStorage.NavigationProperties?

        var value: (inout ToolbarStorage.NavigationProperties?) -> Void {
            let properties = properties
            return { value in
                guard let properties else { return }
                if value == nil {
                    value = properties
                } else {
                    value?.merge(properties)
                }
            }
        }
    }
}

// MARK: - ToolbarGraphUtilities

enum ToolbarGraphUtilities {
    static func makeBridgeAttribute(bridge: PreferenceBridge) -> Attribute<PreferenceBridge> {
        let attribute = Attribute(InvalidateBridge(bridge: bridge))
        attribute.flags = [.invalidatable]
        return attribute
    }

    static func wrapOutputs(
        _ outputs: inout _ViewOutputs,
        bridge: PreferenceBridge,
        inputs: _ViewInputs
    ) {
        var bridgeInputs = inputs
        bridgeInputs.preferences.remove(DisplayList.Key.self)
        bridgeInputs.preferences.remove(AccessibilityNodesKey.self)
        bridgeInputs.preferences.remove(ViewRespondersKey.self)
        bridgeInputs.preferences.hostKeys = Attribute(HostKeys(keys: inputs.preferences.hostKeys))

        var bridged = PreferencesOutputs()
        bridge.wrapOutputs(&bridged, inputs: bridgeInputs)

        var visitor = MultiPreferenceCombinerVisitor(
            outputs: [outputs.preferences, bridged],
            result: .init()
        )
        for key in inputs.preferences.keys {
            key.visitKey(&visitor)
        }
        outputs.preferences = visitor.result
    }

    struct HostKeys: Rule {
        @Attribute var keys: PreferenceKeys

        var value: PreferenceKeys {
            var result = keys
            result.remove(NavigationBarAppearanceKey.self)
            result.remove(TabBarAppearanceKey.self)
            result.remove(BottomBarAppearanceKey.self)
            result.remove(WindowToolbarAppearanceKey.self)
            result.remove(AccessoryBarAppearanceKey.self)
            result.remove(BottomOrnamentAppearanceKey.self)
            return result
        }
    }

    private struct InvalidateBridge: Rule, InvalidatableAttribute, ObservedAttribute {
        let bridge: PreferenceBridge

        var value: PreferenceBridge { bridge }

        static func willInvalidate(attribute: AnyAttribute) {
            attribute.info.body.assumingMemoryBound(to: Self.self).pointee.bridge.invalidate()
        }

        mutating func destroy() {
            bridge.invalidate()
        }
    }
}
