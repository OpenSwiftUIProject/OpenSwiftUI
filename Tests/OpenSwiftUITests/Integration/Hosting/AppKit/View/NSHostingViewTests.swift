//
//  NSHostingViewTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
struct NSHostingViewTests {
    @Test(containsRuntimeIssue("Adding '%s' as a subview of %s is not supported and may result in a broken view hierarchy. Add your view above %s in a common superview or insert it into your OpenSwiftUI content in a NSViewRepresentable instead."))
    func didAddSubviewRecordsRuntimeIssue() {
        let hostingView = NSHostingView(rootView: EmptyView())
        let subview = NSView()

        Semantics.v7.test {
            hostingView.addSubview(subview)
        }

        #expect(subview.superview === hostingView)
    }
}

@MainActor
@Suite(.disabled(if: attributeGraphVendor == .oag))
struct NSHostingViewSafeAreaTests {
    @Test
    func explicitSafeAreaInsetsUpdatesGraphAndContainerSize() {
        let insets = EdgeInsets(top: 10, leading: 12, bottom: 14, trailing: 16)
        var measuredSize: CGSize = .zero
        var measuredSafeArea: EdgeInsets = .zero

        let host = NSHostingView(
            rootView: GeometryReader { proxy in
                let _ = {
                    measuredSize = proxy.size
                    measuredSafeArea = proxy.safeAreaInsets
                }()
                Color.clear
            }
        )
        host.sizingOptions = []
        host.frame = CGRect(x: 0, y: 0, width: 200, height: 120)
        host._renderForTest(interval: 0)
        #expect(measuredSize == CGSize(width: 200, height: 120))
        #expect(measuredSafeArea == .zero)

        host.setTestSafeAreaInsets(insets)
        #expect(host.propertiesNeedingUpdate.contains([.safeArea, .containerSize]))

        host._renderForTest(interval: 0)
        #expect(measuredSafeArea == insets)
        #expect(measuredSize == CGSize(width: 200 - 12 - 16, height: 120 - 10 - 14))
        #expect(host.sizeThatFits(_ProposedSize(width: 200, height: 120)) == CGSize(width: 200, height: 120))
    }

    @Test
    func additionalSafeAreaInsetsRespectsSafeAreaRegions() {
        let host = NSHostingView(rootView: Color.blue.frame(width: 100, height: 60))
        host.sizingOptions = []
        host.frame = CGRect(x: 0, y: 0, width: 100, height: 60)
        host._renderForTest(interval: 0)
        #expect(host.sizeThatFits(.unspecified) == CGSize(width: 100, height: 60))

        host.additionalSafeAreaInsets = NSEdgeInsets(top: 13, left: 13, bottom: 13, right: 13)
        #expect(host.propertiesNeedingUpdate.contains([.safeArea, .containerSize]))
        host._renderForTest(interval: 0)
        #expect(host.sizeThatFits(.unspecified) == CGSize(width: 126, height: 86))

        // No-op when insets did not change.
        host.didChangeValue(forKey: "safeAreaInsets")
        #expect(!host.propertiesNeedingUpdate.contains(.safeArea))

        // Excluding .container stops container safe-area invalidation and zeroes insets.
        host.safeAreaRegions = []
        host.additionalSafeAreaInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        #expect(!host.propertiesNeedingUpdate.contains(.safeArea))
        host.invalidateProperties([.safeArea, .containerSize], mayDeferUpdate: false)
        host._renderForTest(interval: 0)
        #expect(host.sizeThatFits(.unspecified) == CGSize(width: 100, height: 60))
    }
}
#endif
