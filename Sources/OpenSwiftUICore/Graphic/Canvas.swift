//
//  Canvas.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: F41195D4CD7D6A29110580DFD3D4F891 (SwiftUICore)

import Foundation
import OpenAttributeGraphShims
public import OpenCoreGraphicsShims
import OpenRenderBoxShims

// MARK: - Canvas

/// A view type that supports immediate mode drawing.
///
/// Use a canvas to draw rich and dynamic 2D graphics inside an OpenSwiftUI view.
/// The canvas passes a ``GraphicsContext`` to the closure that you use
/// to perform immediate mode drawing operations. The canvas also passes a
/// [CGSize](https://developer.apple.com/documentation/corefoundation/cgsize) value
/// that you can use to customize what you draw. For example, you can use the
/// context's ``GraphicsContext/stroke(_:with:lineWidth:)`` command to draw
/// a ``Path`` instance:
///
///     Canvas { context, size in
///         context.stroke(
///             Path(ellipseIn: CGRect(origin: .zero, size: size)),
///             with: .color(.green),
///             lineWidth: 4)
///     }
///     .frame(width: 300, height: 200)
///     .border(Color.blue)
///
/// The example above draws the outline of an ellipse that exactly inscribes
/// a canvas with a blue border:
///
/// ![A screenshot of a canvas view that shows the green outline of an
/// ellipse inside a blue rectangle.](Canvas-1)
///
/// In addition to outlined and filled paths, you can draw images, text, and
/// complete OpenSwiftUI views. To draw views, use the
/// ``init(opaque:colorMode:rendersAsynchronously:renderer:symbols:)`` method
/// to supply views that you can reference from inside the renderer. You can
/// also add masks, apply filters, perform transforms, control blending, and
/// more. For information about how to draw, see ``GraphicsContext``.
///
/// A canvas doesn't offer interactivity or accessibility for
/// individual elements, including for views that you pass in as symbols.
/// However, it might provide better performance for a complex drawing that
/// involves dynamic data. Use a canvas to improve performance for a drawing
/// that doesn't primarily involve text or require interactive elements.
@available(OpenSwiftUI_v3_0, *)
public struct Canvas<Symbols>: View, UnaryView, PrimitiveView, ContentResponder where Symbols: View {
    /// A view that provides child views that you can use in the drawing
    /// callback.
    ///
    /// Uniquely tag each child view using the ``View/tag(_:)`` modifier,
    /// so that you can find them from within your renderer using the
    /// ``GraphicsContext/resolveSymbol(id:)`` method.
    public var symbols: Symbols

    /// The drawing callback that you use to draw into the canvas.
    ///
    /// - Parameters:
    ///   - context: The graphics context to draw into.
    ///   - size: The current size of the view.
    public var renderer: (inout GraphicsContext, CGSize) -> Void

    var rasterizationOptions: RasterizationOptions

    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    public var preservesMetadata: Bool

    /// A Boolean that indicates whether the canvas is fully opaque.
    ///
    /// You might be able to improve performance by setting this value to
    /// `true`, making the canvas is fully opaque. However, in that case,
    /// the result of drawing a non-opaque image into the canvas is undefined.
    public var isOpaque: Bool {
        get { rasterizationOptions.isOpaque }
        set { rasterizationOptions.isOpaque = newValue }
    }

    /// The working color space and storage format of the canvas.
    public var colorMode: ColorRenderingMode {
        get { rasterizationOptions.colorMode }
        set { rasterizationOptions.colorMode = newValue }
    }

    /// A Boolean that indicates whether the canvas can present its contents
    /// to its parent view asynchronously.
    public var rendersAsynchronously: Bool {
        get { rasterizationOptions.rendersAsynchronously }
        set { rasterizationOptions.rendersAsynchronously = newValue }
    }

    @_spi(Private)
    public var rendersFirstFrameAsynchronously: Bool {
        get { rasterizationOptions.rendersFirstFrameAsynchronously }
        set { rasterizationOptions.rendersFirstFrameAsynchronously = newValue }
    }

    @_spi(_)
    public var isAccelerated: Bool {
        get { rasterizationOptions.isAccelerated }
        set { rasterizationOptions.isAccelerated = newValue }
    }

    /// Creates and configures a canvas that you supply with renderable
    /// child views.
    ///
    /// This initializer behaves like the
    /// ``init(opaque:colorMode:rendersAsynchronously:renderer:)`` initializer,
    /// except that you also provide a collection of OpenSwiftUI views for the
    /// renderer to use as drawing elements.
    ///
    /// OpenSwiftUI stores a rendered version of each child view that you specify
    /// in the `symbols` view builder and makes these available to the canvas.
    /// Tag each child view so that you can retrieve it from within the
    /// renderer using the ``GraphicsContext/resolveSymbol(id:)`` method.
    /// For example, you can create a scatter plot using a passed-in child view
    /// as the mark for each data point:
    ///
    ///     struct ScatterPlotView<Mark: View>: View {
    ///         let rects: [CGRect]
    ///         let mark: Mark
    ///
    ///         enum SymbolID: Int {
    ///             case mark
    ///         }
    ///
    ///         var body: some View {
    ///             Canvas { context, size in
    ///                 if let mark = context.resolveSymbol(id: SymbolID.mark) {
    ///                     for rect in rects {
    ///                         context.draw(mark, in: rect)
    ///                     }
    ///                 }
    ///             } symbols: {
    ///                 mark.tag(SymbolID.mark)
    ///             }
    ///             .frame(width: 300, height: 200)
    ///             .border(Color.blue)
    ///         }
    ///     }
    ///
    /// You can use any OpenSwiftUI view for the `mark` input:
    ///
    ///     ScatterPlotView(rects: rects, mark: Image(systemName: "circle"))
    ///
    /// If the `rects` input contains 50 randomly arranged
    /// [CGRect](https://developer.apple.com/documentation/corefoundation/cgrect)
    /// instances, OpenSwiftUI draws a plot like this:
    ///
    /// ![A screenshot of a scatter plot inside a blue rectangle, containing
    /// about fifty small circles scattered randomly throughout.](Canvas-init-1)
    ///
    /// The symbol inputs, like all other elements that you draw to the
    /// canvas, lack individual accessibility and interactivity, even if the
    /// original OpenSwiftUI view has these attributes. However, you can add
    /// accessibility and interactivity modifers to the canvas as a whole.
    ///
    /// - Parameters:
    ///   - opaque: A Boolean that indicates whether the canvas is fully
    ///     opaque. You might be able to improve performance by setting this
    ///     value to `true`, but then drawing a non-opaque image into the
    ///     context produces undefined results. The default is `false`.
    ///   - colorMode: A working color space and storage format of the canvas.
    ///     The default is ``ColorRenderingMode/nonLinear``.
    ///   - rendersAsynchronously: A Boolean that indicates whether the canvas
    ///     can present its contents to its parent view asynchronously. The
    ///     default is `false`.
    ///   - renderer: A closure in which you conduct immediate mode drawing.
    ///     The closure takes two inputs: a context that you use to issue
    ///     drawing commands and a size --- representing the current
    ///     size of the canvas --- that you can use to customize the content.
    ///     The canvas calls the renderer any time it needs to redraw the
    ///     content.
    ///   - symbols: A ``ViewBuilder`` that you use to supply OpenSwiftUI views to
    ///     the canvas for use during drawing. Uniquely tag each view
    ///     using the ``View/tag(_:)`` modifier, so that you can find them from
    ///     within your renderer using the ``GraphicsContext/resolveSymbol(id:)``
    ///     method.
    public init(
        opaque: Bool = false,
        colorMode: ColorRenderingMode = .nonLinear,
        rendersAsynchronously: Bool = false,
        renderer: @escaping (inout GraphicsContext, CGSize) -> Void,
        @ViewBuilder symbols: () -> Symbols
    ) {
        rasterizationOptions = RasterizationOptions()
        preservesMetadata = false
        rasterizationOptions.isAccelerated = true
        rasterizationOptions.isOpaque = opaque
        rasterizationOptions.colorMode = colorMode
        rasterizationOptions.rendersAsynchronously = rendersAsynchronously
        self.symbols = symbols()
        self.renderer = renderer
    }

    nonisolated public static func _makeView(
        view: _GraphValue<Self>,
        inputs: _ViewInputs
    ) -> _ViewOutputs {
        var outputs = _ViewOutputs()
        if inputs.preferences.requiresDisplayList {
            let usingGraphicsRenderer = inputs.usingGraphicsRenderer
            let environment = Attribute(ChildEnvironment(environment: inputs.environment))
            var symbols = OptionalAttribute<[CanvasSymbols.Child]>()
            if Symbols.self != EmptyView.self {
                let listInputs = _ViewListInputs(inputs.base)
                let listOutputs = Symbols.makeDebuggableViewList(
                    view: view[offset: { .of(&$0.symbols) }],
                    inputs: listInputs
                )
                let list = listOutputs.makeAttribute(inputs: listInputs)
                let viewGraph = ViewGraph.current
                var childInputs = inputs
                childInputs.position = viewGraph.$zeroPoint
                childInputs.containerPosition = viewGraph.$zeroPoint
                childInputs.transform = viewGraph.intern(ViewTransform(), id: .defaultValue)
                childInputs.preferences = PreferencesInputs(
                    hostKeys: viewGraph.intern(PreferenceKeys(), id: .defaultValue)
                )
                childInputs.preferences.requiresDisplayList = true
                childInputs.requestsLayoutComputer = true
                childInputs.needsGeometry = true
                if !usingGraphicsRenderer {
                    childInputs.usingGraphicsRenderer = true
                    childInputs.environment = environment
                }
                symbols = OptionalAttribute(
                    Attribute(
                        CanvasSymbols(
                            list: list,
                            inputs: childInputs,
                            parentSubgraph: Subgraph.current!,
                            children: [:],
                            seed: .zero
                        )
                    )
                )
            }
            let identity = DisplayList.Identity()
            inputs.pushIdentity(identity)
            outputs.displayList = Attribute(
                CanvasDisplayList(
                    identity: identity,
                    view: view.value,
                    position: inputs.animatedPosition(),
                    containerPosition: inputs.containerPosition,
                    size: inputs.animatedCGSize(),
                    transform: inputs.transform,
                    environment: environment,
                    symbols: symbols,
                    lastBounds: .infinite,
                    isFlattened: usingGraphicsRenderer
                )
            )
        }
        if inputs.preferences.requiresViewResponders {
            outputs.preferences.viewResponders = Attribute(
                LeafResponderFilter(
                    data: view.value,
                    size: inputs.animatedSize(),
                    position: inputs.animatedPosition(),
                    transform: inputs.transform
                )
            )
        }
        return outputs
    }

    // MARK: - Canvas.ChildEnvironment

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
extension Canvas: Sendable {}

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
extension Canvas {
    public var allowsPackedDrawable: Bool {
        get { rasterizationOptions.allowsPackedDrawable }
        set { rasterizationOptions.allowsPackedDrawable = newValue }
    }
}

@available(OpenSwiftUI_v3_0, *)
extension Canvas where Symbols == EmptyView {
    /// Creates and configures a canvas.
    ///
    /// Use this initializer to create a new canvas that you can draw into.
    /// For example, you can draw a path:
    ///
    ///     Canvas { context, size in
    ///         context.stroke(
    ///             Path(ellipseIn: CGRect(origin: .zero, size: size)),
    ///             with: .color(.green),
    ///             lineWidth: 4)
    ///     }
    ///     .frame(width: 300, height: 200)
    ///     .border(Color.blue)
    ///
    /// The example above draws the outline of an ellipse that exactly inscribes
    /// a canvas with a blue border:
    ///
    /// ![A screenshot of a canvas view that shows the green outline of an
    /// ellipse inside a blue rectangle.](Canvas-1)
    ///
    /// For information about using a context to draw into a canvas, see
    /// ``GraphicsContext``. If you want to provide OpenSwiftUI views for the
    /// renderer to use as drawing elements, use
    /// ``init(opaque:colorMode:rendersAsynchronously:renderer:symbols:)``
    /// instead.
    ///
    /// - Parameters:
    ///   - opaque: A Boolean that indicates whether the canvas is fully
    ///     opaque. You might be able to improve performance by setting this
    ///     value to `true`, but then drawing a non-opaque image into the
    ///     context produces undefined results. The default is `false`.
    ///   - colorMode: A working color space and storage format of the canvas.
    ///     The default is ``ColorRenderingMode/nonLinear``.
    ///   - rendersAsynchronously: A Boolean that indicates whether the canvas
    ///     can present its contents to its parent view asynchronously. The
    ///     default is `false`.
    ///   - renderer: A closure in which you conduct immediate mode drawing.
    ///     The closure takes two inputs: a context that you use to issue
    ///     drawing commands and a size --- representing the current
    ///     size of the canvas --- that you can use to customize the content.
    ///     The canvas calls the renderer any time it needs to redraw the
    ///     content.
    public init(
        opaque: Bool = false,
        colorMode: ColorRenderingMode = .nonLinear,
        rendersAsynchronously: Bool = false,
        renderer: @escaping (inout GraphicsContext, CGSize) -> Void
    ) {
        self.init(
            opaque: opaque,
            colorMode: colorMode,
            rendersAsynchronously: rendersAsynchronously,
            renderer: renderer
        ) {
            EmptyView()
        }
    }
}

// MARK: - SymbolRenderer

private class SymbolRenderer: GraphicsContextSymbols {
    let elts: [CanvasSymbols.Child]

    let ctx: AnyRuleContext

    let colorSpace: ORBColor.ColorSpace

    let environment: Attribute<EnvironmentValues>

    var cache: [AnyHashable: CachedResolvedSymbol] = [:]

    init(
        elts: [CanvasSymbols.Child],
        ctx: AnyRuleContext,
        colorSpace: ORBColor.ColorSpace,
        environment: Attribute<EnvironmentValues>
    ) {
        self.elts = elts
        self.ctx = ctx
        self.colorSpace = colorSpace
        self.environment = environment
    }

    enum CachedResolvedSymbol {
        case some(GraphicsContext.ResolvedSymbol)
        case none
    }

    override func symbol<ID>(for id: ID) -> GraphicsContext.ResolvedSymbol? where ID: Hashable {
        if let cached = cache[AnyHashable(id)] {
            switch cached {
            case let .some(symbol): return symbol
            case .none: return nil
            }
        }
        for index in elts.indices {
            guard let tag = elts[index].traits.tagValue(for: ID.self), tag == id else {
                continue
            }
            let size = ctx[elts[index].size].value
            let list = ORBDisplayList()
            list.defaultColorSpace = colorSpace
            if let displayList = ctx[elts[index].list] {
                var context = GraphicsContext(
                    displayList: list,
                    environment: ctx[environment]
                )
                elts[index].renderer.renderDisplayList(displayList, at: .zero, in: &context)
            }
            let symbol = GraphicsContext.ResolvedSymbol(list: list, size: size)
            cache[AnyHashable(id)] = .some(symbol)
            return symbol
        }
        cache[AnyHashable(id)] = CachedResolvedSymbol.none
        return nil
    }
}

// MARK: - CanvasDisplayList

private struct CanvasDisplayList<Symbols>: StatefulRule, AsyncAttribute where Symbols: View {
    let identity: DisplayList.Identity
    @Attribute var view: Canvas<Symbols>
    @Attribute var position: CGPoint
    @Attribute var containerPosition: CGPoint
    @Attribute var size: CGSize
    @Attribute var transform: ViewTransform
    @Attribute var environment: EnvironmentValues
    @OptionalAttribute var symbols: [CanvasSymbols.Child]?
    let tracker = PropertyList.Tracker()
    var lastBounds: CGRect
    let isFlattened: Bool

    typealias Value = DisplayList

    mutating func updateValue() {
        let (size, sizeChanged) = $size.changedValue()
        let (position, positionChanged) = $position.changedValue()
        let (transform, transformChanged) = $transform.changedValue()
        var changed: Bool
        if positionChanged || sizeChanged || transformChanged {
            var bounds = CGRect(origin: .zero, size: size)
            if let visibleRect = transform.withPosition(position).containingScrollGeometry?.visibleRect,
               visibleRect.width * 2 <= size.width || visibleRect.height * 2 <= size.height {
                let tileRect = CGRect(
                    x: floor(visibleRect.origin.x / 128) * 128,
                    y: floor(visibleRect.origin.y / 128) * 128,
                    width: visibleRect.width + 128,
                    height: visibleRect.height + 128
                )
                bounds = bounds.intersection(tileRect)
            }
            if bounds == lastBounds {
                changed = sizeChanged || AnyAttribute.currentWasModified
            } else {
                lastBounds = bounds
                changed = true
            }
        } else {
            changed = AnyAttribute.currentWasModified
        }
        guard !lastBounds.isEmpty else {
            value = DisplayList()
            return
        }
        let (view, viewChanged) = $view.changedValue()
        let (environment, environmentChanged) = $environment.changedValue()
        let version = DisplayList.Version(forUpdate: ())
        if !changed {
            if viewChanged || (environmentChanged && tracker.hasDifferentUsedValues(environment.plist)) {
                changed = true
            } else if Symbols.self != EmptyView.self {
                changed = Graph.anyInputsChanged(excluding: [
                    _view.identifier,
                    _position.identifier,
                    _containerPosition.identifier,
                    _size.identifier,
                    _transform.identifier,
                    _environment.identifier,
                ])
            }
        }
        let (containerPosition, containerPositionChanged) = $containerPosition.changedValue()
        let itemValue: DisplayList.Item.Value
        var origin = CGPoint.zero
        var contentSize = lastBounds.size
        if !changed, hasValue {
            guard positionChanged || containerPositionChanged,
                  let oldItem = value.items.first
            else { return }
            if case let .content(content) = oldItem.value,
               case let .drawing(_, offset, _) = content.value {
                origin = offset
            }
            contentSize = oldItem.frame.size
            itemValue = oldItem.value
        } else {
            tracker.reset()
            let options = view.rasterizationOptions
            let colorSpace = options.colorSpace
            let trackedEnvironment = EnvironmentValues(environment.plist, tracker: tracker)
            let list = ORBDisplayList()
            list.profile = view.preservesMetadata ? 0 : 1
            list.defaultColorSpace = colorSpace
            list.contentRect = CGRect(origin: .zero, size: lastBounds.size)
            list.deviceScale = trackedEnvironment.displayScale
            list.translateBy(x: -lastBounds.origin.x, y: -lastBounds.origin.y)
            var context = GraphicsContext(displayList: list, environment: trackedEnvironment)
            context.symbols = symbols.map { elts in
                SymbolRenderer(
                    elts: elts,
                    ctx: AnyRuleContext(attribute: .current!),
                    colorSpace: colorSpace,
                    environment: $environment
                )
            }
            _withObservation(attribute: attribute) {
                $view.syncMainIfReferences { view in
                    view.renderer(&context, size)
                }
            }
            if !isFlattened {
                let boundingRect = list.boundingRect
                guard !boundingRect.isEmpty else {
                    value = DisplayList()
                    return
                }
                let minX = floor(boundingRect.minX / 16) * 16
                let minY = floor(boundingRect.minY / 16) * 16
                let maxX = ceil(boundingRect.maxX / 16) * 16
                let maxY = ceil(boundingRect.maxY / 16) * 16
                origin = CGPoint(x: max(0, minX), y: max(0, minY))
                contentSize = CGSize(
                    width: min(lastBounds.size.width, maxX) - origin.x,
                    height: min(lastBounds.size.height, maxY) - origin.y
                )
            }
            itemValue = .content(DisplayList.Content(
                .drawing(list.moveContents(), origin, view.rasterizationOptions),
                seed: DisplayList.Seed(version)
            ))
        }
        let item = DisplayList.Item(
            itemValue,
            frame: CGRect(
                origin: CGPoint(
                    x: origin.x + (position.x - containerPosition.x + lastBounds.origin.x),
                    y: origin.y + (position.y - containerPosition.y + lastBounds.origin.y)
                ),
                size: contentSize
            ),
            identity: identity,
            version: version
        )
        value = DisplayList(item)
    }
}

// MARK: - CanvasSymbols

private struct CanvasSymbols: StatefulRule, AsyncAttribute {
    @Attribute var list: any ViewList
    let inputs: _ViewInputs
    let parentSubgraph: Subgraph
    var children: [ViewList.ID.Canonical: Child]
    var seed: UInt32

    typealias Value = [Child]

    mutating func updateValue() {
        seed &+= 1
        var result: [Child] = []
        var start = 0
        list.applySublists(from: &start, list: $list) { sublist in
            let id = sublist.id.canonicalID
            if var child = children[id] {
                guard child.seed != seed else {
                    preconditionFailure("child view IDs must be unique: \(id)")
                }
                child.seed = seed
                child.traits = sublist.traits
                children[id] = child
                result.append(child)
            } else {
                let subgraph = Subgraph(graph: parentSubgraph.graph)
                parentSubgraph.addChild(subgraph)
                subgraph.apply {
                    var inputs = inputs
                    inputs.copyCaches()
                    let size = Attribute(SymbolSize(size: inputs.size, layoutComputer: .init()))
                    inputs.size = size
                    let outputs = sublist.elements.makeOneElement(at: 0, inputs: inputs) { inputs, makeElement in
                        makeElement(inputs)
                    } ?? _ViewOutputs()
                    size.mutateBody(as: SymbolSize.self, invalidating: true) { symbolSize in
                        symbolSize.$layoutComputer = outputs.layoutComputer
                    }
                    let child = Child(
                        subgraph: subgraph,
                        release: sublist.elements.retain(),
                        seed: seed,
                        traits: sublist.traits,
                        size: size,
                        list: OptionalAttribute(outputs.displayList),
                        renderer: DisplayList.GraphicsRenderer(platformViewMode: .rendered(update: true))
                    )
                    children[id] = child
                    result.append(child)
                }
            }
            return true
        }
        let currentSeed = seed
        children = children.filter { _, child in
            guard child.seed == currentSeed else {
                child.subgraph.willInvalidate(isInserted: true)
                child.subgraph.invalidate()
                return false
            }
            return true
        }
        value = result
    }

    // MARK: - CanvasSymbols.Child

    struct Child {
        var subgraph: Subgraph
        var release: _ViewList_ReleaseElements?
        var seed: UInt32
        var traits: ViewTraitCollection
        var size: Attribute<ViewSize>
        var list: OptionalAttribute<DisplayList>
        let renderer: DisplayList.GraphicsRenderer
    }

    // MARK: - CanvasSymbols.SymbolSize

    struct SymbolSize: Rule, AsyncAttribute {
        @Attribute var size: ViewSize
        @OptionalAttribute var layoutComputer: LayoutComputer?

        var value: ViewSize {
            guard let layoutComputer else {
                return .fixed(size.value)
            }
            let proposal = _ProposedSize(size.value)
            return ViewSize(layoutComputer.sizeThatFits(proposal), proposal: proposal)
        }
    }
}
