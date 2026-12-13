//
//  ViewInputsBindingTests.swift
//  OpenSwiftUITests

import Foundation
import OpenAttributeGraphShims
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc), .disabled(if: attributeGraphVendor == .oag))
struct ViewInputsBindingTests {
    @Test
    func bindInputsAppliesDescendantEnvironmentOverride() {
        struct SourceView: View {
            @Environment(\.boundColor) private var color

            var body: some View {
                color
            }
        }

        struct ContentView: View {
            var body: some View {
                SourceView()
                    .bindInputs { bound in
                        bound.environment(\.boundColor, .black)
                    }
                    .environment(\.boundColor, .white)
            }
        }

        let displayList = DisplayListUtil.renderDisplayList(ContentView())
        #expect(DisplayListUtil.containsColor("#000000FF", in: displayList))
        #expect(!DisplayListUtil.containsColor("#FFFFFFFF", in: displayList))
    }

    @Test
    func bindInputsUpdatesContentWithStableChildID() {
        struct ContentView: View {
            var isWhite: Bool
            var observedIDs: MutableBox<[OpenSwiftUICore.UniqueID]>

            var body: some View {
                (isWhite ? Color.white : Color.black)
                    .bindInputs { bound in
                        observedIDs.value.append(bound.childID)
                        return bound
                    }
            }
        }

        let observedIDs = MutableBox<[OpenSwiftUICore.UniqueID]>([])
        Update.perform {
            let graph = ViewGraph(rootViewType: ContentView.self, requestedOutputs: [.layout, .displayList])
            graph.instantiateOutputs()
            graph.setProposedSize(CGSize(width: 20, height: 20))

            for (index, isWhite) in [false, true, false].enumerated() {
                graph.setRootView(ContentView(isWhite: isWhite, observedIDs: observedIDs))
                graph.updateOutputs(at: Time(seconds: Double(index)))
                let (list, _) = graph.displayList()
                let expectedColor = isWhite ? "#FFFFFFFF" : "#000000FF"
                #expect(DisplayListUtil.containsColor(expectedColor, in: list.description))
            }

            graph.invalidate()
        }

        #expect(!observedIDs.value.isEmpty)
        #expect(Set(observedIDs.value).count == 1)
    }

    @Test
    func crossGraphSourceInvalidationErasesHostedChild() {
        struct SourceView: View {
            @Environment(\.boundColor) private var color

            var body: some View {
                color
            }
        }

        struct CaptureView: View {
            var captured: MutableBox<BoundInputsView?>

            var body: some View {
                SourceView()
                    .bindInputs { bound in
                        captured.value = bound
                        return Color.clear
                    }
                    .environment(\.boundColor, .white)
            }
        }

        struct HostView: View {
            var bound: BoundInputsView

            var body: some View {
                bound.environment(\.boundColor, .black)
            }
        }

        let captured = MutableBox<BoundInputsView?>(nil)
        Update.perform {
            let sourceGraph = ViewGraph(rootViewType: CaptureView.self, requestedOutputs: [.layout, .displayList])
            sourceGraph.instantiateOutputs()
            sourceGraph.setProposedSize(CGSize(width: 20, height: 20))
            sourceGraph.setRootView(CaptureView(captured: captured))
            sourceGraph.updateOutputs(at: .zero)

            guard let bound = captured.value else {
                Issue.record("Expected bindInputs to capture BoundInputsView")
                sourceGraph.invalidate()
                return
            }

            let hostGraph = ViewGraph(rootViewType: HostView.self, requestedOutputs: [.layout, .displayList])
            hostGraph.instantiateOutputs()
            hostGraph.setProposedSize(CGSize(width: 20, height: 20))
            hostGraph.setRootView(HostView(bound: bound))
            hostGraph.updateOutputs(at: .zero)

            let (initialList, _) = hostGraph.displayList()
            #expect(DisplayListUtil.containsColor("#FFFFFFFF", in: initialList.description))
            #expect(!DisplayListUtil.containsColor("#000000FF", in: initialList.description))

            sourceGraph.invalidate()

            hostGraph.updateOutputs(at: Time(seconds: 1))
            let (invalidatedList, _) = hostGraph.displayList()
            #expect(!DisplayListUtil.containsAnyColor(invalidatedList.description))

            hostGraph.invalidate()
        }
    }
}

// MARK: - Helpers

private struct BoundColorKey: EnvironmentKey {
    static let defaultValue: Color = .black
}

extension EnvironmentValues {
    fileprivate var boundColor: Color {
        get { self[BoundColorKey.self] }
        set { self[BoundColorKey.self] = newValue }
    }
}
