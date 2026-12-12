//
//  RenderedImageTests.swift
//  OpenSwiftUICoreTests

import OpenCoreGraphicsShims
import OpenRenderBoxShims
import OpenSwiftUICore
import Testing

struct RenderedImageTests {
    @Test
    func comparesRenderingInputsWithoutDrawing() {
        let size = CGSize(width: 8, height: 6)
        let draw: (inout GraphicsContext) -> Void = { _ in
            Issue.record("Image equality must not draw the image.")
        }
        let image = Image(size: size, renderer: draw)
        let copy = image
        #expect(image == copy)
        #expect(image != Image(size: size, options: .init(), renderer: draw))
        #expect(image != Image(size: .zero, renderer: draw))
        #expect(image != Image(size: size, label: Text(verbatim: "Icon"), renderer: draw))
        #expect(image != Image(size: size, opaque: true, renderer: draw))
        #expect(image != Image(size: size, colorMode: .linear, renderer: draw))
        #expect(image != Image(size: size) { _ in })
    }

    @Test
    func emptyImagePreservesItsLabel() {
        let label = Text(verbatim: "Icon")
        let image = Image(size: .zero, label: label) { _ in }
        let context = ImageResolutionContext(environment: EnvironmentValues())
        #expect(image.resolveNamedImage(in: context) == nil)
        let resolved = image.resolve(in: context)
        #expect(resolved.image.contents == nil)
        #expect(resolved.image.scale == 1)
        #expect(resolved.size == .zero)
        #expect(resolved.label == .text(label))
        #expect(resolved.decorative)
    }

    @Test(.enabled(if: renderBoxVendor == .orb))
    func retriesAfterBitmapCreationFails() {
        var draws = 0
        let image = Image(size: CGSize(width: 8, height: 6)) { _ in draws += 1 }
        let context = ImageResolutionContext(environment: EnvironmentValues())
        #expect(image.resolve(in: context).image.contents == nil)
        #expect(image.resolve(in: context).image.contents == nil)
        #expect(draws == 2)
    }

    @Test(.enabled(if: renderBoxVendor == .rb))
    func cachesDrawingButResolvesPresentationInTheCurrentEnvironment() {
        var draws: [Bool] = []
        let image = Image(size: CGSize(width: 8, height: 6)) { context in
            draws.append(context.environment.isEnabled)
        }
        var environment = EnvironmentValues()
        environment.displayScale = 2
        #expect(draws.isEmpty)
        let first = image.resolve(in: .init(environment: environment))
        #expect(first.image.pixelSize == CGSize(width: 16, height: 12))
        #expect(!first.decorative)
        #expect(draws == [true])

        environment.defaultRenderingMode = .template
        let template = image.resolve(in: .init(environment: environment))
        #expect(template.image.isTemplate)
        #expect(template.image.contents == first.image.contents)
        environment.redactionReasons = .placeholder
        let placeholder = image.resolve(in: .init(environment: environment))
        #expect(placeholder.image.contents != first.image.contents)
        #expect(draws == [true])

        environment.redactionReasons = []
        environment.isEnabled = false
        _ = image.resolve(in: .init(environment: environment))
        #expect(draws == [true, false])
        environment.displayScale = 3
        let scaled = image.resolve(in: .init(environment: environment))
        #expect(scaled.image.pixelSize == CGSize(width: 24, height: 18))
        #expect(draws == [true, false, false])
    }
}
