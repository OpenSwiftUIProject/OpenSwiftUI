//
//  NSHostingViewAccessibilityTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import Combine
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.disabled(if: attributeGraphVendor == .oag))
struct NSHostingViewAccessibilityTests {
    @Test
    func exposesTextAndButtonElementsHitTestAndRoutesPress() throws {
        let count = Counter()
        let fixture = Fixture(rootView: CounterView(count: count))
        defer { fixture.window.close() }

        let host = fixture.host
        host.accessibilityEnabled = true
        host.layoutSubtreeIfNeeded()
        host._renderForTest(interval: 0)

        #expect(host.isAccessibilityElement())
        #expect(host.accessibilityRole() == .group)

        let children = try #require(host.accessibilityChildren() as? [AccessibilityNode])
        let label = try #require(children.first { ($0.accessibilityValue() as? String) == "Count: 0" })
        let button = try #require(children.first { $0.accessibilityLabel() == "Increment" })

        #expect(label.isAccessibilityElement())
        #expect(label.accessibilityRole() == .staticText)
        #expect(label.accessibilityLabel() == nil)
        #expect(!label.accessibilityFrame().isEmpty)
        #expect((label.accessibilityParent() as? NSView) === host)

        #expect(button.isAccessibilityElement())
        #expect(button.accessibilityRole() == .button)
        #expect(!button.accessibilityFrame().isEmpty)
        #expect((button.accessibilityParent() as? NSView) === host)
        #expect(button.accessibilityActionNames().contains(.press))
        #expect(!children.contains { ($0.accessibilityValue() as? String) == "Hidden" || $0.accessibilityLabel() == "Hidden" })

        let navigationChildren = try #require(host.accessibilityChildrenInNavigationOrder())
        #expect(navigationChildren.contains { ($0 as? AccessibilityNode) === label })
        #expect(navigationChildren.contains { ($0 as? AccessibilityNode) === button })

        let buttonFrame = button.accessibilityFrame()
        let buttonCenter = NSPoint(x: buttonFrame.midX, y: buttonFrame.midY)
        #expect((host.accessibilityHitTest(buttonCenter) as? AccessibilityNode) === button)

        let labelFrame = label.accessibilityFrame()
        let labelCenter = NSPoint(x: labelFrame.midX, y: labelFrame.midY)
        #expect((host.accessibilityHitTest(labelCenter) as? AccessibilityNode) === label)

        #expect(button.accessibilityPerformPress())
        #expect(count.value == 1)

        host._renderForTest(interval: 0)
        let updated = try #require(host.accessibilityChildren() as? [AccessibilityNode])
        #expect(updated.contains { ($0.accessibilityValue() as? String) == "Count: 1" })
        #expect(!updated.contains { ($0.accessibilityValue() as? String) == "Count: 0" })
        #expect(updated.contains { $0 === button })
    }

    @Test
    func respectsContainerIgnoreAndContainBehaviors() throws {
        let fixture = Fixture(rootView: ContainerBehaviorView())
        defer { fixture.window.close() }

        let host = fixture.host
        host.accessibilityEnabled = true
        host.layoutSubtreeIfNeeded()
        host._renderForTest(interval: 0)

        let children = try #require(host.accessibilityChildren() as? [AccessibilityNode])
        let ignoredSummary = try #require(children.first { $0.accessibilityLabel() == "Ignored Summary" })
        #expect(ignoredSummary.isAccessibilityElement())
        #expect(!children.contains { ($0.accessibilityValue() as? String) == "Ignored Child" || $0.accessibilityLabel() == "Ignored Child" })

        let container = try #require(children.first { node in
            node.isAccessibilityElement() && node.accessibilityRole() == .group
        })
        let containerChildren = try #require(container.accessibilityChildren() as? [AccessibilityNode])
        #expect(containerChildren.contains { ($0.accessibilityValue() as? String) == "Contained First" })
        #expect(containerChildren.contains { ($0.accessibilityValue() as? String) == "Contained Second" })
    }

    @Test
    func preservesAutomationElementsInHostPlatformFilter() throws {
        let fixture = Fixture(
            rootView: Text("Hidden For AX")
                .accessibilityHidden(true)
        )
        defer { fixture.window.close() }

        let host = fixture.host
        host.accessibilityEnabled = true
        host.layoutSubtreeIfNeeded()
        host._renderForTest(interval: 0)

        let regularChildren = try #require(host.accessibilityChildren() as? [AccessibilityNode])
        #expect(!regularChildren.contains { ($0.accessibilityValue() as? String) == "Hidden For AX" })

        var stack = host.appKitAccessibilityChildren(options: .forAutomation).compactMap { $0 as? AccessibilityNode }
        var automationNodes: [AccessibilityNode] = []
        while let node = stack.popLast() {
            automationNodes.append(node)
            stack.append(contentsOf: node.platformChildren(options: .forAutomation).compactMap { $0 as? AccessibilityNode })
        }
        #expect(automationNodes.contains { ($0.accessibilityValue() as? String) == "Hidden For AX" })
    }

    @MainActor
    private struct Fixture<Content: View> {
        let window: NSWindow
        let host: NSHostingView<Content>

        init(rootView: Content) {
            _ = NSApplication.shared
            window = NSWindow(
                contentRect: CGRect(x: 100, y: 100, width: 320, height: 240),
                styleMask: .borderless,
                backing: .buffered,
                defer: false
            )
            window.isReleasedWhenClosed = false
            host = NSHostingView(rootView: rootView)
            host.sizingOptions = []
            host.frame = CGRect(x: 0, y: 0, width: 320, height: 240)
            window.contentView = host
        }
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
