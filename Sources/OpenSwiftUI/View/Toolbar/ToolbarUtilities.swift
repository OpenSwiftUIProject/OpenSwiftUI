//
//  ToolbarUtilities.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 0E31079E853BF37F2F0477B683D77398 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - ToolbarPlacementEnvironment

struct ToolbarPlacementEnvironment: StatefulRule {
    @Attribute var placement: ToolbarItemPlacement
    var inputs: _GraphInputs

    typealias Value = EnvironmentValues

    mutating func updateValue() {
        var environment = inputs.environment.value
        environment.toolbarItemPlacement = placement.role
        // TODO: Propagate toolbar dynamic type size, foreground style, and update context.
        value = environment
    }
}

// MARK: - ToolbarViewListVisitor

struct ToolbarViewListVisitor: ViewListVisitor {
    enum ContinuationMode: Hashable {
        case item
        case group
    }

    var implicitID: Int
    var placement: ToolbarItemPlacement.Role
    var defaultItemKind: ToolbarDefaultItemKind?
    var behavior: ToolbarCustomizationBehavior.Role
    var defaultVisibility: Visibility
    var isHidden: Bool
    var options: ToolbarCustomizationOptions
    var preferenceBridge: WeakBox<PreferenceBridge>
    var continuationMode: ContinuationMode
    var index: Int = 0
    var groupItems: [ToolbarStorage.Item]?
    var groupCollapsed: ToolbarStorage.GroupItem.CollapsedContent?
    var identifier: String?
    var wasSectioned: Bool = false
    var outputs: [ToolbarStorage.Entry] = []

    mutating func visit(view: _ViewList_View, traits: ViewTraitCollection) -> Bool {
        let isGrouped = traits.groupDepth > 0
        if traits.isEmptyView {
            finalizeGroup()
            return continuationMode == .group
        }
        // TODO: Check `ControlGroupCollapsedViewKey` once `ControlGroup` is implemented.
        if traits.isSectionFooter {
            wasSectioned = true
            return true
        }
        if !isGrouped {
            if groupItems != nil {
                finalizeGroup()
            }
        } else if groupItems == nil {
            groupItems = []
        }

        let item = ToolbarStorage.Item(
            id: .init(viewID: view.id, implicitID: implicitID, index: index, customID: identifier),
            placement: placement,
            defaultItemKind: defaultItemKind?.kind,
            behavior: behavior,
            defaultVisibility: defaultVisibility,
            isHidden: isHidden,
            options: options,
            view: view,
            platformItem: nil,
            preferenceBridge: preferenceBridge,
            isHeaderFooter: traits.isSectionHeader || traits.isSectionFooter
        )
        index += 1

        if groupItems != nil {
            groupItems?.append(item)
        } else {
            outputs.append(.init(kind: .item(item)))
        }
        return continuationMode == .group || isGrouped
    }

    mutating func finalizeGroup() {
        guard let items = groupItems else { return }
        groupItems = nil
        let collapsed = groupCollapsed
        groupCollapsed = nil
        guard !items.isEmpty else { return }
        let group = ToolbarStorage.GroupItem(
            identifier: identifier,
            placement: placement,
            behavior: behavior,
            defaultVisibility: defaultVisibility,
            isHidden: isHidden,
            options: options,
            items: items,
            collapsedContent: collapsed
        )
        outputs.append(.init(kind: .group(group)))
    }
}

#if os(macOS)
// MARK: - View + Dynamic Toolbar Style Context

extension View {
    func dynamicToolbarStyleContext() -> some View {
        modifier(
            StaticIf(in: .toolbar) {
                ToolbarStyleContextModifier()
            } else: {
                EmptyModifier()
            }
        )
    }
}

// MARK: - ToolbarStyleContextModifier

struct ToolbarStyleContextModifier: UnaryViewModifier, PrimitiveViewModifier {
    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        guard let isInOverflow = inputs[ToolbarIsInOverflowInput.self].attribute else {
            return body(_Graph(), inputs)
        }
        var newInputs = inputs
        newInputs.base.pushStyleContext(ToolbarStyleContext())
        newInputs[ToolbarIsInOverflowInput.self] = .init()
        let content = Attribute(MakeContent(isInOverflow: isInOverflow))
        return DynamicContextModifier.makeDebuggableView(
            modifier: _GraphValue(content),
            inputs: newInputs,
            body: body
        )
    }

    private struct MakeContent: Rule {
        @Attribute var isInOverflow: Bool

        var value: DynamicContextModifier {
            DynamicContextModifier(isInOverflow: isInOverflow)
        }
    }

    private struct DynamicContextModifier: ViewModifier {
        var isInOverflow: Bool

        func body(content: Content) -> some View {
            if isInOverflow {
                content.styleContext(.menu)
            } else {
                content.styleContext(.toolbar)
            }
        }
    }
}

// MARK: - ToolbarIsInOverflowInput

struct ToolbarIsInOverflowInput: ViewInput {
    static let defaultValue: OptionalAttribute<Bool> = .init()
}
#endif
