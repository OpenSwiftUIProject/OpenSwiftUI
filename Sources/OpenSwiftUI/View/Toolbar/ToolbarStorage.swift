//
//  ToolbarStorage.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (TBA)

@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
#if os(macOS)
import AppKit
#elseif os(iOS) || os(visionOS)
import UIKit
#endif

// MARK: - ToolbarStorage

struct ToolbarStorage {
    var identifier: String?
    var selection: Binding<Int>?
    var entries: [Entry] = []
    var shouldPlaceDefaultNavigationItems = true
    var requestedRemovedDefaultItems: Set<ToolbarDefaultItemKind.Kind> = []

    struct ID: Hashable {
        var viewID: ViewList.ID
        var implicitID: Int
        var index: Int
        var customID: String?
    }

    struct Item {
        var id: ID
        var placement: ToolbarItemPlacement.Role
        var defaultItemKind: ToolbarDefaultItemKind.Kind?
        var behavior: ToolbarCustomizationBehavior.Role = .default
        var defaultVisibility: Visibility = .automatic
        var isHidden = false
        var options: ToolbarCustomizationOptions = []
        var view: ViewList.View
        var platformItem: PlatformItemList.Item?
        var preferenceBridge = WeakBox<PreferenceBridge>()
        var isHeaderFooter = false
        var hasOwnMenuSection = false
    }

    struct GroupItem {
        var identifier: String?
        var placement: ToolbarItemPlacement.Role
        var behavior: ToolbarCustomizationBehavior.Role = .default
        var defaultVisibility: Visibility = .automatic
        var isHidden = false
        var options: ToolbarCustomizationOptions = []
        var items: [Item]
        var collapsedContent: CollapsedContent?

        enum CollapsedContent {
            case view(ViewList.View)
            case item(PlatformItemList.Item)
        }
    }

    struct Entry: CustomStringConvertible {
        var kind: Kind
        var edge: HorizontalEdge?
        #if os(macOS)
        var navigationPanePositions: [NavigationPanePosition] = []
        #endif

        enum Kind: CustomStringConvertible {
            case item(Item)
            case group(GroupItem)
            #if os(macOS)
            case separator(SeparatorContext)
            case marker(SplitColumn)
            #endif
            case search
            #if os(macOS)
            case spacer
            #else
            case document
            #endif

            var description: String {
                switch self {
                case .item: "item"
                case .group: "group"
                case .search: "search"
                #if os(macOS)
                case .separator: "separator"
                case let .marker(column): "marker-\(column)"
                case .spacer: "spacer"
                #else
                case .document: "document"
                #endif
                }
            }
        }

        struct ID: Hashable, CustomStringConvertible {
            var base: AnyHashable
            var placement: ToolbarItemPlacement.Role?

            var description: String { base.description }
        }

        var groupItem: GroupItem? {
            guard case var .group(group) = kind else { return nil }
            if group.items.count == 1 {
                group.items[0].hasOwnMenuSection = true
            }
            return group
        }

        var placement: ToolbarItemPlacement.Role? {
            switch kind {
            case let .item(item): item.placement
            case let .group(group): group.placement
            #if os(macOS)
            case .search: .search
            case .marker: .marker
            case .separator, .spacer: nil
            #else
            case .search, .document: nil
            #endif
            }
        }

        var id: ID {
            switch kind {
            case let .item(item):
                ID(base: item.id, placement: item.placement)
            case let .group(group):
                ID(base: group.items[0].id, placement: group.placement)
            #if os(macOS)
            case let .separator(context):
                ID(base: context.identifier)
            case .marker:
                ID(base: NSToolbarItem.Identifier(kind.description))
            case .search:
                ID(base: NSToolbarItem.Identifier("org.OpenSwiftUIProject.OpenSwiftUI.search"))
            case .spacer:
                ID(base: NSToolbarItem.Identifier.flexibleSpace)
            #else
            case .search, .document:
                ID(base: description)
            #endif
            }
        }

        var description: String {
            switch kind {
            case let .item(item): item.id.customID ?? "missing id"
            case let .group(group): group.identifier ?? "missing id"
            #if os(macOS)
            case let .separator(context): context.identifier.rawValue
            case .marker: kind.description
            case .search: "org.OpenSwiftUIProject.OpenSwiftUI.search"
            case .spacer: NSToolbarItem.Identifier.flexibleSpace.rawValue
            #else
            case .search: "openswiftui-search"
            case .document: "openswiftui-document"
            #endif
            }
        }

        mutating func bindID<ID>(_ id: ID) where ID: Hashable {
            let reuseID = Int(bitPattern: ObjectIdentifier(ToolbarStorage.Item.self))
            switch kind {
            case var .item(item):
                item.view.id.bind(explicitID: id, owner: .nil, reuseID: reuseID)
                item.id.viewID = item.view.id
                kind = .item(item)
            case var .group(group):
                for index in group.items.indices {
                    group.items[index].view.id.bind(explicitID: id, owner: .nil, reuseID: reuseID)
                    group.items[index].id.viewID = group.items[index].view.id
                }
                kind = .group(group)
            default:
                break
            }
        }
    }

    struct SearchItem {
        @Binding var state: SearchFieldState
        var platformTokens: PlatformItemList?
        var platformScopes: PlatformItemCollection?
        var platformSuggestions: PlatformItemCollection?
        var prompt: Text
        var environment: EnvironmentValues
        var suggestions: BoundInputsView?
        var customScopeBar: BoundInputsView?
        var customScopeBarVisibility: Visibility = .automatic
        var customAccessory: BoundInputsView?
    }

    struct NavigationProperties {
        enum DocumentProperties {
            case provider(AnyNavigationDocumentBox?)
            #if os(iOS) || os(visionOS)
            case kit(UIDocumentProperties?)
            #else
            case kit(Never?)
            #endif
        }

        enum Actions {
            case actions(PlatformItemCollection)
            case commands
        }

        var documentProperties: DocumentProperties?
        var platformActions: Actions?
        #if os(iOS) || os(visionOS)
        weak var renameDelegate: (any UINavigationItemRenameDelegate)?
        var backAction: UIAction?
        #else
        weak var renameDelegate: AnyObject?
        var backAction: Never?
        #endif
        var platformTitle: PlatformItemList.Item?

        mutating func merge(_ other: Self) {
            if documentProperties == nil { documentProperties = other.documentProperties }
            if platformActions == nil { platformActions = other.platformActions }
            if renameDelegate == nil { renameDelegate = other.renameDelegate }
            if backAction == nil { backAction = other.backAction }
            if platformTitle == nil { platformTitle = other.platformTitle }
        }
    }

    struct MergeOptions: OptionSet {
        let rawValue: Int

        static let excludeLegacyNavigationItems = Self(rawValue: 1 << 0)
        static let excludeDefaultNavigationLeading = Self(rawValue: 1 << 1)
        static let replaceMatchingPlacements = Self(rawValue: 1 << 2)
        static let prepend = Self(rawValue: 1 << 3)
    }

    mutating func merge(_ other: Self, options: MergeOptions) {
        identifier = identifier ?? other.identifier
        selection = selection ?? other.selection

        var replacements: Set<ToolbarItemPlacement.Role> = []
        let filtering = options.intersection([.excludeLegacyNavigationItems, .excludeDefaultNavigationLeading, .replaceMatchingPlacements])
        let incoming: [Entry]
        if filtering.isEmpty {
            incoming = other.entries
        } else {
            incoming = other.entries.filter { entry in
                guard let placement = entry.placement else { return false }
                // A filtered item can still replace an existing item at the same placement.
                if options.contains(.replaceMatchingPlacements),
                   placement != .navigationBarTitle, placement != .defaultNavigationBarLeading {
                    replacements.insert(placement)
                }
                switch placement {
                case ._navigationBarLeading, ._navigationBarTrailing:
                    return !options.contains(.excludeLegacyNavigationItems)
                case .defaultNavigationBarLeading:
                    return !options.contains(.excludeDefaultNavigationLeading)
                default:
                    return true
                }
            }
        }
        if !replacements.isEmpty {
            entries.removeAll { entry in
                entry.placement.map(replacements.contains) ?? false
            }
        }
        if options.contains(.prepend) {
            entries.insert(contentsOf: incoming, at: 0)
        } else {
            entries.append(contentsOf: incoming)
        }
        #if os(macOS)
        removeDuplicateMarkers()
        #endif
    }

    mutating func removeRequestedDefaultItems() {
        #if os(macOS)
        guard requestedRemovedDefaultItems.contains(.sidebarToggle) else { return }
        if let index = entries.firstIndex(where: { entry in
            guard case let .item(item) = entry.kind else { return false }
            return item.defaultItemKind == .sidebarToggle
        }) {
            entries.remove(at: index)
        }
        #else
        _openSwiftUIEmptyStub()
        #endif
    }

    func identityEquals(_ other: Self) -> Bool {
        identifier == other.identifier &&
        selection?.location == other.selection?.location &&
        entries.elementsEqual(other.entries) { $0.id == $1.id } &&
        requestedRemovedDefaultItems == other.requestedRemovedDefaultItems
    }
}

#if os(macOS)
// MARK: - NavigationPanePosition

struct NavigationPanePosition {
    var splitView: NSSplitView
    var index: Int
}

// MARK: - SplitColumn

enum SplitColumn: Hashable, CustomStringConvertible {
    case split(Namespace.ID)
    case sidebar
    case content
    case detail
    case inspector

    var description: String {
        switch self {
        case let .split(id): "split-\(id)"
        case .sidebar: "sidebar"
        case .content: "content"
        case .detail: "detail"
        case .inspector: "inspector"
        }
    }
}

// MARK: - ToolbarStorage + AppKit

extension ToolbarStorage {
    struct SeparatorContext {
        weak var splitView: NSSplitView?
        var paneIndex: Int

        fileprivate var identifier: NSToolbarItem.Identifier {
            NSToolbarItem.Identifier("org.OpenSwiftUIProject.OpenSwiftUI.splitViewSeparator-\(paneIndex)")
        }
    }

    var accessoryBarPlacementIDs: [AnyHashable] {
        var seen: Set<AnyHashable> = []
        return entries.compactMap { entry in
            guard case let .item(item) = entry.kind,
                  case let .accessoryBar(id) = item.placement,
                  seen.insert(id).inserted else { return nil }
            return id
        }
    }

    var hasInspectorToolbarItems: Bool {
        let toolbarEntries = entries.filter { entry in
            switch entry.kind {
            case .item, .group, .search, .marker: true
            case .separator, .spacer: false
            }
        }
        guard let index = toolbarEntries.lastIndex(where: { entry in
            if case .marker(.inspector) = entry.kind { true } else { false }
        }) else { return true }
        // The marker index counts toolbar entries, but the end position includes spacers and separators.
        return index + 1 != entries.count
    }

    mutating func adjustEntries(_ body: (inout Entry) -> Void) {
        for index in entries.indices {
            body(&entries[index])
        }
    }

    mutating func removeDuplicateMarkers() {
        var seen: Set<SplitColumn> = []
        entries.removeAll { entry in
            guard case let .marker(column) = entry.kind else { return false }
            return !seen.insert(column).inserted
        }
    }
}
#endif

// MARK: - Toolbar Preference Keys

struct ToolbarKey: HostPreferenceKey {
    static let defaultValue = ToolbarStorage()

    static func reduce(value: inout ToolbarStorage, nextValue: () -> ToolbarStorage) {
        value.merge(nextValue(), options: .excludeLegacyNavigationItems)
    }
}

struct ToolbarContentKey: PreferenceKey {
    static let defaultValue = ToolbarStorage()

    static func reduce(value: inout ToolbarStorage, nextValue: () -> ToolbarStorage) {
        value.merge(nextValue(), options: [])
    }
}

struct SearchKey: HostPreferenceKey {
    static let defaultValue: ToolbarStorage.SearchItem? = nil

    static func reduce(value: inout Value, nextValue: () -> Value) {
        value = value ?? nextValue()
    }
}

struct SearchContentKey: PreferenceKey {
    static let defaultValue: ToolbarStorage.SearchItem? = nil

    static func reduce(value: inout Value, nextValue: () -> Value) {
        SearchKey.reduce(value: &value, nextValue: nextValue)
    }
}

struct NavigationPropertiesKey: HostPreferenceKey {
    static let defaultValue: ToolbarStorage.NavigationProperties? = nil

    static func reduce(value: inout Value, nextValue: () -> Value) {
        guard let next = nextValue() else { return }
        if value == nil {
            value = next
        } else {
            value?.merge(next)
        }
    }
}

struct NavigationPropertiesContentKey: PreferenceKey {
    static let defaultValue: ToolbarStorage.NavigationProperties? = nil

    static func reduce(value: inout Value, nextValue: () -> Value) {
        NavigationPropertiesKey.reduce(value: &value, nextValue: nextValue)
    }
}
