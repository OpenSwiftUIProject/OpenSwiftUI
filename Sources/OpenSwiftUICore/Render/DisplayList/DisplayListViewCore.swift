//
//  DisplayListViewCore.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 906748045D0A75D9438A7F6A9742F7E4 (SwiftUICore)

package import OpenQuartzCoreShims
import Foundation
import OpenSwiftUI_SPI

// MARK: - DisplayList.ViewUpdater.Platform + CoreView

extension DisplayList.ViewUpdater.Platform {
    package func viewLayer(_ view: AnyObject) -> CALayer {
        #if canImport(QuartzCore)
        CoreViewLayer(system: viewSystem, view: view)
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    @inline(__always)
    func subviews(_ view: AnyObject) -> [AnyObject] {
        #if canImport(QuartzCore)
        CoreViewSubviews(system: viewSystem, view: view) as [AnyObject]
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    @inline(__always)
    func removeFromSuperview(_ view: AnyObject) {
        #if canImport(QuartzCore)
        CoreViewRemoveFromSuperview(system: viewSystem, view: view)
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    @inline(__always)
    func addSubview(_ child: AnyObject, to parent: AnyObject, at index: Int) {
        #if canImport(QuartzCore)
        CoreViewAddSubview(
            system: viewSystem,
            parent: parent,
            child: child,
            index: UInt(index)
        )
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    @inline(__always)
    func setFrame(_ frame: CGRect, of view: AnyObject) {
        #if canImport(QuartzCore)
        CoreViewSetFrame(system: viewSystem, view: view, frame: frame)
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    @inline(__always)
    func frame(of view: AnyObject) -> CGRect? {
        #if canImport(QuartzCore)
        CoreViewGetFrame(system: viewSystem, view: view)
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    @inline(__always)
    func bounds(of view: AnyObject) -> CGRect? {
        #if canImport(Darwin)
        view.bounds
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    @inline(__always)
    func maskView(_ view: AnyObject) -> AnyObject? {
        #if canImport(QuartzCore)
        CoreViewMaskView(system: viewSystem, view: view) as AnyObject?
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }

    @inline(__always)
    func setClipsToBounds(_ clips: Bool, of view: AnyObject, onLayer: Bool) {
        #if canImport(QuartzCore)
        CoreViewSetClipsToBounds(
            system: viewSystem,
            view: view,
            clips: clips,
            onLayer: onLayer
        )
        #else
        _openSwiftUIPlatformUnimplementedWarning()
        #endif
    }

    @inline(__always)
    func setGeometry(
        of view: AnyObject,
        useViewAPIs: Bool,
        positionChanged: Bool,
        boundsOriginChanged: Bool,
        boundsSizeChanged: Bool,
        position: CGPoint,
        bounds: CGRect
    ) {
        #if canImport(QuartzCore)
        CoreViewSetGeometry(
            system: viewSystem,
            view: view,
            useViewAPIs: useViewAPIs,
            positionChanged: positionChanged,
            boundsOriginChanged: boundsOriginChanged,
            boundsSizeChanged: boundsSizeChanged,
            position: position,
            bounds: bounds
        )
        #else
        _openSwiftUIPlatformUnimplementedWarning()
        #endif
    }

    @inline(__always)
    func setMaskGeometry(of view: AnyObject, bounds: CGRect) {
        #if canImport(QuartzCore)
        CoreViewSetMaskGeometry(system: viewSystem, view: view, bounds: bounds)
        #else
        _openSwiftUIPlatformUnimplementedWarning()
        #endif
    }

    func forEachChild(
        of viewInfo: DisplayList.ViewUpdater.ViewInfo,
        do body: (AnyObject) -> Void
    ) {
        let kind = viewInfo.state.kind
        if kind.isContainer {
            for subview in subviews(viewInfo.container) {
                body(subview)
            }
        }
        if kind == .mask,
           let maskView = maskView(viewInfo.view) {
            for subview in subviews(maskView) {
                body(subview)
            }
        }
    }

    func setShadow(_ shadow: ResolvedShadowStyle?, layer: CALayer) {
        #if canImport(QuartzCore)
        if let shadow {
            if viewSystem != .caLayer, let delegate = layer.delegate {
                let view = delegate as AnyObject
                CoreViewSetShadow(
                    system: CoreViewResolvedSystem(system: viewSystem, view: view),
                    view: view,
                    color: shadow.color.cgColor,
                    radius: shadow.radius,
                    offset: shadow.offset
                )
            } else {
                CoreViewSetShadow(
                    system: .caLayer,
                    view: layer,
                    color: shadow.color.cgColor,
                    radius: shadow.radius,
                    offset: shadow.offset
                )
            }
        } else {
            if viewSystem != .caLayer, let delegate = layer.delegate {
                let view = delegate as AnyObject
                CoreViewSetShadow(
                    system: CoreViewResolvedSystem(system: viewSystem, view: view),
                    view: view,
                    color: nil,
                    radius: 0,
                    offset: .zero
                )
            } else {
                CoreViewSetShadow(
                    system: .caLayer,
                    view: layer,
                    color: nil,
                    radius: 0,
                    offset: .zero
                )
            }
        }
        #else
        _openSwiftUIPlatformUnimplementedWarning()
        #endif
    }
}

// MARK: - DisplayList.GraphicsRenderer + CoreView

extension DisplayList.GraphicsRenderer {
    func drawPlatformView(
        _ view: AnyObject,
        in ctx: GraphicsContext,
        size: CGSize,
        update: Bool
    ) {
        #if canImport(QuartzCore)
        if let layer = CoreViewSpeculativeLayer(view: view) {
            drawPlatformLayer(layer, in: ctx, size: size, update: update)
        } else if isAppKitBased() {
            drawAppKitView(view, in: ctx, size: size, update: update)
        }
        #else
        _openSwiftUIPlatformUnimplementedWarning()
        #endif
    }

    #if canImport(QuartzCore)
    private func drawAppKitView(
        _ view: AnyObject,
        in ctx: GraphicsContext,
        size: CGSize,
        update: Bool
    ) {
        ctx.drawLayer { layerCtx in
            let oldFrame = CoreViewGetFrame(system: .default, view: view)
            if update {
                CoreViewSetFrame(
                    system: .default,
                    view: view,
                    frame: CGRect(origin: .zero, size: size)
                )
            }
            layerCtx.withCGContext { cgContext in
                CoreViewDisplayIgnoringOpacity(
                    system: .default,
                    view: view,
                    context: cgContext
                )
            }
            if update {
                CoreViewSetFrame(system: .default, view: view, frame: oldFrame)
            }
        }
    }
    #endif
}
