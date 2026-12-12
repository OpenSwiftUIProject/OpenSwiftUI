//
//  ResolvedImageTests.swift
//  OpenSwiftUICoreTests

import OpenAttributeGraphShims
import OpenCoreGraphicsShims
@_spi(Private) @_spi(ForOpenSwiftUIOnly) @testable import OpenSwiftUICore
import Testing

@MainActor
struct ResolvedImageTests {
    private func resolved(
        _ contents: GraphicsImage.Contents,
        template: Bool = false,
        background: SymbolVariants.Shape? = nil
    ) -> Image.Resolved {
        Image.Resolved(
            image: GraphicsImage(
                contents: contents,
                scale: 1,
                unrotatedPixelSize: CGSize(width: 20, height: 12),
                orientation: .up,
                isTemplate: template
            ),
            decorative: true,
            label: nil,
            backgroundShape: background
        )
    }

    @Test
    func foregroundColorOnlyTintsTemplateImages() {
        let original = resolved(.color(.black))
        let unchanged = original.foregroundColor {
            Issue.record("An original image must not resolve a tint.")
            return .red
        }
        #expect(unchanged.image.maskColor == nil)

        let template = resolved(.color(.black), template: true)
        let tinted = template.foregroundColor { .red }
        #expect(tinted.image.maskColor == .red)
        #expect(template.image.maskColor == .white)
    }

    @Test
    func backgroundStyleSurvivesAnImageChange() {
        var image = resolved(.color(.black), background: .circle)
        #expect(image.styleResolverMode.options.contains(.background))
        image.image = resolved(.color(.red), template: true).image
        #expect(image.styleResolverMode.options.contains(.background))
    }

    @Test
    func differentContentFadesUnlessInterpolationIsExplicit() {
        let from = resolved(.color(.red))
        let to = resolved(.color(.blue))
        var state = ContentTransition.State(transition: .interpolate, style: .sessionWidget)
        state.transition.style = .animatedWidget
        state.transition.isReplaceable = true
        from.modifyTransition(state: &state, to: to)
        #expect(state.transition.isNamed(.opacity))
        #expect(state.transition.style == nil)
        #expect(state.transition.isReplaceable)
        #expect(state.style == .sessionWidget)

        state = .init(transition: .interpolate, options: [.animatesDifferentContent])
        from.modifyTransition(state: &state, to: to)
        #expect(state.transition == .interpolate)
    }

    private func transitionWhenRetinting(
        from source: GraphicsImage.Contents,
        to destination: GraphicsImage.Contents
    ) -> ContentTransition {
        let from = resolved(source, template: true)
        let to = resolved(destination, template: true).foregroundColor { .red }
        var state = ContentTransition.State(transition: .interpolate)
        from.modifyTransition(state: &state, to: to)
        return state.transition
    }

    #if canImport(CoreGraphics)
    @Test
    func bitmapTransitionDependsOnImageIdentity() throws {
        let image = try #require(CGImage.context(20, 12, prefersMask: true)?.makeImage())
        let other = try #require(CGImage.context(20, 12, prefersMask: true)?.makeImage())
        #expect(transitionWhenRetinting(from: .cgImage(image), to: .cgImage(image)) == .interpolate)
        #expect(transitionWhenRetinting(from: .cgImage(image), to: .cgImage(other)) == .opacity)
    }
    #endif

    @Test
    func vectorLayerTransitionDependsOnContentsIdentity() {
        let contents = VectorImageContents()
        let source = VectorImageLayer(contents)
        var renamed = VectorImageLayer(contents)
        renamed.name = "renamed"
        let other = VectorImageLayer(VectorImageContents())
        #expect(transitionWhenRetinting(from: .vectorLayer(source), to: .vectorLayer(renamed)) == .interpolate)
        #expect(transitionWhenRetinting(from: .vectorLayer(source), to: .vectorLayer(other)) == .opacity)
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func archivedImageEmitsContentTransition() {
        Update.perform {
            let graph = ViewGraph(rootViewType: Image.Resolved.self, requestedOutputs: [.layout, .displayList])
            defer { graph.invalidate() }
            graph.data.inputs.archivedView = .isArchived
            graph.setRootView(resolved(.color(.red)))
            #expect(graph.sizeThatFits(.unspecified) == CGSize(width: 20, height: 12))
            graph.instantiate()
            let (list, _) = graph.displayList()
            guard case let .effect(.contentTransition(state), _) = list.items.first?.value else {
                Issue.record("Expected a transition for the archived image.")
                return
            }
            #expect(state.transition.isNamed(.fadeIfDifferent))
        }
    }
}
