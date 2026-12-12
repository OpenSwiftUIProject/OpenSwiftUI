//
//  CollectionChanges.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: BECB2E29DCF6A1FE856734124D30AD74 (SwiftUI)

import OpenSwiftUICore

// MARK: - CollectionChanges

struct CollectionChanges<FromIndex, ToIndex>: RandomAccessCollection, CustomStringConvertible
    where FromIndex: Comparable, ToIndex: Comparable
{
    enum Element {
        case removed(Range<FromIndex>)
        case inserted(Range<ToIndex>)
        case matched(Range<FromIndex>, Range<ToIndex>)

        enum Kind: Hashable {
            case removed
            case inserted
            case matched
        }

        var kind: Kind {
            switch self {
            case .removed: .removed
            case .inserted: .inserted
            case .matched: .matched
            }
        }
    }

    struct Projection<Value>: BidirectionalCollection {
        let kind: CollectionChanges.Element.Kind
        let changes: [CollectionChanges.Element]
        let startIndex: Int
        let endIndex: Int

        init(kind: CollectionChanges.Element.Kind, changes: [CollectionChanges.Element]) {
            self.kind = kind
            self.changes = changes
            self.startIndex = changes.firstIndex { $0.kind == kind } ?? 0
            self.endIndex = if let last = changes.lastIndex(where: { $0.kind == kind }) {
                last + 1
            } else {
                0
            }
        }

        func index(before i: Int) -> Int {
            guard let index = changes[...(i - 1)].lastIndex(where: { $0.kind == kind }) else {
                fatalError("index out of bounds: \(i)")
            }
            return index
        }

        func index(after i: Int) -> Int {
            guard i + 1 < endIndex else {
                return endIndex
            }
            guard let index = changes[(i + 1)...].firstIndex(where: { $0.kind == kind }) else {
                fatalError("index out of bounds: \(i)")
            }
            return index
        }

        subscript(i: Int) -> Value {
            let value: Value? = switch changes[i] {
            case let .removed(range):
                range as? Value
            case let .inserted(range):
                range as? Value
            case let .matched(fromRange, toRange):
                (fromRange, toRange) as? Value
            }
            guard let value else {
                fatalError("invalid index: \(i)")
            }
            return value
        }
    }

    private(set) var changes: [Element]

    init() {
        changes = []
    }

    init<From, To>(from: From, to: To)
        where From: BidirectionalCollection,
              To: BidirectionalCollection,
              FromIndex == From.Index,
              ToIndex == To.Index,
              From.Element: Hashable,
              From.Element == To.Element
    {
        self.init()
        formChanges(from: from, to: to)
    }

    var startIndex: Int { 0 }

    var endIndex: Int { changes.endIndex }

    subscript(index: Int) -> Element {
        changes[index]
    }

    var description: String {
        String(describing: Array(self))
    }

    var removals: Projection<Range<FromIndex>> {
        Projection(kind: .removed, changes: changes)
    }

    var insertions: Projection<Range<ToIndex>> {
        Projection(kind: .inserted, changes: changes)
    }

    var matches: Projection<(Range<FromIndex>, Range<ToIndex>)> {
        Projection(kind: .matched, changes: changes)
    }

    mutating func formChanges<From, To>(from: From, to: To)
        where From: BidirectionalCollection,
              To: BidirectionalCollection,
              FromIndex == From.Index,
              ToIndex == To.Index,
              From.Element: Hashable,
              From.Element == To.Element
    {
        func convertOffsetsToRanges(_ offsets: [Int]) -> [Range<Int>] {
            var offsets = offsets
            offsets.append(.max)
            var ranges: [Range<Int>] = []
            var lowerBound: Int?
            var previous = Int.min
            for offset in offsets {
                if previous < offset - 1 {
                    if let start = lowerBound {
                        ranges.append(start ..< previous + 1)
                    }
                    lowerBound = offset
                }
                previous = offset
            }
            return ranges
        }

        func iterateRange<C: BidirectionalCollection>(
            from index: inout C.Index,
            length: Int,
            in collection: C
        ) -> Range<C.Index> {
            let lowerBound = index
            _ = collection.formIndex(&index, offsetBy: length, limitedBy: collection.endIndex)
            return lowerBound ..< index
        }

        let (removedOffsets, insertedOffsets) = changedOffsets(from: from, to: to, limit: .max)!
        let removedRanges = convertOffsetsToRanges(removedOffsets)
        let insertedRanges = convertOffsetsToRanges(insertedOffsets)

        let fromCount = from.count
        let toCount = to.count
        var fromIndex = from.startIndex
        var toIndex = to.startIndex

        changes = []

        var fromOffset = 0
        var toOffset = 0
        var removedRangeIndex = 0
        var insertedRangeIndex = 0

        while fromOffset < fromCount || toOffset < toCount {
            if let range = removedRanges[safe: removedRangeIndex], range.lowerBound == fromOffset {
                let length = range.upperBound - fromOffset
                changes.append(.removed(iterateRange(from: &fromIndex, length: length, in: from)))
                removedRangeIndex += 1
                fromOffset += length
            } else if let range = insertedRanges[safe: insertedRangeIndex], range.lowerBound == toOffset {
                let length = range.upperBound - toOffset
                changes.append(.inserted(iterateRange(from: &toIndex, length: length, in: to)))
                insertedRangeIndex += 1
                toOffset += length
            } else {
                let nextRemoved = removedRanges[safe: removedRangeIndex]?.lowerBound ?? fromCount
                let nextInserted = insertedRanges[safe: insertedRangeIndex]?.lowerBound ?? toCount
                let length = Swift.min(nextRemoved - fromOffset, nextInserted - toOffset)
                let fromRange = iterateRange(from: &fromIndex, length: length, in: from)
                let toRange = iterateRange(from: &toIndex, length: length, in: to)
                changes.append(.matched(fromRange, toRange))
                fromOffset += length
                toOffset += length
            }
        }
    }

    private func changedOffsets<From, To>(
        from: From,
        to: To,
        limit: Int
    ) -> ([Int], [Int])?
        where From: BidirectionalCollection,
              To: BidirectionalCollection,
              From.Element: Hashable,
              From.Element == To.Element
    {
        from.withContiguousStorage { fromBuffer in
            to.withContiguousStorage { toBuffer in
                var fromIndices = [From.Element: Int]()
                fromIndices.reserveCapacity(fromBuffer.count)
                for index in fromBuffer.indices {
                    fromIndices[fromBuffer[index]] = index
                }

                var toIndices = [To.Element: Int]()
                toIndices.reserveCapacity(toBuffer.count)
                for index in toBuffer.indices {
                    toIndices[toBuffer[index]] = index
                }

                guard fromIndices.count == fromBuffer.count,
                      toIndices.count == toBuffer.count else {
                    let diff = toBuffer.difference(from: fromBuffer)
                    let removed = diff.removals.map { getOffset(from: $0) }
                    let inserted = diff.insertions.map { getOffset(from: $0) }
                    return (removed, inserted)
                }

                let fromEnd = fromBuffer.endIndex
                let toEnd = toBuffer.endIndex
                var fromOffset = 0
                var toOffset = 0
                var removedOffsets: [Int] = []
                var insertedOffsets: [Int] = []

                while fromOffset < fromEnd || toOffset < toEnd {
                    if removedOffsets.count + insertedOffsets.count > limit {
                        break
                    }
                    if toOffset == toEnd {
                        removedOffsets.append(fromOffset)
                        fromOffset += 1
                    } else if fromOffset == fromEnd {
                        insertedOffsets.append(toOffset)
                        toOffset += 1
                    } else if fromBuffer[fromOffset] == toBuffer[toOffset] {
                        fromOffset += 1
                        toOffset += 1
                    } else {
                        let fromInTo = toIndices[fromBuffer[fromOffset]]
                        let toInFrom = fromIndices[toBuffer[toOffset]]
                        if let fromTarget = fromInTo {
                            if let toSource = toInFrom {
                                let fromDelta = fromTarget - toOffset
                                if fromDelta < 0 {
                                    removedOffsets.append(fromOffset)
                                    fromOffset += 1
                                } else {
                                    let toDelta = toSource - fromOffset
                                    if toDelta >= 0 && toDelta < fromDelta {
                                        removedOffsets.append(fromOffset)
                                        fromOffset += 1
                                    } else {
                                        insertedOffsets.append(toOffset)
                                        toOffset += 1
                                    }
                                }
                            } else {
                                insertedOffsets.append(toOffset)
                                toOffset += 1
                            }
                        } else {
                            removedOffsets.append(fromOffset)
                            fromOffset += 1
                        }
                    }
                }

                guard removedOffsets.count + insertedOffsets.count <= limit else {
                    return nil
                }
                return (removedOffsets, insertedOffsets)
            }
        }
    }

    func getOffset<T>(from change: CollectionDifference<T>.Change) -> Int {
        switch change {
        case let .remove(offset, _, _), let .insert(offset, _, _):
            return offset
        }
    }
}
