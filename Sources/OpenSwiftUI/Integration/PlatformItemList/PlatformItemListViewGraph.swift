//
//  PlatformItemListViewGraph.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 5ABD7A14C7C58F4077FE3D37EE0D7F9D (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - PlatformItemListHost

protocol PlatformItemListHost: AnyObject {
    func platformItemListDidChange(list: () -> PlatformItemList)
}

// MARK: - PlatformItemListViewGraph

struct PlatformItemListViewGraph: ViewGraphFeature {
    var rootList: WeakAttribute<PlatformItemList> = .init()
    var wasReadSinceLastUpdate: Bool = false
    var needsUpdate: Bool = false

    mutating func modifyViewInputs(inputs: inout _ViewInputs, graph: ViewGraph) {
        if graph.requestedOutputs.contains(.platformItemList) {
            inputs.addPlatformItemListKey(flags: AllPlatformItemListFlags.self)
            wasReadSinceLastUpdate = true
        }
    }

    mutating func modifyViewOutputs(
        outputs: inout _ViewOutputs,
        inputs: _ViewInputs,
        graph: ViewGraph
    ) {
        rootList = WeakAttribute(outputs.preferences.platformItemList)
    }

    mutating func isHiddenForReuseDidChange(graph: ViewGraph) {
        if graph.requestedOutputs.contains(.platformItemList),
           !graph.data.isHiddenForReuse {
            needsUpdate = true
        }
    }

    mutating func allowsAsyncUpdate(graph: ViewGraph) -> Bool? {
        if wasReadSinceLastUpdate, graph.requestedOutputs.contains(.platformItemList) {
            return rootList.allowsAsyncUpdate()
        } else {
            return true
        }
    }

    mutating func needsUpdate(graph: ViewGraph) -> Bool {
        if needsUpdate {
            return true
        }
        if wasReadSinceLastUpdate,
           graph.requestedOutputs.contains(.platformItemList),
           let (_, changed) = rootList.changedValue() {
            needsUpdate = changed
            return changed
        }
        return false
    }

    mutating func update(graph: ViewGraph) {
        if needsUpdate, graph.requestedOutputs.contains(.platformItemList) {
            _ = readAndUpdate(graph: graph)
        }
    }

    fileprivate mutating func readAndUpdate(graph: ViewGraph) -> PlatformItemList {
        guard let (rawList, changed) = rootList.changedValue() else {
            return PlatformItemList(items: [])
        }
        wasReadSinceLastUpdate = true
        let list = graph.data.isHiddenForReuse ? PlatformItemList(items: []) : rawList
        if needsUpdate || changed {
            wasReadSinceLastUpdate = false
            needsUpdate = false
            if let host = graph.delegate?.as(PlatformItemListHost.self) {
                host.platformItemListDidChange {
                    wasReadSinceLastUpdate = true
                    return list
                }
            }
        }
        return list
    }
}

// MARK: - ViewRendererHost + PlatformItemList

extension ViewRendererHost {
    var platformItemList: PlatformItemList {
        updateViewGraph { graph in
            Update.assertIsActive()
            graph.instantiateIfNeeded()
            return graph[PlatformItemListViewGraph.self]?.pointee.readAndUpdate(graph: graph)
                ?? PlatformItemList(items: [])
        }
    }
}
