//
//  ImageRendererHost.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 361BD72293FC6DBE98FBAA7C88143FB2 (SwiftUICore)

public import Foundation
import OpenAttributeGraphShims
#if OPENSWIFTUI_OPENCOMBINE
public import OpenCombine
#else
public import Combine
#endif
public import OpenCoreGraphicsShims
public import OpenObservation
import OpenRenderBoxShims

// MARK: - ImageRenderer

/// Renders a view as a bitmap or draws it into a Core Graphics context.
///
/// The renderer draws the content in the view's display list. It can't
/// capture the contents of native platform views. OpenRenderBox currently
/// supports measurement only. Image and context output require RenderBox.
@available(OpenSwiftUI_v4_0, *)
final public class ImageRenderer<Content>: ObservableObject where Content: View {
    /// A publisher that informs subscribers of changes to the image.
    ///
    /// The renderer's
    /// [ObservableObject.ObjectWillChangePublisher](https://developer.apple.com/documentation/combine/observableobject/objectwillchangepublisher)
    /// publishes `Void` elements.
    /// Subscribers should interpret any event as indicating that the contents
    /// of the image may have changed.
    public let objectWillChange = PassthroughSubject<Void, Never>()

    package let renderer: ImageRendererHost<Content>

    private var _seed: Int32 = 0

    @available(OpenSwiftUI_v5_2, *)
    @usableFromInline
    var observationEnabled = false

    /// A Boolean value that enables observation of the rendered image.
    @available(OpenSwiftUI_v5_2, *)
    @_alwaysEmitIntoClient
    public var isObservationEnabled: Bool {
        get { observationEnabled }
        set { observationEnabled = newValue }
    }

    /// The view to render.
    @MainActor
    public var content: Content {
        get { renderer.content }
        set { renderer.content = newValue }
    }

    /// The size to propose to the view. The default is the view's ideal size.
    @MainActor
    public var proposedSize: ProposedViewSize {
        get { renderer.proposedSize }
        set { renderer.proposedSize = newValue }
    }

    /// The number of pixels per point in the rendered image.
    @MainActor
    public var scale: CGFloat = 1 {
        didSet {
            if scale != oldValue {
                renderer.environment.displayScale = scale
            }
        }
    }

    /// A Boolean value that indicates whether the image is fully opaque.
    @MainActor
    public var isOpaque: Bool {
        get { renderer.options.isOpaque }
        set { renderer.options.isOpaque = newValue }
    }

    /// The working color space for the rendered image.
    @MainActor
    public var colorMode: ColorRenderingMode {
        get { renderer.options.colorMode }
        set { renderer.options.colorMode = newValue }
    }

    /// Creates a renderer for the specified view.
    @MainActor
    public init(content view: Content) {
        renderer = ImageRendererHost(content: view)
        renderer.observer = { [weak self] in
            self?.objectWillChange.send()
            if self?.observationEnabled == true {
                Update.enqueueAction(reason: nil) {
                    self?.seed &+= 1
                }
            }
        }
        renderer.notifyObserver = true
    }

    /// The rendered bitmap, or `nil` if the renderer can't create one.
    @MainActor
    public var cgImage: CGImage? {
        accessSeed()
        return renderer.cgImage
    }

    /// Calls the renderer with the view's size in points and a drawing function.
    ///
    /// The drawing function uses the current coordinate system of the supplied
    /// context. The rasterization scale applies to content that requires a bitmap.
    @MainActor
    public func render(
        rasterizationScale: CGFloat = 1,
        renderer: (CGSize, (CGContext) -> Void) -> Void
    ) {
        withoutActuallyEscaping(renderer) { renderer in
            self.renderer.render(ifNewerThan: nil) { _, size, draw in
                renderer(size) { context in
                    let list = ORBDisplayList()
                    list.profile = 1
                    list.defaultColorSpace = .SRGB
                    list.contentRect = context.boundingBoxOfClipPath
                    list.deviceScale = scale
                    list.translateBy(x: 0, y: size.height)
                    list.scaleBy(x: 1, y: -1)
                    var graphics = GraphicsContext(displayList: list, environment: EnvironmentValues())
                    draw(&graphics)
                    let options: [ORBDisplayListRenderKey: Any] = [.rasterizationScale: rasterizationScale]
                    list.render(in: context, options: options)
                }
            }
        }
    }

    private let observationRegistrar = ObservationRegistrar()

    private var seed: Int32 {
        get {
            accessSeed()
            return _seed
        }
        set {
            withSeedMutation { _seed = newValue }
        }
    }

    package func accessSeed() {
        if observationEnabled {
            observationRegistrar.access(self, keyPath: \.seed)
        }
    }

    private func withSeedMutation(_ mutation: () throws -> Void) rethrows {
        try observationRegistrar.withMutation(of: self, keyPath: \.seed, mutation)
    }
}

@available(OpenSwiftUI_v5_1, *)
extension ImageRenderer: Observable {}

@available(*, unavailable)
extension ImageRenderer: Sendable {}

// MARK: - ImageRendererHost

final package class ImageRendererHost<Content>: ViewRendererHost where Content: View {
    var options = RasterizationOptions(flags: [.isAccelerated])
    var observer: () -> Void = { _openSwiftUIEmptyStub() }

    package let viewGraph: ViewGraph
    package var propertiesNeedingUpdate: ViewRendererHostProperties = []
    package var renderingPhase: ViewRenderingPhase = .none
    package var currentTimestamp: Time = .zero
    package var externalUpdateCount = 0

    fileprivate var notifyObserver = false
    private var ignoreUpdateRequests = false
    private var pendingIgnoredUpdates = false

    private let renderer = DisplayList.GraphicsRenderer(platformViewMode: .unsupported)
    private var _cgImage: CGImage?
    package var cgImageSize: CGSize = .zero
    package var cgImageScale: CGFloat = 0
    private var cgImageVersion = 0
    package var cgImageNeedsUpdate = false
    package var _platformImage: AnyObject?

    var content: Content {
        didSet { invalidateProperties(.rootView) }
    }

    var environment: EnvironmentValues {
        didSet { invalidateProperties(.environment) }
    }

    var proposedSize: ProposedViewSize = .unspecified {
        didSet {
            if proposedSize != oldValue {
                updateSizeThatFitsObserver()
                invalidateProperties(.size)
            }
        }
    }

    init(content: Content) {
        mainThreadPrecondition()
        self.content = content
        var environment = EnvironmentValues()
        environment.configureForRoot()
        environment.displayGamut = .deviceDefault
        self.environment = environment

        Update.begin()
        viewGraph = ViewGraph(rootViewType: Content.self, requestedOutputs: [.displayList, .layout])
        viewGraph.append(feature: ImageRendererHostViewGraph())
        viewGraph.setRootView(content)
        viewGraph.setEnvironment(environment)
        initializeViewGraph()
        updateSizeThatFitsObserver()
        Update.end()
    }

    private func updateSizeThatFitsObserver() {
        let proposal = _ProposedSize(proposedSize)
        viewGraph.sizeThatFitsObservers.addObserver(for: proposal) { [weak self] _, size in
            self?.viewGraph.setSize(ViewSize(size, proposal: proposal))
        }
    }

    package var cgImage: CGImage? {
        mainThreadPrecondition()
        if _cgImage == nil || cgImageNeedsUpdate {
            render(ifNewerThan: cgImageVersion) { version, size, draw in
                cgImageVersion = version
                cgImageScale = environment.displayScale
                cgImageSize = size
                _platformImage = nil
                _cgImage = CGImage.render(
                    size: cgImageSize,
                    scale: cgImageScale,
                    environment: environment,
                    options: options,
                    renderer: draw
                )
            }
            cgImageNeedsUpdate = false
        }
        return _cgImage
    }

    func render(
        ifNewerThan version: Int?,
        renderer: (Int, CGSize, (inout GraphicsContext) -> Void) -> Void
    ) {
        mainThreadPrecondition()
        renderUntilStable()
        Update.ensure {
            let (list, current) = updateViewGraph { $0.displayList() }
            if let version, current.value <= version {
                return
            }
            if printTree == nil {
                printTree = ProcessEnvironment.bool(forKey: "OPENSWIFTUI_PRINT_TREE")
            }
            if let printTree, printTree {
                print("Rendering image \(address(of: self)):\n\(list.description)")
            }
            renderer(current.value, viewGraph.size.value) { context in
                self.renderer.renderDisplayList(list, at: .zero, in: &context)
            }
        }
        notifyObserver = true
    }

    private func renderUntilStable() {
        // Size changes can schedule another pass while the graph is rendering.
        for _ in 0 ..< 32 {
            ignoreUpdateRequests = true
            pendingIgnoredUpdates = false
            Graph.withoutUpdate {
                render(targetTimestamp: nil)
            }
            ignoreUpdateRequests = false
            if !pendingIgnoredUpdates {
                break
            }
        }
    }

    package func requestUpdate(after delay: Double) {
        if ignoreUpdateRequests {
            pendingIgnoredUpdates = true
            return
        }
        cgImageNeedsUpdate = true
        if notifyObserver {
            notifyObserver = false
            observer()
        }
    }

    package func updateRootView() {
        viewGraph.setRootView(content)
    }

    package func updateEnvironment() {
        viewGraph.setEnvironment(environment)
    }

    package func updateSize() {
        _openSwiftUIEmptyStub()
    }

    package func updateSafeArea() {
        _openSwiftUIEmptyStub()
    }

    package func updateContainerSize() {
        _openSwiftUIEmptyStub()
    }
}

private var printTree: Bool?

extension EnvironmentValues {
    var imageRendererDevice: ORBDevice? {
        #if os(macOS)
        if let displayID {
            return ORBDevice.sharedDevice(forDisplay: displayID)
        }
        #endif
        return ORBDevice.sharedDefault()
    }
}

private struct ImageRendererHostViewGraph: ViewGraphFeature {
    func modifyViewInputs(inputs: inout _ViewInputs, graph: ViewGraph) {
        inputs.usingGraphicsRenderer = true
        inputs.base.animationsDisabled = true
    }
}
