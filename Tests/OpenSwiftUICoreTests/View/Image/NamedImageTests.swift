//
//  NamedImageTests.swift
//  OpenSwiftUICoreTests

#if canImport(DeveloperToolsSupport)
import DeveloperToolsSupport
#endif
import Foundation
import OpenCoreGraphicsShims
@_spi(Private)
@testable
#if OPENSWIFTUI_ENABLE_PRIVATE_IMPORTS
@_private(sourceFile: "NamedImage.swift")
#endif
import OpenSwiftUICore
import Testing

// MARK: - NamedImage.Errors Tests

struct NamedImageErrorsTests {
    @Test
    func conformsToError() {
        let error: any Error = NamedImage.Errors.missingCatalogImage
        #expect(error is NamedImage.Errors)
    }
}

// MARK: - NamedImage.Key Tests

struct NamedImageKeyTests {
    @Test
    func bitmapKeyInitFromEnvironment() {
        var env = EnvironmentValues()
        env.displayScale = 3.0
        env.layoutDirection = .rightToLeft
        env.displayGamut = .displayP3
        let key = NamedImage.BitmapKey(
            name: "icon",
            location: .bundle(.main),
            in: env
        )
        #expect(key.name == "icon")
        #expect(key.scale == 3.0)
        #expect(key.layoutDirection == .rightToLeft)
        #expect(key.gamut == .displayP3)
    }

    @Test
    func bitmapKeySizeClassConversion() {
        var env = EnvironmentValues()

        env.horizontalSizeClass = .compact
        env.verticalSizeClass = .regular
        let key1 = NamedImage.BitmapKey(name: "a", location: .system, in: env)
        #expect(key1.horizontalSizeClass == 1)
        #expect(key1.verticalSizeClass == 2)

        env.horizontalSizeClass = .regular
        env.verticalSizeClass = .compact
        let key2 = NamedImage.BitmapKey(name: "a", location: .system, in: env)
        #expect(key2.horizontalSizeClass == 2)
        #expect(key2.verticalSizeClass == 1)
    }

    @Test
    func bitmapKeyRoundTrip() throws {
        let key = NamedImage.BitmapKey(
            catalogKey: CatalogKey(colorScheme: .dark, contrast: .increased),
            name: "icon",
            scale: 3,
            location: .bundle(.main),
            layoutDirection: .rightToLeft,
            locale: Locale(identifier: "en_US"),
            gamut: .displayP3,
            idiom: 1,
            subtype: 2,
            horizontalSizeClass: 1,
            verticalSizeClass: 2
        )
        let data = try ProtobufEncoder.encoding(key)
        var decoder = ProtobufDecoder(data)
        let decoded = try NamedImage.BitmapKey(from: &decoder)
        #if os(macOS)
        var expected = key
        expected.horizontalSizeClass = 0
        expected.verticalSizeClass = 0
        #expect(decoded == expected)
        #else
        #expect(decoded == key)
        #endif
        #expect(decoded.gamut == .displayP3)
    }

    @Test
    func bitmapKeyRequiresCatalogKey() {
        var decoder = ProtobufDecoder(Data([0x30, 0x01]))
        #expect(throws: ProtobufDecoder.DecodingError.failed) {
            try NamedImage.BitmapKey(from: &decoder)
        }
    }

    @Test
    func unknownGamutFallsBackToSRGB() throws {
        let data = ProtobufEncoder.encoding { encoder in
            encoder.emptyField(1)
            encoder.uintField(6, UInt.max)
        }
        var decoder = ProtobufDecoder(data)
        let key = try NamedImage.BitmapKey(from: &decoder)
        #expect(key.gamut == .sRGB)
    }

    @Test(arguments: [9, 10] as [UInt])
    func bitmapKeySizeClassOutOfRange(_ tag: UInt) throws {
        let data = ProtobufEncoder.encoding { encoder in
            encoder.emptyField(1)
            encoder.uintField(tag, 128)
        }
        var decoder = ProtobufDecoder(data)
        #if os(macOS)
        let key = try NamedImage.BitmapKey(from: &decoder)
        #expect(key.horizontalSizeClass == 0)
        #expect(key.verticalSizeClass == 0)
        #else
        #expect(throws: ProtobufDecoder.DecodingError.failed) {
            try NamedImage.BitmapKey(from: &decoder)
        }
        #endif
    }
}

// MARK: - Image.Location Tests

struct ImageLocationTests {
    #if canImport(Darwin)
    @Test
    func systemLookupUsesSymbolIndexAndMappings() {
        let location = Image.Location.system
        #expect(location.mayContainSymbol("star"))
        #expect(!location.mayContainSymbol("nonexistent_image_xyz"))
        #expect(location.findName(.fill, base: "star") { $0 } == "star.fill")
        #expect(location.findName(.none, base: "a") { $0 } == "character")
    }
    #endif

    @Test
    func supportsNonVectorImages() {
        #expect(Image.Location.bundle(.main).supportsNonVectorImages == true)
        #expect(Image.Location.system.supportsNonVectorImages == false)
        #expect(Image.Location.privateSystem.supportsNonVectorImages == false)
    }

    @Test
    func bundleAccessor() {
        let bundle = Bundle.main
        #expect(Image.Location.bundle(bundle).bundle === bundle)
        #expect(Image.Location.system.bundle == nil)
        #expect(Image.Location.privateSystem.bundle == nil)
    }

    @Test
    func fillVariantBundleAppendsFill() {
        let location = Image.Location.bundle(.main)
        let result = location.fillVariant(.fill, name: "star")
        #expect(result == "star.fill")
    }

    @Test
    func fillVariantReturnsNilWithoutFill() {
        let location = Image.Location.bundle(.main)
        let result = location.fillVariant(.none, name: "star")
        #expect(result == nil)
    }

    @Test
    func mayContainSymbolBundleAlwaysTrue() {
        let location = Image.Location.bundle(.main)
        #expect(location.mayContainSymbol("anything") == true)
        #expect(location.mayContainSymbol("") == true)
    }

    @Test
    func findNamePassesCorrectCandidates() {
        let location = Image.Location.bundle(.main)
        var candidates: [String] = []

        // With no variants, should just pass the base name
        let _: String? = location.findName(.none, base: "star") { name in
            candidates.append(name)
            return nil
        }
        #expect(candidates == ["star"])
    }

    @Test
    func findNameWithFillVariant() {
        let location = Image.Location.bundle(.main)
        var candidates: [String] = []

        // With .fill variant, should try "star.fill" before "star"
        let _: String? = location.findName(.fill, base: "star") { name in
            candidates.append(name)
            return nil
        }
        #expect(candidates == ["star.fill", "star"])
    }

    @Test
    func findNameReturnsFirstMatch() {
        let location = Image.Location.bundle(.main)

        let result: String? = location.findName(.fill, base: "star") { name in
            name.hasSuffix(".fill") ? name : nil
        }
        #expect(result == "star.fill")
    }

    @Test
    func backgroundKeepsFillAndRemovesShape() {
        let location = Image.Location.bundle(.main)
        let name = location.findName(.circle.background.fill, base: "star") { $0 }
        #expect(name == "star.fill")
    }

    @Test
    func filledShapeFallsBackToBaseSymbol() {
        let location = Image.Location.bundle(.main)
        var candidates: [String] = []
        let _: String? = location.findName(.circle.fill, base: "star") { name in
            candidates.append(name)
            return nil
        }
        #expect(candidates == ["star.circle.fill", "star.fill", "star"])
    }

    @Test
    func bundlePathRoundTrip() throws {
        let data = try ProtobufEncoder.encoding(Image.Location.bundle(.main))
        var decoder = ProtobufDecoder(data)
        let location = try Image.Location(from: &decoder)
        #expect(location.bundle?.bundlePath == Bundle.main.bundlePath)
    }

    @Test(arguments: [
        Data(),
        Data([0x0A, 0x00]),
        Data([0x0A, 0x03, 0x12, 0x01, 0xFF]),
    ])
    func rejectsMissingLocationOrInvalidPath(_ data: Data) {
        var decoder = ProtobufDecoder(data)
        #expect(throws: (any Error).self) {
            try Image.Location(from: &decoder)
        }
    }
}

// MARK: - Image.HashableScale Tests

struct HashableScaleTests {
    @Test
    func initFromScale() {
        #expect(Image.HashableScale(.small) == .small)
        #expect(Image.HashableScale(.medium) == .medium)
        #expect(Image.HashableScale(.large) == .large)
    }
}

// MARK: - NamedImage.Cache Tests

struct NamedImageCacheTests {
    @Test
    func decodeThrowsMissingCatalogImage() {
        let cache = NamedImage.Cache()
        let bitmapKey = NamedImage.BitmapKey(
            catalogKey: CatalogKey(colorScheme: .light, contrast: .standard),
            name: "missing",
            scale: 1.0,
            location: .system,
            layoutDirection: .leftToRight,
            locale: .autoupdatingCurrent,
            gamut: .sRGB,
            idiom: 0,
            subtype: 0
        )
        let key = NamedImage.Key.bitmap(bitmapKey)
        #expect(throws: NamedImage.Errors.missingCatalogImage) {
            try cache.decode(key)
        }
    }

    @Test
    func decodeThrowsMissingUUIDImage() {
        let cache = NamedImage.Cache()
        let key = NamedImage.Key.uuid(UUID())
        #expect(throws: NamedImage.Errors.missingUUIDImage) {
            try cache.decode(key)
        }
    }

    @Test
    func sharedCacheExists() {
        let cache = NamedImage.sharedCache
        _ = cache // Access should not crash
    }
}

// MARK: - NamedImageProvider Tests

struct NamedImageProviderTests {
    #if canImport(DeveloperToolsSupport)
    @Test
    @available(OpenSwiftUI_v5_0, *)
    func imageResourcePreservesNameAndBundle() {
        let bundle = Bundle(for: NSObject.self)
        let image = Image(ImageResource(name: "Logo", bundle: bundle))
        #expect(image == Image("Logo", bundle: bundle))
        #expect(image != Image("Logo"))
    }
    #endif

    @Test
    func valueProperty() {
        let provider = Image.NamedImageProvider(
            name: "slider",
            value: 0.5,
            location: .system,
            label: nil,
            decorative: false
        )
        #expect(provider.value == 0.5)
    }

    @Test
    func resolveErrorScale() {
        let provider = Image.NamedImageProvider(
            name: "nonexistent",
            location: .system,
            label: nil,
            decorative: true
        )
        let environment = EnvironmentValues()
        let resolved = provider.resolveError(in: environment)
        #expect(resolved.image.scale == 1.0)
        #expect(resolved.image.contents == nil)
        #expect(resolved.decorative == true)
    }

    @Test
    func resolveNamedImageReturnsNilForMissingImage() {
        let provider = Image.NamedImageProvider(
            name: "nonexistent_image_xyz",
            location: .bundle(.main),
            label: nil,
            decorative: false
        )
        let context = ImageResolutionContext(environment: EnvironmentValues())
        let result = provider.resolveNamedImage(in: context)
        #expect(result == nil)
    }

}
