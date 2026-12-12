//
//  ImageRendererTests.swift
//  OpenSwiftUITests

import OpenAttributeGraphShims
#if canImport(OpenCombine)
import OpenCombine
#else
import Combine
#endif
import OpenCoreGraphicsShims
import OpenObservation
import OpenRenderBoxShims
import OpenSwiftUI
import Testing

@MainActor
@Suite(.disabled(if: attributeGraphVendor == .oag || renderBoxVendor == .orb))
struct ImageRendererTests {
    @Test
    func coalescesChangesUntilTheNextRender() {
        let renderer = ImageRenderer(content: Color.red)
        #expect(renderer.proposedSize == .unspecified)
        #expect(renderer.scale == 1)
        #expect(!renderer.isOpaque)
        #expect(renderer.colorMode == .nonLinear)
        #expect(!renderer.isObservationEnabled)

        var changes = 0
        let subscription = renderer.objectWillChange.sink { changes += 1 }
        defer { subscription.cancel() }
        renderer.proposedSize = .unspecified
        renderer.scale = 1
        renderer.isOpaque = true
        renderer.colorMode = .linear
        #expect(renderer.isOpaque)
        #expect(renderer.colorMode == .linear)
        #expect(changes == 0)

        renderer.proposedSize = .init(width: 24, height: 12)
        renderer.content = .blue
        renderer.scale = 2
        #expect(changes == 1)
        var size: CGSize?
        renderer.render { measured, _ in size = measured }
        #expect(size == CGSize(width: 24, height: 12))
        renderer.scale = 3
        #expect(changes == 2)
    }

    @Test(arguments: [false, true])
    func imageObservation(enabled: Bool) async {
        let renderer = ImageRenderer(content: EmptyView())
        renderer.isObservationEnabled = enabled
        await confirmation(expectedCount: enabled ? 1 : 0) { changed in
            let image = OpenObservation.withObservationTracking {
                renderer.cgImage
            } onChange: {
                changed()
            }
            #expect(image == nil)
            renderer.proposedSize = .zero
        }
    }

    #if canImport(CoreGraphics)
    @Test
    func cachesImagesUntilTheDisplayListChanges() throws {
        let renderer = ImageRenderer(content: Color.red)
        renderer.proposedSize = .init(width: 16, height: 8)
        renderer.scale = 2
        let first = try #require(renderer.cgImage)
        #expect(first.width == 32)
        #expect(first.height == 16)
        #expect(renderer.cgImage === first)
        #if os(iOS) || os(visionOS)
        let image = try #require(renderer.uiImage)
        #expect(image.scale == 2)
        #expect(renderer.uiImage === image)
        #elseif os(macOS)
        let image = try #require(renderer.nsImage)
        #expect(image.size == CGSize(width: 16, height: 8))
        #expect(renderer.nsImage === image)
        #endif

        renderer.content = .blue
        #if os(iOS) || os(visionOS)
        #expect(renderer.uiImage !== image)
        #elseif os(macOS)
        #expect(renderer.nsImage !== image)
        #endif
        let second = try #require(renderer.cgImage)
        #expect(second !== first)
        renderer.content = .blue
        #expect(renderer.cgImage === second)

        renderer.scale = 3
        #expect(renderer.cgImage === second)
        renderer.proposedSize = .init(width: 8, height: 4)
        let resized = try #require(renderer.cgImage)
        #expect(resized.width == 24)
        #expect(resized.height == 12)
    }

    @Test
    func drawsIntoCallerContext() throws {
        let context = try #require(CGContext(
            data: nil, width: 12, height: 6, bitsPerComponent: 8, bytesPerRow: 48,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let renderer = ImageRenderer(content: Color.white.frame(width: 12, height: 6))
        renderer.render(rasterizationScale: 2) { size, draw in
            #expect(size == CGSize(width: 12, height: 6))
            draw(context)
        }
        let pixels = try #require(context.data)
        #expect(pixels.load(as: UInt32.self) == UInt32.max)
    }
    #endif
}
