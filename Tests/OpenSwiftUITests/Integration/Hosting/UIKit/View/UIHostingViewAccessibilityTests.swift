//
//  UIHostingViewAccessibilityTests.swift
//  OpenSwiftUITests

#if os(iOS) || os(visionOS)
import Combine
import libAccessibilityPrivate
@testable import OpenSwiftUI
import OpenSwiftUICore
import Testing
import UIKit

@MainActor
struct UIHostingViewAccessibilityTests {
    @Test
    func exposesTextAndButtonElementsAndRoutesActivation() throws {
        let count = Counter()
        let controller = UIHostingController(rootView: CounterView(count: count))
        let host = try #require(controller.view as? _UIHostingView<CounterView>)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }

        host.accessibilityEnabled = true
        window.layoutIfNeeded()
        host.layoutIfNeeded()
        host._renderForTest(interval: 0)

        let elements = try #require(host.accessibilityElements as? [NSObject])
        #expect(host.accessibilityElementCount() == elements.count)

        let label = try #require(elements.first { $0.accessibilityLabel == "Count: 0" })
        let button = try #require(elements.first { $0.accessibilityLabel == "Increment" })
        #expect(label.isAccessibilityElement)
        #expect(label.accessibilityTraits.contains(.staticText))
        #expect(!label.accessibilityFrame.isEmpty)
        #expect((label as? AccessibilityNode)?._accessibilityAutomationType() == .staticText)

        #expect(button.isAccessibilityElement)
        #expect(button.accessibilityTraits.contains(.button))
        #expect(!button.accessibilityTraits.contains(.staticText))
        #expect(!button.accessibilityFrame.isEmpty)
        #expect((button as? AccessibilityNode)?._accessibilityAutomationType() == .button)
        #expect(!elements.contains { $0.accessibilityLabel == "Hidden" })

        let automationElements = try #require(host.automationElements as? [NSObject])
        let hostNode = try #require(automationElements.first as? AccessibilityNode)
        #expect(automationElements.count == 1)
        #expect(hostNode._accessibilityIsHostNode)
        let automationChildren = try #require(hostNode.automationElements as? [NSObject])
        #expect(automationChildren.contains { $0.accessibilityLabel == "Count: 0" })
        #expect(automationChildren.contains { $0.accessibilityLabel == "Increment" })

        #expect(button.accessibilityActivate())
        #expect(count.value == 1)

        host._renderForTest(interval: 0)
        let updated = try #require(host.accessibilityElements as? [NSObject])
        #expect(updated.contains { $0.accessibilityLabel == "Count: 1" })
        #expect(!updated.contains { $0.accessibilityLabel == "Count: 0" })
        #expect(updated.contains { $0 === button })
    }

    @Test
    func respectsContainerIgnoreAndContainBehaviors() throws {
        let controller = UIHostingController(rootView: ContainerBehaviorView())
        let host = try #require(controller.view as? _UIHostingView<ContainerBehaviorView>)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }

        host.accessibilityEnabled = true
        window.layoutIfNeeded()
        host.layoutIfNeeded()
        host._renderForTest(interval: 0)

        let elements = try #require(host.accessibilityElements as? [NSObject])
        let ignoredSummary = try #require(elements.first { $0.accessibilityLabel == "Ignored Summary" })
        #expect(ignoredSummary.isAccessibilityElement)
        #expect(!elements.contains { $0.accessibilityLabel == "Ignored Child" })

        let container = try #require(elements.first { element in
            !element.isAccessibilityElement && element.shouldGroupAccessibilityChildren
        })
        let containerChildren = try #require(container.accessibilityElements as? [NSObject])
        #expect(containerChildren.contains { $0.accessibilityLabel == "Contained First" })
        #expect(containerChildren.contains { $0.accessibilityLabel == "Contained Second" })
    }

    @MainActor
    private final class Counter: ObservableObject {
        @Published var value = 0
    }

    private struct CounterView: View {
        @ObservedObject var count: Counter

        var body: some View {
            VStack {
                Text(verbatim: "Count: \(count.value)")
                Button("Increment") {
                    count.value += 1
                }
                Text("Hidden")
                    .accessibilityHidden(true)
            }
        }
    }

    private struct ContainerBehaviorView: View {
        var body: some View {
            VStack {
                VStack {
                    Text("Ignored Child")
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(.assign) {
                    Text("Ignored Summary")
                }

                VStack {
                    Text("Contained First")
                    Text("Contained Second")
                }
                .accessibilityElement(children: .contain)
            }
        }
    }
}
#endif
