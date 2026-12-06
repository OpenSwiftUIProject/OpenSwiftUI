//
//  GraphicsContext.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: A8D9ECD380926237F7E554221FB2DE85 (SwiftUICore)

public import Foundation
public import OpenCoreGraphicsShims
import OpenAttributeGraphShims
@_spiOnly public import OpenRenderBoxShims
import OpenSwiftUI_SPI

// MARK: - GraphicsContext

/// An immediate mode drawing destination, and its current state.
///
/// Use a context to execute 2D drawing primitives. For example, you can draw
/// filled shapes using the ``fill(_:with:style:)`` method inside a ``Canvas``
/// view:
///
///     Canvas { context, size in
///         context.fill(
///             Path(ellipseIn: CGRect(origin: .zero, size: size)),
///             with: .color(.green))
///     }
///     .frame(width: 300, height: 200)
///
/// The example above draws an ellipse that just fits inside a canvas that's
/// constrained to 300 points wide and 200 points tall:
///
/// ![A screenshot of a view that shows a green ellipse.](GraphicsContext-1)
///
/// In addition to outlining or filling paths, you can draw images, text,
/// and OpenSwiftUI views. You can also use the context to perform many common
/// graphical operations, like adding masks, applying filters and
/// transforms, and setting a blend mode. For example you can add
/// a mask using the ``clip(to:style:options:)`` method:
///
///     let halfSize = size.applying(CGAffineTransform(scaleX: 0.5, y: 0.5))
///     context.clip(to: Path(CGRect(origin: .zero, size: halfSize)))
///     context.fill(
///         Path(ellipseIn: CGRect(origin: .zero, size: size)),
///         with: .color(.green))
///
/// The rectangular mask hides all but one quadrant of the ellipse:
///
/// ![A screenshot of a view that shows the upper left quarter of a green
/// ellipse.](GraphicsContext-2)
///
/// The order of operations matters. Changes that you make to the state of
/// the context, like adding a mask or a filter, apply to later
/// drawing operations. If you reverse the fill and clip operations in
/// the example above, so that the fill comes first, the mask doesn't
/// affect the ellipse.
///
/// Each context references a particular layer in a tree of transparency layers,
/// and also contains a full copy of the drawing state. You can modify the
/// state of one context without affecting the state of any other, even if
/// they refer to the same layer. For example you can draw the masked ellipse
/// from the previous example into a copy of the main context, and then add a
/// rectangle into the main context:
///
///     // Create a copy of the context to draw a clipped ellipse.
///     var maskedContext = context
///     let halfSize = size.applying(CGAffineTransform(scaleX: 0.5, y: 0.5))
///     maskedContext.clip(to: Path(CGRect(origin: .zero, size: halfSize)))
///     maskedContext.fill(
///         Path(ellipseIn: CGRect(origin: .zero, size: size)),
///         with: .color(.green))
///
///     // Go back to the original context to draw the rectangle.
///     let origin = CGPoint(x: size.width / 4, y: size.height / 4)
///     context.fill(
///         Path(CGRect(origin: origin, size: halfSize)),
///         with: .color(.blue))
///
/// The mask doesn't clip the rectangle because the mask isn't part of the
/// main context. However, both contexts draw into the same view because
/// you created one context as a copy of the other:
///
/// ![A screenshot of a view that shows the upper left quarter of a green
/// ellipse, overlaid by a blue rectangle centered in the
/// view.](GraphicsContext-3)
///
/// The context has access to an ``EnvironmentValues`` instance called
/// ``environment`` that's initially copied from the environment of its
/// enclosing view. OpenSwiftUI uses environment values --- like the display
/// resolution and color scheme --- to resolve types like ``Image`` and
/// ``Color`` that appear in the context. You can also access values stored
/// in the environment for your own purposes.
@available(OpenSwiftUI_v3_0, *)
@frozen
public struct GraphicsContext {
    // MARK: - GraphicsContext.Storage

    @usableFromInline
    final class Storage {
        // MARK: - GraphicsContext.Storage.Shared

        fileprivate final class Shared {
            let list: ORBDisplayList
            var symbols: GraphicsContextSymbols?
            let shape = ORBShape()
            let fill = ORBFill()
            let _environment: EnvironmentValues
            let colorSpace: ORBColor.ColorSpace

            @IndirectOptional var textProperties: TextLayoutProperties?
            func textProperties(in environment: EnvironmentValues) -> TextLayoutProperties {
                if let properties = textProperties {
                    return properties
                } else {
                    let properties = TextLayoutProperties(environment)
                    _textProperties = .some(properties)
                    return properties
                }
            }

            var _resolvedForeground: GraphicsContext.ResolvedShading?
            func resolvedForeground(in environment: EnvironmentValues?) -> GraphicsContext.ResolvedShading {
                if environment == nil, let _resolvedForeground {
                    return _resolvedForeground
                }
                var shape = _ShapeStyle_Shape(
                    operation: .resolveStyle(name: .foreground, levels: 0..<1),
                    environment: environment ?? _environment
                )
                ForegroundStyle()._apply(to: &shape)
                let shading = GraphicsContext.ResolvedShading(shape.stylePack[.foreground, 0])
                if environment == nil {
                    _resolvedForeground = shading
                }
                return shading
            }

            var _foregroundIsMultiLevel: Bool?

            var _sharedPredicate: ORBDisplayListPredicate?
            var sharedPredicate: ORBDisplayListPredicate {
                if let _sharedPredicate {
                    _sharedPredicate.removeAll()
                    _sharedPredicate.invertsResult = false
                    return _sharedPredicate
                } else {
                    let predicate = ORBDisplayListPredicate()
                    _sharedPredicate = predicate
                    return predicate
                }
            }

            var _sharedTransform: ORBDisplayListTransform?
            var sharedTransform: ORBDisplayListTransform {
                if let _sharedTransform {
                    _sharedTransform.removeAll()
                    return _sharedTransform
                } else {
                    let transform = ORBDisplayListTransform()
                    _sharedTransform = transform
                    return transform
                }
            }

            var _fillStyle: AnyShapeStyleBox?

            static let _textDrawingContext = TextDrawingContext()

            init(list: ORBDisplayList, environment: EnvironmentValues) {
                self.list = list
                _environment = environment
                colorSpace = list.defaultColorSpace
            }
        }

        fileprivate let shared: Shared
        fileprivate let state: ORBDrawingState
        fileprivate var environmentOverride: EnvironmentValues?
        fileprivate var opacity: Float = 1
        fileprivate var blendMode: ORBBlendMode = .normal
        fileprivate var shapeDistance: CGFloat = .nan
        private let ownsState: Bool

        fileprivate init(list: ORBDisplayList, environment: EnvironmentValues) {
            shared = Shared(list: list, environment: environment)
            state = list.state
            ownsState = false
        }

        fileprivate init(drawingState: ORBDrawingState, environment: EnvironmentValues) {
            shared = Shared(list: drawingState.displayList, environment: environment)
            state = drawingState
            ownsState = false
        }

        fileprivate init(_ source: Storage, state: ORBDrawingState, ownsState: Bool, resetBlending: Bool) {
            if source.shared.colorSpace == state.defaultColorSpace {
                shared = source.shared
            } else {
                shared = Shared(
                    list: state.displayList,
                    environment: source.environmentOverride ?? source.shared._environment
                )
            }
            self.state = state
            self.ownsState = ownsState
            if !resetBlending {
                opacity = source.opacity
                blendMode = source.blendMode
            }
        }

        deinit {
            if ownsState {
                state.destroy()
            }
        }

        var colorSpace: ORBColor.ColorSpace {
            shared.colorSpace
        }

        var effectiveEnvironment: EnvironmentValues {
            environmentOverride ?? shared._environment
        }
    }

    var storage: Storage

    init(storage: Storage) {
        self.storage = storage
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public init(displayList: ORBDisplayList, environment: EnvironmentValues) {
        storage = Storage(list: displayList, environment: environment)
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public init(drawingState: ORBDrawingState, environment: EnvironmentValues) {
        storage = Storage(drawingState: drawingState, environment: environment)
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public var displayList: ORBDisplayList {
        storage.shared.list
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public var drawingState: ORBDrawingState {
        mutating get {
            makeUnique()
            return storage.state
        }
    }

    @inline(__always)
    private mutating func makeUnique() {
        guard !isKnownUniquelyReferenced(&storage) else {
            return
        }
        storage = Storage(storage, state: storage.state.copy(), ownsState: true, resetBlending: false)
    }

    // MARK: - GraphicsContext.BlendMode

    /// The ways that a graphics context combines new content with background
    /// content.
    ///
    /// Use one of these values to set the
    /// ``GraphicsContext/blendMode-swift.property`` property of a
    /// ``GraphicsContext``. The value that you set affects how content
    /// that you draw replaces or combines with content that you
    /// previously drew into the context.
    ///
    @frozen
    public struct BlendMode: RawRepresentable, Equatable {
        public let rawValue: Int32

        @inlinable
        public init(rawValue: Int32) { self.rawValue = rawValue }

        /// A mode that paints source image samples over the background image
        /// samples.
        ///
        /// This is the default blend mode.
        @inlinable
        public static var normal: BlendMode {
            self.init(rawValue: CGBlendMode.normal.rawValue)
        }

        /// A mode that multiplies the source image samples with the background
        /// image samples.
        ///
        /// Drawing in this mode results in colors that are at least as
        /// dark as either of the two contributing sample colors.
        @inlinable
        public static var multiply: BlendMode {
            self.init(rawValue: CGBlendMode.multiply.rawValue)
        }

        /// A mode that multiplies the inverse of the source image samples with
        /// the inverse of the background image samples.
        ///
        /// Drawing in this mode results in colors that are at least as light
        /// as either of the two contributing sample colors.
        @inlinable
        public static var screen: BlendMode {
            self.init(rawValue: CGBlendMode.screen.rawValue)
        }

        /// A mode that either multiplies or screens the source image samples
        /// with the background image samples, depending on the background
        /// color.
        ///
        /// Drawing in this mode overlays the existing image samples
        /// while preserving the highlights and shadows of the
        /// background. The background color mixes with the source
        /// image to reflect the lightness or darkness of the
        /// background.
        @inlinable
        public static var overlay: BlendMode {
            self.init(rawValue: CGBlendMode.overlay.rawValue)
        }

        /// A mode that creates composite image samples by choosing the darker
        /// samples from either the source image or the background.
        ///
        /// When you draw in this mode, source image samples that are darker
        /// than the background replace the background.
        /// Otherwise, the background image samples remain unchanged.
        @inlinable
        public static var darken: BlendMode {
            self.init(rawValue: CGBlendMode.darken.rawValue)
        }

        /// A mode that creates composite image samples by choosing the lighter
        /// samples from either the source image or the background.
        ///
        /// When you draw in this mode, source image samples that are lighter
        /// than the background replace the background.
        /// Otherwise, the background image samples remain unchanged.
        @inlinable
        public static var lighten: BlendMode {
            self.init(rawValue: CGBlendMode.lighten.rawValue)
        }

        /// A mode that brightens the background image samples to reflect the
        /// source image samples.
        ///
        /// Source image sample values that
        /// specify black do not produce a change.
        @inlinable
        public static var colorDodge: BlendMode {
            self.init(rawValue: CGBlendMode.colorDodge.rawValue)
        }

        /// A mode that darkens background image samples to reflect the source
        /// image samples.
        ///
        /// Source image sample values that specify
        /// white do not produce a change.
        @inlinable
        public static var colorBurn: BlendMode {
            self.init(rawValue: CGBlendMode.colorBurn.rawValue)
        }

        /// A mode that either darkens or lightens colors, depending on the
        /// source image sample color.
        ///
        /// If the source image sample color is
        /// lighter than 50% gray, the background is lightened, similar
        /// to dodging. If the source image sample color is darker than
        /// 50% gray, the background is darkened, similar to burning.
        /// If the source image sample color is equal to 50% gray, the
        /// background is not changed. Image samples that are equal to
        /// pure black or pure white produce darker or lighter areas,
        /// but do not result in pure black or white. The overall
        /// effect is similar to what you'd achieve by shining a
        /// diffuse spotlight on the source image. Use this to add
        /// highlights to a scene.
        @inlinable
        public static var softLight: BlendMode {
            self.init(rawValue: CGBlendMode.softLight.rawValue)
        }

        /// A mode that either multiplies or screens colors, depending on the
        /// source image sample color.
        ///
        /// If the source image sample color
        /// is lighter than 50% gray, the background is lightened,
        /// similar to screening. If the source image sample color is
        /// darker than 50% gray, the background is darkened, similar
        /// to multiplying. If the source image sample color is equal
        /// to 50% gray, the source image is not changed. Image samples
        /// that are equal to pure black or pure white result in pure
        /// black or white. The overall effect is similar to what you'd
        /// achieve by shining a harsh spotlight on the source image.
        /// Use this to add highlights to a scene.
        @inlinable
        public static var hardLight: BlendMode {
            self.init(rawValue: CGBlendMode.hardLight.rawValue)
        }

        /// A mode that subtracts the brighter of the source image sample color
        /// or the background image sample color from the other.
        ///
        /// Source image sample values that are black produce no change; white
        /// inverts the background color values.
        @inlinable
        public static var difference: BlendMode {
            self.init(rawValue: CGBlendMode.difference.rawValue)
        }

        /// A mode that produces an effect similar to that produced by the
        /// difference blend mode, but with lower contrast.
        ///
        /// Source image sample values that are black don't produce a change;
        /// white inverts the background color values.
        @inlinable
        public static var exclusion: BlendMode {
            self.init(rawValue: CGBlendMode.exclusion.rawValue)
        }

        /// A mode that uses the luminance and saturation values of the
        /// background with the hue of the source image.
        @inlinable
        public static var hue: BlendMode {
            self.init(rawValue: CGBlendMode.hue.rawValue)
        }

        /// A mode that uses the luminance and hue values of the background with
        /// the saturation of the source image.
        ///
        /// Areas of the background that have no saturation --- namely,
        /// pure gray areas --- don't produce a change.
        @inlinable
        public static var saturation: BlendMode {
            self.init(rawValue: CGBlendMode.saturation.rawValue)
        }

        /// A mode that uses the luminance values of the background with the hue
        /// and saturation values of the source image.
        ///
        /// This mode preserves the gray levels in the image. You can use this
        /// mode to color monochrome images or to tint color images.
        @inlinable
        public static var color: BlendMode {
            self.init(rawValue: CGBlendMode.color.rawValue)
        }

        /// A mode that uses the hue and saturation of the background with the
        /// luminance of the source image.
        ///
        /// This mode creates an effect that is inverse to the effect created
        /// by the ``color`` mode.
        @inlinable
        public static var luminosity: BlendMode {
            self.init(rawValue: CGBlendMode.luminosity.rawValue)
        }

        /// A mode that clears any pixels that the source image overwrites.
        ///
        /// With this mode, you can use the source image like an eraser.
        ///
        /// This mode implements the equation `R = 0` where
        /// `R` is the composite image.
        @inlinable
        public static var clear: BlendMode {
            self.init(rawValue: CGBlendMode.clear.rawValue)
        }

        /// A mode that replaces background image samples with source image
        /// samples.
        ///
        /// Unlike the ``normal`` mode, the source image completely replaces
        /// the background, so that even transparent pixels in the source image
        /// replace opaque pixels in the background, rather than letting the
        /// background show through.
        ///
        /// This mode implements the equation `R = S` where
        /// * `R` is the composite image.
        /// * `S` is the source image.
        @inlinable
        public static var copy: BlendMode {
            self.init(rawValue: CGBlendMode.copy.rawValue)
        }

        /// A mode that you use to paint the source image, including
        /// its transparency, onto the opaque parts of the background.
        ///
        /// This mode implements the equation `R = S*Da` where
        /// * `R` is the composite image.
        /// * `S` is the source image.
        /// * `Da` is the source background's alpha value.
        @inlinable
        public static var sourceIn: BlendMode {
            self.init(rawValue: CGBlendMode.sourceIn.rawValue)
        }

        /// A mode that you use to paint the source image onto the
        /// transparent parts of the background, while erasing the background.
        ///
        /// This mode implements the equation `R = S*(1 - Da)` where
        /// * `R` is the composite image.
        /// * `S` is the source image.
        /// * `Da` is the source background's alpha value.
        @inlinable
        public static var sourceOut: BlendMode {
            self.init(rawValue: CGBlendMode.sourceOut.rawValue)
        }

        /// A mode that you use to paint the opaque parts of the
        /// source image onto the opaque parts of the background.
        ///
        /// This mode implements the equation `R = S*Da + D*(1 - Sa)` where
        /// * `R` is the composite image.
        /// * `S` is the source image.
        /// * `D` is the background.
        /// * `Sa` is the source image's alpha value.
        /// * `Da` is the source background's alpha value.
        @inlinable
        public static var sourceAtop: BlendMode {
            self.init(rawValue: CGBlendMode.sourceAtop.rawValue)
        }

        /// A mode that you use to paint the source image under
        /// the background.
        ///
        /// This mode implements the equation `R = S*(1 - Da) + D` where
        /// * `R` is the composite image.
        /// * `S` is the source image.
        /// * `D` is the background.
        /// * `Da` is the source background's alpha value.
        @inlinable
        public static var destinationOver: BlendMode {
            self.init(rawValue: CGBlendMode.destinationOver.rawValue)
        }

        /// A mode that you use to erase any of the background that
        /// isn't covered by opaque source pixels.
        ///
        /// This mode implements the equation `R = D*Sa` where
        /// * `R` is the composite image.
        /// * `S` is the source image.
        /// * `Da` is the source background's alpha value.
        @inlinable
        public static var destinationIn: BlendMode {
            self.init(rawValue: CGBlendMode.destinationIn.rawValue)
        }

        /// A mode that you use to erase any of the background that
        /// is covered by opaque source pixels.
        ///
        /// This mode implements the equation `R = D*(1 - Sa)` where
        /// * `R` is the composite image.
        /// * `D` is the background.
        /// * `Sa` is the source image's alpha value.
        @inlinable
        public static var destinationOut: BlendMode {
            self.init(rawValue: CGBlendMode.destinationOut.rawValue)
        }

        /// A mode that you use to paint the source image under
        /// the background, while erasing any of the background not matched
        /// by opaque pixels from the source image.
        ///
        /// This mode implements the equation `R = S*(1 - Da) + D*Sa` where
        /// * `R` is the composite image.
        /// * `S` is the source image.
        /// * `D` is the background.
        /// * `Sa` is the source image's alpha value.
        /// * `Da` is the source background's alpha value.
        @inlinable
        public static var destinationAtop: BlendMode {
            self.init(rawValue: CGBlendMode.destinationAtop.rawValue)
        }

        /// A mode that you use to clear pixels where both the source and
        /// background images are opaque.
        ///
        /// This mode implements the equation `R = S*(1 - Da) + D*(1 - Sa)` where
        /// * `R` is the composite image.
        /// * `S` is the source image.
        /// * `D` is the background.
        /// * `Sa` is the source image's alpha value.
        /// * `Da` is the source background's alpha value.
        ///
        /// This XOR mode is only nominally related to the classical bitmap
        /// XOR operation, which OpenSwiftUI doesn't support.
        @inlinable
        public static var xor: BlendMode {
            self.init(rawValue: CGBlendMode.xor.rawValue)
        }

        /// A mode that adds the inverse of the color components of the source
        /// and background images, and then inverts the result, producing
        /// a darkened composite.
        ///
        /// This mode implements the equation `R = MAX(0, 1 - ((1 - D) + (1 - S)))` where
        /// * `R` is the composite image.
        /// * `S` is the source image.
        /// * `D` is the background.
        @inlinable
        public static var plusDarker: BlendMode {
            self.init(rawValue: CGBlendMode.plusDarker.rawValue)
        }

        /// A mode that adds the components of the source and background images,
        /// resulting in a lightened composite.
        ///
        /// This mode implements the equation `R = MIN(1, S + D)` where
        /// * `R` is the composite image.
        /// * `S` is the source image.
        /// * `D` is the background.
        @inlinable
        public static var plusLighter: BlendMode {
            self.init(rawValue: CGBlendMode.plusLighter.rawValue)
        }
    }

    /// The opacity of drawing operations in the context.
    ///
    /// Set this value to affect the opacity of content that you subsequently
    /// draw into the context. Changing this value has no impact on the
    /// content you previously drew into the context.
    public var opacity: Double {
        get { Double(storage.opacity) }
        set {
            let opacity = Float(newValue)
            guard storage.opacity != opacity else {
                return
            }
            makeUnique()
            storage.opacity = opacity
        }
    }

    /// The blend mode used by drawing operations in the context.
    ///
    /// Set this value to affect how any content that you subsequently draw
    /// into the context blends with content that's already in the context.
    /// Use one of the ``GraphicsContext/BlendMode-swift.struct`` values.
    public var blendMode: BlendMode {
        get { BlendMode(rawValue: storage.blendMode.rawValue) }
        set {
            let mode = ORBBlendMode(newValue)
            guard storage.blendMode != mode else {
                return
            }
            makeUnique()
            storage.blendMode = mode
        }
    }

    // MARK: - GraphicsContext._ShapeRenderingMode

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public struct _ShapeRenderingMode: Hashable {
        var mode: ORBShapeRenderingMode
        var argument: CGFloat

        @_spi(Private)
        public static var `default`: _ShapeRenderingMode {
            _ShapeRenderingMode(mode: .antialiased, argument: 0)
        }

        @_spi(Private)
        public static func innerDistance(_ distance: CGFloat) -> _ShapeRenderingMode {
            _ShapeRenderingMode(mode: .innerDistance, argument: distance)
        }

        @_spi(Private)
        public static func outerDistance(_ distance: CGFloat) -> _ShapeRenderingMode {
            _ShapeRenderingMode(mode: .outerDistance, argument: distance)
        }
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public var _shapeRenderingMode: _ShapeRenderingMode {
        get {
            let distance = storage.shapeDistance
            if distance.isNaN {
                return .default
            } else if distance.sign == .minus {
                return .outerDistance(abs(distance))
            } else {
                return .innerDistance(abs(distance))
            }
        }
        set {
            let distance: CGFloat
            switch newValue.mode {
            case .innerDistance:
                distance = newValue.argument <= 0 ? 0 : newValue.argument
            case .outerDistance:
                distance = newValue.argument <= 0 ? -0.0 : -newValue.argument
            default:
                distance = .nan
            }
            guard storage.shapeDistance != distance else {
                return
            }
            makeUnique()
            storage.shapeDistance = distance
        }
    }

    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    public var identifier: UInt32 {
        get { storage.state.identifier }
        set {
            makeUnique()
            storage.state.setIdentifier(newValue, namespace: nil)
        }
    }

    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    public var namespace: UUID {
        UUID(uuid: storage.state.identifierNamespace.bytes)
    }

    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    public mutating func setIdentifier(_ identifier: UInt32, in uuid: UUID) {
        let ns = ORBUUID(bytes: uuid.uuid)
        makeUnique()
        storage.state.setIdentifier(identifier, in: ns)
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public mutating func setTransition(_ transition: ContentTransition?) {
        makeUnique()
        if let transition {
            storage.state.setTransition(transition.rbTransition)
            if case let .named(named) = transition.storage,
               case let .numericText(config) = named.name,
               case let .automatic(value) = config.direction {
                storage.state.setAttribute(value, forKey: 0)
            }
        } else {
            storage.state.setTransition(.default)
        }
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public mutating func addAnimation(_ animation: Animation?, id: UUID) {
        _addAnimation(animation, id: ORBUUID(bytes: id.uuid))
    }

    mutating func _addAnimation(_ animation: Animation?, id: ORBUUID) {
        makeUnique()
        storage.state.addAnimation(animation?.rbAnimation, id: id)
    }

    /// The environment associated with the graphics context.
    ///
    /// OpenSwiftUI initially sets this to the environment of the context's
    /// enclosing view. The context uses values like display
    /// resolution and the color scheme from the environment to resolve types
    /// like ``Image`` and ``Color``. You can also access values stored in the
    /// environment for your own purposes.
    public package(set) var environment: EnvironmentValues {
        get { storage.effectiveEnvironment }
        set { storage.environmentOverride = newValue }
    }

    /// The current transform matrix, defining user space coordinates.
    ///
    /// Modify this matrix to transform content that you subsequently
    /// draw into the context. Changes that you make don't affect
    /// existing content.
    public var transform: CGAffineTransform {
        get { storage.state.ctm }
        set {
            guard transform != newValue else {
                return
            }
            makeUnique()
            storage.state.ctm = newValue
        }
    }

    var userToDeviceScale: CGFloat {
        transform.scale * storage.state.displayList.deviceScale
    }

    /// Scales subsequent drawing operations by an amount in each dimension.
    ///
    /// Calling this method is equivalent to updating the context's
    /// ``transform`` directly using the given scale factors:
    ///
    ///     transform = transform.scaledBy(x: x, y: y)
    ///
    /// - Parameters:
    ///   - x: The amount to scale in the horizontal direction.
    ///   - y: The amount to scale in the vertical direction.
    public mutating func scaleBy(x: CGFloat, y: CGFloat) {
        guard x != 1 || y != 1 else {
            return
        }
        makeUnique()
        storage.state.scale(x: x, y: y)
    }

    /// Moves subsequent drawing operations by an amount in each dimension.
    ///
    /// Calling this method is equivalent to updating the context's
    /// ``transform`` directly using the given translation amount:
    ///
    ///     transform = transform.translatedBy(x: x, y: y)
    ///
    /// - Parameters:
    ///   - x: The amount to move in the horizontal direction.
    ///   - y: The amount to move in the vertical direction.
    public mutating func translateBy(x: CGFloat, y: CGFloat) {
        guard x != 0 || y != 0 else {
            return
        }
        makeUnique()
        storage.state.translate(x: x, y: y)
    }

    /// Rotates subsequent drawing operations by an angle.
    ///
    /// Calling this method is equivalent to updating the context's
    /// ``transform`` directly using the `angle` parameter:
    ///
    ///     transform = transform.rotated(by: angle.radians)
    ///
    /// - Parameters:
    ///   - angle: The amount to rotate.
    public mutating func rotate(by angle: Angle) {
        guard angle.radians != 0 else {
            return
        }
        makeUnique()
        storage.state.rotate(by: angle.radians)
    }

    /// Appends the given transform to the context's existing transform.
    ///
    /// Calling this method is equivalent to updating the context's
    /// ``transform`` directly using the `matrix` parameter:
    ///
    ///     transform = matrix.concatenating(transform)
    ///
    /// - Parameter matrix: A transform to append to the existing transform.
    public mutating func concatenate(_ matrix: CGAffineTransform) {
        guard !matrix.isIdentity else {
            return
        }
        makeUnique()
        storage.state.concatenate(matrix)
    }

    // MARK: - GraphicsContext.ClipOptions

    /// Options that affect the use of clip shapes.
    ///
    /// Use these options to affect how OpenSwiftUI interprets a clip shape
    /// when you call ``clip(to:style:options:)`` to add a path to the array of
    /// clip shapes, or when you call ``clipToLayer(opacity:options:content:)``
    /// to add a clipping layer.
    @frozen
    public struct ClipOptions: OptionSet {
        public let rawValue: UInt32

        @inlinable
        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        /// An option to invert the shape or layer alpha as the clip mask.
        ///
        /// When you use this option, OpenSwiftUI uses `1 - alpha` instead of
        /// `alpha` for the given clip shape.
        @inlinable
        public static var inverse: ClipOptions { Self(rawValue: 1 << 0) }
    }

    /// The bounding rectangle of the intersection of all current clip
    /// shapes in the current user space.
    public var clipBoundingRect: CGRect {
        storage.state.clipBoundingBox
    }

    /// Adds a path to the context's array of clip shapes.
    ///
    /// Call this method to add a shape to the array of clip shapes that
    /// the context uses to define a clipping mask. Shapes that you add
    /// affect only subsequent drawing operations.
    ///
    /// - Parameters:
    ///   - path: A ``Path`` that defines the shape of the clipping mask.
    ///   - style: A ``FillStyle`` that defines how to rasterize the shape.
    ///   - options: Clip options that tell OpenSwiftUI how to interpret the `path`
    ///     as a clip shape. For example, you can invert the clip
    ///     shape by setting the ``ClipOptions/inverse`` option.
    public mutating func clip(
        to path: Path,
        style: FillStyle = FillStyle(),
        options: ClipOptions = ClipOptions()
    ) {
        clip(to: path, opacity: 1, style: .fill(style), options: options)
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public mutating func clip(
        to path: Path,
        opacity: Double = 1,
        style: FillStyle = FillStyle(),
        options: ClipOptions = ClipOptions()
    ) {
        clip(to: path, opacity: opacity, style: .fill(style), options: options)
    }

    mutating func clip(
        to path: Path,
        opacity: Double,
        style: PathDrawingStyle,
        options: ClipOptions
    ) {
        makeUnique()
        switch style {
        case let .fill(fill):
            storage.shared.shape.setPath(path, style: fill, shapeDistance: storage.shapeDistance)
        case let .stroke(stroke):
            storage.shared.shape.setStrokedPath(path, style: stroke)
        }
        storage.state.clip(
            shape: storage.shared.shape,
            alpha: Float(opacity),
            // FIXME: Add a enum for mode
            mode: options.contains(.inverse) ? 1 : 0
        )
    }

    /// Adds a clip shape that you define in a new layer to the context's array
    /// of clip shapes.
    ///
    /// Call this method to add a shape to the array of clip shapes that
    /// the context uses to define a clipping mask. Shapes that you add
    /// affect only subsequent drawing operations.
    ///
    /// - Parameters:
    ///   - opacity: A value that OpenSwiftUI uses to multiply the alpha channel of
    ///     the rasterized layer that you define in the `content` closure. The
    ///     alpha values that result define the clip shape.
    ///   - options: A set of options that tell OpenSwiftUI how to interpret the
    ///     clip shape. For example, you can invert the clip
    ///     shape by setting the ``ClipOptions/inverse`` option.
    ///   - content: A closure that receives as input a new ``GraphicsContext``,
    ///     which represents a new transparency layer. The alpha channel of
    ///     content that you draw into this context, multiplied by the `opacity`
    ///     parameter, defines the clip shape.
    public mutating func clipToLayer(
        opacity: Double = 1,
        options: ClipOptions = ClipOptions(),
        content: (inout GraphicsContext) throws -> Void
    ) rethrows {
        makeUnique()
        let state = storage.state.beginLayer(flags: [])
        let layerStorage = Storage(storage, state: state, ownsState: false, resetBlending: true)
        defer {
            storage.state.clip(
                layer: layerStorage.state,
                alpha: Float(opacity),
                mode: options.contains(.inverse) ? 1 : 0
            )
        }
        var layer = GraphicsContext(storage: layerStorage)
        try content(&layer)
    }

    // TODO

    // MARK: - GraphicsContext.Shading [WIP]

    public struct Shading: Sendable {
        package enum Storage: Sendable {
            case backdrop(Color.Resolved)
            case color(Color)
            case sRGBColor(ORBColor)
            case shader(Shader, CGRect)
            case foreground
            case style(AnyShapeStyle)
            case gradient(EitherGradient, geometry: GradientGeometry, options: GradientOptions)
            case meshGradient(MeshGradient)
            case tiledImage(Image, origin: CGPoint = .zero, sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), scale: CGFloat = 1)
            case levels([Shading])
            indirect case resolved(ResolvedShading)
        }

        package var storage: Storage

        package init(storage: Storage) {
            self.storage = storage
        }

        @available(OpenSwiftUI_v5_0, *)
        @available(watchOS, unavailable) // @_spi_available(watchOS, introduced: 10.0)
        public static func shader(_ shader: Shader, bounds: CGRect = .zero) -> Shading {
            Shading(storage: .shader(shader, bounds))
        }

        // TODO

        /// Creates a shading that fills with a mesh gradient.
        ///
        /// - Parameter mesh: The mesh gradient that supplies the fill colors.
        @available(OpenSwiftUI_v6_0, *)
        public static func meshGradient(_ mesh: MeshGradient) -> Shading {
            Shading(storage: .meshGradient(mesh))
        }

        public static func linearGradient(
            _ gradient: Gradient,
            startPoint: CGPoint,
            endPoint: CGPoint,
            options: GradientOptions = GradientOptions()
        ) -> Shading {
            Shading(storage: .gradient(
                .gradient(gradient),
                geometry: .axial(startPoint, endPoint),
                options: options
            ))
        }

        public static func radialGradient(
            _ gradient: Gradient,
            center: CGPoint,
            startRadius: CGFloat,
            endRadius: CGFloat,
            options: GradientOptions = GradientOptions()
        ) -> Shading {
            Shading(storage: .gradient(
                .gradient(gradient),
                geometry: .radial(center, startRadius, endRadius),
                options: options
            ))
        }

        public static func conicGradient(
            _ gradient: Gradient,
            center: CGPoint,
            angle: Angle = .zero,
            options: GradientOptions = GradientOptions()
        ) -> Shading {
            Shading(storage: .gradient(
                .gradient(gradient),
                geometry: .conic(center, angle),
                options: options
            ))
        }

        package static func angularGradient(
            _ gradient: Gradient,
            center: CGPoint,
            startAngle: Angle,
            endAngle: Angle,
            options: GradientOptions = GradientOptions()
        ) -> Shading {
            Shading(storage: .gradient(
                .gradient(gradient),
                geometry: .angular(center, startAngle, endAngle),
                options: options
            ))
        }

        @_spi(Private)
        @available(OpenSwiftUI_v6_0, *)
        public static func linearGradient(
            _ gradient: AnyGradient,
            startPoint: CGPoint,
            endPoint: CGPoint,
            options: GradientOptions = GradientOptions()
        ) -> Shading {
            Shading(storage: .gradient(
                .anyGradient(gradient),
                geometry: .axial(startPoint, endPoint),
                options: options
            ))
        }

        @_spi(Private)
        @available(OpenSwiftUI_v6_0, *)
        public static func radialGradient(
            _ gradient: AnyGradient,
            center: CGPoint,
            startRadius: CGFloat,
            endRadius: CGFloat,
            options: GradientOptions = GradientOptions()
        ) -> Shading {
            Shading(storage: .gradient(
                .anyGradient(gradient),
                geometry: .radial(center, startRadius, endRadius),
                options: options
            ))
        }

        @_spi(Private)
        @available(OpenSwiftUI_v6_0, *)
        public static func radialGradient(
            _ gradient: AnyGradient,
            startCenter: CGPoint,
            startRadius: CGFloat,
            endCenter: CGPoint,
            endRadius: CGFloat,
            options: GradientOptions = GradientOptions()
        ) -> Shading {
            Shading(storage: .gradient(
                .anyGradient(gradient),
                geometry: .radial2(startCenter, startRadius, endCenter, endRadius),
                options: options
            ))
        }

        @_spi(Private)
        @available(OpenSwiftUI_v6_0, *)
        public static func conicGradient(
            _ gradient: AnyGradient,
            center: CGPoint,
            angle: Angle = .zero,
            options: GradientOptions = GradientOptions()
        ) -> Shading {
            Shading(storage: .gradient(
                .anyGradient(gradient),
                geometry: .conic(center, angle),
                options: options
            ))
        }

        package static func angularGradient(
            _ gradient: AnyGradient,
            center: CGPoint,
            startAngle: Angle,
            endAngle: Angle,
            options: GradientOptions = GradientOptions()
        ) -> Shading {
            Shading(storage: .gradient(
                .anyGradient(gradient),
                geometry: .angular(center, startAngle, endAngle),
                options: options
            ))
        }

        public static func tiledImage(
            _ image: Image,
            origin: CGPoint = .zero,
            sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1),
            scale: CGFloat = 1
        ) -> Shading {
            Shading(storage: .tiledImage(
                image,
                origin: origin,
                sourceRect: sourceRect,
                scale: scale
            ))
        }
    }

    // MARK: - GraphicsContext.GradientGeometry

    package enum GradientGeometry {
        case axial(CGPoint, CGPoint)
        case radial(CGPoint, CGFloat, CGFloat)
        case radial2(CGPoint, CGFloat, CGPoint, CGFloat)
        case elliptical(CGRect, CGFloat, CGFloat)
        case conic(CGPoint, Angle)
        case angular(CGPoint, Angle, Angle)
    }

    // MARK: - GraphicsContext.ResolvedShading

    package enum ResolvedShading: Sendable {
        case backdrop(Color.Resolved)
        case color(Color.Resolved)
        case sRGBColor(ORBColor)
        case shader(Shader.ResolvedShader, CGRect)
        case style(_ShapeStyle_Pack.Style)
        case gradient(ResolvedGradient, GradientGeometry, _: GradientOptions = .init())
        case meshGradient(MeshGradient._Paint, CGRect)
        case tiledImage(GraphicsImage, origin: CGPoint = .zero, sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), scale: CGFloat = 1)
        case levels([GraphicsContext.ResolvedShading])
    }

    // MARK: - GraphicsContext.GradientOptions

    /// Options that control how a gradient extends and interpolates colors.
    @frozen
    public struct GradientOptions: OptionSet {
        public let rawValue: UInt32

        @inlinable
        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        /// Repeats the gradient beyond its nominal range.
        @inlinable
        public static var `repeat`: GradientOptions { Self(rawValue: 1 << 0) }

        /// Mirrors alternating repetitions of the gradient.
        @inlinable
        public static var mirror: GradientOptions { Self(rawValue: 1 << 1) }

        /// Interpolates gradient colors in linear color space.
        @inlinable
        public static var linearColor: GradientOptions { Self(rawValue: 1 << 2) }
    }
}

extension GraphicsContext {
    #if OPENSWIFTUI_SWIFTUI_RENDERER
    @_silgen_name("OpenSwiftUITestStub_GraphicsContextDrawImageInRectStyleShading")
    private func swiftUI_draw(
        _ image: GraphicsImage,
        in rect: CGRect,
        style: FillStyle,
        shading: Shading?
    )
    #endif

    package func draw(
        _ image: GraphicsImage,
        in rect: CGRect,
        style: FillStyle,
        shading: Shading?
    ) {
        #if OPENSWIFTUI_SWIFTUI_RENDERER
        swiftUI_draw(image, in: rect, style: style, shading: shading)
        #else
        _openSwiftUIUnimplementedWarning()
        #endif
    }

    #if OPENSWIFTUI_SWIFTUI_RENDERER
    @_silgen_name("OpenSwiftUITestStub_GraphicsContextDrawPathWithShadingAndStyle")
    private func swiftUI_draw(_ path: Path, with shading: GraphicsContext.ResolvedShading, style: PathDrawingStyle)
    #endif

    package func draw(_ path: Path, with shading: GraphicsContext.ResolvedShading, style: PathDrawingStyle) {
        #if OPENSWIFTUI_SWIFTUI_RENDERER
        swiftUI_draw(path, with: shading, style: style)
        #else
        _openSwiftUIUnimplementedWarning()
        #endif
    }

    package func renderMissingPlatformView(size: CGSize) {
        _openSwiftUIUnimplementedWarning()
    }

    // MARK: - Drawing State [WIP]

    package func draw(_ path: Path, with shading: Shading, style: PathDrawingStyle) {
        _openSwiftUIUnimplementedFailure()
    }

    package mutating func addFilter(_ filter: GraphicsFilter, in bounds: CGRect) {
        _openSwiftUIUnimplementedFailure()
    }

    // FIXME
    struct ORBLayerFlags: OptionSet {
        let rawValue: UInt32

        init(rawValue: UInt32) {
            self.rawValue = rawValue
        }
    }

    func drawLayer(
        flags: ORBLayerFlags,
        content: (inout GraphicsContext) throws -> Void
    ) rethrows {
        _openSwiftUIUnimplementedFailure()
    }

    package mutating func translateBy(x: CGFloat, y: CGFloat) {
        guard x != 0 || y != 0 else { return }
        _openSwiftUIUnimplementedFailure()
    }

    // FIXME
    static func renderingTo(
        cgContext: CGContext,
        environment: EnvironmentValues,
        deviceScale: CGFloat?,
        content: (inout GraphicsContext) -> ()
    ) {
        _openSwiftUIUnimplementedFailure()
    }
}


// MARK: - GraphicsContext.ResolvedShading

extension GraphicsContext.ResolvedShading {
    fileprivate init(_ style: _ShapeStyle_Pack.Style) {
        if let color = style.color {
            self = .color(color.multiplyingOpacity(by: style.opacity))
        } else {
            self = .style(style)
        }
    }
}

// MARK: - GraphicsImage + Extension

extension GraphicsImage {
    package func withRBImage(image imageBody: (ORBImage) -> Void, color colorBody: (Color.Resolved) -> Void) {
        switch contents {
        case let .cgImage(bitmap):
            imageBody(ORBImage(bitmap))
        case let .ioSurface(surface):
            imageBody(ORBImage(surface: surface))
        case let .color(color):
            colorBody(maskColor?.multiplyingOpacity(by: color.opacity) ?? color)
        case .none:
            colorBody(.clear)
        default:
            if let bitmap = render(at: size) {
                imageBody(ORBImage(bitmap))
            } else {
                colorBody(.clear)
            }
        }
    }
}

// MARK: - ORBDrawingState + Extension

extension ORBDrawingState {
    fileprivate func addProjectionTransform(_ m: ProjectionTransform) {
        withUnsafePointer(to: (
            Float(m.m11), Float(m.m12), Float(m.m13),
            Float(m.m21), Float(m.m22), Float(m.m23),
            Float(m.m31), Float(m.m32), Float(m.m33)
        )) { pointer in
            pointer.withMemoryRebound(to: Float.self, capacity: 9) { pointer in
                addProjection(pointer)
            }
        }
    }
}

// MARK: - ORBShape + Extension

extension ORBShape {
    fileprivate func setRenderingMode(style: FillStyle, shapeDistance: CGFloat) {
        if shapeDistance.isNaN {
            renderingMode = style.isAntialiased ? .antialiased : .noAntialiasing
        } else {
            renderingMode = shapeDistance < 0 ? .outerDistance : .innerDistance
            renderingModeArgument = abs(shapeDistance)
        }
    }

    fileprivate func setPath(_ path: Path, style: FillStyle, shapeDistance: CGFloat) {
        switch path.storage {
        case .empty:
            setEmpty()
        case let .rect(rect):
            setRect(rect)
        case let .ellipse(rect):
            setEllipse(in: rect)
        case let .roundedRect(roundedRect):
            setRoundedRect(
                roundedRect.rect,
                cornerSize: roundedRect.clampedCornerSize,
                cornerStyle: roundedRect.style == .circular ? .circular : .continuous
            )
        default:
            let rbPath = path.retainRBPath()
            defer { rbPath.release() }
            setPath(rbPath, transform: .identity)
            eoFill = style.isEOFilled
        }
        setRenderingMode(style: style, shapeDistance: shapeDistance)
    }

    fileprivate func setStrokedPath(_ path: Path, style: StrokeStyle) {
        if style.dash.isEmpty {
            switch path.storage {
            case .empty:
                setEmpty()
                return
            case let .rect(rect) where style.lineJoin == .miter && style.miterLimit >= 1.4142:
                setStrokedRect(rect, lineWidth: style.lineWidth)
                return
            case let .ellipse(rect) where rect.width == rect.height:
                setStrokedCircle(
                    at: rect.center,
                    radius: rect.width / 2,
                    lineWidth: style.lineWidth
                )
                return
            case let .roundedRect(roundedRect) where roundedRect.isUniform:
                setStrokedRoundedRect(
                    roundedRect.rect,
                    cornerRadius: roundedRect.clampedCornerRadius,
                    cornerStyle: roundedRect.style == .circular ? .circular : .continuous,
                    lineWidth: style.lineWidth
                )
                return
            default:
                break
            }
        }
        let rbPath = path.retainRBPath()
        defer { rbPath.release() }
        setStrokedPath(
            rbPath,
            transform: .identity,
            lineWidth: style.lineWidth,
            lineCap: style.lineCap,
            lineJoin: style.lineJoin,
            miterLimit: style.miterLimit,
            dashPhase: style.dashPhase,
            dashPattern: style.dash,
            dashCount: style.dash.count
        )
    }
}

// MARK: - ORBFill + Extension

extension ORBFill {
    fileprivate func setImage(_ image: GraphicsImage, destRect: CGRect, in colorSpace: ORBColor.ColorSpace) {
        image.withRBImage { bitmap in
            let tint: ORBColor
            let flags: UInt32
            if let maskColor = image.maskColor {
                tint = maskColor.rbColor(in: colorSpace)
                flags = 1
            } else {
                tint = .white
                flags = 0
            }
            let resizing = image.resizingInfo ?? .resizable
            let insets = resizing.capInsets
            let orientation = image.bitmapOrientation
            if !insets.isEmpty {
                let size = image.size
                let xScale = 1 / size.width
                let yScale = 1 / size.height
                var transform = ORBImage.transform(for: CGRect(origin: destRect.origin, size: size))
                transform.apply(orientation)
                set9PartImage(
                    bitmap,
                    transform: transform,
                    destination: CGRect(x: 0, y: 0, width: destRect.width * xScale, height: destRect.height * yScale),
                    insets: .init(
                        top: insets.top * yScale,
                        left: insets.leading * xScale,
                        bottom: insets.bottom * yScale,
                        right: insets.trailing * xScale
                    ),
                    repeats: resizing.mode == .tile,
                    interpolation: ORBInterpolationMode(image.interpolation),
                    tint: tint,
                    flags: flags
                )
            } else if resizing.mode == .tile {
                let source = CGRect(x: 0, y: 0, width: 1, height: 1)
                var transform = ORBImage.tiledTransform(
                    pixelSize: image.pixelSize,
                    scale: image.scale,
                    origin: destRect.origin,
                    source: source
                )
                transform.apply(orientation)
                setTiledImage(
                    bitmap,
                    transform: transform,
                    source: source,
                    interpolation: ORBInterpolationMode(image.interpolation),
                    tint: tint,
                    flags: flags
                )
            } else {
                var transform = ORBImage.transform(for: destRect)
                transform.apply(orientation)
                setImage(
                    bitmap,
                    transform: transform,
                    interpolation: ORBInterpolationMode(image.interpolation),
                    tint: tint,
                    flags: flags
                )
            }
        } color: { color in
            setColor(color.rbColor(in: colorSpace))
        }
    }

    fileprivate func setRepeatedImage(
        _ image: GraphicsImage,
        origin: CGPoint,
        scale: CGFloat,
        sourceRect: CGRect,
        in colorSpace: ORBColor.ColorSpace
    ) {
        image.withRBImage { bitmap in
            var transform = ORBImage.tiledTransform(
                pixelSize: image.pixelSize,
                scale: image.scale / scale,
                origin: origin,
                source: sourceRect
            )
            transform.apply(image.bitmapOrientation)
            let tint: ORBColor
            let flags: UInt32
            if let maskColor = image.maskColor {
                tint = maskColor.rbColor(in: colorSpace)
                flags = 1
            } else {
                tint = .white
                flags = 0
            }
            setTiledImage(
                bitmap,
                transform: transform,
                source: sourceRect,
                interpolation: ORBInterpolationMode(image.interpolation),
                tint: tint,
                flags: flags
            )
        } color: { color in
            setColor(color.rbColor(in: colorSpace))
        }
    }
}

// MARK: - Color.Resolved

extension Color.Resolved {
    func rbColor(in space: ORBColor.ColorSpace) -> ORBColor {
        let color = ORBColor(red: linearRed, green: linearGreen, blue: linearBlue, alpha: opacity)
        return space == .linearSRGB ? color : color.fromLinear()
    }
}
