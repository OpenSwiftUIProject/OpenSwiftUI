//
//  PickerContentView.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: ADB842091524B5049675078261FD5AE0 (SwiftUI)

@_spi(Private)
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - PickerContentView

struct PickerContentView<SelectionValue>: View where SelectionValue: Hashable {
    @Environment(\.paletteSelectionEffect) private var paletteSelectionEffect
    var selection: [Binding<SelectionValue>]
    var items: SubviewsCollection

    var body: some View {
        ForEach(items) { item in
            PickerItemView(
                isSelected: isItemSelected(item),
                isAuxiliary: item.base.traits.isAuxiliaryContent,
                content: item
            )
            .disabled(!item[IsSelectionEnabledTraitKey.self])
            .keyboardShortcut(item[KeyboardShortcutPickerOptionTraitKey.self])
            .transformEnvironment(\.symbolVariants) { variants in
                if case let .symbolVariant(variant) = paletteSelectionEffect.guts,
                   isItemSelected(item).contains(where: { $0.wrappedValue }) {
                    variants = variant
                }
            }
        }
        #if os(iOS) || os(visionOS)
        .collapsingInlinePickerSections()
        #endif
    }

    private func isItemSelected(_ item: Subview) -> [Binding<Bool>] {
        selection.compactMap { binding in
            binding.selecting(item.base.traits.tag(for: SelectionValue.self))
        }
    }
}

// MARK: - PickerItemView

private struct PickerItemView<Content>: View where Content: View {
    var isSelected: [Binding<Bool>]
    var isAuxiliary: Bool
    var content: Content

    var body: some View {
        if isAuxiliary {
            content
        } else {
            Toggle(sources: isSelected, isOn: \.self) {
                content
            }
            .accessibilityValue(AccessibilityValueStorage(AccessibilityEmptyValue()))
            .accessibilityRemoveTraits([.isSwitch, .isCheckbox])
            .accessibilityAddTraits(isSelected.contains(where: { $0.wrappedValue }) ? [.isSelected] : [])
            .transformPlatformItemList(SelectionPlatformItemListFlags.self) { list in
                for index in list.items.indices {
                    list.items[index].selectionBehavior?.isPickerOption = true
                }
            }
        }
    }
}

// MARK: - View + collapsingInlinePickerSections

extension View {
    fileprivate func collapsingInlinePickerSections() -> some View {
        transformPlatformItemList(SelectionPlatformItemListFlags.self) { list in
            list.collapseInlinePickerSections()
        }
    }
}

extension PlatformItemList {
    @inline(__always)
    mutating func collapseInlinePickerSections() {
        var result: [Item] = []
        var pending: [Item] = []
        var header: Item?
        for item in items {
            switch item.systemItem {
            case .divider:
                if var header {
                    header.children = PlatformItemList(items: pending)
                    result.append(header)
                } else if !pending.isEmpty {
                    var section = Item(systemItem: .section)
                    section.children = PlatformItemList(items: pending)
                    section.menuIndicatorVisibility = .automatic
                    result.append(section)
                }
                header = nil
                pending = []
            case .section where header == nil:
                header = item
                result.append(contentsOf: pending)
                pending = []
            default:
                pending.append(item)
            }
        }
        result.append(contentsOf: pending)
        items = result
    }
}
