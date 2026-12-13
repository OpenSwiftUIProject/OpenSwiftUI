#if os(iOS) || os(visionOS)
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

@available(macOS, unavailable)
@available(watchOS, unavailable)
@MainActor
@preconcurrency
open class UIHostingController<Content>: UIViewController where Content : View {
    var host: _UIHostingView<Content>

    #if OPENSWIFTUI_LINK_BACKLIGHTSERVICES
    var alwaysOnBridge: AlwaysOnBridge<Content>?
    #endif

    var navigationBridge: NavigationBridge_PhoneTV<Content>?

    let toolbarBridge = UIKitToolbarBridge()
    let barAppearanceBridge = BarAppearanceBridge()

    var barAppearanceContext: BarAppearanceBridge.UpdateContext {
        .init(targetController: self, containingController: navigationController)
    }

    override open dynamic var keyCommands: [UIKeyCommand]? {
        // TODO
        nil
    }
    
    public init(rootView: Content) {
        // TODO
        host = _UIHostingView(rootView: rootView)
        super.init(nibName: nil, bundle: nil)
        _commonInit()
    }
    
    public init?(coder: NSCoder, rootView: Content) {
        // TODO
        host = _UIHostingView(rootView: rootView)
        super.init(coder: coder)
        _commonInit()
    }
    
    public required init?(coder: NSCoder) {
        preconditionFailure("init(coder:) must be implemented in a subclass and call super.init(coder:, rootView:)")
    }
    
    func _commonInit() {
        host.viewController = self
        host.viewGraph.addPreference(ToolbarKey.self)
        barAppearanceBridge.addPreferences(to: host.viewGraph)
        barAppearanceBridge.updateAllowedBars(EnvironmentValues().managedBarAppearances, viewGraph: host.viewGraph)
        // ...
        // IsAppleInternalBuild
    }
    
    open override func loadView() {
        view = host
    }

    open override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        barAppearanceBridge.willAppear(animated: animated, updateContext: barAppearanceContext)
    }

    open override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        host.viewControllerDidAppear(transitionCoordinator: transitionCoordinator, animated: animated)
        // TODO: Notify the remaining controller bridges.
    }

    open override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        barAppearanceBridge.willDisappear()
        host.viewControllerWillDisappear(transitionCoordinator: transitionCoordinator, animated: animated)
        // TODO: Notify the remaining controller bridges.
    }
    
    public var rootView: Content {
        get { host.rootView }
        set { host.rootView = newValue }
    }
    
    public var sizingOptions: UIHostingControllerSizingOptions = [] {
        didSet {
            sizingOptionsDidChange(from: oldValue)
        }
    }
    
    @_spi(Private)
    public func setRootView(_ newRootView: Content, transaction: Transaction) {
        // TODO
    }
    
    public func sizeThatFits(in size: CGSize) -> CGSize {
        host.sizeThatFits(size)
    }
    
    public func _render(seconds: Double) {
        host.render(interval: seconds, targetTimestamp: nil)
    }
    
    public func _forEachIdentifiedView(body: (_IdentifiedViewProxy) -> Void) {
        host.forEachIdentifiedView(body: body)
    }
    
    @available(iOS, deprecated: 16.4, message: "Use UIHostingController/safeAreaRegions or _UIHostingView/safeAreaRegions")
    @available(tvOS, deprecated: 16.4, message: "Use UIHostingController/safeAreaRegions or _UIHostingView/safeAreaRegions")
    @available(watchOS, deprecated: 9.4, message: "Use UIHostingController/safeAreaRegions or _UIHostingView/safeAreaRegions")
    public var _disableSafeArea: Swift.Bool {
        get {
            host.explicitSafeAreaInsets == .zero
        }
        set {
            host.explicitSafeAreaInsets = newValue ? .zero : nil
        }
    }
    
    final public var _rendererConfiguration: _RendererConfiguration {
        get { host._rendererConfiguration }
        set { host._rendererConfiguration = newValue }
    }
    
    final public var _rendererObject: AnyObject? {
        host._rendererObject
    }
    
    func sizingOptionsDidChange(from oldSizingOptions: UIHostingControllerSizingOptions) {
        _openSwiftUIUnimplementedWarning()
    }

    func idealSizeDidChange(from oldSize: CGSize, to newSize: CGSize) {
        let layoutDirection: LayoutDirection = view.effectiveUserInterfaceLayoutDirection == .leftToRight
            ? .leftToRight
            : .rightToLeft
        let pixelLength = host.viewGraph.environment.pixelLength
        let safeAreaInsets = view.safeAreaInsets
        let edgeInsets = EdgeInsets(
            top: safeAreaInsets.top,
            leading: layoutDirection == .rightToLeft ? safeAreaInsets.right : safeAreaInsets.left,
            bottom: safeAreaInsets.bottom,
            trailing: layoutDirection == .rightToLeft ? safeAreaInsets.left : safeAreaInsets.right
        )
        var size = newSize.inset(by: edgeInsets)
        size.width.round(.up, toMultipleOf: pixelLength)
        size.height.round(.up, toMultipleOf: pixelLength)
        precondition(!sizingOptions.isEmpty, "Must have set sizing options to observe ideal size.")
        guard size != oldSize else {
            return
        }
        if sizingOptions.contains(.preferredContentSize) {
            if host.renderingPhase == .rendering {
                onNextMainRunLoop {
                    self.preferredContentSize = size
                }
            } else {
                preferredContentSize = size
            }
        }
        if sizingOptions.contains(.intrinsicContentSize) {
            host.invalidateIntrinsicContentSize()
        }
    }

    func _viewSafeAreaDidChange() {
        _openSwiftUIUnimplementedWarning()
    }

    func didRender() {
        _openSwiftUIUnimplementedWarning()
    }
}

@available(macOS, unavailable)
extension UIHostingController {
    public var safeAreaRegions: SafeAreaRegions {
        get { host.safeAreaRegions }
        set { host.safeAreaRegions = newValue }
    }
}
#endif
