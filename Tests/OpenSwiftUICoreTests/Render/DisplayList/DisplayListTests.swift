//
//  DisplayListTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenCoreGraphicsShims
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite
struct DisplayListTests {
    @Test
    func version() {
        typealias Version = DisplayList.Version
        let base = Version(forUpdate: ()).value
        let decoded = base + 999
        let v0 = Version()
        let v1 = Version(decodedValue: decoded)
        let v2 = Version(forUpdate: ())
        #expect(v0.value == 0)
        #expect(v1.value == decoded)
        #expect(v2.value == decoded + 1)
        #expect(v1 < v2)

        var combineVersion = v0
        #expect(combineVersion.value == 0)
        combineVersion.combine(with: v1)
        #expect(combineVersion.value == decoded)
    }

    @Test
    func properties() {
        func item(_ value: DisplayList.Item.Value) -> DisplayList.Item {
            DisplayList.Item(
                value,
                frame: .zero,
                identity: .init(decodedValue: 1),
                version: .init(decodedValue: 1)
            )
        }

        let privacyItem = item(.effect(.properties(.privacySensitive), .init()))
        let ignoresEventsItem = item(.effect(.properties(.ignoresEvents), .init()))
        let privacyList = DisplayList(privacyItem)
        let ignoresEventsList = DisplayList(ignoresEventsItem)

        #expect(privacyList.properties == .privacySensitive)
        #expect(ignoresEventsList.properties == .ignoresEvents)

        let maskItem = item(.effect(.mask(privacyList), ignoresEventsList))
        #expect(DisplayList(maskItem).properties == [.privacySensitive, .ignoresEvents])

        let flattenedItem = item(.content(.init(
            .flattened(privacyList, .zero, .init()),
            seed: .init(decodedValue: 1)
        )))
        #expect(DisplayList(flattenedItem).properties == .privacySensitive)

        let statesItem = item(.states([
            (StrongHash(of: 1), privacyList),
            (StrongHash(of: 2), ignoresEventsList),
        ]))
        #expect(DisplayList(statesItem).properties == [.privacySensitive, .ignoresEvents])
    }

    @Suite
    struct DisplayListItemMatchesTopLevelStructureTests {
        enum TestCase {
            case emptyWithDifferentIdentity
            case sameColorContent
            case samePlaceholderContent
            case differentContentKinds
            case sameOpacityEffect
            case sameStateEffect
            case differentEffectKinds
            case sameStateKeys
            case reorderedStateKeys
            case shorterStateKeys
            case differentItemKinds
        }

        private func itemStructureFixture(
            for testCase: TestCase
        ) -> (lhs: DisplayList.Item, rhs: DisplayList.Item, expected: Bool) {
            func item(
                _ value: DisplayList.Item.Value,
                identity: DisplayList.Identity = .init(decodedValue: 1)
            ) -> DisplayList.Item {
                DisplayList.Item(
                    value,
                    frame: .zero,
                    identity: identity,
                    version: .init(decodedValue: 0)
                )
            }

            let redContent = item(.content(.init(
                .color(.init(red: 1, green: 0, blue: 0, opacity: 1)),
                seed: .init(decodedValue: 1)
            )))
            let greenContent = item(.content(.init(
                .color(.init(red: 0, green: 1, blue: 0, opacity: 1)),
                seed: .init(decodedValue: 2)
            )))
            let placeholder1 = item(.content(.init(
                .placeholder(id: .init(decodedValue: 1)),
                seed: .init(decodedValue: 1)
            )))
            let placeholder2 = item(.content(.init(
                .placeholder(id: .init(decodedValue: 2)),
                seed: .init(decodedValue: 2)
            )))
            let key1 = StrongHash(of: 1)
            let key2 = StrongHash(of: 2)

            switch testCase {
            case .emptyWithDifferentIdentity:
                return (
                    item(.empty),
                    item(.empty, identity: .init(decodedValue: 2)),
                    true
                )
            case .sameColorContent:
                return (redContent, greenContent, true)
            case .samePlaceholderContent:
                return (placeholder1, placeholder2, true)
            case .differentContentKinds:
                return (redContent, placeholder1, false)
            case .sameOpacityEffect:
                return (
                    item(.effect(.opacity(1), .init())),
                    item(.effect(.opacity(0.5), DisplayList(redContent))),
                    true
                )
            case .sameStateEffect:
                return (
                    item(.effect(.state(StrongHash(of: 1)), .init())),
                    item(.effect(.state(StrongHash(of: 2)), DisplayList(redContent))),
                    true
                )
            case .differentEffectKinds:
                return (
                    item(.effect(.opacity(1), .init())),
                    item(.effect(.identity, .init())),
                    false
                )
            case .sameStateKeys:
                return (
                    item(.states([
                        (key1, .init()),
                        (key2, DisplayList(redContent)),
                    ])),
                    item(.states([
                        (key1, DisplayList(placeholder1)),
                        (key2, .init()),
                    ])),
                    true
                )
            case .reorderedStateKeys:
                return (
                    item(.states([
                        (key1, .init()),
                        (key2, DisplayList(redContent)),
                    ])),
                    item(.states([
                        (key2, .init()),
                        (key1, DisplayList(redContent)),
                    ])),
                    false
                )
            case .shorterStateKeys:
                return (
                    item(.states([
                        (key1, .init()),
                        (key2, DisplayList(redContent)),
                    ])),
                    item(.states([
                        (key1, .init()),
                    ])),
                    false
                )
            case .differentItemKinds:
                return (item(.empty), redContent, false)
            }
        }

        @Test(arguments: [
            TestCase.emptyWithDifferentIdentity,
            .sameColorContent,
            .samePlaceholderContent,
            .differentContentKinds,
            .sameOpacityEffect,
            .sameStateEffect,
            .differentEffectKinds,
            .sameStateKeys,
            .reorderedStateKeys,
            .shorterStateKeys,
            .differentItemKinds,
        ])
        func itemMatchesTopLevelStructure(_ testCase: TestCase) {
            let fixture = itemStructureFixture(for: testCase)
            #expect(fixture.lhs.matchesTopLevelStructure(of: fixture.rhs) == fixture.expected)
        }
    }

    @Suite(.tags(.aigc))
    struct DisplayListItemCompositeTests {
        private struct ItemSnapshot: Equatable {
            enum Value: Equatable {
                case empty
                case color(Color.Resolved, seed: UInt16)
                case identity([ItemSnapshot])
                case other
            }

            var frame: CGRect
            var identity: UInt32
            var version: Int
            var value: Value

            init(
                frame: CGRect,
                identity: UInt32,
                version: Int,
                value: Value
            ) {
                self.frame = frame
                self.identity = identity
                self.version = version
                self.value = value
            }

            init(_ item: DisplayList.Item) {
                frame = item.frame
                identity = item.identity.value
                version = item.version.value
                switch item.value {
                case .empty:
                    value = .empty
                case let .content(content):
                    if case let .color(color) = content.value {
                        value = .color(color, seed: content.seed.value)
                    } else {
                        value = .other
                    }
                case let .effect(.identity, list):
                    value = .identity(list.items.map(ItemSnapshot.init))
                default:
                    value = .other
                }
            }
        }

        private static let red = Color.Resolved(linearRed: 1, linearGreen: 0, linearBlue: 0, opacity: 1)
        private static let green = Color.Resolved(linearRed: 0, linearGreen: 1, linearBlue: 0, opacity: 1)
        private static let blue = Color.Resolved(linearRed: 0, linearGreen: 0, linearBlue: 1, opacity: 1)

        private static func colorItem(
            _ color: Color.Resolved,
            frame: CGRect,
            identity: UInt32,
            version: Int,
            seed: UInt16
        ) -> DisplayList.Item {
            DisplayList.Item(
                .content(.init(.color(color), seed: .init(decodedValue: seed))),
                frame: frame,
                identity: .init(decodedValue: identity),
                version: .init(decodedValue: version)
            )
        }

        @Test(arguments: [false, true])
        func emptyOtherIsNoOp(above: Bool) {
            let emptyOther = DisplayList.Item(
                .empty,
                frame: CGRect(x: 50, y: 60, width: 70, height: 80),
                identity: .init(decodedValue: 8),
                version: .init(decodedValue: 5)
            )

            var nonEmpty = Self.colorItem(
                Self.red,
                frame: CGRect(x: 10, y: 20, width: 30, height: 40),
                identity: 7,
                version: 3,
                seed: 11
            )
            nonEmpty.composite(emptyOther, above: above)
            #expect(ItemSnapshot(nonEmpty) == ItemSnapshot(
                frame: CGRect(x: 10, y: 20, width: 30, height: 40),
                identity: 7,
                version: 3,
                value: .color(Self.red, seed: 11)
            ))

            var emptySelf = DisplayList.Item(
                .empty,
                frame: CGRect(x: 1, y: 2, width: 3, height: 4),
                identity: .init(decodedValue: 6),
                version: .init(decodedValue: 2)
            )
            emptySelf.composite(emptyOther, above: above)
            #expect(ItemSnapshot(emptySelf) == ItemSnapshot(
                frame: CGRect(x: 1, y: 2, width: 3, height: 4),
                identity: 6,
                version: 2,
                value: .empty
            ))
        }

        @Test(arguments: [false, true])
        func emptySelfAdoptsOther(above: Bool) {
            var item = DisplayList.Item(
                .empty,
                frame: CGRect(x: 10, y: 20, width: 30, height: 40),
                identity: .init(decodedValue: 7),
                version: .init(decodedValue: 3)
            )
            let other = Self.colorItem(
                Self.blue,
                frame: CGRect(x: 50, y: 60, width: 70, height: 80),
                identity: 8,
                version: 5,
                seed: 12
            )

            item.composite(other, above: above)

            #expect(ItemSnapshot(item) == ItemSnapshot(
                frame: CGRect(x: 50, y: 60, width: 70, height: 80),
                identity: 8,
                version: 5,
                value: .color(Self.blue, seed: 12)
            ))
        }

        @Test(arguments: [false, true])
        func compositesNonIdentityItems(above: Bool) {
            var item = Self.colorItem(
                Self.red,
                frame: CGRect(x: 10, y: 20, width: 30, height: 40),
                identity: 7,
                version: 3,
                seed: 11
            )
            let other = Self.colorItem(
                Self.blue,
                frame: CGRect(x: 25, y: 15, width: 50, height: 60),
                identity: 8,
                version: 5,
                seed: 12
            )

            item.composite(other, above: above)

            let expectedSelfChild = ItemSnapshot(
                frame: CGRect(x: 0, y: 0, width: 30, height: 40),
                identity: 0,
                version: 3,
                value: .color(Self.red, seed: 11)
            )
            let expectedOtherChild = ItemSnapshot(
                frame: CGRect(x: 15, y: -5, width: 50, height: 60),
                identity: 0,
                version: 5,
                value: .color(Self.blue, seed: 12)
            )
            let expectedChildren = above
                ? [expectedSelfChild, expectedOtherChild]
                : [expectedOtherChild, expectedSelfChild]

            #expect(ItemSnapshot(item) == ItemSnapshot(
                frame: CGRect(x: 10, y: 20, width: 30, height: 40),
                identity: 7,
                version: 3,
                value: .identity(expectedChildren)
            ))
        }

        @Test
        func flattensExistingIdentityEffect() {
            let existingChild = Self.colorItem(
                Self.green,
                frame: CGRect(x: 2, y: 4, width: 30, height: 40),
                identity: 9,
                version: 4,
                seed: 13
            )
            var item = DisplayList.Item(
                .effect(.identity, DisplayList([existingChild])),
                frame: CGRect(x: 10, y: 20, width: 100, height: 100),
                identity: .init(decodedValue: 7),
                version: .init(decodedValue: 3)
            )
            let belowItem = Self.colorItem(
                Self.red,
                frame: CGRect(x: 6, y: 25, width: 12, height: 14),
                identity: 10,
                version: 5,
                seed: 11
            )
            let aboveItem = Self.colorItem(
                Self.blue,
                frame: CGRect(x: 30, y: 10, width: 16, height: 18),
                identity: 11,
                version: 6,
                seed: 12
            )

            item.composite(belowItem, above: false)
            item.composite(aboveItem, above: true)

            #expect(ItemSnapshot(item) == ItemSnapshot(
                frame: CGRect(x: 10, y: 20, width: 100, height: 100),
                identity: 7,
                version: 3,
                value: .identity([
                    ItemSnapshot(
                        frame: CGRect(x: -4, y: 5, width: 12, height: 14),
                        identity: 0,
                        version: 5,
                        value: .color(Self.red, seed: 11)
                    ),
                    ItemSnapshot(
                        frame: CGRect(x: 2, y: 4, width: 30, height: 40),
                        identity: 9,
                        version: 4,
                        value: .color(Self.green, seed: 13)
                    ),
                    ItemSnapshot(
                        frame: CGRect(x: 20, y: -10, width: 16, height: 18),
                        identity: 0,
                        version: 6,
                        value: .color(Self.blue, seed: 12)
                    ),
                ])
            ))
        }
    }

    @Suite(.tags(.aigc))
    struct DisplayListItemAddDrawingGroupTests {
        enum ExtentCase: String, CaseIterable, Sendable, CustomTestStringConvertible {
            case nullExtentEffect
            case fractionalColorContent
            case shapeContent
            case shadowContent
            case clipEffect
            case inverseClipEffect
            case maskEffect
            case inverseMaskEffect
            case affineTransformEffect
            case blurFilterEffect
            case statesItem

            var testDescription: String { rawValue }
        }

        private struct ExpectedDrawingGroup: Equatable {
            var frame: CGRect
            var offset: CGPoint
            var childFrame: CGRect
        }

        private static func colorChild(frame: CGRect) -> DisplayList {
            DisplayList(DisplayList.Item(
                .content(.init(.color(.white), seed: .init(decodedValue: 1))),
                frame: frame,
                identity: .init(decodedValue: 2),
                version: .init(decodedValue: 1)
            ))
        }

        private func fixture(
            for testCase: ExtentCase
        ) -> (item: DisplayList.Item, expected: ExpectedDrawingGroup) {
            let outerFrame = CGRect(x: 10, y: 20, width: 50, height: 60)
            let baseChild = Self.colorChild(frame: CGRect(x: 4, y: 6, width: 20, height: 30))

            func makeItem(
                _ value: DisplayList.Item.Value,
                frame: CGRect = outerFrame
            ) -> DisplayList.Item {
                DisplayList.Item(
                    value,
                    frame: frame,
                    identity: .init(decodedValue: 7),
                    version: .init(decodedValue: 3)
                )
            }

            switch testCase {
            case .nullExtentEffect:
                return (
                    makeItem(
                        .effect(.opacity(0.5), DisplayList()),
                        frame: CGRect(x: 10, y: 20, width: 30, height: 40)
                    ),
                    ExpectedDrawingGroup(
                        frame: .zero,
                        offset: CGPoint(x: -10, y: -20),
                        childFrame: CGRect(x: 0, y: 0, width: 30, height: 40)
                    )
                )
            case .fractionalColorContent:
                return (
                    makeItem(
                        .content(.init(.color(.white), seed: .init(decodedValue: 5))),
                        frame: CGRect(x: 10.25, y: 20.75, width: 30.5, height: 40.25)
                    ),
                    ExpectedDrawingGroup(
                        frame: CGRect(x: 10, y: 20, width: 31, height: 41),
                        offset: CGPoint(x: -0.25, y: -0.75),
                        childFrame: CGRect(x: 0, y: 0, width: 30.5, height: 40.25)
                    )
                )
            case .shapeContent:
                let path = Path(CGRect(x: -4.25, y: 5.5, width: 12.5, height: 16.25))
                return (
                    makeItem(
                        .content(.init(
                            .shape(path, _AnyResolvedPaint(Color.Resolved.white), FillStyle()),
                            seed: .init(decodedValue: 5)
                        )),
                        frame: CGRect(x: 10, y: 20, width: 100, height: 200)
                    ),
                    ExpectedDrawingGroup(
                        frame: CGRect(x: 5, y: 25, width: 14, height: 17),
                        offset: CGPoint(x: -5, y: 5),
                        childFrame: CGRect(x: 0, y: 0, width: 100, height: 200)
                    )
                )
            case .shadowContent:
                let path = Path(CGRect(x: 4, y: 6, width: 20, height: 30))
                let shadow = ResolvedShadowStyle(
                    color: .black,
                    radius: 2,
                    offset: CGSize(width: 3, height: -1)
                )
                return (
                    makeItem(.content(.init(.shadow(path, shadow), seed: .init(decodedValue: 5)))),
                    ExpectedDrawingGroup(
                        frame: CGRect(x: 11, y: 19, width: 32, height: 42),
                        offset: CGPoint(x: 1, y: -1),
                        childFrame: CGRect(x: 0, y: 0, width: 50, height: 60)
                    )
                )
            case .clipEffect:
                let clipPath = Path(CGRect(x: 0, y: 10, width: 14, height: 12))
                return (
                    makeItem(.effect(.clip(clipPath, FillStyle()), baseChild)),
                    ExpectedDrawingGroup(
                        frame: CGRect(x: 14, y: 30, width: 10, height: 12),
                        offset: CGPoint(x: 4, y: 10),
                        childFrame: CGRect(x: 0, y: 0, width: 50, height: 60)
                    )
                )
            case .inverseClipEffect:
                let clipPath = Path(CGRect(x: 0, y: 10, width: 14, height: 12))
                return (
                    makeItem(.effect(.clip(clipPath, FillStyle(), .inverse), baseChild)),
                    ExpectedDrawingGroup(
                        frame: CGRect(x: 14, y: 26, width: 20, height: 30),
                        offset: CGPoint(x: 4, y: 6),
                        childFrame: CGRect(x: 0, y: 0, width: 50, height: 60)
                    )
                )
            case .maskEffect:
                let mask = Self.colorChild(frame: CGRect(x: 10, y: 0, width: 20, height: 16))
                return (
                    makeItem(.effect(.mask(mask), baseChild)),
                    ExpectedDrawingGroup(
                        frame: CGRect(x: 20, y: 26, width: 14, height: 10),
                        offset: CGPoint(x: 10, y: 6),
                        childFrame: CGRect(x: 0, y: 0, width: 50, height: 60)
                    )
                )
            case .inverseMaskEffect:
                let mask = Self.colorChild(frame: CGRect(x: 10, y: 0, width: 20, height: 16))
                return (
                    makeItem(.effect(.mask(mask, .inverse), baseChild)),
                    ExpectedDrawingGroup(
                        frame: CGRect(x: 14, y: 26, width: 20, height: 30),
                        offset: CGPoint(x: 4, y: 6),
                        childFrame: CGRect(x: 0, y: 0, width: 50, height: 60)
                    )
                )
            case .affineTransformEffect:
                let matrix = CGAffineTransform(a: 2, b: 0, c: 0, d: 0.5, tx: -6, ty: 5)
                return (
                    makeItem(.effect(.transform(.affine(matrix)), baseChild)),
                    ExpectedDrawingGroup(
                        frame: CGRect(x: 12, y: 28, width: 40, height: 15),
                        offset: CGPoint(x: 2, y: 8),
                        childFrame: CGRect(x: 0, y: 0, width: 50, height: 60)
                    )
                )
            case .blurFilterEffect:
                return (
                    makeItem(.effect(.filter(.blur(BlurStyle(radius: 2))), baseChild)),
                    ExpectedDrawingGroup(
                        frame: CGRect(x: 8, y: 20, width: 32, height: 42),
                        offset: CGPoint(x: -2, y: 0),
                        childFrame: CGRect(x: 0, y: 0, width: 50, height: 60)
                    )
                )
            case .statesItem:
                let firstBranch = Self.colorChild(frame: CGRect(x: -3, y: 4, width: 10, height: 12))
                let secondBranch = Self.colorChild(frame: CGRect(x: 5, y: -2, width: 15, height: 10))
                return (
                    makeItem(.states([
                        (StrongHash(of: 1), firstBranch),
                        (StrongHash(of: 2), secondBranch),
                    ])),
                    ExpectedDrawingGroup(
                        frame: CGRect(x: 7, y: 18, width: 23, height: 18),
                        offset: CGPoint(x: -3, y: -2),
                        childFrame: CGRect(x: 0, y: 0, width: 50, height: 60)
                    )
                )
            }
        }

        @Test
        func emptyItemIsNoOp() {
            var item = DisplayList.Item(
                .empty,
                frame: CGRect(x: 10, y: 20, width: 30, height: 40),
                identity: .init(decodedValue: 7),
                version: .init(decodedValue: 3)
            )

            item.addDrawingGroup(contentSeed: .init(decodedValue: 99))

            #expect(item.frame == CGRect(x: 10, y: 20, width: 30, height: 40))
            #expect(item.identity == .init(decodedValue: 7))
            #expect(item.version == .init(decodedValue: 3))
            if case .empty = item.value {
                // Expected.
            } else {
                Issue.record("Expected empty item to remain empty")
            }
        }

        @Test(arguments: ExtentCase.allCases)
        func wrapsItemInAcceleratedFlattenedContent(_ testCase: ExtentCase) {
            let (original, expected) = fixture(for: testCase)
            var item = original

            item.addDrawingGroup(contentSeed: .init(decodedValue: 99))

            #expect(item.frame == expected.frame)
            #expect(item.identity == .init(decodedValue: 7))
            #expect(item.version == .init(decodedValue: 3))

            guard case let .content(content) = item.value,
                  case let .flattened(flattenedList, offset, options) = content.value,
                  flattenedList.items.count == 1
            else {
                Issue.record("Expected item to wrap a single child in flattened content")
                return
            }

            let child = flattenedList.items[0]
            #expect(content.seed == .init(decodedValue: 99))
            #expect(offset == expected.offset)
            #expect(options == RasterizationOptions(flags: [.defaultFlags, .isAccelerated]))
            #expect(child.frame == expected.childFrame)
            #expect(child.identity == .none)
            #expect(child.version == .init(decodedValue: 3))
            #expect(child.matchesTopLevelStructure(of: original) == true)
            #expect(DisplayList(item).features.contains(.flattened) == true)
        }
    }
}
