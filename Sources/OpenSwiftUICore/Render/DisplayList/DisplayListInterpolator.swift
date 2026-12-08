//
//  DisplayListInterpolator.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 25C7EE19F64B0E53EE4CB01B5E3710EB (SwiftUICore)

import Foundation
package import OpenAttributeGraphShims
package import OpenCoreGraphicsShims
import OpenRenderBoxShims

// MARK: - DisplayList.InterpolatorGroup

extension DisplayList {
    package class InterpolatorGroup {
        final package var maxDuration: Double = .infinity

        deinit {
            reset()
        }

        @discardableResult
        @inline(__always)
        final func apply(
            to list: inout DisplayList,
            time: Attribute<Time>,
            contentOrigin: CGPoint,
            contentOffset: CGSize,
            version: Version,
            defersRender: Bool = false
        ) -> Bool {
            if defersRender {
                let effect = Effect.interpolatorRoot(
                    self,
                    contentOrigin: contentOrigin,
                    contentOffset: contentOffset
                )
                let item = Item(
                    .effect(effect, list),
                    frame: .zero,
                    identity: .none,
                    version: version
                )
                list = DisplayList(item)
                return true
            } else {
                return rewriteDisplayList(
                    &list,
                    time: time,
                    contentOrigin: contentOrigin,
                    contentOffset: contentOffset,
                    version: version
                )
            }
        }

        private func rewriteDisplayList(
            _ list: inout DisplayList,
            time: Attribute<Time>,
            contentOrigin: CGPoint,
            contentOffset: CGSize,
            version: Version
        ) -> Bool {
            guard list.features.contains(.interpolatorLayers) else {
                return false
            }
            var changed = false
            list.transform { item in
                let itemOrigin = CGPoint(
                    x: item.frame.origin.x + contentOrigin.x,
                    y: item.frame.origin.y + contentOrigin.y
                )
                switch item.value {
                case let .content(content):
                    guard case var .flattened(nestedList, origin, options) = content.value else {
                        return
                    }
                    let subChanged = rewriteDisplayList(
                        &nestedList,
                        time: time,
                        contentOrigin: itemOrigin,
                        contentOffset: contentOffset,
                        version: version
                    )
                    let seed = subChanged ? Seed(version) : content.seed
                    item.value = .content(Content(.flattened(nestedList, origin, options), seed: seed))
                    if subChanged {
                        changed = true
                        item.version = version
                    }
                case var .effect(effect, nestedList):
                    var subChanged = rewriteDisplayList(
                        &nestedList,
                        time: time,
                        contentOrigin: itemOrigin,
                        contentOffset: contentOffset,
                        version: version
                    )
                    switch effect {
                    case var .mask(maskList, options):
                        if rewriteDisplayList(
                            &maskList,
                            time: time,
                            contentOrigin: itemOrigin,
                            contentOffset: contentOffset,
                            version: version
                        ) {
                            subChanged = true
                        }
                        effect = .mask(maskList, options)
                    case let .interpolatorLayer(group, serial) where group === self:
                        if rewriteInterpolation(
                            serial: serial,
                            list: &nestedList,
                            time: time,
                            frame: item.frame,
                            contentOrigin: itemOrigin,
                            contentOffset: contentOffset,
                            version: version
                        ) {
                            subChanged = true
                        }
                        effect = .identity
                    default:
                        break
                    }
                    item.value = .effect(effect, nestedList)
                    if subChanged {
                        changed = true
                        item.version = version
                    }
                case .empty, .states:
                    break
                }
            }
            return changed
        }

        func reset() {
            _openSwiftUIEmptyStub()
        }

        func nextUpdate(after time: Time) -> Time {
            .infinity
        }

        var isAnimating: Bool {
            false
        }

        var features: Features {
            []
        }

        var properties: Properties {
            []
        }

        func update(
            contentSeed: Seed,
            transition: ContentTransition,
            animation: Animation?,
            listener: AnimationListener?,
            contentsScale: Float,
            rasterizationOptions: RasterizationOptions,
            supportsVFD: Bool
        ) {
            _openSwiftUIEmptyStub()
        }

        func rewriteInterpolation(
            serial: UInt32,
            list: inout DisplayList,
            time: Attribute<Time>,
            frame: CGRect,
            contentOrigin: CGPoint,
            contentOffset: CGSize,
            version: Version
        ) -> Bool {
            false
        }
    }

    // MARK: - DisplayList.UnaryInterpolatorGroup

    final package class UnaryInterpolatorGroup: InterpolatorGroup {
        private var layer: InterpolatorLayer = .init()
        private var contentsScale: Float = .zero
        private var rasterizationOptions: RasterizationOptions = .init()

        package override init() {
            super.init()
        }

        override func reset() {
            layer.reset()
        }

        override func nextUpdate(after time: Time) -> Time {
            layer.nextUpdate(after: time)
        }

        override var isAnimating: Bool {
            layer.isAnimating
        }

        override var features: Features {
            layer.features
        }

        override var properties: Properties {
            layer.properties
        }

        override func update(
            contentSeed: Seed,
            transition: ContentTransition,
            animation: Animation?,
            listener: AnimationListener?,
            contentsScale: Float,
            rasterizationOptions: RasterizationOptions,
            supportsVFD: Bool
        ) {
            layer.update(
                contentSeed: contentSeed,
                transition: transition,
                animation: animation,
                listener: listener,
                supportsVFD: supportsVFD
            )
            if self.contentsScale != contentsScale {
                self.contentsScale = contentsScale
                layer.invalidateContentsScale()
            }
            self.rasterizationOptions = rasterizationOptions
        }

        override func rewriteInterpolation(
            serial: UInt32,
            list: inout DisplayList,
            time: Attribute<Time>,
            frame: CGRect,
            contentOrigin: CGPoint,
            contentOffset: CGSize,
            version: Version
        ) -> Bool {
            layer.setDisplayList(list, origin: contentOrigin)
            guard layer.isAnimating else {
                return false
            }
            let currentTime = time.value
            if layer.time != currentTime {
                layer.time = currentTime
                layer.needsUpdate = true
            }
            ViewGraph.current.nextUpdate.views.at(time.value)
            layer.updateInterpolators(
                contentsScale: contentsScale,
                maxDuration: maxDuration
            )
            return layer.updateOutput(
                list: &list,
                frame: frame,
                contentOffset: contentOffset,
                version: version,
                rasterizationOptions: rasterizationOptions
            )
        }

        final package func apply(to item: inout Item) {
            let child = Item(
                item.value,
                frame: CGRect(origin: .zero, size: item.size),
                identity: .none,
                version: item.version
            )
            item.value = .effect(.interpolatorLayer(self, serial: 0), DisplayList(child))
        }
    }

    // MARK: - DisplayList.InterpolatorLayer

    struct InterpolatorLayer {
        private var contents: Contents = .init()
        private var removed: [Removed] = []
        var time: Time = .zero
        var renderer: DisplayList.GraphicsRenderer?
        var contentSeed: Seed = .init()
        var supportsVFD: Bool = false
        var needsUpdate: Bool = false

        init() {}

        @inline(__always)
        mutating func reset() {
            for item in removed {
                item.listener?.animationWasRemoved()
            }
            removed.removeAll()
            renderer = nil
            needsUpdate = true
        }

        @inline(__always)
        func nextUpdate(after _: Time) -> Time {
            removed.isEmpty ? contents.nextTime : time
        }

        @inline(__always)
        var isAnimating: Bool {
            !removed.isEmpty
        }

        @inline(__always)
        var features: Features {
            removed.reduce(into: contents.list.features) { features, removed in
                features.formUnion(removed.contents.list.features)
            }
        }

        @inline(__always)
        var properties: Properties {
            removed.reduce(into: contents.list.properties) { properties, removed in
                properties.formUnion(removed.contents.list.properties)
            }
        }

        mutating func update(
            contentSeed: Seed,
            transition: ContentTransition,
            animation: Animation?,
            listener: AnimationListener?,
            supportsVFD: Bool
        ) {
            if self.contentSeed != contentSeed, let animation {
                if let last = removed.last {
                    if last.phase == .pending {
                        let popped = removed.removeLast()
                        popped.listener?.animationWasRemoved()
                    } else if removed.count >= 8 {
                        remove(prefix: 0)
                    }
                }
                let rbTransition = transition.rbTransition
                let rbAnimation = ORBAnimation()
                animation.function.apply(to: rbAnimation)
                removed.append(
                    Removed(
                        contents: contents,
                        interpolator: nil,
                        transition: rbTransition,
                        animation: rbAnimation,
                        listener: listener
                    )
                )
                listener?.animationWasAdded()
                needsUpdate = true
            }
            self.contentSeed = contentSeed
            self.supportsVFD = supportsVFD
            contents.numericValue = transition.numericValue
        }

        mutating func invalidateContentsScale() {
            contents.rbList = nil
            for index in removed.indices {
                removed[index].contents.rbList = nil
                removed[index].interpolator = nil
            }
            needsUpdate = true
        }

        mutating func setDisplayList(_ list: DisplayList, origin: CGPoint) {
            guard contents.origin != origin || contents.list != list else {
                return
            }
            let numericValue = contents.numericValue
            contents = Contents(
                list: list,
                origin: origin,
                rbList: nil,
                nextTime: .infinity,
                numericValue: numericValue
            )
            needsUpdate = true
            if !removed.isEmpty {
                removed[removed.count - 1].interpolator = nil
            }
        }

        mutating func updateInterpolators(contentsScale: Float, maxDuration: Double) {
            guard needsUpdate else {
                return
            }
            needsUpdate = false
            var storage: ORBDisplayList?
            var needsRenderer = false
            var invalidated = false
            var index = 0
            while index < removed.count {
                switch removed[index].phase {
                case .pending:
                    removed[index].phase = .first
                    removed[index].begin = time
                case .first:
                    removed[index].phase = .second
                    if !CoreTesting.isRunning {
                        removed[index].begin = time
                    }
                case .second:
                    removed[index].phase = .running
                    if time - removed[index].begin > 1.0 / 30.0, !CoreTesting.isRunning {
                        removed[index].begin = time
                    }
                case .running:
                    break
                }
                if removed[index].duration >= 0,
                   time - removed[index].begin >= removed[index].duration {
                    remove(prefix: index)
                    index = 0
                    continue
                }
                let fromList: (any ORBDisplayListContents)?
                if index == 0 {
                    if removed[0].contents.render(
                        at: time,
                        renderer: &renderer,
                        storage: &storage,
                        contentsScale: contentsScale
                    ) {
                        invalidated = true
                    }
                    fromList = removed[0].contents.rbList
                } else {
                    if storage == nil {
                        storage = ORBDisplayList()
                    }
                    let elapsed = Float(max(time - removed[index - 1].begin, 0))
                    removed[index - 1].interpolator!.draw(in: storage!.state, by: elapsed)
                    fromList = storage!.moveContents()
                }
                let toList: (any ORBDisplayListContents)?
                if index < removed.count - 1 {
                    if removed[index + 1].contents.render(
                        at: time,
                        renderer: &renderer,
                        storage: &storage,
                        contentsScale: contentsScale
                    ) {
                        invalidated = true
                    }
                    toList = removed[index + 1].contents.rbList
                } else {
                    if contents.render(
                        at: time,
                        renderer: &renderer,
                        storage: &storage,
                        contentsScale: contentsScale
                    ) {
                        invalidated = true
                    }
                    toList = contents.rbList
                }
                if !invalidated, let interpolator = removed[index].interpolator {
                    let copy = interpolator.copy() as! ORBDisplayListInterpolator
                    copy.from = fromList!
                    removed[index].interpolator = copy
                } else {
                    var options: [ORBDisplayListInterpolatorOptionKey: Any] = [:]
                    options[.animation] = removed[index].animation
                    options[.transition] = removed[index].transition
                    let interpolator = ORBDisplayListInterpolator.newInterpolatorWith(
                        from: fromList!,
                        to: toList!,
                        options: options
                    )
                    removed[index].interpolator = interpolator
                    removed[index].duration = min(interpolator.activeDuration, maxDuration)
                    if time - removed[index].begin >= removed[index].duration {
                        remove(prefix: index)
                        index = 0
                        continue
                    }
                }
                if !needsRenderer {
                    needsRenderer = removed[index].contents.nextTime < .infinity
                }
                index += 1
            }
            if !needsRenderer, !(contents.nextTime < .infinity) {
                renderer = nil
            }
        }

        func updateOutput(
            list: inout DisplayList,
            frame: CGRect,
            contentOffset: CGSize,
            version: Version,
            rasterizationOptions: RasterizationOptions
        ) -> Bool {
            guard !removed.isEmpty else {
                return false
            }
            if removed.count == 1,
               removed[0].interpolator?.onlyFades ?? true,
               idsAreDisjoint(removed[0].contents.list, contents.list) {
                let progress = removed[0].animation.evaluate(atTime: time - removed[0].begin)
                let oldOrigin = CGPoint(
                    x: (removed[0].contents.origin.x - contents.origin.x) + contentOffset.width,
                    y: (removed[0].contents.origin.y - contents.origin.y) + contentOffset.height
                )
                let oldItem = Item(
                    .effect(.opacity(1 - progress), removed[0].contents.list),
                    frame: CGRect(origin: oldOrigin, size: frame.size),
                    identity: .none,
                    version: version
                )
                let newItem = Item(
                    .effect(.opacity(progress), contents.list),
                    frame: CGRect(origin: CGPoint(contentOffset), size: frame.size),
                    identity: .none,
                    version: version
                )
                list = DisplayList([oldItem, newItem])
                return true
            }
            guard let lastInterpolator = removed[removed.count - 1].interpolator else {
                list = DisplayList()
                return false
            }
            let lastRemoved = removed[removed.count - 1]
            let progress = max(Float(time - lastRemoved.begin), 0)
            let bounds = lastInterpolator.boundingRect(withProgress: progress)
            let rect = (bounds.isNull ? .zero : bounds).integral
            let rbContents = lastInterpolator.copyContents(withProgress: progress)
            var options = rasterizationOptions
            options.flags.insert(.rgbaContext)
            let content = Content(
                .drawing(rbContents, rect.origin, options),
                seed: Seed(version)
            )
            let itemOrigin = CGPoint(
                x: (contentOffset.width - contents.origin.x) + rect.origin.x,
                y: (contentOffset.height - contents.origin.y) + rect.origin.y
            )
            let item = Item(
                .content(content),
                frame: CGRect(origin: itemOrigin, size: rect.size),
                identity: .none,
                version: version
            )
            list = DisplayList(item)
            if supportsVFD {
                let velocity = lastInterpolator.maxAbsoluteVelocity(withProgress: progress)
                ViewGraph.current.nextUpdate.views.maxVelocity(velocity)
            }
            return true
        }

        private mutating func remove(prefix: Int) {
            for index in 0 ... prefix {
                removed[index].listener?.animationWasRemoved()
            }
            removed.removeSubrange(0 ... prefix)
            for index in removed.indices {
                removed[index].interpolator = nil
            }
            needsUpdate = true
        }

        private struct Removed {
            var contents: Contents
            var interpolator: ORBDisplayListInterpolator?
            var transition: ORBTransition?
            var animation: ORBAnimation
            var listener: AnimationListener?
            var begin: Time = .zero
            var duration: Double = -.infinity
            var phase: Phase = .pending
        }

        private struct Contents {
            var list: DisplayList = .init()
            var origin: CGPoint = .zero
            var rbList: (any ORBDisplayListContents)?
            var nextTime: Time = .infinity
            var numericValue: Float?

            mutating func render(
                at time: Time,
                renderer: inout DisplayList.GraphicsRenderer?,
                storage: inout ORBDisplayList?,
                contentsScale: Float
            ) -> Bool {
                if rbList != nil, time < nextTime {
                    return false
                }
                if storage == nil {
                    let list = ORBDisplayList()
                    list.deviceScale = Double(contentsScale)
                    storage = list
                }
                if renderer == nil {
                    renderer = DisplayList.GraphicsRenderer(platformViewMode: .unsupported)
                }
                if let numericValue {
                    storage!.setValue(NSNumber(value: numericValue), forAttribute: 0)
                }
                renderer!.render(at: time) {
                    var ctx = GraphicsContext(displayList: storage!, environment: EnvironmentValues())
                    if origin != .zero {
                        ctx.translateBy(x: origin.x, y: origin.y)
                    }
                    renderer!.render(list: list, in: &ctx)
                }
                nextTime = renderer!.nextTime
                rbList = storage!.moveContents()
                return true
            }
        }

        private enum Phase: Equatable {
            case pending
            case first
            case second
            case running
        }
    }
}

// MARK: - Helpers

/// Returns `true` when `a` and `b` share no non-`.none` `DisplayList.Identity`.
///
/// `InterpolatorLayer.updateOutput` uses a two-item `.opacity` cross-fade fast
/// path (`DisplayList([oldItem, newItem])`) when a single active transition
/// only fades. Placing `oldItem` and `newItem` side-by-side in the same
/// `DisplayList` is only safe when their subtrees have disjoint item
/// identities; otherwise `DisplayList.ViewUpdater` would encounter duplicate
/// identities in the same render tree, so interpolation must fall back to a
/// single flattened `.drawing` item (`identity: .none`).
///
/// - Complexity: O((m + n) log m), where `m` and `n` are the numbers of
///   non-`.none` identities in `a` and `b`.
private func idsAreDisjoint(_ a: DisplayList, _ b: DisplayList) -> Bool {
    var ids: [DisplayList.Identity] = []
    a.forEachIdentity { id, _ in
        ids.append(id)
    }
    guard !ids.isEmpty else {
        return true
    }
    ids.sort { $0.value < $1.value }
    return b.forEachIdentity { id, stop in
        let index = ids.partitionPoint { $0.value >= id.value }
        if index < ids.count, ids[index] == id {
            stop = true
        }
    }
}
