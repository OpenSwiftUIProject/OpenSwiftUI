//
//  DisplayListAccessibility.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: F67A5B088801B75514018BB348F773CD (SwiftUI)

import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - DisplayList.AccessibilityUpdater

extension DisplayList {
    final class AccessibilityUpdater {
        private var seed = Seed()
        private weak var host: (any ViewRendererHost)?
        private(set) var root: AccessibilityNode?
        private var cache: [Index.ID: CacheValue] = [:]
        private(set) var latestVersion = Version()

        private struct CacheValue {
            var node: AccessibilityNode
            var attachmentVersions: [AccessibilityAttachmentToken: Version]
        }

        private struct AttachmentStorage {
            var nodeAttachments: [AccessibilityNodeAttachment]
            var transform: ViewTransform
            var size: CGSize
            var path: Path
            var token: AccessibilityAttachmentToken
            var version: Version
        }

        private struct DeferredAttachment {
            enum Storage {
                case attachment(AccessibilityAttachment)
                case behavior(AccessibilityChildBehaviorKind)
            }

            var storage: Storage
            var token: AccessibilityAttachmentToken?
        }

        private struct State {
            var index = Index()
            var position: CGPoint = .zero
            var transform: ViewTransform
            var path = Path()
            var version: Version
            var attachments: [AttachmentStorage] = []
            var container: AccessibilityNode
            var hash: StrongHash?
            var deferredAttachment: DeferredAttachment?
            var nodeIndex = 0
            var attachmentIndex = 0
        }

        init(host: any ViewRendererHost) {
            self.host = host
            createRoot()
        }

        func reset() {
            createRoot()
            cache = [:]
        }

        private func createRoot() {
            guard let host else { return }
            let node = AccessibilityNode(viewRendererHost: host, isFromDisplayList: true)
            var properties = AccessibilityProperties()
            properties.visibility[.container] = true
            node.addAttachment(.properties(properties), isInPlatformItemList: false, token: nil)
            root = node
        }

        func update(
            list: DisplayList,
            size: CGSize,
            transform: ViewTransform,
            geometryChanged: Bool
        ) -> Bool {
            let version = list.version
            guard seed != Seed(version) || geometryChanged, let root else { return false }
            seed = Seed(version)
            var state = State(transform: transform, version: version, container: root)
            for item in list.items {
                update(item: item, state: &state)
            }
            if state.container.children.count > state.nodeIndex {
                remove(state.nodeIndex ..< state.container.children.count, state: &state)
            }
            cache = cache.filter { $0.value.node.version == version }
            return latestVersion == version
        }

        @inline(__always)
        private func withSubState(
            _ state: inout State,
            _ body: (inout State) -> Void
        ) {
            var subState = state
            body(&subState)
            state.nodeIndex = subState.nodeIndex
            state.attachmentIndex = subState.attachmentIndex
        }

        private func update(item: Item, state: inout State) {
            let savedIndex = state.index.enter(identity: item.identity)
            defer { state.index.leave(index: savedIndex) }

            switch item.value {
            case let .content(content):
                switch content.value {
                case let .shape(path, _, _):
                    withSubState(&state) { state in
                        state.path.accessibilityUnion(
                            path.offsetBy(dx: state.position.x, dy: state.position.y)
                        )
                        let token = AccessibilityAttachmentToken(state.index.identity.value)
                        if !state.container.hasAttachment(token: token) {
                            state.container.addAttachment(
                                AccessibilityAttachment(),
                                isInPlatformItemList: false,
                                token: token
                            )
                        }
                        state.container.updatePath(state.path, token: token)
                    }
                case let .flattened(list, _, _):
                    withSubState(&state) { state in
                        state.position += CGSize(item.frame.origin)
                        for item in list.items {
                            update(item: item, state: &state)
                        }
                    }
                default:
                    break
                }
            case let .effect(effect, list):
                switch effect {
                case let .archive(ids):
                    state.index.updateArchive(entering: ids != nil)
                    let oldPosition = state.position
                    state.position += CGSize(item.frame.origin)
                    for item in list.items {
                        update(item: item, state: &state)
                    }
                    state.position = oldPosition
                case let .transform(transform):
                    if let affine = transform.affineTransform {
                        withSubState(&state) { state in
                            state.position += CGSize(item.frame.origin)
                            state.transform.resetPosition(state.position)
                            state.transform.appendAffineTransform(affine, inverse: true)
                            for item in list.items {
                                update(item: item, state: &state)
                            }
                        }
                    } else if let projection = transform.projectionTransform {
                        withSubState(&state) { state in
                            state.position += CGSize(item.frame.origin)
                            state.transform.resetPosition(state.position)
                            state.transform.appendProjectionTransform(projection, inverse: true)
                            for item in list.items {
                                update(item: item, state: &state)
                            }
                        }
                    }
                case let .accessibility(attachments):
                    withSubState(&state) { state in
                        addAttachments(attachments, item: item, state: &state) { state in
                            for item in list.items {
                                update(item: item, state: &state)
                            }
                        }
                    }
                case let .state(hash):
                    withSubState(&state) { state in
                        state.hash = hash
                        state.position += CGSize(item.frame.origin)
                        for item in list.items {
                            update(item: item, state: &state)
                        }
                    }
                default:
                    let oldPosition = state.position
                    state.position += CGSize(item.frame.origin)
                    for item in list.items {
                        update(item: item, state: &state)
                    }
                    state.position = oldPosition
                }
            case let .states(states):
                guard let hash = state.hash else { return }
                let oldPosition = state.position
                state.position += CGSize(item.frame.origin)
                if let (_, list) = states.first(where: { $0.0 == hash }) {
                    for item in list.items {
                        update(item: item, state: &state)
                    }
                }
                state.position = oldPosition
            case .empty:
                break
            @unknown default:
                _openSwiftUIUnreachableError()
            }
        }

        private func addAttachments(
            _ attachments: [AccessibilityNodeAttachment],
            item: Item,
            state: inout State,
            _ body: (inout State) -> Void
        ) {
            state.position += CGSize(item.frame.origin)
            var transform = state.transform
            transform.appendPosition(state.position)
            let token = AccessibilityAttachmentToken(state.index.identity.value)
            state.attachments.append(
                AttachmentStorage(
                    nodeAttachments: attachments,
                    transform: transform,
                    size: item.frame.size,
                    path: state.path,
                    token: token,
                    version: item.version
                )
            )
            guard let first = attachments.first else {
                body(&state)
                state.attachmentIndex = 0
                return
            }
            switch first.kind {
            case .standard:
                if first.createsNode {
                    createNode(item: item, state: &state, body)
                } else {
                    body(&state)
                    state.attachmentIndex = 0
                }
            case .placeholder:
                let oldNodeIndex = state.nodeIndex
                let oldContainer = state.container
                body(&state)
                if first.createsNode && state.container === oldContainer && state.nodeIndex == oldNodeIndex {
                    createNode(item: item, state: &state, body)
                } else {
                    state.attachmentIndex = 0
                }
            @unknown default:
                _openSwiftUIUnreachableError()
            }
        }

        private func createNode(
            item: Item,
            state: inout State,
            _ body: (inout State) -> Void
        ) {
            let oldNodeIndex = state.nodeIndex
            let oldAttachmentIndex = state.attachmentIndex
            if let node = addNode(item: item, state: &state) {
                state.container = node
                state.nodeIndex = 0
                state.attachmentIndex = 0
                state.attachments = []
                body(&state)
                if state.container.children.count > state.nodeIndex {
                    remove(state.nodeIndex ..< state.container.children.count, state: &state)
                }
                state.nodeIndex = oldNodeIndex + 1
                if let deferredAttachment = state.deferredAttachment {
                    let attachment: AccessibilityAttachment
                    switch deferredAttachment.storage {
                    case let .attachment(deferred):
                        attachment = deferred
                    case let .behavior(behavior):
                        switch behavior {
                        case .combine:
                            attachment = AccessibilityChildBehavior.Combine.combine(
                                children: node.children,
                                options: .preservePlatformElement
                            )
                        case .contain:
                            attachment = AccessibilityAttachment(
                                properties: AccessibilityProperties(
                                    AccessibilityProperties.VisibilityKey.self,
                                    .init(adding: .containerElement, removing: .childrenIgnored)
                                )
                            )
                        @unknown default:
                            _openSwiftUIUnreachableError()
                        }
                    }
                    _ = node.updateAttachment(
                        attachment,
                        isInPlatformItemList: false,
                        token: deferredAttachment.token,
                        merge: true
                    )
                }
            } else {
                body(&state)
                state.nodeIndex = oldNodeIndex
            }
            state.attachmentIndex = oldAttachmentIndex
            state.deferredAttachment = nil
        }

        private func addNode(item: Item, state: inout State) -> AccessibilityNode? {
            guard !state.attachments.isEmpty,
                  let host = state.container.viewRendererHost else {
                return nil
            }
            let id = state.index.id
            let node: AccessibilityNode
            if let cached = cache[id] {
                node = cached.node
            } else {
                node = AccessibilityNode(viewRendererHost: host, isFromDisplayList: true)
                cache[id] = CacheValue(node: node, attachmentVersions: [:])
            }
            var attachmentVersions = cache[id]?.attachmentVersions ?? [:]
            for storage in state.attachments.reversed() {
                if attachmentVersions[storage.token] != storage.version,
                   let nodeAttachment = storage.nodeAttachments[safe: state.attachmentIndex] {
                    let attachment: AccessibilityAttachment
                    #if os(iOS) || os(visionOS)
                    attachment = nodeAttachment.makeAttachment(with: UIKitAccessibilityPropertyApplicator.self)
                    #elseif os(macOS)
                    attachment = nodeAttachment.makeAttachment(with: AppKitAccessibilityPropertyApplicator.self)
                    #else
                    _openSwiftUIPlatformUnimplementedFailure()
                    #endif
                    if node.hasAttachment(token: storage.token) {
                        if node.updateAttachment(
                            attachment,
                            isInPlatformItemList: false,
                            token: storage.token,
                            merge: false
                        ) {
                            if let kind = attachment.properties.childBehaviorKind {
                                state.deferredAttachment = DeferredAttachment(
                                    storage: .behavior(kind),
                                    token: storage.token
                                )
                            }
                            latestVersion = state.version
                        }
                    } else {
                        if let kind = attachment.properties.childBehaviorKind {
                            state.deferredAttachment = DeferredAttachment(
                                storage: .behavior(kind),
                                token: storage.token
                            )
                        }
                        node.addAttachment(attachment, isInPlatformItemList: false, token: storage.token)
                        latestVersion = state.version
                    }
                    attachmentVersions[storage.token] = storage.version
                }
                if storage.nodeAttachments.count == 1 {
                    node.updateSize(storage.size, token: storage.token)
                    node.updateTransform(storage.transform, token: storage.token)
                    node.updatePath(storage.path, token: storage.token)
                }
            }
            node.version = state.version
            if node.parent != nil {
                // Reinsert the node even when it already occupies the target slot.
                if node.parent! !== state.container
                    || node.parent!.children.count >= state.nodeIndex
                    || node.parent!.children[state.nodeIndex] === node {
                    if state.nodeIndex < node.parent!.children.count,
                       node.parent!.children[state.nodeIndex] === node {
                        node.parent!.children.remove(at: state.nodeIndex)
                    }
                    node.parent = nil
                }
            }
            if node.parent == nil {
                if state.container.children.count >= state.nodeIndex {
                    state.container.children.insert(node, at: state.nodeIndex)
                    state.nodeIndex += 1
                } else {
                    state.container.children.append(node)
                    state.nodeIndex = state.container.children.count
                }
                state.attachmentIndex += 1
                node.parent = state.container
            }
            if cache[id]?.attachmentVersions != attachmentVersions {
                cache[id]?.attachmentVersions = attachmentVersions
            }
            return node
        }

        private func remove(_ range: Range<Int>, state: inout State) {
            for child in state.container.children[range] {
                child.parent = nil
            }
            state.container.children.removeSubrange(range)
        }
    }
}

// MARK: - Display list accessibility

extension _ViewInputs {
    mutating func enableDisplayListAccessibility() {
        needsDisplayListAccessibility = true
        environment = Attribute(EnvironmentTransform(environment: environment))
    }

    private struct EnvironmentTransform: Rule {
        @Attribute var environment: EnvironmentValues

        var value: EnvironmentValues {
            var result = environment
            result.accessibilityEnabled = true
            return result
        }
    }
}
