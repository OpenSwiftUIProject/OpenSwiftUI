//
//  UIKitMenuButton.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 64A26C7A8406856A733B1A7B593971F7 (SwiftUI)

#if os(iOS) || os(visionOS)
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import UIKit

// MARK: - UIKitMenuButton

struct UIKitMenuButton<Label, MenuContent>: PrimitiveView, UnaryView where Label: View, MenuContent: View {
    var action: (() -> Void)?
    var isPopUpButton: Bool
    var flexibleDimensions: Axis.Set
    var label: Label
    var menuContent: MenuContent
    var menuTitleVisibility: Visibility
    var menuIndicatorVisibility: Visibility
    var onPresentationChanged: ((Bool) -> Void)?
    // TODO: Remove once UIKitButton and UIKitButtonStyleModifier are implemented.
    var isOverlayOnly: Bool

    init(
        action: (() -> Void)?,
        isPopUpButton: Bool,
        flexibleDimensions: Axis.Set = [],
        isOverlayOnly: Bool = false,
        menuTitleVisibility: Visibility,
        menuIndicatorVisibility: Visibility,
        onPresentationChanged: ((Bool) -> Void)? = nil,
        @ViewBuilder menuContent: () -> MenuContent,
        @ViewBuilder label: () -> Label
    ) {
        precondition(!(isPopUpButton && action != nil), "Invalid button configuration.")
        self.action = action
        self.isPopUpButton = isPopUpButton
        self.flexibleDimensions = flexibleDimensions
        self.label = label()
        self.menuContent = menuContent()
        self.menuTitleVisibility = menuTitleVisibility
        self.menuIndicatorVisibility = menuIndicatorVisibility
        self.onPresentationChanged = onPresentationChanged
        self.isOverlayOnly = isOverlayOnly
    }

    static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        // TODO: Delegate to UIKitButton, BridgedPopUpButtonProvider/BridgedPopUpButtonPreferenceKey,
        // and TransformItemList when UIKitButton and toolbar menu bridging are implemented.
        let menuList = Attribute(
            PlatformItemListGenerator(
                content: view.value[offset: { .of(&$0.menuContent) }],
                inputs: inputs,
                inputsIncludeGeometry: true
            )
        )
        let labelList = Attribute(
            PlatformItemListGenerator<LabelPlatformItemListFlags, Label>(
                flags: LabelPlatformItemListFlags.self,
                content: view.value[offset: { .of(&$0.label) }],
                inputs: inputs,
                inputsIncludeGeometry: true
            )
        )
        let effectiveButtonStyle = inputs[EffectiveButtonStyleInput.self]
        let child = _GraphValue(
            Child(
                view: view.value,
                labelList: labelList,
                menuList: menuList,
                effectiveButtonStyle: effectiveButtonStyle
            )
        )
        return Representable._makeView(view: child, inputs: inputs)
    }

    private struct Child: Rule {
        @Attribute var view: UIKitMenuButton
        @Attribute var labelList: PlatformItemList
        @Attribute var menuList: PlatformItemList
        var effectiveButtonStyle: AnyButtonStyleType

        var value: Representable {
            Representable(
                action: view.action,
                isPopUpButton: view.isPopUpButton,
                isOverlayOnly: view.isOverlayOnly,
                menuTitleVisibility: view.menuTitleVisibility,
                menuIndicatorVisibility: view.menuIndicatorVisibility,
                onPresentationChanged: view.onPresentationChanged,
                effectiveButtonStyle: effectiveButtonStyle,
                labelItem: labelList.mergedContentItem,
                menuList: menuList
            )
        }
    }

    private struct Representable: UIViewRepresentable {
        var action: (() -> Void)?
        var isPopUpButton: Bool
        var isOverlayOnly: Bool
        var menuTitleVisibility: Visibility
        var menuIndicatorVisibility: Visibility
        var onPresentationChanged: ((Bool) -> Void)?
        var effectiveButtonStyle: AnyButtonStyleType
        var labelItem: PlatformItemList.Item
        var menuList: PlatformItemList

        final class OpenSwiftUIMenuUIButton: UIButton {
            var onPresentationChanged: ((Bool) -> Void)?

            override func contextMenuInteraction(
                _ interaction: UIContextMenuInteraction,
                willDisplayMenuFor configuration: UIContextMenuConfiguration,
                animator: (any UIContextMenuInteractionAnimating)?
            ) {
                super.contextMenuInteraction(interaction, willDisplayMenuFor: configuration, animator: animator)
                onPresentationChanged?(true)
            }

            override func contextMenuInteraction(
                _ interaction: UIContextMenuInteraction,
                willEndFor configuration: UIContextMenuConfiguration,
                animator: (any UIContextMenuInteractionAnimating)?
            ) {
                super.contextMenuInteraction(interaction, willEndFor: configuration, animator: animator)
                onPresentationChanged?(false)
            }
        }

        final class Coordinator: NSObject {
            var primaryAction: (() -> Void)?

            @objc func performPrimaryAction() {
                primaryAction?()
            }
        }

        func makeCoordinator() -> Coordinator {
            Coordinator()
        }

        func makeUIView(context: Context) -> OpenSwiftUIMenuUIButton {
            let button = OpenSwiftUIMenuUIButton(type: .system)
            button.addTarget(
                context.coordinator,
                action: #selector(Coordinator.performPrimaryAction),
                for: .touchUpInside
            )
            configure(button, context: context)
            return button
        }

        func updateUIView(_ button: OpenSwiftUIMenuUIButton, context: Context) {
            configure(button, context: context)
        }

        private func configure(_ button: OpenSwiftUIMenuUIButton, context: Context) {
            let env = context.environment
            context.coordinator.primaryAction = action
            button.onPresentationChanged = onPresentationChanged
            button.isEnabled = env.isEnabled && labelItem.isEnabled
            button.accessibilityLabel = labelItem.label?.string ?? labelItem.text?.string
            button.changesSelectionAsPrimaryAction = isPopUpButton
            button.showsMenuAsPrimaryAction = (action == nil)

            switch env.menuOrder.guts {
            case .automatic:
                button.preferredMenuElementOrder = .automatic
            case .fixed:
                button.preferredMenuElementOrder = .fixed
            case .priority:
                button.preferredMenuElementOrder = .priority
            }

            if isOverlayOnly {
                var config = UIButton.Configuration.plain()
                config.title = nil
                config.image = nil
                config.background.backgroundColor = .clear
                button.configuration = config
            } else {
                var config: UIButton.Configuration = if effectiveButtonStyle.base == BorderedProminentButtonStyle.self {
                    .borderedProminent()
                } else if effectiveButtonStyle.base == BorderedButtonStyle.self {
                    .bordered()
                } else {
                    .plain()
                }
                config.title = labelItem.text?.string
                config.image = labelItem.resolvedMenuItemImage
                if menuIndicatorVisibility == .visible {
                    config.indicator = .popup
                } else if menuIndicatorVisibility == .hidden {
                    config.indicator = .none
                }
                button.configuration = config
            }

            let menuTitle: String = if menuTitleVisibility == .visible {
                labelItem.text?.string ?? ""
            } else {
                ""
            }
            let elements = menuList.uiMenuElements
            let menu = UIMenu(title: menuTitle, children: elements)
            button.menu = menu
            button.contextMenuInteraction?.updateVisibleMenu { existingMenu in
                existingMenu.replacingChildren(elements)
            }
        }
    }
}
#endif
