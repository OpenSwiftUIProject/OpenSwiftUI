//
//  CommandOperation.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: D0FEA817F8A31FD09583FBBAADEB778B (SwiftUI)

import OpenSwiftUICore

// MARK: - CommandAccumulator

struct CommandAccumulator {
    struct Result {
        var viewContent: AnyView
    }

    var result: CommandAccumulator.Result
    var updatedPlacements: Set<CommandGroupPlacementBox>

    fileprivate mutating func visit<V: View>(
        _ view: V,
        operation: CommandOperation
    ) {
        let content = view.transformPlatformItemList(AllPlatformItemListFlags.self) { list in
            for index in list.items.indices {
                list.items[index].commandOperation = operation
            }
        }
        switch operation.mutation {
        case .append:
            result.viewContent = AnyView(TupleView((result.viewContent, content)))
        case .prepend:
            result.viewContent = AnyView(TupleView((content, result.viewContent)))
        case .replace:
            result.viewContent = AnyView(content)
        case .topLevel:
            result.viewContent = AnyView(content)
        case .initialize:
            if !updatedPlacements.contains(.init(placement: operation.placement)) {
                result.viewContent = AnyView(content)
            }
        }
        updatedPlacements.insert(.init(placement: operation.placement))
    }
}

// MARK: - CommandOperation

struct CommandOperation {
    enum Mutation {
        case append
        case prepend
        case replace
        case topLevel
        case initialize
    }

    var mutation: CommandOperation.Mutation
    var placement: CommandGroupPlacement
    var resolver: ((CommandOperation, inout _ResolvedCommands) -> ())?

    init<V: View>(
        mutation: CommandOperation.Mutation,
        placement: CommandGroupPlacement,
        content: V
    ) {
        self.mutation = mutation
        self.placement = placement
        self.resolver = { operation, resolved in
            if mutation == .topLevel {
                resolved.topLevelCommands.append(.init(placement: placement))
            }
            var accumulator = resolved.storage[.init(placement: placement)] ?? CommandAccumulator(
                result: .init(viewContent: AnyView(EmptyView())),
                updatedPlacements: []
            )
            accumulator.visit(content, operation: operation)
            resolved.storage[.init(placement: placement)] = accumulator
        }
    }
}
