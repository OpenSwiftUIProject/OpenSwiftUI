//
//  RenderedImage.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: AD17EBE4B6442B0FE7F0E1B287DB7257 (SwiftUICore)

import OpenAttributeGraphShims
public import OpenCoreGraphicsShims
import OpenRenderBoxShims

// MARK: - CGImage

extension CGImage {
    package static func render(
        size: CGSize,
        scale: CGFloat,
        environment: EnvironmentValues,
        options: RasterizationOptions,
        renderer: (inout GraphicsContext) -> Void
    ) -> CGImage? {
        let imageRenderer = environment.imageRendererDevice(isAccelerated: options.isAccelerated)
        let colorMode: Int32 = switch options.colorMode {
        case .nonLinear: 0
        case .linear: 1
        case .extendedLinear: 2
        }
        let properties: [ORBImageRendererProperty: Any] = [
            .scale: scale,
            .colorMode: colorMode,
            .opaque: options.isOpaque,
            .backgroundGPUMode: Int32(1),
        ]
        return imageRenderer.renderImage(in: CGRect(origin: .zero, size: size), options: properties) { list in
            var context = GraphicsContext(displayList: list, environment: environment)
            renderer(&context)
        }
    }
}

extension EnvironmentValues {
    @inline(__always)
    fileprivate func imageRendererDevice(isAccelerated: Bool) -> any ORBImageRenderer {
        func acceleratedDevice() -> ORBDevice? {
            #if os(macOS)
            if let displayID {
                return ORBDevice.sharedDevice(forDisplay: displayID)
            }
            #endif
            return ORBDevice.sharedDefault()
        }

        let device = isAccelerated ? acceleratedDevice() : nil
        return device ?? ORBNullDevice.shared()
    }
}

// MARK: - Image

@available(OpenSwiftUI_v4_0, *)
extension Image {
    /// Initializes an image of the given size, with contents provided by a
    /// custom rendering closure.
    ///
    /// Use this initializer to create an image by calling drawing commands on a
    /// ``GraphicsContext`` provided to the `renderer` closure.
    ///
    /// The following example shows a custom image created by passing a
    /// `GraphicsContext` to draw an ellipse and fill it with a gradient:
    ///
    ///     let mySize = CGSize(width: 300, height: 200)
    ///     let image = Image(size: mySize) { context in
    ///         context.fill(
    ///             Path(
    ///                 ellipseIn: CGRect(origin: .zero, size: mySize)),
    ///                 with: .linearGradient(
    ///                     Gradient(colors: [.yellow, .orange]),
    ///                     startPoint: .zero,
    ///                     endPoint: CGPoint(x: mySize.width, y: mySize.height))
    ///         )
    ///     }
    ///
    /// ![An ellipse with a gradient that blends from yellow at the upper-
    /// left to orange at the bottom-right.](Image-2)
    ///
    /// - Parameters:
    ///   - size: The size of the newly-created image.
    ///   - label: The label associated with the image. OpenSwiftUI uses the label
    ///     for accessibility.
    ///   - opaque: A Boolean value that indicates whether the image is fully
    ///     opaque. This may improve performance when `true`. Don't render
    ///     non-opaque pixels to an image declared as opaque. Defaults to `false`.
    ///   - colorMode: The working color space and storage format of the image.
    ///     Defaults to ``ColorRenderingMode/nonLinear``.
    ///   - renderer: A closure to draw the contents of the image. The closure
    ///     receives a ``GraphicsContext`` as its parameter.
    public init(
        size: CGSize,
        label: Text? = nil,
        opaque: Bool = false,
        colorMode: ColorRenderingMode = .nonLinear,
        renderer: @escaping (inout GraphicsContext) -> Void
    ) {
        var options = RasterizationOptions(colorMode: colorMode)
        options.isAccelerated = true
        options.isOpaque = opaque
        self.init(size: size, label: label, options: options, renderer: renderer)
    }

    package init(
        size: CGSize,
        label: Text? = nil,
        options: RasterizationOptions,
        renderer: @escaping (inout GraphicsContext) -> Void
    ) {
        provider = RenderedImageProviderBox(size: size, label: label, options: options, renderer: renderer)
    }
}

// MARK: - RenderedImageProviderBox

private final class RenderedImageProviderBox: AnyImageProviderBox, @unchecked Sendable {
    struct CachedImage {
        var tracker: PropertyList.Tracker
        var cgImage: CGImage
        var scale: CGFloat
    }

    let size: CGSize
    let label: Text?
    let options: RasterizationOptions
    let renderer: (inout GraphicsContext) -> Void

    @AtomicBox
    var cachedImage: CachedImage?

    init(
        size: CGSize,
        label: Text?,
        options: RasterizationOptions,
        renderer: @escaping (inout GraphicsContext) -> Void
    ) {
        self.size = size
        self.label = label
        self.options = options
        self.renderer = renderer
    }

    override func resolve(in context: ImageResolutionContext) -> Image.Resolved {
        let environment = context.environment
        var cached = cachedImage
        if cached?.tracker.hasDifferentUsedValues(environment.plist) ?? true {
            let tracker: PropertyList.Tracker
            if let cached {
                tracker = cached.tracker
                tracker.reset()
            } else {
                tracker = PropertyList.Tracker()
            }
            let tracked = EnvironmentValues(environment.plist, tracker: tracker)
            let scale = tracked.displayScale
            cached = CGImage.render(
                size: size,
                scale: scale,
                environment: tracked,
                options: options,
                renderer: renderer
            ).map { CachedImage(tracker: tracker, cgImage: $0, scale: scale) }
            cachedImage = cached
        }

        let pixelSize = cached?.cgImage.size ?? .zero
        if let cached {
            environment.addDependencies(from: cached.tracker)
        }
        var image = GraphicsImage(
            contents: cached.map { .cgImage($0.cgImage) },
            scale: cached?.scale ?? 1,
            unrotatedPixelSize: pixelSize,
            orientation: .up,
            isTemplate: environment.imageIsTemplate()
        )
        if environment.shouldRedactContent {
            image.redact(in: environment)
        }
        return Image.Resolved(
            image: image,
            // FIXME: v6.5.4 marks labeled custom images as decorative, so Text
            // omits their accessibility labels. Fixed in v7
            decorative: label != nil,
            label: AccessibilityImageLabel(label)
        )
    }

    override func resolveNamedImage(in context: ImageResolutionContext) -> Image.NamedResolved? {
        nil
    }

    override func isEqual(to other: AnyImageProviderBox) -> Bool {
        guard let other = other as? RenderedImageProviderBox else {
            return false
        }
        return size == other.size
            && label == other.label
            && options == other.options
            && compareValues(renderer, other.renderer)
    }
}
