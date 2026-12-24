//
//  AppKitTextInputSuggestionsBridge.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: C437DE76EB7C91BB3567BE3C321D6CA3 (SwiftUI)

#if os(macOS)
import AppKit
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - AppKitTextInputSuggestionsBridge

class AppKitTextInputSuggestionsBridge {
    var windowBridge: AppKitSuggestionWindowBridge = AppKitSuggestionWindowBridge()
    var monitor: Any?
    var isPresentingSuggestions: Bool = false {
        didSet {
            windowBridge.didChangeIsPresentingSuggestions(from: oldValue, to: isPresentingSuggestions)
        }
    }
    var suggestionsView: BoundInputsView? {
        didSet {
            Update.enqueueAction(reason: nil) { [weak self] in
                self?.windowBridge.updateHostingView()
            }
        }
    }

    init() {}

    var accessibilitySharedFocusElements: [Any]? {
        windowBridge.accessibilitySharedFocusElements()
    }

    func textField(_ textField: any AppKitSuggestionsTextField, willMoveToWindow window: NSWindow?) {
        setUpNotifications(window: window)
        setUpEvents(isEnteringViewHierarchy: window != nil)
        if window == nil {
            windowBridge.dismissWindow()
        }
    }

    private func setUpNotifications(window: NSWindow?) {
        let center = NotificationCenter.default
        func updateObservation(name: NSNotification.Name) {
            if let window {
                _ = center.addObserver(forName: name, object: window, queue: nil) { [weak self] _ in
                    if let textField = self?.windowBridge.textField, self?.isPresentingSuggestions == true {
                        textField.swiftUIDelegate?.textFieldShouldDismissSuggestions(textField)
                    }
                    self?.windowBridge.dismissWindow()
                }
            } else if let oldWindow = windowBridge.textField?.window {
                center.removeObserver(oldWindow, name: name, object: self)
            }
        }
        updateObservation(name: NSWindow.didMoveNotification)
        updateObservation(name: NSWindow.willStartLiveResizeNotification)
        updateObservation(name: NSWindow.didResignMainNotification)
        updateObservation(name: NSWindow.didResignKeyNotification)
    }

    private func setUpEvents(isEnteringViewHierarchy: Bool) {
        guard suggestionsView != nil else {
            return
        }
        if isEnteringViewHierarchy {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
                self?.dismissSuggestionWindow(event: event)
                return event
            }
        } else {
            if let monitor {
                NSEvent.removeMonitor(monitor)
            }
            monitor = nil
        }
    }

    private func dismissSuggestionWindow(event: NSEvent?) {
        guard let textField = windowBridge.textField, isPresentingSuggestions else {
            return
        }
        if let event {
            let point = textField.convert(event.locationInWindow, from: nil)
            guard event.window == textField.window else {
                return
            }
            guard !NSPointInRect(point, textField.bounds) else {
                return
            }
        }
        textField.swiftUIDelegate?.textFieldShouldDismissSuggestions(textField)
    }

    func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        guard let textField = windowBridge.textField, let delegate = textField.swiftUIDelegate else {
            return false
        }
        switch commandSelector {
        case #selector(NSResponder.moveUp(_:)):
            return windowBridge.moveSelection(in: .up)
        case #selector(NSResponder.moveDown(_:)):
            if isPresentingSuggestions {
                return windowBridge.moveSelection(in: .down)
            } else {
                return textField.swiftUIDelegate?.textFieldShouldPresentSuggestions(textField) ?? false
            }
        case #selector(NSResponder.insertNewline(_:)),
             #selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)),
             #selector(NSResponder.insertLineBreak(_:)):
            let committed = windowBridge.commitSuggestion()
            delegate.textFieldDidCommitSelection(textField, allowEnd: committed)
            return committed
        case #selector(NSResponder.cancelOperation(_:)),
             Selector(("cancel:")):
            return delegate.textFieldDidCancel(textField)
        default:
            return false
        }
    }
}
#endif
