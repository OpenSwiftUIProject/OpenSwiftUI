//
//  PlatformItemListBuilder.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - PlatformItemRepresentable

protocol PlatformItemRepresentable {
    func makePlatformItemListItem(environment: EnvironmentValues) -> PlatformItemList.Item
}

// MARK: - PlatformItemListRepresentable

protocol PlatformItemListRepresentable {
    func makePlatformItemList(environment: EnvironmentValues) -> PlatformItemList
}

// MARK: - PlatformItemListBuilder

@resultBuilder
struct PlatformItemListBuilder {
    typealias Component = [(EnvironmentValues) -> PlatformItemList.Item]

    struct Partial: PlatformItemListRepresentable {
        var content: Component

        func makePlatformItemList(environment: EnvironmentValues) -> PlatformItemList {
            PlatformItemList(items: content.map { $0(environment) })
        }
    }

    static func buildExpression<Item>(_ item: Item) -> Component where Item: PlatformItemRepresentable {
        [{ item.makePlatformItemListItem(environment: $0) }]
    }

    static func buildBlock(_ components: Component...) -> Component {
        components.flatMap { $0 }
    }

    static func buildOptional(_ component: Component?) -> Component {
        component ?? []
    }

    static func buildEither(first component: Component) -> Component {
        component
    }

    static func buildEither(second component: Component) -> Component {
        component
    }

    static func buildArray(_ components: [Component]) -> Component {
        components.flatMap { $0 }
    }

    static func buildFinalResult(_ component: Component) -> some PlatformItemListRepresentable {
        Partial(content: component)
    }
}

// MARK: - Divider + PlatformItemRepresentable

extension Divider: PlatformItemRepresentable {
    func makePlatformItemListItem(environment: EnvironmentValues) -> PlatformItemList.Item {
        PlatformItemList.Item(systemItem: .divider)
    }
}
