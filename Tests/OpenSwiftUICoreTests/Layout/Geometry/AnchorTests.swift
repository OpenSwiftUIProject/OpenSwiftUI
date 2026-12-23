//
//  AnchorTests.swift
//  OpenSwiftUICoreTests

import OpenAttributeGraphShims
import OpenCoreGraphicsShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import Testing

private struct GlobalPointAnchor: AnchorProtocol {
    var point: CGPoint

    static var defaultAnchor: CGPoint { .zero }

    func prepare(geometry _: AnchorGeometry) -> CGPoint { point }

    static func hashValue(_ value: CGPoint, into hasher: inout Hasher) {
        CGPoint.hashValue(value, into: &hasher)
    }
}

private struct GlobalRectAnchor: AnchorProtocol {
    var rect: CGRect

    static var defaultAnchor: CGRect { .zero }

    func prepare(geometry _: AnchorGeometry) -> CGRect { rect }

    static func hashValue(_ value: CGRect, into hasher: inout Hasher) {
        CGRect.hashValue(value, into: &hasher)
    }
}

private func makeRootTransform(offset: CGSize = CGSize(width: -10, height: -20)) -> ViewTransform {
    var transform = ViewTransform()
    transform.appendTranslation(offset)
    transform.appendCoordinateSpace(name: "root")
    return transform
}

struct AnchorTests {
    private var placeholderGeometry: AnchorGeometry {
        AnchorGeometry(
            position: Attribute(identifier: .nil),
            size: Attribute(identifier: .nil),
            transform: Attribute(identifier: .nil)
        )
    }

    @Test
    func convertGlobalRectAnchorToLocalSpace() {
        let rootTransform = makeRootTransform()
        let sourceTransform = rootTransform.withPosition(CGPoint(x: 100, y: 50))
        let siblingTransform = rootTransform.withPosition(CGPoint(x: 30, y: 10))

        let anchor = Anchor<CGRect>.Source(
            anchor: GlobalRectAnchor(rect: CGRect(x: 110, y: 70, width: 80, height: 40))
        ).prepare(geometry: placeholderGeometry)

        #expect(anchor.convert(to: rootTransform) == CGRect(x: 100, y: 50, width: 80, height: 40))
        #expect(anchor.convert(to: sourceTransform) == CGRect(x: 0, y: 0, width: 80, height: 40))
        #expect(anchor.convert(to: siblingTransform) == CGRect(x: 70, y: 40, width: 80, height: 40))
    }

    @Test
    func convertGlobalPointAnchorToLocalSpace() {
        let rootTransform = makeRootTransform()
        let sourceTransform = rootTransform.withPosition(CGPoint(x: 100, y: 50))
        let siblingTransform = rootTransform.withPosition(CGPoint(x: 30, y: 10))

        let anchor = Anchor<CGPoint>.Source(
            anchor: GlobalPointAnchor(point: CGPoint(x: 150, y: 90))
        ).prepare(geometry: placeholderGeometry)

        #expect(anchor.convert(to: rootTransform) == CGPoint(x: 140, y: 70))
        #expect(anchor.convert(to: sourceTransform) == CGPoint(x: 40, y: 20))
        #expect(anchor.convert(to: siblingTransform) == CGPoint(x: 110, y: 60))
    }

    @Test
    func convertGlobalAnchorWithAffineTransform() {
        let rootTransform = makeRootTransform()
        var scaledTransform = rootTransform
        scaledTransform.appendAffineTransform(CGAffineTransform(scaleX: 0.5, y: 0.25), inverse: false)

        let rectAnchor = Anchor<CGRect>.Source(
            anchor: GlobalRectAnchor(rect: CGRect(x: 110, y: 70, width: 80, height: 40))
        ).prepare(geometry: placeholderGeometry)
        let pointAnchor = Anchor<CGPoint>.Source(
            anchor: GlobalPointAnchor(point: CGPoint(x: 150, y: 90))
        ).prepare(geometry: placeholderGeometry)

        #expect(rectAnchor.convert(to: scaledTransform) == CGRect(x: 50, y: 12.5, width: 40, height: 10))
        #expect(pointAnchor.convert(to: scaledTransform) == CGPoint(x: 70, y: 17.5))
    }

    @Test
    func convertArrayAndOptionalAnchors() {
        let rootTransform = makeRootTransform()
        let siblingTransform = rootTransform.withPosition(CGPoint(x: 30, y: 10))
        let geometry = placeholderGeometry

        let pointsAnchor = Anchor<[CGPoint]>.Source([
            Anchor<CGPoint>.Source(anchor: GlobalPointAnchor(point: CGPoint(x: 110, y: 70))),
            Anchor<CGPoint>.Source(anchor: GlobalPointAnchor(point: CGPoint(x: 150, y: 90))),
            Anchor<CGPoint>.Source(anchor: GlobalPointAnchor(point: CGPoint(x: 190, y: 110))),
        ]).prepare(geometry: geometry)
        #expect(
            pointsAnchor.convert(to: siblingTransform) == [
                CGPoint(x: 70, y: 40),
                CGPoint(x: 110, y: 60),
                CGPoint(x: 150, y: 80),
            ]
        )

        let someAnchor = Anchor<CGRect?>.Source(
            Anchor<CGRect>.Source(
                anchor: GlobalRectAnchor(rect: CGRect(x: 110, y: 70, width: 80, height: 40))
            )
        ).prepare(geometry: geometry)
        #expect(someAnchor.convert(to: siblingTransform) == CGRect(x: 70, y: 40, width: 80, height: 40))

        let nilAnchor = Anchor<CGRect?>.Source(nil).prepare(geometry: geometry)
        #expect(nilAnchor.convert(to: siblingTransform) == nil)
    }

    @MainActor
    @Suite(.disabled(if: attributeGraphVendor == .oag))
    struct GraphTests {
        private func withAnchorGeometry(
            position: CGPoint,
            size: CGSize,
            transform: ViewTransform,
            _ body: (AnchorGeometry) -> Void
        ) {
            let graph = Graph()
            let subgraph = Subgraph(graph: graph)
            defer { subgraph.invalidate() }
            subgraph.apply {
                let geometry = AnchorGeometry(
                    position: Attribute(value: position),
                    size: Attribute(value: size),
                    transform: Attribute(value: transform)
                )
                body(geometry)
            }
        }

        @Test
        func prepareAndConvertRectAndPointAnchors() {
            let rootTransform = makeRootTransform()
            let sourcePosition = CGPoint(x: 100, y: 50)
            let sourceSize = CGSize(width: 80, height: 40)
            let sourceTransform = rootTransform.withPosition(sourcePosition)
            let siblingTransform = rootTransform.withPosition(CGPoint(x: 30, y: 10))
            var scaledTransform = rootTransform
            scaledTransform.appendAffineTransform(CGAffineTransform(scaleX: 0.5, y: 0.25), inverse: false)

            withAnchorGeometry(
                position: sourcePosition,
                size: sourceSize,
                transform: rootTransform
            ) { geometry in
                let boundsAnchor = Anchor<CGRect>.Source.bounds.prepare(geometry: geometry)
                let localRect = CGRect(x: 5, y: 10, width: 20, height: 30)
                let rectAnchor = Anchor<CGRect>.Source.rect(localRect).prepare(geometry: geometry)
                let unitPointRectAnchor = Anchor<CGRect>.Source.unitPoint(.center).prepare(geometry: geometry)
                let pointAnchor = Anchor<CGPoint>.Source.point(CGPoint(x: 12, y: 8)).prepare(geometry: geometry)
                let centerAnchor = Anchor<CGPoint>.Source.center.prepare(geometry: geometry)

                // Round-trip back into the source view's local space.
                #expect(boundsAnchor.convert(to: sourceTransform) == CGRect(origin: .zero, size: sourceSize))
                #expect(rectAnchor.convert(to: sourceTransform) == localRect)
                #expect(unitPointRectAnchor.convert(to: sourceTransform) == CGRect(x: 40, y: 20, width: 0, height: 0))
                #expect(pointAnchor.convert(to: sourceTransform) == CGPoint(x: 12, y: 8))
                #expect(centerAnchor.convert(to: sourceTransform) == CGPoint(x: 40, y: 20))

                // Convert into the root host space.
                #expect(boundsAnchor.convert(to: rootTransform) == CGRect(x: 100, y: 50, width: 80, height: 40))
                #expect(rectAnchor.convert(to: rootTransform) == CGRect(x: 105, y: 60, width: 20, height: 30))
                #expect(pointAnchor.convert(to: rootTransform) == CGPoint(x: 112, y: 58))
                #expect(centerAnchor.convert(to: rootTransform) == CGPoint(x: 140, y: 70))

                // Convert into a sibling view's local space.
                #expect(boundsAnchor.convert(to: siblingTransform) == CGRect(x: 70, y: 40, width: 80, height: 40))
                #expect(rectAnchor.convert(to: siblingTransform) == CGRect(x: 75, y: 50, width: 20, height: 30))
                #expect(pointAnchor.convert(to: siblingTransform) == CGPoint(x: 82, y: 48))
                #expect(centerAnchor.convert(to: siblingTransform) == CGPoint(x: 110, y: 60))

                // Convert into a scaled view's local space.
                #expect(boundsAnchor.convert(to: scaledTransform) == CGRect(x: 50, y: 12.5, width: 40, height: 10))
                #expect(centerAnchor.convert(to: scaledTransform) == CGPoint(x: 70, y: 17.5))
            }

            let scaledChildPosition = CGPoint(x: 50, y: 12.5)
            let scaledChildSize = CGSize(width: 40, height: 10)
            withAnchorGeometry(
                position: scaledChildPosition,
                size: scaledChildSize,
                transform: scaledTransform
            ) { geometry in
                let boundsAnchor = Anchor<CGRect>.Source.bounds.prepare(geometry: geometry)
                let scaledChildTransform = scaledTransform.withPosition(scaledChildPosition)

                #expect(boundsAnchor.convert(to: scaledChildTransform) == CGRect(origin: .zero, size: scaledChildSize))
                #expect(boundsAnchor.convert(to: rootTransform) == CGRect(x: 100, y: 50, width: 80, height: 40))
            }
        }

        @Test
        func geometryProxySubscriptResolvesAnchors() {
            let rootTransform = makeRootTransform()
            let graph = Graph()
            let subgraph = Subgraph(graph: graph)
            defer { subgraph.invalidate() }

            subgraph.apply {
                let sourceGeometry = AnchorGeometry(
                    position: Attribute(value: CGPoint(x: 100, y: 50)),
                    size: Attribute(value: CGSize(width: 80, height: 40)),
                    transform: Attribute(value: rootTransform)
                )
                let boundsAnchor = Anchor<CGRect>.Source.bounds.prepare(geometry: sourceGeometry)
                let centerAnchor = Anchor<CGPoint>.Source.center.prepare(geometry: sourceGeometry)

                let owner = Attribute(value: 0)
                let proxy = GeometryProxy(
                    owner: owner.identifier,
                    size: Attribute(value: ViewSize.fixed(CGSize(width: 200, height: 120))),
                    environment: Attribute(value: EnvironmentValues()),
                    transform: Attribute(value: rootTransform),
                    position: Attribute(value: CGPoint(x: 30, y: 10)),
                    safeAreaInsets: nil,
                    seed: 1
                )

                #expect(proxy[boundsAnchor] == CGRect(x: 70, y: 40, width: 80, height: 40))
                #expect(proxy[centerAnchor] == CGPoint(x: 110, y: 60))
            }
        }
    }
}
