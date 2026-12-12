//
//  PullDownMenuPresentation.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 9DE28F954A821CEC56CB15832E6DD132 (SwiftUI)

import OpenAttributeGraphShims
import OpenCoreGraphicsShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - View + pullDownMenu

@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    func pullDownMenu<MenuContent>(
        menuItems: MenuContent,
        isPresented: Binding<Bool>,
        anchor: Anchor<CGRect>.Source = .bounds
    ) -> some View where MenuContent: View {
        modifier(
            PullDownMenuPresentationModifier(
                isPresented: isPresented,
                menuItems: menuItems,
                anchor: anchor
            )
        )
    }
}

// MARK: - PullDownMenuPresentationModifier

private struct PullDownMenuPresentationModifier<MenuContent>: PrimitiveViewModifier, MultiViewModifier where MenuContent: View {
    @Binding var isPresented: Bool
    var menuItems: MenuContent
    var anchor: Anchor<CGRect>.Source

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        #if os(macOS)
        var outputs = body(_Graph(), inputs)
        let menuItems = Attribute(
            PlatformItemListGenerator(
                content: modifier.value[offset: { .of(&$0.menuItems) }],
                inputs: inputs,
                inputsIncludeGeometry: true
            )
        )
        let isPresented = modifier.value[offset: { .of(&$0._isPresented) }]
        let anchor = modifier.value[offset: { .of(&$0.anchor) }]
        outputs.preferences.makePreferenceTransformer(
            inputs: inputs.preferences,
            key: PullDownMenuPresentation.Key.self,
            transform: Attribute(
                PullDownMenuTransform(
                    menuItems: menuItems,
                    isPresented: WeakAttribute(isPresented),
                    anchor: anchor,
                    controlSize: inputs.base.controlSize,
                    layoutDirection: inputs.layoutDirection,
                    position: inputs.position,
                    size: inputs.size.cgSize,
                    transform: inputs.transform,
                    subgraph: Subgraph.current!
                )
            )
        )
        return outputs
        #else
        return body(_Graph(), inputs)
        #endif
    }
}

#if os(macOS)

// MARK: - PullDownMenuTransform

private struct PullDownMenuTransform: Rule {
    @Attribute var menuItems: PlatformItemList
    @WeakAttribute var isPresented: Binding<Bool>?
    @Attribute var anchor: Anchor<CGRect>.Source
    @Attribute var controlSize: ControlSize
    @Attribute var layoutDirection: LayoutDirection
    @Attribute var position: CGPoint
    @Attribute var size: CGSize
    @Attribute var transform: ViewTransform
    let subgraph: Subgraph

    var value: (inout [PullDownMenuPresentation]) -> Void {
        let geom = AnchorGeometry(
            position: $position,
            size: $size,
            transform: $transform
        )
        return { presentations in
            guard let isPresented, isPresented.wrappedValue else {
                return
            }
            presentations.append(
                PullDownMenuPresentation(
                    items: $menuItems,
                    controlSize: $controlSize,
                    layoutDirection: $layoutDirection,
                    anchorSource: anchor,
                    geom: geom,
                    onDismiss: {
                        isPresented.wrappedValue = false
                    },
                    subgraph: subgraph
                )
            )
        }
    }
}

// MARK: - PullDownMenuPresentation

struct PullDownMenuPresentation {
    var items: Attribute<PlatformItemList>
    var controlSize: Attribute<ControlSize>
    var layoutDirection: Attribute<LayoutDirection>
    var anchorSource: Anchor<CGRect>.Source
    var geom: AnchorGeometry
    var onDismiss: () -> Void
    var subgraph: Subgraph

    struct Key: HostPreferenceKey {
        static let defaultValue: [PullDownMenuPresentation] = []

        static func reduce(
            value: inout [PullDownMenuPresentation],
            nextValue: () -> [PullDownMenuPresentation]
        ) {
            value.append(contentsOf: nextValue())
        }
    }
}

#endif
