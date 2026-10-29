//
//  TagTests.swift
//  OpenSwiftUICoreTests

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly) import OpenSwiftUICore
import Testing

struct TagTests {
    @Test
    func projectedIndexDoesNotUseThePreviousSublistsTag() {
        var selection = 10
        let list = TaggedViewList(groups: [(tag: 10, count: 2), (tag: 20, count: 1)])
        let index = Binding(get: { selection }, set: { selection = $0 })
            .projectingTagIndex(viewList: list)

        #expect(index.wrappedValue == 0)

        index.wrappedValue = 2
        #expect(selection == 20)
        #expect(index.wrappedValue == 2)

        index.wrappedValue = 1
        #expect(selection == 10)
        #expect(index.wrappedValue == 0)
    }

    private struct TaggedViewList: ViewList {
        var groups: [(tag: Int, count: Int)]

        func count(style: IteratorStyle) -> Int {
            groups.reduce(0) { $0 + style.applyGranularity(to: $1.count) }
        }

        func estimatedCount(style: IteratorStyle) -> Int {
            count(style: style)
        }

        var traitKeys: ViewTraitKeys? { nil }
        var viewIDs: ID.Views? { nil }
        var traits: ViewTraitCollection { .init() }

        func applyNodes(
            from start: inout Int,
            style: IteratorStyle,
            list: Attribute<any ViewList>?,
            transform: inout SublistTransform,
            to body: ApplyBody
        ) -> Bool {
            for (offset, group) in groups.enumerated() {
                var traits = ViewTraitCollection()
                traits.setTag(for: Int.self, value: group.tag)
                let sublist = Sublist(
                    start: start,
                    count: group.count,
                    id: ID(implicitID: offset),
                    elements: EmptyViewListElements(),
                    traits: traits,
                    list: list
                )
                guard body(&start, style, .sublist(sublist), &transform) else {
                    return false
                }
            }
            return true
        }

        func edit(forID id: ID, since transaction: TransactionID) -> Edit? {
            nil
        }

        func firstOffset<OtherID>(forID id: OtherID, style: IteratorStyle) -> Int? where OtherID: Hashable {
            nil
        }
    }
}
