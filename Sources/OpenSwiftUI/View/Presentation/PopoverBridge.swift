//
//  PopoverBridge.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 31958D1D9A94A79548627007D605EFF6 (SwiftUI)

#if os(macOS)

import AppKit
import COpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - PopoverBridge

final class PopoverBridge<RootView>: NSObject, NSPopoverDelegate, NSHostingViewDelegate where RootView: View {
    weak var host: NSHostingView<RootView>?

    private var runningPopovers: [RunningPopover] = []

    private var lastPresentations: [PopoverPresentation] = []

    private var pendingPresentations: PreferenceValues.Value<[PopoverPresentation]>?

    private var seed: VersionSeed = .empty

    private var currentEnvironment = EnvironmentValues()

    struct RunningPopover {
        let popover: NSPopover
        let presentation: PopoverPresentation
    }

    var isShownForTesting: Bool {
        runningPopovers.contains { $0.popover.isShown }
    }

    var presentedPopoverForTesting: NSPopover? {
        runningPopovers.first?.popover
    }

    func addPreferences(to viewGraph: ViewGraph) {
        viewGraph.addPreference(PopoverPresentation.Key.self)
    }

    func updateEnvironment(_ environment: EnvironmentValues) {
        currentEnvironment = environment
        currentEnvironment.presentationKind = .popover
    }

    private func runningPopover(for id: ViewIdentity) -> RunningPopover? {
        runningPopovers.first { $0.presentation.viewID == id }
    }

    private func runningPopover<V>(for host: NSHostingView<V>) -> RunningPopover? where V: View {
        runningPopovers.first { $0.popover.contentViewController?.view === host }
    }

    private func updatePopover(popover: NSPopover, presentation: PopoverPresentation) {
        let controller: NSHostingController<ModifiedContent<AnyView, PopoverRootModifier>>
        if let existing = popover.contentViewController as? NSHostingController<ModifiedContent<AnyView, PopoverRootModifier>> {
            existing.rootView = presentation.content.modifier(PopoverRootModifier())
            controller = existing
        } else {
            controller = NSHostingController(
                rootView: presentation.content.modifier(PopoverRootModifier())
            )
            controller.host.sceneBridgingOptions = []
            Update.ensure {
                controller.host.viewGraph.addPreference(InteractiveDismissDisabledKey.self)
            }
            controller.host.delegate = self
            popover.contentViewController = controller
        }

        let popoverHost = controller.host
        var environment = presentation.environment
        environment.presentationKind = .popover
        popoverHost.inheritedEnvironment = environment

        let contentSize = popover.effectiveContentSize(for: popoverHost)
        if popover.contentSize == .zero, isLinkedOnOrAfter(.v7) {
            popover._setSafeAreaContentSize(contentSize)
        } else {
            popover.contentSize = contentSize
        }
        if isLinkedOnOrAfter(.v7) {
            popoverHost.setFrameSize(popover.contentSize)
        }

        let preferredEdge = NSRectEdge(presentation.arrowEdges) ?? .minY
        let rect = relativePosition(for: presentation.targetAnchor)
        popover.show(relativeTo: rect, of: host!, preferredEdge: preferredEdge)

        let proposal = _ProposedSize(popover.contentSize)
        popoverHost.viewGraph.sizeThatFitsObservers.addObserver(for: proposal) { [weak popover] _, newSize in
            Update.enqueueAction(reason: nil) {
                popover?.contentSize = newSize
            }
        }

        Update.ensure {
            let isDisabled = popoverHost.preferenceValue(InteractiveDismissDisabledKey.self)
            popover.behavior = isDisabled == true ? .applicationDefined : .transient
        }
    }

    func preferencesDidChange(_ preferences: PreferenceValues) {
        let presentations = preferences[PopoverPresentation.Key.self]
        guard !seed.matches(presentations.seed) else {
            return
        }
        if let window = host!.window, window.isVisible {
            updatePresentations(presentations)
        } else {
            pendingPresentations = presentations
        }
    }

    func hostHierarchyDidChange() {
        updatePendingPresentations()
    }

    func hostWindowDidChangeVisibility() {
        hostHierarchyDidChange()
    }

    private func updatePresentations(_ presentations: PreferenceValues.Value<[PopoverPresentation]>) {
        var newRunningPopovers: [RunningPopover] = []
        var activeIDs: Set<AnyHashable> = []

        for presentation in presentations.value {
            activeIDs.insert(AnyHashable(presentation.viewID))
            if let running = runningPopover(for: presentation.viewID) {
                updatePopover(popover: running.popover, presentation: presentation)
                newRunningPopovers.append(running)
            } else {
                let popover = NSPopover()
                if isLinkedOnOrAfter(.v7) {
                    popover.hasFullSizeContent = true
                }
                popover.behavior = .transient
                popover.delegate = self
                popover.animates = currentEnvironment[PopoverAnimationEnabledKey.self]
                updatePopover(popover: popover, presentation: presentation)
                newRunningPopovers.append(RunningPopover(popover: popover, presentation: presentation))
            }
        }

        for running in runningPopovers {
            if !activeIDs.contains(AnyHashable(running.presentation.viewID)) {
                running.popover.close()
            }
        }

        runningPopovers = newRunningPopovers
        lastPresentations = presentations.value
        seed = presentations.seed
    }

    private func updatePendingPresentations() {
        guard let pending = pendingPresentations,
              let window = host!.window,
              window.isVisible
        else {
            return
        }
        updatePresentations(pending)
        pendingPresentations = nil
    }

    func relativePosition(for anchor: Anchor<CGRect?>) -> CGRect {
        let rect = anchor.convert(to: host!.viewGraph.transform)
        guard var rect else {
            return host!.bounds
        }
        if rect.isEmpty {
            rect.size = CGSize(width: 1, height: 1)
        }
        return rect
    }

    // MARK: - NSPopoverDelegate

    func popoverWillClose(_ notification: Notification) {
        guard let closingPopover = notification.object as? NSPopover,
              let running = runningPopovers.first(where: { $0.popover === closingPopover })
        else {
            return
        }
        running.presentation.onDismiss()
    }

    func popoverShouldDetach(_ popover: NSPopover) -> Bool {
        runningPopovers.first { $0.popover === popover }?.presentation.isDetachable ?? false
    }

    // MARK: - Testing

    func renderForTest(interval: Double) {
        for running in runningPopovers {
            guard let controller = running.popover.contentViewController
                as? NSHostingController<ModifiedContent<AnyView, PopoverRootModifier>>
            else {
                continue
            }
            controller.host._renderForTest(interval: interval)
        }
    }

    // MARK: - NSHostingViewDelegate

    func hostingView<V>(_ hostingView: NSHostingView<V>, didMoveTo window: NSWindow?) where V: View {
        if hostingView.window?.contentView === hostingView {
            hostingView.viewGraph.addPreference(PreferredColorSchemeKey.self)
        } else if window == nil {
            hostingView.viewGraph.removePreference(PreferredColorSchemeKey.self)
        }
    }

    func hostingView<V>(_ hostingView: NSHostingView<V>, willUpdate environment: inout EnvironmentValues) where V: View {
        guard let colorScheme = hostingView.colorScheme else {
            return
        }
        var appearanceEnvironment = environment
        appearanceEnvironment.colorScheme = colorScheme
        let appearance = NSAppearance.appearance(from: appearanceEnvironment, allowsVibrantBlending: nil)
        hostingView.window?.appearance = appearance
        runningPopover(for: hostingView)?.popover.appearance = appearance
        environment.colorScheme = colorScheme
    }

    func hostingView<V>(_ hostingView: NSHostingView<V>, didUpdate environment: EnvironmentValues) where V: View {
        _openSwiftUIEmptyStub()
    }

    func hostingView<V>(_ hostingView: NSHostingView<V>, didChangePreferences preferences: PreferenceValues) where V: View {
        _ = preferences[PreferredColorSchemeKey.self].value.map {
            hostingView.colorScheme = $0
        }
        if let running = runningPopover(for: hostingView) {
            let isDisabled = preferences[InteractiveDismissDisabledKey.self].value
            running.popover.behavior = isDisabled == true ? .applicationDefined : .transient
        }
    }
}

// MARK: - NSPopover + effectiveContentSize

extension NSPopover {
    fileprivate func effectiveContentSize<V>(for host: NSHostingView<V>) -> CGSize where V: View {
        if contentSize == .zero {
            var size = host.intrinsicContentSize
            if size.width == NSView.noIntrinsicMetric {
                size.width = 250
            }
            if size.height == NSView.noIntrinsicMetric {
                size.height = 250
            }
            return size
        } else {
            return host.sizeThatFits(_ProposedSize(contentSize))
        }
    }
}

// MARK: - NSRectEdge + Edge.Set

extension NSRectEdge {
    init?(_ edges: Edge.Set?) {
        for edge in Edge.allCases where edges?.contains(edge) == true {
            switch edge {
            case .top:
                self = .minY
            case .leading:
                self = .minX
            case .bottom:
                self = .maxY
            case .trailing:
                self = .maxX
            }
            return
        }
        return nil
    }
}

// MARK: - PopoverAnimationEnabledKey

private struct PopoverAnimationEnabledKey: EnvironmentKey {
    static let defaultValue = true
}

// MARK: - PopoverRootModifier

private struct PopoverRootModifier: ViewModifier {
    func body(content: Content) -> some View {
        // TODO: content.input(NavigationBarControlledNavigation.self)
        content
    }
}

#endif
