//
//  ToolbarContentTests.swift
//  OpenSwiftUITests

import OpenAttributeGraphShims
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly) @_spi(Private) import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.disabled(if: attributeGraphVendor == .oag))
struct ToolbarContentTests {
    private struct IDs: PreferenceKey {
        static let defaultValue: [Int] = []

        static func reduce(value: inout [Int], nextValue: () -> [Int]) {
            value += nextValue()
        }
    }

    private struct Item: PrimitiveToolbarContent {
        nonisolated static func _makeToolbar(content: _GraphValue<Self>, inputs: _ToolbarInputs) -> _ToolbarOutputs {
            var preferences = PreferencesOutputs()
            preferences[IDs.self] = Attribute(value: [inputs.implicitID])
            return _ToolbarOutputs(preferences: preferences, nextImplicitID: inputs.implicitID + 1)
        }
    }

    private func withInputs(_ body: (_ToolbarInputs) -> Void) {
        Update.perform {
            let graph = ViewGraph(rootViewType: EmptyView.self)
            graph.rootSubgraph.apply {
                var preferences = PreferencesInputs(hostKeys: Attribute(value: PreferenceKeys()))
                preferences.add(IDs.self)
                body(_ToolbarInputs(
                    base: graph.graphInputs,
                    preferences: preferences,
                    implicitID: 3,
                    preferenceBridge: Attribute(value: PreferenceBridge())
                ))
            }
        }
    }

    @Test
    func legacySDKAcceptsClassBackedToolbarContent() {
        final class LegacyContent: ToolbarContent {
            var body: Item { return Item() }
        }

        Semantics.v3.test {
            withInputs { inputs in
                let content = _GraphValue(Attribute(value: LegacyContent()))
                let outputs = LegacyContent._makeToolbar(content: content, inputs: inputs)
                #expect(outputs.preferences[IDs.self]?.value == [3])
            }
        }
    }

    @Test
    func tupleCombinesAllPreferencesAndReturnsTheFirstChildID() {
        withInputs { inputs in
            let content = TupleToolbarContent((Item(), Item(), Item()))
            let outputs = TupleToolbarContent._makeToolbar(content: .init(Attribute(value: content)), inputs: inputs)
            #expect(outputs.preferences[IDs.self]?.value == [3, 7, 15])
            #expect(outputs.nextImplicitID == 4)
        }
    }

    @Test
    func switchingBranchesOffsetsOnlyTheFalseChildID() {
        withInputs { inputs in
            typealias Choice = _ConditionalContent<Item, Item>
            let choice = Attribute<Choice>(value: ToolbarContentBuilder.buildEither(first: Item()))
            let outputs = Choice._makeToolbar(content: .init(choice), inputs: inputs)
            #expect(outputs.nextImplicitID == 3)
            let ids = outputs.preferences[IDs.self]
            #expect(ids?.value == [3])
            choice.value = ToolbarContentBuilder.buildEither(second: Item())
            #expect(ids?.value == [4])
        }
    }

    @Test
    func optionalDetachesPreferencesWhenTheItemDisappears() {
        withInputs { inputs in
            let item = Attribute<Item?>(value: Item())
            let outputs = Optional<Item>._makeToolbar(content: .init(item), inputs: inputs)
            let ids = outputs.preferences[IDs.self]
            #expect(ids?.value == [3])
            item.value = nil
            #expect(ids?.value == [])
            item.value = Item()
            #expect(ids?.value == [3])
        }
    }

    @Test
    func availabilityErasurePreservesTheInputID() {
        withInputs { inputs in
            let content = LimitedAvailabilityToolbarContent(erasing: Item())
            let outputs = LimitedAvailabilityToolbarContent._makeToolbar(
                content: .init(Attribute(value: content)),
                inputs: inputs
            )
            #expect(outputs.nextImplicitID == 3)
            #expect(outputs.preferences[IDs.self]?.value == [3])
        }
    }
}
