//
//  PlatformItemListButtonStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - PlatformItemListButtonStyle

struct PlatformItemListButtonStyle: PrimitiveButtonStyle {
    @Environment(\.tintColor) private var tint
    @Environment(\.displayMenuAsPalette) private var displayMenuAsPalette
    @Environment(\.paletteSelectionEffect) private var effect
    #if os(iOS) || os(visionOS)
    @Environment(\.menuActionDismissBehavior) private var menuDismissBehavior
    #endif

    func makeBody(configuration: Configuration) -> some View {
        StaticIf(Semantics.ButtonHierarchicalTextLevels.self) {
            LabelGroup { configuration.label }
        } else: {
            configuration.label
        }
        .onPlatformContainerSelection(configuration.trigger, isMomentary: true)
        .modifier(PlatformButtonActionModifier(action: configuration.trigger))
        .platformItemTint(tint)
        #if os(iOS) || os(visionOS)
        .platformItemKeepsMenuPresented(menuDismissBehavior == .disabled)
        #endif
        .transformPlatformItemList(LayoutPlatformItemListFlags.self) { list in
            list.modify { item in
                guard item.systemItem == nil else { return }
                item.systemItem = displayMenuAsPalette ? .palette(effect) : .button
            }
        }
    }
}

// MARK: - PlatformButtonActionModifier

struct PlatformButtonActionModifier: PrimitiveViewModifier, MultiViewModifier {
    var action: (() -> Void)?

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var outputs = body(_Graph(), inputs)
        if inputs.preferences.requiresPlatformItems, inputs.platformItemFeatures.contains(.selection) {
            let action = Attribute(Focus(root: modifier.value, keyPath: \.action))
            let selection = Attribute(PlatformButtonActionTransform.SelectionContent(
                action: action,
                isEnabled: inputs.isEnabled,
                springLoadingBehavior: inputs.base.springLoadingBehavior
            ))
            let transform = PlatformButtonActionTransform.MakeTransform(selection: selection)
            PlatformButtonActionTransform.transformPlatformItemsOutputs(
                &outputs,
                inputs: inputs,
                modifier: _GraphValue(transform)
            )
        }
        return outputs
    }
}

// MARK: - PlatformButtonActionTransform

struct PlatformButtonActionTransform: UnaryPlatformItemsModifier, PrimitiveViewModifier {
    var selection: PlatformItem.SelectionContent

    static var features: PlatformItem.Features { .selection }

    static func updateItem(modifier: Self, item: inout PlatformItem) {
        item.selection = modifier.selection
    }

    struct MakeTransform: Rule {
        @Attribute var selection: PlatformItem.SelectionContent

        var value: PlatformButtonActionTransform {
            PlatformButtonActionTransform(selection: selection)
        }
    }

    struct SelectionContent: Rule {
        @Attribute var action: (() -> Void)?
        @Attribute var isEnabled: Bool
        @Attribute var springLoadingBehavior: SpringLoadingBehavior

        var value: PlatformItem.SelectionContent {
            var options: PlatformItem.SelectionContent.Options = isEnabled ? ._1 : []
            if springLoadingBehavior == .enabled {
                options.formUnion(._2)
            }
            return PlatformItem.SelectionContent(
                onSelectAction: WeakAttribute($action),
                onDeselectAction: WeakAttribute(),
                options: options
            )
        }
    }
}
