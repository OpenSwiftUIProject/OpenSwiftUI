//
//  PopoverUITests.swift
//  OpenSwiftUIUITests

// TODO: Enable on iOS/visionOS once UIKit popover presentation bridge is implemented.
#if os(macOS)
import AppKit
import Combine
import SnapshotTesting
import Testing
@testable import TestingHost

@MainActor
@Suite(.serialized, .snapshots(record: .never, diffTool: diffTool))
struct PopoverUITests {
    private struct PopoverItem: Identifiable, Equatable {
        let id: String
        let color: Color
    }

    private final class Model: ObservableObject {
        var isPresented = true {
            willSet {
                if newValue != isPresented {
                    objectWillChange.send()
                }
            }
        }
        var item: PopoverItem? {
            willSet {
                if newValue != item {
                    objectWillChange.send()
                }
            }
        }
        var expanded = false {
            willSet {
                if newValue != expanded {
                    objectWillChange.send()
                }
            }
        }
        var dismiss: DismissAction?
        var observedIsPresented = false
    }

    private func withHostWindow<Content: View>(
        _ content: Content,
        size: CGSize = defaultSize,
        body: (NSWindow) throws -> Void
    ) throws {
        let screen = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1200, height: 800)
        let origin = CGPoint(
            x: (screen.midX - size.width / 2).rounded(),
            y: (screen.midY - size.height / 2).rounded()
        )
        let window = NSWindow(
            contentRect: CGRect(origin: origin, size: size),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        window.colorSpace = .genericRGB
        let controller = PlatformHostingController(
            rootView: content
                .frame(width: size.width, height: size.height)
                .environment(\.displayScale, 1)
        )
        controller.sizingOptions = []
        window.contentViewController = controller
        window.setContentSize(size)
        window.orderFront(nil)
        defer {
            for child in window.childWindows ?? [] {
                child.orderOut(nil)
            }
            window.orderOut(nil)
            window.contentViewController = nil
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        }
        try body(window)
    }

    private func waitForPopover(
        in window: NSWindow,
        present: Bool = true,
        timeout: TimeInterval = 3
    ) -> NSWindow? {
        let deadline = Date(timeIntervalSinceNow: timeout)
        while Date() < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
            let popoverWindow = window.childWindows?.first(where: \.isVisible)
            if present, let popoverWindow {
                popoverWindow.layoutIfNeeded()
                popoverWindow.displayIfNeeded()
                return popoverWindow
            }
            if !present, popoverWindow == nil {
                return nil
            }
        }
        return window.childWindows?.first(where: \.isVisible)
    }

    private func assertPopoverSnapshot(
        of popoverWindow: NSWindow,
        named name: String? = nil,
        fileID: StaticString = #fileID,
        file filePath: StaticString = #filePath,
        testName: String = #function,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        // Allow any post-presentation safe-area size update to settle.
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        popoverWindow.colorSpace = .genericRGB
        let controller = try #require(popoverWindow.contentViewController)
        controller.view.layoutSubtreeIfNeeded()
        popoverWindow.displayIfNeeded()
        let size = controller.view.bounds.size
        openSwiftUIAssertSnapshotValue(
            of: controller,
            as: .image(precision: 1, perceptualPrecision: 1),
            named: (name.map { "\($0)." } ?? "") + "\(Int(size.width))x\(Int(size.height))",
            fileID: fileID,
            file: filePath,
            testName: testName,
            line: line,
            column: column
        )
    }

    @Test
    func isPresentedSnapshotAndDismiss() throws {
        struct PopoverBody: View {
            @ObservedObject var model: Model
            @Environment(\.dismiss) private var dismiss
            @Environment(\.isPresented) private var isPresented

            var body: some View {
                VStack(spacing: 8) {
                    Color(red: 0, green: 0, blue: 1).frame(width: 100, height: 24)
                    Color(red: 0, green: 1, blue: 0).frame(width: 100, height: 24)
                }
                .padding(16)
                .background(Color.white)
                .onAppear {
                    model.dismiss = dismiss
                    model.observedIsPresented = isPresented
                }
            }
        }

        struct HostView: View {
            @ObservedObject var model: Model

            var body: some View {
                Color.red
                    .frame(width: 40, height: 40)
                    .popover(isPresented: $model.isPresented, arrowEdge: .bottom) {
                        PopoverBody(model: model)
                            .environment(\.displayScale, 1)
                    }
            }
        }

        let model = Model()
        try withHostWindow(HostView(model: model)) { window in
            let popover = try #require(waitForPopover(in: window))
            #expect(model.observedIsPresented)
            try assertPopoverSnapshot(of: popover)

            let dismiss = try #require(model.dismiss)
            dismiss()
            #expect(!model.isPresented)
            #expect(waitForPopover(in: window, present: false) == nil)
        }
    }

    @Test
    func itemPresentsUpdatesAndDismisses() throws {
        struct HostView: View {
            @ObservedObject var model: Model

            var body: some View {
                Color.orange
                    .frame(width: 40, height: 40)
                    .popover(item: $model.item, arrowEdge: .trailing) { item in
                        item.color
                            .frame(width: 80, height: 40)
                            .padding(12)
                            .background(Color.white)
                            .environment(\.displayScale, 1)
                    }
            }
        }

        let model = Model()
        try withHostWindow(HostView(model: model)) { window in
            #expect(waitForPopover(in: window, present: false) == nil)

            model.item = PopoverItem(id: "first", color: Color(red: 0, green: 0, blue: 1))
            let first = try #require(waitForPopover(in: window))
            try assertPopoverSnapshot(of: first, named: "first")

            model.item = PopoverItem(id: "second", color: Color(red: 0, green: 1, blue: 0))
            let second = try #require(waitForPopover(in: window))
            try assertPopoverSnapshot(of: second, named: "second")

            model.item = nil
            #expect(waitForPopover(in: window, present: false) == nil)
        }
    }

    @Test(arguments: [Edge.top, .bottom, .leading, .trailing])
    func arrowEdgePlacement(edge: Edge) throws {
        let host = Color.clear
            .frame(width: 40, height: 40)
            .popover(isPresented: .constant(true), arrowEdge: edge) {
                Color.blue.frame(width: 80, height: 60)
            }

        try withHostWindow(host) { window in
            let popover = try #require(waitForPopover(in: window))
            switch edge {
            case .top: #expect(popover.frame.midY > window.frame.midY)
            case .bottom: #expect(popover.frame.midY < window.frame.midY)
            case .leading: #expect(popover.frame.midX < window.frame.midX)
            case .trailing: #expect(popover.frame.midX > window.frame.midX)
            }
        }
    }

    @Test
    func attachmentAnchorShiftsPosition() throws {
        func popoverMidX(anchor: PopoverAttachmentAnchor) throws -> CGFloat {
            let host = Color.clear
                .frame(width: 160, height: 40)
                .popover(isPresented: .constant(true), attachmentAnchor: anchor, arrowEdge: .bottom) {
                    Color.blue.frame(width: 60, height: 40)
                }
            var midX: CGFloat = 0
            try withHostWindow(host) { window in
                midX = try #require(waitForPopover(in: window)).frame.midX
            }
            return midX
        }

        let leadingMidX = try popoverMidX(anchor: .point(.leading))
        let trailingMidX = try popoverMidX(anchor: .point(.trailing))
        #expect(trailingMidX > leadingMidX + 80)
    }

    @Test
    func resizesWithDynamicContent() throws {
        struct PopoverBody: View {
            @ObservedObject var model: Model

            var body: some View {
                Color(red: 0, green: 0, blue: 1)
                    .frame(width: model.expanded ? 160 : 80, height: model.expanded ? 100 : 40)
            }
        }

        struct HostView: View {
            @ObservedObject var model: Model

            var body: some View {
                Color.clear
                    .frame(width: 40, height: 40)
                    .popover(isPresented: .constant(true), arrowEdge: .bottom) {
                        PopoverBody(model: model)
                    }
            }
        }

        let model = Model()
        try withHostWindow(HostView(model: model)) { window in
            let popover = try #require(waitForPopover(in: window))
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
            let initialSize = popover.frame.size

            model.expanded = true
            let deadline = Date(timeIntervalSinceNow: 2)
            while Date() < deadline, popover.frame.size.width <= initialSize.width + 60 {
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
            }
            #expect(popover.frame.size.width > initialSize.width + 60)
            #expect(popover.frame.size.height > initialSize.height + 40)
        }
    }
}
#endif
