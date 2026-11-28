//
//  SystemSegmentedControlStyle_Mac.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 242265ED812D81FAF68719E51E1464D4 (SwiftUI)

@_spi(Private)
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

#if os(macOS)
import AppKit
import COpenSwiftUI
#endif

// MARK: - View + _texturedSegmentedControlStyle

@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    @MainActor
    @preconcurrency
    public func _texturedSegmentedControlStyle() -> some View {
        #if os(macOS)
        segmentedControlStyle(._textured)
        #else
        _openSwiftUIUnreachableCode()
        #endif
    }
}

#if os(macOS)

// MARK: - AnySegmentedControlStyle + Mac Defaults

extension AnySegmentedControlStyle {
    static let `default` = Self(SystemSegmentedControlStyle())

    static let _textured = Self(SystemSegmentedControlStyle(isTextured: true))
}

// MARK: - SystemSegmentedControlStyle

private struct SystemSegmentedControlStyle: SegmentedControlStyle {
    var isTextured = false

    func body(configuration: ResolvedSegmentedControl) -> Body {
        Body(configuration: configuration, isTextured: isTextured)
    }

    struct Body: View {
        var configuration: ResolvedSegmentedControl
        var isTextured: Bool

        var body: some View {
            PlatformItemListReader(flags: AllPlatformItemListFlags.self) { list in
                let items = list.items.map(SystemSegmentItem.init(base:))
                SystemSegmentedControl(
                    items: items,
                    selectedIndices: configuration.selectedIndices,
                    isTextured: isTextured
                )
            } source: {
                ForEach(configuration.segments) { segment in
                    let isDisabled = !segment[IsSelectionEnabledTraitKey.self]
                    let shortcut = segment[KeyboardShortcutPickerOptionTraitKey.self]
                    segment.transformPlatformItemList(AllPlatformItemListFlags.self) { list in
                        list.modify { item in
                            item.isEnabled = !isDisabled
                            item.keyboardShortcut = shortcut
                        }
                    }
                }
                .forcePlatformItem()
            }
            .modifier(ToolbarPlatformItemChildren(configuration: configuration).requiring(ToolbarStyleContext.self))
        }
    }
}

// MARK: - SystemSegmentedControl

private struct SystemSegmentedControl: NSViewRepresentable {
    var items: [SystemSegmentItem]
    var selectedIndices: [Binding<Int?>]
    var isTextured: Bool
    @Environment(\.allowsWindowActivationEvents) private var acceptsFirstMouse: Bool?

    init(items: [SystemSegmentItem], selectedIndices: [Binding<Int?>], isTextured: Bool) {
        self.items = items
        self.selectedIndices = selectedIndices
        self.isTextured = isTextured
    }

    func makeNSView(context: Context) -> SwiftUISegmentedControl {
        let control = SwiftUISegmentedControl(frame: .zero)
        control.segmentCount = items.count
        control.trackingMode = .selectOne
        control.target = context.coordinator
        control.segmentDistribution = .fillEqually
        control.autoresizingMask = [.width]
        control.action = #selector(SegmentedControlCoordinator.selectionChanged(_:))
        return control
    }

    func updateNSView(_ control: SwiftUISegmentedControl, context: Context) {
        control.shortcuts = items.map(\.base.keyboardShortcut)
        control.segmentStyle = isTextured ? .texturedSquare : .automatic
        if control.segmentCount != items.count {
            control.segmentCount = items.count
        }
        control.isSpringLoaded = context.environment.springLoadingBehavior == .enabled
        for (index, item) in items.enumerated() {
            if let text = item.base.text {
                if control.label(forSegment: index) != text.string {
                    control.setLabel(text.string, forSegment: index)
                }
            } else if let image = item.base.image {
                if control.image(forSegment: index) != image {
                    control.setImage(image, forSegment: index)
                }
            }
            control.setToolTip(item.base.tooltip, forSegment: index)
            control.setEnabled(item.base.isEnabled, forSegment: index)
            if let segmentedCell = control.cell as? NSSegmentedCell {
                if let effectiveText = item.base.accessibilityEffectiveText {
                    segmentedCell.setAccessibilityLabel(effectiveText.string, forSegment: index)
                }
                if let identifier = item.accessibilityIdentifier {
                    control.setAccessibilityIdentifier(identifier, forSegment: index)
                }
                if let children = segmentedCell.valueForAttribute(.children, asType: [NSObject].self),
                   children.count == items.count {
                    let child = children[index]
                    NSAccessibilitySetOverridesAlwaysTakePrecedence(child, true)
                    let subroleBlock: @convention(block) () -> NSAccessibility.Subrole? = { [weak segmentedCell] in
                        guard let segmentedCell,
                              segmentedCell.valueForAttribute(.role, asType: NSAccessibility.Role.self) == .tabGroup else {
                            return nil
                        }
                        return .tabButtonSubrole
                    }
                    child._accessibilitySetOverrideValue(subroleBlock, for: .subrole)
                }
            }
            control.setSelected(false, forSegment: index)
        }
        context.coordinator.configuration = self
        var selected = Set<Int>()
        for binding in selectedIndices {
            if let index = binding.wrappedValue {
                selected.insert(index)
            }
            if selected.count > 1 {
                break
            }
        }
        control.selectedSegment = selected.count == 1 ? (selected.first ?? -1) : -1
        // TODO: control.updateFontForControlSize(in: context.environment)
        control.customAcceptsFirstMouse = acceptsFirstMouse
    }

    func makeCoordinator() -> SegmentedControlCoordinator {
        SegmentedControlCoordinator(configuration: self)
    }

    func _overrideSizeThatFits(
        _ size: inout CGSize,
        in proposedSize: _ProposedSize,
        nsView: SwiftUISegmentedControl
    ) {
        guard let cell = nsView.cell as? NSSegmentedCell,
              isLinkedOnOrAfter(.v3) else {
            return
        }
        let minSize = cell._cellSize(
            forBounds: CGRect(x: 0, y: 0, width: proposedSize.width ?? 0, height: 0),
            distribution: .fit
        )
        size.width = max(proposedSize.width ?? size.width, minSize.width)
    }
}

// MARK: - SegmentedControlCoordinator

private final class SegmentedControlCoordinator: PlatformViewCoordinator {
    var configuration: SystemSegmentedControl

    init(configuration: SystemSegmentedControl) {
        self.configuration = configuration
    }

    @objc func selectionChanged(_ sender: NSSegmentedControl) {
        let newValue: Int? = sender.selectedSegment == -1 ? nil : sender.selectedSegment
        for binding in configuration.selectedIndices {
            binding.wrappedValue = newValue
        }
    }
}

// MARK: - SwiftUISegmentedControl

final class SwiftUISegmentedControl: NSSegmentedControl, AcceptsFirstMouseCustomizing {
    final class Cell: NSSegmentedCell {
        var noDelaySegments: Set<Int> = []

        override func _menuDelayTime(forSegment segment: Int) -> Double {
            if noDelaySegments.contains(segment) {
                return 0
            }
            return super._menuDelayTime(forSegment: segment)
        }
    }

    var shortcuts: [KeyboardShortcut?] = []
    var customAcceptsFirstMouse: Bool?

    override class var cellClass: AnyClass? {
        get { Cell.self }
        set { _openSwiftUIEmptyStub() }
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        if ResponderBasedHitTesting.isEnabled {
            customAcceptsFirstMouse ?? super.acceptsFirstMouse(for: event)
        } else {
            effectiveAcceptsFirstMouse ?? super.acceptsFirstMouse(for: event)
        }
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard isEnabled,
              !isHiddenOrHasHiddenAncestor,
              let characters = event.charactersIgnoringModifiers,
              !characters.isEmpty else {
            return false
        }
        guard let index = shortcuts.firstIndex(where: { shortcut in
            guard let shortcut else { return false }
            let modifiers = NSEvent.ModifierFlags(shortcut.modifiers)
            let key = isLinkedOnOrAfter(.v3)
                ? shortcut.key.character.lowercased()
                : String(shortcut.key.character)
            return event._matchesKeyEquivalent(key, modifierMask: modifiers)
        }) else {
            return super.performKeyEquivalent(with: event)
        }
        (cell as! NSSegmentedCell)._setKeySegment(index)
        (cell as? NSSegmentedCell)?.performClick(self)
        return true
    }
}

// MARK: - ToolbarPlatformItemChildren

private struct ToolbarPlatformItemChildren: ViewModifier {
    var configuration: ResolvedSegmentedControl

    func body(content: Content) -> some View {
        content.platformItemChildren(
            systemItem: .menu,
            primaryAction: nil,
            menuIndicatorVisibility: .automatic,
            controlSize: .regular
        ) {
            ForEach(Array(configuration.segments.enumerated()), id: \.element.id) { index, segment in
                Toggle(sources: isItemSelected(index), isOn: \.self) {
                    segment
                }
            }
            .styleContext(.menu)
        }
    }

    private func isItemSelected(_ index: Int) -> [Binding<Bool>] {
        configuration.selectedIndices.map { $0 == Optional(index) }
    }
}
#endif
