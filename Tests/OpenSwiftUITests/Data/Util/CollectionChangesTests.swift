//
//  CollectionChangesTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
import Testing

struct CollectionChangesTests {
    @Test
    func uniqueElementsCoalescesRangesAndHandlesMoves() {
        let from = ["a", "b", "c", "d", "e", "f"]
        let to = ["a", "d", "e", "x", "f", "b"]
        let changes = CollectionChanges(from: from, to: to)

        #expect(Array(changes.removals) == [1 ..< 3])
        #expect(Array(changes.insertions) == [3 ..< 4, 5 ..< 6])
        #expect(Array(changes.insertions.reversed()) == [5 ..< 6, 3 ..< 4])
        #expect(changes.matches.map { [$0.0, $0.1] } == [
            [0 ..< 1, 0 ..< 1],
            [3 ..< 5, 1 ..< 3],
            [5 ..< 6, 4 ..< 5],
        ])

        var replay = from
        for range in changes.removals.reversed() {
            for index in range.reversed() {
                replay.remove(at: index)
            }
        }
        for range in changes.insertions {
            for index in range {
                replay.insert(to[index], at: index)
            }
        }
        #expect(replay == to)
    }

    @Test
    func duplicateElementsFallbackReplaysCleanly() {
        let from = ["open", "-", "save", "-", "close"]
        let to = ["-", "open", "-", "export", "-", "close"]
        let changes = CollectionChanges(from: from, to: to)

        var replay = from
        for range in changes.removals.reversed() {
            for index in range.reversed() {
                replay.remove(at: index)
            }
        }
        for range in changes.insertions {
            for index in range {
                replay.insert(to[index], at: index)
            }
        }
        #expect(replay == to)
        for (oldRange, newRange) in changes.matches {
            for (oldIndex, newIndex) in zip(oldRange, newRange) {
                #expect(from[oldIndex] == to[newIndex])
            }
        }
    }

    @Test
    func emptyAndNonZeroBasedBidirectionalCollections() {
        let empty = CollectionChanges<Int, Int>(from: [String](), to: [])
        #expect(empty.isEmpty)
        #expect(empty.removals.isEmpty)
        #expect(empty.insertions.isEmpty)
        #expect(empty.matches.isEmpty)

        let lhs = ["p", "a", "b", "c"][1...]
        let rhs = ["q", "r", "a", "x", "c"][2...]
        let sliceChanges = CollectionChanges(from: lhs, to: rhs)
        #expect(Array(sliceChanges.removals) == [2 ..< 3])
        #expect(Array(sliceChanges.insertions) == [3 ..< 4])
        #expect(sliceChanges.matches.map { [$0.0, $0.1] } == [
            [1 ..< 2, 2 ..< 3],
            [3 ..< 4, 4 ..< 5],
        ])
    }
}
