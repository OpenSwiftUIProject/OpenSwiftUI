//
//  EditMenuBridge.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 67CCACB7ACB13516CD56570351433F1E (SwiftUI)

#if os(iOS) || os(visionOS)

import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import UIKit

// MARK: - EditMenuBridge

@MainActor
final class EditMenuBridge<Content>: NSObject, @preconcurrency UIEditMenuInteractionDelegate where Content: View {
    weak var host: _UIHostingView<Content>?
    // TODO: weak var listCell: ListCollectionViewCell?
    var interaction: UIEditMenuInteraction?
    var editMenuPresentationSeed: VersionSeed = .empty
    var lastEditMenuPresentation: EditMenuPresentation?

    private var presentedMenu: ActiveEditMenu? {
        didSet {
            if presentedMenu != oldValue {
                host!.invalidateProperties(.environment)
            }
        }
    }

    func addPreferences(to viewGraph: ViewGraph) {
        viewGraph.addPreference(EditMenuPresentation.Key.self)
        viewGraph.addPreference(HasEditMenuKey.self)
    }

    func update(environment: inout EnvironmentValues) {
        environment.activeEditMenu = presentedMenu
    }

    func transformDidChange() {
        if presentedMenu != nil {
            interaction?.updateVisibleMenuPosition(animated: true)
        }
    }

    func preferencesDidChange(_ preferences: PreferenceValues) {
        let presentation = preferences[EditMenuPresentation.Key.self]
        guard !presentation.seed.matches(editMenuPresentationSeed) else {
            return
        }
        defer {
            editMenuPresentationSeed = presentation.seed
        }
        let host = host!
        if !type(of: host).createsUIInteractions {
            if case .edit = presentation.value?.kind {
                // TODO: Forward HasEditMenuKey interaction setup to listCell once ListCollectionViewCell is available.
                _ = preferences[HasEditMenuKey.self].value
                return
            }
        }
        if let value = presentation.value, value.isPresented.wrappedValue {
            presentMenu(value)
        } else {
            interaction?.dismissMenu()
            if let interaction {
                host.removeInteraction(interaction)
                self.interaction = nil
            }
        }
    }

    private func presentMenu(_ presentation: EditMenuPresentation) {
        let interaction: UIEditMenuInteraction
        if let existing = self.interaction {
            interaction = existing
        } else {
            interaction = UIEditMenuInteraction(delegate: self)
            host!.addInteraction(interaction)
            self.interaction = interaction
        }
        let transform = Graph.withoutUpdate {
            host!.viewGraph.transform
        }
        guard let rect = presentation.anchor.convert(to: transform) else {
            return
        }
        let text = attributedString(from: presentation, in: rect)
        if var current = presentedMenu {
            current.rect = rect
            current.text = text
            presentedMenu = current
            interaction.reloadVisibleMenu()
            return
        }
        presentedMenu = ActiveEditMenu(
            id: presentation.id,
            rect: rect,
            text: text,
            kind: presentation.kind
        )
        switch presentation.kind {
        case .textSelection:
            lastEditMenuPresentation = presentation
            let sourcePoint = CGPoint(
                x: rect.origin.x + rect.width * 0.5,
                y: rect.origin.y + rect.height * 0.5
            )
            let config = UIEditMenuConfiguration(
                identifier: presentedMenu!.id,
                sourcePoint: sourcePoint
            )
            interaction.presentEditMenu(with: config)
        case .edit:
            // TODO: Locate EditMenuResponder at sourcePoint and present via UIKitEditMenuConfiguration.
            _openSwiftUIUnimplementedWarning()
        }
    }

    private func attributedString(
        from presentation: EditMenuPresentation,
        in rect: CGRect
    ) -> NSAttributedString? {
        switch presentation.kind {
        case let .textSelection(text):
            let context = ResolvableStringResolutionContext(
                environment: host!.viewGraph.environment
            )
            return text.resolvedContent(in: context)?.scaled(by: text.drawingScale(size: rect.size))
        case .edit:
            return nil
        }
    }

    func hostRemovedFromWindow() {
        UIView.performWithoutAnimation {
            interaction?.dismissMenu()
        }
    }

    private func share() {
        guard let presentedMenu, let text = presentedMenu.text else {
            return
        }
        let controller = UIActivityViewController(
            activityItems: [text],
            applicationActivities: nil
        )
        controller.excludedActivityTypes = [.sharePlay]
        if let popover = controller.popoverPresentationController {
            popover.sourceView = host
            popover.sourceRect = presentedMenu.rect
        }
        host!.viewController?.present(controller, animated: true, completion: nil)
    }

    private func lookup() {
        guard let presentedMenu, let text = presentedMenu.text else {
            return
        }
        let controller = UIReferenceLibraryViewController(term: text.string)
        if let popover = controller.popoverPresentationController {
            popover.sourceView = host
            popover.sourceRect = presentedMenu.rect
        }
        host!.viewController?.present(controller, animated: true, completion: nil)
    }

    // MARK: - UIEditMenuInteractionDelegate

    func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        targetRectFor configuration: UIEditMenuConfiguration
    ) -> CGRect {
        guard let presentedMenu else {
            preconditionFailure("The edit menu was triggered without an active selection.")
        }
        return presentedMenu.rect
    }

    func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        menuFor configuration: UIEditMenuConfiguration,
        suggestedActions: [UIMenuElement]
    ) -> UIMenu? {
        guard let presentedMenu else {
            return nil
        }
        var actions: [UIMenuElement] = []
        // TODO: Handle UIKitEditMenuConfiguration with EditMenuResponder.
        switch presentedMenu.kind {
        case .textSelection:
            let attributedString = presentedMenu.text ?? NSAttributedString()
            let copyTitle = Text.System.uiCopy.resolveString(in: host!.viewGraph.environment)
            actions.append(
                UIAction(title: copyTitle) { _ in
                    UIPasteboard.general.setObjects([attributedString])
                }
            )
            if host!.viewController != nil {
                let shareTitle = Text.System.shareEllipses.resolveString(in: host!.viewGraph.environment)
                actions.append(
                    UIAction(title: shareTitle) { [weak self] _ in
                        self?.share()
                    }
                )
                if UIReferenceLibraryViewController.dictionaryHasDefinition(forTerm: attributedString.string) {
                    let lookUpTitle = Text.System.uiLookUp.resolveString(in: host!.viewGraph.environment)
                    actions.append(
                        UIAction(title: lookUpTitle) { [weak self] _ in
                            self?.lookup()
                        }
                    )
                }
            }
        case .edit:
            break
        }
        return UIMenu(children: actions)
    }

    func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        willPresentMenuFor configuration: UIEditMenuConfiguration,
        animator: any UIEditMenuInteractionAnimating
    ) {
        // TODO: Handle UIKitEditMenuConfiguration responder presentation state.
        Update.enqueueAction(reason: nil) {
            self.lastEditMenuPresentation?.isPresented.wrappedValue = true
        }
    }

    func editMenuInteraction(
        _ interaction: UIEditMenuInteraction,
        willDismissMenuFor configuration: UIEditMenuConfiguration,
        animator: any UIEditMenuInteractionAnimating
    ) {
        // TODO: Handle UIKitEditMenuConfiguration responder presentation state.
        Update.enqueueAction(reason: nil) {
            self.lastEditMenuPresentation?.isPresented.wrappedValue = false
            self.lastEditMenuPresentation = nil
        }
        presentedMenu = nil
    }
}

#endif
