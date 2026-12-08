//
//  GraphicsConversions.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 07401C2C9845FAA2984B0D65D34F2B64 (SwiftUICore)

import Foundation
import OpenAttributeGraphShims
package import OpenCoreGraphicsShims
import OpenRenderBoxShims
#if canImport(QuartzCore)
import QuartzCore_Private
#endif

// MARK: - ORBShadowFlags + GraphicsContext.ShadowOptions

extension ORBShadowFlags {
    init(_ options: GraphicsContext.ShadowOptions) {
        var flags: ORBShadowFlags = []
        if options.contains(.shadowAbove) {
            flags.insert(.above)
        }
        if options.contains(.shadowOnly) {
            flags.insert(.only)
        }
        if options.contains(.invertsAlpha) {
            flags.insert(.invertsAlpha)
        }
        if options.contains(.disablesGroup) {
            flags.insert(.disablesGroup)
        }
        self = flags
    }
}

// MARK: - ORBBlurFlags + BlurOptions, FilterOptions & BlurStyle

extension ORBBlurFlags {
    @inline(__always)
    init(_ options: GraphicsContext.BlurOptions) {
        var flags: ORBBlurFlags = []
        if options.contains(.opaque) {
            flags.insert(.opaque)
        }
        if options.contains(.dithersResult) {
            flags.insert(.dither)
        }
        self = flags
    }

    @inline(__always)
    init(_ options: GraphicsContext.FilterOptions) {
        self = options.contains(.linearColor) ? .linearColor : []
    }

    @inline(__always)
    init(_ style: BlurStyle) {
        var flags: ORBBlurFlags = []
        if style.isOpaque {
            flags.insert(.opaque)
        }
        if style.dither {
            flags.insert(.dither)
        }
        self = flags
    }

    @inline(__always)
    init(_ style: VariableBlurStyle) {
        var flags: ORBBlurFlags = []
        if style.isOpaque {
            flags.insert(.opaque)
        }
        if style.dither {
            flags.insert(.dither)
        }
        self = flags
    }
}

// MARK: - ORBColorFilterFlags + GraphicsContext.FilterOptions

extension ORBColorFilterFlags {
    @inline(__always)
    init(_ options: GraphicsContext.FilterOptions, in colorSpace: ORBColor.ColorSpace) {
        self = options.contains(.linearColor) || colorSpace == .linearSRGB ? .linearColor : .deviceColor
    }
}

// MARK: - ORBLayerFlags + GraphicsContext.LayerOptions

@available(OpenSwiftUI_v6_0, *)
extension ORBLayerFlags {
    @inline(__always)
    init(_ options: GraphicsContext.LayerOptions) {
        self.init(rawValue: options.rawValue)
    }
}

// MARK: - ORBGradientFlags + GradientOptions, FilterOptions & ResolvedGradient.ColorSpace

extension ORBGradientFlags {
    func union(_ options: GraphicsContext.GradientOptions) -> ORBGradientFlags {
        var flags = self
        if options.contains(.repeat) {
            flags.subtract(.edgeModeMask)
            flags.insert(.repeat)
        }
        if options.contains(.mirror) {
            flags.subtract(.edgeModeMask)
            flags.insert(.mirror)
        }
        if options.contains(.linearColor) {
            flags.subtract([.linearColor, .deviceColor])
            flags.insert(.linearColor)
        }
        if options.contains(.smoothsColors), flags.isDisjoint(with: .interpolationMask) {
            flags.insert(.smooth)
        }
        return flags
    }

    @inline(__always)
    init(_ options: GraphicsContext.FilterOptions) {
        self = options.contains(.linearColor) ? .linearColor : []
    }

    @inline(__always)
    init(_ colorSpace: ResolvedGradient.ColorSpace) {
        self = switch colorSpace {
        case .device: .deviceColor
        case .linear: .linearColor
        case .perceptual: .perceptualColor
        }
    }
}

// MARK: - ORBMeshGradientFlags + MeshGradient

@available(OpenSwiftUI_v6_0, *)
extension ORBMeshGradientFlags {
    @inline(__always)
    init(_ mesh: MeshGradient) {
        var flags: ORBMeshGradientFlags = switch mesh.colorSpace.base {
        case .device: []
        case .linear: .linearColor
        case .perceptual: .perceptualColor
        }
        if mesh.smoothsColors {
            flags.insert(.smoothsColors)
        }
        self = flags
    }
}

// MARK: - ORBBlendMode + GraphicsContext.BlendMode

extension ORBBlendMode {
    @inline(__always)
    init(_ blendMode: GraphicsContext.BlendMode) {
        self.init(rawValue: blendMode.rawValue)!
    }
}

extension GraphicsContext.BlendMode {
    @inline(__always)
    init(_ blendMode: ORBBlendMode) {
        self.init(rawValue: blendMode.rawValue)
    }
}

// MARK: - CGBlendMode + ORBBlendMode

extension CGBlendMode {
    @inline(__always)
    init(_ blendMode: ORBBlendMode) {
        self.init(rawValue: blendMode.rawValue)!
    }
}

// MARK: - ORBUUID + UUID

extension ORBUUID {
    @inline(__always)
    init(_ uuid: UUID) {
        self.init(bytes: uuid.uuid)
    }
}

extension UUID {
    @inline(__always)
    init(_ uuid: ORBUUID) {
        self.init(uuid: uuid.bytes)
    }
}

// MARK: - ORBInterpolationMode + Image.Interpolation

extension ORBInterpolationMode {
    @inline(__always)
    init(_ interpolation: Image.Interpolation) {
        self = switch interpolation {
        case .none: .none
        case .low: .lowQuality
        case .medium: .mediumQuality
        case .high: .highQuality
        }
    }
}

// MARK: - Color.Resolved + rbColor

extension Color.Resolved {
    @inline(__always)
    func rbColor(in space: ORBColor.ColorSpace) -> ORBColor {
        let color = ORBColor(red: linearRed, green: linearGreen, blue: linearBlue, alpha: opacity)
        return space == .linearSRGB ? color : color.fromLinear()
    }
}

// MARK: - BlendMode + CGBlendMode

extension BlendMode {
    package init(_ blendMode: CGBlendMode) {
        self = switch blendMode {
        case .normal: .normal
        case .multiply: .multiply
        case .screen: .screen
        case .overlay: .overlay
        case .darken: .darken
        case .lighten: .lighten
        case .colorDodge: .colorDodge
        case .colorBurn: .colorBurn
        case .softLight: .softLight
        case .hardLight: .hardLight
        case .difference: .difference
        case .exclusion: .exclusion
        case .hue: .hue
        case .saturation: .saturation
        case .color: .color
        case .luminosity: .luminosity
        case .sourceAtop: .sourceAtop
        case .destinationOver: .destinationOver
        case .destinationOut: .destinationOut
        case .plusDarker: .plusDarker
        case .plusLighter: .plusLighter
        default: .normal
        }
    }
}

// MARK: - GraphicsContext.BlendMode + BlendMode

extension GraphicsContext.BlendMode {
    init(_ blendMode: OpenSwiftUICore.BlendMode) {
        self = switch blendMode {
        case .normal: .normal
        case .multiply: .multiply
        case .screen: .screen
        case .overlay: .overlay
        case .darken: .darken
        case .lighten: .lighten
        case .colorDodge: .colorDodge
        case .colorBurn: .colorBurn
        case .softLight: .softLight
        case .hardLight: .hardLight
        case .difference: .difference
        case .exclusion: .exclusion
        case .hue: .hue
        case .saturation: .saturation
        case .color: .color
        case .luminosity: .luminosity
        case .sourceAtop: .sourceAtop
        case .destinationOver: .destinationOver
        case .destinationOut: .destinationOut
        case .plusDarker: .plusDarker
        case .plusLighter: .plusLighter
        }
    }
}

// MARK: - [GraphicsFilter] + caFilters

extension [GraphicsFilter] {
    @inline(__always)
    package func caFilters() -> [Any]? {
        #if canImport(QuartzCore)
        let caFilters = CAFilterArrayCreate()
        // Display-list state stores filters in reverse application order.
        // Core Animation applies them in array order.
        for filter in reversed() {
            guard let caFilter = filter.makeCAFilter() else {
                continue
            }
            CAFilterArrayAppend(caFilters, caFilter)
        }
        return caFilters as? [Any]
        #else
        return nil
        #endif
    }
}

#if canImport(QuartzCore)
extension GraphicsFilter {
    fileprivate func makeCAFilter() -> CAFilter? {
        switch self {
        case let .blur(style):
            let filter = CAFilter(key: .gaussianBlur)
            filter.setInput(value: NSNumber(value: style.radius), key: .radius)
            filter.setInput(value: NSNumber(value: style.isOpaque), key: .normalizeEdges)
            filter.setInput(value: NSNumber(value: style.dither), key: .dither)
            #if os(visionOS)
            filter.setInput(value: NSNumber(value: style.hardEdges), key: .hardEdges)
            if style.isVisionEnabled && style.isOpaque {
                filter.setInput(value: NSNumber(value: false), key: .normalizeEdges)
                filter.setInput(value: NSNumber(value: true), key: .normalizeEdgesTransparent)
            }
            #endif
            return filter
        case let .variableBlur(style):
            let filter = CAFilter(key: .variableBlur)
            filter.setInput(value: NSNumber(value: style.caFilterRadius), key: .radius)
            filter.setInput(value: NSNumber(value: style.isOpaque), key: .normalizeEdges)
            filter.setInput(value: NSNumber(value: style.dither), key: .dither)
            if case let .image(image) = style.mask,
               let mask = image.render(at: image.size) {
                filter.setInput(value: mask, key: .maskImage)
            }
            return filter
        case .averageColor:
            return CAFilter(key: .averageColor)
        case let .colorMatrix(matrix, premultiplied):
            let filter = CAFilter(key: .colorMatrix)
            filter.setInput(value: NSValue(caColorMatrix: matrix.caColorMatrix), key: .colorMatrix)
            filter.setInput(value: NSNumber(value: premultiplied), key: .premultipliedValues)
            return filter
        case let .colorMultiply(color):
            let filter = CAFilter(key: .multiplyColor)
            filter.setInput(value: color.cgColor, key: .color)
            return filter
        case let .hueRotation(angle):
            let filter = CAFilter(key: .colorHueRotate)
            filter.setInput(value: NSNumber(value: angle.radians), key: .angle)
            return filter
        case let .saturation(amount):
            let filter = CAFilter(key: .colorSaturate)
            filter.setInput(value: NSNumber(value: amount), key: .amount)
            return filter
        case let .brightness(amount):
            let filter = CAFilter(key: .colorBrightness)
            filter.setInput(value: NSNumber(value: amount), key: .amount)
            return filter
        case let .contrast(amount):
            let filter = CAFilter(key: .colorContrast)
            filter.setInput(value: NSNumber(value: amount), key: .amount)
            return filter
        case .luminanceToAlpha:
            return CAFilter(key: .luminanceToAlpha)
        case .colorInvert:
            return CAFilter(key: .colorInvert)
        case let .grayscale(amount):
            let filter = CAFilter(key: .colorMonochrome)
            filter.setInput(value: NSNumber(value: amount), key: .amount)
            return filter
        case let .colorMonochrome(monochrome):
            let filter = CAFilter(key: .colorMonochrome)
            filter.setInput(value: monochrome.color.cgColor, key: .color)
            filter.setInput(value: NSNumber(value: monochrome.amount), key: .amount)
            filter.setInput(value: NSNumber(value: monochrome.bias), key: .bias)
            return filter
        case let .vibrantColorMatrix(matrix):
            let filter = CAFilter(key: .vibrantColorMatrix)
            filter.setInput(value: NSValue(caColorMatrix: matrix.caColorMatrix), key: .colorMatrix)
            return filter
        case let .luminanceCurve(curve):
            let filter = CAFilter(key: .luminanceCurveMap)
            filter.setInput(value: curve.curve.caFilterValues, key: .values)
            filter.setInput(value: NSNumber(value: curve.amount), key: .amount)
            return filter
        case let .colorCurves(curves):
            let filter = CAFilter(key: .curves)
            filter.setInput(value: curves.redCurve.caFilterValues, key: .redValues)
            filter.setInput(value: curves.greenCurve.caFilterValues, key: .greenValues)
            filter.setInput(value: curves.blueCurve.caFilterValues, key: .blueValues)
            filter.setInput(value: curves.opacityCurve.caFilterValues, key: .alphaValues)
            return filter
        case let .alphaThreshold(threshold):
            let filter = CAFilter(key: .alphaThreshold)
            filter.setInput(value: threshold.color.cgColor, key: .color)
            filter.setInput(value: NSNumber(value: threshold.amount), key: .amount)
            return filter
        case .shadow, .projection, .shader:
            _openSwiftUIUnimplementedFailure()
        }
    }
}

extension GraphicsFilter.Curve {
    fileprivate var caFilterValues: [NSNumber] {
        let values = values
        return [
            NSNumber(value: values.0),
            NSNumber(value: values.1),
            NSNumber(value: values.2),
            NSNumber(value: values.3),
        ]
    }
}
#endif

// MARK: - GraphicsFilter + updateAsync

extension GraphicsFilter {
    static func updateAsync(
        layer: inout DisplayList.ViewUpdater.AsyncLayer,
        oldFilters: [GraphicsFilter],
        newFilters: [GraphicsFilter]
    ) -> Bool {
        #if canImport(QuartzCore)
        guard oldFilters.count == newFilters.count else {
            return false
        }
        func setFilterInput(_ value: NSObject, index: Int, key: String) {
            // NOTE: Maybe this should use `oldFilters.count - 1 - index` since `caFilters()` iterates `reversed()`.
            // Currently kept aligned with SwiftUI's behavior.
            layer.cache.pointee.setAsyncValue(
                value,
                for: "filters.@index(\(index)).\(key)",
                in: layer.layer,
                usingPresentationModifier: true
            )
        }
        for index in oldFilters.indices {
            switch (oldFilters[index], newFilters[index]) {
            case let (.blur(oldStyle), .blur(newStyle)):
                guard oldStyle.isOpaque == newStyle.isOpaque else {
                    return false
                }
                if oldStyle.radius != newStyle.radius {
                    setFilterInput(NSNumber(value: newStyle.radius), index: index, key: "inputRadius")
                }
            case (.shadow, .shadow), (.projection, .projection):
                _openSwiftUIUnreachableCode()
            case let (.colorMatrix(oldMatrix, oldPremultiplied), .colorMatrix(newMatrix, newPremultiplied)):
                guard oldPremultiplied == newPremultiplied else {
                    return false
                }
                if oldMatrix != newMatrix {
                    setFilterInput(
                        NSValue(caColorMatrix: newMatrix.caColorMatrix),
                        index: index,
                        key: "inputColorMatrix"
                    )
                }
            case let (.colorMultiply(oldColor), .colorMultiply(newColor)):
                if oldColor != newColor {
                    setFilterInput(
                        unsafeDowncast(newColor.cgColor, to: NSObject.self),
                        index: index,
                        key: "inputColor"
                    )
                }
            case let (.hueRotation(oldAngle), .hueRotation(newAngle)):
                if oldAngle.radians != newAngle.radians {
                    setFilterInput(NSNumber(value: newAngle.radians), index: index, key: "inputAngle")
                }
            case let (.saturation(oldAmount), .saturation(newAmount)),
                 let (.brightness(oldAmount), .brightness(newAmount)),
                 let (.contrast(oldAmount), .contrast(newAmount)),
                 let (.grayscale(oldAmount), .grayscale(newAmount)):
                if Float(oldAmount) != Float(newAmount) {
                    setFilterInput(NSNumber(value: Float(newAmount)), index: index, key: "inputAmount")
                }
            case (.luminanceToAlpha, .luminanceToAlpha),
                 (.colorInvert, .colorInvert):
                break
            case let (.colorMonochrome(oldMonochrome), .colorMonochrome(newMonochrome)):
                if oldMonochrome.color != newMonochrome.color {
                    setFilterInput(
                        unsafeDowncast(newMonochrome.color.cgColor, to: NSObject.self),
                        index: index,
                        key: "inputColor"
                    )
                }
                if oldMonochrome.amount != newMonochrome.amount {
                    setFilterInput(
                        NSNumber(value: newMonochrome.amount),
                        index: index,
                        key: "inputAmount"
                    )
                }
                if oldMonochrome.bias != newMonochrome.bias {
                    setFilterInput(
                        NSNumber(value: newMonochrome.bias),
                        index: index,
                        key: "inputBias"
                    )
                }
            case let (.vibrantColorMatrix(oldMatrix), .vibrantColorMatrix(newMatrix)):
                if oldMatrix != newMatrix {
                    setFilterInput(
                        NSValue(caColorMatrix: newMatrix.caColorMatrix),
                        index: index,
                        key: "inputColorMatrix"
                    )
                }
            default:
                return false
            }
        }
        return true
        #else
        _openSwiftUIPlatformUnimplementedWarning()
        return false
        #endif
    }
}

// MARK: - CAFrameRateRange + interval

#if (os(iOS) || os(visionOS)) && canImport(QuartzCore)
extension CAFrameRateRange {
    package init(interval: Double) {
        guard interval != 0 else {
            self = .default
            return
        }
        let frameRate = round(1.0 / Float(interval))
        if frameRate <= 40.0 {
            self.init(minimum: frameRate, maximum: 60.0, preferred: frameRate)
        } else if frameRate < 80.0 {
            self = .default
        } else {
            self.init(minimum: 80.0, maximum: frameRate, preferred: frameRate)
        }
    }
}
#endif

// MARK: - Animation + ORBAnimation

extension Animation {
    @inline(__always)
    var rbAnimation: ORBAnimation {
        let animation = ORBAnimation()
        function.apply(to: animation)
        return animation
    }
}

extension Animation.Function {
    func apply(to animation: ORBAnimation) {
        switch self {
        case let .linear(duration):
            animation.addPreset(0, duration: duration)
        case let .circularEaseIn(duration):
            animation.addPreset(8, duration: duration)
        case let .circularEaseOut(duration):
            animation.addPreset(9, duration: duration)
        case let .circularEaseInOut(duration):
            animation.addPreset(10, duration: duration)
        case let .bezier(duration, cp1, cp2):
            animation.addBezierDuration(duration, controlPoint1: cp1, controlPoint2: cp2)
        case let .spring(duration, mass, stiffness, damping, initialVelocity):
            animation.addSpringDuration(
                duration,
                mass: mass,
                stiffness: stiffness,
                damping: damping,
                initialVelocity: initialVelocity
            )
        case let .customFunction(fn):
            var samples: [(Float, Float)] = []
            var context = AnimationContext<Double>(environment: nil as WeakAttribute<EnvironmentValues>?)
            var time: Double = 0
            while time < 10.0, let value = fn(time, &context) {
                samples.append((Float(time), Float(value)))
                time += 0.1
            }
            samples.append((Float(time), 1.0))
            let invDuration = Float(1.0 / time)
            for index in samples.indices {
                samples[index].0 *= invDuration
            }
            samples.withUnsafeBufferPointer { buffer in
                animation.addSampledFunction(
                    withDuration: time,
                    count: buffer.count,
                    values: UnsafeRawPointer(buffer.baseAddress!).assumingMemoryBound(to: Float.self)
                )
            }
        case let .delay(delay, child):
            animation.addDelay(delay)
            child.apply(to: animation)
        case let .speed(speed, child):
            animation.addSpeed(speed)
            child.apply(to: animation)
        case let .repeat(count, autoreverses, child):
            animation.addRepeatCount(count, autoreverses: autoreverses)
            child.apply(to: animation)
        }
    }
}
