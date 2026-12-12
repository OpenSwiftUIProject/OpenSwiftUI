//
//  AppKitMenu.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: B009553D24276A7CF3705E0B5CB0ED32 (SwiftUI)

#if os(macOS)
import AppKit
import COpenSwiftUI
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

    fileprivate var sizingBehavior: NSPopUpButtonSizingBehavior {
        if style == .form {
            return .fitToSelectedItem
        }
        guard isLinkedOnOrAfter(.v2), case .popUp = mode else {
            return .fitToSelectedItem
        }
        return style == .borderless ? .fitToSelectedItem : .fitToLargestItem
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

    func changedValue() -> (value: PlatformItemList, changed: Bool) {
        switch self {
        case let .eager(list):
            (list, true)
        case let .lazy(attribute):
            Update.ensure {
                attribute.changedValue() ?? (PlatformItemList(), false)
            }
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
            // TODO: .modifier(ToolbarLabelModifier(labelItem: labelList.mergedContentItem).requiring(.toolbar))
            .modifier(
                StaticIf(in: .table) {
                    _FixedSizeLayout(horizontal: false, vertical: true)
                } else: {
                    _FixedSizeLayout(horizontal: configuration.isFixedWidth, vertical: true)
                }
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

        final class OpenSwiftUIPopupButtonCell: NSPopUpButtonCell {
            override func synchronizeTitleAndSelectedItem() {}

            override func accessibilityActionNames() -> [NSAccessibility.Action] {
                [.press]
            }
        }

        final class OpenSwiftUIPopupButton: NSPopUpButton, AcceptsFirstMouseCustomizing {
            var customAcceptsFirstMouse: Bool?

            override class var cellClass: AnyClass? {
                get { OpenSwiftUIPopupButtonCell.self }
                set { _openSwiftUIEmptyStub() }
            }

            override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
                if ResponderBasedHitTesting.isEnabled {
                    customAcceptsFirstMouse ?? super.acceptsFirstMouse(for: event)
                } else {
                    effectiveAcceptsFirstMouse ?? super.acceptsFirstMouse(for: event)
                }
            }
        }

        final class Coordinator: PlatformViewCoordinator, NSMenuDelegate, NSPopUpButtonCellDelegate {
            final class PickerOptionTarget: NSObject {
                var target: AnyObject
                var action: Selector
                var performedSelectionAction = false

                init(target: AnyObject, action: Selector) {
                    self.target = target
                    self.action = action
                    super.init()
                }

                func performSelectionAction(_ sender: NSMenuItem) {
                    _ = target.perform(action, with: sender)
                    performedSelectionAction = true
                }

                @objc func menuAction(_ sender: NSMenuItem) {
                    if !performedSelectionAction {
                        _ = target.perform(action, with: sender)
                    }
                    performedSelectionAction = false
                }
            }

            var platformView: PlatformView
            weak var popUpButton: NSPopUpButton?
            var preferenceBridge: PreferenceBridge?
            var menuIsClosingAfterSelection = false
            var unhighlightPreviousItem: (() -> Void)?

            init(platformView: PlatformView) {
                self.platformView = platformView
                super.init()
            }

            deinit {
                NotificationCenter.default.removeObserver(self)
            }

            func popUpButtonCell(_ cell: NSPopUpButtonCell?, willShow menu: NSMenu?) {
                if case .lazy = platformView.menuContent, let menu {
                    updateMenu(menu, resolvedMenu: platformView.menuContent)
                }
            }

            func updateMenu(_ menu: NSMenu, resolvedMenu: ResolvedMenuContent) {
                let (itemList, changed) = resolvedMenu.changedValue()
                guard changed || menu.numberOfItems == 0 else {
                    return
                }
                itemList.update(menu, in: platformView.configuration.mode)
                if case .popUp = platformView.configuration.mode {
                    for item in menu.items {
                        applyPickerOptionUpdates(item)
                    }
                    updateSelectedItem()
                }
            }

            private func applyPickerOptionUpdates(_ item: NSMenuItem) {
                guard let menuItem = item as? OpenSwiftUIMenuItem,
                      menuItem.isPickerOption,
                      let target = menuItem.target,
                      let action = menuItem.action else {
                    return
                }
                if let existingTarget = menuItem.representedObject as? PickerOptionTarget {
                    if existingTarget !== target {
                        existingTarget.target = target
                        existingTarget.action = action
                    }
                } else {
                    let pickerTarget = PickerOptionTarget(target: target, action: action)
                    menuItem.target = pickerTarget
                    menuItem.action = #selector(PickerOptionTarget.menuAction(_:))
                    menuItem.representedObject = pickerTarget
                }
            }

            @objc func menuDidSelect(_ notification: Notification) {
                guard case .popUp = platformView.configuration.mode,
                      let item = notification.userInfo?["MenuItem"] as? OpenSwiftUIMenuItem,
                      item.isPickerOption,
                      let pickerTarget = item.representedObject as? PickerOptionTarget else {
                    return
                }
                menuIsClosingAfterSelection = true
                pickerTarget.performSelectionAction(item)
                if let viewGraph = preferenceBridge?.viewGraph {
                    Update.enqueueAction(reason: nil) {
                        viewGraph.flushTransactions()
                    }
                }
            }

            func updateSelectedItem() {
                guard case let .popUp(selection) = platformView.configuration.mode,
                      !menuIsClosingAfterSelection,
                      let cell = popUpButton?.cell as? NSPopUpButtonCell else {
                    return
                }
                let index = selection.first ?? -1
                if selection.count <= 1 {
                    cell.selectItem(at: index)
                }
            }

            func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {
                unhighlightPreviousItem?()
                unhighlightPreviousItem = nil
                if let menuItem = item as? OpenSwiftUIMenuItem,
                   let onHover = menuItem.onHover {
                    onHover(true)
                    unhighlightPreviousItem = {
                        onHover(false)
                    }
                }
            }

            func menuWillOpen(_ menu: NSMenu) {
                if let onMenuPresentationChanged = platformView.configuration.onMenuPresentationChanged {
                    Update.dispatchImmediately(reason: nil) {
                        onMenuPresentationChanged(true)
                    }
                }
            }

            func menuDidClose(_ menu: NSMenu) {
                unhighlightPreviousItem?()
                unhighlightPreviousItem = nil
                if menuIsClosingAfterSelection {
                    menuIsClosingAfterSelection = false
                    updateMenu(menu, resolvedMenu: platformView.menuContent)
                }
                if let onMenuPresentationChanged = platformView.configuration.onMenuPresentationChanged {
                    Update.dispatchImmediately(reason: nil) {
                        onMenuPresentationChanged(false)
                    }
                }
            }
        }

        func makeCoordinator() -> Coordinator {
            Coordinator(platformView: self)
        }

        func makeNSView(context: Context) -> OpenSwiftUIPopupButton {
            let pullsDown: Bool = if case .pullDown = configuration.mode { true } else { false }
            let button = OpenSwiftUIPopupButton(frame: .zero, pullsDown: pullsDown)
            button.menu = OpenSwiftUIMenu()
            button.autoresizingMask = [.width]
            button.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            if let cell = button.cell as? NSPopUpButtonCell {
                cell.delegate = context.coordinator
                cell.usesItemFromMenu = false
                // TODO: Check EffectiveFormStyleKey for GroupedFormStyle and set:
                // cell.matchMenuItemImageSizeToPopUp = true
                // cell.imageScaling = .scaleNone
                cell.accessibilitySwiftUIDefaultActionStoredBlock = { [weak button] in
                    button?.accessibilityPerformPress() ?? false
                }
            }
            context.coordinator.popUpButton = button
            return button
        }

        func updateNSView(_ button: OpenSwiftUIPopupButton, context: Context) {
            let cell = button.cell as! NSPopUpButtonCell
            context.coordinator.platformView = self
            context.coordinator.preferenceBridge = context.values.preferenceBridge
            button.updateFontForControlSize(in: context.environment)

            let menu = button.menu!
            if menu.delegate !== context.coordinator {
                menu.delegate = context.coordinator
                NotificationCenter.default.addObserver(
                    context.coordinator,
                    selector: #selector(Coordinator.menuDidSelect(_:)),
                    name: NSMenu.didSendActionNotification,
                    object: menu
                )
            }
            menu.autoenablesItems = false
            button.sizingBehavior = configuration.sizingBehavior

            let nsLayoutDirection: NSUserInterfaceLayoutDirection = layoutDirection == .rightToLeft
                ? .rightToLeft
                : .leftToRight
            if button.userInterfaceLayoutDirection != nsLayoutDirection ||
               cell.userInterfaceLayoutDirection != nsLayoutDirection {
                button.userInterfaceLayoutDirection = nsLayoutDirection
                cell.userInterfaceLayoutDirection = nsLayoutDirection
            }

            let tintColor: NSColor? = if tint != .accentColor, let tint {
                NSColor(tint)
            } else {
                nil
            }
            switch configuration.style {
            case .borderless:
                button.contentTintColor = tintColor
            case .normal:
                if let tintColor {
                    button.appearance = button.superview?.effectiveAppearance.appearanceByApplyingTintColor(tintColor)
                } else {
                    button.appearance = nil
                }
            default:
                break
            }

            let reducedProminence = context.environment.menuIndicatorProminenceReduced
            let bezelStyle: NSButton.BezelStyle = switch configuration.style {
            case .normal:
                reducedProminence ? .toolbar : .push
            case .borderless, .form:
                .push
            case .textured:
                .toolbar
            case .accessoryBar:
                .accessoryBar
            case .accessoryBarAction:
                .accessoryBarAction
            }
            if button.bezelStyle != bezelStyle {
                button.bezelStyle = bezelStyle
            }

            let isBordered = configuration.style != .borderless
            if button.isBordered != isBordered {
                button.isBordered = isBordered
            }

            let showsBorderOnlyWhileMouseInside = configuration.style == .accessoryBar
            if button.showsBorderOnlyWhileMouseInside != showsBorderOnlyWhileMouseInside {
                button.showsBorderOnlyWhileMouseInside = showsBorderOnlyWhileMouseInside
            }

            let alignment: NSTextAlignment = if configuration.style == .form {
                context.environment.layoutDirection == .rightToLeft ? .left : .right
            } else {
                .natural
            }
            if button.alignment != alignment {
                button.alignment = alignment
            }

            let imageHugsTitle = configuration.style == .form
            if button.imageHugsTitle != imageHugsTitle {
                button.imageHugsTitle = imageHugsTitle
            }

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

            labelItem.applyAccessibilityProperties(to: cell, textAttribute: .description)

            if case .eager = menuContent {
                context.coordinator.updateMenu(menu, resolvedMenu: menuContent)
            }

            let updatedLabelItem = labelItem.update(cell.menuItem as? OpenSwiftUIMenuItem)
            updatedLabelItem.isEnabled = true
            if cell.menuItem !== updatedLabelItem {
                cell.menuItem = updatedLabelItem
            }

            button.customAcceptsFirstMouse = acceptsFirstMouse
        }
    }
}
#endif
