//
//  GraphicsContext.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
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
                    environment: source.effectiveEnvironment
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
            copyOnWrite()
            return storage.state
        }
    }

    private mutating func copyOnWrite() {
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
            copyOnWrite()
            storage.opacity = opacity
        }
    }

    /// The blend mode used by drawing operations in the context.
    ///
    /// Set this value to affect how any content that you subsequently draw
    /// into the context blends with content that's already in the context.
    /// Use one of the ``GraphicsContext/BlendMode-swift.struct`` values.
    public var blendMode: BlendMode {
        get { BlendMode(storage.blendMode) }
        set {
            let mode = ORBBlendMode(newValue)
            guard storage.blendMode != mode else {
                return
            }
            copyOnWrite()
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
            copyOnWrite()
            storage.shapeDistance = distance
        }
    }

    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    public var identifier: UInt32 {
        get { storage.state.identifier }
        set {
            copyOnWrite()
            storage.state.setIdentifier(newValue, namespace: nil)
        }
    }

    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    public var namespace: UUID {
        UUID(storage.state.identifierNamespace)
    }

    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    public mutating func setIdentifier(_ identifier: UInt32, in uuid: UUID) {
        let ns = ORBUUID(uuid)
        copyOnWrite()
        storage.state.setIdentifier(identifier, in: ns)
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public mutating func setTransition(_ transition: ContentTransition?) {
        copyOnWrite()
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
        _addAnimation(animation, id: ORBUUID(id))
    }

    mutating func _addAnimation(_ animation: Animation?, id: ORBUUID) {
        copyOnWrite()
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
            copyOnWrite()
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
        copyOnWrite()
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
        copyOnWrite()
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
        copyOnWrite()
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
        copyOnWrite()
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
        copyOnWrite()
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
        copyOnWrite()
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

    // MARK: - GraphicsContext.Filter

    /// A type that applies image processing operations to rendered content.
    ///
    /// Create and configure a filter that produces an image processing effect,
    /// like adding a drop shadow or a blur effect, by calling one of the
    /// factory methods defined by the `Filter` structure. Call the
    /// ``addFilter(_:options:)`` method to add the filter to a
    /// ``GraphicsContext``. The filter only affects content that you draw
    /// into the context after adding the filter.
    public struct Filter: Sendable {
        struct Shadow: Sendable {
            var color: Color
            var radius: CGFloat
            var offset: CGSize
            var blend: BlendMode
            var options: ShadowOptions
        }

        struct ResolvedShadow: Sendable {
            var color: Color.Resolved
            var radius: CGFloat
            var offset: CGSize
            var midpoint: Float
            var blend: BlendMode
            var options: ShadowOptions

            init(_ shadow: ResolvedShadowStyle) {
                color = shadow.color
                radius = shadow.radius
                offset = shadow.offset
                midpoint = shadow.midpoint
                if shadow.kind.contains(.inner) {
                    if shadow.kind.contains(.only) {
                        blend = .sourceIn
                        options = shadow.kind.contains(.nonOpaque)
                            ? [.shadowOnly, .invertsAlpha]
                            : [.shadowAbove, .invertsAlpha]
                    } else {
                        blend = .sourceAtop
                        options = [.shadowAbove, .invertsAlpha]
                    }
                } else {
                    blend = .normal
                    options = shadow.kind.contains(.only) ? .shadowOnly : []
                }
            }
        }

        enum Storage: Sendable {
            case projection(ProjectionTransform)
            case rotation(_RotationEffect.Data)
            case rotation3D(_Rotation3DEffect.Data)
            case shadow(Shadow)
            case resolvedShadow(ResolvedShadow)
            case pathProjection(CGPoint, CGPoint, Path)
            case colorMultiply(Color)
            case colorMultiplyResolved(Color.Resolved)
            case alphaMultiply(Color)
            case colorMatrix(_ColorMatrix, premultiplied: Bool)
            case hueRotate(Angle)
            case saturate(Float)
            case brightness(Float)
            case contrast(Float)
            case luminanceToAlpha
            case invert(Float)
            case grayscale(Float)
            case blur(CGFloat, ORBBlurFlags)
            case variableBlur(CGFloat, Shading, ORBBlurFlags)
            case alphaThreshold(Float, Float, Color)
            case alphaGradient(EitherGradient)
            case colorMonochrome(GraphicsFilter.ColorMonochrome)
            case luminanceCurve(GraphicsFilter.LuminanceCurve)
            case colorCurves(GraphicsFilter.ColorCurves)
            case shader(Shader, border: CGSize, size: CGSize)
        }

        fileprivate var storage: Storage

        /// Returns a filter that transforms the rasterized form
        /// of subsequent graphics primitives.
        ///
        /// - Parameters:
        ///   - matrix: A projection transform to apply to the rasterized
        ///     form of graphics primitives.
        /// - Returns: A filter that applies a transform.
        public static func projectionTransform(_ matrix: ProjectionTransform) -> Filter {
            Filter(storage: .projection(matrix))
        }

        /// Returns a filter that adds a shadow.
        ///
        /// OpenSwiftUI produces the shadow by blurring the alpha channel of the
        /// object receiving the shadow, multiplying the result by a color,
        /// optionally translating the shadow by an amount,
        /// and then blending the resulting shadow into a new layer below the
        /// source primitive. You can customize some of these steps by adding
        /// one or more shadow options.
        ///
        /// - Parameters:
        ///   - color: A ``Color`` that tints the shadow.
        ///   - radius: A measure of how far the shadow extends from the edges
        ///     of the content receiving the shadow.
        ///   - x: An amount to translate the shadow horizontally.
        ///   - y: An amount to translate the shadow vertically.
        ///   - blendMode: The ``GraphicsContext/BlendMode-swift.struct`` to use
        ///     when blending the shadow into the background layer.
        ///   - options: A set of options that you can use to customize the
        ///     process of adding the shadow. Use one or more of the options
        ///     in ``GraphicsContext/ShadowOptions``.
        /// - Returns: A filter that adds a shadow style.
        public static func shadow(
            color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33),
            radius: CGFloat,
            x: CGFloat = 0,
            y: CGFloat = 0,
            blendMode: BlendMode = .normal,
            options: ShadowOptions = ShadowOptions()
        ) -> Filter {
            Filter(storage: .shadow(Shadow(
                color: color,
                radius: radius,
                offset: CGSize(width: x, height: y),
                blend: blendMode,
                options: options
            )))
        }

        @_spi(Private)
        @available(OpenSwiftUI_v5_0, *)
        public static func pathProjection(
            startPoint: CGPoint,
            endPoint: CGPoint,
            path: Path
        ) -> Filter {
            Filter(storage: .pathProjection(startPoint, endPoint, path))
        }

        /// Returns a filter that multiplies each color component by
        /// the matching component of a given color.
        ///
        /// - Parameters:
        ///   - color: The color that the filter uses for the multiplication
        ///     operation.
        /// - Returns: A filter that multiplies color components.
        public static func colorMultiply(_ color: Color) -> Filter {
            Filter(storage: .colorMultiply(color))
        }

        @_spi(Private)
        @available(OpenSwiftUI_v6_0, *)
        public static func alphaMultiply(_ color: Color) -> Filter {
            Filter(storage: .alphaMultiply(color))
        }

        /// Returns a filter that multiplies by a given color matrix.
        ///
        /// This filter is equivalent to the `feColorMatrix` filter primitive
        /// defined by the Scalable Vector Graphics (SVG) specification.
        ///
        /// The filter creates the output color `[R', G', B', A']` at each pixel
        /// from an input color `[R, G, B, A]` by multiplying the input color by
        /// the square matrix formed by the first four columns of the
        /// ``ColorMatrix``, then adding the fifth column to the result:
        ///
        ///     R' = r1 ✕ R + r2 ✕ G + r3 ✕ B + r4 ✕ A + r5
        ///     G' = g1 ✕ R + g2 ✕ G + g3 ✕ B + g4 ✕ A + g5
        ///     B' = b1 ✕ R + b2 ✕ G + b3 ✕ B + b4 ✕ A + b5
        ///     A' = a1 ✕ R + a2 ✕ G + a3 ✕ B + a4 ✕ A + a5
        ///
        /// - Parameters:
        ///   - matrix: A ``ColorMatrix`` instance used by the filter.
        /// - Returns: A filter that transforms color using the given matrix.
        public static func colorMatrix(_ matrix: ColorMatrix) -> Filter {
            Filter(storage: .colorMatrix(_ColorMatrix(matrix), premultiplied: false))
        }

        @_spi(Private)
        @available(OpenSwiftUI_v6_0, *)
        public static func colorMatrix(_ matrix: ColorMatrix, isPremultiplied: Bool) -> Filter {
            Filter(storage: .colorMatrix(_ColorMatrix(matrix), premultiplied: isPremultiplied))
        }

        /// Returns a filter that applies a hue rotation adjustment.
        ///
        /// This filter is equivalent to the `hue-rotate` filter primitive
        /// defined by the Scalable Vector Graphics (SVG) specification.
        ///
        /// - Parameters:
        ///   - angle: The amount by which to rotate the hue value of each
        ///     pixel.
        /// - Returns: A filter that applies a hue rotation adjustment.
        public static func hueRotation(_ angle: Angle) -> Filter {
            Filter(storage: .hueRotate(angle))
        }

        /// Returns a filter that applies a saturation adjustment.
        ///
        /// This filter is equivalent to the `saturate` filter primitive
        /// defined by the Scalable Vector Graphics (SVG) specification.
        ///
        /// - Parameters:
        ///   - amount: The amount of the saturation adjustment. A value
        ///     of zero to completely desaturates each pixel, while a value of
        ///     one makes no change. You can use values greater than one.
        /// - Returns: A filter that applies a saturation adjustment.
        public static func saturation(_ amount: Double) -> Filter {
            Filter(storage: .saturate(Float(amount)))
        }

        /// Returns a filter that applies a brightness adjustment.
        ///
        /// This filter is different than `brightness` filter primitive
        /// defined by the Scalable Vector Graphics (SVG) specification.
        /// You can obtain an effect like that filter using a ``grayscale(_:)``
        /// color multiply. However, this filter does match the
        /// [CIColorControls](https://developer.apple.com/documentation/coreimage/cicolorcontrols)
        /// filter's brightness adjustment.
        ///
        /// - Parameters:
        ///   - amount: An amount to add to the pixel's color components.
        /// - Returns: A filter that applies a brightness adjustment.
        public static func brightness(_ amount: Double) -> Filter {
            Filter(storage: .brightness(Float(amount)))
        }

        /// Returns a filter that applies a contrast adjustment.
        ///
        /// This filter is equivalent to the `contrast` filter primitive
        /// defined by the Scalable Vector Graphics (SVG) specification.
        ///
        /// - Parameters:
        ///   - amount: An amount to adjust the contrast. A value of
        ///     zero leaves the result completely gray. A value of one leaves
        ///     the result unchanged. You can use values greater than one.
        /// - Returns: A filter that applies a contrast adjustment.
        public static func contrast(_ amount: Double) -> Filter {
            Filter(storage: .contrast(Float(amount)))
        }

        /// Returns a filter that inverts the color of their results.
        ///
        /// This filter is equivalent to the `invert` filter primitive
        /// defined by the Scalable Vector Graphics (SVG) specification.
        ///
        /// - Parameters:
        ///   - amount: The inversion amount. A value of one results in total
        ///     inversion, while a value of zero leaves the result unchanged.
        ///     Other values apply a linear multiplier effect.
        /// - Returns: A filter that applies a color inversion.
        public static func colorInvert(_ amount: Double = 1) -> Filter {
            Filter(storage: .invert(Float(amount)))
        }

        /// Returns a filter that applies a grayscale adjustment.
        ///
        /// This filter is equivalent to the `grayscale` filter primitive
        /// defined by the Scalable Vector Graphics (SVG) specification.
        ///
        /// - Parameters:
        ///   - amount: An amount that controls the effect. A value of one
        ///     makes the image completely gray. A value of zero leaves the
        ///     result unchanged. Other values apply a linear multiplier effect.
        /// - Returns: A filter that applies a grayscale adjustment.
        public static func grayscale(_ amount: Double) -> Filter {
            Filter(storage: .grayscale(Float(amount)))
        }

        /// Returns a filter that sets the opacity of each pixel based on its
        /// luminance.
        ///
        /// The filter computes the luminance of each pixel
        /// and uses it to define the opacity of the result, combined
        /// with black (zero) color components.
        ///
        /// - Returns: A filter that applies a luminance to alpha transformation.
        public static var luminanceToAlpha: Filter {
            Filter(storage: .luminanceToAlpha)
        }

        /// Returns a filter that applies a Gaussian blur.
        ///
        /// - Parameters:
        ///   - radius: The standard deviation of the Gaussian blur.
        ///   - options: A set of options controlling the application of the
        ///     effect.
        /// - Returns: A filter that applies Gaussian blur.
        public static func blur(
            radius: CGFloat,
            options: BlurOptions = BlurOptions()
        ) -> Filter {
            Filter(storage: .blur(radius, ORBBlurFlags(options)))
        }

        @_spi(Private)
        @available(OpenSwiftUI_v5_0, *)
        public static func variableBlur(
            maxRadius: CGFloat,
            mask: Shading,
            options: BlurOptions = BlurOptions()
        ) -> Filter {
            Filter(storage: .variableBlur(maxRadius, mask, ORBBlurFlags(options)))
        }

        /// Returns a filter that replaces each pixel with alpha components
        /// within a range by a constant color, or transparency otherwise.
        ///
        /// - Parameters:
        ///   - min: The minimum alpha threshold. Pixels whose alpha
        ///     component is less than this value will render as
        ///     transparent. Results are undefined unless `min < max`.
        ///   - max: The maximum alpha threshold. Pixels whose alpha
        ///     component is greater than this value will render
        ///     as transparent. Results are undefined unless `min < max`.
        ///   - color: The color that is output for pixels with an alpha
        ///     component between the two threshold values.
        /// - Returns: A filter that applies a threshold to alpha values.
        public static func alphaThreshold(
            min: Double,
            max: Double = 1,
            color: Color = Color.black
        ) -> Filter {
            precondition(min < max, "invalid alpha range: \(min)..<\(max)")
            return Filter(storage: .alphaThreshold(Float(min), Float(max), color))
        }

        @_spi(Private)
        public static func alphaGradient(_ gradient: Gradient) -> Filter {
            Filter(storage: .alphaGradient(.gradient(gradient)))
        }

        @_spi(Private)
        @available(OpenSwiftUI_v6_0, *)
        public static func alphaGradient(_ gradient: AnyGradient) -> Filter {
            Filter(storage: .alphaGradient(.anyGradient(gradient)))
        }

        /// Returns a filter that applies `shader` to the color of each
        /// source pixel.
        ///
        /// For a shader function to act as a color filter it must have
        /// a function signature matching:
        ///
        ///     [[ stitchable ]] half4 name(float2 position, half4 color, args...)
        ///
        /// where `position` is the user-space coordinates of the pixel
        /// applied to the shader and `color` its source color, as a
        /// pre-multiplied color in the destination color space. `args...`
        /// should be compatible with the uniform arguments bound to
        /// `shader`. The function should return the modified color value.
        ///
        /// - Parameters:
        ///   - shader: The shader to apply to `self` as a color filter.
        ///
        /// - Returns: A filter that applies the shader  as a color
        ///   filter.
        @available(OpenSwiftUI_v5_0, *)
        @available(watchOS, unavailable) // @_spi_available(watchOS, introduced: 10.0)
        public static func colorShader(_ shader: Shader) -> Filter {
            var shader = shader
            shader.options.insert(.colorFilter)
            return Filter(storage: .shader(shader, border: .zero, size: .zero))
        }

        /// Returns a filter that applies `shader` as a geometric
        /// distortion effect on the location of each pixel.
        ///
        /// For a shader function to act as a distortion effect it must
        /// have a function signature matching:
        ///
        ///     [[ stitchable ]] float2 name(float2 position, args...)
        ///
        /// where `position` is the user-space coordinates of the
        /// destination pixel applied to the shader. `args...` should be
        /// compatible with the uniform arguments bound to `shader`. The
        /// function should return the user-space coordinates of the
        /// corresponding source pixel.
        ///
        /// - Parameters:
        ///   - shader: The shader to apply as a distortion effect.
        ///   - maxSampleOffset: The maximum distance in each axis
        ///     between the returned source pixel position and the
        ///     destination pixel position, for all source pixels.
        ///
        /// - Returns: A new filter that applies the shader as a
        ///   distortion effect.
        @available(OpenSwiftUI_v5_0, *)
        @available(watchOS, unavailable) // @_spi_available(watchOS, introduced: 10.0)
        public static func distortionShader(_ shader: Shader, maxSampleOffset: CGSize) -> Filter {
            var shader = shader
            shader.options.insert(.distortionFilter)
            return Filter(storage: .shader(shader, border: maxSampleOffset, size: .zero))
        }

        /// Returns a filter that applies `shader` to the contents of
        /// the source layer.
        ///
        /// For a shader function to act as a layer effect it must
        /// have a function signature matching:
        ///
        ///     [[ stitchable ]] half4 name(float2 position,
        ///       OpenSwiftUI::Layer layer, args...)
        ///
        /// where `position` is the user-space coordinates of the
        /// destination pixel applied to the shader, and `layer` is a
        /// rasterized subregion of the source layer. `args...` should
        /// be compatible with the uniform arguments bound to `shader`.
        ///
        /// The `OpenSwiftUI::Layer` type is defined in the
        /// `<OpenSwiftUI/OpenSwiftUI.h>` header file. It exports a single
        /// `sample()` function that returns a linearly-filtered pixel
        /// value from a position in the source content, as a
        /// premultiplied RGBA pixel value:
        ///
        ///     namespace OpenSwiftUI {
        ///       struct Layer {
        ///         half4 sample(float2 position) const;
        ///       };
        ///     };
        ///
        /// The function should return the color mapping to the
        /// destination pixel, typically by sampling one or more pixels
        /// from `layer` at location(s) derived from `position` and
        /// them applying some kind of transformation to produce a new
        /// color.
        ///
        /// - Parameters:
        ///   - shader: The shader to apply as a layer effect.
        ///   - maxSampleOffset: If the shader function samples from
        ///     the layer at locations not equal to the destination
        ///     position, this value must specify the maximum sampling
        ///     distance in each axis, for all source pixels.
        ///
        /// - Returns: A filter applies the shader as a layer effect.
        @available(OpenSwiftUI_v5_0, *)
        @available(watchOS, unavailable) // @_spi_available(watchOS, introduced: 10.0)
        public static func layerShader(_ shader: Shader, maxSampleOffset: CGSize) -> Filter {
            Filter(storage: .shader(shader, border: maxSampleOffset, size: .zero))
        }
    }

    // MARK: - GraphicsContext.ShadowOptions

    /// Options that configure the graphics context filter that creates shadows.
    ///
    /// You can use a set of these options when you call
    /// ``Filter/shadow(color:radius:x:y:blendMode:options:)`` to create a
    /// ``Filter`` that adds a drop shadow to an object that you draw into a
    /// ``GraphicsContext``.
    @frozen
    public struct ShadowOptions: OptionSet {
        public let rawValue: UInt32

        @inlinable
        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        /// An option that causes the filter to draw the shadow above the
        /// object, rather than below it.
        @inlinable
        public static var shadowAbove: ShadowOptions { Self(rawValue: 1 << 0) }

        /// An option that causes the filter to draw only the shadow, and
        /// omit the source object.
        @inlinable
        public static var shadowOnly: ShadowOptions { Self(rawValue: 1 << 1) }

        /// An option that causes the filter to invert the alpha of the shadow.
        ///
        /// You can create an "inner shadow" effect by combining this option
        /// with ``shadowAbove`` and using the
        /// ``GraphicsContext/BlendMode-swift.struct/sourceAtop`` blend mode.
        @inlinable
        public static var invertsAlpha: ShadowOptions { Self(rawValue: 1 << 2) }

        /// An option that causes the filter to composite the object and its
        /// shadow separately in the current layer.
        @inlinable
        public static var disablesGroup: ShadowOptions { Self(rawValue: 1 << 3) }
    }

    // MARK: - GraphicsContext.BlurOptions

    /// Options that configure the graphics context filter that creates blur.
    ///
    /// You can use a set of these options when you call
    /// ``Filter/blur(radius:options:)`` to create a ``Filter`` that adds
    /// blur to an object that you draw into a ``GraphicsContext``.
    @frozen
    public struct BlurOptions: OptionSet {
        public let rawValue: UInt32

        @inlinable
        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        /// An option that causes the filter to ensure the result is completely
        /// opaque.
        ///
        /// The filter ensure opacity by dividing each pixel by its alpha
        /// value. The result may be undefined if the input to the filter
        /// isn't also completely opaque.
        @inlinable
        public static var opaque: BlurOptions { Self(rawValue: 1 << 0) }

        /// An option that causes the filter to dither the result, to reduce
        /// banding.
        @inlinable
        public static var dithersResult: BlurOptions { Self(rawValue: 1 << 1) }
    }

    // MARK: - GraphicsContext.FilterOptions

    /// Options that configure a filter that you add to a graphics context.
    ///
    /// You can use filter options to configure a ``Filter`` that you apply
    /// to a ``GraphicsContext`` with the ``addFilter(_:options:)`` method.
    @frozen
    public struct FilterOptions: OptionSet {
        public let rawValue: UInt32

        @inlinable
        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        /// An option that causes the filter to perform calculations in a
        /// linear color space.
        @inlinable
        public static var linearColor: FilterOptions { Self(rawValue: 1 << 0) }
    }

    /// Adds a filter that applies to subsequent drawing operations.
    ///
    /// To draw with filtering, OpenSwiftUI:
    ///
    /// - Rasterizes the drawing operation to an implicit transparency layer
    ///   without blending, adjusting opacity, or applying any clipping.
    /// - Applies the filter to the layer containing the rasterized image.
    /// - Composites the layer onto the background, using the context's
    ///   current blend mode, opacity setting, and clip shapes.
    ///
    /// When OpenSwiftUI draws with a filter, the blend mode might apply to regions
    /// outside the drawing operation's intrinsic shape, but inside its clip
    /// shape. That might result in unexpected behavior for certain blend
    /// modes like ``GraphicsContext/BlendMode-swift.struct/copy``, where
    /// the drawing operation completely overwrites the background even if
    /// the source alpha is zero.
    ///
    /// - Parameters:
    ///   - filter: A graphics context filter that you create by calling one
    ///     of the ``Filter`` factory methods.
    ///   - options: A set of options from ``FilterOptions`` that you can use to
    ///     configure filter operations.
    public mutating func addFilter(_ filter: Filter, options: FilterOptions = FilterOptions()) {
        switch filter.storage {
        case let .projection(matrix):
            copyOnWrite()
            storage.state.addProjectionTransform(matrix)
        case let .rotation(data):
            copyOnWrite()
            storage.state.addRotation(angle: data.angle.radians, anchor: data.anchor)
        case let .rotation3D(data):
            copyOnWrite()
            storage.state.addRotation3D(
                angle: data.angle.radians,
                axisX: Float(data.axis.x),
                axisY: Float(data.axis.y),
                axisZ: Float(data.axis.z),
                anchorX: Float(data.anchor.x),
                anchorY: Float(data.anchor.y),
                anchorZ: Float(data.anchor.z),
                perspective: data.perspective,
                flipWidth: data.flipWidth
            )
        case let .shadow(shadow):
            copyOnWrite()
            let color = shadow.color.resolve(in: environment).rbColor(in: storage.shared.colorSpace)
            storage.state.addShadow(
                radius: shadow.radius,
                offset: shadow.offset,
                color: color,
                blendMode: ORBBlendMode(shadow.blend),
                flags: ORBShadowFlags(shadow.options)
            )
        case let .resolvedShadow(shadow):
            copyOnWrite()
            storage.state.addShadow(
                radius: shadow.radius,
                midpoint: shadow.midpoint,
                offset: shadow.offset,
                color: shadow.color.rbColor(in: storage.shared.colorSpace),
                colorSpace: .default,
                blendMode: ORBBlendMode(shadow.blend),
                flags: ORBShadowFlags(shadow.options)
            )
        case let .pathProjection(startPoint, endPoint, path):
            copyOnWrite()
            let rbPath = path.retainRBPath()
            defer { rbPath.release() }
            var transform = CGAffineTransform.identity
            storage.state.addPathProjection(
                startPoint: startPoint,
                endPoint: endPoint,
                path: rbPath,
                transform: &transform,
                flags: 0
            )
        case let .colorMultiply(color):
            let resolved = color.resolve(in: environment)
            guard resolved != .white else { return }
            copyOnWrite()
            storage.state.addColorMultiply(
                resolved.rbColor(in: storage.shared.colorSpace),
                flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            )
        case let .colorMultiplyResolved(color):
            guard color != .white else { return }
            copyOnWrite()
            storage.state.addColorMultiply(
                color.rbColor(in: storage.shared.colorSpace),
                flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            )
        case let .alphaMultiply(color):
            let resolved = color.resolve(in: environment)
            guard resolved != .white else { return }
            copyOnWrite()
            storage.state.addAlphaMultiply(
                resolved.rbColor(in: storage.shared.colorSpace),
                flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            )
        case let .colorMatrix(matrix, premultiplied):
            copyOnWrite()
            var flags = ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            if premultiplied {
                flags.insert(.premultiplied)
            }
            withUnsafeBytes(of: matrix) { bytes in
                storage.state.addColorMatrix(
                    bytes.baseAddress!.assumingMemoryBound(to: Float.self),
                    flags: flags
                )
            }
        case let .hueRotate(angle):
            guard angle.radians != 0 else { return }
            copyOnWrite()
            storage.state.addHueRotation(
                angle.radians,
                flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            )
        case let .saturate(amount):
            guard amount != 1 else { return }
            copyOnWrite()
            storage.state.addSaturation(
                amount,
                flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            )
        case let .brightness(amount):
            guard amount != 0 else { return }
            copyOnWrite()
            storage.state.addBrightness(
                amount,
                flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            )
        case let .contrast(amount):
            guard amount != 1 else { return }
            copyOnWrite()
            storage.state.addContrast(
                amount,
                flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            )
        case .luminanceToAlpha:
            copyOnWrite()
            storage.state.addLuminanceToAlpha(
                flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            )
        case let .invert(amount):
            guard amount != 0 else { return }
            copyOnWrite()
            storage.state.addColorInvert(
                amount,
                flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            )
        case let .grayscale(amount):
            guard amount != 0 else { return }
            copyOnWrite()
            storage.state.addGrayscale(
                amount,
                flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            )
        case let .blur(radius, flags):
            guard radius > 0 else { return }
            copyOnWrite()
            storage.state.addBlur(radius: radius, bounds: .infinite, flags: flags.union(ORBBlurFlags(options)))
        case let .variableBlur(radius, mask, flags):
            guard radius > 0 else { return }
            addVariableBlurFilter(radius: radius, mask: mask, flags: flags.union(ORBBlurFlags(options)))
        case let .alphaThreshold(min, max, color):
            let resolved = color.resolve(in: environment)
            copyOnWrite()
            storage.state.addAlphaThreshold(
                min: min,
                max: max,
                color: resolved.rbColor(in: storage.shared.colorSpace)
            )
        case let .alphaGradient(gradient):
            copyOnWrite()
            let env = environment
            let space = storage.shared.colorSpace
            withGradient(gradient, in: env, colorSpace: space) { count, colors, locations, flags in
                storage.state.addAlphaGradient(
                    stopCount: count,
                    colors: colors,
                    locations: locations,
                    flags: flags.union(ORBGradientFlags(options))
                )
            }
        case let .colorMonochrome(monochrome):
            guard monochrome.amount != 0 else { return }
            copyOnWrite()
            storage.state.addMonochrome(
                amount: monochrome.amount,
                color: monochrome.color.rbColor(in: storage.shared.colorSpace),
                bias: monochrome.bias,
                flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
            )
        case let .luminanceCurve(curve):
            copyOnWrite()
            withUnsafeBytes(of: curve.curve) { bytes in
                storage.state.addLuminanceCurve(
                    bytes.baseAddress!.assumingMemoryBound(to: Float.self),
                    color: ORBColor(red: 1, green: 1, blue: 1, alpha: curve.amount),
                    flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
                )
            }
        case let .colorCurves(curves):
            copyOnWrite()
            withUnsafeBytes(of: curves) { bytes in
                storage.state.addColorCurves(
                    bytes.baseAddress!.assumingMemoryBound(to: Float.self),
                    flags: ORBColorFilterFlags(options, in: storage.shared.colorSpace)
                )
            }
        case let .shader(shader, border, size):
            let resolved = shader.resolve(in: environment, maxSampleOffset: border)
            addShaderFilter(resolved, size: size)
        }
    }

    // MARK: - GraphicsContext.Shading

    /// A color or pattern that you can use to outline or fill a path.
    ///
    /// Use a shading instance to describe the color or pattern of a path that
    /// you outline with a method like ``stroke(_:with:style:)``, or of the
    /// interior of a region that you fill with the ``fill(_:with:style:)``
    /// method. Get a shading instance by calling one of the `Shading`
    /// structure's factory methods. You can base shading on:
    /// - A ``Color``.
    /// - A ``Gradient``.
    /// - Any type that conforms to ``ShapeStyle``.
    /// - An ``Image``.
    /// - What you've already drawn into the context.
    /// - A collection of other shading instances.
    public struct Shading: Sendable {

        // MARK: - GraphicsContext.Shading.Storage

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

        /// A shading instance that draws a copy of the current background.
        public static var backdrop: Shading { Shading(storage: .backdrop(.clear)) }

        /// A shading instance that fills with the foreground style from
        /// the graphics context's environment.
        public static var foreground: Shading { Shading(storage: .foreground) }

        /// Returns a multilevel shading instance constructed from an
        /// array of shading instances.
        ///
        /// - Parameter array: An array of shading instances. The array must
        ///   contain at least one element.
        /// - Returns: A shading instance composed from the given instances.
        public static func palette(_ array: [Shading]) -> Shading {
            precondition(!array.isEmpty, "multi-level shadings must contain at least one element")
            return Shading(storage: .levels(array))
        }

        /// Returns a shading instance that fills with a color.
        ///
        /// - Parameter color: A ``Color`` instance that defines the color
        ///   of the shading.
        /// - Returns: A shading instance filled with a color.
        public static func color(_ color: Color) -> Shading {
            Shading(storage: .color(color))
        }

        /// Returns a shading instance that fills with a color in the given
        /// color space.
        ///
        /// - Parameters:
        ///   - colorSpace: The RGB color space used to define the color. The
        ///     default is ``Color/RGBColorSpace/sRGB``.
        ///   - red: The red component of the color.
        ///   - green: The green component of the color.
        ///   - blue: The blue component of the color.
        ///   - opacity: The opacity of the color. The default is `1`, which
        ///     means fully opaque.
        /// - Returns: A shading instance filled with a color.
        public static func color(
            _ colorSpace: Color.RGBColorSpace = .sRGB,
            red: Double,
            green: Double,
            blue: Double,
            opacity: Double = 1
        ) -> Shading {
            var color = ORBColor(red: Float(red), green: Float(green), blue: Float(blue), alpha: Float(opacity))
            switch colorSpace {
            case .sRGB:
                break
            case .sRGBLinear:
                color = color.fromLinear()
            case .displayP3:
                let resolved = Color.Resolved(displayP3Red: color.red, green: color.green, blue: color.blue)
                (_, color.green, color.blue) = resolved.displayP3Components
                color = color.fromLinear()
            }
            return Shading(storage: .sRGBColor(color))
        }

        /// Returns a shading instance that fills with a monochrome color in
        /// the given color space.
        ///
        /// - Parameters:
        ///   - colorSpace: The RGB color space used to define the color. The
        ///     default is ``Color/RGBColorSpace/sRGB``.
        ///   - white: The value to use for each of the red, green, and blue
        ///     components of the color.
        ///   - opacity: The opacity of the color. The default is `1`, which
        ///     means fully opaque.
        /// - Returns: A shading instance filled with a color.
        public static func color(
            _ colorSpace: Color.RGBColorSpace = .sRGB,
            white: Double,
            opacity: Double = 1
        ) -> Shading {
            color(colorSpace, red: white, green: white, blue: white, opacity: opacity)
        }

        /// Returns a shading instance that fills with the results of
        /// querying a shader for each pixel.
        ///
        /// For a shader function to act as a shape fill it must have a
        /// function signature matching:
        ///
        ///     [[ stitchable ]] half4 name(float2 position, args...)
        ///
        /// where `position` is the user-space coordinates of the pixel applied
        /// to the shader, and `args...` should be compatible with the uniform
        /// arguments bound to `shader`. The function should return the
        /// premultiplied color value in the color space of the destination
        /// (typically sRGB).
        ///
        /// - Parameters:
        ///   - shader: The shader defining the filled colors.
        ///   - bounds: The rect used to define any `bounds` arguments
        ///     of the shader.
        ///
        /// - Returns: A shading instance that fills using the shader.
        @available(OpenSwiftUI_v5_0, *)
        @available(watchOS, unavailable) // @_spi_available(watchOS, introduced: 10.0)
        public static func shader(_ shader: Shader, bounds: CGRect = .zero) -> Shading {
            Shading(storage: .shader(shader, bounds))
        }

        /// Returns a shading instance that fills with a mesh gradient.
        ///
        /// - Parameters:
        ///   - mesh: The mesh gradient defining the filled colors.
        ///
        /// - Returns: A shading that fills using the mesh gradient.
        @available(OpenSwiftUI_v6_0, *)
        public static func meshGradient(_ mesh: MeshGradient) -> Shading {
            Shading(storage: .meshGradient(mesh))
        }

        /// Returns a shading instance that fills with the given shape style.
        ///
        /// Styles with geometry defined in a unit coordinate space
        /// map that space to the rectangle associated with the drawn
        /// object. You can adjust that using the ``ShapeStyle/in(_:)``
        /// method. The shape style might affect the blend mode and opacity
        /// of the drawn object.
        ///
        /// - Parameter style: A ``ShapeStyle`` instance to draw with.
        /// - Returns: A shading instance filled with a shape style.
        public static func style<S>(_ style: S) -> Shading where S: ShapeStyle {
            Shading(storage: .style(AnyShapeStyle(style)))
        }

        /// Returns a shading instance that fills a linear (axial) gradient.
        ///
        /// The shading instance defines an axis from `startPoint` to `endPoint`
        /// in the current user space and maps colors from `gradient`
        /// to lines perpendicular to the axis.
        ///
        /// - Parameters:
        ///   - gradient: A ``Gradient`` instance that defines the colors
        ///     of the gradient.
        ///   - startPoint: The start point of the gradient axis.
        ///   - endPoint: The end point of the gradient axis.
        ///   - options: Options that you use to configure the gradient.
        /// - Returns: A shading instance filled with a linear gradient.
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

        /// Returns a shading instance that fills a radial gradient.
        ///
        /// - Parameters:
        ///   - gradient: A ``Gradient`` instance that defines the colors
        ///     of the gradient.
        ///   - center: The point in the current user space on which OpenSwiftUI
        ///     centers the gradient.
        ///   - startRadius: The distance from the center where the gradient
        ///     starts.
        ///   - endRadius:The distance from the center where the gradient ends.
        ///   - options: Options that you use to configure the gradient.
        /// - Returns: A shading instance filled with a radial gradient.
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

        @_spi(Private)
        @available(OpenSwiftUI_v6_0, *)
        public static func radialGradient(
            _ gradient: Gradient,
            startCenter: CGPoint,
            startRadius: CGFloat,
            endCenter: CGPoint,
            endRadius: CGFloat,
            options: GradientOptions = GradientOptions()
        ) -> Shading {
            Shading(storage: .gradient(
                .gradient(gradient),
                geometry: .radial2(startCenter, startRadius, endCenter, endRadius),
                options: options
            ))
        }

        /// Returns a shading instance that fills a conic (angular) gradient.
        ///
        /// - Parameters:
        ///   - gradient: A ``Gradient`` instance that defines the colors
        ///     of the gradient.
        ///   - center: The point in the current user space on which OpenSwiftUI
        ///     centers the gradient.
        ///   - angle: The angle about the center that OpenSwiftUI uses to start and
        ///     finish the gradient. The gradient sweeps all the way around the
        ///     center.
        ///   - options: Options that you use to configure the gradient.
        /// - Returns: A shading instance filled with a conic gradient.
        public static func conicGradient(
            _ gradient: Gradient,
            center: CGPoint,
            angle: Angle = Angle(),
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
            angle: Angle = Angle(),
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

        /// Returns a shading instance that tiles an image across the infinite
        /// plane.
        ///
        /// - Parameters:
        ///   - image: An ``Image`` to use as fill.
        ///   - origin: The point in the current user space where OpenSwiftUI
        ///     places the bottom left corner of the part of the image
        ///     defined by `sourceRect`. The image repeats as needed.
        ///   - sourceRect: A unit space subregion of the image. The default
        ///     is a unit rectangle, which selects the whole image.
        ///   - scale: A factor that you can use to control the image size.
        /// - Returns: A shading instance filled with a tiled image.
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

        @_spi(Private)
        @available(OpenSwiftUI_v6_0, *)
        @_alwaysEmitIntoClient
        public static var smoothsColors: GradientOptions { Self(rawValue: 1 << 3) }
    }

    /// Returns a version of a shading resolved with the current values
    /// of the graphics context's environment.
    ///
    /// Calling this function once and then drawing multiple times with
    /// the result will often have less overhead than drawing with the
    /// original shading multiple times.
    public func resolve(_ shading: Shading) -> Shading {
        Shading(storage: .resolved(shading.resolve(in: storage, levels: 256) ?? .color(.clear)))
    }

    /// Draws a new layer, created by drawing code that you provide, into the
    /// context.
    ///
    /// - Parameter content: A closure that receives a new ``GraphicsContext``
    ///   as input. This context represents a new transparency layer that you
    ///   can draw into. When the closure returns, OpenSwiftUI draws the new layer
    ///   into the current context.
    public func drawLayer(content: (inout GraphicsContext) throws -> Void) rethrows {
        try drawLayer(flags: [], content: content)
    }

    package func drawLayer(
        flags: ORBLayerFlags,
        content: (inout GraphicsContext) throws -> Void
    ) rethrows {
        let state = storage.state.beginLayer(flags: flags)
        let resetBlending = !flags.contains(.onlyMetadata)
        var layer = GraphicsContext(storage: Storage(storage, state: state, ownsState: false, resetBlending: resetBlending))
        defer {
            storage.state.draw(
                layer: state,
                alpha: resetBlending ? storage.opacity : 1,
                blendMode: resetBlending ? storage.blendMode : .normal
            )
        }
        try content(&layer)
    }

    /// Draws a path into the context and fills the outlined region.
    ///
    /// The current drawing state of the context defines the
    /// full drawing operation. For example, the current transformation and
    /// clip shapes, and any styles applied to the result, affect the final
    /// result.
    ///
    /// - Parameters:
    ///   - path: The outline of the region to fill.
    ///   - shading: The color or pattern to use when filling the region
    ///     bounded by `path`.
    ///   - style: A style that indicates how to rasterize the path.
    public func fill(_ path: Path, with shading: Shading, style: FillStyle = FillStyle()) {
        draw(path, with: shading, style: .fill(style))
    }

    /// Draws a path into the context with a specified stroke style.
    ///
    /// If you only need to control the style's ``StrokeStyle/lineWidth``
    /// property, use ``stroke(_:with:lineWidth:)`` instead.
    ///
    /// - Parameters:
    ///   - path: The path to outline.
    ///   - shading: The color or pattern to use when outlining the `path`.
    ///   - style: A style that indicates how to outline the path.
    public func stroke(_ path: Path, with shading: Shading, style: StrokeStyle) {
        draw(path, with: shading, style: .stroke(style))
    }

    /// Draws a path into the context with a specified line width.
    ///
    /// When you call this method, all ``StrokeStyle`` properties other than
    /// ``StrokeStyle/lineWidth`` take their default values. To control other
    /// style properties, use ``stroke(_:with:style:)`` instead.
    ///
    /// - Parameters:
    ///   - path: The path to outline.
    ///   - shading: The color or pattern to use when outlining the `path`.
    ///   - lineWidth: The width of the stroke, which defaults to `1`.
    public func stroke(_ path: Path, with shading: Shading, lineWidth: CGFloat = 1) {
        stroke(path, with: shading, style: StrokeStyle(lineWidth: lineWidth))
    }

    package func draw(_ path: Path, with shading: Shading, style: PathDrawingStyle) {
        switch shading.storage {
        case let .backdrop(color):
            let shared = storage.shared
            switch style {
            case let .fill(fill):
                shared.shape.setPath(path, style: fill, shapeDistance: storage.shapeDistance)
            case let .stroke(stroke):
                shared.shape.setStrokedPath(path, style: stroke)
            }
            let copyState = storage.state.copy()
            copyState.clip(shape: shared.shape, mode: 0)
            let layer = beginLayerWithBackdrop(color: color, in: copyState)
            copyState.draw(layer: layer, alpha: storage.opacity, blendMode: storage.blendMode)
            copyState.destroy()
        case .foreground:
            let resolved = storage.shared.resolvedForeground(in: storage.environmentOverride)
            draw(path, with: resolved, style: style)
        case let .style(anyStyle):
            var shape = _ShapeStyle_Shape(
                operation: .resolveStyle(name: .foreground, levels: 0..<1),
                environment: storage.effectiveEnvironment
            )
            anyStyle._apply(to: &shape)
            shape.stylePack[.foreground, 0].draw(path, style: style, in: self, bounds: nil)
        case let .levels(shadings):
            draw(path, with: shadings[0], style: style)
        case let .resolved(resolved):
            draw(path, with: resolved, style: style)
        default:
            let shared = storage.shared
            switch style {
            case let .fill(fill):
                shared.shape.setPath(path, style: fill, shapeDistance: storage.shapeDistance)
            case let .stroke(stroke):
                shared.shape.setStrokedPath(path, style: stroke)
            }
            shared.setShading(shading, in: storage.effectiveEnvironment)
            storage.state.draw(
                shape: shared.shape,
                fill: shared.fill,
                alpha: storage.opacity,
                blendMode: storage.blendMode
            )
        }
    }

    // MARK: - GraphicsContext.ResolvedImage

    /// An image resolved to a particular environment.
    ///
    /// You resolve an ``Image`` in preparation for drawing it into a context,
    /// either manually by calling ``resolve(_:)-898z6``, or automatically
    /// when calling ``draw(_:in:style:)-blhz`` or ``draw(_:at:anchor:)-1z5wt``.
    /// The resolved image takes into account environment values like the
    /// display resolution and current color scheme.
    public struct ResolvedImage {
        var resolved: GraphicsImage

        /// The size of the image.
        public var size: CGSize { resolved.size }

        /// The distance from the top of the image to its baseline.
        ///
        /// If the image has no baseline, this value is equivalent to the
        /// image's height.
        public let baseline: CGFloat

        /// An optional shading to fill the image with.
        ///
        /// The value of this property defaults to
        /// ``GraphicsContext/Shading/foreground`` for template images, and
        /// to `nil` otherwise.
        public var shading: Shading?
    }

    /// Gets a version of an image that's fixed with the current values of
    /// the graphics context's environment.
    ///
    /// You can measure the resolved image by looking at its
    /// ``ResolvedImage/size`` and ``ResolvedImage/baseline`` properties.
    /// You can draw the resolved image with the context's
    /// ``draw(_:in:style:)-7rvee`` or ``draw(_:at:anchor:)-1z5wt`` method.
    ///
    /// - Parameter image: The ``Image`` to resolve.
    /// - Returns: An image that's resolved into the current context's
    ///   environment, taking into account environment values like the
    ///   display resolution and current color scheme.
    public func resolve(_ image: Image) -> ResolvedImage {
        var context = ImageResolutionContext(environment: environment)
        context.options = []
        let resolvedImage = image.resolve(in: context)
        return ResolvedImage(
            resolved: resolvedImage.image,
            baseline: resolvedImage.image.size.height - resolvedImage.baselineOffset,
            shading: resolvedImage.image.isTemplate ? .foreground : nil
        )
    }

    /// Draws a resolved image into the context, using the specified rectangle
    /// as a layout frame.
    ///
    /// The current context state defines the full drawing operation. For
    /// example, the current transformation and clip shapes affect how OpenSwiftUI
    /// draws the image.
    ///
    /// - Parameters:
    ///   - image: The ``ResolvedImage`` to draw. Get a resolved image from an
    ///     ``Image`` by calling ``resolve(_:)-898z6``. Alternatively, you can
    ///     call ``draw(_:in:style:)-blhz`` with an ``Image``, and that method
    ///     performs the resolution automatically.
    ///   - rect: The rectangle in the current user space to draw the image in.
    ///   - style: A fill style to use when rasterizing the image.
    public func draw(_ image: ResolvedImage, in rect: CGRect, style: FillStyle = FillStyle()) {
        draw(image.resolved, in: rect, style: style, shading: image.shading)
    }

    /// Draws a resolved image into the context, aligning an anchor within the
    /// image to a point in the context.
    ///
    /// The current context state defines the full drawing operation. For
    /// example, the current transformation and clip shapes affect how OpenSwiftUI
    /// draws the image.
    ///
    /// - Parameters:
    ///   - image: The ``ResolvedImage`` to draw. Get a resolved image from an
    ///     ``Image`` by calling ``resolve(_:)-898z6``. Alternatively, you can
    ///     call ``draw(_:at:anchor:)-7l217`` with an ``Image``, and that method
    ///     performs the resolution automatically.
    ///   - point: A point within the rectangle of the resolved image to anchor
    ///     to a point in the context.
    ///   - anchor: A ``UnitPoint`` within the context to align the image with.
    ///     The default is ``UnitPoint/center``.
    public func draw(_ image: ResolvedImage, at point: CGPoint, anchor: UnitPoint = .center) {
        let size = image.size
        let offset = anchor.in(size)
        let rect = CGRect(x: point.x - offset.x, y: point.y - offset.y, width: size.width, height: size.height)
        draw(image, in: rect)
    }

    /// Draws an image into the context, using the specified rectangle
    /// as a layout frame.
    ///
    /// The current context state defines the full drawing operation. For
    /// example, the current transformation and clip shapes affect how OpenSwiftUI
    /// draws the image.
    ///
    /// - Parameters:
    ///   - image: The ``Image`` to draw. Before drawing, the method converts
    ///     the image to a ``ResolvedImage`` by calling ``resolve(_:)-898z6``.
    ///   - rect: The rectangle in the current user space to draw the image in.
    ///   - style: A fill style to use when rasterizing the image.
    public func draw(_ image: Image, in rect: CGRect, style: FillStyle = FillStyle()) {
        draw(resolve(image), in: rect, style: style)
    }

    /// Draws an image into the context, aligning an anchor within the image
    /// to a point in the context.
    ///
    /// The current context state defines the full drawing operation. For
    /// example, the current transformation and clip shapes affect how OpenSwiftUI
    /// draws the image.
    ///
    /// - Parameters:
    ///   - image: The ``Image`` to draw. Before drawing, the method converts
    ///     the image to a ``ResolvedImage`` by calling ``resolve(_:)-898z6``.
    ///   - point: A point within the rectangle of the resolved image to anchor
    ///     to a point in the context.
    ///   - anchor: A ``UnitPoint`` within the context to align the image with.
    ///     The default is ``UnitPoint/center``.
    public func draw(_ image: Image, at point: CGPoint, anchor: UnitPoint = .center) {
        draw(resolve(image), at: point, anchor: anchor)
    }

    // MARK: - GraphicsContext.ResolvedText

    /// A text view resolved to a particular environment.
    ///
    /// You resolve a ``Text`` view in preparation for drawing it into a context,
    /// either manually by calling ``resolve(_:)-4dx65`` or automatically
    /// when calling ``draw(_:in:)-5opqf`` or ``draw(_:at:anchor:)-5dgmd``.
    /// The resolved text view takes into account environment values like the
    /// display resolution and current color scheme.
    public struct ResolvedText {
        var resolved: ResolvedStyledText
        fileprivate var shared: Storage.Shared

        /// The shading to fill uncolored text regions with.
        ///
        /// This value defaults to the ``GraphicsContext/Shading/foreground``
        /// shading.
        public var shading: Shading

        /// Measures the size of the resolved text for a given
        /// area into which the text should be placed.
        ///
        /// - Parameter size: The area to place the ``Text`` view in.
        public func measure(in size: CGSize) -> CGSize {
            resolved.size(in: size, context: Storage.Shared._textDrawingContext)
        }

        /// Gets the distance from the first line's ascender to its baseline.
        public func firstBaseline(in size: CGSize) -> CGFloat {
            resolved.firstBaseline(in: size)
        }

        /// Gets the distance from the first line's ascender to the last
        /// line's baseline.
        public func lastBaseline(in size: CGSize) -> CGFloat {
            resolved.lastBaseline(in: size)
        }
    }

    /// Gets a version of a text view that's fixed with the current values of
    /// the graphics context's environment.
    ///
    /// You can measure the resolved text by calling its
    /// ``ResolvedText/measure(in:)`` method.
    /// You can draw the resolved text with the context's
    /// ``draw(_:in:)-69ad8`` or ``draw(_:at:anchor:)-6xr87`` method.
    ///
    /// - Parameter text: The ``Text`` view to resolve.
    /// - Returns: A text view that's resolved into the current context's
    ///   environment, taking into account environment values like the
    ///   display resolution and current color scheme.
    public func resolve(_ text: Text) -> ResolvedText {
        let (attributedString, properties) = text.resolveAttributedStringAndProperties(
            in: environment,
            options: [.foregroundKeyColor]
        )
        let resolved = ResolvedStyledText.styledText(
            storage: attributedString,
            environment: environment,
            isCollapsible: text.isCollapsible(),
            features: properties.features,
            styles: properties.styles,
            writingMode: nil
        )
        return ResolvedText(resolved: resolved, shared: storage.shared, shading: .foreground)
    }

    @_spi(Private)
    public func resolve(_ text: Text, layoutProperties: TextLayoutProperties) -> ResolvedText {
        var environment = environment
        let shared = storage.shared
        let previous = shared.textProperties(in: environment)
        layoutProperties.update(&environment, from: previous)
        let (attributedString, properties) = text.resolveAttributedStringAndProperties(
            in: environment,
            options: [.foregroundKeyColor]
        )
        let resolved = ResolvedStyledText.styledText(
            storage: attributedString,
            layoutProperties: layoutProperties,
            isCollapsible: text.isCollapsible(),
            features: properties.features,
            styles: properties.styles
        )
        return ResolvedText(resolved: resolved, shared: shared, shading: .foreground)
    }

    /// Draws resolved text into the context using the specified rectangle
    /// as a layout frame.
    ///
    /// The current context state defines the full drawing operation. For
    /// example, the current transformation and clip shapes affect how OpenSwiftUI
    /// draws the text.
    ///
    /// - Parameters:
    ///   - text: The ``ResolvedText`` to draw. Get resolved text from a
    ///     ``Text`` view by calling ``resolve(_:)-4dx65``. Alternatively, you
    ///     can call ``draw(_:in:)-5opqf`` with a ``Text`` view, and that
    ///     method performs the resolution automatically.
    ///   - rect: The rectangle in the current user space to draw the text in.
    public func draw(_ text: ResolvedText, in rect: CGRect) {
        if !text.resolved.features.contains(.keyColor) {
            draw(text.resolved, in: rect)
        } else if let shading = text.shading.resolve(in: storage, levels: 1) {
            draw(text.resolved, in: rect, shading: shading)
        }
    }

    /// Draws resolved text into the context, aligning an anchor within the
    /// ideal size of the text to a point in the context.
    ///
    /// The current context state defines the full drawing operation. For
    /// example, the current transformation and clip shapes affect how OpenSwiftUI
    /// draws the text.
    ///
    /// - Parameters:
    ///   - text: The ``ResolvedText`` to draw. Get resolved text from a
    ///     ``Text`` view by calling ``resolve(_:)-4dx65``. Alternatively, you
    ///     can call ``draw(_:at:anchor:)-5dgmd`` with a ``Text`` view, and that
    ///     method performs the resolution automatically.
    ///   - point: A point within the rectangle of the ideal size of the
    ///     resolved text to anchor to a point in the context.
    ///   - anchor: A ``UnitPoint`` within the context to align the text with.
    ///     The default is ``UnitPoint/center``.
    public func draw(_ text: ResolvedText, at point: CGPoint, anchor: UnitPoint = .center) {
        let size = text.measure(in: CGSize(width: CGFloat.infinity, height: CGFloat.infinity))
        let offset = anchor.in(size)
        draw(text, in: CGRect(x: point.x - offset.x, y: point.y - offset.y, width: size.width, height: size.height))
    }

    /// Draws text into the context using the specified rectangle
    /// as a layout frame.
    ///
    /// The current context state defines the full drawing operation. For
    /// example, the current transformation and clip shapes affect how OpenSwiftUI
    /// draws the text.
    ///
    /// - Parameters:
    ///   - text: The ``Text`` view to draw. Before drawing, the method converts
    ///     the view to ``ResolvedText`` by calling ``resolve(_:)-4dx65``.
    ///   - rect: The rectangle in the current user space to draw the text in.
    public func draw(_ text: Text, in rect: CGRect) {
        draw(resolve(text), in: rect)
    }

    /// Draws text into the context, aligning an anchor within the ideal size
    /// of the rendered text to a point in the context.
    ///
    /// The current context state defines the full drawing operation. For
    /// example, the current transformation and clip shapes affect how OpenSwiftUI
    /// draws the text.
    ///
    /// - Parameters:
    ///   - text: The ``Text`` view to draw. Before drawing, the method converts
    ///     the view to ``ResolvedText`` by calling ``resolve(_:)-4dx65``.
    ///   - point: A point within the rectangle of the resolved text to anchor
    ///     to a point in the context.
    ///   - anchor: A ``UnitPoint`` within the context to align the text with.
    ///     The default is ``UnitPoint/center``.
    public func draw(_ text: Text, at point: CGPoint, anchor: UnitPoint = .center) {
        draw(resolve(text), at: point, anchor: anchor)
    }

    // MARK: - GraphicsContext.ResolvedSymbol

    /// A static sequence of drawing operations that may be drawn
    /// multiple times, preserving their resolution independence.
    ///
    /// You resolve a child view in preparation for drawing it into a context
    /// by calling ``resolveSymbol(id:)``. The resolved view takes into account
    /// environment values like the display resolution and current color scheme.
    public struct ResolvedSymbol {
        package var list: any ORBDisplayListContents

        /// The dimensions of the resolved symbol.
        public package(set) var size: CGSize

        package init(list: any ORBDisplayListContents, size: CGSize) {
            self.list = list
            self.size = size
        }
    }

    /// Gets the identified child view as a resolved symbol, if the view exists.
    ///
    /// - Parameter id: The value that you used to tag the view when you
    ///   define it in the `symbols` parameter of the ``Canvas`` initializer
    ///   ``Canvas/init(opaque:colorMode:rendersAsynchronously:renderer:symbols:)``.
    /// - Returns: The resolved symbol, or `nil` if OpenSwiftUI can't find a child
    ///   view with the given `id`.
    public func resolveSymbol<ID>(id: ID) -> ResolvedSymbol? where ID: Hashable {
        storage.shared.symbols?.symbol(for: id)
    }

    /// Draws a resolved symbol into the context, using the specified rectangle
    /// as a layout frame.
    ///
    /// The current context state defines the full drawing operation. For
    /// example, the current transformation and clip shapes affect how OpenSwiftUI
    /// draws the symbol.
    ///
    /// - Parameters:
    ///   - symbol: The ``ResolvedSymbol`` to draw. Get a resolved symbol
    ///     by calling ``resolveSymbol(id:)`` with the identifier that you
    ///     use to tag the corresponding child view during ``Canvas``
    ///     initialization.
    ///   - rect: The rectangle in the current user space to draw the symbol in.
    public func draw(_ symbol: ResolvedSymbol, in rect: CGRect) {
        let sx = rect.size.width / symbol.size.width
        let sy = rect.size.height / symbol.size.height
        let state = storage.state
        if rect.origin.x == 0, rect.origin.y == 0, sx == 1, sy == 1 {
            state.draw(contents: symbol.list, alpha: storage.opacity)
        } else {
            let copyState = state.copy()
            copyState.translate(x: rect.origin.x, y: rect.origin.y)
            copyState.scale(x: sx, y: sy)
            copyState.draw(contents: symbol.list, alpha: storage.opacity)
            copyState.destroy()
        }
    }

    /// Draws a resolved symbol into the context, aligning an anchor within the
    /// symbol to a point in the context.
    ///
    /// The current context state defines the full drawing operation. For
    /// example, the current transformation and clip shapes affect how OpenSwiftUI
    /// draws the symbol.
    ///
    /// - Parameters:
    ///   - symbol: The ``ResolvedSymbol`` view to draw. Get a resolved symbol
    ///     by calling ``resolveSymbol(id:)`` with the identifier that you
    ///     use to tag the corresponding child view during ``Canvas``
    ///     initialization.
    ///   - point: A point within the rectangle of the resolved symbol to anchor
    ///     to a point in the context.
    ///   - anchor: A ``UnitPoint`` within the context to align the symbol with.
    ///     The default is ``UnitPoint/center``.
    public func draw(_ symbol: ResolvedSymbol, at point: CGPoint, anchor: UnitPoint = .center) {
        let size = symbol.size
        let offset = anchor.in(size)
        draw(symbol, in: CGRect(x: point.x - offset.x, y: point.y - offset.y, width: size.width, height: size.height))
    }

    // MARK: - GraphicsContext.LayerOptions

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    @frozen
    public struct LayerOptions: OptionSet {
        public let rawValue: UInt32

        @_alwaysEmitIntoClient
        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        @_alwaysEmitIntoClient
        public static var needsBackground: LayerOptions { Self(rawValue: 1 << 0) }

        @_alwaysEmitIntoClient
        public static var alphaOnly: LayerOptions { Self(rawValue: 1 << 1) }

        @_alwaysEmitIntoClient
        public static var linearColor: LayerOptions { Self(rawValue: 1 << 2) }
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public func drawLayer(
        options: LayerOptions,
        content: (inout GraphicsContext) throws -> Void
    ) rethrows {
        try drawLayer(flags: ORBLayerFlags(options), content: content)
    }
}

// MARK: - Sendable Unavailable

@available(*, unavailable)
extension GraphicsContext.ResolvedImage: Sendable {}

@available(*, unavailable)
extension GraphicsContext.ResolvedText: Sendable {}

@available(*, unavailable)
extension GraphicsContext.ResolvedSymbol: Sendable {}

// MARK: - Platform & CGContext Interop

@available(OpenSwiftUI_v3_0, *)
extension GraphicsContext {
    /// Provides a Core Graphics context that you can use as a proxy to draw
    /// into this context.
    ///
    /// Use this method to use existing drawing code that relies on
    /// Core Graphics primitives.
    ///
    /// - Parameter content: A closure that receives a
    ///   [CGContext](https://developer.apple.com/documentation/coregraphics/cgcontext)
    ///   that you use to perform drawing operations, just like you draw into a
    ///   ``GraphicsContext`` instance. Any filters, blend mode settings, clip
    ///   masks, and other state set before calling `withCGContext(content:)`
    ///   apply to drawing operations in the Core Graphics context as well. Any
    ///   state you set on the Core Graphics context is lost when the closure
    ///   returns. Accessing the Core Graphics context after the closure
    ///   returns produces undefined behavior.
    public func withCGContext(content: (CGContext) throws -> Void) rethrows {
        let cgContext = storage.state.beginCGContext(alpha: storage.opacity, flags: 0)
        defer {
            storage.state.endCGContext()
        }
        if storage.blendMode != .normal {
            cgContext.setBlendMode(.init(storage.blendMode))
        }
        try content(cgContext)
    }

    @_spi(Private)
    public func withPlatformContext(content: () throws -> Void) rethrows {
        let cgContext = storage.state.beginCGContext(alpha: storage.opacity, flags: 0)
        defer {
            storage.state.endCGContext()
        }
        if storage.blendMode != .normal {
            cgContext.setBlendMode(.init(storage.blendMode))
        }
        let hasShapeDistance = !storage.shapeDistance.isNaN
        if hasShapeDistance {
            _CGContextSetShapeDistance(cgContext, storage.shapeDistance)
        }
        let platformContext = CoreGraphicsContext(cgContext: cgContext)
        platformContext.push()
        defer {
            platformContext.pop()
        }
        try content()
        if hasShapeDistance {
            _CGContextSetShapeDistance(cgContext, .nan)
        }
    }
}

@available(*, unavailable)
extension GraphicsContext: Sendable {}

@available(*, unavailable)
extension GraphicsContext.Storage: Sendable {}

// MARK: - GraphicsContext.BlendMode + ProtobufEnum

extension GraphicsContext.BlendMode: ProtobufEnum {}

// MARK: - GraphicsContextSymbols

package class GraphicsContextSymbols {
    package func symbol<ID>(for id: ID) -> GraphicsContext.ResolvedSymbol? where ID: Hashable {
        _openSwiftUIBaseClassAbstractMethod()
    }
}

// MARK: - GraphicsContext RenderBox SPI

@_spi(Private)
@available(OpenSwiftUI_v3_0, *)
extension GraphicsContext {
    @available(*, deprecated, renamed: "init(displayList:environment:)")
    public init(rbDisplayList: AnyObject, environment: EnvironmentValues) {
        storage = Storage(list: rbDisplayList as! ORBDisplayList, environment: environment)
    }

    @available(*, deprecated, renamed: "drawingState")
    public var rbDrawingState: UnsafeRawPointer {
        mutating get {
            copyOnWrite()
            return UnsafeRawPointer(storage.state.rawValue)
        }
    }

    @available(*, deprecated, renamed: "draw(displayList:)")
    public func draw(rbDisplayList list: AnyObject) {
        storage.state.draw(contents: list as! any ORBDisplayListContents, alpha: storage.opacity)
    }

    @available(OpenSwiftUI_v6_0, *)
    public func draw(displayList list: any ORBDisplayListContents) {
        storage.state.draw(contents: list, alpha: storage.opacity)
    }
}

// MARK: - GraphicsContext.BlendMode Extended SPI

@_spi(Private)
@available(OpenSwiftUI_v3_0, *)
extension GraphicsContext.BlendMode {
    @_alwaysEmitIntoClient
    public static var linearDodge: GraphicsContext.BlendMode {
        self.init(rawValue: 1000)
    }

    @_alwaysEmitIntoClient
    public static var linearBurn: GraphicsContext.BlendMode {
        self.init(rawValue: 1001)
    }

    @_alwaysEmitIntoClient
    public static var linearLight: GraphicsContext.BlendMode {
        self.init(rawValue: 1002)
    }

    @_alwaysEmitIntoClient
    public static var pinLight: GraphicsContext.BlendMode {
        self.init(rawValue: 1003)
    }

    @_alwaysEmitIntoClient
    public static var subtract: GraphicsContext.BlendMode {
        self.init(rawValue: 1004)
    }

    @_alwaysEmitIntoClient
    public static var divide: GraphicsContext.BlendMode {
        self.init(rawValue: 1005)
    }

    @_alwaysEmitIntoClient
    public static var maximum: GraphicsContext.BlendMode {
        self.init(rawValue: 1006)
    }

    @_alwaysEmitIntoClient
    public static var darkenSourceOver: GraphicsContext.BlendMode {
        self.init(rawValue: 1010)
    }

    @_alwaysEmitIntoClient
    public static var lightenSourceOver: GraphicsContext.BlendMode {
        self.init(rawValue: 1011)
    }
}

// MARK: - GraphicsContext Package Rendering

extension GraphicsContext {
    package static func renderingTo(
        cgContext ctx: CGContext,
        environment: EnvironmentValues = .init(),
        deviceScale: CGFloat? = nil,
        content: (inout GraphicsContext) -> Void
    ) {
        var alpha: Float = 1
        var blend: ORBBlendMode = .normal
        if let state = ORBDrawingState.from(ctx, alpha: &alpha, blendMode: &blend) {
            var context = GraphicsContext(drawingState: state, environment: environment)
            context.opacity = Double(alpha)
            context.blendMode = BlendMode(blend)
            content(&context)
            return
        }
        let list = ORBDisplayList()
        list.profile = 1
        list.defaultColorSpace = .SRGB
        list.contentRect = ctx.boundingBoxOfClipPath
        list.deviceScale = deviceScale ?? environment.displayScale
        var context = GraphicsContext(displayList: list, environment: environment)
        content(&context)
        list.render(in: ctx, options: nil)
    }

    // TODO: Move to DisplayList.GraphicsRenderer.swift
    func renderMissingPlatformView(size: CGSize) {
        let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let halfSide = min(size.width, size.height) * 0.5
        let lineWidth = halfSide * 0.2
        let radius = halfSide - lineWidth
        let offset = radius * (0.5 as CGFloat).squareRoot()
        var sign = Path(
            ellipseIn: CGRect(
                x: center.x - radius,
                y: center.y - radius,
                width: radius * 2,
                height: radius * 2
            )
        )
        sign.move(to: CGPoint(x: center.x + offset, y: center.y + offset))
        sign.addLine(to: CGPoint(x: center.x - offset, y: center.y - offset))
        fill(Path(CGRect(origin: .zero, size: size)), with: .color(.yellow))
        stroke(sign, with: .color(.red), lineWidth: lineWidth)
    }
}

// MARK: - GraphicsContext Package Drawing

extension GraphicsContext {
    package func fill(
        _ path: Path,
        with shading: ResolvedShading,
        style: FillStyle = FillStyle()
    ) {
        draw(path, with: shading, style: .fill(style))
    }

    package func draw(
        _ path: Path,
        with shading: ResolvedShading,
        style: PathDrawingStyle
    ) {
        switch shading {
        case let .backdrop(color):
            let shared = storage.shared
            switch style {
            case let .fill(fill):
                shared.shape.setPath(path, style: fill, shapeDistance: storage.shapeDistance)
            case let .stroke(stroke):
                shared.shape.setStrokedPath(path, style: stroke)
            }
            let copyState = storage.state.copy()
            copyState.clip(shape: shared.shape, mode: 0)
            let layer = beginLayerWithBackdrop(color: color, in: copyState)
            copyState.draw(layer: layer, alpha: storage.opacity, blendMode: storage.blendMode)
            copyState.destroy()
        case let .style(resolvedStyle):
            resolvedStyle.draw(path, style: style, in: self, bounds: nil)
        case let .levels(shadings):
            draw(path, with: shadings[0], style: style)
        default:
            let shared = storage.shared
            switch style {
            case let .fill(fill):
                shared.shape.setPath(path, style: fill, shapeDistance: storage.shapeDistance)
            case let .stroke(stroke):
                shared.shape.setStrokedPath(path, style: stroke)
            }
            shared.setShading(shading)
            storage.state.draw(
                shape: shared.shape,
                fill: shared.fill,
                alpha: storage.opacity,
                blendMode: storage.blendMode
            )
        }
    }

    package func draw(
        _ image: GraphicsImage,
        in rect: CGRect,
        style: FillStyle = FillStyle(),
        shading: Shading? = nil
    ) {
        switch image.contents {
        case .vectorGlyph, .vectorLayer:
            if (image.resizingInfo == nil || image.resizingInfo == .resizable),
               drawAsVector(image: image, rect: rect, style: style, shading: shading) {
                return
            }
        default:
            break
        }
        var image = image
        var drawState = storage.state
        var copyState = drawState
        var alpha = storage.opacity
        var blendMode = storage.blendMode
        if let shading {
            if case let .color(color) = shading.storage {
                image.maskColor = color.resolve(in: storage.effectiveEnvironment)
            } else {
                image.maskColor = .white
                copyState = drawState.copy()
                drawState = copyState.beginLayer(flags: .alphaOnly)
                alpha = 1
                blendMode = .normal
            }
        }
        let shared = storage.shared
        shared.shape.setRect(rect)
        shared.shape.setRenderingMode(style: style, shapeDistance: storage.shapeDistance)
        shared.fill.setImage(image, destRect: rect, in: shared.colorSpace)
        shared._fillStyle = nil
        drawState.draw(
            shape: shared.shape,
            fill: shared.fill,
            alpha: alpha,
            blendMode: blendMode
        )
        if drawState != copyState, let shading {
            copyState.clip(layer: drawState, alpha: 1, mode: 0)
            draw(
                shading: shading,
                bounds: rect,
                in: copyState,
                alpha: storage.opacity,
                blendMode: storage.blendMode
            )
            copyState.destroy()
        }
    }

    private func drawAsVector(
        image: GraphicsImage,
        rect: CGRect,
        style: FillStyle,
        shading: Shading?
    ) -> Bool {
        switch image.contents {
        case .vectorGlyph, .vectorLayer:
            break
        default:
            return false
        }
        let layerState = storage.state.beginLayer(flags: [])
        defer {
            storage.state.draw(layer: layerState, alpha: storage.opacity, blendMode: storage.blendMode)
        }
        let imageSize = image.size
        let scaleX = rect.width / imageSize.width
        let scaleY = rect.height / imageSize.height
        var transform = CGAffineTransform(
            a: scaleX,
            b: 0,
            c: 0,
            d: scaleY,
            tx: rect.origin.x,
            ty: rect.origin.y
        )
        if image.orientation != .up {
            transform = transform.concatenating(
                CGAffineTransform(orientation: image.orientation, in: rect).inverted()
            )
        }
        switch image.contents {
        case let .vectorLayer(vectorLayer):
            let flipped = transform
                .translatedBy(x: 0, y: imageSize.height)
                .scaledBy(x: 1, y: -1)
            layerState.concatenate(flipped)
            let subState = layerState.copy()
            let nativeSize = vectorLayer.size
            subState.scale(
                x: imageSize.width / nativeSize.width,
                y: imageSize.height / nativeSize.height
            )
            var targetState = subState
            if let maskColor = image.maskColor {
                subState.addAlphaMultiply(
                    maskColor.rbColor(in: storage.shared.colorSpace),
                    colorSpace: storage.shared.colorSpace,
                    flags: []
                )
                targetState = subState.beginLayer(flags: [])
            }
            targetState.draw(contents: vectorLayer.displayList)
            if targetState != subState {
                subState.draw(layer: targetState, alpha: 1, blendMode: .normal)
            }
            subState.destroy()
            return true
        case let .vectorGlyph(glyph):
            let savedCTM = layerState.ctm
            layerState.concatenate(transform)
            let animator = glyph.animator
            var renderingMode = animator.renderingMode
            if renderingMode == .unspecified {
                if let shading, shading.isMultiLevel(in: storage) {
                    renderingMode = .palette
                } else {
                    renderingMode = (SymbolRenderingMode.preferredIfEnabled ?? .monochrome).rbRenderingMode
                }
            }
            let update = animator.beginUpdate(with: renderingMode)
            defer {
                animator.end(update)
            }
            let baseShading: ResolvedShading
            if let shading {
                let resolverMode = _ShapeStyle_ResolverMode(
                    rbSymbolStyleMask: update.styleMask,
                    location: glyph.location
                )
                let levels = if resolverMode.options.contains(.foregroundPalette) {
                    Int(resolverMode.foregroundLevels)
                } else {
                    resolverMode.foregroundLevels != 0 ? 1 : 0
                }
                baseShading = shading.resolve(in: storage, levels: levels) ?? .color(.white)
            } else {
                baseShading = .color(image.maskColor ?? .white)
            }
            let multicolorStyle: ResolvedMulticolorStyle? = if renderingMode == .multicolor {
                ResolvedMulticolorStyle(in: storage.effectiveEnvironment, bundle: glyph.location.bundle)
            } else {
                nil
            }
            let groupCount = update.groupCount
            for group in 0..<groupCount {
                let count = update.groupSize(group: group)
                for index in 0..<count {
                    let symLayer = ORBSymbolUpdateLayer(update: update, group: group, index: index)
                    let layerStyle = symLayer.style
                    var layerOpacity = symLayer.drawingOpacity
                    guard layerOpacity > 0 else {
                        continue
                    }
                    var layerShading: ResolvedShading
                    switch layerStyle {
                    case .primary, .secondary, .tertiary, .quaternary, .quinary:
                        let level: Int
                        var hierAlpha: Float
                        switch layerStyle {
                        case .primary:
                            level = 0
                            hierAlpha = 1
                        case .secondary:
                            level = 1
                            hierAlpha = 0.5
                        case .tertiary:
                            level = 2
                            hierAlpha = 0.25
                        case .quaternary:
                            level = 3
                            hierAlpha = 0.25
                        case .quinary:
                            level = 4
                            hierAlpha = 0.25
                        default:
                            continue
                        }
                        if case let .levels(shadings) = baseShading {
                            layerShading = shadings[min(level, shadings.count - 1)]
                            hierAlpha = 1
                        } else if case let .style(packStyle) = baseShading {
                            if let color = packStyle.color {
                                layerShading = .color(color)
                            } else {
                                layerShading = .style(packStyle)
                            }
                        } else {
                            layerShading = baseShading
                        }
                        layerOpacity *= hierAlpha
                    case .namedColor:
                        guard let colorName = symLayer.colorName else {
                            continue
                        }
                        if let resolved = multicolorStyle?.resolve(name: colorName) {
                            layerShading = .color(resolved)
                        } else if let defaultColor = symLayer.defaultColor {
                            layerShading = .color(Color.Resolved(failableCGColor: defaultColor) ?? .clear)
                        } else {
                            layerShading = .color(.white)
                        }
                    default:
                        continue
                    }
                    switch layerShading {
                    case let .color(color):
                        symLayer.draw(
                            in: layerState,
                            color: color.rbColor(in: storage.shared.colorSpace),
                            opacity: layerOpacity,
                            blendMode: .normal,
                            flags: .includeClips
                        )
                    case let .sRGBColor(color):
                        symLayer.draw(
                            in: layerState,
                            color: storage.shared.colorSpace == .linearSRGB ? color.linear : color,
                            opacity: layerOpacity,
                            blendMode: .normal,
                            flags: .includeClips
                        )
                    default:
                        let clipState = layerState.copy()
                        symLayer.clip(in: clipState, alpha: layerOpacity, mode: 0, flags: .includeClips)
                        clipState.ctm = savedCTM
                        draw(
                            shading: layerShading,
                            bounds: rect,
                            in: clipState,
                            alpha: layerOpacity * storage.opacity,
                            blendMode: storage.blendMode
                        )
                        clipState.destroy()
                    }
                }
            }
            return true
        default:
            return false
        }
    }

    package func draw(_ text: ResolvedStyledText, in rect: CGRect) {
        withPlatformContext {
            text.draw(
                in: rect,
                with: rect.size,
                applyingMarginOffsets: false,
                context: Storage.Shared._textDrawingContext
            )
        }
    }

    private func draw(_ text: ResolvedStyledText, in rect: CGRect, sRGBColor: ORBColor) {
        let layer = storage.state.beginLayer(flags: [])
        let transform = storage.shared.sharedTransform
        transform.addColorReplacement(from: .foregroundKeyColorAnyAlpha, to: sRGBColor, colorSpace: .SRGB)
        layer.addTransform(transform)
        let cgContext = layer.beginCGContext(alpha: 1, flags: 0)
        let platformContext = CoreGraphicsContext(cgContext: cgContext)
        platformContext.push()
        text.draw(
            in: rect,
            with: rect.size,
            applyingMarginOffsets: false,
            context: Storage.Shared._textDrawingContext
        )
        platformContext.pop()
        layer.endCGContext()
        storage.state.draw(layer: layer, alpha: storage.opacity, blendMode: storage.blendMode)
    }

    package func draw(_ text: ResolvedStyledText, in rect: CGRect, shading: ResolvedShading) {
        switch shading {
        case let .color(color):
            draw(text, in: rect, sRGBColor: color.rbColor(in: .SRGB))
        case let .sRGBColor(color):
            draw(text, in: rect, sRGBColor: color)
        default:
            let list = ORBDisplayList()
            list.defaultColorSpace = .SRGB
            list.deviceScale = userToDeviceScale
            let cgContext = list.beginCGContext(withAlpha: 1, flags: 0)
            let platformContext = CoreGraphicsContext(cgContext: cgContext)
            platformContext.push()
            text.draw(
                in: rect,
                with: rect.size,
                applyingMarginOffsets: false,
                context: Storage.Shared._textDrawingContext
            )
            platformContext.pop()
            list.endCGContext()
            let contents = list.moveContents()

            let shared = storage.shared
            let predicate = shared.sharedPredicate
            let layer = storage.state.beginLayer(flags: [])

            predicate.addCondition(withFill: .keyColorAnyAlpha, colorSpace: .linearSRGB)
            predicate.invertsResult = true
            let unstyled = predicate.copyFilteredDisplayList(contents)
            layer.draw(contents: unstyled)
            predicate.invertsResult = false

            let transform = shared.sharedTransform
            for (index, style) in text.styles.enumerated().reversed() {
                let keyColor = ORBColor(
                    red: -1,
                    green: -1,
                    blue: Float(index) / 1024,
                    alpha: ORBColor.invalidComponent
                )
                let styleState = layer.copy()
                let maskLayer = styleState.beginLayer(flags: [])
                transform.removeAll()
                transform.addColorReplacement(from: keyColor, to: .black, colorSpace: .linearSRGB)
                maskLayer.addTransform(transform)
                predicate.removeAll()
                predicate.addCondition(withFill: keyColor, colorSpace: .linearSRGB)
                let filtered = predicate.copyFilteredDisplayList(contents)
                maskLayer.draw(contents: filtered)
                styleState.clip(layer: maskLayer, alpha: 1, mode: 0)
                draw(
                    shading: ResolvedShading(style),
                    bounds: rect,
                    in: styleState,
                    alpha: 1,
                    blendMode: .normal
                )
                styleState.destroy()
            }

            let fgState = layer.copy()
            let fgMask = fgState.beginLayer(flags: [])
            transform.removeAll()
            transform.addColorReplacement(from: .foregroundKeyColorAnyAlpha, to: .black, colorSpace: .linearSRGB)
            fgMask.addTransform(transform)
            predicate.removeAll()
            predicate.addCondition(withFill: .foregroundKeyColorAnyAlpha, colorSpace: .linearSRGB)
            let fgFiltered = predicate.copyFilteredDisplayList(contents)
            fgMask.draw(contents: fgFiltered)
            fgState.clip(layer: fgMask, alpha: 1, mode: 0)
            draw(
                shading: shading,
                bounds: rect,
                in: fgState,
                alpha: 1,
                blendMode: .normal
            )
            fgState.destroy()

            storage.state.draw(layer: layer, alpha: storage.opacity, blendMode: storage.blendMode)
        }
    }

    /// Replays display list contents directly into the underlying drawing state without applying context opacity.
    package func draw(contentsOf list: any ORBDisplayListContents) {
        storage.state.draw(contents: list)
    }

    fileprivate func draw(
        shading: Shading,
        bounds: CGRect,
        in state: ORBDrawingState,
        alpha: Float,
        blendMode: ORBBlendMode
    ) {
        switch shading.storage {
        case let .backdrop(color):
            let shared = storage.shared
            shared.shape.setInfinite()
            let copyState = state.copy()
            copyState.clip(shape: shared.shape, mode: 0)
            let layer = beginLayerWithBackdrop(color: color, in: copyState)
            copyState.draw(layer: layer, alpha: alpha, blendMode: blendMode)
            copyState.destroy()
        case .foreground:
            let resolved = storage.shared.resolvedForeground(in: storage.environmentOverride)
            draw(shading: resolved, bounds: bounds, in: state, alpha: alpha, blendMode: blendMode)
        case let .style(anyStyle):
            var shape = _ShapeStyle_Shape(
                operation: .resolveStyle(name: .foreground, levels: 0..<1),
                environment: storage.effectiveEnvironment
            )
            anyStyle._apply(to: &shape)
            draw(
                style: shape.stylePack[.foreground, 0],
                bounds: bounds,
                in: state,
                alpha: alpha,
                blendMode: blendMode
            )
        case let .levels(shadings):
            draw(shading: shadings[0], bounds: bounds, in: state, alpha: alpha, blendMode: blendMode)
        case let .resolved(resolved):
            draw(shading: resolved, bounds: bounds, in: state, alpha: alpha, blendMode: blendMode)
        default:
            let shared = storage.shared
            shared.shape.setInfinite()
            shared.setShading(shading, in: storage.effectiveEnvironment)
            state.draw(shape: shared.shape, fill: shared.fill, alpha: alpha, blendMode: blendMode)
        }
    }

    fileprivate func draw(
        shading: ResolvedShading,
        bounds: CGRect,
        in state: ORBDrawingState,
        alpha: Float,
        blendMode: ORBBlendMode
    ) {
        switch shading {
        case let .backdrop(color):
            let shared = storage.shared
            shared.shape.setInfinite()
            let copyState = state.copy()
            copyState.clip(shape: shared.shape, mode: 0)
            let layer = beginLayerWithBackdrop(color: color, in: copyState)
            copyState.draw(layer: layer, alpha: alpha, blendMode: blendMode)
            copyState.destroy()
        case let .style(style):
            draw(style: style, bounds: bounds, in: state, alpha: alpha, blendMode: blendMode)
        case let .levels(shadings):
            draw(shading: shadings[0], bounds: bounds, in: state, alpha: alpha, blendMode: blendMode)
        default:
            let shared = storage.shared
            shared.shape.setInfinite()
            shared.setShading(shading)
            state.draw(shape: shared.shape, fill: shared.fill, alpha: alpha, blendMode: blendMode)
        }
    }

    fileprivate func draw(
        style: _ShapeStyle_Pack.Style,
        bounds: CGRect?,
        in state: ORBDrawingState,
        alpha: Float,
        blendMode: ORBBlendMode
    ) {
        if let color = style.color {
            let shared = storage.shared
            shared.shape.setInfinite()
            shared.fill.setColor(color.rbColor(in: shared.colorSpace))
            shared._fillStyle = nil
            state.draw(shape: shared.shape, fill: shared.fill, alpha: alpha, blendMode: blendMode)
        } else {
            let childStorage = Storage(storage, state: state, ownsState: false, resetBlending: false)
            childStorage.opacity = alpha
            childStorage.blendMode = blendMode
            let context = GraphicsContext(storage: childStorage)
            style.draw(Path(.infinite), style: .fill(FillStyle()), in: context, bounds: bounds)
        }
    }

    fileprivate func beginLayerWithBackdrop(color: Color.Resolved, in state: ORBDrawingState) -> ORBDrawingState {
        let layer = state.beginLayer(flags: .needsBackground)
        if color.opacity != 0 {
            let shared = storage.shared
            shared.shape.setInfinite()
            shared.fill.setColor(color.rbColor(in: shared.colorSpace))
            shared._fillStyle = nil
            layer.draw(shape: shared.shape, fill: shared.fill, alpha: 1, blendMode: .normal)
        }
        return layer
    }
}

// MARK: - GraphicsContext Package Filters

extension GraphicsContext {
    package mutating func addFilter(_ filter: GraphicsFilter, in rect: CGRect) {
        switch filter {
        case let .blur(blur):
            guard blur.radius > 0 else { return }
            copyOnWrite()
            let bounds = blur.isOpaque ? rect : .infinite
            storage.state.addBlur(radius: blur.radius, bounds: bounds, flags: ORBBlurFlags(blur))
        case let .variableBlur(blur):
            guard blur.radius > 0 else { return }
            copyOnWrite()
            let bounds = blur.isOpaque ? rect : .infinite
            let flags = ORBBlurFlags(blur)
            switch blur.mask {
            case let .image(mask):
                let shared = storage.shared
                shared.fill.setImage(mask, destRect: rect, in: shared.colorSpace)
                shared._fillStyle = nil
                storage.state.addVariableBlur(
                    radius: blur.radius,
                    mask: shared.fill,
                    bounds: bounds,
                    flags: flags
                )
            case .none:
                storage.state.addBlur(radius: blur.radius, bounds: bounds, flags: flags)
            }
        case .averageColor:
            copyOnWrite()
            storage.state.addBlur(radius: 35, bounds: rect, flags: [.opaque, .dither])
        case let .shadow(shadow):
            addFilter(Filter(storage: .resolvedShadow(Filter.ResolvedShadow(shadow))))
        case let .projection(matrix):
            addFilter(.projectionTransform(matrix))
        case let .colorMatrix(matrix, premultiplied):
            addFilter(Filter(storage: .colorMatrix(matrix, premultiplied: premultiplied)))
        case let .colorMultiply(color):
            addFilter(Filter(storage: .colorMultiplyResolved(color)))
        case let .hueRotation(angle):
            addFilter(.hueRotation(angle))
        case let .saturation(amount):
            addFilter(.saturation(amount))
        case let .brightness(amount):
            addFilter(.brightness(amount))
        case let .contrast(amount):
            addFilter(.contrast(amount))
        case .luminanceToAlpha:
            addFilter(.luminanceToAlpha)
        case .colorInvert:
            addFilter(.colorInvert())
        case let .grayscale(amount):
            addFilter(.grayscale(amount))
        case let .colorMonochrome(monochrome):
            addFilter(Filter(storage: .colorMonochrome(monochrome)))
        case .vibrantColorMatrix:
            break
        case let .luminanceCurve(curve):
            addFilter(Filter(storage: .luminanceCurve(curve)))
        case let .colorCurves(curves):
            addFilter(Filter(storage: .colorCurves(curves)))
        case let .shader(shader):
            addShaderFilter(shader.shader, size: shader.size)
        case let .alphaThreshold(threshold):
            addFilter(Filter(storage: .alphaThreshold(
                threshold.amount,
                1,
                Color(threshold.color)
            )))
        }
    }

    package mutating func addShaderFilter(_ s: Shader.ResolvedShader, size: CGSize) {
        guard let rbShader = s.rbShader else {
            return
        }
        copyOnWrite()
        var bounds = CGRect(origin: .zero, size: size)
        storage.state.addShader(
            rbShader,
            maxSampleOffset: s.maxSampleOffset,
            bounds: &bounds,
            flags: s.rbFilterFlags
        )
    }

    package mutating func addVariableBlurFilter(radius: CGFloat, mask: Shading, flags: ORBBlurFlags) {
        switch mask.storage {
        case let .backdrop(color):
            addVariableBlurFilter(radius: radius, mask: .backdrop(color), flags: flags)
        case .foreground:
            let resolved = storage.shared.resolvedForeground(in: storage.environmentOverride)
            addVariableBlurFilter(radius: radius, mask: resolved, flags: flags)
        case let .style(anyStyle):
            var shape = _ShapeStyle_Shape(
                operation: .resolveStyle(name: .foreground, levels: 0..<1),
                environment: storage.effectiveEnvironment
            )
            anyStyle._apply(to: &shape)
            addVariableBlurFilter(
                radius: radius,
                mask: ResolvedShading(shape.stylePack[.foreground, 0]),
                flags: flags
            )
        case let .levels(shadings):
            addVariableBlurFilter(radius: radius, mask: shadings[0], flags: flags)
        case let .resolved(resolved):
            addVariableBlurFilter(radius: radius, mask: resolved, flags: flags)
        default:
            copyOnWrite()
            let shared = storage.shared
            shared.setShading(mask, in: storage.effectiveEnvironment)
            storage.state.addVariableBlur(radius: radius, mask: shared.fill, bounds: .infinite, flags: flags)
        }
    }

    package mutating func addVariableBlurFilter(radius: CGFloat, mask: ResolvedShading, flags: ORBBlurFlags) {
        switch mask {
        case let .backdrop(color):
            copyOnWrite()
            let layer = beginLayerWithBackdrop(color: color, in: storage.state)
            storage.state.addVariableBlurLayer(
                layer: layer,
                alpha: 1,
                scale: 0,
                radius: radius,
                bounds: .infinite,
                flags: flags
            )
        case let .style(style):
            copyOnWrite()
            let layer = storage.state.beginLayer(flags: [])
            draw(style: style, bounds: nil, in: layer, alpha: 1, blendMode: .normal)
            storage.state.addVariableBlurLayer(
                layer: layer,
                alpha: 1,
                scale: 0,
                radius: radius,
                bounds: .infinite,
                flags: flags
            )
        case let .levels(shadings):
            addVariableBlurFilter(radius: radius, mask: shadings[0], flags: flags)
        default:
            copyOnWrite()
            let shared = storage.shared
            shared.setShading(mask)
            storage.state.addVariableBlur(radius: radius, mask: shared.fill, bounds: .infinite, flags: flags)
        }
    }
}

// MARK: - GraphicsContext.Storage.Shared + Shading

extension GraphicsContext.Storage.Shared {
    fileprivate func setShading(_ shading: GraphicsContext.Shading, in environment: EnvironmentValues) {
        switch shading.storage {
        case let .color(color):
            setColor(color, in: environment)
        case let .sRGBColor(color):
            fill.setColor(colorSpace == .linearSRGB ? color.linear : color)
            _fillStyle = nil
        case let .shader(shader, bounds):
            if let rbShader = shader.rbShader(in: environment) {
                var bounds = bounds
                let flags = shader.options.contains(.dithersColor)
                    ? ORBShaderFillFlags.dithersColor.rawValue
                    : 0
                fill.setShader(rbShader, bounds: &bounds, flags: flags)
            } else {
                fill.setColor(.white)
            }
            _fillStyle = nil
        case let .gradient(gradient, geometry, options):
            setGradient(gradient, geometry: geometry, options: options, in: environment, colorSpace: colorSpace)
        case let .meshGradient(mesh):
            let resolvedBackground = mesh.background.resolve(in: environment)
            let flags = ORBMeshGradientFlags(mesh)
            mesh.withResolvedColors(in: environment) { colors in
                setMeshGradient(
                    locations: mesh.locations,
                    colors: colors,
                    width: mesh.width,
                    height: mesh.height,
                    background: resolvedBackground,
                    flags: flags
                )
            }
        case let .tiledImage(image, origin, sourceRect, scale):
            var context = ImageResolutionContext(environment: environment)
            context.options = []
            let resolved = image.resolve(in: context).image
            fill.setRepeatedImage(
                resolved,
                origin: origin,
                scale: scale,
                sourceRect: sourceRect,
                in: colorSpace
            )
            _fillStyle = nil
        case .backdrop, .style, .levels, .resolved, .foreground:
            _openSwiftUIUnreachableCode()
        }
    }

    fileprivate func setShading(_ shading: GraphicsContext.ResolvedShading) {
        switch shading {
        case let .color(color):
            fill.setColor(color.rbColor(in: colorSpace))
            _fillStyle = nil
        case let .sRGBColor(color):
            fill.setColor(colorSpace == .linearSRGB ? color.linear : color)
            _fillStyle = nil
        case let .shader(shader, bounds):
            if let rbShader = shader.rbShader {
                var bounds = bounds
                fill.setShader(rbShader, bounds: &bounds, flags: shader.rbFillFlags.rawValue)
            } else {
                fill.setColor(.white)
            }
            _fillStyle = nil
        case let .gradient(gradient, geometry, options):
            setGradient(gradient, geometry: geometry, options: options, in: colorSpace)
        case let .meshGradient(mesh, bounds):
            mesh.colors.withUnsafeBufferPointer { colors in
                setMeshGradient(
                    locations: mesh.locations,
                    colors: colors,
                    width: mesh.width,
                    height: mesh.height,
                    background: mesh.background,
                    flags: mesh.flags
                )
            }
            fill.concat(CGAffineTransform(
                a: bounds.width,
                b: 0,
                c: 0,
                d: bounds.height,
                tx: bounds.origin.x,
                ty: bounds.origin.y
            ))
        case let .tiledImage(image, origin, sourceRect, scale):
            fill.setRepeatedImage(
                image,
                origin: origin,
                scale: scale,
                sourceRect: sourceRect,
                in: colorSpace
            )
            _fillStyle = nil
        case .backdrop, .style, .levels:
            _openSwiftUIUnreachableCode()
        }
    }

    fileprivate func setColor(_ color: Color, in environment: EnvironmentValues) {
        guard _fillStyle !== color.provider else {
            return
        }
        fill.setColor(color.resolve(in: environment).rbColor(in: colorSpace))
        _fillStyle = color.provider
    }

    fileprivate func setGradient(
        _ gradient: EitherGradient,
        geometry: GraphicsContext.GradientGeometry,
        options: GraphicsContext.GradientOptions,
        in environment: EnvironmentValues,
        colorSpace: ORBColor.ColorSpace
    ) {
        if case let .gradient(g) = gradient {
            if g.stops.isEmpty {
                setColor(.clear, in: environment)
                return
            } else if g.stops.count == 1 {
                setColor(g.stops[0].color, in: environment)
                return
            }
        }
        withGradient(gradient, in: environment, colorSpace: colorSpace) { count, colors, locations, flags in
            setGradient(
                count: count,
                colors: colors,
                locations: locations,
                geometry: geometry,
                flags: flags.union(options)
            )
        }
    }

    fileprivate func setMeshGradient(
        locations: MeshGradient.Locations,
        colors: UnsafeBufferPointer<Color.Resolved>,
        width: Int,
        height: Int,
        background: Color.Resolved,
        flags: ORBMeshGradientFlags
    ) {
        _fillStyle = nil
        guard let colorBase = colors.baseAddress else {
            return
        }
        let rbColors = UnsafeRawPointer(colorBase).assumingMemoryBound(to: ORBColor.self)
        let rbBackground = background.rbColor(in: .linearSRGB)
        let count = UInt(bitPattern: width * height)
        let rbWidth = UInt(bitPattern: width)
        switch locations {
        case let .points(points):
            points.withUnsafeBytes { bytes in
                fill.setMesh(
                    type: 1,
                    positions: bytes.bindMemory(to: Float.self).baseAddress!,
                    colors: rbColors,
                    count: count,
                    width: rbWidth,
                    background: rbBackground,
                    colorSpace: .linearSRGB,
                    flags: flags.rawValue
                )
            }
        case let .bezierPoints(points):
            points.withUnsafeBytes { bytes in
                fill.setMesh(
                    type: 2,
                    positions: bytes.bindMemory(to: Float.self).baseAddress!,
                    colors: rbColors,
                    count: count,
                    width: rbWidth,
                    background: rbBackground,
                    colorSpace: .linearSRGB,
                    flags: flags.rawValue
                )
            }
        }
    }

    fileprivate func setGradient(
        _ gradient: ResolvedGradient,
        geometry: GraphicsContext.GradientGeometry,
        options: GraphicsContext.GradientOptions,
        in colorSpace: ORBColor.ColorSpace
    ) {
        if let color = gradient.constantColor {
            fill.setColor(color.rbColor(in: colorSpace))
            _fillStyle = nil
            return
        }
        withGradient(gradient, in: colorSpace) { count, colors, locations, flags in
            setGradient(
                count: count,
                colors: colors,
                locations: locations,
                geometry: geometry,
                flags: flags.union(options)
            )
        }
    }

    fileprivate func setGradient(
        count: Int,
        colors: UnsafePointer<ORBColor>,
        locations: UnsafePointer<CGFloat>?,
        geometry: GraphicsContext.GradientGeometry,
        flags: ORBGradientFlags
    ) {
        switch geometry {
        case let .axial(start, end):
            fill.setAxial(start: start, end: end, count: count, colors: colors, locations: locations, flags: flags)
        case let .radial(center, start, end):
            fill.setRadial(center: center, start: start, end: end, count: count, colors: colors, locations: locations, flags: flags)
        case let .radial2(start, r0, end, r1):
            fill.setRadial(start: start, startRadius: r0, end: end, endRadius: r1, count: count, colors: colors, locations: locations, flags: flags)
        case let .elliptical(rect, start, end):
            fill.setRadial(center: .zero, start: start, end: end, count: count, colors: colors, locations: locations, flags: flags)
            fill.concat(CGAffineTransform(a: rect.width, b: 0, c: 0, d: rect.height, tx: rect.origin.x, ty: rect.origin.y))
        case let .conic(center, angle):
            fill.setConic(center: center, angle: angle.radians, count: count, colors: colors, locations: locations, flags: flags)
        case let .angular(center, start, end):
            fill.setAngular(center: center, start: start.radians, end: end.radians, count: count, colors: colors, colorSpace: .default, locations: locations, flags: flags)
        }
        _fillStyle = nil
    }
}

// MARK: - Gradient Helpers

private func withGradient(
    _ gradient: EitherGradient,
    in environment: EnvironmentValues,
    colorSpace: ORBColor.ColorSpace,
    do body: (Int, UnsafePointer<ORBColor>, UnsafePointer<CGFloat>, ORBGradientFlags) -> Void
) {
    switch gradient {
    case let .gradient(g):
        let stops = g.stops
        withGradientStorage(count: stops.count, valuesPerLocation: 1) { index, color, locationPtr in
            let stop = stops[index]
            color = stop.color.resolve(in: environment).rbColor(in: colorSpace)
            locationPtr.pointee = stop.location
        } do: { colors, locations in
            body(stops.count, colors, locations, [])
        }
    case let .anyGradient(anyGradient):
        withGradient(anyGradient.resolve(in: environment), in: colorSpace, do: body)
    }
}

private func withGradient(
    _ gradient: ResolvedGradient,
    in colorSpace: ORBColor.ColorSpace,
    do body: (Int, UnsafePointer<ORBColor>, UnsafePointer<CGFloat>, ORBGradientFlags) -> Void
) {
    let stops = gradient.stops
    let hasInterpolations = gradient.hasInterpolations
    let valuesPerLocation = hasInterpolations ? 5 : 1
    withGradientStorage(count: stops.count, valuesPerLocation: valuesPerLocation) { index, color, locationPtr in
        let stop = stops[index]
        color = stop.color.rbColor(in: colorSpace)
        locationPtr[0] = stop.location
        if hasInterpolations {
            let curve = stop.interpolation ?? .linear
            locationPtr[1] = CGFloat(curve.p1x)
            locationPtr[2] = CGFloat(curve.p1y)
            locationPtr[3] = CGFloat(curve.p2x)
            locationPtr[4] = CGFloat(curve.p2y)
        }
    } do: { colors, locations in
        var flags = ORBGradientFlags(gradient.colorSpace)
        if hasInterpolations {
            flags.insert(.interpolations)
        }
        body(stops.count, colors, locations, flags)
    }
}

private func withGradientStorage(
    count: Int,
    valuesPerLocation: Int,
    element: (Int, inout ORBColor, UnsafeMutablePointer<CGFloat>) -> Void,
    do body: (UnsafePointer<ORBColor>, UnsafePointer<CGFloat>) -> Void
) {
    withUnsafeTuple(of: TupleType(ORBColor.self), count: count) { colorTuple in
        withUnsafeTuple(of: TupleType(CGFloat.self), count: count * valuesPerLocation) { locationTuple in
            let colors = colorTuple.address(as: ORBColor.self)
            let locations = locationTuple.address(as: CGFloat.self)
            for index in 0..<count {
                element(index, &colors[index], locations + index * valuesPerLocation)
            }
            body(colors, locations)
        }
    }
}

// MARK: - GraphicsContext.Shading Resolution

extension GraphicsContext.Shading {
    fileprivate func resolve(in storage: GraphicsContext.Storage, levels: Int) -> GraphicsContext.ResolvedShading? {
        switch self.storage {
        case let .backdrop(color):
            return .backdrop(color)
        case let .color(color):
            return .color(color.resolve(in: storage.effectiveEnvironment))
        case let .sRGBColor(color):
            return .sRGBColor(color)
        case let .shader(shader, bounds):
            return .shader(shader.resolve(in: storage.effectiveEnvironment), bounds)
        case .foreground:
            if levels != 1, isMultiLevel(in: storage) {
                return GraphicsContext.Shading(storage: .style(ForegroundStyle.shared)).resolve(in: storage, levels: levels)
            } else {
                return storage.shared.resolvedForeground(in: storage.environmentOverride)
            }
        case let .style(style):
            var shape = _ShapeStyle_Shape(
                operation: .resolveStyle(name: .foreground, levels: 0..<levels),
                environment: storage.effectiveEnvironment
            )
            style._apply(to: &shape)
            let styles = shape.stylePack[.foreground]
            switch styles.count {
            case 0:
                return .color(.clear)
            case 1:
                return GraphicsContext.ResolvedShading(styles[styles.startIndex])
            default:
                return .levels(styles.map { GraphicsContext.ResolvedShading($0) })
            }
        case let .gradient(gradient, geometry, options):
            return .gradient(gradient.resolve(in: storage.effectiveEnvironment), geometry, options)
        case let .meshGradient(mesh):
            return .meshGradient(
                mesh.resolvePaint(in: storage.effectiveEnvironment),
                CGRect(x: 0, y: 0, width: 1, height: 1)
            )
        case let .tiledImage(image, origin, sourceRect, scale):
            var context = ImageResolutionContext(environment: storage.effectiveEnvironment)
            context.options = []
            return .tiledImage(
                image.resolve(in: context).image,
                origin: origin,
                sourceRect: sourceRect,
                scale: scale
            )
        case let .levels(shadings):
            let count = min(shadings.count, levels)
            if count <= 1 {
                return shadings[0].resolve(in: storage, levels: levels)
            }
            let resolved = shadings[0..<count].compactMap { $0.resolve(in: storage, levels: 1) }
            switch resolved.count {
            case 0:
                return nil
            case 1:
                return resolved[0]
            default:
                return .levels(resolved)
            }
        case let .resolved(shading):
            return shading
        }
    }

    fileprivate func isMultiLevel(in storage: GraphicsContext.Storage) -> Bool {
        switch self.storage {
        case .foreground:
            return ForegroundStyle().isMultiLevel(in: storage.effectiveEnvironment)
        case let .style(style):
            return style.isMultiLevel(in: storage.effectiveEnvironment)
        case let .levels(shadings):
            return shadings.count > 1
        default:
            return false
        }
    }
}

// MARK: - GraphicsContext.ResolvedShading + Style

extension GraphicsContext.ResolvedShading {
    fileprivate init(_ style: _ShapeStyle_Pack.Style) {
        if let color = style.color,
           style.blend == .normal,
           style.effects.isEmpty {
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
        withUnsafeBytes(of: (
            Float(m.m11), Float(m.m12), Float(m.m13),
            Float(m.m21), Float(m.m22), Float(m.m23),
            Float(m.m31), Float(m.m32), Float(m.m33)
        )) { bytes in
            addProjection(bytes.baseAddress!.assumingMemoryBound(to: Float.self))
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
