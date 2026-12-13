//
//  ContextMenuBridge_PhoneTV.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 7C8EEEBFF35173C2F62E3D95822F9814 (SwiftUI)

#if os(iOS) || os(visionOS)
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import UIKit

// MARK: - ContextMenuBridge

final class ContextMenuBridge<Content>: NSObject, UIContextMenuInteractionDelegate where Content: View {
    weak var host: _UIHostingView<Content>?
    var interaction: UIContextMenuInteraction?
    private var menuOrder: MenuOrder = .automatic
    private var hasContextMenuSeed: VersionSeed = .empty
    private var menuOrderSeed: VersionSeed = .empty
    private var inspectorBridgeToken: UncheckedSendable<NSObject>?
    // TODO: visionOS ContextMenuPresentation tracking (lastPresentationValues / presentationSeed)
    private var presentedMenu: ActiveContextMenu = .init(id: .invalid, isPortaled: false) {
        didSet {
            guard oldValue != presentedMenu else {
                return
            }
            host!.invalidateProperties(.environment)
        }
    }

    override init() {
        super.init()
    }

    deinit {
        if let inspectorBridgeToken {
            NotificationCenter.default.removeObserver(inspectorBridgeToken.value)
        }
    }

    func update(environment: inout EnvironmentValues) {
        environment.activeContextMenu = presentedMenu
    }

    func preferencesDidChange(_ preferences: PreferenceValues) {
        guard type(of: host!).createsUIInteractions else {
            return
        }
        let hasContextMenu = preferences[HasContextMenuKey.self]
        let menuOrder = preferences[MenuOrderPreferenceKey.self]
        guard !hasContextMenu.seed.matches(hasContextMenuSeed)
            || !menuOrder.seed.matches(menuOrderSeed) else {
            return
        }
        defer {
            hasContextMenuSeed = hasContextMenu.seed
            menuOrderSeed = menuOrder.seed
        }
        if let interaction {
            if !hasContextMenu.value {
                interaction.dismissMenu()
                host!.removeInteraction(interaction)
                self.interaction = nil
            }
        } else if hasContextMenu.value {
            let interaction = UIContextMenuInteraction(delegate: self)
            host!.addInteraction(interaction)
            self.interaction = interaction
        }
        self.menuOrder = menuOrder.value
    }

    func outermostConfiguration() -> UIContextMenuConfiguration? {
        guard let responder = outermostContextMenuResponder else {
            return nil
        }
        return menuConfigurationFromResponder(responder)
    }

    var outermostContextMenuResponder: ContextMenuResponder? {
        var result: ContextMenuResponder?
        host!.responderNode?.visit { node in
            guard let responder = node as? ContextMenuResponder else {
                return .next
            }
            result = responder
            return .cancel
        }
        return result
    }

    private func menuConfigurationFromResponder(_ responder: ContextMenuResponder) -> UIContextMenuConfiguration? {
        let items = responder.items
        guard !items.items.isEmpty else {
            return nil
        }
        let configuration = UIContextMenuConfiguration(
            identifier: ContextMenuIdentity(responder),
            previewProvider: responder.previewProvider
        ) { _ in
            UIMenu(title: "", children: items.uiMenuElements)
        }
        configuration.preferredMenuElementOrder = switch menuOrder.guts {
        case .automatic: .automatic
        case .fixed: .fixed
        case .priority: .priority
        }
        return configuration
    }

    private func contextMenuResponder(at point: CGPoint) -> ContextMenuResponder? {
        let globalPoint = host!.convert(point, to: nil)
        guard let responder = host!.responderNode as? ViewResponder,
              let hit = responder.hitTest(globalPoint: globalPoint, radius: 0) else {
            return nil
        }
        return hit.firstAncestor(ofType: ContextMenuResponder.self)
    }

    func addPreferences(to viewGraph: ViewGraph) {
        guard type(of: host!).createsUIInteractions else {
            return
        }
        viewGraph.addPreference(HasContextMenuKey.self)
        viewGraph.addPreference(MenuOrderPreferenceKey.self)
    }

    func hostRemovedFromWindow() {
        guard let interaction else {
            return
        }
        UIView.performWithoutAnimation {
            interaction.dismissMenu()
        }
    }

    private func setupNotifications() {
        let token = NotificationCenter.default.addObserver(
            forName: SheetInspectorBridgeNotifications.willPresent,
            object: nil,
            queue: nil
        ) { [weak interaction] _ in
            interaction?.dismissMenu()
        }
        inspectorBridgeToken = UncheckedSendable(token as! NSObject)
    }

    // MARK: - ContextMenuBridge: UIContextMenuInteractionDelegate

    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        configurationForMenuAtLocation location: CGPoint
    ) -> UIContextMenuConfiguration? {
        guard let responder = contextMenuResponder(at: location) else {
            presentedMenu = ActiveContextMenu(id: .invalid, isPortaled: false)
            return nil
        }
        return menuConfigurationFromResponder(responder)
    }

    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        previewForHighlightingMenuWithConfiguration configuration: UIContextMenuConfiguration
    ) -> UITargetedPreview? {
        guard let identity = configuration.identifier as? ContextMenuIdentity else {
            return nil
        }
        if interaction.menuAppearance != .compact {
            let responder = identity.base
            let id = responder.id
            let isPortaled = Semantics.PortaledLiftPreviews.isEnabled && responder.canPortal
            presentedMenu = ActiveContextMenu(id: id, isPortaled: isPortaled)
        }
        return identity.preview(host: host!, options: .allowSnapshotFallback)
    }

    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        previewForDismissingMenuWithConfiguration configuration: UIContextMenuConfiguration
    ) -> UITargetedPreview? {
        guard host!.window != nil,
              let identity = configuration.identifier as? ContextMenuIdentity else {
            return nil
        }
        return identity.preview(host: host!, options: [.preferScrollViewSuperview, .allowSnapshotFallback])
    }

    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        willPerformPreviewActionForMenuWith configuration: UIContextMenuConfiguration,
        animator: any UIContextMenuInteractionCommitAnimating
    ) {
        guard let identity = configuration.identifier as? ContextMenuIdentity,
              let previewAction = identity.base.previewAction,
              let attribute = previewAction.attribute else {
            return
        }
        let action = Graph.withoutUpdate {
            Update.dispatchImmediately(reason: nil) { attribute.value }
        }
        switch action {
        case let .closure(closure):
            animator.preferredCommitStyle = .dismiss
            animator.addAnimations {
                Update.ensure { closure() }
            }
        case let .destination(isPresented):
            animator.preferredCommitStyle = .pop
            animator.addAnimations {
                isPresented.wrappedValue = true
            }
        case nil:
            break
        }
    }

    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        willDisplayMenuFor configuration: UIContextMenuConfiguration,
        animator: (any UIContextMenuInteractionAnimating)?
    ) {
        let startTrackingUpdates = {
            let identity = configuration.identifier as! ContextMenuIdentity
            identity.base.startTrackingUpdates(interaction: interaction)
        }
        if let animator {
            animator.addCompletion {
                Update.enqueueAction(reason: nil) { startTrackingUpdates() }
            }
        } else {
            Update.enqueueAction(reason: nil, startTrackingUpdates)
        }
        setupNotifications()
    }

    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        willEndFor configuration: UIContextMenuConfiguration,
        animator: (any UIContextMenuInteractionAnimating)?
    ) {
        let identity = configuration.identifier as! ContextMenuIdentity
        identity.base.stopTrackingUpdates()
        if let animator {
            animator.addCompletion { [weak self] in
                self?.presentedMenu = ActiveContextMenu(id: .invalid, isPortaled: false)
            }
        } else {
            presentedMenu = ActiveContextMenu(id: .invalid, isPortaled: false)
        }
    }
}

// MARK: - ContextMenuIdentity

class ContextMenuIdentity: NSObject, NSCopying {
    fileprivate var base: ContextMenuResponder
    var sourceIndexPath: IndexPath?

    required init(_ base: ContextMenuResponder) {
        self.base = base
        super.init()
    }

    func preview(
        host: UIView,
        options: UIViewSnapshotResponder.PortalPreviewTargetOptions
    ) -> UITargetedPreview? {
        let id = base.id
        let parameters = UIPreviewParameters()
        parameters.backgroundColor = .clear
        if let contentPath = base.contentPath {
            parameters.visiblePath = UIBezierPath(contentPath)
        }
        return base.portalTargetedPreview(
            kind: .contextMenu,
            id: id,
            host: host,
            parameters: parameters,
            options: options
        )
    }

    func copy(with zone: NSZone? = nil) -> Any {
        type(of: self).init(base)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? Self else {
            return false
        }
        return other.base === base
    }

    override var hash: Int {
        var hasher = Hasher()
        hasher.combine(ObjectIdentifier(base))
        return hasher.finalize()
    }

    override var description: String {
        "<ContextMenuIdentity: \(base)>"
    }
}

// MARK: - ProvidesContextMenuInteraction

struct ProvidesContextMenuInteraction: ViewInputBoolFlag {}

// MARK: - PresentingContextMenuKey

private struct PresentingContextMenuKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

extension EnvironmentValues {
    var presentingContextMenu: Bool {
        get { self[PresentingContextMenuKey.self] }
        set { self[PresentingContextMenuKey.self] = newValue }
    }
}

// MARK: - SheetInspectorBridgeNotifications

// TODO: Move next to the sheet inspector bridge once it is implemented.
enum SheetInspectorBridgeNotifications {
    static let willPresent = Notification.Name("InspectorBridgewillPresent")
}
#endif
