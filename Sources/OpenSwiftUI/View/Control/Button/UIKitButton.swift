//
//  UIKitButton.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 64A26C7A8406856A733B1A7B593971F7 (SwiftUI)

#if os(iOS) || os(visionOS)
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import UIKit

// MARK: - View + uikitButtonStyle

extension View {
    func uikitButtonStyle<S>(_ style: S) -> some View where S: ButtonStyle {
        modifier(UIKitButtonStyleModifier(style: style))
    }

    func uikitButtonStyle<S>(_ style: S) -> some View where S: ButtonStyleConvertible {
        modifier(UIKitButtonStyleModifier(style: style.buttonStyleRepresentation))
    }

    func uikitButtonConfiguration(_ configuration: UIButton.Configuration) -> some View {
        modifier(UIKitSystemButtonConfigurationModifier(style: configuration))
    }
}

// MARK: - UIKitButtonConfiguration

struct UIKitButtonConfiguration {
    struct Label: ViewAlias {
        typealias Body = Never
    }

    var role: ButtonRole?
    var action: (() -> Void)?
    var isPopUpButton: Bool
    var flexibleDimensions: Axis.Set
    var menuAttribute: WeakAttribute<PlatformItemList>?
    var menuTitleVisibility: Visibility
    var menuIndicatorVisibility: Visibility
    var bridgedPopUpProvider: WeakAttribute<WeakBox<UIButton>?>?
    var isSelected: Bool
    var onMenuPresentationChanged: ((Bool) -> Void)?

    var label: some View {
        HStack {
            Label()
        }
    }
}

// MARK: - UIKitButton

struct UIKitButton<Label>: View where Label: View {
    var configuration: UIKitButtonConfiguration
    var label: Label

    var body: some View {
        ResolvedUIKitButtonBody(configuration: configuration)
            .viewAlias(UIKitButtonConfiguration.Label.self) {
                label
            }
    }
}

// MARK: - ResolvedUIKitButtonBody

private struct ResolvedUIKitButtonBody: StyleableView {
    var configuration: UIKitButtonConfiguration

    static let defaultStyleModifier = UIKitSystemButtonConfigurationModifier(style: nil)
}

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

    init(
        action: (() -> Void)?,
        isPopUpButton: Bool,
        flexibleDimensions: Axis.Set = [],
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
    }

    static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        let bridgedPopUpProvider = Attribute(BridgedPopUpButtonProvider())
        let menuList = Attribute(
            PlatformItemListGenerator(
                content: view.value[offset: { .of(&$0.menuContent) }],
                inputs: inputs,
                inputsIncludeGeometry: true
            )
        )
        let label = view.value[offset: { .of(&$0.label) }]
        let child = _GraphValue(
            Child(
                menuButton: view.value,
                menu: menuList,
                label: label,
                bridgedPopUpProvider: bridgedPopUpProvider
            )
        )
        var outputs = UIKitButton<Label>._makeView(view: child, inputs: inputs)
        if inputs[ShouldProvideBridgedPopUpButton.self] {
            outputs.preferences.makePreferenceWriter(
                inputs: inputs.preferences,
                key: BridgedPopUpButtonPreferenceKey.self,
                value: bridgedPopUpProvider
            )
        }
        if inputs.base.accepts(.toolbar) {
            let isPopUpButton = view.value[offset: { .of(&$0.isPopUpButton) }]
            let primaryAction = Attribute(Focus(root: view.value, keyPath: \.action))
            let indicatorVisibility = inputs.base.menuIndicatorVisibility
            let menuOrder = inputs.base.menuOrder
            outputs.transformPlatformItemList(
                inputs: inputs,
                transform: Attribute(
                    TransformItemList(
                        menu: menuList,
                        isPopUpButton: isPopUpButton,
                        primaryAction: primaryAction,
                        indicatorVisibility: indicatorVisibility,
                        menuOrder: menuOrder
                    )
                )
            )
        }
        return outputs
    }

    private struct Child: Rule {
        @Attribute var menuButton: UIKitMenuButton
        @Attribute var menu: PlatformItemList
        @Attribute var label: Label
        @Attribute var bridgedPopUpProvider: WeakBox<UIButton>?

        var value: UIKitButton<Label> {
            UIKitButton(
                configuration: UIKitButtonConfiguration(
                    role: nil,
                    action: menuButton.action,
                    isPopUpButton: menuButton.isPopUpButton,
                    flexibleDimensions: menuButton.flexibleDimensions,
                    menuAttribute: WeakAttribute($menu),
                    menuTitleVisibility: menuButton.menuTitleVisibility,
                    menuIndicatorVisibility: menuButton.menuIndicatorVisibility,
                    bridgedPopUpProvider: WeakAttribute($bridgedPopUpProvider),
                    isSelected: false,
                    onMenuPresentationChanged: menuButton.onPresentationChanged
                ),
                label: label
            )
        }
    }

    private struct TransformItemList: Rule {
        @Attribute var menu: PlatformItemList
        @Attribute var isPopUpButton: Bool
        @Attribute var primaryAction: (() -> Void)?
        @Attribute var indicatorVisibility: Visibility
        @Attribute var menuOrder: MenuOrder

        var value: (inout PlatformItemList) -> Void {
            let menu = menu
            let isPopUpButton = isPopUpButton
            let primaryAction = primaryAction
            let indicatorVisibility = indicatorVisibility
            let menuOrder = menuOrder
            return { list in
                var item = PlatformItemList.Item()
                item.children = menu
                item.isPopUpButton = isPopUpButton
                item.systemItem = .menu
                let mergedLabel = list.mergedContentItem
                item.text = mergedLabel.text
                item.label = mergedLabel.label
                item.resolvedImage = mergedLabel.resolvedImage
                item.menuIndicatorVisibility = indicatorVisibility
                item.menuOrder = menuOrder
                if let primaryAction {
                    item.selectionBehavior = PlatformItemList.Item.SelectionBehavior(
                        isMomentary: true,
                        onSelect: primaryAction
                    )
                }
                list = PlatformItemList(items: [item])
            }
        }
    }
}

// MARK: - BridgedPopUpButton

struct ShouldProvideBridgedPopUpButton: ViewInputBoolFlag {}

struct BridgedPopUpButtonPreferenceKey: HostPreferenceKey {
    static let defaultValue: WeakBox<UIButton>? = nil

    static func reduce(value: inout WeakBox<UIButton>?, nextValue: () -> WeakBox<UIButton>?) {
        value = value ?? nextValue()
    }
}

private struct BridgedPopUpButtonProvider: Rule {
    weak var uiButton: UIButton?

    var value: WeakBox<UIButton>? {
        uiButton.map(WeakBox.init)
    }
}

// MARK: - UIKitButtonStyleModifier

struct UIKitButtonStyleModifier<Style>: StyleModifier where Style: ButtonStyle {
    var style: Style

    init(style: Style) {
        self.style = style
    }

    func styleBody(configuration: UIKitButtonConfiguration) -> some View {
        ResolvedBody(style: style, configuration: configuration)
    }

    private struct ResolvedBody: View {
        var style: Style
        var configuration: UIKitButtonConfiguration

        @Environment(\.isEnabled)
        private var isEnabled: Bool

        var body: some View {
            UIKitButtonAdaptor(
                configuration: configuration,
                options: []
            ) {
                ButtonStyleContent(
                    style,
                    role: configuration.role,
                    label: configuration.label
                )
            }
            .viewAlias(ButtonStyleConfiguration.Label.self) {
                configuration.label
            }
            .transformPlatformItemList(ActionPlatformItemListFlags.self) { itemList in
                transform(itemList: &itemList)
            }
        }

        private func transform(itemList: inout PlatformItemList) {
            var item = itemList.mergedContentItem
            if isEnabled, let action = configuration.action {
                item.selectionBehavior = PlatformItemList.Item.SelectionBehavior(
                    isMomentary: true,
                    onSelect: action
                )
            }
            itemList = PlatformItemList(items: [item])
        }
    }
}

// MARK: - UIKitSystemButtonConfigurationModifier

struct UIKitSystemButtonConfigurationModifier: StyleModifier {
    var style: UIButton.Configuration?

    func styleBody(configuration: UIKitButtonConfiguration) -> some View {
        ResolvedPlatformItemContent(
            configuration: configuration,
            style: style
        )
    }

    private struct ResolvedPlatformItemContent: PrimitiveView, UnaryView {
        var configuration: UIKitButtonConfiguration
        var style: UIButton.Configuration?

        static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
            let label = UIKitButtonConfiguration.Label()
            let labelList = Attribute(
                PlatformItemListGenerator<LabelPlatformItemListFlags, UIKitButtonConfiguration.Label>(
                    flags: LabelPlatformItemListFlags.self,
                    content: Attribute(value: label),
                    inputs: inputs,
                    inputsIncludeGeometry: true
                )
            )
            let effectiveButtonStyle = inputs[EffectiveButtonStyleInput.self]
            let adaptor = _GraphValue(
                MakePlatformAdaptor(
                    platformItems: labelList,
                    content: view.value,
                    effectiveButtonStyle: effectiveButtonStyle
                )
            )
            return UIKitButtonAdaptor<PlatformItemContent>._makeView(view: adaptor, inputs: inputs)
        }
    }

    private struct MakePlatformAdaptor: Rule {
        @Attribute var platformItems: PlatformItemList
        @Attribute var content: ResolvedPlatformItemContent
        var effectiveButtonStyle: AnyButtonStyleType

        var value: UIKitButtonAdaptor<PlatformItemContent> {
            let uikitConfiguration: UIButton.Configuration = if let style = content.style {
                style
            } else if effectiveButtonStyle.base == BorderedProminentButtonStyle.self {
                .borderedProminent()
            } else if effectiveButtonStyle.base == BorderedButtonStyle.self {
                .bordered()
            } else {
                .plain()
            }
            return UIKitButtonAdaptor(
                configuration: content.configuration,
                options: []
            ) {
                PlatformItemContent(
                    label: platformItems.mergedContentItem,
                    role: content.configuration.role,
                    uikitConfiguration: uikitConfiguration
                )
            }
        }
    }
}

// MARK: - UIKitButtonDelegate & UIKitButtonBase

@MainActor
protocol UIKitButtonDelegate: AnyObject {
    func menuWillShow(interaction: UIContextMenuInteraction)
    func menuWillDismiss()
}

class UIKitButtonBase: UIButton {
    weak var delegate: (any UIKitButtonDelegate)?

    override func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        willDisplayMenuFor configuration: UIContextMenuConfiguration,
        animator: (any UIContextMenuInteractionAnimating)?
    ) {
        super.contextMenuInteraction(interaction, willDisplayMenuFor: configuration, animator: animator)
        delegate?.menuWillShow(interaction: interaction)
    }

    override func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        willEndFor configuration: UIContextMenuConfiguration,
        animator: (any UIContextMenuInteractionAnimating)?
    ) {
        super.contextMenuInteraction(interaction, willEndFor: configuration, animator: animator)
        delegate?.menuWillDismiss()
    }
}

// MARK: - ButtonContentViewGraph & UIKitButtonContentHost

private struct ButtonContentViewGraph: ViewGraphFeature {}

private final class UIKitButtonContentHost<Content>: _UIHostingView<Content> where Content: View {
    override func appendViewGraphFeatures() {
        super.appendViewGraphFeatures()
        viewGraph.append(feature: ButtonContentViewGraph())
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        nil
    }
}

// MARK: - ViewBasedUIButton

private final class ViewBasedUIButton<Content>: UIKitButtonBase where Content: View {
    var contentHost: _UIHostingView<Content>? {
        didSet {
            oldValue?.removeFromSuperview()
            if let contentHost {
                contentHost.backgroundColor = .clear
                contentHost.isUserInteractionEnabled = false
                addSubview(contentHost)
            }
        }
    }

    var isPressed: Binding<Bool>?

    override var isHighlighted: Bool {
        didSet {
            guard oldValue != isHighlighted, let isPressed else {
                return
            }
            let highlighted = isHighlighted
            onNextMainRunLoop {
                var transaction = Transaction(
                    animation: .coreAnimationDefault(duration: highlighted ? 0 : 0.47)
                )
                transaction.disablesAnimations = false
                withTransaction(transaction) {
                    isPressed.wrappedValue = highlighted
                }
            }
        }
    }

    override var intrinsicContentSize: CGSize {
        contentHost?.intrinsicContentSize ?? super.intrinsicContentSize
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        contentHost?.frame = bounds
    }
}

// MARK: - _UIKitButtonAdaptorContent_Options & UIKitButtonAdaptorContent

private struct _UIKitButtonAdaptorContent_Options: OptionSet {
    let rawValue: Int

    static let isPopUpButton = Self(rawValue: 1 << 0)
}

private protocol UIKitButtonAdaptorContent {
    associatedtype UIButtonType: UIKitButtonBase

    @MainActor
    func makeUIButton(options: _UIKitButtonAdaptorContent_Options) -> UIButtonType

    @MainActor
    func updateUIButton(
        _ button: UIButtonType,
        transaction: Transaction,
        options: _UIKitButtonAdaptorContent_Options,
        menuIndicatorVisibility: Visibility
    )

    @MainActor
    func sizeThatFits(_ proposal: _ProposedSize, uiButton: UIButtonType) -> CGSize?

    @MainActor
    func menuTitle(uiButton: UIButtonType) -> String?

    func isEnabled(in environment: EnvironmentValues) -> Bool
    func accessibilityLabel() -> String?

    @MainActor
    func updateMenuPresentationState(isPresented: Bool)
}

extension UIKitButtonAdaptorContent {
    func sizeThatFits(_ proposal: _ProposedSize, uiButton: UIButtonType) -> CGSize? {
        nil
    }

    func menuTitle(uiButton: UIButtonType) -> String? {
        nil
    }

    func isEnabled(in environment: EnvironmentValues) -> Bool {
        environment.isEnabled
    }

    func accessibilityLabel() -> String? {
        nil
    }

    func updateMenuPresentationState(isPresented: Bool) {}
}

// MARK: - ViewContent

private struct ViewContent<Content>: UIKitButtonAdaptorContent where Content: View {
    var content: Content
    var role: ButtonRole?
    var hoverEffectEnabled: Bool

    func makeUIButton(options: _UIKitButtonAdaptorContent_Options) -> ViewBasedUIButton<Content> {
        let button = ViewBasedUIButton<Content>(type: .custom)
        let host = UIKitButtonContentHost(rootView: content)
        button.contentHost = host
        return button
    }

    func updateUIButton(
        _ button: ViewBasedUIButton<Content>,
        transaction: Transaction,
        options: _UIKitButtonAdaptorContent_Options,
        menuIndicatorVisibility: Visibility
    ) {
        if let host = button.contentHost {
            host.rootView = content
        } else {
            button.contentHost = UIKitButtonContentHost(rootView: content)
        }
    }

    func sizeThatFits(_ proposal: _ProposedSize, uiButton: ViewBasedUIButton<Content>) -> CGSize? {
        uiButton.contentHost?.sizeThatFits(proposal)
    }
}

// MARK: - ButtonStyleContent

private struct ButtonStyleContent<Style, Label>: UIKitButtonAdaptorContent, DynamicProperty where Style: ButtonStyle, Label: View {
    var style: Style
    var role: ButtonRole?
    var label: Label

    @State
    private var isPressed: Bool = false

    @State
    private var isMenuPresented: Bool = false

    init(_ style: Style, role: ButtonRole?, label: Label) {
        self.style = style
        self.role = role
        self.label = label
    }

    var resolvedBody: ResolvedButtonStyleBody<Style> {
        ResolvedButtonStyleBody(
            style: style,
            configuration: ButtonStyleConfiguration(
                isPressed: isPressed || isMenuPresented,
                role: role
            )
        )
    }

    private var base: ViewContent<ResolvedButtonStyleBody<Style>> {
        ViewContent(
            content: resolvedBody,
            role: role,
            hoverEffectEnabled: false
        )
    }

    func makeUIButton(options: _UIKitButtonAdaptorContent_Options) -> ViewBasedUIButton<ResolvedButtonStyleBody<Style>> {
        let button = base.makeUIButton(options: options)
        button.isPressed = $isPressed
        return button
    }

    func updateUIButton(
        _ button: ViewBasedUIButton<ResolvedButtonStyleBody<Style>>,
        transaction: Transaction,
        options: _UIKitButtonAdaptorContent_Options,
        menuIndicatorVisibility: Visibility
    ) {
        button.isPressed = $isPressed
        base.updateUIButton(
            button,
            transaction: transaction,
            options: options,
            menuIndicatorVisibility: menuIndicatorVisibility
        )
    }

    func sizeThatFits(
        _ proposal: _ProposedSize,
        uiButton: ViewBasedUIButton<ResolvedButtonStyleBody<Style>>
    ) -> CGSize? {
        base.sizeThatFits(proposal, uiButton: uiButton)
    }

    func updateMenuPresentationState(isPresented: Bool) {
        isMenuPresented = isPresented
    }
}

// MARK: - PlatformItemContent

private struct PlatformItemContent: UIKitButtonAdaptorContent {
    var label: PlatformItemList.Item
    var role: ButtonRole?
    var uikitConfiguration: UIButton.Configuration

    func makeUIButton(options: _UIKitButtonAdaptorContent_Options) -> UIKitButtonBase {
        UIKitButtonBase(type: .system)
    }

    func updateUIButton(
        _ button: UIKitButtonBase,
        transaction: Transaction,
        options: _UIKitButtonAdaptorContent_Options,
        menuIndicatorVisibility: Visibility
    ) {
        var config = uikitConfiguration
        config.title = label.text?.string
        config.image = label.resolvedMenuItemImage
        if menuIndicatorVisibility == .visible {
            config.indicator = .popup
        } else if menuIndicatorVisibility == .hidden {
            config.indicator = .none
        }
        button.configuration = config
    }

    func menuTitle(uiButton: UIKitButtonBase) -> String? {
        label.text?.string
    }

    func isEnabled(in environment: EnvironmentValues) -> Bool {
        environment.isEnabled && label.isEnabled
    }

    func accessibilityLabel() -> String? {
        label.label?.string ?? label.text?.string
    }
}

// MARK: - UIKitButtonAdaptor

private struct UIKitButtonAdaptor<Content>: UIViewRepresentable where Content: UIKitButtonAdaptorContent {
    @Environment(\.menuOrder)
    private var menuOrder: MenuOrder

    var action: (() -> Void)?
    var flexibleDimensions: Axis.Set
    var menuAttribute: WeakAttribute<PlatformItemList>?
    var menuTitleVisibility: Visibility
    var menuIndicatorVisibility: Visibility
    var bridgedPopUpProvider: WeakAttribute<WeakBox<UIButton>?>?
    var content: Content
    var options: _UIKitButtonAdaptorContent_Options
    var onMenuPresentationChanged: ((Bool) -> Void)?

    init(
        configuration: UIKitButtonConfiguration,
        options: _UIKitButtonAdaptorContent_Options,
        content: () -> Content
    ) {
        self.action = configuration.action
        self.flexibleDimensions = configuration.flexibleDimensions
        self.menuAttribute = configuration.menuAttribute
        self.menuTitleVisibility = configuration.menuTitleVisibility
        self.menuIndicatorVisibility = configuration.menuIndicatorVisibility
        self.bridgedPopUpProvider = configuration.bridgedPopUpProvider
        self.content = content()
        var resolvedOptions = options
        if configuration.isPopUpButton {
            resolvedOptions.insert(.isPopUpButton)
        }
        self.options = resolvedOptions
        self.onMenuPresentationChanged = configuration.onMenuPresentationChanged
    }

    final class Coordinator: PlatformViewCoordinator, UIKitButtonDelegate {
        var action: (() -> Void)?
        var menuAttribute: WeakAttribute<PlatformItemList>?
        var menuTitle: String?
        var onMenuPresentationChanged: ((Bool) -> Void)?
        var updateMenuPresentationState: ((Bool) -> Void)?

        @objc func performPrimaryAction() {
            action?()
        }

        func makeMenu() -> UIMenu? {
            guard let menuList = menuAttribute?.wrappedValue else {
                return nil
            }
            return UIMenu(title: menuTitle ?? "", children: menuList.uiMenuElements)
        }

        func menuWillShow(interaction: UIContextMenuInteraction) {
            updateMenuPresentationState?(true)
            onMenuPresentationChanged?(true)
        }

        func menuWillDismiss() {
            updateMenuPresentationState?(false)
            onMenuPresentationChanged?(false)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> Content.UIButtonType {
        let button = content.makeUIButton(options: options)
        button.delegate = context.coordinator
        button.addTarget(
            context.coordinator,
            action: #selector(Coordinator.performPrimaryAction),
            for: .touchUpInside
        )
        updateUIView(button, context: context)
        return button
    }

    func updateUIView(_ button: Content.UIButtonType, context: Context) {
        let coordinator = context.coordinator
        coordinator.action = action
        coordinator.menuAttribute = menuAttribute
        coordinator.onMenuPresentationChanged = onMenuPresentationChanged
        coordinator.updateMenuPresentationState = content.updateMenuPresentationState

        content.updateUIButton(
            button,
            transaction: context.transaction,
            options: options,
            menuIndicatorVisibility: menuIndicatorVisibility
        )

        button.isEnabled = content.isEnabled(in: context.environment)
        if let accessibilityLabel = content.accessibilityLabel() {
            button.accessibilityLabel = accessibilityLabel
        }
        button.changesSelectionAsPrimaryAction = options.contains(.isPopUpButton)
        button.showsMenuAsPrimaryAction = (action == nil && menuAttribute != nil)

        switch menuOrder.guts {
        case .automatic:
            button.preferredMenuElementOrder = .automatic
        case .fixed:
            button.preferredMenuElementOrder = .fixed
        case .priority:
            button.preferredMenuElementOrder = .priority
        }

        coordinator.menuTitle = if menuTitleVisibility == .visible {
            content.menuTitle(uiButton: button) ?? ""
        } else {
            ""
        }
        if let menu = coordinator.makeMenu() {
            let elements = menu.children
            button.menu = menu
            button.contextMenuInteraction?.updateVisibleMenu { existingMenu in
                existingMenu.replacingChildren(elements)
            }
        } else {
            button.menu = nil
        }

        if let provider = bridgedPopUpProvider?.attribute {
            provider.mutateBody(as: BridgedPopUpButtonProvider.self, invalidating: true) { body in
                body.uiButton = button
            }
        }
    }

    func sizeThatFits(
        _ proposal: ProposedViewSize,
        uiView: Content.UIButtonType,
        context: Context
    ) -> CGSize? {
        content.sizeThatFits(
            _ProposedSize(width: proposal.width, height: proposal.height),
            uiButton: uiView
        )
    }
}
#endif
