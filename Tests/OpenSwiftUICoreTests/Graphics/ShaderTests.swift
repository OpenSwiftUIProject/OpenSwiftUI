//
//  ShaderTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenRenderBoxShims
@testable import OpenSwiftUICore
import Testing

struct ShaderTests {
    @Test
    func dynamicLookupSharesLibraryIdentity() throws {
        let library = ShaderLibrary.bundle(.main)
        let backend = try #require(library.rbShaderLibrary)

        #expect(library.sample.library == ShaderLibrary(rbShaderLibrary: backend))
        #expect(ShaderLibrary.sample.library == .default)
        #expect(library.sample(.float(2)).arguments == [.float(2)])
    }

    @Test
    func disabledEffectDropsShaderAndSamplingState() {
        var shader = ShaderLibrary.sample(.float(2))
        shader.dithersColor = true
        shader.alphaOnlyLayer = true
        shader.options.insert(.distortionFilter)
        let offset = CGSize(width: 4, height: 6)

        let disabled = shader.resolve(in: EnvironmentValues(), maxSampleOffset: offset, enabled: false)
        #expect(disabled.rbShader == nil)
        #expect(disabled.maxSampleOffset == .zero)
        #expect(disabled.options == [])

        let enabled = shader.resolve(in: EnvironmentValues(), maxSampleOffset: offset)
        #expect(enabled.maxSampleOffset == offset)
        #expect(enabled.rbFilterFlags == [.distortion, .dithersColor, .alphaOnlyLayer])
        #expect(enabled.rbFillFlags == .dithersColor)
        guard case let .filter(.shader(filter)) = enabled.effectValue(size: CGSize(width: 8, height: 10)) else {
            Issue.record("Expected a shader filter")
            return
        }
        #expect(filter.size == CGSize(width: 8, height: 10))
        #expect(filter.shader == enabled)
    }

    @Test(.enabled(if: renderBoxVendor == .rb))
    func paintAnimationUpdatesASeparateShader() throws {
        let shader = ShaderLibrary.sample(
            .float2(2, 3),
            .floatArray([4, 5]),
            .data(Data([6])),
            .boundingRect
        )
        let resolved = shader.resolvePaint(in: EnvironmentValues())
        let original = try #require(resolved.rbShader)
        var paint = _ShapeStyle_Pack.Fill.paint(_AnyResolvedPaint(resolved))
        var animation = paint.animatableData
        #expect(animation.magnitudeSquared == 54)

        animation.scale(by: 2)
        paint.animatableData = animation

        guard case let .paint(animated) = paint,
              let resolved = animated.protobufPaint as? Shader.ResolvedShader else {
            Issue.record("Expected an animated shader paint")
            return
        }
        let updated = try #require(resolved.rbShader)
        #expect(updated !== original)
        #expect(updated.numberOfArguments == 4)
        #expect(original.argument(at: 0).bytes?.load(as: Float.self) == 2)
        #expect(updated.argument(at: 0).bytes?.load(as: Float.self) == 4)
        #expect(updated.argument(at: 1).count == 2)
        #expect(updated.argument(at: 1).flags == 3)
        #expect(updated.argument(at: 1).bytes?.load(as: Float.self) == 8)
        #expect(updated.argument(at: 2).bytes?.load(as: UInt8.self) == 6)
        #expect(updated.argument(at: 3).type == 6)
    }

    #if os(macOS)
    @Test(.enabled(if: renderBoxVendor == .rb))
    func resolvedShaderArchiveMatchesRenderBoxDecoding() throws {
        let library = ShaderLibrary(data: Data([1, 2, 3]))
        var shader = library.sample(.float3(2, 3, 4))
        shader.dithersColor = true
        let original = shader.resolve(in: EnvironmentValues(), maxSampleOffset: CGSize(width: 5, height: 6))
        let data = try ProtobufEncoder.encoding { try original.encode(to: &$0) }
        var decoder = ProtobufDecoder(data)
        let decoded: Shader.ResolvedShader
        do {
            decoded = try Shader.ResolvedShader(from: &decoder)
        } catch let error as NSError where error.domain == "RBCodableError" && error.code == -1 {
            // Some RenderBox versions reject their own shader archives.
            let rbShader = try #require(original.rbShader)
            let delegate = ORBArchiveDelegate(0)
            let archive = try rbShader.encodedData(for: delegate)
            #expect(throws: error) {
                try ORBShader.decodedObject(with: archive, delegate: delegate)
            }
            return
        }
        #expect(decoded.maxSampleOffset == CGSize(width: 5, height: 6))
        #expect(decoded.options == [.dithersColor])

        let decodedShader = try #require(decoded.rbShader)
        #expect(decodedShader.function == "sample")
        try #require(decodedShader.numberOfArguments == 1)
        let argument = decodedShader.argument(at: 0)
        try #require(argument.type == 3 && argument.count == 1)
        let values = try #require(argument.bytes).assumingMemoryBound(to: Float.self)
        withExtendedLifetime(decodedShader) {
            #expect(Array(UnsafeBufferPointer(start: values, count: 3)) == [2, 3, 4])
        }
    }
    #endif

    #if canImport(ObjectiveC)
    @Test(.enabled(if: renderBoxVendor == .rb && ORBDevice.sharedDefault() != nil))
    @available(OpenSwiftUI_v6_0, *)
    func compileReportsRenderBoxError() async {
        let shader = ShaderLibrary(data: Data([1, 2, 3])).missingShader(.color(.red))

        await #expect(throws: (any Error).self) {
            try await shader.compile(as: .shapeStyle)
        }
    }
    #endif
}
