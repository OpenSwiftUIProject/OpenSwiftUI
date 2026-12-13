//
//  GraphicsImage.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: B4F00EDEBAA4ECDCB2CAB650A00E4160 (SwiftUICore)

package import OpenCoreGraphicsShims
package import OpenRenderBoxShims
#if canImport(CoreGraphics)
import CoreGraphics_Private
#endif

#if OPENSWIFTUI_LINK_COREUI
package import CoreUI
#endif

// MARK: - GraphicsImage

package struct GraphicsImage: Equatable, Sendable {
    package enum Contents: Equatable, @unchecked Sendable {
        case cgImage(CGImage)
        case ioSurface(IOSurfaceRef)
        indirect case vectorGlyph(ResolvedVectorGlyph)
        indirect case vectorLayer(VectorImageLayer)
        indirect case color(Color.Resolved)
        indirect case named(NamedImage.Key)
    }

    package var contents: GraphicsImage.Contents?

    package var scale: CGFloat

    package var unrotatedPixelSize: CGSize

    package var orientation: Image.Orientation

    package var maskColor: Color.Resolved?

    package var resizingInfo: Image.ResizingInfo?

    package var isAntialiased: Bool

    package var interpolation: Image.Interpolation

    package var allowedDynamicRange: Image.DynamicRange?

    package var isTemplate: Bool {
        maskColor != nil
    }

    package var size: CGSize {
        guard scale != .zero else { return .zero }
        return pixelSize * (1.0 / scale)
    }

    package var pixelSize: CGSize {
        unrotatedPixelSize.apply(orientation)
    }

    package init(
        contents: GraphicsImage.Contents?,
        scale: CGFloat,
        unrotatedPixelSize: CGSize,
        orientation: Image.Orientation,
        isTemplate: Bool,
        resizingInfo: Image.ResizingInfo? = nil,
        antialiased: Bool = true,
        interpolation: Image.Interpolation = .low
    ) {
        self.contents = contents
        self.scale = scale
        self.unrotatedPixelSize = unrotatedPixelSize
        self.orientation = orientation
        self.maskColor = isTemplate ? .white : nil
        self.resizingInfo = resizingInfo
        self.isAntialiased = antialiased
        self.interpolation = interpolation
        self.allowedDynamicRange = nil
    }

    package func slicesAndTiles(at extent: CGSize? = nil) -> Image.ResizingInfo? {
        guard size != extent, let resizingInfo else {
            return nil
        }
        guard !resizingInfo.capInsets.isEmpty || resizingInfo.mode == .tile else {
            return nil
        }
        if case .color = contents {
            return nil
        }
        return resizingInfo
    }

    package var styleResolverMode: ShapeStyle.ResolverMode {
        switch contents {
        case let .vectorGlyph(resolvedVectorGlyph):
            return .init(
                rbSymbolStyleMask: resolvedVectorGlyph.animator.styleMask,
                location: resolvedVectorGlyph.location
            )
        case .none:
            return .init()
        default:
            return .init(foregroundLevels: isTemplate ? 1 : 0)
        }
    }

    package var headroom: Image.Headroom {
        #if canImport(CoreGraphics)
        guard case let .cgImage(image) = contents,
                let colorSpace = image.colorSpace,
                CGColorSpaceUsesITUR_2100TF(colorSpace)
        else {
            return .standard
        }
        var headroom: Float = .zero
        guard CGImageGetHeadroom(image, &headroom) || headroom > 0 else {
            if CGColorSpaceIsHLGBased(colorSpace) {
                return .highHLG
            } else {
                return .high
            }
        }
        return .init(rawValue: CGFloat(headroom))
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }
}

// MARK: - GraphicsImage + ProtobufMessage

extension GraphicsImage: ProtobufMessage {
    package func encode(to encoder: inout ProtobufEncoder) throws {
        var orientation = self.orientation
        switch contents {
        case let .color(color):
            try encoder.messageField(1, color)
        case let .vectorLayer(layer):
            try encoder.messageField(3, layer)
        case let .named(key):
            try encoder.messageField(4, key)
        default:
            if let cgImage = render(at: size, prefersMask: false) {
                orientation = bitmapOrientation
                try encoder.messageField(2, CodableCGImage(cgImage))
            }
        }
        encoder.cgFloatField(5, scale, defaultValue: 1)
        try encoder.messageField(6, unrotatedPixelSize)
        encoder.enumField(7, orientation, defaultValue: .up)
        if let maskColor {
            try encoder.messageField(8, maskColor)
        }
        if let resizingInfo {
            try encoder.messageField(9, resizingInfo)
        }
        encoder.boolField(10, isAntialiased, defaultValue: true)
        encoder.enumField(11, interpolation, defaultValue: .low)
        if let allowedDynamicRange {
            encoder.enumField(12, allowedDynamicRange)
        }
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        var image = GraphicsImage(
            contents: nil,
            scale: 1,
            unrotatedPixelSize: .zero,
            orientation: .up,
            isTemplate: false
        )
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                image.contents = try .color(decoder.messageField(field))
            case 2:
                image.contents = try .cgImage((decoder.messageField(field) as CodableCGImage).base)
            case 3:
                image.contents = try .vectorLayer(decoder.messageField(field))
            case 4:
                let key: NamedImage.Key = try decoder.messageField(field)
                let info = try decoder.namedImages.decode(key)
                image.contents = info.contents
                image.scale = info.scale
                image.unrotatedPixelSize = info.unrotatedPixelSize
                image.orientation = info.orientation
            case 5:
                image.scale = try decoder.cgFloatField(field)
            case 6:
                image.unrotatedPixelSize = try decoder.messageField(field)
            case 7:
                image.orientation = try decoder.enumField(field) ?? .up
            case 8:
                image.maskColor = try decoder.messageField(field)
            case 9:
                image.resizingInfo = try decoder.messageField(field)
            case 10:
                image.isAntialiased = try decoder.boolField(field)
            case 11:
                image.interpolation = try decoder.enumField(field) ?? .low
            case 12:
                image.allowedDynamicRange = try decoder.enumField(field)
            default:
                try decoder.skipField(field)
            }
        }
        self = image
    }
}

// MARK: - GraphicsImage.Contents + Equatable

extension GraphicsImage.Contents {
    package static func == (lhs: GraphicsImage.Contents, rhs: GraphicsImage.Contents) -> Bool {
        switch (lhs, rhs) {
        case let (.cgImage(a), .cgImage(b)): a === b
        case let (.ioSurface(a), .ioSurface(b)): a === b
        case let (.vectorGlyph(a), .vectorGlyph(b)): a == b
        case let (.vectorLayer(a), .vectorLayer(b)): a == b
        case let (.color(a), .color(b)): a == b
        /* OpenSwiftUI Addition Begin */
        // named is omitted on SwiftUI's implementation
        case let (.named(a), .named(b)): a == b
        /* OpenSwiftUI Addition End */
        default: false
        }
    }
}

// MARK: - ResolvedVectorGlyph

package struct ResolvedVectorGlyph: Equatable {
    package let animator: ORBSymbolAnimator
    package let layoutDirection: LayoutDirection
    package let location: Image.Location
    package var animatorVersion: UInt32
    package var allowsContentTransitions: Bool
    package var preservesVectorRepresentation: Bool
    package let catalog: CUICatalog

    package init(
        glyph: CUINamedVectorGlyph,
        value: Float?,
        flipsRightToLeft: Bool,
        in context: ImageResolutionContext,
        at location: Image.Location,
        catalog: CUICatalog
    ) {
        let variableValue: CGFloat
        let animator: ORBSymbolAnimator
        let allowsContentTransitions: Bool
        if let existingAnimator = context.symbolAnimator {
            variableValue = value.map { CGFloat($0) } ?? .infinity
            animator = existingAnimator
            allowsContentTransitions = context.willUpdateVectorGlyph(
                to: glyph,
                variableValue: variableValue
            )
        } else {
            animator = ORBSymbolAnimator()
            animator.anchorPoint = .zero
            allowsContentTransitions = false
            variableValue = value.map { CGFloat($0) } ?? .infinity
        }
        #if OPENSWIFTUI_LINK_COREUI
        animator.glyph = glyph
        #endif
        animator.variableValue = variableValue
        animator.flipsRightToLeft = flipsRightToLeft
        animator.renderingMode = context.effectiveSymbolRenderingMode?.rbRenderingMode ?? .unspecified
        let direction = context.environment.layoutDirection
        let version = animator.version
        let options = context.options
        self.animator = animator
        self.layoutDirection = direction
        self.location = location
        self.animatorVersion = version
        self.allowsContentTransitions = allowsContentTransitions
        self.preservesVectorRepresentation = options.contains(.preservesVectors)
        self.catalog = catalog
    }

    // MARK: - Computed properties

    package var flipsRightToLeft: Bool {
        animator.flipsRightToLeft
    }

    #if OPENSWIFTUI_LINK_COREUI
    package var glyph: CUINamedVectorGlyph? {
        animator.glyph
    }
    #endif

    package var value: Float? {
        let v = animator.variableValue
        guard v.isFinite else { return nil }
        return Float(v)
    }

    package var renderingMode: SymbolRenderingMode.Storage? {
        SymbolRenderingMode(rbRenderingMode: animator.renderingMode)?.storage
    }

    package var resolvedRenderingMode: SymbolRenderingMode.Storage? {
        #if OPENSWIFTUI_LINK_COREUI
        let rbMode = animator.renderingMode
        guard rbMode == .preferred else {
            return SymbolRenderingMode(rbRenderingMode: rbMode)?.storage
        }
        guard let glyph = animator.glyph else {
            return .preferred
        }
        switch glyph.preferredRenderingMode {
        case 2: return .multicolor
        case 3: return .hierarchical
        default: return nil
        }
        #else
        _openSwiftUIUnimplementedFailure()
        #endif
    }

    package var alignmentRect: CGRect {
        animator.alignmentRect
    }

    package var styleResolverMode: ShapeStyle.ResolverMode {
        .init(rbSymbolStyleMask: animator.styleMask, location: location)
    }

    // MARK: - Methods

    package func isClear(styles: ShapeStyle.Pack) -> Bool {
        guard animator.styleMask & 0x1200 == 0 else {
            return false
        }
        return styles.isClear(name: .foreground)
    }

    // MARK: - ResolvedVectorGlyph + Equatable

    package static func == (lhs: ResolvedVectorGlyph, rhs: ResolvedVectorGlyph) -> Bool {
        lhs.animator === rhs.animator
            && lhs.animatorVersion == rhs.animatorVersion
            && lhs.layoutDirection == rhs.layoutDirection
            && lhs.location == rhs.location
    }
}

// MARK: - GraphicsImage + Extension

extension GraphicsImage {
    package var bitmapOrientation: Image.Orientation {
        guard case let .vectorGlyph(vectorGlyph) = contents else {
            return orientation
        }
        return vectorGlyph.flipsRightToLeft ? orientation.mirrored : orientation
    }

    package func render(at targetSize: CGSize, prefersMask: Bool = false) -> CGImage? {
        guard targetSize.width > 0, targetSize.height > 0 else {
            return nil
        }
        switch contents {
        case let .cgImage(cgImage):
            return cgImage
        case let .vectorGlyph(vectorGlyph):
            #if OPENSWIFTUI_LINK_COREUI
            let sizeAndScale = renderedSize(at: targetSize).map { ($0, scale) }
            guard let glyph = vectorGlyph.glyph else {
                return nil
            }
            return glyph.image(
                at: sizeAndScale,
                value: vectorGlyph.value
            )
            #else
            return nil
            #endif
        case let .vectorLayer(vectorLayer):
            let imageSize: CGSize
            if let renderedSize = renderedSize(at: targetSize) {
                imageSize = renderedSize
            } else if scale != 0 {
                imageSize = unrotatedPixelSize * (1.0 / scale)
            } else {
                imageSize = .zero
            }
            return vectorLayer.image(
                size: imageSize,
                imageScale: scale,
                prefersMask: prefersMask
            )
        default:
            return nil
        }
    }

    private func renderedSize(at targetSize: CGSize) -> CGSize? {
        if let resizingInfo {
            guard resizingInfo.capInsets.isEmpty, resizingInfo.mode == .stretch else {
                return nil
            }
        }
        let renderedSize = targetSize.apply(orientation)
        let nativeSize: CGSize
        if scale != 0 {
            nativeSize = unrotatedPixelSize * (1.0 / scale)
        } else {
            nativeSize = .zero
        }
        guard renderedSize != nativeSize else {
            return nil
        }
        return renderedSize
    }
}
