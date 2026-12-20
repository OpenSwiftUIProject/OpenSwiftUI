//
//  TooltipBridge_Mac.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 06DD32CA69710B07D414DF6983633DC9 (SwiftUI)

#if os(macOS)

import AppKit
import COpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - TooltipBridge

final class TooltipBridge<Content>: NSObject where Content: View {
    weak var host: NSHostingView<Content>?

    // MARK: - TooltipBridge.DynamicTooltipManager

    class DynamicTooltipManager: NSViewDynamicToolTipManager {
        weak var bridge: TooltipBridge<Content>?
        var lastKnownRect: CGRect?
        var isAborting: Bool = false
        var isHitTesting: Bool = false

        init(bridge: TooltipBridge<Content>) {
            self.bridge = bridge
            super.init(view: bridge.host!)
            setWantsExpansionToolTips(false)
        }

        override func abortToolTip() {
            isAborting = true
            defer { isAborting = false }
            super.abortToolTip()
        }

        private func responder(at point: CGPoint) -> TooltipResponder? {
            isHitTesting = true
            defer { isHitTesting = false }
            guard let bridge else {
                return nil
            }
            return bridge.responder(at: view.convert(point, to: nil))
        }

        override func dynamicToolTipRect(at point: CGPoint) -> CGRect {
            if isAborting {
                if let lastKnownRect, lastKnownRect.contains(point) {
                    return lastKnownRect
                } else {
                    return .null
                }
            }
            guard !isHitTesting else {
                Log.internalError("    Tooltip rect was requested while looking up tooltips.     This will be a no-op.")
                return super.dynamicToolTipRect(at: point)
            }
            guard let responder = responder(at: point), responder.text != nil else {
                return .null
            }
            var transform = responder.transform
            transform.appendPosition(responder.position)
            var rect = CGRect(origin: .zero, size: responder.size)
            rect.convert(to: .global, transform: transform)
            if _SemanticFeature_v3.isEnabled {
                rect.origin.y = (view.window?.frame.height ?? 0) - rect.origin.y
            }
            if _SemanticFeature_v3.isEnabled {
                rect.origin.y -= rect.size.height
            }
            let result = view.convert(rect, from: nil)
            lastKnownRect = result
            return result
        }

        override func dynamicToolTipString(
            at point: CGPoint,
            trackingRect: UnsafeMutablePointer<CGRect>
        ) -> String? {
            guard !isHitTesting else {
                Log.internalError("    Tooltip string was requested while looking up tooltips.     This will be a no-op.")
                return super.dynamicToolTipString(at: point, trackingRect: trackingRect)
            }
            guard let responder = responder(at: point), let text = responder.text else {
                return nil
            }
            if trackingRect != .null {
                var transform = responder.transform
                transform.appendPosition(responder.position)
                var rect = CGRect(origin: .zero, size: responder.size)
                rect.convert(to: .global, transform: transform)
                if _SemanticFeature_v3.isEnabled {
                    rect.origin.y = (view.window?.frame.height ?? 0) - rect.origin.y
                }
                if _SemanticFeature_v3.isEnabled {
                    rect.origin.y -= rect.size.height
                }
                trackingRect.pointee = view.convert(rect, from: nil)
            }
            return text
        }
    }

    var dynamicTooltipManager: DynamicTooltipManager?

    // MARK: - TooltipBridge.PointerRegionTooltipManager

    final class PointerRegionTooltipManager: NSObject, NSViewToolTipOwner {
        var tooltips: [NSView.ToolTipTag: String] = [:]

        subscript(_ tag: NSView.ToolTipTag) -> String? {
            get { tooltips[tag] }
            set { tooltips[tag] = newValue }
        }

        func view(
            _ view: NSView,
            stringForToolTip tag: NSView.ToolTipTag,
            point: NSPoint,
            userData data: UnsafeMutableRawPointer?
        ) -> String {
            self[tag] ?? ""
        }
    }

    lazy var pointerRegionTooltipManager = PointerRegionTooltipManager()

    var lastHasTooltip: PreferenceValues.Value<Bool> = .init(value: false, seed: .empty)

    func addPreferences(to viewGraph: ViewGraph) {
        viewGraph.addPreference(HasTooltipKey.self)
    }

    func preferencesDidChange(_ preferences: PreferenceValues) {
        updateState(hasTooltip: preferences[HasTooltipKey.self])
    }

    private func updateState(hasTooltip: PreferenceValues.Value<Bool>) {
        guard !hasTooltip.seed.matches(lastHasTooltip.seed) else {
            return
        }
        defer {
            lastHasTooltip = hasTooltip
        }
        guard Semantics.ResponderBasedTooltips.isEnabled else {
            return
        }
        if hasTooltip.value, dynamicTooltipManager == nil {
            dynamicTooltipManager = DynamicTooltipManager(bridge: self)
        } else if !hasTooltip.value, let dynamicTooltipManager {
            dynamicTooltipManager.abortToolTip()
            self.dynamicTooltipManager = nil
        }
    }

    private func responder(at point: CGPoint) -> TooltipResponder? {
        guard let responder = host!.responderNode as? ViewResponder else {
            return nil
        }
        let hit = Update.ensure {
            var globalPoint = point
            if _SemanticFeature_v3.isEnabled {
                globalPoint.y = (host!.window?.frame.height ?? 0) - globalPoint.y
            }
            return responder.hitTest(
                globalPoint: globalPoint,
                radius: 0,
                options: .allowDisabledViews
            )
        }
        return hit?.firstAncestor(ofType: TooltipResponder.self)
    }
}

#endif
