//
//  AppKitSegmentedMenu.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by ToolbarLabelModifier)
//  ID: 18A92C8BE33187429F48BEC1C919BC43 (SwiftUI)

#if os(macOS)
import AppKit
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - SegmentedMenuConfiguration

private struct SegmentedMenuConfiguration {
    var style: AppKitMenuConfiguration.Style
    var showsMenuIndicator: Bool
    var onMenuPresentationChanged: ((Bool) -> Void)?
    var action: () -> Void
}

// MARK: - AppKitSegmentedMenu

struct AppKitSegmentedMenu<Label, Content>: PrimitiveView, UnaryView where Label: View, Content: View {
    private var configuration: SegmentedMenuConfiguration
    var label: Label
    var content: Content

    init(
        style: AppKitMenuConfiguration.Style,
        showsMenuIndicator: Bool,
        primaryAction: @escaping () -> Void,
        onMenuPresentationChanged: ((Bool) -> Void)? = nil,
        @ViewBuilder menuContent: () -> Content,
        @ViewBuilder label: () -> Label
    ) {
        self.configuration = SegmentedMenuConfiguration(
            style: style,
            showsMenuIndicator: showsMenuIndicator,
            onMenuPresentationChanged: onMenuPresentationChanged,
            action: primaryAction
        )
        self.label = label()
        self.content = menuContent()
    }

    static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        let configuration = view.value[offset: { .of(&$0.configuration) }]
        let label = view.value[offset: { .of(&$0.label) }]
        let content = view.value[offset: { .of(&$0.content) }]
        let menu = Attribute(
            PlatformItemListGenerator(
                content: content,
                inputs: inputs,
                inputsIncludeGeometry: true
            )
        )
        let child = _GraphValue(
            Child(
                configuration: configuration,
                menu: menu,
                label: label
            )
        )
        return AppKitSegmentedControlAdaptor<Label>._makeView(view: child, inputs: inputs)
    }

    private struct Child: Rule {
        @Attribute var configuration: SegmentedMenuConfiguration
        @Attribute var menu: PlatformItemList
        @Attribute var label: Label

        var value: AppKitSegmentedControlAdaptor<Label> {
            AppKitSegmentedControlAdaptor(
                configuration: configuration,
                label: label,
                menu: $menu
            )
        }
    }
}

// MARK: - AppKitSegmentedControlAdaptor

private struct AppKitSegmentedControlAdaptor<Label>: View where Label: View {
    var configuration: SegmentedMenuConfiguration
    var label: Label
    @Attribute var menu: PlatformItemList

    var body: some View {
        PlatformItemListReader(flags: LabelPlatformItemListFlags.self) { labelList in
            PlatformView(
                configuration: configuration,
                labelItem: labelList.mergedContentItem,
                menu: $menu
            )
            // TODO: .modifier(ToolbarLabelModifier(labelItem: labelList.mergedContentItem).requiring(.toolbar))
            .fixedSize(horizontal: false, vertical: true)
        } source: {
            label
        }
    }

    struct PlatformView: NSViewRepresentable {
        var configuration: SegmentedMenuConfiguration
        var labelItem: PlatformItemList.Item
        @Attribute var menu: PlatformItemList
        @Environment(\.allowsWindowActivationEvents) private var acceptsFirstMouse: Bool?

        init(
            configuration: SegmentedMenuConfiguration,
            labelItem: PlatformItemList.Item,
            menu: Attribute<PlatformItemList>
        ) {
            self.configuration = configuration
            self.labelItem = labelItem
            self._menu = menu
        }

        func makeCoordinator() -> Coordinator {
            Coordinator(platformView: self)
        }

        func makeNSView(context: Context) -> SwiftUISegmentedControl {
            let control = SwiftUISegmentedControl(frame: .zero)
            if let cell = control.cell as? SwiftUISegmentedControl.Cell {
                cell.noDelaySegments = [1]
            }
            control.segmentStyle = .automatic
            control.trackingMode = .momentary
            control.segmentDistribution = .fill
            control.autoresizingMask = [.width]
            control.target = context.coordinator
            control.action = #selector(Coordinator.primaryActionTriggered(_:))
            return control
        }

        func updateNSView(_ control: SwiftUISegmentedControl, context: Context) {
            control.shortcuts = [context.environment.keyboardShortcut]
            context.coordinator.platformView = self
            let segmentStyle: NSSegmentedControl.Style
            let isBordered: Bool
            switch configuration.style {
            case .normal, .accessoryBar, .form:
                segmentStyle = .rounded
                isBordered = true
            case .borderless:
                segmentStyle = .rounded
                isBordered = false
            case .textured:
                segmentStyle = .texturedRounded
                isBordered = true
            case .accessoryBarAction:
                segmentStyle = .roundRect
                isBordered = true
            }
            control.segmentStyle = segmentStyle
            control.cell?.isBordered = isBordered
            let segmentCount = control.segmentCount
            if configuration.showsMenuIndicator {
                if segmentCount != 2 {
                    control.segmentCount = 2
                    control.setMenu(nil, forSegment: 0)
                    control.setMenu(makeMenu(coordinator: context.coordinator), forSegment: 1)
                    control.setShowsMenuIndicator(true, forSegment: 1)
                    control.setWidth(15, forSegment: 1)
                }
            } else if segmentCount == 2 || segmentCount == 0 {
                control.segmentCount = 1
                control.setShowsMenuIndicator(false, forSegment: 0)
                control.setMenu(makeMenu(coordinator: context.coordinator), forSegment: 0)
            }
            control.setImage(labelItem.image, forSegment: 0)
            control.setLabel(labelItem.text?.string ?? "", forSegment: 0)
            control.updateFontForControlSize(in: context.environment)
            control.customAcceptsFirstMouse = acceptsFirstMouse
        }

        private func makeMenu(coordinator: Coordinator) -> NSMenu {
            let menu = OpenSwiftUIMenu()
            menu.delegate = coordinator
            menu.autoenablesItems = false
            return menu
        }

        func _overrideSizeThatFits(
            _ size: inout CGSize,
            in proposedSize: _ProposedSize,
            nsView: SwiftUISegmentedControl
        ) {
            if let width = proposedSize.width {
                size.width = width
            }
        }

        final class Coordinator: PlatformViewCoordinator, NSMenuDelegate {
            var platformView: PlatformView

            init(platformView: PlatformView) {
                self.platformView = platformView
                super.init()
            }

            func menuNeedsUpdate(_ menu: NSMenu) {
                let (itemList, changed) = Update.ensure {
                    platformView.$menu.changedValue()
                }
                if changed || menu.items.isEmpty {
                    itemList.update(menu, in: nil)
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
                if let onMenuPresentationChanged = platformView.configuration.onMenuPresentationChanged {
                    Update.dispatchImmediately(reason: nil) {
                        onMenuPresentationChanged(false)
                    }
                }
            }

            @objc func primaryActionTriggered(_ sender: NSSegmentedControl) {
                if sender.selectedSegment == 0 {
                    platformView.configuration.action()
                }
            }
        }
    }
}
#endif
