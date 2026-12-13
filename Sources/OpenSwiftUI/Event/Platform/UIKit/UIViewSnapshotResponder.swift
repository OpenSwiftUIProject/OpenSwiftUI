//
//  UIViewSnapshotResponder.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by HostingScrollViewResponder)
//  ID: 7B961970B8750E2C6A3A32EFD7AB64FD (SwiftUI)

#if os(iOS) || os(visionOS)
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import UIKit

// MARK: - UIViewSnapshotResponder

class UIViewSnapshotResponder: DefaultLayoutViewResponder {
    private var space: UniqueID
    final var baseSize: CGSize = .zero
    final var basePosition: CGPoint = .zero
    final var baseTransform: WeakAttribute<ViewTransform> = .init()
    final var _allowsHitTesting: Bool = true
    private final var _displayList: WeakAttribute<DisplayList> = .init()
    final var displayListPosition: CGPoint = .zero

    var transform: ViewTransform {
        var transform = Graph.withoutUpdate {
            Update.dispatchImmediately(reason: nil) {
                baseTransform.wrappedValue
            }
        } ?? ViewTransform()
        transform.appendPosition(basePosition)
        return transform
    }

    var contentShapeKind: ContentShapeKinds {
        .interaction
    }

    final func convertRectToTargetSpace(
        _ rect: CGRect,
        host: UIView,
        preferredContainer: UIView?
    ) -> CGRect {
        var rect = rect
        // TODO: Check HostingScrollViewResponder ancestor and convert to .scrollViewSafeArea when HostingScrollView is implemented.
        rect.convert(to: .id(hostingViewCoordinateSpace), transform: transform)
        if let preferredContainer {
            return host.convert(rect, to: preferredContainer)
        }
        return rect
    }

    final func portalContainer(
        centeringPortalRect: CGRect?,
        inHost host: UIView,
        options: PortalPreviewTargetOptions,
        preferredContainer: UIView?
    ) -> (container: UIView, center: CGPoint) {
        var rect = centeringPortalRect ?? .zero
        // TODO: Check HostingScrollViewResponder ancestor (convert to .scrollViewSafeArea and promote to superview when options.contains(.preferScrollViewSuperview)) when HostingScrollView is implemented.
        rect.convert(to: .id(hostingViewCoordinateSpace), transform: transform)
        var center = CGPoint(
            x: rect.origin.x + rect.width * 0.5,
            y: rect.origin.y + rect.height * 0.5
        )
        var container = host
        if let preferredContainer, preferredContainer !== container {
            center = container.convert(center, to: preferredContainer)
            container = preferredContainer
        }
        return (container, center)
    }

    final func portalPreviewTarget<Target>(
        inHost host: UIView,
        portalResult: PortalTraversalResult?,
        options: PortalPreviewTargetOptions,
        preferredContainer: UIView?
    ) -> (target: Target, size: CGSize) where Target: UIPreviewTarget {
        Update.begin()
        defer { Update.end() }
        let position = Graph.withoutUpdate { inputs.position.value }
        let delta = CGPoint(x: position.x - basePosition.x, y: position.y - basePosition.y)
        let contentRect = contentPath?.boundingRect
        let origin: CGPoint
        let size: CGSize
        if let portalResult {
            let portalOriginInHost = portalResult.view.convert(CGPoint.zero, to: host)
            var viewOriginInHost = delta
            if !options.contains(.ignoreContentPath), let contentRect {
                viewOriginInHost.x += contentRect.origin.x
                viewOriginInHost.y += contentRect.origin.y
            }
            viewOriginInHost.convert(to: .id(hostingViewCoordinateSpace), transform: transform)
            if portalResult.isTarget {
                origin = CGPoint(
                    x: portalOriginInHost.x - viewOriginInHost.x,
                    y: portalOriginInHost.y - viewOriginInHost.y
                )
            } else {
                origin = CGPoint(
                    x: viewOriginInHost.x - portalOriginInHost.x,
                    y: viewOriginInHost.y - portalOriginInHost.y
                )
            }
            if options.contains(.ignoreContentPath) || contentRect == nil {
                size = portalResult.view.bounds.size
            } else {
                size = contentRect!.size
            }
        } else {
            origin = contentRect?.origin ?? .zero
            if options.contains(.ignoreContentPath) || contentRect == nil {
                size = baseSize
            } else {
                size = contentRect!.size
            }
        }
        let portalRect = CGRect(origin: origin, size: size).offsetBy(dx: delta.x, dy: delta.y)
        let (container, center) = portalContainer(
            centeringPortalRect: portalRect,
            inHost: host,
            options: options,
            preferredContainer: preferredContainer
        )
        let target = Target(container: container, center: center)
        return (target, size)
    }

    func portalTargetedPreview<Preview>(
        kind: PortalKinds,
        id: ViewIdentity,
        host: UIView,
        parameters: UIPreviewParameters,
        options: PortalPreviewTargetOptions
    ) -> Preview? where Preview: UITargetedPreview {
        guard host.window != nil, viewSubgraph.isValid else {
            return nil
        }
        if Semantics.PortaledLiftPreviews.isEnabled,
           canPortal,
           let portalResult = host.findPortal(
               kind: kind,
               id: id,
               excludingGroups: options.contains(.excludingGroups)
           ) {
            let (target, _) = portalPreviewTarget(
                inHost: host,
                portalResult: portalResult,
                options: options,
                preferredContainer: nil
            ) as (UIPreviewTarget, CGSize)
            return Preview(view: portalResult.view, parameters: parameters, target: target)
        }
        guard options.contains(.allowSnapshotFallback) else {
            return nil
        }
        let (target, _) = portalPreviewTarget(
            inHost: host,
            portalResult: nil,
            options: options,
            preferredContainer: nil
        ) as (UIPreviewTarget, CGSize)
        let view = snapshotView(host: host)
        return Preview(view: view, parameters: parameters, target: target)
    }

    var canPortal: Bool {
        Update.dispatchImmediately(reason: nil) {
            guard let displayList = _displayList.wrappedValue else {
                return true
            }
            return !displayList.features.contains(.flattened)
        }
    }

    final func snapshotView(host: UIView) -> UIView {
        Graph.withoutUpdate {
            if let displayList = Update.ensure({ _displayList.wrappedValue }) {
                return DisplayListView(
                    size: baseSize,
                    displayList: displayList,
                    displayListPosition: displayListPosition
                )
            }
            var rect = CGRect(origin: .zero, size: baseSize)
            rect.convert(to: .id(hostingViewCoordinateSpace), transform: transform)
            let snapshot = host.resizableSnapshotView(
                from: rect,
                afterScreenUpdates: false,
                withCapInsets: .zero
            )!
            snapshot.contentMode = .center
            snapshot.frame = rect
            return snapshot
        }
    }

    final var contentPath: Path? {
        var path = Path()
        addContentPath(
            to: &path,
            kind: contentShapeKind,
            in: .named(AnyHashable(space)),
            observer: nil
        )
        return path.isEmpty ? nil : path
    }

    init(inputs: _ViewInputs, space: UniqueID, displayList: Attribute<DisplayList>?) {
        self.space = space
        _displayList = WeakAttribute(displayList)
        super.init(inputs: inputs)
    }

    // MARK: - UIViewSnapshotResponder: ViewResponder

    override var allowsHitTesting: Bool {
        _allowsHitTesting
    }

    override func containsGlobalPoints(
        _ points: [PlatformPoint],
        cacheKey: UInt32?,
        options: ViewResponder.ContainsPointsOptions
    ) -> ViewResponder.ContainsPointsResult {
        guard _allowsHitTesting else {
            return .passthrough(to: children)
        }
        return super.containsGlobalPoints(points, cacheKey: cacheKey, options: options)
    }

    // MARK: - UIViewSnapshotResponder.PortalPreviewTargetOptions

    struct PortalPreviewTargetOptions: OptionSet {
        var rawValue: Int

        static let preferScrollViewSuperview = PortalPreviewTargetOptions(rawValue: 1 << 0)
        static let ignoreContentPath = PortalPreviewTargetOptions(rawValue: 1 << 1)
        static let excludingGroups = PortalPreviewTargetOptions(rawValue: 1 << 2)
        static let allowSnapshotFallback = PortalPreviewTargetOptions(rawValue: 1 << 3)
    }

    // MARK: - UIViewSnapshotResponder.Transform

    struct Transform: Rule {
        @Attribute var transform: ViewTransform
        @Attribute var position: CGPoint
        let space: UniqueID

        var value: ViewTransform {
            var transform = transform
            transform.appendPosition(position)
            transform.appendCoordinateSpace(name: AnyHashable(space))
            return transform
        }
    }
}

// MARK: - DisplayListView

class DisplayListView: UIView {
    private final var displayList: DisplayList
    private final var displayListPosition: CGPoint

    init(size: CGSize, displayList: DisplayList, displayListPosition: CGPoint) {
        self.displayList = displayList
        self.displayListPosition = displayListPosition
        super.init(frame: CGRect(origin: .zero, size: size))
        backgroundColor = .clear
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    override func draw(_ rect: CGRect) {
        guard let cgContext = UIGraphicsGetCurrentContext() else {
            Log.internalWarning("Failed to generate preview.")
            return
        }
        GraphicsContext.renderingTo(cgContext: cgContext) { context in
            let renderer = DisplayList.GraphicsRenderer(platformViewMode: .rendered(update: false))
            context.translateBy(x: -displayListPosition.x, y: -displayListPosition.y)
            renderer.renderDisplayList(displayList, at: .zero, in: &context)
        }
    }
}
#endif
