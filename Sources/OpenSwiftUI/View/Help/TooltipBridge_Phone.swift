//
//  TooltipBridge_Phone.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 945550F380DB3185861973897A6504D6 (SwiftUI)

#if os(iOS) || os(visionOS)

@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import UIKit

// MARK: - TooltipBridge

final class TooltipBridge<Content>: NSObject, UIToolTipInteractionDelegate where Content: View {
    weak var host: _UIHostingView<Content>?
    var hasTooltipSeed: VersionSeed = .empty
    var tooltipInteraction: UIToolTipInteraction?

    override init() {
        super.init()
    }

    func addPreferences(to viewGraph: ViewGraph) {
        viewGraph.addPreference(HasTooltipKey.self)
    }

    func preferencesDidChange(_ preferences: PreferenceValues) {
        updateState(hasTooltip: preferences[HasTooltipKey.self])
    }

    private func updateState(hasTooltip: PreferenceValues.Value<Bool>) {
        guard !hasTooltip.seed.matches(hasTooltipSeed) else {
            return
        }
        defer {
            hasTooltipSeed = hasTooltip.seed
        }
        if let host, tooltipInteraction == nil, hasTooltip.value {
            let interaction = UIToolTipInteraction()
            interaction.delegate = self
            host.addInteraction(interaction)
            tooltipInteraction = interaction
        } else if let interaction = tooltipInteraction, !hasTooltip.value {
            host?.removeInteraction(interaction)
            tooltipInteraction = nil
        }
    }

    private func responder(at point: CGPoint) -> TooltipResponder? {
        guard let responder = host?.responderNode as? ViewResponder else {
            return nil
        }
        let hit = Update.ensure {
            responder.hitTest(
                globalPoint: point,
                radius: 0,
                options: .allowDisabledViews
            )
        }
        return hit?.firstAncestor(ofType: TooltipResponder.self)
    }

    // MARK: - UIToolTipInteractionDelegate

    func toolTipInteraction(
        _ interaction: UIToolTipInteraction,
        configurationAt point: CGPoint
    ) -> UIToolTipConfiguration? {
        guard let host else {
            return nil
        }
        guard let responder = responder(at: host.convert(point, to: nil)),
              let text = responder.text
        else {
            return nil
        }
        var transform = responder.transform
        transform.appendPosition(responder.position)
        var rect = CGRect(origin: .zero, size: responder.size)
        rect.convert(to: .global, transform: transform)
        return UIToolTipConfiguration(
            toolTip: text,
            in: host.convert(rect, from: nil)
        )
    }
}

#endif
