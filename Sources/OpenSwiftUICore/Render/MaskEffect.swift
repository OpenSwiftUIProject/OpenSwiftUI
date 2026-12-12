//
//  MaskEffect.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 54E6DAD00141A3A8A16D035537438F55 (SwiftUICore)

import OpenAttributeGraphShims
import OpenCoreGraphicsShims

// MARK: - View + mask(alignment:_:)

@available(OpenSwiftUI_v3_0, *)
extension View {
    /// Masks this view using the alpha channel of the given view.
    ///
    /// Use `mask(alignment:_:)` when you want to apply the alpha (opacity)
    /// value of another view to the current view.
    ///
    /// This example shows an image masked by a rectangle with 10% opacity.
    ///
    ///     Image(systemName: "envelope.badge.fill")
    ///         .foregroundColor(Color.blue)
    ///         .font(.system(size: 128, weight: .regular))
    ///         .mask {
    ///             Rectangle().opacity(0.1)
    ///         }
    ///
    /// ![A screenshot of a view masked by a rectangle with 10%
    /// opacity.](OpenSwiftUI-View-mask)
    ///
    /// - Parameters:
    ///     - alignment: The alignment for `mask` in relation to this view.
    ///     - mask: The view whose alpha the rendering system applies to
    ///       the specified view.
    @inlinable
    nonisolated public func mask<Mask>(
        alignment: Alignment = .center,
        @ViewBuilder _ mask: () -> Mask
    ) -> some View where Mask: View {
        modifier(_MaskAlignmentEffect(alignment: alignment, mask: mask()))
    }
}

// MARK: - _MaskAlignmentEffect

@available(OpenSwiftUI_v3_0, *)
@frozen
nonisolated public struct _MaskAlignmentEffect<Mask>: ViewModifier, MultiViewModifier, PrimitiveViewModifier where Mask: View {
    public var alignment: Alignment

    public var mask: Mask

    @inlinable
    public init(alignment: Alignment, mask: Mask) {
        self.mask = mask
        self.alignment = alignment
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        func makeMask(inputs: _ViewInputs) -> _ViewOutputs {
            Mask.makeDebuggableView(view: modifier[offset: { .of(&$0.mask) }], inputs: inputs)
        }

        return .makeMaskView(
            inputs: inputs,
            contentBody: { body(_Graph(), $0) },
            maskBody: makeMask,
            outputsFromMask: false,
            mayUseForegroundColor: true,
            alignment: modifier[offset: { .of(&$0.alignment) }].value
        )
    }

    public typealias Body = Never
}

@available(*, unavailable)
extension _MaskAlignmentEffect: Sendable {}

// MARK: - View + mask(_:)

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Masks this view using the alpha channel of the given view.
    ///
    /// Use `mask(_:)` when you want to apply the alpha (opacity) value of
    /// another view to the current view.
    ///
    /// This example shows an image masked by a rectangle with 10% opacity.
    ///
    ///     Image(systemName: "envelope.badge.fill")
    ///         .foregroundColor(Color.blue)
    ///         .font(.system(size: 128, weight: .regular))
    ///         .mask(Rectangle().opacity(0.1))
    ///
    /// ![A screenshot of a view masked by a rectangle with 10%
    /// opacity.](OpenSwiftUI-View-mask)
    ///
    /// - Parameter mask: The view whose alpha the rendering system applies to
    ///   the specified view.
    @available(iOS, deprecated: 100000.0, message: "Use overload where mask accepts a @ViewBuilder instead.")
    @available(macOS, deprecated: 100000.0, message: "Use overload where mask accepts a @ViewBuilder instead.")
    @available(tvOS, deprecated: 100000.0, message: "Use overload where mask accepts a @ViewBuilder instead.")
    @available(watchOS, deprecated: 100000.0, message: "Use overload where mask accepts a @ViewBuilder instead.")
    @available(visionOS, deprecated: 100000.0, message: "Use overload where mask accepts a @ViewBuilder instead.")
    @inlinable
    nonisolated public func mask<Mask>(_ mask: Mask) -> some View where Mask: View {
        modifier(_MaskEffect(mask: mask))
    }
}

// MARK: - _MaskEffect

@available(OpenSwiftUI_v1_0, *)
@frozen
nonisolated public struct _MaskEffect<Mask>: ViewModifier, MultiViewModifier, PrimitiveViewModifier where Mask: View {
    public var mask: Mask

    @inlinable
    public init(mask: Mask) {
        self.mask = mask
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        func makeMask(inputs: _ViewInputs) -> _ViewOutputs {
            Mask.makeDebuggableView(view: modifier[offset: { .of(&$0.mask) }], inputs: inputs)
        }

        return .makeMaskView(
            inputs: inputs,
            contentBody: { body(_Graph(), $0) },
            maskBody: makeMask,
            outputsFromMask: false,
            mayUseForegroundColor: true,
            alignment: nil
        )
    }

    public typealias Body = Never
}

@available(OpenSwiftUI_v1_0, *)
extension _MaskEffect: Equatable where Mask: Equatable {}

@available(*, unavailable)
extension _MaskEffect: Sendable {}

// MARK: - _ViewOutputs + makeMaskView

extension _ViewOutputs {
    static func makeMaskView(
        inputs: _ViewInputs,
        contentBody: (_ViewInputs) -> _ViewOutputs,
        maskBody: (_ViewInputs) -> _ViewOutputs,
        outputsFromMask: Bool,
        mayUseForegroundColor: Bool,
        alignment: Attribute<Alignment>?
    ) -> _ViewOutputs {
        let requiresDisplayList = inputs.preferences.requiresDisplayList
        var contentInputs = inputs
        contentInputs.base.pushStableIndex(0)
        let geometry: Attribute<ViewGeometry>?
        if inputs.needsGeometry {
            contentInputs.requestsLayoutComputer = true
            contentInputs.containerPosition = inputs.animatedPosition()
            geometry = Attribute(SecondaryLayerGeometryQuery(
                alignment: .init(alignment),
                layoutDirection: inputs.layoutDirection,
                primaryPosition: inputs.position,
                primarySize: inputs.size
            ))
        } else {
            geometry = nil
        }

        var maskInputs = contentInputs
        maskInputs.base.pushStableIndex(1)
        if let geometry {
            maskInputs.position = geometry.origin()
            maskInputs.size = geometry.size()
        }
        // Only the primary view contributes preferences and responders.
        maskInputs.preferences.keys = .init()
        maskInputs.preferences.requiresDisplayList = requiresDisplayList
        if outputsFromMask {
            swap(&contentInputs, &maskInputs)
        }
        if mayUseForegroundColor {
            maskInputs.environment = Attribute(MaskDefaultForeground(environment: inputs.environment))
        }

        var contentOutputs = contentBody(contentInputs)
        var maskOutputs = maskBody(maskInputs)
        let displayList: Attribute<DisplayList>?
        if requiresDisplayList {
            let identity = DisplayList.Identity()
            inputs.pushIdentity(identity)
            displayList = Attribute(MaskDisplayList(
                identity: identity,
                position: inputs.animatedPosition(),
                size: inputs.animatedCGSize(),
                containerPosition: inputs.containerPosition,
                contentList: .init(contentOutputs.displayList),
                maskList: .init(maskOutputs.displayList),
                options: inputs.displayListOptions
            ))
        } else {
            displayList = nil
        }

        if outputsFromMask {
            swap(&contentOutputs, &maskOutputs)
        }
        geometry?.mutateBody(as: SecondaryLayerGeometryQuery.self, invalidating: true) { query in
            query.$primaryLayoutComputer = contentOutputs.layoutComputer
            query.$secondaryLayoutComputer = maskOutputs.layoutComputer
        }
        if let displayList {
            contentOutputs.displayList = displayList
        }
        return contentOutputs
    }
}

// MARK: - MaskDefaultForeground

struct MaskDefaultForeground: Rule, AsyncAttribute {
    @Attribute var environment: EnvironmentValues

    var value: EnvironmentValues {
        var environment = environment
        environment.foregroundColor = .black
        environment.defaultForegroundColor = .black
        return environment
    }
}

// MARK: - MaskDisplayList

private struct MaskDisplayList: Rule, AsyncAttribute {
    let identity: DisplayList.Identity
    @Attribute var position: CGPoint
    @Attribute var size: CGSize
    @Attribute var containerPosition: CGPoint
    @OptionalAttribute var contentList: DisplayList?
    @OptionalAttribute var maskList: DisplayList?
    let options: DisplayList.Options

    var value: DisplayList {
        guard let maskList, !maskList.isEmpty,
              let contentList, !contentList.isEmpty else {
            return .init()
        }
        var item = DisplayList.Item(
            .effect(.mask(maskList), contentList),
            frame: CGRect(origin: CGPoint(position - containerPosition), size: size),
            identity: identity,
            version: .init(forUpdate: ())
        )
        item.canonicalize(options: options)
        return DisplayList(item)
    }
}
