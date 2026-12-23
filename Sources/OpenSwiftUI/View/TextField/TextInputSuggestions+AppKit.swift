//
//  TextInputSuggestions+AppKit.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by SwiftUIOutlineListView, ListTableCellView, ContentScrollViewPreferenceKey, and ListHasStackBehavior)
//  ID: 8A5B0712A9CA3E8EA68524393480542F (SwiftUI)

#if os(macOS)
import AppKit
import COpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - AppKitSuggestionWindowBridge

class AppKitSuggestionWindowBridge: NSHostingViewDelegate {
    private var window: NSWindow?
    private var windowDelegate = NonPopoverBlockingWindowDelegate()
    private var hostingView: NSHostingView<WindowRoot>?
    weak var textField: (any AppKitSuggestionsTextField)?
    private weak var scrollView: NSScrollView?

    init() {}

    func presentWindow() {
        setUpIdealSize()
        guard let textField,
              let suggestionsWindow = makeWindowIfNeeded(),
              let parentWindow = textField.window else {
            return
        }
        parentWindow.addChildWindow(suggestionsWindow, ordered: .above, shareKey: true)
    }

    func dismissWindow() {
        guard let window, let textField else {
            return
        }
        hostingView?.viewGraph.sizeThatFitsObservers.removeAll()
        window.orderOut(nil)
        textField.window?.removeChildWindow(window)
        self.window = nil
    }

    func didChangeIsPresentingSuggestions(from oldValue: Bool, to newValue: Bool) {
        if oldValue && !newValue {
            dismissWindow()
        } else if !oldValue && newValue {
            presentWindow()
        }
    }

    private func makeWindowIfNeeded() -> NSWindow? {
        if let window {
            return window
        }
        guard let textField, let host = makeHostIfNeeded() else {
            return nil
        }
        let newWindow = SwiftUISuggestionsWindow(
            contentRect: .zero,
            styleMask: [],
            backing: .buffered,
            defer: false
        )
        newWindow.isReleasedWhenClosed = false
        newWindow.delegate = windowDelegate
        newWindow.setFrame(
            windowFrame(presentingView: textField, idealHeight: host.bounds.height),
            display: true
        )
        newWindow.contentView = host
        newWindow.isOpaque = false
        newWindow.hasShadow = true
        newWindow.backgroundColor = .clear
        self.window = newWindow
        return newWindow
    }

    func updateHostingView() {
        guard let host = makeHostIfNeeded() else {
            return
        }
        if let textField {
            host.rootView = WindowRoot(
                suggestionsView: textField.suggestionsBridge.suggestionsView,
                maxHeight: maxHeight(presentingView: textField)
            )
            if host.window == nil {
                host.render(interval: 0, updateDisplayList: true, targetTimestamp: nil)
            }
        }
    }

    private func makeHostIfNeeded() -> NSHostingView<WindowRoot>? {
        if let hostingView {
            return hostingView
        }
        guard let textField, let suggestionsView = textField.suggestionsBridge.suggestionsView else {
            return nil
        }
        let host = NSHostingView(
            rootView: WindowRoot(
                suggestionsView: suggestionsView,
                maxHeight: maxHeight(presentingView: textField)
            )
        )
        host.delegate = self
        // TODO: host.updateRequiredBridges(), makeRootDelegateIfNecessary, addPreference(ContentScrollViewPreferenceKey.self)
        self.hostingView = host
        updateIdealSize()
        return host
    }

    func setUpIdealSize() {
        guard let host = hostingView, let textField else {
            return
        }
        updateIdealSize()
        host.viewGraph.sizeThatFitsObservers.addObserver(
            for: _ProposedSize(width: textField.bounds.width, height: nil)
        ) { [weak self] _, newSize in
            self?.updateSize(to: newSize)
        }
    }

    func updateIdealSize() {
        guard let host = hostingView, let textField else {
            return
        }
        Update.ensure {
            let size = host.viewGraph.sizeThatFits(
                _ProposedSize(width: textField.bounds.width, height: nil)
            )
            host.frame = CGRect(origin: .zero, size: size)
            host.render(interval: 0, updateDisplayList: true, targetTimestamp: nil)
        }
    }

    func updateSize(to size: CGSize) {
        guard let host = hostingView, let textField else {
            return
        }
        let frame = windowFrame(presentingView: textField, idealHeight: size.height)
        host.frame = CGRect(origin: .zero, size: frame.size)
        window?.setFrame(frame, display: true)
    }

    private func maxHeight(presentingView: NSTextField) -> CGFloat? {
        guard let window = presentingView.window, let screen = window.screen else {
            return nil
        }
        let viewRect = presentingView.convert(presentingView.bounds, to: nil)
        let availableBelow = (window.frame.minY + viewRect.minY) - screen.visibleFrame.minY - 1.0
        return min(availableBelow, window.frame.height)
    }

    private func windowFrame(presentingView: NSTextField, idealHeight: CGFloat) -> CGRect {
        guard let window = presentingView.window else {
            return .zero
        }
        let anchor = presentingView.suggestionsMenuAnchorRect
        let originInWindow = presentingView.convert(anchor.origin, to: nil)
        let width = max(anchor.width, 200.0) + 14.0
        let x = originInWindow.x - 7.0
        let y = originInWindow.y - idealHeight - anchor.height - 3.0
        return window.convertToScreen(CGRect(x: x, y: y, width: width, height: idealHeight))
    }

    func commitSuggestion() -> Bool {
        guard let outlineView = scrollView?.documentView as? NSOutlineView,
              outlineView.selectedRow != -1 else {
            return false
        }
        // TODO: Cast to SwiftUIOutlineListView and ListTableCellView and invoke selectionBehavior.onSelect
        return false
    }

    func moveSelection(in direction: MoveCommandDirection) -> Bool {
        guard let outlineView = scrollView?.documentView as? NSOutlineView,
              let index = selectionIndex(in: direction, tableView: outlineView) else {
            return false
        }
        outlineView.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false)
        if index == 0 {
            outlineView.scrollToBeginningOfDocument(nil)
        } else if index + 1 == outlineView.numberOfRows {
            outlineView.scrollToEndOfDocument(nil)
        } else {
            outlineView.scrollRowToVisible(index)
        }
        return true
    }

    private func selectionIndex(
        in direction: MoveCommandDirection,
        tableView: NSOutlineView
    ) -> Int? {
        let currentIndex: Int? = tableView.selectedRow == -1 ? nil : tableView.selectedRow
        let nextIndex: Int? = switch direction {
        case .up:
            if let currentIndex {
                previousSelectableIndex(from: currentIndex, tableView: tableView)
            } else {
                nil
            }
        case .down:
            nextSelectableIndex(from: currentIndex, tableView: tableView)
        default:
            nil
        }
        guard let nextIndex, (0 ..< tableView.numberOfRows).contains(nextIndex) else {
            return nil
        }
        return nextIndex
    }

    private func previousSelectableIndex(
        from index: Int,
        tableView: NSOutlineView
    ) -> Int? {
        let numberOfRows = tableView.numberOfRows
        var row = index - 1
        while (0 ..< numberOfRows).contains(row) {
            // TODO: Cast item as ListOutlineItem
            if let item = tableView.item(atRow: row),
               tableView.delegate?.outlineView?(tableView, shouldSelectItem: item) == true {
                return row
            }
            row -= 1
        }
        return nil
    }

    private func nextSelectableIndex(
        from index: Int?,
        tableView: NSOutlineView
    ) -> Int? {
        let numberOfRows = tableView.numberOfRows
        var row = index.map { $0 + 1 } ?? 0
        while (0 ..< numberOfRows).contains(row) {
            // TODO: Cast item as ListOutlineItem
            if let item = tableView.item(atRow: row),
               tableView.delegate?.outlineView?(tableView, shouldSelectItem: item) == true {
                return row
            }
            row += 1
        }
        return nil
    }

    func hostingView<V>(_ hostingView: NSHostingView<V>, didMoveTo window: NSWindow?) where V: View {
        onNextMainRunLoop { [weak window, weak scrollView] in
            window?.makeFirstResponder(scrollView?.documentView)
        }
    }

    func hostingView<V>(
        _ hostingView: NSHostingView<V>,
        willUpdate environment: inout EnvironmentValues
    ) where V: View {
        if let textField {
            environment.controlSize = ControlSize(textField.controlSize)
        }
    }

    func hostingView<V>(
        _ hostingView: NSHostingView<V>,
        didUpdate environment: EnvironmentValues
    ) where V: View {
        _openSwiftUIEmptyStub()
    }

    func hostingView<V>(
        _ hostingView: NSHostingView<V>,
        didChangePreferences preferences: PreferenceValues
    ) where V: View {
        // TODO: ContentScrollViewPreferenceKey -> scrollView
        _openSwiftUIEmptyStub()
    }

    func accessibilitySharedFocusElements() -> [Any]? {
        // TODO: Cast documentView to SwiftUIOutlineListView
        guard let outlineView = scrollView?.documentView as? NSOutlineView else {
            return nil
        }
        return [outlineView]
    }
}

// MARK: - NonPopoverBlockingWindowDelegate

private class NonPopoverBlockingWindowDelegate: NSObject, NSWindowDelegate {
    @objc(_window:shouldCloseForClosingParentPopoverWindowWithTransientContext:)
    func _window(
        _ window: NSWindow,
        shouldCloseForClosingParentPopoverWindowWithTransientContext transientContext: Bool
    ) -> Bool {
        true
    }
}

// MARK: - SwiftUISuggestionsWindow

private class SwiftUISuggestionsWindow: NSWindow {
    override var shadowOptions: NSWindowShadowOptions {
        .menu
    }

    override func _cornerMask() -> NSImage? {
        let image = NSImage(size: NSSize(width: 17.0, height: 17.0), flipped: false) { _ in
            NSColor.black.setFill()
            NSBezierPath(
                roundedRect: NSRect(x: 0.0, y: 0.0, width: 17.0, height: 17.0),
                xRadius: 8.0,
                yRadius: 8.0
            ).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: 8.0, left: 8.0, bottom: 8.0, right: 8.0)
        return image
    }

    override init(
        contentRect: NSRect,
        styleMask style: NSWindow.StyleMask,
        backing backingStoreType: NSWindow.BackingStoreType,
        defer flag: Bool
    ) {
        super.init(
            contentRect: contentRect,
            styleMask: style,
            backing: backingStoreType,
            defer: flag
        )
    }
}

// MARK: - WindowRoot

private struct WindowRoot: View {
    var suggestionsView: BoundInputsView?
    var maxHeight: CGFloat?
    @Environment(\.suggestionMetrics) private var metrics

    var body: some View {
        content
            .fixedSize(horizontal: false, vertical: true)
            // TODO: ListHasStackBehaviorModifier
            .frame(maxHeight: maxHeight ?? .infinity)
            .background(Material.menu)
            .environment(\.windowAppearsFocused, true)
            .environment(\.windowAppearsActive, true)
            .environment(\.appearsActive, true)
            .font(metrics.font)
    }

    @ViewBuilder
    private var content: some View {
        if let suggestionsView {
            suggestionsView
        } else {
            SearchFieldConfiguration.Suggestions()
        }
    }
}

// MARK: - SuggestionMetrics

private struct SuggestionMetrics {
    var controlSize: ControlSize

    var font: Font {
        switch controlSize {
        case .mini:
            .caption
        case .small:
            .subheadline
        case .regular, .large, .extraLarge:
            .body
        }
    }
}

extension EnvironmentValues {
    fileprivate var suggestionMetrics: SuggestionMetrics {
        SuggestionMetrics(controlSize: controlSize)
    }
}

// MARK: - NSTextField + suggestionsMenuAnchorRect

extension NSTextField {
    var suggestionsMenuAnchorRect: CGRect {
        if isBordered || isBezeled || (drawsBackground && alignment == .natural) {
            return bounds
        }
        guard let cell = cell as? NSTextFieldCell else {
            return bounds
        }
        let size = cell.cellSize(forBounds: bounds)
        switch (alignment, userInterfaceLayoutDirection) {
        case (.center, _):
            return size.centeredIn(bounds)
        case (.right, _), (.natural, .rightToLeft):
            return CGRect(
                x: bounds.maxX - size.width,
                y: bounds.minY,
                width: size.width,
                height: size.height
            )
        default:
            return CGRect(
                x: bounds.minX,
                y: bounds.minY,
                width: size.width,
                height: size.height
            )
        }
    }
}
#endif
