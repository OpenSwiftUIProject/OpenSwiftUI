//
//  TooltipBridgePhoneTests.swift
//  OpenSwiftUITests

#if os(iOS) || os(visionOS)
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing
import UIKit

@MainActor
@Suite(.disabled(if: attributeGraphVendor == .oag))
struct TooltipBridgePhoneTests {
    @Test
    func noHelpLeavesTooltipInteractionNil() {
        Semantics.v6.test {
            let fixture = Fixture(rootView: Color.red)
            #expect(fixture.host.tooltipBridge.tooltipInteraction == nil)
            #expect(!fixture.host.interactions.contains { $0 is UIToolTipInteraction })
        }
    }

    @Test
    func helpInstallsInteractionAndResolvesConfiguration() throws {
        try Semantics.v6.test {
            let fixture = Fixture(rootView: Color.red.help("Basic Help"))
            let interaction = try #require(fixture.host.tooltipBridge.tooltipInteraction)
            #expect(interaction.delegate === fixture.host.tooltipBridge)
            #expect(fixture.host.interactions.contains { $0 === interaction })
            #expect(
                fixture.host.tooltipBridge.responds(
                    to: NSSelectorFromString("toolTipInteraction:configurationAtPoint:")
                )
            )

            let inside = CGPoint(x: 50, y: 40)
            let config = try #require(fixture.configuration(for: interaction, at: inside))
            #expect(config.toolTip == "Basic Help")
            #expect(config.sourceRect == CGRect(x: 0, y: 0, width: 100, height: 80))

            let outside = CGPoint(x: 150, y: 40)
            #expect(fixture.configuration(for: interaction, at: outside) == nil)
        }
    }

    @Test
    func emptyHelpReturnsNilConfiguration() throws {
        try Semantics.v6.test {
            let fixture = Fixture(rootView: Color.red.help(""))
            let interaction = try #require(fixture.host.tooltipBridge.tooltipInteraction)
            #expect(fixture.configuration(for: interaction, at: CGPoint(x: 50, y: 40)) == nil)
        }
    }

    @Test
    func nestedSiblingOverlappingAndOffsetTooltipsResolveDistinctRects() throws {
        try Semantics.v6.test {
            let nested = Fixture(rootView: Color.red.help("Inner").help("Outer"))
            let nestedInteraction = try #require(nested.host.tooltipBridge.tooltipInteraction)
            let nestedConfig = try #require(nested.configuration(for: nestedInteraction, at: CGPoint(x: 50, y: 40)))
            #expect(nestedConfig.toolTip == "Outer")
            #expect(nestedConfig.sourceRect == CGRect(x: 0, y: 0, width: 100, height: 80))

            let siblings = Fixture(rootView: HStack(spacing: 0) {
                Color.red.frame(width: 50, height: 80).help("Left")
                Color.blue.frame(width: 50, height: 80).help("Right")
            })
            let siblingInteraction = try #require(siblings.host.tooltipBridge.tooltipInteraction)
            let leftConfig = try #require(siblings.configuration(for: siblingInteraction, at: CGPoint(x: 25, y: 40)))
            #expect(leftConfig.toolTip == "Left")
            #expect(leftConfig.sourceRect == CGRect(x: 0, y: 0, width: 50, height: 80))
            let rightConfig = try #require(siblings.configuration(for: siblingInteraction, at: CGPoint(x: 75, y: 40)))
            #expect(rightConfig.toolTip == "Right")
            #expect(rightConfig.sourceRect == CGRect(x: 50, y: 0, width: 50, height: 80))

            let overlapping = Fixture(rootView: ZStack {
                Color.red.frame(width: 100, height: 80).help("Bottom")
                Color.blue.frame(width: 40, height: 40).help("Top")
            })
            let overlapInteraction = try #require(overlapping.host.tooltipBridge.tooltipInteraction)
            let topConfig = try #require(overlapping.configuration(for: overlapInteraction, at: CGPoint(x: 50, y: 40)))
            #expect(topConfig.toolTip == "Top")
            #expect(topConfig.sourceRect == CGRect(x: 30, y: 20, width: 40, height: 40))
            let bottomConfig = try #require(overlapping.configuration(for: overlapInteraction, at: CGPoint(x: 10, y: 10)))
            #expect(bottomConfig.toolTip == "Bottom")
            #expect(bottomConfig.sourceRect == CGRect(x: 0, y: 0, width: 100, height: 80))

            let offset = Fixture(rootView: Color.red.frame(width: 40, height: 20).help("Offset").offset(x: 10, y: -5))
            let offsetInteraction = try #require(offset.host.tooltipBridge.tooltipInteraction)
            let offsetConfig = try #require(offset.configuration(for: offsetInteraction, at: CGPoint(x: 50, y: 30)))
            #expect(offsetConfig.toolTip == "Offset")
            #expect(offsetConfig.sourceRect == CGRect(x: 40, y: 25, width: 40, height: 20))
            #expect(offset.configuration(for: offsetInteraction, at: CGPoint(x: 32, y: 35)) == nil)
        }
    }

    @Test
    func disabledAllowsHitTestingOpacityAndHiddenBehavior() throws {
        try Semantics.v6.test {
            let disabled = Fixture(rootView: Color.red.disabled(true).help("Disabled"))
            let disabledInteraction = try #require(disabled.host.tooltipBridge.tooltipInteraction)
            let disabledConfig = try #require(disabled.configuration(for: disabledInteraction, at: CGPoint(x: 50, y: 40)))
            #expect(disabledConfig.toolTip == "Disabled")

            let noHit = Fixture(rootView: Color.red.allowsHitTesting(false).help("NoHit"))
            let noHitInteraction = try #require(noHit.host.tooltipBridge.tooltipInteraction)
            #expect(noHit.configuration(for: noHitInteraction, at: CGPoint(x: 50, y: 40)) == nil)

            let transparent = Fixture(rootView: Color.red.opacity(0).help("Transparent"))
            let transparentInteraction = try #require(transparent.host.tooltipBridge.tooltipInteraction)
            #expect(transparent.configuration(for: transparentInteraction, at: CGPoint(x: 50, y: 40)) == nil)

            let hidden = Fixture(rootView: Color.red.help("Hidden").hidden())
            #expect(hidden.host.tooltipBridge.tooltipInteraction == nil)
        }
    }

    @Test
    func dynamicUpdatesAndConditionalToggleManageInteraction() throws {
        struct DynamicHelpView: View {
            var text: String?

            var body: some View {
                if let text {
                    Color.red.help(text)
                } else {
                    Color.red
                }
            }
        }

        try Semantics.v6.test {
            let fixture = Fixture(rootView: DynamicHelpView(text: "First"))
            let interaction1 = try #require(fixture.host.tooltipBridge.tooltipInteraction)
            let config1 = try #require(fixture.configuration(for: interaction1, at: CGPoint(x: 50, y: 40)))
            #expect(config1.toolTip == "First")

            fixture.updateRootView(DynamicHelpView(text: "Second"))
            let interaction2 = try #require(fixture.host.tooltipBridge.tooltipInteraction)
            #expect(interaction1 === interaction2)
            let config2 = try #require(fixture.configuration(for: interaction2, at: CGPoint(x: 50, y: 40)))
            #expect(config2.toolTip == "Second")

            fixture.updateRootView(DynamicHelpView(text: nil))
            #expect(fixture.host.tooltipBridge.tooltipInteraction == nil)
            #expect(!fixture.host.interactions.contains { $0 === interaction1 })

            fixture.updateRootView(DynamicHelpView(text: "Third"))
            let interaction3 = try #require(fixture.host.tooltipBridge.tooltipInteraction)
            #expect(fixture.host.interactions.contains { $0 === interaction3 })
            let config3 = try #require(fixture.configuration(for: interaction3, at: CGPoint(x: 50, y: 40)))
            #expect(config3.toolTip == "Third")
        }
    }

    @Test
    func movedHostAndDeallocation() throws {
        try Semantics.v6.test {
            weak var weakHost: _UIHostingView<AnyView>?
            try autoreleasepool {
                let fixture = Fixture(rootView: AnyView(Color.red.help("Moved")))
                weakHost = fixture.host
                fixture.parent.frame.origin = CGPoint(x: 120, y: 90)
                fixture.host.frame.origin = CGPoint(x: 40, y: 30)
                fixture.host._renderForTest(interval: 0)
                fixture.host.layoutIfNeeded()

                let interaction = try #require(fixture.host.tooltipBridge.tooltipInteraction)
                let config = try #require(fixture.configuration(for: interaction, at: CGPoint(x: 50, y: 40)))
                #expect(config.toolTip == "Moved")
                #expect(config.sourceRect == CGRect(x: 0, y: 0, width: 100, height: 80))
                fixture.host.removeFromSuperview()
            }
            #expect(weakHost == nil)
        }
    }

    @MainActor
    private struct Fixture<Content: View> {
        let window: UIWindow
        let parent: UIView
        let host: _UIHostingView<Content>

        init(rootView: Content) {
            window = UIWindow(frame: CGRect(x: 0, y: 0, width: 600, height: 400))
            parent = UIView(frame: CGRect(x: 50, y: 100, width: 400, height: 260))
            window.addSubview(parent)
            host = _UIHostingView(rootView: rootView)
            host.explicitSafeAreaInsets = EdgeInsets()
            host.frame = CGRect(x: 20, y: 15, width: 100, height: 80)
            parent.addSubview(host)
            host._renderForTest(interval: 0)
            host.layoutIfNeeded()
        }

        func updateRootView(_ rootView: Content) {
            host.rootView = rootView
            host._renderForTest(interval: 0)
            host.layoutIfNeeded()
        }

        func configuration(
            for interaction: UIToolTipInteraction,
            at point: CGPoint
        ) -> UIToolTipConfiguration? {
            host.tooltipBridge.toolTipInteraction(interaction, configurationAt: point)
        }
    }
}
#endif
