//
//  PlatformViewRepresentableCompatibilityTests.swift
//  OpenSwiftUICompatibilityTests

#if os(iOS) || os(macOS) || os(visionOS)
import OpenSwiftUITestsSupport
import Testing
#if os(iOS) || os(visionOS)
import UIKit
#else
import AppKit
#endif

@MainActor
struct PlatformViewRepresentableCompatibilityTests {
    @Test
    func nestedHostingViewInheritsFontChanges() {
        var inheritedFont: Font?
        #if os(macOS)
        _ = NSApplication.shared
        #endif
        let child = PlatformHostingController(rootView: FontReader { inheritedFont = $0 })
        let content = RepresentedView(controller: child)
        let host = PlatformHostingController(rootView: content.font(.system(size: 21)))
        let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        #if os(macOS)
        let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentViewController = host
        defer { window.contentViewController = nil }
        func layout() { host.view.layoutSubtreeIfNeeded() }
        #else
        let window = UIWindow(frame: frame)
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        func layout() { window.layoutIfNeeded() }
        #endif

        layout()
        #expect(inheritedFont == .system(size: 21))

        host.rootView = content.font(.system(size: 28))
        layout()
        #expect(inheritedFont == .system(size: 28))
    }

    private struct RepresentedView: PlatformViewRepresentable {
        let controller: PlatformViewController

        #if os(macOS)
        func makeNSView(context: Context) -> NSView { controller.view }
        func updateNSView(_ nsView: NSView, context: Context) {}
        #else
        func makeUIView(context: Context) -> UIView { controller.view }
        func updateUIView(_ uiView: UIView, context: Context) {}
        #endif
    }

    private struct FontReader: View {
        @Environment(\.font) private var font
        var read: (Font?) -> Void

        var body: some View {
            let _ = read(font)
            Color.clear
        }
    }
}
#endif
