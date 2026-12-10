//
//  CustomViewModifierTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly) @testable import OpenSwiftUICore
import Testing

@MainActor
@Suite(.disabled(if: attributeGraphVendor == .oag))
struct CustomViewModifierTests {
    @Test(arguments: [true, false])
    func forwardedContentKeepsItsBinding(includeInnerContent: Bool) {
        let content = Color.red.frame(width: 20, height: 20)
            .modifier(ForwardingModifier(includeInnerContent: includeInnerContent))

        #expect(size(of: content) == CGSize(width: 20, height: includeInnerContent ? 30 : 20))
        #expect(size(of: content.modifier(LegacyBinding())) == CGSize(width: 20, height: includeInnerContent ? 20 : 10))
    }

    private func size<Content: View>(of content: Content) -> CGSize {
        Update.perform {
            let graph = ViewGraph(rootViewType: Content.self, requestedOutputs: .layout)
            defer { graph.invalidate() }
            graph.setRootView(content)
            return graph.sizeThatFits(.unspecified)
        }
    }

    private struct ForwardingModifier: ViewModifier {
        var includeInnerContent: Bool
        var forwarded: AnyView?

        func body(content: Content) -> some View {
            if let forwarded {
                if includeInnerContent {
                    VStack(spacing: 0) {
                        forwarded
                        content
                    }
                } else {
                    forwarded
                }
            } else {
                Color.green.frame(width: 20, height: 10)
                    .modifier(Self(includeInnerContent: includeInnerContent, forwarded: AnyView(content)))
            }
        }
    }

    private struct LegacyBinding: PrimitiveViewModifier, _GraphInputsModifier {
        static func _makeInputs(modifier: _GraphValue<Self>, inputs: inout _GraphInputs) {
            inputs[Semantics.ViewModifierContentKeepsBinding.self] = false
        }
    }
}
