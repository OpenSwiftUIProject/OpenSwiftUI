//
//  DrawingGroupEffect.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 13DB74067CC303A724F4EF8CA51D6069 (SwiftUICore)

import OpenAttributeGraphShims
import OpenCoreGraphicsShims

// MARK: - _DrawingGroupEffect

/// A view that composites its content directly into an image that is
/// then drawn to the final destination in a single operation. Views
/// backed by native platform views will not render into the image,
/// they will log a warning and display a placeholder image to
/// highlight the error.
@available(OpenSwiftUI_v1_0, *)
nonisolated public struct _DrawingGroupEffect:
    ViewModifier,
    MultiViewModifier,
    PrimitiveViewModifier,
    Equatable
{
    package var rasterizationOptions: RasterizationOptions

    /// Whether the alpha channel of the content view is fully opaque.
    /// If true (i.e. opaque alpha) performance may be improved, but
    /// the result of outputting non-opaque pixels is undefined.
    public var isOpaque: Bool {
        get { rasterizationOptions.isOpaque }
        set { rasterizationOptions.isOpaque = newValue }
    }

    /// The working color space and storage format of the image.
    public var colorMode: ColorRenderingMode {
        get { rasterizationOptions.colorMode }
        set { rasterizationOptions.colorMode = newValue }
    }

    public init(
        opaque: Bool = false,
        colorMode: ColorRenderingMode = .nonLinear
    ) {
        var options = RasterizationOptions(colorMode: colorMode)
        options.isAccelerated = true
        options.isOpaque = opaque
        rasterizationOptions = options
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var newInputs = inputs
        newInputs.transform = Attribute(
            ResetPositionTransform(
                position: inputs.animatedPosition(),
                transform: inputs.transform
            )
        )
        let origin = ViewGraph.current.$zeroPoint
        newInputs.position = origin
        newInputs.containerPosition = origin
        newInputs.size = Attribute(
            RoundedSize(
                position: inputs.position,
                size: inputs.size,
                pixelLength: inputs.pixelLength
            )
        )
        if !newInputs.usingGraphicsRenderer {
            newInputs.usingGraphicsRenderer = true
            newInputs.environment = Attribute(
                ChildEnvironment(environment: newInputs.environment)
            )
        }
        var outputs = body(_Graph(), newInputs)
        if inputs.preferences.requiresDisplayList {
            let identity = DisplayList.Identity()
            inputs.pushIdentity(identity)
            outputs.displayList = Attribute(
                DrawingGroupDisplayList(
                    identity: identity,
                    effect: modifier.value,
                    position: inputs.animatedPosition(),
                    size: inputs.animatedCGSize(),
                    transform: inputs.transform,
                    containerPosition: inputs.containerPosition,
                    content: .init(outputs.displayList),
                    contentSeed: .init(),
                    lastBounds: .infinite,
                    hasList: false
                )
            )
        }
        return outputs
    }

    private struct ChildEnvironment: Rule {
        @Attribute var environment: EnvironmentValues

        var value: EnvironmentValues {
            var environment = environment
            environment.backgroundMaterial = nil
            return environment
        }
    }
}

@available(*, unavailable)
extension _DrawingGroupEffect: Sendable {}

// MARK: - View + drawingGroup

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Composites this view's contents into an offscreen image before final
    /// display.
    ///
    /// The `drawingGroup(opaque:colorMode:)` modifier flattens a subtree of
    /// views into a single view before rendering it.
    ///
    /// In the example below, the contents of the view are composited to a
    /// single bitmap; the bitmap is then displayed in place of the view:
    ///
    ///     VStack {
    ///         ZStack {
    ///             Text("DrawingGroup")
    ///                 .foregroundColor(.black)
    ///                 .padding(20)
    ///                 .background(Color.red)
    ///             Text("DrawingGroup")
    ///                 .blur(radius: 2)
    ///         }
    ///         .font(.largeTitle)
    ///         .compositingGroup()
    ///         .opacity(1.0)
    ///     }
    ///      .background(Color.white)
    ///      .drawingGroup()
    ///
    /// > Note: Views backed by native platform views may not render into the
    ///   image. Instead, they log a warning and display a placeholder image to
    ///   highlight the error.
    ///
    /// ![A screenshot showing the effects on several stacks configured as a
    /// drawing group.](OpenSwiftUI-View-drawingGroup)
    ///
    /// - Parameters:
    ///   - opaque: A Boolean value that indicates whether the image is opaque.
    ///     The default is `false`; if set to `true`, the alpha channel of the
    ///     image must be `1`.
    ///   - colorMode: One of the working color space and storage formats
    ///     defined in ``ColorRenderingMode``. The default is
    ///     ``ColorRenderingMode/nonLinear``.
    ///
    /// - Returns: A view that composites this view's contents into an offscreen
    ///   image before display.
    nonisolated public func drawingGroup(
        opaque: Bool = false,
        colorMode: ColorRenderingMode = .nonLinear
    ) -> some View {
        modifier(_DrawingGroupEffect(opaque: opaque, colorMode: colorMode))
    }
}

// MARK: - _DrawingGroupEffect + Rasterization Options

@available(OpenSwiftUI_v2_0, *)
extension _DrawingGroupEffect {
    package var _rendersAsynchronously: Bool {
        get { rasterizationOptions.rendersAsynchronously }
        set { rasterizationOptions.rendersAsynchronously = newValue }
    }
}

@_spi(Private)
@available(OpenSwiftUI_v3_0, *)
extension _DrawingGroupEffect {
    public var rbColorMode: Int32? {
        get { rasterizationOptions.rbColorMode }
        set { rasterizationOptions.rbColorMode = newValue }
    }

    public var rendersFirstFrameAsynchronously: Bool {
        get { rasterizationOptions.rendersFirstFrameAsynchronously }
        set { rasterizationOptions.rendersFirstFrameAsynchronously = newValue }
    }

    public var isAccelerated: Bool {
        get { rasterizationOptions.isAccelerated }
        set { rasterizationOptions.isAccelerated = newValue }
    }
}

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
extension _DrawingGroupEffect {
    public var allowsPackedDrawable: Bool {
        get { rasterizationOptions.allowsPackedDrawable }
        set { rasterizationOptions.allowsPackedDrawable = newValue }
    }
}

// MARK: - DrawingGroupDisplayList

private struct DrawingGroupDisplayList: StatefulRule, AsyncAttribute {
    let identity: DisplayList.Identity
    @Attribute var effect: _DrawingGroupEffect
    @Attribute var position: CGPoint
    @Attribute var size: CGSize
    @Attribute var transform: ViewTransform
    @Attribute var containerPosition: CGPoint
    @OptionalAttribute var content: DisplayList?
    var contentSeed: DisplayList.Seed
    var lastBounds: CGRect
    var hasList: Bool

    typealias Value = DisplayList

    mutating func updateValue() {
        let (content, contentChanged) = $content?.changedValue() ?? (.init(), hasList)
        hasList = !content.isEmpty
        guard hasList else {
            value = .init()
            return
        }

        let (effect, effectChanged) = $effect.changedValue()
        let (size, sizeChanged) = $size.changedValue()
        let (position, positionChanged) = $position.changedValue()
        let (transform, transformChanged) = $transform.changedValue()
        var flattenedContentChanged = contentChanged || effectChanged || sizeChanged

        if sizeChanged || positionChanged || transformChanged {
            let localBounds = CGRect(origin: .zero, size: size)
            let newBounds: CGRect
            let visibleRect = transform
                .withPosition(position)
                .containingScrollGeometry?
                .visibleRect
            if let visibleRect,
               visibleRect.width <= size.width
                || visibleRect.height <= size.height
            {
                newBounds = localBounds.intersection(visibleRect)
            } else {
                newBounds = localBounds
            }
            if newBounds != lastBounds {
                lastBounds = newBounds
                flattenedContentChanged = true
            }
        }

        guard !lastBounds.isEmpty else {
            value = .init()
            return
        }

        let (containerPosition, containerPositionChanged) =
            $containerPosition.changedValue()
        guard flattenedContentChanged
            || positionChanged
            || containerPositionChanged
            || !hasValue
        else {
            return
        }

        let version = DisplayList.Version(forUpdate: ())
        if flattenedContentChanged {
            contentSeed = DisplayList.Seed(version)
        }
        let frame = CGRect(
            origin: lastBounds.origin + (position - containerPosition),
            size: lastBounds.size
        )
        let flattened = DisplayList.Content(
            .flattened(content, lastBounds.origin, effect.rasterizationOptions),
            seed: contentSeed
        )
        value = DisplayList(
            DisplayList.Item(
                .content(flattened),
                frame: frame,
                identity: identity,
                version: version
            )
        )
    }
}
