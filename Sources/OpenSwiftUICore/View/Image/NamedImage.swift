//
//  NamedImage.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 8E7DCD4CEB1ACDE07B249BFF4CBC75C0 (SwiftUICore)

public import Foundation
public import OpenCoreGraphicsShims
import OpenRenderBoxShims
#if canImport(CoreGraphics)
import CoreGraphics_Private
#endif
#if OPENSWIFTUI_LINK_COREUI
package import CoreUI
#if targetEnvironment(simulator)
import GraphicsServices_Private
#endif
#endif
#if OPENSWIFTUI_LINK_SFSYMBOLS
import SFSymbols
#endif

#if OPENSWIFTUI_LINK_COREUI
@_silgen_name("_CUIVectorGlyphContinuousSizeSmall")
private let _CUIVectorGlyphContinuousSizeSmall: CGFloat

@_silgen_name("_CUIVectorGlyphContinuousSizeMedium")
private let _CUIVectorGlyphContinuousSizeMedium: CGFloat

@_silgen_name("_CUIVectorGlyphContinuousSizeLarge")
private let _CUIVectorGlyphContinuousSizeLarge: CGFloat
#endif

// MARK: - NamedImage

package enum NamedImage {

    // MARK: - NamedImage.VectorKey

    package struct VectorKey: Hashable {
        package var catalogKey: CatalogKey

        package var name: String

        package var scale: CGFloat

        package var layoutDirection: LayoutDirection

        package var locale: Locale

        package var weight: Font.Weight

        package var imageScale: Image.HashableScale

        package var pointSize: CGFloat

        package var location: Image.Location

        package var idiom: Int

        package init(
            name: String,
            location: Image.Location,
            in env: EnvironmentValues,
            textStyle: Text.Style?,
            idiom: Int
        ) {
            self.catalogKey = CatalogKey(env)
            self.name = name
            self.scale = env.displayScale
            self.layoutDirection = env.layoutDirection
            self.locale = env.locale
            let traits: Font.ResolvedTraits
            if let textStyle {
                traits = textStyle.fontTraits(in: env)
            } else {
                traits = env.effectiveSymbolFont.resolveTraits(in: env)
            }
            var weight = traits.weight
            #if canImport(CoreText)
            if env.legibilityWeight == .bold {
                weight = CTFontGetAccessibilityBoldWeightOfWeight(weight)
            }
            #endif
            self.weight = Font.Weight(value: weight)
            self.imageScale = Image.HashableScale(env.imageScale)
            self.pointSize = traits.pointSize
            self.location = location
            self.idiom = idiom
        }

        fileprivate func loadVectorInfo(from catalog: CUICatalog, idiom: Int) -> VectorInfo? {
            #if OPENSWIFTUI_LINK_COREUI
            let glyph: CUINamedVectorGlyph? = catalog.findAsset(
                key: catalogKey,
                matchTypes: CollectionOfOne(.always)
            ) { appearanceName -> CUINamedVectorGlyph? in
                let cuiIdiom = CUIDeviceIdiom(rawValue: idiom)!
                let direction = layoutDirection.cuiLayoutDirection
                guard var result = catalog.namedVectorGlyph(
                    withName: name,
                    scaleFactor: scale,
                    deviceIdiom: cuiIdiom,
                    layoutDirection: direction,
                    glyphSize: imageScale.glyphSize,
                    glyphWeight: weight.glyphWeight,
                    glyphPointSize: pointSize,
                    appearanceName: appearanceName,
                    locale: locale
                ) else { return nil }
                let sizeScale = symbolSizeScale(for: result)
                if sizeScale != 1,
                   let rescaled = catalog.namedVectorGlyph(
                       withName: name,
                       scaleFactor: scale,
                       deviceIdiom: cuiIdiom,
                       layoutDirection: direction,
                       glyphContinuousSize: imageScale.glyphContinuousSize * sizeScale,
                       glyphContinuousWeight: weight.glyphContinuousWeight,
                       glyphPointSize: pointSize,
                       appearanceName: appearanceName,
                       locale: locale
                   ) {
                    result = rescaled
                }
                return result
            }
            guard let glyph else { return nil }
            let direction = glyph.layoutDirection
            let flipsRightToLeft = glyph.isFlippable && direction != .unspecified && direction != layoutDirection.cuiLayoutDirection
            let metrics = Image.LayoutMetrics(glyph: glyph, flipsRightToLeft: flipsRightToLeft)
            return VectorInfo(
                glyph: glyph,
                flipsRightToLeft: flipsRightToLeft,
                layoutMetrics: metrics,
                catalog: catalog
            )
            #else
            return nil
            #endif
        }

        #if OPENSWIFTUI_LINK_COREUI
        private func symbolSizeScale(for glyph: CUINamedVectorGlyph) -> CGFloat {
            let range = imageScale.allowedScaleRange
            guard range.lowerBound < range.upperBound else {
                return range.lowerBound
            }
            guard let layers = glyph.monochromeLayers else { return 1 }
            let center = glyph.metricCenter
            var accumulator = RadiusAccumulator(
                center: SIMD2(Float(center.x), Float(center.y)),
                inverseScale: Float(1 / glyph.scale)
            )
            for layer in layers where layer.opacity > 0 {
                if let tags = layer.tags, tags.contains("_slash") || tags.contains("_badge") {
                    continue
                }
                guard let shape = layer.shape else { continue }
                accumulator.addPath(shape)
            }
            let diameter = imageScale.circleDotFillSize(pointSize: pointSize, weight: weight)
            let referenceRadius = imageScale.maxRadius(diameter: diameter)
            let actualRadius = CGFloat(accumulator.maxRadiusSquared.squareRoot())
            guard actualRadius > 0 else { return 1 }
            let ratio = referenceRadius / actualRadius
            return min(range.upperBound, max(range.lowerBound, ratio))
        }
        #endif
    }

    // MARK: - NamedImage.VectorInfo

    fileprivate struct VectorInfo {
        var glyph: CUINamedVectorGlyph

        var flipsRightToLeft: Bool

        var layoutMetrics: Image.LayoutMetrics

        weak var catalog: CUICatalog?
    }

    // MARK: - NamedImage.BitmapKey

    package struct BitmapKey: Hashable {
        package var catalogKey: CatalogKey

        package var name: String

        package var scale: CGFloat

        package var location: Image.Location

        package var layoutDirection: LayoutDirection

        package var locale: Locale

        package var gamut: DisplayGamut

        package var idiom: Int

        package var subtype: Int

        package var horizontalSizeClass: Int8

        package var verticalSizeClass: Int8

        package init(
            name: String,
            location: Image.Location,
            in env: EnvironmentValues
        ) {
            self.catalogKey = CatalogKey(env)
            self.name = name
            self.scale = env.displayScale
            self.location = location
            self.layoutDirection = env.layoutDirection
            self.locale = env.locale
            self.gamut = env.displayGamut
            self.idiom = env.cuiAssetIdiom
            self.subtype = env.cuiAssetSubtype
            self.horizontalSizeClass = env.horizontalSizeClass.rawValue
            self.verticalSizeClass = env.verticalSizeClass.rawValue
        }

        package init(
            catalogKey: CatalogKey,
            name: String,
            scale: CGFloat,
            location: Image.Location,
            layoutDirection: LayoutDirection,
            locale: Locale,
            gamut: DisplayGamut,
            idiom: Int,
            subtype: Int,
            horizontalSizeClass: Int8 = 0,
            verticalSizeClass: Int8 = 0
        ) {
            self.catalogKey = catalogKey
            self.name = name
            self.scale = scale
            self.location = location
            self.layoutDirection = layoutDirection
            self.locale = locale
            self.gamut = gamut
            self.idiom = idiom
            self.subtype = subtype
            self.horizontalSizeClass = horizontalSizeClass
            self.verticalSizeClass = verticalSizeClass
        }

        func loadBitmapInfo(location: Image.Location, idiom: Int, subtype: Int) -> BitmapInfo? {
            #if OPENSWIFTUI_LINK_COREUI
            guard let (catalog, retainCatalog) = location.catalogWithRetention else { return nil }
            let direction = layoutDirection.cuiLayoutDirection
            let displayGamut = gamut.cuiDisplayGamut
            let namedImage: CUINamedImage? = catalog.findAsset(
                key: catalogKey,
                matchTypes: CatalogAssetMatchType.defaultValue(idiom: idiom)
            ) { appearanceName -> CUINamedImage? in
                catalog.image(
                    withName: name,
                    scaleFactor: scale,
                    deviceIdiom: CUIDeviceIdiom(rawValue: idiom)!,
                    deviceSubtype: CUISubtype(rawValue: UInt(subtype))!,
                    displayGamut: displayGamut,
                    layoutDirection: direction,
                    sizeClassHorizontal: CUIUserInterfaceSizeClass(rawValue: Int(horizontalSizeClass))!,
                    sizeClassVertical: CUIUserInterfaceSizeClass(rawValue: Int(verticalSizeClass))!,
                    appearanceName: appearanceName,
                    locale: locale
                )
            }
            guard let namedImage else { return nil }
            let contents: GraphicsImage.Contents
            let unrotatedPixelSize: CGSize
            if isLinkedOnOrAfter(.v3),
               namedImage.preservedVectorRepresentation,
               let namedVectorImage = catalog.namedVectorImage(
                   withName: name,
                   scaleFactor: scale,
                   displayGamut: displayGamut,
                   layoutDirection: direction,
                   appearanceName: namedImage.appearance,
                   locale: locale
               ),
               namedVectorImage.appearance == namedImage.appearance,
               let vectorImageLayer = VectorImageLayer(
                   image: namedVectorImage,
                   location: location,
                   size: namedImage.size
               ) {
                contents = .vectorLayer(vectorImageLayer)
                unrotatedPixelSize = namedImage.size * namedImage.scale
            } else {
                guard let cgImage = namedImage.image else { return nil }
                // Keep a weakly cached asset catalog alive for the lifetime of its image.
                if retainCatalog {
                    CGImageSetProperty(
                        cgImage,
                        "org.OpenSwiftUIProject.OpenSwiftUI.ObjectToRetain" as CFString,
                        address(of: catalog)
                    )
                }
                contents = .cgImage(cgImage)
                unrotatedPixelSize = CGSize(
                    width: CGFloat(cgImage.width),
                    height: CGFloat(cgImage.height)
                )
            }
            let renderingMode = Image.TemplateRenderingMode(namedImage.templateRenderingMode)
            var orientation = Image.Orientation(exifValue: Int(namedImage.exifOrientation) & 0xF) ?? .up
            let cuiDirection = namedImage.layoutDirection
            if namedImage.isFlippable, cuiDirection != .unspecified, cuiDirection != direction {
                orientation = orientation.mirrored
            }
            let imageScale = namedImage.scale
            let resizingInfo: Image.ResizingInfo?
            if namedImage.hasSliceInformation {
                let insets = namedImage.edgeInsets
                let edgeInsets = EdgeInsets(
                    top: insets.top,
                    leading: insets.left,
                    bottom: insets.bottom,
                    trailing: insets.right
                )
                let mode: Image.ResizingMode = namedImage.resizingMode == .tiles ? .tile : .stretch
                resizingInfo = Image.ResizingInfo(capInsets: edgeInsets, mode: mode)
            } else {
                resizingInfo = nil
            }
            return BitmapInfo(
                contents: contents,
                scale: imageScale,
                orientation: orientation,
                unrotatedPixelSize: unrotatedPixelSize,
                renderingMode: renderingMode,
                resizingInfo: resizingInfo
            )
            #else
            return nil
            #endif
        }
    }

    // MARK: - NamedImage.BitmapInfo

    package struct BitmapInfo {
        package var contents: GraphicsImage.Contents

        package var scale: CGFloat

        package var orientation: Image.Orientation

        package var unrotatedPixelSize: CGSize

        package var renderingMode: Image.TemplateRenderingMode?

        package var resizingInfo: Image.ResizingInfo?

        package init(
            contents: GraphicsImage.Contents,
            scale: CGFloat,
            orientation: Image.Orientation,
            unrotatedPixelSize: CGSize,
            renderingMode: Image.TemplateRenderingMode?,
            resizingInfo: Image.ResizingInfo?
        ) {
            self.contents = contents
            self.scale = scale
            self.orientation = orientation
            self.unrotatedPixelSize = unrotatedPixelSize
            self.renderingMode = renderingMode
            self.resizingInfo = resizingInfo
        }
    }

    // MARK: - NamedImage.DecodedInfo

    package struct DecodedInfo {
        package var contents: GraphicsImage.Contents

        package var scale: CGFloat

        package var unrotatedPixelSize: CGSize

        package var orientation: Image.Orientation
    }

    // MARK: - NamedImage.Key

    package enum Key: Equatable {
        case bitmap(BitmapKey)
        case uuid(UUID)
    }

    // MARK: - NamedImage.Errors

    package enum Errors: Error, Equatable, Hashable {
        case missingCatalogImage
        case missingUUIDImage
    }

    // MARK: - NamedImage.Cache

    package struct Cache {
        private struct ImageCacheData {
            var vectors: [NamedImage.VectorKey: NamedImage.VectorInfo] = [:]
            var bitmaps: [NamedImage.BitmapKey: NamedImage.BitmapInfo] = [:]
            var uuids: [UUID: NamedImage.DecodedInfo] = [:]
            var catalogs: [URL: WeakCatalog] = [:]
        }

        private struct WeakCatalog {
            weak var value: CUICatalog?
        }

        package var archiveDelegate: AnyArchivedViewDelegate?

        @AtomicBox
        private var data: ImageCacheData = .init()

        package init(archiveDelegate: AnyArchivedViewDelegate? = nil) {
            self.archiveDelegate = archiveDelegate
        }

        // MARK: Cache subscripts

        fileprivate subscript(key: VectorKey, catalog: CUICatalog) -> VectorInfo? {
            if let cached = data.vectors[key], cached.catalog == catalog {
                return cached
            }
            guard let info = key.loadVectorInfo(from: catalog, idiom: key.idiom) else {
                return nil
            }
            data.vectors[key] = info
            return info
        }

        package subscript(key: BitmapKey, location: Image.Location) -> BitmapInfo? {
            if let cached = data.bitmaps[key] {
                return cached
            }
            guard let info = key.loadBitmapInfo(location: location, idiom: key.idiom, subtype: key.subtype) else {
                return nil
            }
            data.bitmaps[key] = info
            return info
        }

        package subscript(bundle: Bundle) -> (CUICatalog, retain: Bool)? {
            #if OPENSWIFTUI_LINK_COREUI
            if let catalog = CUICatalog.defaultUICatalog(for: bundle) {
                return (catalog, retain: false)
            }
            guard let url = bundle.url(forResource: "Assets", withExtension: "car") else {
                return nil
            }
            if let catalog = data.catalogs[url]?.value {
                return (catalog, retain: true)
            }
            guard let catalog = try? CUICatalog(url: url) else {
                return nil
            }
            return $data.access { data in
                // Another lookup can finish while the catalog loads outside the lock.
                if let existing = data.catalogs[url]?.value {
                    return (existing, retain: true)
                }
                data.catalogs = data.catalogs.filter { _, catalog in catalog.value != nil }
                data.catalogs[url] = WeakCatalog(value: catalog)
                return (catalog, retain: true)
            }
            #else
            return nil
            #endif
        }

        package func decode(_ key: Key) throws -> DecodedInfo {
            switch key {
            case .bitmap(let bitmapKey):
                guard let info = self[bitmapKey, bitmapKey.location] else {
                    throw Errors.missingCatalogImage
                }
                return DecodedInfo(
                    contents: info.contents,
                    scale: info.scale,
                    unrotatedPixelSize: info.unrotatedPixelSize,
                    orientation: info.orientation
                )
            case .uuid(let uuid):
                if let cached = data.uuids[uuid] {
                    return cached
                }
                guard let delegate = archiveDelegate else {
                    throw Errors.missingUUIDImage
                }
                let resolved = try delegate.resolveImage(uuid: uuid)
                let cgImage = resolved.cgImage
                #if canImport(CoreGraphics)
                let width = CGFloat(cgImage.width)
                let height = CGFloat(cgImage.height)
                #else
                let width = CGFloat.zero
                let height = CGFloat.zero
                #endif
                let decoded = DecodedInfo(
                    contents: .cgImage(cgImage),
                    scale: resolved.scale,
                    unrotatedPixelSize: CGSize(width: width, height: height),
                    orientation: resolved.orientation
                )
                data.uuids[uuid] = decoded
                return decoded
            }
        }
    }

    // MARK: - NamedImage.sharedCache

    package static let sharedCache = Cache()
}

@available(OpenSwiftUI_v1_0, *)
extension Image {
    /// A way to specify where to load "main bundle" images from.
    public static let _mainNamedBundle: Bundle? = nil
}

@available(OpenSwiftUI_v1_0, *)
extension Image {
    // MARK: - Image.Location

    package enum Location: Equatable, Hashable {
        case bundle(Bundle)
        case system
        case privateSystem

        package static func == (lhs: Self, rhs: Self) -> Bool {
            switch (lhs, rhs) {
            case let (.bundle(a), .bundle(b)):
                a === b || a.bundlePath == b.bundlePath
            case (.system, .system), (.privateSystem, .privateSystem):
                true
            default:
                false
            }
        }

        package func hash(into hasher: inout Hasher) {
            switch self {
            case let .bundle(bundle):
                hasher.combine(0)
                hasher.combine(bundle.bundleURL)
            case .system:
                hasher.combine(1)
            case .privateSystem:
                hasher.combine(2)
            }
        }

        package var supportsNonVectorImages: Bool {
            bundle != nil
        }

        package var catalog: CUICatalog? {
            catalogWithRetention?.catalog
        }

        fileprivate var catalogWithRetention: (catalog: CUICatalog, retain: Bool)? {
            #if OPENSWIFTUI_LINK_COREUI
            switch self {
            case .system:
                return (Self.systemAssetManager.catalog, retain: false)
            case .privateSystem:
                return (Self.privateSystemAssetManager.catalog, retain: false)
            case .bundle(let bundle):
                return NamedImage.sharedCache[bundle]
            }
            #else
            return nil
            #endif
        }

        package var bundle: Bundle? {
            guard case .bundle(let bundle) = self else {
                return nil
            }
            return bundle
        }

        package func fillVariant(_ variants: SymbolVariants, name: String) -> String? {
            guard variants.contains(.fill) else { return nil }
            switch self {
            case .system:
                return Self.systemAssetManager.fillMapping[name]
            case .privateSystem:
                return Self.privateSystemAssetManager.fillMapping[name]
            case .bundle:
                return name + ".fill"
            }
        }

        package func mayContainSymbol(_ name: String) -> Bool {
            switch self {
            case .system:
                return Self.systemAssetManager.symbols.contains(name)
            case .privateSystem:
                return Self.privateSystemAssetManager.symbols.contains(name)
            case .bundle:
                return true
            }
        }

        private func aliasedName(_ name: String) -> String {
            switch self {
            case .system:
                return Self.systemAssetManager.nameAliases[name] ?? name
            case .privateSystem:
                return Self.privateSystemAssetManager.nameAliases[name] ?? name
            case .bundle:
                return name
            }
        }

        package func findShapeAndFillVariantName<T>(
            _ variants: SymbolVariants,
            base: String,
            body: (String) -> T?
        ) -> T? {
            if let shapeName = variants.shapeVariantName(name: base) {
                let aliasedShape = aliasedName(shapeName)
                if let result = body(fillVariant(variants, name: aliasedShape) ?? aliasedShape) {
                    return result
                }
            }
            let aliasedBase = aliasedName(base)
            if let fillName = fillVariant(variants, name: aliasedBase), let result = body(fillName) {
                return result
            }
            return body(aliasedBase)
        }

        package func findName<T>(_ variants: SymbolVariants, base: String, body: (String) -> T?) -> T? {
            let variants = variants._normalizedForNameLookup()
            if variants.contains(.slash),
               let result = findShapeAndFillVariantName(variants, base: base + ".slash", body: body) {
                return result
            }
            return findShapeAndFillVariantName(variants, base: base, body: body)
        }

        package static let systemAssetManager = SystemAssetManager(internalUse: false)

        package static let privateSystemAssetManager = SystemAssetManager(internalUse: true)

        package struct SystemAssetManager {
            let catalog: CUICatalog
            let fillMapping: [String: String]
            let nameAliases: [String: String]
            let symbols: [String]

            init(internalUse: Bool) {
                #if canImport(Darwin)
                if internalUse {
                    fillMapping = SFSymbols.private_nofill_to_fill
                    nameAliases = SFSymbols.private_name_aliases
                    symbols = SFSymbols.private_symbol_order
                } else {
                    fillMapping = SFSymbols.nofill_to_fill
                    nameAliases = SFSymbols.name_aliases
                    symbols = SFSymbols.symbol_order
                }
                #else
                fillMapping = [:]
                nameAliases = [:]
                symbols = []
                #endif
                #if OPENSWIFTUI_LINK_COREUI
                let name = internalUse ? "CoreGlyphsPrivate" : "CoreGlyphs"
                var path = "/System/Library/CoreServices/\(name).bundle"
                #if targetEnvironment(simulator)
                path = _SimulatorSystemRootDirectory() + path
                #endif
                catalog = try! CUICatalog(name: "Assets", from: Bundle(path: path)!, error: ())
                #else
                catalog = CUICatalog()
                #endif
            }
        }
    }

    // MARK: - Image named initializers

    /// Creates a labeled image that you can use as content for controls.
    ///
    /// - Parameters:
    ///   - name: The name of the image resource to lookup, as well as the
    ///     localization key with which to label the image.
    ///   - bundle: The bundle to search for the image resource and localization
    ///     content. If `nil`, OpenSwiftUI uses the main `Bundle`. Defaults to `nil`.
    public init(_ name: String, bundle: Bundle? = nil) {
        self.init(
            NamedImageProvider(
                name: name,
                location: .bundle(bundle ?? Bundle.main),
                label: AccessibilityImageLabel(Text(LocalizedStringKey(name), bundle: bundle)),
                decorative: false
            )
        )
    }

    /// Creates a labeled image that you can use as content for controls, with
    /// the specified label.
    ///
    /// - Parameters:
    ///   - name: The name of the image resource to lookup
    ///   - bundle: The bundle to search for the image resource. If `nil`,
    ///     OpenSwiftUI uses the main `Bundle`. Defaults to `nil`.
    ///   - label: The label associated with the image. OpenSwiftUI uses the label
    ///     for accessibility.
    public init(_ name: String, bundle: Bundle? = nil, label: Text) {
        self.init(
            NamedImageProvider(
                name: name,
                location: .bundle(bundle ?? Bundle.main),
                label: AccessibilityImageLabel(label),
                decorative: false
            )
        )
    }

    /// Creates an unlabeled, decorative image.
    ///
    /// OpenSwiftUI ignores this image for accessibility purposes.
    ///
    /// - Parameters:
    ///   - name: The name of the image resource to lookup
    ///   - bundle: The bundle to search for the image resource. If `nil`,
    ///     OpenSwiftUI uses the main `Bundle`. Defaults to `nil`.
    public init(decorative name: String, bundle: Bundle? = nil) {
        self.init(
            NamedImageProvider(
                name: name,
                location: .bundle(bundle ?? Bundle.main),
                label: nil,
                decorative: true
            )
        )
    }

    /// Creates a system symbol image.
    ///
    /// This initializer creates an image using a system-provided symbol. Use
    /// [SF Symbols](https://developer.apple.com/design/resources/#sf-symbols)
    /// to find symbols and their corresponding names.
    ///
    /// To create a custom symbol image from your app's asset catalog, use
    /// ``Image/init(_:bundle:)`` instead.
    ///
    /// - Parameters:
    ///   - systemName: The name of the system symbol image.
    ///     Use the SF Symbols app to look up the names of system symbol images.
    @available(macOS 11.0, *)
    public init(systemName: String) {
        self.init(
            NamedImageProvider(
                name: systemName,
                location: .system,
                label: .systemSymbol(systemName),
                decorative: false
            )
        )
    }

    /// SPI for internal clients to access internal system symbols.
    @available(OpenSwiftUI_v2_0, *)
    public init(_internalSystemName systemName: String) {
        self.init(
            NamedImageProvider(
                name: systemName,
                location: .privateSystem,
                label: .systemSymbol(systemName),
                decorative: false,
                backupLocation: .system
            )
        )
    }

    // MARK: - Image.NamedImageProvider

    package struct NamedImageProvider: ImageProvider {
        package var name: String

        package var value: Float?

        package var location: Image.Location

        package var backupLocation: Image.Location?

        package var label: AccessibilityImageLabel?

        package var decorative: Bool

        package init(
            name: String,
            value: Float? = nil,
            location: Image.Location,
            label: AccessibilityImageLabel?,
            decorative: Bool,
            backupLocation: Image.Location? = nil
        ) {
            self.name = name
            self.value = value
            self.location = location
            self.label = label
            self.decorative = decorative
            self.backupLocation = backupLocation
        }

        package func resolve(in context: ImageResolutionContext) -> Image.Resolved {
            #if OPENSWIFTUI_LINK_COREUI
            guard let catalog = location.catalog else {
                return resolveError(in: context.environment)
            }
            if let info = vectorInfo(in: context, from: catalog, at: location) {
                return resolveVector(info: info, value: value, in: context, at: location, catalog: catalog)
            }
            if let backupLocation,
               let backupCatalog = backupLocation.catalog,
               let info = vectorInfo(in: context, from: backupCatalog, at: backupLocation) {
                return resolveVector(info: info, value: value, in: context, at: backupLocation, catalog: backupCatalog)
            }
            if location.supportsNonVectorImages {
                let key = NamedImage.BitmapKey(
                    name: name,
                    location: location,
                    in: context.environment
                )
                if let info = NamedImage.sharedCache[key, key.location] {
                    return resolveBitmap(key: key, info: info, in: context)
                }
            }
            #endif
            return resolveError(in: context.environment)
        }

        package func resolveError(in environment: EnvironmentValues) -> Image.Resolved {
            if let bundle = location.bundle {
                Log.externalWarning("No image named '\(name)' found in asset catalog for \(bundle.bundlePath)")
            } else {
                Log.externalWarning("No symbol named '\(name)' found in system symbol set")
            }
            return Image.Resolved(
                image: GraphicsImage(
                    contents: nil,
                    scale: 1.0,
                    unrotatedPixelSize: .zero,
                    orientation: .up,
                    isTemplate: false
                ),
                decorative: decorative,
                label: label
            )
        }

        private func vectorInfo(
            in context: ImageResolutionContext,
            from catalog: CUICatalog,
            at location: Image.Location
        ) -> NamedImage.VectorInfo? {
            let environment = context.environment
            let variants = environment.symbolVariants
            let result: NamedImage.VectorInfo? = location.findName(variants, base: name) { candidateName in
                vectorInfo(
                    name: candidateName,
                    in: context,
                    from: catalog,
                    at: location
                )
            }
            guard let result else {
                return nil
            }
            guard !environment.shouldRedactSymbolImages else {
                return vectorInfo(
                    name: "circle.fill",
                    in: context,
                    from: Image.Location.systemAssetManager.catalog,
                    at: .system
                )
            }
            return result
        }

        private func vectorInfo(
            name: String,
            in context: ImageResolutionContext,
            from catalog: CUICatalog,
            at location: Image.Location
        ) -> NamedImage.VectorInfo? {
            guard location.mayContainSymbol(name) else {
                return nil
            }
            let environment = context.environment
            let key = NamedImage.VectorKey(
                name: name,
                location: location,
                in: environment,
                textStyle: context.textStyle,
                idiom: environment.cuiAssetIdiom
            )
            return NamedImage.sharedCache[key, catalog]
        }

        private func resolveVector(
            info: NamedImage.VectorInfo,
            value: Float?,
            in context: ImageResolutionContext,
            at location: Image.Location,
            catalog: CUICatalog
        ) -> Image.Resolved {
            #if OPENSWIFTUI_LINK_COREUI
            let glyph = info.glyph
            let resolvedVectorGlyph = ResolvedVectorGlyph(
                glyph: glyph,
                value: value,
                flipsRightToLeft: info.flipsRightToLeft,
                in: context,
                at: location,
                catalog: catalog
            )
            var layoutMetrics = info.layoutMetrics
            var size = resolvedVectorGlyph.alignmentRect.size

            let environment = context.environment
            let variants = environment.symbolVariants

            let backgroundShape: SymbolVariants.Shape?
            let backgroundCornerRadius: CGFloat?
            if variants.contains(.background) {
                let shape = variants.shape ?? .square
                backgroundShape = shape
                layoutMetrics.adjustForBackground(
                    glyph: glyph,
                    shape: shape,
                    size: &size,
                    growsToFitBackground: environment.symbolsGrowToFitBackground
                )
                backgroundCornerRadius = environment.symbolBackgroundCornerRadius
            } else {
                backgroundShape = nil
                backgroundCornerRadius = nil
            }

            let scale = glyph.scale
            var graphicsImage = GraphicsImage(
                contents: .vectorGlyph(resolvedVectorGlyph),
                scale: scale,
                unrotatedPixelSize: size * scale,
                orientation: .up,
                isTemplate: true
            )
            graphicsImage.allowedDynamicRange = context.effectiveAllowedDynamicRange(for: graphicsImage)
            if environment.shouldRedactSymbolImages {
                graphicsImage.redact(in: environment)
            }
            var resolved = Image.Resolved(
                image: graphicsImage,
                decorative: decorative,
                label: label,
                backgroundShape: backgroundShape,
                backgroundCornerRadius: backgroundCornerRadius
            )
            resolved.layoutMetrics = layoutMetrics
            return resolved
            #else
            _openSwiftUIPlatformUnimplementedFailure()
            #endif
        }

        private func bitmapInfo(
            in environment: EnvironmentValues,
            from location: Image.Location
        ) -> NamedImage.BitmapInfo? {
            let key = NamedImage.BitmapKey(
                name: name,
                location: location,
                in: environment
            )
            return NamedImage.sharedCache[key, location]
        }

        private func resolveBitmap(
            key: NamedImage.BitmapKey,
            info: NamedImage.BitmapInfo,
            in context: ImageResolutionContext
        ) -> Image.Resolved {
            let environment = context.environment
            let isTemplate = environment.imageIsTemplate(renderingMode: info.renderingMode)

            let contents: GraphicsImage.Contents
            if context.options.contains(.useCatalogReferences) {
                contents = .named(.bitmap(key))
            } else {
                contents = info.contents
            }

            var graphicsImage = GraphicsImage(
                contents: contents,
                scale: info.scale,
                unrotatedPixelSize: info.unrotatedPixelSize,
                orientation: info.orientation,
                isTemplate: isTemplate,
                resizingInfo: info.resizingInfo
            )
            graphicsImage.allowedDynamicRange = context.effectiveAllowedDynamicRange(for: graphicsImage)
            if environment.shouldRedactContent {
                graphicsImage.redact(in: environment)
            }
            return Image.Resolved(
                image: graphicsImage,
                decorative: decorative,
                label: label
            )
        }

        package func resolveNamedImage(in context: ImageResolutionContext) -> Image.NamedResolved? {
            let resolved = resolve(in: context)
            guard resolved.image.contents != nil else {
                return nil
            }
            let environment = context.environment
            let symbolRenderingMode = context.symbolRenderingMode ?? environment.symbolRenderingMode
            let info = bitmapInfo(in: environment, from: location)
            let isTemplate: Bool
            if let info {
                isTemplate = environment.imageIsTemplate(renderingMode: info.renderingMode)
            } else {
                isTemplate = false
            }
            return Image.NamedResolved(
                name: name,
                location: location,
                value: value,
                symbolRenderingMode: symbolRenderingMode?.storage,
                isTemplate: isTemplate,
                environment: environment
            )
        }
    }
}

// MARK: - Image named initializers with variableValue

@available(OpenSwiftUI_v4_0, *)
extension Image {

    /// Creates a system symbol image with a variable value.
    ///
    /// This initializer creates an image using a system-provided symbol. The
    /// rendered symbol may alter its appearance to represent the value
    /// provided in `variableValue`. Use
    /// [SF Symbols](https://developer.apple.com/design/resources/#sf-symbols)
    /// (version 4.0 or later) to find system symbols that support variable
    /// values and their corresponding names.
    ///
    /// The following example shows the effect of creating the `"chart.bar.fill"`
    /// symbol with different values.
    ///
    ///     HStack{
    ///         Image(systemName: "chart.bar.fill", variableValue: 0.3)
    ///         Image(systemName: "chart.bar.fill", variableValue: 0.6)
    ///         Image(systemName: "chart.bar.fill", variableValue: 1.0)
    ///     }
    ///     .font(.system(.largeTitle))
    ///
    /// ![Three instances of the bar chart symbol, arranged horizontally.
    /// The first fills one bar, the second fills two bars, and the last
    /// symbol fills all three bars.](Image-3)
    ///
    /// To create a custom symbol image from your app's asset
    /// catalog, use ``Image/init(_:variableValue:bundle:)`` instead.
    ///
    /// - Parameters:
    ///   - systemName: The name of the system symbol image.
    ///     Use the SF Symbols app to look up the names of system
    ///     symbol images.
    ///   - variableValue: An optional value between `0.0` and `1.0` that
    ///     the rendered image can use to customize its appearance, if
    ///     specified. If the symbol doesn't support variable values, this
    ///     parameter has no effect. Use the SF Symbols app to look up which
    ///     symbols support variable values.
    public init(systemName: String, variableValue: Double?) {
        self.init(
            NamedImageProvider(
                name: systemName,
                value: variableValue.map { Float($0) },
                location: .system,
                label: .systemSymbol(systemName),
                decorative: false
            )
        )
    }

    /// SPI for internal clients to access internal system symbols.
    public init(_internalSystemName systemName: String, variableValue: Double?) {
        self.init(
            NamedImageProvider(
                name: systemName,
                value: variableValue.map { Float($0) },
                location: .privateSystem,
                label: .systemSymbol(systemName),
                decorative: false,
                backupLocation: .system
            )
        )
    }

    /// Creates a labeled image that you can use as content for controls,
    /// with a variable value.
    ///
    /// This initializer creates an image using a using a symbol in the
    /// specified bundle. The rendered symbol may alter its appearance to
    /// represent the value provided in `variableValue`.
    ///
    /// > Note: See WWDC22 session [10158: Adopt variable color in SF
    /// Symbols](https://developer.apple.com/wwdc22/10158/) for details
    /// on how to create symbols that support variable values.
    ///
    /// - Parameters:
    ///   - name: The name of the image resource to lookup, as well as
    ///     the localization key with which to label the image.
    ///   - variableValue: An optional value between `0.0` and `1.0` that
    ///     the rendered image can use to customize its appearance, if
    ///     specified. If the symbol doesn't support variable values, this
    ///     parameter has no effect.
    ///   - bundle: The bundle to search for the image resource and
    ///     localization content. If `nil`, OpenSwiftUI uses the main
    ///     `Bundle`. Defaults to `nil`.
    ///
    public init(_ name: String, variableValue: Double?, bundle: Bundle? = nil) {
        self.init(
            NamedImageProvider(
                name: name,
                value: variableValue.map { Float($0) },
                location: .bundle(bundle ?? Bundle.main),
                label: AccessibilityImageLabel(Text(LocalizedStringKey(name), bundle: bundle)),
                decorative: false
            )
        )
    }

    /// Creates a labeled image that you can use as content for controls, with
    /// the specified label and variable value.
    ///
    /// This initializer creates an image using a using a symbol in the
    /// specified bundle. The rendered symbol may alter its appearance to
    /// represent the value provided in `variableValue`.
    ///
    /// > Note: See WWDC22 session [10158: Adopt variable color in SF
    /// Symbols](https://developer.apple.com/wwdc22/10158/) for details on
    /// how to create symbols that support variable values.
    ///
    /// - Parameters:
    ///   - name: The name of the image resource to lookup.
    ///   - variableValue: An optional value between `0.0` and `1.0` that
    ///     the rendered image can use to customize its appearance, if
    ///     specified. If the symbol doesn't support variable values, this
    ///     parameter has no effect.
    ///   - bundle: The bundle to search for the image resource. If
    ///     `nil`, OpenSwiftUI uses the main `Bundle`. Defaults to `nil`.
    ///   - label: The label associated with the image. OpenSwiftUI uses
    ///     the label for accessibility.
    ///
    public init(_ name: String, variableValue: Double?, bundle: Bundle? = nil, label: Text) {
        self.init(
            NamedImageProvider(
                name: name,
                value: variableValue.map { Float($0) },
                location: .bundle(bundle ?? Bundle.main),
                label: AccessibilityImageLabel(label),
                decorative: false
            )
        )
    }

    /// Creates an unlabeled, decorative image, with a variable value.
    ///
    /// This initializer creates an image using a using a symbol in the
    /// specified bundle. The rendered symbol may alter its appearance to
    /// represent the value provided in `variableValue`.
    ///
    /// > Note: See WWDC22 session [10158: Adopt variable color in SF
    /// Symbols](https://developer.apple.com/wwdc22/10158/) for details on
    /// how to create symbols that support variable values.
    ///
    /// OpenSwiftUI ignores this image for accessibility purposes.
    ///
    /// - Parameters:
    ///   - name: The name of the image resource to lookup.
    ///   - variableValue: An optional value between `0.0` and `1.0` that
    ///     the rendered image can use to customize its appearance, if
    ///     specified. If the symbol doesn't support variable values, this
    ///     parameter has no effect.
    ///   - bundle: The bundle to search for the image resource. If
    ///     `nil`, OpenSwiftUI uses the main `Bundle`. Defaults to `nil`.
    ///
    public init(decorative name: String, variableValue: Double?, bundle: Bundle? = nil) {
        self.init(
            NamedImageProvider(
                name: name,
                value: variableValue.map { Float($0) },
                location: .bundle(bundle ?? Bundle.main),
                label: nil,
                decorative: true
            )
        )
    }
}

// MARK: - Image + Deprecated symbol initializers

@available(OpenSwiftUI_v1_0, *)
extension Image {
    /// Creates a system symbol that uses its original colors.
    @available(*, deprecated, message: "Use .renderingMode(.original)")
    public init(_systemName systemName: String, colorPalette: [Color]? = nil) {
        self = Image(systemName: systemName).renderingMode(.original)
    }

    /// Creates an internal system symbol that uses its original colors.
    @available(*, deprecated, message: "Use .renderingMode(.original)")
    public init(_internalSystemName systemName: String, colorPalette: [Color]? = nil) {
        self = Image(_internalSystemName: systemName).renderingMode(.original)
    }
}

// MARK: - Image.Location + ProtobufMessage

extension Image.Location: ProtobufMessage {
    fileprivate struct BundlePath: Hashable, ProtobufMessage {
        var value: String

        init(value: String) {
            self.value = value
        }

        enum Error: Swift.Error {
            case invalidPathData
        }

        func encode(to encoder: inout ProtobufEncoder) throws {
            try encoder.encodeAttachedValue(key: self) {
                Data(value.utf8)
            }
        }

        init(from decoder: inout ProtobufDecoder) throws {
            self = try decoder.decodeAttachedValue(as: Self.self) { data in
                guard let path = String(data: data, encoding: .utf8) else {
                    throw Error.invalidPathData
                }
                return Self(value: path)
            }
        }
    }

    package func encode(to encoder: inout ProtobufEncoder) throws {
        switch self {
        case .bundle(let bundle):
            try encoder.messageField(1, BundlePath(value: bundle.bundlePath))
        case .system:
            encoder.emptyField(2)
        case .privateSystem:
            encoder.emptyField(3)
        }
    }

    private enum Error: Swift.Error {
        case invalidBundle(String)
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        var result: Image.Location?
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                let bundlePath: BundlePath = try decoder.messageField(field)
                guard let bundle = Bundle(path: bundlePath.value) else {
                    throw Error.invalidBundle(bundlePath.value)
                }
                result = .bundle(bundle)
            case 2:
                try decoder.skipField(field)
                result = .system
            case 3:
                try decoder.skipField(field)
                result = .privateSystem
            default:
                try decoder.skipField(field)
            }
        }
        guard let result else {
            throw ProtobufDecoder.DecodingError.failed
        }
        self = result
    }
}

// MARK: - Image.HashableScale

extension Image {
    /// A hashable representation of `Image.Scale` for use as a cache key.
    package enum HashableScale: Hashable {
        case small, medium, large
        case ccSmall, ccMedium, ccLarge
        case wtMedium

        package init(_ scale: Image.Scale) {
            switch scale {
            case .small: self = .small
            case .medium: self = .medium
            case .large: self = .large
            case ._controlCenter_small: self = .ccSmall
            case ._controlCenter_medium: self = .ccMedium
            case ._controlCenter_large: self = .ccLarge
            case ._watch_toolbar_medium: self = .wtMedium
            }
        }

        /// Maps image scale to CUI glyph size: small→1, medium→2, large→3.
        fileprivate var glyphSize: Int {
            switch self {
            case .small, .ccSmall: return 1
            case .medium, .ccMedium, .wtMedium: return 2
            case .large, .ccLarge: return 3
            }
        }

        #if OPENSWIFTUI_LINK_COREUI
        fileprivate var glyphContinuousSize: CGFloat {
            switch self {
            case .small, .ccSmall: _CUIVectorGlyphContinuousSizeSmall
            case .medium, .ccMedium, .wtMedium: _CUIVectorGlyphContinuousSizeMedium
            case .large, .ccLarge: _CUIVectorGlyphContinuousSizeLarge
            }
        }
        #endif

        /// Returns the allowed range for symbol size scaling.
        ///
        /// - For standard scales (small, medium, large): returns `1.0...1.0` (no scaling)
        /// - For control center scales: reads from `NSUserDefaults`
        ///   `CCImageScale_MinimumScale` and `CCImageScale_MaximumScale`
        /// - For watch toolbar medium: returns `0.75...1.0`
        fileprivate var allowedScaleRange: ClosedRange<CGFloat> {
            switch self {
            case .small, .medium, .large:
                return 1.0 ... 1.0
            case .ccSmall, .ccMedium, .ccLarge:
                #if canImport(Darwin)
                let defaults = UserDefaults.standard
                let lower = (defaults.value(forKey: "CCImageScale_MinimumScale") as? CGFloat) ?? 0.0
                let upper = (defaults.value(forKey: "CCImageScale_MaximumScale") as? CGFloat) ?? .greatestFiniteMagnitude
                return lower ... upper
                #else
                return 0.0 ... .greatestFiniteMagnitude
                #endif
            case .wtMedium:
                return 0.75 ... 1.0
            }
        }

        /// Computes the diameter of a `circle.fill` symbol for the given point size and weight.
        ///
        /// The result is `interpolatedPercentage * 0.01 * pointSize`, where the
        /// percentage is interpolated based on font weight between three known
        /// values (ultraLight, regular, black).
        ///
        /// Weight interpolation constants per scale category
        /// `(lightValue, nominalValue, heavyValue)`:
        /// - `lightValue` is at weight -0.8 (ultraLight)
        /// - `nominalValue` is at weight 0 (regular)
        /// - `heavyValue` is at weight 0.62 (black)
        ///
        /// These represent the `circle.fill` diameter as a percentage of point size.
        fileprivate func circleDotFillSize(pointSize: CGFloat, weight: Font.Weight) -> CGFloat {
            let smallConstants:  (light: Double, nominal: Double, heavy: Double) = (74.46, 78.86, 83.98)
            let mediumConstants: (light: Double, nominal: Double, heavy: Double) = (94.63, 99.61, 106.64)
            let largeConstants:  (light: Double, nominal: Double, heavy: Double) = (121.66, 127.2, 135.89)

            let w = weight.value
            let constants: (light: Double, nominal: Double, heavy: Double)

            switch self {
            case .medium, .ccMedium, .wtMedium:
                constants = mediumConstants
            case .small, .ccSmall:
                constants = smallConstants
            default: // large, ccLarge
                constants = largeConstants
            }

            let percentage: CGFloat
            if w == 0.0 {
                percentage = constants.nominal
            } else if w < 0.0 {
                // Interpolate from light (at -0.8) to nominal (at 0)
                percentage = constants.light + (w + 0.8) / 0.8 * (constants.nominal - constants.light)
            } else {
                // Interpolate from nominal (at 0) to heavy (at 0.62)
                percentage = constants.nominal + w / 0.62 * (constants.heavy - constants.nominal)
            }

            return percentage * 0.01 * pointSize
        }

        /// Computes the maximum allowed radius from a given diameter.
        ///
        /// The base radius is `diameter / 2`.
        /// - For control center scales, this is multiplied by a scale factor
        ///   read from `NSUserDefaults` `CCImageScale_CircleScale` (default 1.2).
        /// - For watch toolbar medium, this is multiplied by 1.1.
        fileprivate func maxRadius(diameter: CGFloat) -> CGFloat {
            var radius = diameter * 0.5

            switch self {
            case .small, .medium, .large:
                break
            case .ccSmall, .ccMedium, .ccLarge:
                #if canImport(Darwin)
                let scale = (UserDefaults.standard.value(forKey: "CCImageScale_CircleScale") as? CGFloat) ?? 1.2
                #else
                let scale: CGFloat = 1.2
                #endif
                radius *= scale
            case .wtMedium:
                radius *= 1.1
            }
            return radius
        }
    }
}

// MARK: - UUIDImageProvider

private struct UUIDImageProvider: ImageProvider {
    var uuid: UUID
    var size: CGSize
    var label: Text?

    func resolve(in context: ImageResolutionContext) -> Image.Resolved {
        let environment = context.environment
        let isTemplate = environment.imageIsTemplate()

        let contents: GraphicsImage.Contents
        if context.options.contains(.isArchived) {
            contents = .named(.uuid(uuid))
        } else {
            contents = .color(.init(linearRed: 1, linearGreen: 0, linearBlue: 1, opacity: 1))
        }

        var graphicsImage = GraphicsImage(
            contents: contents,
            scale: 1.0,
            unrotatedPixelSize: size,
            orientation: .up,
            isTemplate: isTemplate
        )
        graphicsImage.allowedDynamicRange = context.effectiveAllowedDynamicRange(for: graphicsImage)
        if environment.shouldRedactContent {
            graphicsImage.redact(in: environment)
        }
        return Image.Resolved(
            image: graphicsImage,
            decorative: label == nil,
            label: AccessibilityImageLabel(label)
        )
    }

    func resolveNamedImage(in context: ImageResolutionContext) -> Image.NamedResolved? {
        nil
    }
}

// MARK: - Image.ResolvedUUID

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
extension Image {
    public init(uuid: UUID, size: CGSize, label: Text?) {
        self.init(UUIDImageProvider(uuid: uuid, size: size, label: label))
    }

    public struct ResolvedUUID {
        var cgImage: CGImage
        var scale: CGFloat
        var orientation: Image.Orientation

        public init(cgImage: CGImage, scale: CGFloat, orientation: Image.Orientation = .up) {
            self.cgImage = cgImage
            self.scale = scale
            self.orientation = orientation
        }
    }
}

@_spi(Private)
@available(*, unavailable)
extension Image.ResolvedUUID: Sendable {}

// MARK: - NamedImage.Key + ProtobufMessage

extension NamedImage.Key: ProtobufMessage {
    package func encode(to encoder: inout ProtobufEncoder) throws {
        switch self {
        case .bitmap(let bitmapKey):
            try encoder.messageField(1, bitmapKey)
        case .uuid(let uuid):
            try encoder.messageField(2, uuid)
        }
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        var result: NamedImage.Key?
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                result = .bitmap(try decoder.messageField(field))
            case 2:
                result = .uuid(try decoder.messageField(field))
            default:
                try decoder.skipField(field)
            }
        }
        guard let result else {
            throw ProtobufDecoder.DecodingError.failed
        }
        self = result
    }
}

// MARK: - NamedImage.BitmapKey + ProtobufMessage

extension NamedImage.BitmapKey: ProtobufMessage {
    package func encode(to encoder: inout ProtobufEncoder) throws {
        try encoder.messageField(1, catalogKey)
        try encoder.stringField(2, name)
        encoder.cgFloatField(3, scale, defaultValue: 1.0)
        try encoder.messageField(4, location, defaultValue: .system)
        encoder.boolField(5, layoutDirection == .rightToLeft)
        encoder.enumField(6, gamut, defaultValue: .sRGB)
        encoder.intField(7, idiom)
        encoder.intField(8, subtype)
        #if !os(macOS)
        guard let horizontalSizeClass = UInt(exactly: horizontalSizeClass),
              let verticalSizeClass = UInt(exactly: verticalSizeClass)
        else {
            throw ProtobufEncoder.EncodingError.failed
        }
        encoder.uintField(9, horizontalSizeClass)
        encoder.uintField(10, verticalSizeClass)
        #endif
        try encoder.messageField(11, locale)
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        var catalogKey: CatalogKey?
        var name = ""
        var scale: CGFloat = 1.0
        var location: Image.Location = .system
        var layoutDirection: LayoutDirection = .leftToRight
        var gamut: DisplayGamut = .sRGB
        var idiom: Int = 0
        var subtype: Int = 0
        #if !os(macOS)
        var horizontalSizeClass: UInt8 = 0
        var verticalSizeClass: UInt8 = 0
        #endif
        var locale: Locale?

        while let field = try decoder.nextField() {
            switch field.tag {
            case 1: catalogKey = try decoder.messageField(field)
            case 2: name = try decoder.stringField(field)
            case 3: scale = try decoder.cgFloatField(field)
            case 4: location = try decoder.messageField(field)
            case 5: layoutDirection = try decoder.boolField(field) ? .rightToLeft : .leftToRight
            case 6: gamut = try decoder.enumField(field) ?? .sRGB
            case 7: idiom = try decoder.intField(field)
            case 8: subtype = try decoder.intField(field)
            #if !os(macOS)
            case 9: horizontalSizeClass = try decoder.uint8Field(field)
            case 10: verticalSizeClass = try decoder.uint8Field(field)
            #endif
            case 11: locale = try decoder.messageField(field)
            default: try decoder.skipField(field)
            }
        }
        guard let catalogKey else {
            throw ProtobufDecoder.DecodingError.failed
        }
        #if os(macOS)
        let horizontalSizeClass: Int8 = 0
        let verticalSizeClass: Int8 = 0
        #else
        guard let horizontalSizeClass = Int8(exactly: horizontalSizeClass),
              let verticalSizeClass = Int8(exactly: verticalSizeClass)
        else {
            throw ProtobufDecoder.DecodingError.failed
        }
        #endif
        self.init(
            catalogKey: catalogKey,
            name: name,
            scale: scale,
            location: location,
            layoutDirection: layoutDirection,
            locale: locale ?? .current,
            gamut: gamut,
            idiom: idiom,
            subtype: subtype,
            horizontalSizeClass: horizontalSizeClass,
            verticalSizeClass: verticalSizeClass
        )
    }
}

#if OPENSWIFTUI_LINK_COREUI

// MARK: - RadiusAccumulator

private struct RadiusAccumulator {
    let center: SIMD2<Float>
    let inverseScale: Float
    var maxRadiusSquared: Float = 0

    mutating func addPath(_ shape: CGPath) {
        // Measure the outline because Bézier control points can lie outside the glyph.
        let path = ORBPath(cgPath: shape)
        defer { path.release() }
        _ = path.applyLines(tolerance: 1, info: &self) { info, element, point in
            guard element == .moveToPoint || element == .addLineToPoint else { return true }
            let accumulator = info.assumingMemoryBound(to: RadiusAccumulator.self)
            let p = SIMD2(Float(point.pointee.x), Float(point.pointee.y))
            let delta = p * accumulator.pointee.inverseScale - accumulator.pointee.center
            let radiusSquared = delta.x * delta.x + delta.y * delta.y
            if radiusSquared > accumulator.pointee.maxRadiusSquared {
                accumulator.pointee.maxRadiusSquared = radiusSquared
            }
            return true
        }
    }
}

// MARK: - CUI Helpers

extension Font.Weight {
    /// Maps Font.Weight to CUI's `_CUIThemeVectorGlyphWeight` values.
    ///
    /// Matches each known weight value (within 0.001 tolerance):
    /// - ultraLight (-0.8) → 1
    /// - thin (-0.6) → 2
    /// - light (-0.4) → 3
    /// - regular (0.0) → 4
    /// - medium (0.23) → 5
    /// - semibold (0.3) → 6
    /// - bold (0.4) → 7
    /// - heavy (0.56) → 8
    /// - black (0.62) → 9
    /// - unknown → 4 (regular)
    fileprivate var glyphWeight: _CUIThemeVectorGlyphWeight {
        let v = value
        let tolerance = 0.001
        if abs(v - (-0.8)) < tolerance { return .ultraLight }
        if abs(v - (-0.6)) < tolerance { return .thin }
        if abs(v - (-0.4)) < tolerance { return .light }
        if abs(v - 0.0) < tolerance { return .regular }
        if abs(v - 0.23) < tolerance { return .medium }
        if abs(v - 0.3) < tolerance { return .semibold }
        if abs(v - 0.4) < tolerance { return .bold }
        if abs(v - 0.56) < tolerance { return .heavy }
        if abs(v - 0.62) < tolerance { return .black }
        return .regular
    }

    /// Maps Font.Weight to CUI's continuous weight CGFloat value.
    ///
    /// Looks up the `_CUIThemeVectorGlyphWeight`, then returns the corresponding
    /// `_CUIVectorGlyphContinuousWeight*` constant from CoreUI.
    fileprivate var glyphContinuousWeight: CGFloat {
        switch glyphWeight {
        case .ultraLight: return _CUIVectorGlyphContinuousWeightUltralight
        case .thin: return _CUIVectorGlyphContinuousWeightThin
        case .light: return _CUIVectorGlyphContinuousWeightLight
        case .regular: return _CUIVectorGlyphContinuousWeightRegular
        case .medium: return _CUIVectorGlyphContinuousWeightMedium
        case .semibold: return _CUIVectorGlyphContinuousWeightSemibold
        case .bold: return _CUIVectorGlyphContinuousWeightBold
        case .heavy: return _CUIVectorGlyphContinuousWeightHeavy
        case .black: return _CUIVectorGlyphContinuousWeightBlack
        @unknown default: return _CUIVectorGlyphContinuousWeightRegular
        }
    }
}

extension LayoutDirection {
    /// Converts SwiftUI LayoutDirection to CUI's layout direction.
    fileprivate var cuiLayoutDirection: CUILayoutDirection {
        switch self {
        case .leftToRight: return .LTR
        case .rightToLeft: return .RTL
        }
    }
}

#endif

#if canImport(DeveloperToolsSupport)

public import DeveloperToolsSupport

// MARK: - Image + ImageResource

@available(OpenSwiftUI_v5_0, *)
extension Image {
    /// Creates a labeled image from an asset catalog resource.
    ///
    /// - Parameter resource: The image resource that identifies the asset and its bundle.
    public init(_ resource: ImageResource) {
        // DeveloperToolsSupport exposes the resource initializer but hides its reference.
        guard let named = Mirror(reflecting: resource).descendant("reference", "named"),
              let name = Mirror(reflecting: named).descendant("name") as? String,
              let bundle = Mirror(reflecting: named).descendant("bundle") as? Bundle else {
            fatalError("Unknown ImageResource")
        }
        self.init(name, bundle: bundle)
    }
}
#endif
