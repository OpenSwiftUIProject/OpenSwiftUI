//
//  Shader.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 2BFAEFF753052DBF4DEF07051FF899A7 (SwiftUICore)

public import Foundation
#if canImport(Dispatch)
import Dispatch
#endif
import OpenAttributeGraphShims
public import OpenCoreGraphicsShims
package import OpenRenderBoxShims

// MARK: - ShaderLibrary

/// A Metal shader library.
@available(OpenSwiftUI_v5_0, *)
@available(watchOS, unavailable) // @_spi_available(watchOS, introduced: 10.0)
@dynamicMemberLookup
public struct ShaderLibrary: Equatable, @unchecked Sendable {
    fileprivate var rbLibrary: ORBShaderLibrary

    /// The default shader library of the app's main bundle.
    public static let `default` = ShaderLibrary(rbShaderLibrary: .standard)

    /// Returns the default shader library of the specified bundle.
    public static func bundle(_ bundle: Bundle) -> ShaderLibrary {
        ShaderLibrary(rbShaderLibrary: .inBundle(bundle))
    }

    /// Creates a Metal shader library from the contents of a precompiled
    /// Metal library. Compiled functions stay cached for the lifetime of
    /// the returned library.
    public init(data: Data) {
        rbLibrary = .from(data: data)
    }

    /// Creates a Metal shader library from the precompiled library at
    /// `url`. Compiled functions stay cached for the lifetime of the
    /// returned library.
    public init(url: URL) {
        rbLibrary = .from(url: url)
    }

    /// Returns a reference to the stitchable MSL function named `name`
    /// in the default shader library.
    ///
    /// Use dynamic member syntax to look up a function in that library.
    ///
    ///     let function = ShaderLibrary.myFunction
    public static subscript(dynamicMember name: String) -> ShaderFunction {
        Self.default[dynamicMember: name]
    }

    /// Returns a reference to the stitchable MSL function named `name`
    /// in this library.
    ///
    /// Use dynamic member syntax to look up a function in the library.
    ///
    ///     let function = ShaderLibrary.default.myFunction
    public subscript(dynamicMember name: String) -> ShaderFunction {
        ShaderFunction(library: self, name: name)
    }

    public static func == (lhs: ShaderLibrary, rhs: ShaderLibrary) -> Bool {
        lhs.rbLibrary === rhs.rbLibrary
    }
}

extension ShaderLibrary {
    package init(rbShaderLibrary: ORBShaderLibrary) {
        rbLibrary = rbShaderLibrary
    }

    package var rbShaderLibrary: ORBShaderLibrary? { rbLibrary }
}

// MARK: - ShaderFunction

/// A reference to a function in a Metal shader library.
@available(OpenSwiftUI_v5_0, *)
@available(watchOS, unavailable) // @_spi_available(watchOS, introduced: 10.0)
@dynamicCallable
public struct ShaderFunction: Equatable, Sendable {
    /// The shader library that contains the function.
    public var library: ShaderLibrary

    /// The name of the shader function in the library.
    public var name: String

    /// Creates a reference to a function by library and name.
    public init(library: ShaderLibrary, name: String) {
        self.library = library
        self.name = name
    }

    /// Returns a shader with the supplied uniform arguments bound to this
    /// function.
    ///
    /// Use function-call syntax to bind the arguments. This call passes
    /// the value `42` to the first unbound parameter of `myFunction`.
    ///
    ///     let shader = ShaderLibrary.default.myFunction(.float(42))
    public func dynamicallyCall(withArguments args: [Shader.Argument]) -> Shader {
        Shader(function: self, arguments: args)
    }
}

// MARK: - Shader

/// A reference to a function in a Metal shader library, along with its
/// bound uniform argument values.
///
/// Apply a shader to a view with ``View/colorEffect(_:isEnabled:)``,
/// ``View/distortionEffect(_:maxSampleOffset:isEnabled:)``, or
/// ``View/layerEffect(_:maxSampleOffset:isEnabled:)``.
///
/// A shader also conforms to ``ShapeStyle``. Its Metal Shading Language
/// (MSL) function can provide the color of each pixel in a shape or text
/// fill. A fill shader has this signature.
///
///     [[ stitchable ]] half4 name(float2 position, args...)
///
/// The `position` parameter is the pixel's position in user coordinates.
/// The remaining parameters match the uniform arguments bound to the
/// shader. Return a premultiplied color in the destination color space,
/// which is typically extended sRGB.
@available(OpenSwiftUI_v5_0, *)
@available(watchOS, unavailable) // @_spi_available(watchOS, introduced: 10.0)
public struct Shader: Equatable, Sendable {

    /// A uniform argument value passed to a shader function.
    public struct Argument: Equatable, Sendable {
        enum Storage: Equatable, Sendable {
            case float(Float)
            case float2(Float, Float)
            case float3(Float, Float, Float)
            case float4(Float, Float, Float, Float)
            case floatArray([Float])
            case boundsRect
            case color(Color)
            case colorArray([Color])
            case image(Image)
            case data(Data)
        }

        var storage: Storage

        @usableFromInline
        static func _float(_ x: Float) -> Argument {
            Argument(storage: .float(x))
        }

        @usableFromInline
        static func _float2(_ x: Float, _ y: Float) -> Argument {
            Argument(storage: .float2(x, y))
        }

        @usableFromInline
        static func _float3(_ x: Float, _ y: Float, _ z: Float) -> Argument {
            Argument(storage: .float3(x, y, z))
        }

        @usableFromInline
        static func _float4(_ x: Float, _ y: Float, _ z: Float, _ w: Float) -> Argument {
            Argument(storage: .float4(x, y, z, w))
        }

        /// Returns an argument representing the MSL value `float(x)`.
        @_alwaysEmitIntoClient
        public static func float<T>(_ x: T) -> Argument where T: BinaryFloatingPoint {
            _float(Float(x))
        }

        /// Returns an argument representing the MSL value `float2(x, y)`.
        @_alwaysEmitIntoClient
        public static func float2<T>(_ x: T, _ y: T) -> Argument where T: BinaryFloatingPoint {
            _float2(Float(x), Float(y))
        }

        /// Returns an argument representing the MSL value `float3(x, y, z)`.
        @_alwaysEmitIntoClient
        public static func float3<T>(_ x: T, _ y: T, _ z: T) -> Argument where T: BinaryFloatingPoint {
            _float3(Float(x), Float(y), Float(z))
        }

        /// Returns an argument representing the MSL value `float4(x, y, z, w)`.
        @_alwaysEmitIntoClient
        public static func float4<T>(_ x: T, _ y: T, _ z: T, _ w: T) -> Argument where T: BinaryFloatingPoint {
            _float4(Float(x), Float(y), Float(z), Float(w))
        }

        /// Returns an argument representing the MSL value
        /// `float2(point.x, point.y)`.
        @_alwaysEmitIntoClient
        public static func float2(_ point: CGPoint) -> Argument {
            _float2(Float(point.x), Float(point.y))
        }

        /// Returns an argument representing the MSL value
        /// `float2(size.width, size.height)`.
        @_alwaysEmitIntoClient
        public static func float2(_ size: CGSize) -> Argument {
            _float2(Float(size.width), Float(size.height))
        }

        /// Returns an argument representing the MSL value
        /// `float2(vector.dx, vector.dy)`.
        @_alwaysEmitIntoClient
        public static func float2(_ vector: CGVector) -> Argument {
            _float2(Float(vector.dx), Float(vector.dy))
        }

        /// Returns an argument for an array of floating-point values.
        ///
        /// The MSL function receives the array as two parameters,
        /// `device const float *ptr` and `int count`.
        public static func floatArray(_ array: [Float]) -> Argument {
            Argument(storage: .floatArray(array))
        }

        /// The bounding rectangle of the shape or view using the shader,
        /// represented in MSL as `float4(x, y, width, height)`.
        ///
        /// This argument requires a natural bounding rectangle. For example,
        /// it has an undefined value for filter effects drawn into a
        /// ``GraphicsContext``.
        public static var boundingRect: Argument {
            Argument(storage: .boundsRect)
        }

        /// Returns an argument for a color. The MSL function receives a
        /// premultiplied `half4` value in the target color space.
        public static func color(_ color: Color) -> Argument {
            Argument(storage: .color(color))
        }

        /// Returns an argument for an array of colors.
        ///
        /// The MSL function receives the array as two parameters,
        /// `device const half4 *ptr` and `int count`.
        public static func colorArray(_ array: [Color]) -> Argument {
            Argument(storage: .colorArray(array))
        }

        /// Returns an argument for an image. The MSL function receives a
        /// `texture2d<half>` value. Each shader supports one image argument.
        public static func image(_ image: Image) -> Argument {
            Argument(storage: .image(image))
        }

        /// Returns an argument for a block of data.
        ///
        /// The MSL function receives the data as two parameters,
        /// `device const void *ptr` and `int size_in_bytes`.
        public static func data(_ data: Data) -> Argument {
            Argument(storage: .data(data))
        }
    }

    // MARK: - Shader.Options

    package struct Options: OptionSet, Sendable {
        package let rawValue: UInt32

        package init(rawValue: UInt32) {
            self.rawValue = rawValue
        }

        package static let dithersColor: Options = .init(rawValue: 1 << 0)

        package static let colorFilter: Options = .init(rawValue: 1 << 1)

        package static let distortionFilter: Options = .init(rawValue: 1 << 2)

        package static let alphaOnlyLayer: Options = .init(rawValue: 1 << 3)
    }

    /// The function that the shader calls.
    public var function: ShaderFunction

    /// The uniform argument values passed to the shader function.
    public var arguments: [Argument]

    package var options: Options = []

    /// Whether to add dither noise when converting the returned color to the
    /// output bit depth.
    ///
    /// Dithering can reduce visible banding in smooth gradients.
    public var dithersColor: Bool {
        get { options.contains(.dithersColor) }
        set { options.setValue(newValue, for: .dithersColor) }
    }

    package var alphaOnlyLayer: Bool {
        get { options.contains(.alphaOnlyLayer) }
        set { options.setValue(newValue, for: .alphaOnlyLayer) }
    }

    /// Creates a shader from a function and the uniform argument values
    /// to bind to it.
    public init(function: ShaderFunction, arguments: [Argument]) {
        self.function = function
        self.arguments = arguments
    }

    // MARK: - Shader.ResolvedShader

    package struct ResolvedShader: Equatable, @unchecked Sendable {
        package var rbShader: ORBShader?

        package var maxSampleOffset: CGSize

        package var options: Options

        package init(
            rbShader: ORBShader? = nil,
            maxSampleOffset: CGSize,
            options: Shader.Options
        ) {
            self.rbShader = rbShader
            self.maxSampleOffset = maxSampleOffset
            self.options = options
        }
    }

    private func makeRBShader(in environment: EnvironmentValues?) -> ORBShader {
        let shader = ORBShader(library: function.library.rbLibrary, function: function.name)
        for (index, argument) in arguments.enumerated() {
            argument.apply(to: shader, at: UInt(index), environment: environment)
        }
        return shader
    }

    func resolve(in environment: EnvironmentValues, maxSampleOffset: CGSize = .zero, enabled: Bool = true) -> ResolvedShader {
        guard enabled else {
            return ResolvedShader(maxSampleOffset: .zero, options: [])
        }
        return ResolvedShader(rbShader: makeRBShader(in: environment), maxSampleOffset: maxSampleOffset, options: options)
    }
}

// MARK: - Shader.UsageType

@available(OpenSwiftUI_v6_0, *)
@available(watchOS, unavailable) // @_spi_available(watchOS, introduced: 11.0)
extension Shader {
    /// Attempts to compile a shader function asynchronously to reduce delays
    /// on its first use.
    ///
    /// A shader must compile for the current GPU before it can render.
    /// Compilation normally occurs on first use and can delay that frame.
    /// Call this method in advance to prepare the function for rendering.
    ///
    /// Select the usage type that matches how you will render the shader.
    /// Bind arguments of the same types you will supply when rendering.
    /// Array and data arguments can be empty during compilation.
    ///
    /// This example compiles a fill shader when the app launches.
    ///
    ///     Task {
    ///         let shader = ShaderLibrary.example(.color(.clear), .float(0))
    ///         try await shader.compile(as: .shapeStyle)
    ///     }
    ///
    /// The function takes a color and a number. Supply the actual values
    /// when you use the shader to fill the circle.
    ///
    ///     Circle().fill(
    ///         ShaderLibrary.example(.color(.orange), .float(32)))
    ///
    /// - Parameter type: How the shader will be used for rendering.
    /// - Throws: An error that describes why compilation failed.
    public func compile(as type: UsageType) async throws {
        #if canImport(Dispatch)
        guard let device = ORBDevice.sharedDefault() else { return }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            let shader = makeRBShader(in: nil)
            shader.type = type.base
            device.compileShader(shader, completionQueue: .main) { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
        #endif
    }

    /// The ways a shader can be used to render.
    public struct UsageType: Hashable, Sendable {
        var base: Int32

        /// The shader is used as a ``ShapeStyle``.
        public static let shapeStyle = UsageType(base: 0)

        /// The shader is used as a color effect.
        public static let colorEffect = UsageType(base: 1)

        /// The shader is used as a geometric distortion effect.
        public static let distortionEffect = UsageType(base: 3)

        /// The shader is used as a layer effect.
        public static let layerEffect = UsageType(base: 2)
    }
}

extension Shader: Paint {
    package func rbShader(in environment: EnvironmentValues) -> ORBShader? {
        makeRBShader(in: environment)
    }

    func resolvePaint(in environment: EnvironmentValues) -> ResolvedShader {
        resolve(in: environment)
    }

    func fallbackColor(in environment: EnvironmentValues) -> Color? { nil }
}

// MARK: - View + Shader Effects

@available(OpenSwiftUI_v5_0, *)
@available(watchOS, unavailable) // @_spi_available(watchOS, introduced: 10.0)
extension View {
    /// Applies a shader to the color of each pixel in this view.
    ///
    /// A color effect uses an MSL function with this signature.
    ///
    ///     [[ stitchable ]] half4 name(float2 position, half4 color, args...)
    ///
    /// The function receives a pixel's position in user coordinates and
    /// its premultiplied source color in the destination color space.
    /// The remaining parameters match the bound uniform arguments.
    /// Return the modified color.
    ///
    /// Views backed by AppKit or UIKit may display a placeholder and log
    /// a warning when used in a filtered layer.
    ///
    /// - Parameters:
    ///   - shader: The shader to apply as a color filter.
    ///   - isEnabled: Whether the effect is enabled.
    /// - Returns: A view that renders with the shader applied as a color filter.
    nonisolated public func colorEffect(_ shader: Shader, isEnabled: Bool = true) -> some View {
        var shader = shader
        shader.options.insert(.colorFilter)
        return layerEffect(shader, maxSampleOffset: .zero, isEnabled: isEnabled)
    }

    /// Applies a shader that changes the position of pixels in this view.
    ///
    /// A distortion effect uses an MSL function with this signature.
    ///
    ///     [[ stitchable ]] float2 name(float2 position, args...)
    ///
    /// The function receives the destination pixel's position in user
    /// coordinates. The remaining parameters match the bound uniform
    /// arguments. Return the source pixel's position in user coordinates.
    ///
    /// Views backed by AppKit or UIKit may display a placeholder and log
    /// a warning when used in a filtered layer.
    ///
    /// - Parameters:
    ///   - shader: The shader to apply as a distortion effect.
    ///   - maxSampleOffset: The maximum distance on each axis between a
    ///     destination position and the source position returned by the shader
    ///     across all pixels.
    ///   - isEnabled: Whether the effect is enabled.
    /// - Returns: A view that renders with the shader applied as a distortion
    ///   effect.
    nonisolated public func distortionEffect(
        _ shader: Shader,
        maxSampleOffset: CGSize,
        isEnabled: Bool = true
    ) -> some View {
        var shader = shader
        shader.options.insert(.distortionFilter)
        return layerEffect(shader, maxSampleOffset: maxSampleOffset, isEnabled: isEnabled)
    }

    /// Applies a shader to the rasterized contents of this view.
    ///
    /// A layer effect uses an MSL function with this signature.
    ///
    ///     [[ stitchable ]] half4 name(float2 position,
    ///                                  OpenSwiftUI::Layer layer, args...)
    ///
    /// The function receives the destination pixel's position in user
    /// coordinates and a region of the rasterized view. The remaining
    /// parameters match the bound uniform arguments.
    ///
    /// The `OpenSwiftUI_Metal.h` header defines `OpenSwiftUI::Layer`.
    /// Its `sample(float2)` method samples the source layer with linear
    /// filtering and returns a premultiplied RGBA color. Use one or more
    /// samples to calculate the color of the destination pixel.
    ///
    /// Views backed by AppKit or UIKit may display a placeholder and log
    /// a warning when used in a filtered layer.
    ///
    /// - Parameters:
    ///   - shader: The shader to apply as a layer effect.
    ///   - maxSampleOffset: The maximum distance on each axis from the
    ///     destination position to any position sampled by the shader.
    ///   - isEnabled: Whether the effect is enabled.
    /// - Returns: A view that renders with the shader applied as a layer effect.
    nonisolated public func layerEffect(
        _ shader: Shader,
        maxSampleOffset: CGSize,
        isEnabled: Bool = true
    ) -> some View {
        modifier(_ShaderFilterEffect(shader: shader, maxSampleOffset: maxSampleOffset, enabled: isEnabled))
    }
}

// MARK: - _ShaderFilterEffect

@available(OpenSwiftUI_v5_0, *)
@available(watchOS, unavailable) // @_spi_available(watchOS, introduced: 10.0)
public struct _ShaderFilterEffect: MultiViewModifier, PrimitiveViewModifier, Sendable {
    package var shader: Shader

    package var maxSampleOffset: CGSize

    package var enabled: Bool

    package init(shader: Shader, maxSampleOffset: CGSize, enabled: Bool) {
        self.shader = shader
        self.maxSampleOffset = maxSampleOffset
        self.enabled = enabled
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        let effect = Attribute(
            ResolvedEffect(modifier: modifier.value, environment: inputs.environment)
        )
        return Shader.ResolvedShader.makeRendererEffect(effect: _GraphValue(effect), inputs: inputs, body: body)
    }

    private struct ResolvedEffect: StatefulRule, AsyncAttribute {
        @Attribute var modifier: _ShaderFilterEffect
        @Attribute var environment: EnvironmentValues
        let tracker = PropertyList.Tracker()

        typealias Value = Shader.ResolvedShader

        func updateValue() {
            let (modifier, modifierChanged) = $modifier.changedValue()
            let environment = environment
            guard !hasValue || modifierChanged || tracker.hasDifferentUsedValues(environment.plist) else {
                return
            }
            tracker.reset()
            let tracked = EnvironmentValues(environment.plist, tracker: tracker)
            value = modifier.shader.resolve(in: tracked, maxSampleOffset: modifier.maxSampleOffset, enabled: modifier.enabled)
        }
    }
}

// MARK: - Shader.ResolvedShader + ProtobufMessage

extension Shader.ResolvedShader: ProtobufMessage {
    package func encode(to encoder: inout ProtobufEncoder) throws {
        if let rbShader {
            try encoder.messageField(1) { attachment in
                try attachment.encodeAttachedValue(key: rbShader) {
                    try rbShader.encodedData(for: ORBArchiveDelegate(0))
                }
            }
        }
        try encoder.messageField(2, maxSampleOffset, defaultValue: .zero)
        encoder.uintField(3, UInt(options.rawValue))
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        self.init(maxSampleOffset: .zero, options: [])
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1:
                rbShader = try decoder.messageField(field) { attachment in
                    while let item = try attachment.nextField() {
                        if item.tag == 2 {
                            let data = try attachment.dataField(item)
                            if let shader = try ORBShader.decodedObject(with: data, delegate: ORBArchiveDelegate(0)) as? ORBShader {
                                return shader
                            }
                            throw ProtobufDecoder.DecodingError.failed
                        }
                        try attachment.skipField(item)
                    }
                    throw ProtobufDecoder.DecodingError.failed
                }
            case 2: maxSampleOffset = try decoder.messageField(field)
            case 3: options = .init(rawValue: try decoder.uint32Field(field))
            default: try decoder.skipField(field)
            }
        }
    }
}

// MARK: - Shader.ResolvedShader + ResolvedPaint

extension Shader.ResolvedShader: ResolvedPaint {
    package func draw(path: Path, style: PathDrawingStyle, in context: GraphicsContext, bounds: CGRect?) {
        context.draw(path, with: .shader(self, bounds ?? path.boundingRect), style: style)
    }

    package var isCALayerCompatible: Bool { false }

    package static var leafProtobufTag: CodableResolvedPaint.Tag? { .shader }

    package var rbFillFlags: ORBShaderFillFlags {
        options.contains(.dithersColor) ? .dithersColor : []
    }
}

// MARK: - Shader.ResolvedShader + Animatable

extension Shader.ResolvedShader: Animatable {
    package typealias AnimatableData = ShaderVectorData

    package var animatableData: ShaderVectorData {
        get { ShaderVectorData(rbShader: rbShader) }
        set { rbShader = newValue.updating(rbShader: rbShader) }
    }
}

// MARK: - Shader.ResolvedShader + RendererEffect

extension Shader.ResolvedShader: RendererEffect {
    package func effectValue(size: CGSize) -> DisplayList.Effect {
        .filter(.shader(.init(shader: self, size: size)))
    }

    package var rbFilterFlags: ORBShaderFilterFlags {
        var flags: ORBShaderFilterFlags = []
        if options.contains(.colorFilter) {
            flags.insert(.color)
        } else if options.contains(.distortionFilter) {
            flags.insert(.distortion)
        }
        if options.contains(.dithersColor) {
            flags.insert(.dithersColor)
        }
        if options.contains(.alphaOnlyLayer) {
            flags.insert(.alphaOnlyLayer)
        }
        return flags
    }
}

// MARK: - Shader.Argument + RenderBox

extension Shader.Argument {
    @inline(__always)
    fileprivate func apply(to shader: ORBShader, at index: UInt, environment: EnvironmentValues?) {
        func setArray<T>(_ values: [T], type: UInt32) {
            values.withUnsafeBytes { bytes in
                shader.setBytes(bytes.baseAddress, at: index, type: type, count: UInt(values.count), flags: 3)
            }
        }
        switch storage {
        case let .float(x):
            shader.setArgument(x, at: index, type: 1)
        case let .float2(x, y):
            shader.setArgument((x, y), at: index, type: 2)
        case let .float3(x, y, z):
            shader.setArgument((x, y, z), at: index, type: 3)
        case let .float4(x, y, z, w):
            shader.setArgument((x, y, z, w), at: index, type: 4)
        case let .floatArray(array):
            setArray(array, type: 1)
        case let .color(color):
            let resolved = environment.map { color.resolve(in: $0).rbColor(in: .linearSRGB) } ?? .clear
            shader.setArgument(resolved, at: index, type: 5)
            shader.setColorSpace(.linearSRGB, at: index)
        case let .colorArray(colors):
            if let environment {
                setArray(colors.map { $0.resolve(in: environment).rbColor(in: .linearSRGB) }, type: 5)
                shader.setColorSpace(.linearSRGB, at: index)
            } else {
                shader.setBytes(nil, at: index, type: 5, count: 0, flags: 3)
            }
        case let .image(image):
            guard let environment else {
                shader.setArgument(ORBImage(type: 0, data: nil), at: index, type: 7)
                return
            }
            let resolved = image.resolve(in: ImageResolutionContext(environment: environment)).image
            switch resolved.contents {
            case let .ioSurface(surface):
                withExtendedLifetime(surface) {
                    shader.setArgument(ORBImage(surface: surface), at: index, type: 7)
                }
            case let .cgImage(bitmap):
                withExtendedLifetime(bitmap) {
                    shader.setArgument(ORBImage(bitmap), at: index, type: 7)
                }
            case .vectorGlyph, .vectorLayer:
                if let bitmap = resolved.render(at: resolved.size) {
                    withExtendedLifetime(bitmap) {
                        shader.setArgument(ORBImage(bitmap), at: index, type: 7)
                    }
                }
            default:
                break
            }
        case let .data(data):
            if environment != nil {
                shader.setData(data, at: index, type: 0, flags: 3)
            } else {
                shader.setBytes(nil, at: index, type: 0, count: 0, flags: 3)
            }
        case .boundsRect:
            shader.setBytes(nil, at: index, type: 6, count: 1, flags: 0)
        }
    }
}

extension ORBShader {
    @inline(__always)
    fileprivate func setArgument<T>(_ value: T, at index: UInt, type: UInt32, flags: UInt32 = 0) {
        withUnsafeBytes(of: value) { bytes in
            setBytes(bytes.baseAddress, at: index, type: type, count: 1, flags: flags)
        }
    }
}

// MARK: - ShaderVectorData

package struct ShaderVectorData: VectorArithmetic {
    enum Element: Equatable {
        case float(Float)
        case float2(Float, Float)
        case float3(Float, Float, Float)
        case float4(Float, Float, Float, Float)
        case array([Float])
        case zero

        mutating func scale(by rhs: Double) {
            let factor = Float(rhs)
            switch self {
            case let .float(x):
                self = .float(x * factor)
            case let .float2(x, y):
                self = .float2(x * factor, y * factor)
            case let .float3(x, y, z):
                self = .float3(x * factor, y * factor, z * factor)
            case let .float4(x, y, z, w):
                self = .float4(x * factor, y * factor, z * factor, w * factor)
            case let .array(values):
                self = .array(values.map { $0 * factor })
            case .zero:
                break
            }
        }

        var magnitudeSquared: Double {
            let squared: Float
            switch self {
            case let .float(x):
                squared = x * x
            case let .float2(x, y):
                squared = x * x + y * y
            case let .float3(x, y, z):
                squared = x * x + y * y + z * z
            case let .float4(x, y, z, w):
                squared = x * x + y * y + z * z + w * w
            case let .array(values):
                squared = values.reduce(0) { $0 + $1 * $1 }
            case .zero:
                squared = 0
            }
            return Double(squared)
        }

        static func += (lhs: inout Element, rhs: Element) {
            switch (lhs, rhs) {
            case let (.float(x), .float(a)):
                lhs = .float(x + a)
            case let (.float2(x, y), .float2(a, b)):
                lhs = .float2(x + a, y + b)
            case let (.float3(x, y, z), .float3(a, b, c)):
                lhs = .float3(x + a, y + b, z + c)
            case let (.float4(x, y, z, w), .float4(a, b, c, d)):
                lhs = .float4(x + a, y + b, z + c, w + d)
            case let (.array(values), .array(other)) where values.count == other.count:
                lhs = .array(zip(values, other).map(+))
            default:
                break
            }
        }

        static func -= (lhs: inout Element, rhs: Element) {
            switch (lhs, rhs) {
            case let (.float(x), .float(a)):
                lhs = .float(x - a)
            case let (.float2(x, y), .float2(a, b)):
                lhs = .float2(x - a, y - b)
            case let (.float3(x, y, z), .float3(a, b, c)):
                lhs = .float3(x - a, y - b, z - c)
            case let (.float4(x, y, z, w), .float4(a, b, c, d)):
                lhs = .float4(x - a, y - b, z - c, w - d)
            case let (.array(values), .array(other)) where values.count == other.count:
                lhs = .array(zip(values, other).map(-))
            case (.zero, _):
                lhs = rhs
                lhs.scale(by: -1)
            default:
                break
            }
        }
    }

    var elements: [Element]

    package static let zero = ShaderVectorData(rbShader: nil)

    init(rbShader: ORBShader?) {
        guard let rbShader else {
            elements = []
            return
        }
        elements = (0..<rbShader.numberOfArguments).map { index in
            let argument = rbShader.argument(at: index)
            let bytes = argument.bytes?.assumingMemoryBound(to: Float.self)
            if argument.count == 1 {
                guard let bytes else { return .zero }
                switch argument.type {
                case 1: return .float(bytes[0])
                case 2: return .float2(bytes[0], bytes[1])
                case 3: return .float3(bytes[0], bytes[1], bytes[2])
                case 4, 5: return .float4(bytes[0], bytes[1], bytes[2], bytes[3])
                default: return .zero
                }
            } else {
                let count: Int
                switch argument.type {
                case 1: count = Int(argument.count)
                case 5: count = 4 * Int(argument.count)
                default: return .zero
                }
                guard count == 0 || bytes != nil else { return .zero }
                return .array(Array(UnsafeBufferPointer(start: bytes, count: count)))
            }
        }
    }

    func updating(rbShader: ORBShader?) -> ORBShader? {
        guard let rbShader else { return nil }
        let shader = rbShader.copy() as! ORBShader
        for (offset, element) in elements.prefix(Int(rbShader.numberOfArguments)).enumerated() {
            let index = UInt(offset)
            let argument = rbShader.argument(at: index)
            switch (argument.type, element) {
            case (1, let .float(x)):
                shader.setArgument(x, at: index, type: 1, flags: argument.flags)
            case (2, let .float2(x, y)):
                shader.setArgument((x, y), at: index, type: 2, flags: argument.flags)
            case (3, let .float3(x, y, z)):
                shader.setArgument((x, y, z), at: index, type: 3, flags: argument.flags)
            case (1, let .float4(x, y, z, w)), (5, let .float4(x, y, z, w)):
                shader.setArgument((x, y, z, w), at: index, type: argument.type, flags: argument.flags)
            case (1, let .array(values)), (5, let .array(values)):
                let count = argument.type == 5 ? values.count / 4 : values.count
                values.withUnsafeBytes { bytes in
                    shader.setBytes(bytes.baseAddress, at: index, type: argument.type, count: UInt(count), flags: argument.flags)
                }
            default:
                break
            }
        }
        return shader
    }

    package static func += (lhs: inout ShaderVectorData, rhs: ShaderVectorData) {
        let count = lhs.elements.count
        if count == rhs.elements.count {
            for index in 0 ..< count {
                lhs.elements[index] += rhs.elements[index]
            }
        } else if count == 0 {
            lhs = rhs
        }
    }

    package static func -= (lhs: inout ShaderVectorData, rhs: ShaderVectorData) {
        let count = lhs.elements.count
        if count == rhs.elements.count {
            for index in 0 ..< count {
                lhs.elements[index] -= rhs.elements[index]
            }
        } else if count == 0 {
            lhs = rhs
            lhs.scale(by: -1)
        }
    }

    package static func + (lhs: ShaderVectorData, rhs: ShaderVectorData) -> ShaderVectorData {
        var result = lhs
        result += rhs
        return result
    }

    package static func - (lhs: ShaderVectorData, rhs: ShaderVectorData) -> ShaderVectorData {
        var result = lhs
        result -= rhs
        return result
    }

    package mutating func scale(by rhs: Double) {
        for index in elements.indices {
            elements[index].scale(by: rhs)
        }
    }

    package var magnitudeSquared: Double {
        elements.reduce(0) { $0 + $1.magnitudeSquared }
    }
}
