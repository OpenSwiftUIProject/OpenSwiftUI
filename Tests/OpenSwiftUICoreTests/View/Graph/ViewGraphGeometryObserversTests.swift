//
//  ViewGraphGeometryObserversTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly) @testable import OpenSwiftUICore
import Testing

private struct TestMeasurer: ViewGraphGeometryMeasurer {
    typealias Proposal = CGSize
    typealias Size = CGFloat

    static var mockValue: CGFloat?

    static func measure(given proposal: CGSize, in graph: ViewGraph) -> CGFloat {
        mockValue ?? max(proposal.width, proposal.height)
    }

    static func measure(proposal: CGSize, layoutComputer: LayoutComputer, insets: EdgeInsets) -> CGFloat {
        mockValue ?? max(proposal.width, proposal.height)
    }

    static var invalidValue: CGFloat = .nan
}

struct ViewGraphGeometryObserversTests {
    fileprivate typealias Observers = ViewGraphGeometryObservers<TestMeasurer>

    #if canImport(Darwin)
    @MainActor
    @Suite(.disabled(if: attributeGraphVendor == .oag))
    struct GraphTests {
        @Test
        func firstSizeThatFitsNotificationUsesInvalidSize() {
            Update.perform {
                let graph = ViewGraph(rootViewType: EmptyView.self, requestedOutputs: .layout)
                graph.setRootView(EmptyView())
                var observers = SizeThatFitsObservers()
                var previous: [CGSize] = []
                observers.addObserver(for: .unspecified) { old, _ in previous.append(old) }

                #expect(observers.needsUpdate(graph: graph) == true)
                observers.notify()
                observers.notify()
                #expect(previous == [CGSize(width: -CGFloat.infinity, height: -CGFloat.infinity)])
            }
        }

        @Test
        func initialMeasurementAndReset() {
            let proposal = CGSize(width: 10, height: 20)
            let graph = ViewGraph(rootViewType: EmptyView.self)
            var observers = Observers()
            var changes: [(CGFloat, CGFloat)] = []
            observers.addObserver(for: proposal) { changes.append(($0, $1)) }

            #expect(observers.needsUpdate(graph: graph) == true)
            observers.notify()
            #expect(changes.first?.0.isNaN == true)
            #expect(changes.first?.1 == 20)
            #expect(observers.needsUpdate(graph: graph) == false)

            observers.resetObserver(for: proposal)
            TestMeasurer.mockValue = 25
            defer { TestMeasurer.mockValue = nil }
            #expect(observers.needsUpdate(graph: graph) == false)
            TestMeasurer.mockValue = 30
            #expect(observers.needsUpdate(graph: graph) == true)
            observers.notify()
            #expect(changes.count == 2)
            #expect(changes.last?.0 == 25)
            #expect(changes.last?.1 == 30)
        }

        @Test
        func pendingMeasurementsCoalesceAndCancel() {
            let proposal = CGSize(width: 10, height: 20)
            let graph = ViewGraph(rootViewType: EmptyView.self)
            var observers = Observers()
            var changes: [(CGFloat, CGFloat)] = []
            observers.addObserver(for: proposal) { changes.append(($0, $1)) }
            #expect(observers.needsUpdate(graph: graph) == true)
            #expect(observers.notifySizes() == [proposal: 20])

            TestMeasurer.mockValue = 25
            defer { TestMeasurer.mockValue = nil }
            #expect(observers.needsUpdate(graph: graph) == true)
            TestMeasurer.mockValue = 20
            #expect(observers.needsUpdate(graph: graph) == false)
            observers.notify()
            #expect(changes.isEmpty)

            TestMeasurer.mockValue = 30
            #expect(observers.needsUpdate(graph: graph) == true)
            TestMeasurer.mockValue = 35
            #expect(observers.needsUpdate(graph: graph) == true)
            observers.notify()
            #expect(changes.count == 1)
            #expect(changes.first?.0 == 20)
            #expect(changes.first?.1 == 35)
            #expect(observers.notifySizes().isEmpty)
        }

        @Test
        func hiddenGraphDefersAllProposals() {
            let graph = ViewGraph(rootViewType: EmptyView.self)
            let first = CGSize(width: 10, height: 20)
            let second = CGSize(width: 30, height: 40)
            var observers = Observers()
            observers.addObserver(for: first) { _, _ in Issue.record("Unexpected callback") }
            observers.addObserver(for: second, exclusive: false) { _, _ in Issue.record("Unexpected callback") }

            graph.removedState = .hiddenForReuse
            #expect(observers.needsUpdate(graph: graph) == false)
            #expect(observers.notifySizes().isEmpty)
            graph.removedState = []
            #expect(observers.needsUpdate(graph: graph) == true)
            #expect(observers.notifySizes() == [first: 20, second: 40])
            observers.notify()
        }
    }
    #endif

    @Test
    func addObserverExclusiveRemovesExisting() {
        var observers = Observers()
        observers.addObserver(for: CGSize(width: 10, height: 20)) { _, _ in }
        observers.addObserver(for: CGSize(width: 30, height: 40), exclusive: true) { _, _ in }
        #expect(observers.resetObserver(for: CGSize(width: 10, height: 20)) == false)
        #expect(observers.resetObserver(for: CGSize(width: 30, height: 40)) == true)
    }

    @Test
    func addObserverNonExclusiveKeepsExisting() {
        var observers = Observers()
        observers.addObserver(for: CGSize(width: 10, height: 20)) { _, _ in }
        observers.addObserver(for: CGSize(width: 30, height: 40), exclusive: false) { _, _ in }
        #expect(observers.resetObserver(for: CGSize(width: 10, height: 20)) == true)
        #expect(observers.resetObserver(for: CGSize(width: 30, height: 40)) == true)
    }
}
