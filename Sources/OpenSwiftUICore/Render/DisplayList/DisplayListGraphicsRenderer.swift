//
//  DisplayListGraphicsRenderer.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: EFAEDE41CB8C85EF3A6A18DC05438A3C (SwiftUICore)

package import Foundation
package import OpenCoreGraphicsShims
import OpenRenderBoxShims
import OpenSwiftUI_SPI
#if canImport(QuartzCore)
import QuartzCore_Private
#endif

// MARK: - DisplayList.GraphicsRenderer

extension DisplayList {
    final package class GraphicsRenderer {
        package enum PlatformViewMode {
            case ignored
            case unsupported
            case rendered(update: Bool)
        }

        private struct Cache {
            var callbacks: [CallbackKey: any ORBDisplayListContents] = [:]
            var animators: [AnimatorKey: any _DisplayList_AnyEffectAnimator] = [:]

            struct CallbackKey: Hashable {
                var index: DisplayList.Index.ID
                var seed: DisplayList.Seed
                var scale: CGFloat
            }

            struct AnimatorKey: Hashable {
                var index: DisplayList.Index.ID
            }
        }

        private var oldCache: Cache = .init()
        private var newCache: Cache = .init()
        private var index: DisplayList.Index = .init()
        private var time: Time = .zero
        var nextTime: Time = .infinity
        private var stableIDs: _DisplayList_StableIdentityMap? = nil
        private var inTransitionGroup: Bool = false
        private var stateHashes: [StrongHash] = []
        package var platformViewMode: PlatformViewMode

        package init(platformViewMode: PlatformViewMode) {
            self.platformViewMode = platformViewMode
            _ = index.enter(identity: DisplayList.Identity())
        }

        package func render(at time: Time, do body: () -> Void) {
            let savedIndex = index
            defer { index = savedIndex }
            self.time = time
            self.nextTime = .infinity
            body()
            oldCache = Cache()
            swap(&oldCache, &newCache)
        }

        package func renderDisplayList(
            _ list: DisplayList,
            at time: Time,
            in ctx: inout GraphicsContext
        ) {
            render(at: time) {
                render(list: list, in: &ctx)
            }
        }

        package func render(list: DisplayList, in ctx: inout GraphicsContext) {
            let oldID = ctx.identifier
            let oldNamespace = ctx.storage.state.identifierNamespace
            defer {
                ctx.drawingState.setIdentifier(oldID, in: oldNamespace)
            }
            for item in list.items {
                let savedIndex = index.enter(identity: item.identity)
                if item.identity != .none {
                    if let stableID = stableIDs?[item.identity] {
                        ctx.drawingState.setIdentifier(
                            stableID.serial,
                            in: ORBUUID(hash: stableID.hash)
                        )
                    } else {
                        ctx.identifier = item.identity.value
                    }
                }
                render(item: item, in: &ctx)
                index.leave(index: savedIndex)
            }
        }

        package func render(item: DisplayList.Item, in ctx: inout GraphicsContext) {
            switch item.value {
            case .empty:
                break
            case let .content(content):
                switch content.value {
                case let .backdrop(backdrop):
                    var subCtx = ctx
                    let filterRect = CGRect(origin: .zero, size: item.size)
                    for filter in backdrop.filters.reversed() {
                        subCtx.addFilter(filter, in: filterRect)
                    }
                    subCtx.fill(
                        Path(item.frame),
                        with: GraphicsContext.Shading(storage: .backdrop(backdrop.color))
                    )
                case let .color(color):
                    ctx.fill(Path(item.frame), with: .color(color))
                case let .chameleonColor(fallback, filters):
                    var subCtx = ctx
                    let filterRect = CGRect(origin: .zero, size: item.size)
                    for filter in filters.reversed() {
                        subCtx.addFilter(filter, in: filterRect)
                    }
                    subCtx.fill(Path(item.frame), with: .color(fallback))
                case let .image(graphicsImage):
                    ctx.draw(graphicsImage, in: item.frame)
                case let .shape(path, paint, fillStyle):
                    let position = item.position
                    ctx.translateBy(x: position.x, y: position.y)
                    paint.draw(
                        path: path,
                        style: .fill(fillStyle),
                        in: ctx,
                        bounds: CGRect(origin: .zero, size: item.size)
                    )
                    ctx.translateBy(x: -position.x, y: -position.y)
                case let .shadow(path, shadow):
                    var subCtx = ctx
                    subCtx.translateBy(x: item.position.x, y: item.position.y)
                    let resolvedShadow = GraphicsContext.Filter.ResolvedShadow(
                        color: shadow.color,
                        radius: shadow.radius,
                        offset: shadow.offset,
                        midpoint: shadow.midpoint,
                        blend: subCtx.blendMode,
                        options: .shadowOnly
                    )
                    subCtx.addFilter(GraphicsContext.Filter(storage: .resolvedShadow(resolvedShadow)))
                    subCtx.fill(path, with: .color(Color.Resolved.white))
                case let .platformView(factory):
                    drawImplicitLayer(in: &ctx) { layerCtx in
                        layerCtx.translateBy(x: item.position.x, y: item.position.y)
                        factory.renderPlatformView(in: layerCtx, size: item.size, renderer: self)
                    }
                case let .platformLayer(factory):
                    let position = item.position
                    ctx.translateBy(x: position.x, y: position.y)
                    factory.renderPlatformLayer(in: ctx, size: item.size, renderer: self)
                    ctx.translateBy(x: -position.x, y: -position.y)
                case let .text(textView, size):
                    drawImplicitLayer(in: &ctx) { layerCtx in
                        layerCtx.translateBy(x: item.position.x, y: item.position.y)
                        let scale = max(layerCtx.userToDeviceScale.rounded(), 1)
                        let key = Cache.CallbackKey(
                            index: index.id,
                            seed: content.seed,
                            scale: scale
                        )
                        let contents = oldCache.callbacks[key] ?? {
                            let list = ORBDisplayList()
                            list.defaultColorSpace = layerCtx.storage.state.defaultColorSpace
                            list.deviceScale = scale
                            let cgContext = list.state.beginCGContext(alpha: 1, flags: 0)
                            let platformContext = CoreGraphicsContext(cgContext: cgContext)
                            platformContext.push()
                            textView.text.draw(
                                in: CGRect(origin: .zero, size: size),
                                with: size,
                                renderer: textView.renderer
                            )
                            platformContext.pop()
                            list.state.endCGContext()
                            return list.moveContents()
                        }()
                        newCache.callbacks[key] = contents
                        layerCtx.draw(contentsOf: contents)
                    }
                case let .flattened(subList, offset, options):
                    let dx = item.position.x - offset.x
                    let dy = item.position.y - offset.y
                    if options.flags.contains(.requiresLayer) {
                        ctx.drawLayer(flags: []) { layerCtx in
                            layerCtx.translateBy(x: dx, y: dy)
                            render(list: subList, in: &layerCtx)
                        }
                    } else {
                        ctx.translateBy(x: dx, y: dy)
                        render(list: subList, in: &ctx)
                        ctx.translateBy(x: -dx, y: -dy)
                    }
                case let .drawing(rbContents, offset, options):
                    let dx = item.position.x - offset.x
                    let dy = item.position.y - offset.y
                    if options.flags.contains(.requiresLayer) {
                        drawImplicitLayer(in: &ctx) { layerCtx in
                            layerCtx.translateBy(x: dx, y: dy)
                            layerCtx.draw(displayList: rbContents)
                        }
                    } else {
                        ctx.translateBy(x: dx, y: dy)
                        ctx.draw(displayList: rbContents)
                        ctx.translateBy(x: -dx, y: -dy)
                    }
                case .view, .placeholder:
                    break
                }
            case .effect(var effect, let subList):
                let position = item.position
                ctx.translateBy(x: position.x, y: position.y)
                defer { ctx.translateBy(x: -position.x, y: -position.y) }
                if case let .animation(animation) = effect {
                    let key = Cache.AnimatorKey(index: index.id)
                    var animator = oldCache.animators[key] ?? animation.makeAnimator()
                    let (evaluated, finished) = animator.evaluate(animation, at: time, size: item.size)
                    if !finished {
                        nextTime = time
                    }
                    newCache.animators[key] = animator
                    effect = evaluated
                }
                switch effect {
                case .identity, .backdropGroup, .properties, .view,
                     .accessibility, .platform, .interpolatorRoot, .interpolatorLayer:
                    render(list: subList, in: &ctx)
                case .geometryGroup:
                    var subCtx = ctx
                    let state = subCtx.drawingState
                    var ctm = state.ctm
                    if !ctm.isIdentity {
                        state.ctm = .identity
                        state.addAffineTransform(&ctm)
                    }
                    subCtx.drawLayer(flags: .onlyMetadata) { layerCtx in
                        render(list: subList, in: &layerCtx)
                    }
                case .compositingGroup:
                    ctx.drawLayer(flags: []) { layerCtx in
                        render(list: subList, in: &layerCtx)
                    }
                case let .archive(archiveIDs):
                    let oldStableIDs = stableIDs
                    stableIDs = archiveIDs?.stableIDs
                    index.updateArchive(entering: archiveIDs != nil)
                    render(list: subList, in: &ctx)
                    stableIDs = oldStableIDs
                case let .platformGroup(factory):
                    factory.renderPlatformGroup(subList, in: ctx, size: item.size, renderer: self)
                case let .opacity(opacity):
                    var subCtx = ctx
                    subCtx.opacity *= Double(opacity)
                    render(list: subList, in: &subCtx)
                case let .blendMode(mode):
                    var subCtx = ctx
                    switch mode {
                    case let .blendMode(blendMode):
                        subCtx.blendMode = blendMode
                    case let .caFilter(filter):
                        #if canImport(QuartzCore)
                        if filter is CAFilter {
                            subCtx.blendMode = .normal
                        }
                        #else
                        _ = filter
                        #endif
                    }
                    render(list: subList, in: &subCtx)
                case let .clip(path, fillStyle, options):
                    var subCtx = ctx
                    subCtx.clip(to: path, style: fillStyle, options: options)
                    render(list: subList, in: &subCtx)
                case let .mask(maskList, options):
                    var subCtx = ctx
                    subCtx.clipToLayer(opacity: 1, options: options) { maskCtx in
                        render(list: maskList, in: &maskCtx)
                    }
                    render(list: subList, in: &subCtx)
                case let .transform(transform):
                    var subCtx = ctx
                    switch transform {
                    case let .affine(matrix):
                        subCtx.concatenate(matrix)
                    case let .projection(projection):
                        subCtx.addFilter(.projectionTransform(projection))
                    case let .rotation(rotation):
                        subCtx.addFilter(GraphicsContext.Filter(storage: .rotation(rotation)))
                    case let .rotation3D(rotation3D):
                        subCtx.addFilter(GraphicsContext.Filter(storage: .rotation3D(rotation3D)))
                    }
                    render(list: subList, in: &subCtx)
                case let .filter(filter):
                    var subCtx = ctx
                    if case let .vibrantColorMatrix(matrix) = filter {
                        subCtx.clipToLayer { maskCtx in
                            render(list: subList, in: &maskCtx)
                        }
                        subCtx.addFilter(
                            GraphicsContext.Filter(
                                storage: .colorMatrix(matrix, premultiplied: false)
                            )
                        )
                        subCtx.fill(Path(subCtx.clipBoundingRect), with: .backdrop)
                    } else {
                        subCtx.addFilter(filter, in: CGRect(origin: .zero, size: item.size))
                        render(list: subList, in: &subCtx)
                    }
                case .animation:
                    preconditionFailure("nested animation")
                case let .contentTransition(state):
                    let savedInTransitionGroup = inTransitionGroup
                    defer { inTransitionGroup = savedInTransitionGroup }
                    var subCtx = ctx
                    if !state.options.intersection([.formsGroup, .implicitGroup]).isEmpty {
                        subCtx.setTransition(state.transition)
                        let formsGroup = state.options.contains(.formsGroup)
                        inTransitionGroup = inTransitionGroup || formsGroup
                        if formsGroup {
                            subCtx.drawLayer(flags: .onlyMetadata) { layerCtx in
                                render(list: subList, in: &layerCtx)
                            }
                        } else {
                            render(list: subList, in: &subCtx)
                        }
                    } else {
                        render(list: subList, in: &subCtx)
                    }
                case let .state(hash):
                    stateHashes.append(hash)
                    render(list: subList, in: &ctx)
                    _ = stateHashes.removeLast()
                case let .interpolatorAnimation(interpolatorAnimation):
                    var subCtx = ctx
                    let id = interpolatorAnimation.value.map { ORBUUID(hash: $0) } ?? ORBUUID()
                    subCtx._addAnimation(interpolatorAnimation.animation, id: id)
                    subCtx.drawLayer(flags: .onlyMetadata) { layerCtx in
                        render(list: subList, in: &layerCtx)
                    }
                }
            case let .states(states):
                guard let stateHash = stateHashes.popLast() else {
                    break
                }
                defer {
                    stateHashes.append(stateHash)
                }
                if let (_, subList) = states.first(where: { $0.0 == stateHash }) {
                    let position = item.position
                    ctx.translateBy(x: position.x, y: position.y)
                    render(list: subList, in: &ctx)
                    ctx.translateBy(x: -position.x, y: -position.y)
                }
            }
        }

        package func drawImplicitLayer(
            in ctx: inout GraphicsContext,
            content: (inout GraphicsContext) -> Void
        ) {
            let saved = inTransitionGroup
            inTransitionGroup = false
            defer { inTransitionGroup = saved }
            ctx.drawLayer(flags: saved ? [] : .lowersTransition, content: content)
        }

        package func renderPlatformView(
            _ view: AnyObject?,
            in ctx: GraphicsContext,
            size: CGSize,
            viewType: any Any.Type
        ) {
            switch platformViewMode {
            case .ignored:
                return
            case .unsupported:
                break
            case let .rendered(update):
                if let view {
                    drawPlatformView(view, in: ctx, size: size, update: update)
                    return
                }
            }
            Log.externalWarning("Unable to render flattened version of \(viewType).")
            ctx.drawLayer { layerCtx in
                layerCtx.renderMissingPlatformView(size: size)
            }
        }
    }
}

// MARK: - GraphicsContext + Missing Platform View

extension GraphicsContext {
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
