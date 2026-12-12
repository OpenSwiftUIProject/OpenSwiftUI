//
//  AppKitMenu.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: B009553D24276A7CF3705E0B5CB0ED32 (SwiftUI)

#if os(macOS)
import AppKit
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - AppKitMenuConfiguration

struct AppKitMenuConfiguration {
    enum Style: Equatable {
        case normal
        case borderless
        case textured
        case accessoryBar
        case accessoryBarAction
        case form
    }

    enum Mode: Equatable {
        case popUp(selection: [Int])
        case pullDown
    }

    var style: Style
    var mode: Mode
    var showsMenuIndicator: Bool
    var onMenuPresentationChanged: ((Bool) -> Void)?
    var isFixedWidth: Bool

    init(
        style: Style,
        mode: Mode = .pullDown,
        showsMenuIndicator: Bool,
        onMenuPresentationChanged: ((Bool) -> Void)? = nil,
        isFixedWidth: Bool = false
    ) {
        self.style = style
        self.mode = mode
        self.showsMenuIndicator = showsMenuIndicator
        self.onMenuPresentationChanged = onMenuPresentationChanged
        self.isFixedWidth = isFixedWidth
    }

    fileprivate func applying(_ buttonStyle: AnyButtonStyleType) -> AppKitMenuConfiguration {
        var resolvedStyle = style
        let resolvedFixedWidth: Bool
        if buttonStyle.base == PlainButtonStyle.self {
            resolvedStyle = .borderless
            resolvedFixedWidth = false
        } else if buttonStyle.base == BorderlessButtonStyle.self {
            resolvedStyle = .borderless
            resolvedFixedWidth = true
        } else if buttonStyle.base == AccessoryBarButtonStyle.self {
            resolvedStyle = .accessoryBar
            resolvedFixedWidth = true
        } else {
            resolvedFixedWidth = (resolvedStyle == .accessoryBar)
        }
        return AppKitMenuConfiguration(
            style: resolvedStyle,
            mode: mode,
            showsMenuIndicator: showsMenuIndicator,
            onMenuPresentationChanged: onMenuPresentationChanged,
            isFixedWidth: resolvedFixedWidth
        )
    }

    fileprivate var usesLazyMenuContent: Bool {
        if case .pullDown = mode {
            true
        } else {
            false
        }
    }
}

// MARK: - AppKitMenu

struct AppKitMenu<Label, MenuContent>: View where Label: View, MenuContent: View {
    private var core: AppKitMenuCore<Label, MenuContent>

    init(
        style: AppKitMenuConfiguration.Style,
        showsMenuIndicator: Bool,
        onMenuPresentationChanged: ((Bool) -> Void)? = nil,
        @ViewBuilder menuContent: () -> MenuContent,
        @ViewBuilder label: () -> Label
    ) {
        let configuration = AppKitMenuConfiguration(
            style: style,
            mode: .pullDown,
            showsMenuIndicator: showsMenuIndicator,
            onMenuPresentationChanged: onMenuPresentationChanged
        )
        self.core = AppKitMenuCore(
            configuration: configuration,
            menuContent: menuContent(),
            label: label()
        )
    }

    var body: some View {
        core
    }
}

// MARK: - AppKitMenuPicker

struct AppKitMenuPicker<Label, MenuContent>: View where Label: View, MenuContent: View {
    private var core: AppKitMenuCore<Label, MenuContent>

    init(
        style: AppKitMenuConfiguration.Style,
        selection: [Int],
        showsMenuIndicator: Bool,
        @ViewBuilder menuContent: () -> MenuContent,
        @ViewBuilder label: () -> Label
    ) {
        let configuration = AppKitMenuConfiguration(
            style: style,
            mode: .popUp(selection: selection),
            showsMenuIndicator: showsMenuIndicator,
            onMenuPresentationChanged: nil
        )
        self.core = AppKitMenuCore(
            configuration: configuration,
            menuContent: menuContent(),
            label: label()
        )
    }

    var body: some View {
        core
    }
}

// MARK: - ResolvedMenuContent

private enum ResolvedMenuContent {
    case eager(PlatformItemList)
    case lazy(WeakAttribute<PlatformItemList>)

    var itemList: PlatformItemList? {
        switch self {
        case let .eager(list):
            list
        case let .lazy(attribute):
            attribute.value
        }
    }
}

// MARK: - AppKitMenuCore

private struct AppKitMenuCore<Label, MenuContent>: PrimitiveView, UnaryView where Label: View, MenuContent: View {
    var configuration: AppKitMenuConfiguration
    var menuContent: MenuContent
    var label: Label

    static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        let configuration = view.value[offset: { .of(&$0.configuration) }]
        let menuContent = view.value[offset: { .of(&$0.menuContent) }]
        let label = view.value[offset: { .of(&$0.label) }]
        let menu = Attribute(
            PlatformItemListGenerator(
                content: menuContent,
                inputs: inputs,
                inputsIncludeGeometry: true
            )
        )
        let effectiveButtonStyle = inputs[EffectiveButtonStyleInput.self]
        let child = _GraphValue(
            Child(
                configuration: configuration,
                menu: menu,
                label: label,
                effectiveButtonStyle: effectiveButtonStyle
            )
        )
        return AppKitPopUpAdaptor<Label>._makeView(view: child, inputs: inputs)
    }

    private struct Child: Rule {
        @Attribute var configuration: AppKitMenuConfiguration
        @Attribute var menu: PlatformItemList
        @Attribute var label: Label
        var effectiveButtonStyle: AnyButtonStyleType

        var value: AppKitPopUpAdaptor<Label> {
            let resolvedConfig = configuration.applying(effectiveButtonStyle)
            let content: ResolvedMenuContent = if resolvedConfig.usesLazyMenuContent {
                .lazy(WeakAttribute($menu))
            } else {
                .eager(menu)
            }
            return AppKitPopUpAdaptor(
                configuration: resolvedConfig,
                menuContent: content,
                label: label
            )
        }
    }
}

// MARK: - AppKitPopUpAdaptor

private struct AppKitPopUpAdaptor<Label>: View where Label: View {
    @Environment(\.menuIndicatorProminenceReduced)
    private var reducedProminence: Bool

    var configuration: AppKitMenuConfiguration
    var menuContent: ResolvedMenuContent
    var label: Label

    var body: some View {
        PlatformItemListReader(flags: LabelPlatformItemListFlags.self) { labelList in
            PlatformView(
                labelItem: labelList.mergedContentItem,
                menuContent: menuContent,
                configuration: configuration
            )
        } source: {
            label
        }
    }

    struct PlatformView: NSViewRepresentable {
        @Environment(\.tintColor)
        private var tint: Color?

        var labelItem: PlatformItemList.Item
        var menuContent: ResolvedMenuContent
        var configuration: AppKitMenuConfiguration

        @Environment(\.layoutDirection)
        private var layoutDirection: LayoutDirection

        @Environment(\.allowsWindowActivationEvents)
        private var acceptsFirstMouse: Bool?

        final class OpenSwiftUIPopUpButton: NSPopUpButton, AcceptsFirstMouseCustomizing {
            var customAcceptsFirstMouse: Bool?

            override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
                customAcceptsFirstMouse ?? super.acceptsFirstMouse(for: event)
            }
        }

        final class Coordinator: PlatformViewCoordinator, NSMenuDelegate {
            var platformView: PlatformView
            weak var popUpButton: OpenSwiftUIPopUpButton?
            var isMenuOpen: Bool = false

            init(platformView: PlatformView) {
                self.platformView = platformView
                super.init()
            }

            func updateMenu(_ menu: NSMenu) {
                guard let itemList = platformView.menuContent.itemList else {
                    return
                }
                itemList.update(menu, in: platformView.configuration.mode)
            }

            func menuNeedsUpdate(_ menu: NSMenu) {
                if !isMenuOpen {
                    updateMenu(menu)
                }
            }

            func menuWillOpen(_ menu: NSMenu) {
                updateMenu(menu)
                isMenuOpen = true
                platformView.configuration.onMenuPresentationChanged?(true)
            }

            func menuDidClose(_ menu: NSMenu) {
                isMenuOpen = false
                platformView.configuration.onMenuPresentationChanged?(false)
            }
        }

        func makeCoordinator() -> Coordinator {
            Coordinator(platformView: self)
        }

        func makeNSView(context: Context) -> OpenSwiftUIPopUpButton {
            let pullsDown: Bool = if case .pullDown = configuration.mode { true } else { false }
            let button = OpenSwiftUIPopUpButton(frame: .zero, pullsDown: pullsDown)
            if let cell = button.cell as? NSPopUpButtonCell {
                cell.usesItemFromMenu = !pullsDown
            }
            let menu = OpenSwiftUIMenu(title: labelItem.text?.string ?? "")
            menu.autoenablesItems = false
            menu.delegate = context.coordinator
            button.menu = menu
            context.coordinator.popUpButton = button
            configure(button, context: context)
            return button
        }

        func updateNSView(_ button: OpenSwiftUIPopUpButton, context: Context) {
            context.coordinator.platformView = self
            context.coordinator.popUpButton = button
            configure(button, context: context)
        }

        private func configure(_ button: OpenSwiftUIPopUpButton, context: Context) {
            let env = context.environment
            button.customAcceptsFirstMouse = acceptsFirstMouse

            let isBordered: Bool
            let bezelStyle: NSButton.BezelStyle
            switch configuration.style {
            case .normal:
                isBordered = true
                bezelStyle = .push
            case .borderless:
                isBordered = false
                bezelStyle = .push
            case .textured:
                isBordered = true
                bezelStyle = .toolbar
            case .accessoryBar:
                isBordered = true
                bezelStyle = .accessoryBar
            case .accessoryBarAction:
                isBordered = true
                bezelStyle = .accessoryBarAction
            case .form:
                isBordered = false
                bezelStyle = .push
            }
            if button.isBordered != isBordered {
                button.isBordered = isBordered
            }
            if isBordered && button.bezelStyle != bezelStyle {
                button.bezelStyle = bezelStyle
            }

            let controlSize: NSControl.ControlSize = env.controlSize == .extraLarge
                ? .large
                : NSControl.ControlSize(env.controlSize)
            if button.controlSize != controlSize {
                button.controlSize = controlSize
            }
            button.font = NSFont.systemFont(ofSize: NSFont.systemFontSize(for: controlSize))
            button.isEnabled = env.isEnabled && labelItem.isEnabled

            if let cell = button.cell as? NSPopUpButtonCell {
                let arrowPosition: NSPopUpButton.ArrowPosition = if !configuration.showsMenuIndicator {
                    .noArrow
                } else if configuration.style == .accessoryBar || configuration.style == .accessoryBarAction {
                    .arrowAtBottom
                } else {
                    .arrowAtCenter
                }
                if cell.arrowPosition != arrowPosition {
                    cell.arrowPosition = arrowPosition
                }
                if case .pullDown = configuration.mode {
                    let updatedLabelItem = labelItem.update(cell.menuItem as? OpenSwiftUIMenuItem)
                    cell.menuItem = updatedLabelItem
                    let hasText = !(labelItem.text?.string.isEmpty ?? true)
                    let hasImage = updatedLabelItem.image != nil
                    if hasImage && hasText {
                        cell.imagePosition = layoutDirection == .rightToLeft ? .imageRight : .imageLeft
                        button.imageHugsTitle = true
                    } else if hasImage {
                        cell.imagePosition = .imageOnly
                    } else {
                        cell.imagePosition = .noImage
                    }
                }
            }

            if let menu = button.menu, !context.coordinator.isMenuOpen {
                context.coordinator.updateMenu(menu)
            }
            button.setAccessibilityLabel(labelItem.label?.string ?? (labelItem.text?.string ?? ""))
        }
    }
}
#endif
