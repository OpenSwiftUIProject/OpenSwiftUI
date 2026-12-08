//
//  InterpolatableContent.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 7377A3587909D054D379011E12826F37 (SwiftUICore)

package import OpenAttributeGraphShims
import OpenCoreGraphicsShims

// MARK: - InterpolatableContent

package protocol InterpolatableContent {
    static var defaultTransition: ContentTransition { get }

    func requiresTransition(to other: Self) -> Bool

    var appliesTransitionsForSizeChanges: Bool { get }

    var addsDrawingGroup: Bool { get }

    func modifyTransition(state: inout ContentTransition.State, to other: Self)

    func defaultAnimation(to other: Self) -> Animation?
}

extension InterpolatableContent where Self: Equatable {
    package func requiresTransition(to other: Self) -> Bool {
        self != other
    }

    package var appliesTransitionsForSizeChanges: Bool {
        false
    }

    package var addsDrawingGroup: Bool {
        false
    }
}

extension InterpolatableContent {
    package static var defaultTransition: ContentTransition {
        .identity
    }

    package func modifyTransition(state: inout ContentTransition.State, to other: Self) {
        _openSwiftUIEmptyStub()
    }

    package func defaultAnimation(to other: Self) -> Animation? {
        nil
    }
}

// MARK: - _ViewOutputs + applyInterpolatorGroup

extension _ViewOutputs {
    package mutating func applyInterpolatorGroup<T>(
        _ group: DisplayList.InterpolatorGroup,
        content: Attribute<T>,
        inputs: _ViewInputs,
        animatesSize: Bool,
        defersRender: Bool
    ) where T: InterpolatableContent {
        guard let list = displayList else {
            return
        }
        let interpolatedDisplayList = Attribute(
            InterpolatedDisplayList(
                group: group,
                content: content,
                position: inputs.position,
                animatedPosition: inputs.animatedPosition(),
                containerPosition: inputs.containerPosition,
                size: inputs.size.cgSize,
                phase: inputs.viewPhase,
                time: inputs.time,
                transaction: inputs.transaction,
                environment: inputs.environment,
                pixelLength: inputs.pixelLength,
                list: .init(list),
                animatesSize: animatesSize,
                defersRender: defersRender,
                supportsVFD: inputs.supportsVFD,
                lastContent: nil,
                lastSize: .zero,
                resetSeed: .zero,
                contentVersion: .init()
            )
        )
        interpolatedDisplayList.flags = .transactional
        displayList = interpolatedDisplayList
    }
}

// MARK: - InterpolatedDisplayList

private struct InterpolatedDisplayList<Content>: StatefulRule, AsyncAttribute where Content: InterpolatableContent {
    let group: DisplayList.InterpolatorGroup
    @Attribute var content: Content
    @Attribute var position: CGPoint
    @Attribute var animatedPosition: CGPoint
    @Attribute var containerPosition: CGPoint
    @Attribute var size: CGSize
    @Attribute var phase: _GraphInputs.Phase
    @Attribute var time: Time
    @Attribute var transaction: Transaction
    @Attribute var environment: EnvironmentValues
    @Attribute var pixelLength: CGFloat
    @OptionalAttribute var list: DisplayList?
    let animatesSize: Bool
    let defersRender: Bool
    let supportsVFD: Bool
    var lastContent: Content?
    var lastSize: CGSize
    var resetSeed: UInt32
    var contentVersion: DisplayList.Version

    typealias Value = DisplayList

    mutating func updateValue() {
        if resetSeed != phase.resetSeed {
            resetSeed = phase.resetSeed
            lastContent = nil
            contentVersion = .init()
            group.reset()
        }
        let (content, contentChanged) = $content.changedValue()
        let size = size
        let environment = environment
        var state = environment.contentTransitionState
        let version = DisplayList.Version(forUpdate: ())
        var listener: AnimationListener?
        if let lastContent,
           (contentChanged && lastContent.requiresTransition(to: content))
           || (lastContent.appliesTransitionsForSizeChanges && lastSize != size),
           !transaction.disablesContentTransitions {
            contentVersion = version
            if state.transition.isNamed(.default) {
                state.transition = Content.defaultTransition
                state.transition.isReplaceable = true
            }
            if !state.transition.isNamed(.identity) {
                lastContent.modifyTransition(state: &state, to: content)
            }
            if state.transition.isNamed(.identity) {
                state.animation = nil
            } else {
                let transaction = Graph.withoutUpdate { self.transaction }
                if state.animation == nil {
                    state.animation = transaction.animation ?? lastContent.defaultAnimation(to: content)
                }
                if state.animation != nil {
                    listener = transaction.combinedAnimationListener
                }
            }
            state.transition.applyEnvironmentValues(
                style: state.style,
                layoutDirection: environment.layoutDirection
            )
        } else {
            if lastContent == nil {
                contentVersion = version
            }
            state.animation = nil
        }
        lastContent = content
        lastSize = size
        var rasterizationOptions = state.rasterizationOptions
        if content.addsDrawingGroup {
            rasterizationOptions.flags.insert(.isAccelerated)
        }
        group.update(
            contentSeed: DisplayList.Seed(contentVersion),
            transition: state.transition,
            animation: state.animation,
            listener: listener,
            contentsScale: Float(1 / pixelLength),
            rasterizationOptions: rasterizationOptions,
            supportsVFD: supportsVFD
        )
        let offset = animatedPosition - containerPosition
        let contentOrigin: CGPoint
        let contentOffset: CGSize
        if animatesSize {
            contentOrigin = CGPoint(offset)
            contentOffset = .zero
        } else {
            let position = position.roundedToNearestOrUp(toMultipleOf: pixelLength)
            contentOrigin = CGPoint(position - containerPosition)
            contentOffset = contentOrigin - CGPoint(offset)
        }
        var result = list ?? DisplayList()
        group.apply(
            to: &result,
            time: $time,
            contentOrigin: contentOrigin,
            contentOffset: contentOffset,
            version: version,
            defersRender: defersRender
        )
        result.translate(by: offset, version: version)
        value = result
    }
}
