//
//  TooltipBridgeMacTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import COpenSwiftUI
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.disabled(if: attributeGraphVendor == .oag))
struct TooltipBridgeMacTests {
    @Test
    func noHelpLeavesDynamicToolTipManagerNil() {
        Semantics.v6.test {
            let fixture = Fixture(rootView: Color.red)
            defer { fixture.window.close() }
            #expect(fixture.host._dynamicToolTipManager == nil)
            #expect(fixture.objcDynamicToolTipManager == nil)
        }
    }

    @Test(arguments: [NSWindow.StyleMask.borderless, .titled])
    func helpResolvesStringAndTrackingRect(styleMask: NSWindow.StyleMask) throws {
        try Semantics.v6.test {
            let fixture = Fixture(rootView: Color.red.help("Basic Help"), styleMask: styleMask)
            defer { fixture.window.close() }
            let manager = try #require(fixture.host._dynamicToolTipManager)
            #expect(fixture.objcDynamicToolTipManager === manager)

            let inside = CGPoint(x: 50, y: 40)
            let expectedRect = CGRect(x: 0, y: 0, width: 100, height: 80)
            #expect(manager.dynamicToolTipRect(at: inside) == expectedRect)

            var trackingRect = CGRect(x: -1, y: -1, width: -1, height: -1)
            let string = manager.dynamicToolTipString(at: inside, trackingRect: &trackingRect)
            #expect(string == "Basic Help")
            #expect(trackingRect == expectedRect)

            let outside = CGPoint(x: 150, y: 40)
            #expect(manager.dynamicToolTipRect(at: outside) == .null)
            var untouchedRect = CGRect(x: -1, y: -1, width: -1, height: -1)
            #expect(manager.dynamicToolTipString(at: outside, trackingRect: &untouchedRect) == nil)
            #expect(untouchedRect == CGRect(x: -1, y: -1, width: -1, height: -1))
        }
    }

    @Test
    func helpOverloadsResolveText() throws {
        try Semantics.v6.test {
            let textFixture = Fixture(rootView: Text("Hello").help(Text("Text Tooltip")))
            defer { textFixture.window.close() }
            let textManager = try #require(textFixture.host._dynamicToolTipManager)
            var textRect = CGRect.null
            #expect(textManager.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &textRect) == "Text Tooltip")
            #expect(!textRect.isNull)
            #expect(textRect.width > 0 && textRect.height > 0)

            let stringFixture = Fixture(rootView: Color.red.help(String("StringProtocol Tooltip")))
            defer { stringFixture.window.close() }
            let stringManager = try #require(stringFixture.host._dynamicToolTipManager)
            var stringRect = CGRect.null
            #expect(stringManager.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &stringRect) == "StringProtocol Tooltip")

            let count = 42
            let interpolatedFixture = Fixture(rootView: Color.red.help("Count: \(count)"))
            defer { interpolatedFixture.window.close() }
            let interpolatedManager = try #require(interpolatedFixture.host._dynamicToolTipManager)
            var interpolatedRect = CGRect.null
            #expect(interpolatedManager.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &interpolatedRect) == "Count: 42")

            let concatFixture = Fixture(rootView: Color.red.help(Text("Hello ") + Text("World")))
            defer { concatFixture.window.close() }
            let concatManager = try #require(concatFixture.host._dynamicToolTipManager)
            var concatRect = CGRect.null
            #expect(concatManager.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &concatRect) == "Hello World")
        }
    }

    @Test
    func emptyHelpReturnsNilAndNullRect() throws {
        try Semantics.v6.test {
            let fixture = Fixture(rootView: Color.red.help(""))
            defer { fixture.window.close() }
            let manager = try #require(fixture.host._dynamicToolTipManager)
            let point = CGPoint(x: 50, y: 40)
            #expect(manager.dynamicToolTipRect(at: point) == .null)
            var trackingRect = CGRect(x: -1, y: -1, width: -1, height: -1)
            #expect(manager.dynamicToolTipString(at: point, trackingRect: &trackingRect) == nil)
            #expect(trackingRect == CGRect(x: -1, y: -1, width: -1, height: -1))
        }
    }

    @Test
    func nestedHelpUsesOutermostTooltip() throws {
        try Semantics.v6.test {
            let fixture = Fixture(rootView: Color.red.help("Inner").help("Outer"))
            defer { fixture.window.close() }
            let manager = try #require(fixture.host._dynamicToolTipManager)
            var trackingRect = CGRect.null
            #expect(manager.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &trackingRect) == "Outer")
            #expect(trackingRect == CGRect(x: 0, y: 0, width: 100, height: 80))
        }
    }

    @Test
    func siblingOverlappingAndOffsetTooltipsResolveDistinctRects() throws {
        try Semantics.v6.test {
            let siblings = Fixture(rootView: HStack(spacing: 0) {
                Color.red.frame(width: 50, height: 80).help("Left")
                Color.blue.frame(width: 50, height: 80).help("Right")
            })
            defer { siblings.window.close() }
            let siblingManager = try #require(siblings.host._dynamicToolTipManager)
            var leftRect = CGRect.null
            #expect(siblingManager.dynamicToolTipString(at: CGPoint(x: 25, y: 40), trackingRect: &leftRect) == "Left")
            #expect(leftRect == CGRect(x: 0, y: 0, width: 50, height: 80))
            var rightRect = CGRect.null
            #expect(siblingManager.dynamicToolTipString(at: CGPoint(x: 75, y: 40), trackingRect: &rightRect) == "Right")
            #expect(rightRect == CGRect(x: 50, y: 0, width: 50, height: 80))

            let overlapping = Fixture(rootView: ZStack {
                Color.red.frame(width: 100, height: 80).help("Bottom")
                Color.blue.frame(width: 40, height: 40).help("Top")
            })
            defer { overlapping.window.close() }
            let overlapManager = try #require(overlapping.host._dynamicToolTipManager)
            var topRect = CGRect.null
            #expect(overlapManager.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &topRect) == "Top")
            #expect(topRect == CGRect(x: 30, y: 20, width: 40, height: 40))
            var bottomRect = CGRect.null
            #expect(overlapManager.dynamicToolTipString(at: CGPoint(x: 10, y: 10), trackingRect: &bottomRect) == "Bottom")
            #expect(bottomRect == CGRect(x: 0, y: 0, width: 100, height: 80))

            let offset = Fixture(rootView: Color.red.frame(width: 40, height: 20).help("Offset").offset(x: 10, y: -5))
            defer { offset.window.close() }
            let offsetManager = try #require(offset.host._dynamicToolTipManager)
            var offsetRect = CGRect.null
            #expect(offsetManager.dynamicToolTipString(at: CGPoint(x: 50, y: 30), trackingRect: &offsetRect) == "Offset")
            #expect(offsetRect == CGRect(x: 40, y: 25, width: 40, height: 20))
            #expect(offsetManager.dynamicToolTipRect(at: CGPoint(x: 32, y: 35)) == .null)
        }
    }

    @Test
    func containerHelpHitsChildrenNotGap() throws {
        try Semantics.v6.test {
            let fixture = Fixture(rootView: HStack(spacing: 20) {
                Color.red.frame(width: 30, height: 40)
                Color.blue.frame(width: 30, height: 40)
            }.help("Container"))
            defer { fixture.window.close() }
            let manager = try #require(fixture.host._dynamicToolTipManager)
            var rect = CGRect.null
            #expect(manager.dynamicToolTipString(at: CGPoint(x: 20, y: 40), trackingRect: &rect) == "Container")
            #expect(rect == CGRect(x: 10, y: 20, width: 80, height: 40))
            #expect(manager.dynamicToolTipRect(at: CGPoint(x: 50, y: 40)) == .null)
        }
    }

    @Test
    func disabledViewsStillShowTooltips() throws {
        try Semantics.v6.test {
            let colorFixture = Fixture(rootView: Color.red.disabled(true).help("Disabled Color"))
            defer { colorFixture.window.close() }
            let colorManager = try #require(colorFixture.host._dynamicToolTipManager)
            var colorRect = CGRect.null
            #expect(colorManager.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &colorRect) == "Disabled Color")
            #expect(colorRect == CGRect(x: 0, y: 0, width: 100, height: 80))

            let enabledButtonFixture = Fixture(rootView: Button("Tap") {}.help("Enabled Button"))
            defer { enabledButtonFixture.window.close() }
            let enabledButtonManager = try #require(enabledButtonFixture.host._dynamicToolTipManager)
            var enabledButtonRect = CGRect.null
            #expect(enabledButtonManager.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &enabledButtonRect) == "Enabled Button")
            #expect(!enabledButtonRect.isNull)
            #expect(enabledButtonRect.width > 0 && enabledButtonRect.height > 0)

            let buttonFixture = Fixture(rootView: Button("Tap") {}.disabled(true).help("Disabled Button"))
            defer { buttonFixture.window.close() }
            let buttonManager = try #require(buttonFixture.host._dynamicToolTipManager)
            var buttonRect = CGRect.null
            #expect(buttonManager.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &buttonRect) == "Disabled Button")
            #expect(!buttonRect.isNull)
            #expect(buttonRect.width > 0 && buttonRect.height > 0)
        }
    }

    @Test
    func allowsHitTestingFalseOpacityZeroAndHiddenSuppressTooltips() throws {
        try Semantics.v6.test {
            let innerHitTest = Fixture(rootView: Color.red.allowsHitTesting(false).help("NoHit"))
            defer { innerHitTest.window.close() }
            let innerManager = try #require(innerHitTest.host._dynamicToolTipManager)
            #expect(innerManager.dynamicToolTipRect(at: CGPoint(x: 50, y: 40)) == .null)

            let outerHitTest = Fixture(rootView: Color.red.help("NoHit").allowsHitTesting(false))
            defer { outerHitTest.window.close() }
            let outerManager = try #require(outerHitTest.host._dynamicToolTipManager)
            #expect(outerManager.dynamicToolTipRect(at: CGPoint(x: 50, y: 40)) == .null)

            let zeroOpacity = Fixture(rootView: Color.red.opacity(0).help("Transparent"))
            defer { zeroOpacity.window.close() }
            let opacityManager = try #require(zeroOpacity.host._dynamicToolTipManager)
            #expect(opacityManager.dynamicToolTipRect(at: CGPoint(x: 50, y: 40)) == .null)

            let hidden = Fixture(rootView: Color.red.help("Hidden").hidden())
            defer { hidden.window.close() }
            #expect(hidden.host._dynamicToolTipManager == nil)
        }
    }

    @Test
    func dynamicHelpUpdatesAndConditionalToggle() throws {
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
            defer { fixture.window.close() }
            let manager1 = try #require(fixture.host._dynamicToolTipManager)
            var rect = CGRect.null
            #expect(manager1.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &rect) == "First")

            fixture.updateRootView(DynamicHelpView(text: "Second"))
            let manager2 = try #require(fixture.host._dynamicToolTipManager)
            #expect(manager1 === manager2)
            #expect(manager2.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &rect) == "Second")

            fixture.updateRootView(DynamicHelpView(text: ""))
            let manager3 = try #require(fixture.host._dynamicToolTipManager)
            #expect(manager1 === manager3)
            #expect(manager3.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &rect) == nil)

            fixture.updateRootView(DynamicHelpView(text: nil))
            #expect(fixture.host._dynamicToolTipManager == nil)

            fixture.updateRootView(DynamicHelpView(text: "Third"))
            let manager4 = try #require(fixture.host._dynamicToolTipManager)
            #expect(manager4.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &rect) == "Third")
        }
    }

    @Test
    func movedHostAndDetachedHostMatchSwiftUICoordinates() throws {
        try Semantics.v6.test {
            let fixture = Fixture(rootView: Color.red.help("Moved"))
            defer { fixture.window.close() }
            fixture.parent.setFrameOrigin(CGPoint(x: 200, y: 120))
            fixture.host.setFrameOrigin(CGPoint(x: 60, y: 40))
            fixture.host._renderForTest(interval: 0)
            fixture.host.layoutSubtreeIfNeeded()

            let manager = try #require(fixture.host._dynamicToolTipManager)
            var rect = CGRect.null
            #expect(manager.dynamicToolTipString(at: CGPoint(x: 50, y: 40), trackingRect: &rect) == "Moved")
            #expect(rect == CGRect(x: 0, y: 0, width: 100, height: 80))

            let detached = NSHostingView(rootView: Color.red.help("Detached"))
            detached.sizingOptions = []
            detached.frame = CGRect(x: 0, y: 0, width: 100, height: 80)
            detached._renderForTest(interval: 0)
            detached.layoutSubtreeIfNeeded()
            let detachedManager = try #require(detached._dynamicToolTipManager)
            #expect(detachedManager.dynamicToolTipRect(at: CGPoint(x: 50, y: 40)) == .null)
        }
    }

    @Test
    func abortToolTipUsesLastKnownRectAndHostDeallocatesCleanly() throws {
        try Semantics.v6.test {
            weak var weakHost: NSHostingView<AnyView>?
            try autoreleasepool {
                let fixture = Fixture(rootView: AnyView(Color.red.help("Abortable")))
                defer { fixture.window.close() }
                weakHost = fixture.host
                let manager = try #require(fixture.host.tooltipBridge.dynamicTooltipManager)
                let rect = manager.dynamicToolTipRect(at: CGPoint(x: 50, y: 40))
                #expect(rect == CGRect(x: 0, y: 0, width: 100, height: 80))
                #expect(manager.lastKnownRect == rect)

                manager.isAborting = true
                #expect(manager.dynamicToolTipRect(at: CGPoint(x: 50, y: 40)) == rect)
                #expect(manager.dynamicToolTipRect(at: CGPoint(x: 150, y: 40)) == .null)
                manager.isAborting = false

                manager.abortToolTip()
                #expect(manager.isAborting == false)
                fixture.host.removeFromSuperview()
            }
            #expect(weakHost == nil)
        }
    }

    @Test
    func pointerRegionTooltipManagerStoresAndReturnsTooltips() {
        let manager = TooltipBridge<EmptyView>.PointerRegionTooltipManager()
        let view = NSView()
        #expect(manager[1] == nil)
        #expect(manager.view(view, stringForToolTip: 1, point: .zero, userData: nil) == "")

        manager[1] = "Legacy Tooltip"
        #expect(manager[1] == "Legacy Tooltip")
        #expect(manager.view(view, stringForToolTip: 1, point: .zero, userData: nil) == "Legacy Tooltip")

        manager[1] = nil
        #expect(manager[1] == nil)
        #expect(manager.view(view, stringForToolTip: 1, point: .zero, userData: nil) == "")
    }

    @MainActor
    private struct Fixture<Content: View> {
        let window: NSWindow
        let parent: NSView
        let host: NSHostingView<Content>

        init(rootView: Content, styleMask: NSWindow.StyleMask = .titled) {
            _ = NSApplication.shared
            window = NSWindow(
                contentRect: CGRect(x: 0, y: 0, width: 600, height: 400),
                styleMask: styleMask,
                backing: .buffered,
                defer: false
            )
            window.isReleasedWhenClosed = false
            let container = NSView(frame: CGRect(x: 0, y: 0, width: 600, height: 400))
            window.contentView = container
            parent = NSView(frame: CGRect(x: 100, y: 80, width: 400, height: 260))
            container.addSubview(parent)
            host = NSHostingView(rootView: rootView)
            host.sizingOptions = []
            host.frame = CGRect(x: 40, y: 30, width: 100, height: 80)
            parent.addSubview(host)
            host._renderForTest(interval: 0)
            host.layoutSubtreeIfNeeded()
        }

        func updateRootView(_ rootView: Content) {
            host.rootView = rootView
            host._renderForTest(interval: 0)
            host.layoutSubtreeIfNeeded()
        }

        var objcDynamicToolTipManager: AnyObject? {
            let selector = NSSelectorFromString("_dynamicToolTipManager")
            guard host.responds(to: selector) else {
                return nil
            }
            return host.perform(selector)?.takeUnretainedValue()
        }
    }
}
#endif
