//
//  DisplayListHostedView.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: A20DF47D739D7FD0278716FD8B020A7B (SwiftUI)

import Foundation
import OpenAttributeGraphShims
import OpenCoreGraphicsShims
@_spi(ForOpenSwiftUIOnly) import OpenSwiftUICore

// MARK: - DisplayList.HostedViews

extension DisplayList {
    struct HostedViews: StatefulRule, AsyncAttribute {
        @MutableBox var state: HostedViewState

        init(state: MutableBox<HostedViewState>) {
            _state = state
        }

        struct Value {
            @MutableBox var state: HostedViewState
            var seed: UInt32

            init(state: MutableBox<HostedViewState>, seed: UInt32) {
                _state = state
                self.seed = seed
            }
        }

        mutating func updateValue() {
            state.$info = attribute
            if state.update() || !hasValue {
                value = Value(state: $state, seed: state.seed)
            }
        }

        struct Preference<K>: Rule, AsyncAttribute where K: PreferenceKey {
            @Attribute var info: HostedViews.Value

            var value: K.Value {
                let views = info.state.views
                var result = K.defaultValue
                var isFirst = true
                for key in info.state.orderedKeys {
                    guard let next = views[key]?.outputs?[K.self] else { continue }
                    if isFirst {
                        result = next.value
                        isFirst = false
                    } else {
                        K.reduce(value: &result) { next.value }
                    }
                }
                return result
            }
        }

        struct SplicedDisplayList: Rule, AsyncAttribute {
            @Attribute var info: HostedViews.Value

            var value: DisplayList {
                info.state.splicedDisplayList()
            }
        }

        struct ResponderFilter: StatefulRule, AsyncAttribute {
            @Attribute var info: HostedViews.Value
            @Attribute var size: ViewSize
            @Attribute var position: CGPoint
            @Attribute var transform: ViewTransform
            let responder: HostedViewResponder

            typealias Value = [ViewResponder]

            mutating func updateValue() {
                responder.update(
                    info: info,
                    size: $size.changedValue(),
                    position: $position.changedValue(),
                    transform: $transform.changedValue()
                )
                if !hasValue {
                    value = [responder]
                }
            }
        }
    }
}

// MARK: - DisplayList.HostedViewResponder

extension DisplayList {
    final class HostedViewResponder: DefaultLayoutViewResponder {
        var state: MutableBox<HostedViewState>?
        var size: CGSize = .zero
        var transform = ViewTransform()

        func update(
            info: HostedViews.Value,
            size: (value: ViewSize, changed: Bool),
            position: (value: CGPoint, changed: Bool),
            transform: (value: ViewTransform, changed: Bool)
        ) {
            state = info.$state
            children = info.state.orderedKeys.compactMap { key in
                guard let view = info.state.views[key] else {
                    return nil
                }
                let responder = view.responder!
                responder.children = view.outputs?[ViewRespondersKey.self]?.value ?? []
                return responder
            }
            self.size = size.value.value
            if position.changed || transform.changed {
                self.transform = transform.value
                self.transform.appendPosition(position.value)
            }
        }
    }
}

// MARK: - DisplayList.HostedViewState

extension DisplayList {
    struct HostedViewState {
        @OptionalAttribute var info: HostedViews.Value?
        @Attribute var list: DisplayList
        let parentSubgraph: Subgraph
        let inputs: _ViewInputs
        var views: [Key: ViewInfo] = [:]
        var orderedKeys: [Key] = []
        var seed: UInt32 = 0

        init(list: Attribute<DisplayList>, parentSubgraph: Subgraph, inputs: _ViewInputs) {
            _info = OptionalAttribute()
            _list = list
            self.parentSubgraph = parentSubgraph
            self.inputs = inputs
        }

        struct Key: Hashable {
            var identity: Identity
            var serial: UInt32
            var archive: UUID?

            init(index: Index, archive: ArchiveIDs?) {
                self.archive = archive?.uuid
                identity = index.identity
                serial = index.serial
            }
        }

        struct ViewInfo {
            var version = Version()
            var seed: UInt32 = 0
            var factory: any ViewFactory = EmptyViewFactory()
            var size: ViewSize = .zero
            var transform = ViewTransform()
            var environment = EnvironmentValues()
            var subgraph: Subgraph?
            var outputs: _ViewOutputs?
            var responder: DefaultLayoutViewResponder?
        }

        private struct InheritedState {
            var transform: ViewTransform
            var environment: EnvironmentValues
        }

        private struct FetchView: Rule, AsyncAttribute {
            @Attribute var info: HostedViews.Value
            let key: Key

            var value: ViewInfo {
                info.state.views[key] ?? ViewInfo()
            }
        }

        private struct Child: Rule, AsyncAttribute {
            @Attribute var view: ViewInfo

            var value: AnyView {
                view.factory.makeView()
            }
        }

        mutating func update() -> Bool {
            let (list, changed) = $list.changedValue()
            guard changed || list.features.contains(.views) else { return false }
            seed.unsafeIncrement()
            orderedKeys.removeAll(keepingCapacity: true)
            if list.features.contains(.views) {
                var index = Index()
                var state = InheritedState(transform: inputs.transform.value, environment: inputs.environment.value)
                updateViews(in: list, index: &index, archive: nil, position: inputs.position.value, state: &state)
            }
            reclaim()
            return true
        }

        private mutating func updateViews(
            in list: DisplayList,
            index: inout Index,
            archive: ArchiveIDs?,
            position: CGPoint,
            state: inout InheritedState
        ) {
            guard list.features.contains(.views) else { return }
            for item in list.items {
                let saved = index.enter(identity: item.identity)
                defer { index.leave(index: saved) }
                var position = position + CGSize(item.frame.origin)
                switch item.value {
                case let .content(content):
                    switch content.value {
                    case let .view(factory):
                        let key = Key(index: index, archive: archive)
                        updateView(
                            &views[key, default: ViewInfo()],
                            key: key,
                            factory: factory,
                            item: item,
                            position: position,
                            state: state
                        )
                        orderedKeys.append(key)
                    case let .flattened(child, _, _):
                        updateViews(in: child, index: &index, archive: archive, position: position, state: &state)
                    default:
                        break
                    }
                case let .effect(effect, child):
                    var archive = archive
                    var oldTransform: ViewTransform?
                    var oldEnvironment: EnvironmentValues?
                    switch effect {
                    case let .archive(ids):
                        archive = ids
                    case let .mask(mask, _):
                        updateViews(in: mask, index: &index, archive: archive, position: position, state: &state)
                    case let .transform(transform):
                        oldTransform = state.transform
                        state.transform.resetPosition(position)
                        position = .zero
                        if let affine = transform.affineTransform {
                            state.transform.appendAffineTransform(affine, inverse: true)
                        } else if let projection = transform.projectionTransform {
                            state.transform.appendProjectionTransform(projection, inverse: true)
                        }
                    case let .contentTransition(transition):
                        oldEnvironment = state.environment
                        state.environment.contentTransitionState = transition
                    case let .view(factory):
                        let key = Key(index: index, archive: archive)
                        updateView(
                            &views[key, default: ViewInfo()],
                            key: key,
                            factory: factory,
                            item: item,
                            position: position,
                            state: state
                        )
                        orderedKeys.append(key)
                    default:
                        break
                    }
                    updateViews(in: child, index: &index, archive: archive, position: position, state: &state)
                    if let oldTransform {
                        state.transform = oldTransform
                    }
                    if let oldEnvironment {
                        state.environment = oldEnvironment
                    }
                case let .states(states):
                    for (_, child) in states {
                        updateViews(in: child, index: &index, archive: archive, position: position, state: &state)
                    }
                case .empty:
                    break
                @unknown default:
                    _openSwiftUIUnreachableError()
                }
            }
        }

        private func updateView(
            _ view: inout ViewInfo,
            key: Key,
            factory: any ViewFactory,
            item: Item,
            position: CGPoint,
            state: InheritedState
        ) {
            if view.subgraph == nil {
                let subgraph = Subgraph(graph: parentSubgraph.graph)
                parentSubgraph.addChild(subgraph)
                view.subgraph = subgraph
                subgraph.apply {
                    let fetched = Attribute(FetchView(info: $info!, key: key))
                    var childInputs = inputs
                    childInputs.copyCaches()
                    childInputs.position = ViewGraph.current.$zeroPoint
                    childInputs.containerPosition = childInputs.position
                    childInputs.transform = fetched[offset: { .of(&$0.transform) }]
                    childInputs.environment = fetched[offset: { .of(&$0.environment) }]
                    childInputs.size = fetched[offset: { .of(&$0.size) }]
                    let child = Attribute(Child(view: fetched))
                    view.outputs = AnyView._makeView(view: _GraphValue(child), inputs: childInputs)
                    view.responder = DefaultLayoutViewResponder(inputs: inputs)
                }
                Update.enqueueAction(reason: nil) {
                    if subgraph.isValid {
                        subgraph.update(flags: .transactional)
                    }
                }
            }
            view.version = item.version
            view.seed = seed
            view.factory = factory
            view.size = .fixed(item.frame.size)
            view.transform = state.transform
            view.transform.resetPosition(position)
            view.environment = state.environment
        }

        private mutating func reclaim() {
            guard !views.isEmpty else { return }
            views = views.filter { _, view in
                guard view.seed != seed else { return true }
                view.subgraph?.willRemove()
                view.subgraph?.invalidate()
                return false
            }
            if orderedKeys.count < orderedKeys.capacity / 4 {
                var keys: [Key] = []
                keys.append(contentsOf: orderedKeys)
                orderedKeys = keys
            }
        }

        fileprivate mutating func splicedDisplayList() -> DisplayList {
            var result = list
            guard result.features.contains(.views) else { return result }
            var index = Index()
            _ = spliceViews(into: &result, index: &index, archive: nil, substitutions: [:])
            return result
        }

        private func spliceViews(
            into list: inout DisplayList,
            index: inout Index,
            archive: ArchiveIDs?,
            substitutions: [Identity: DisplayList]
        ) -> Version {
            guard list.features.contains(.views) else { return list.version }
            let items = list.items
            list = DisplayList()
            var version = Version()
            for var item in items {
                let saved = index.enter(identity: item.identity)
                defer { index.leave(index: saved) }
                switch item.value {
                case var .content(content):
                    switch content.value {
                    case .view:
                        let key = Key(index: index, archive: archive)
                        if let child = views[key]?.outputs?[DisplayList.Key.self]?.value {
                            item.value = .effect(archive == nil ? .identity : .archive(nil), child)
                            item.version.combine(with: child.version)
                        } else {
                            item.value = .empty
                        }
                    case let .placeholder(id):
                        if var child = substitutions[id], let archive {
                            let updated = spliceViews(into: &child, index: &index, archive: archive, substitutions: substitutions)
                            item.value = .effect(.archive(archive), child)
                            item.version.combine(with: updated)
                        } else {
                            item.value = .empty
                        }
                    case .flattened(var child, let origin, let options):
                        item.value = .empty
                        content.value = .placeholder(id: .none)
                        let updated = spliceViews(into: &child, index: &index, archive: archive, substitutions: substitutions)
                        content.value = .flattened(child, origin, options)
                        item.value = .content(content)
                        item.version.combine(with: updated)
                    default:
                        break
                    }
                case var .effect(effect, child):
                    var archive = archive
                    var substitutions = substitutions
                    item.value = .empty
                    switch effect {
                    case let .archive(ids):
                        archive = ids
                    case .mask(var mask, let options):
                        effect = .identity
                        let updated = spliceViews(into: &mask, index: &index, archive: archive, substitutions: substitutions)
                        effect = .mask(mask, options)
                        item.version.combine(with: updated)
                    case let .view(factory):
                        let key = Key(index: index, archive: archive)
                        if let output = views[key]?.outputs?[DisplayList.Key.self] {
                            // The live view can place its archived content at a placeholder.
                            substitutions[factory.identity] = child
                            child = output.value
                        } else {
                            child = DisplayList()
                        }
                        effect = archive == nil ? .identity : .archive(nil)
                    default:
                        break
                    }
                    let updated = spliceViews(into: &child, index: &index, archive: archive, substitutions: substitutions)
                    item.value = .effect(effect, child)
                    item.version.combine(with: updated)
                case var .states(states):
                    for i in states.indices {
                        let updated = spliceViews(into: &states[i].1, index: &index, archive: archive, substitutions: substitutions)
                        item.version.combine(with: updated)
                    }
                    item.value = .states(states)
                case .empty:
                    break
                @unknown default:
                    _openSwiftUIUnreachableError()
                }
                list.append(item)
                version.combine(with: item.version)
            }
            return version
        }
    }
}
