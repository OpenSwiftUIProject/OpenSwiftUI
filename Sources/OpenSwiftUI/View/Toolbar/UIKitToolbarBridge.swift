//
//  UIKitToolbarBridge.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

#if os(iOS) || os(visionOS)
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import UIKit

// MARK: - UIKitToolbarBridge

@MainActor
final class UIKitToolbarBridge {
    private struct HostedItem {
        let host: UIKitBarItemHost
        let button: UIBarButtonItem
        let group: UIBarButtonItemGroup
    }

    private var hostedItems: [ToolbarStorage.Entry.ID: HostedItem] = [:]
    private var seed = VersionSeedTracker<ToolbarKey>()

    func preferencesDidChange(_ preferences: PreferenceValues, navigationItem: UINavigationItem) {
        seed.didChange(preferences) { storage in
            update(storage.entries, in: navigationItem)
        }
    }

    private func update(_ entries: [ToolbarStorage.Entry], in navigationItem: UINavigationItem) {
        guard !entries.isEmpty || !hostedItems.isEmpty else { return }
        let previousGroups = Set(hostedItems.values.map(\.group))
        var leading = navigationItem.leadingItemGroups.filter { !previousGroups.contains($0) }
        var trailing = navigationItem.trailingItemGroups.filter { !previousGroups.contains($0) }
        var updated: [ToolbarStorage.Entry.ID: HostedItem] = [:]
        for entry in entries {
            guard case let .item(item) = entry.kind else { continue }
            let isLeading: Bool
            switch item.placement {
            case ._navigationBarLeading, .navigationBarLeading:
                isLeading = true
            case ._navigationBarTrailing, .navigationBarTrailing:
                isLeading = false
            default:
                continue
            }
            let id = entry.id
            let root = BarItemView(view: item.view, placement: item.placement)
            let hosted: HostedItem
            if let existing = hostedItems[id] {
                existing.host.updateBridge(item.preferenceBridge.base)
                existing.host.rootView = root
                existing.host.invalidateIntrinsicContentSize()
                hosted = existing
            } else {
                let host = UIKitBarItemHost(rootView: root)
                host.updateBridge(item.preferenceBridge.base)
                host.backgroundColor = .clear
                host.safeAreaRegions = []
                let button = UIBarButtonItem(customView: host)
                host.button = button
                hosted = HostedItem(host: host, button: button, group: button.creatingFixedGroup())
            }
            if hosted.host.bounds.size == .zero {
                hosted.host.initializeSize()
            }
            hosted.host.updateButton(from: hosted.host.platformItemList)
            if isLeading {
                leading.append(hosted.group)
            } else {
                trailing.append(hosted.group)
            }
            updated[id] = hosted
        }
        for (id, item) in hostedItems where updated[id] == nil {
            item.host.updateBridge(nil)
        }
        hostedItems = updated
        if navigationItem.leadingItemGroups != leading {
            navigationItem.leadingItemGroups = leading
        }
        if navigationItem.trailingItemGroups != trailing {
            navigationItem.trailingItemGroups = trailing
        }
    }
}

// MARK: - BarItemView

private struct BarItemView: View {
    var view: ViewList.View
    var placement: ToolbarItemPlacement.Role

    var body: some View {
        view.environment(\.toolbarItemPlacement, placement)
            .styleContext(ToolbarStyleContext())
    }
}

// MARK: - UIKitBarItemHost

private final class UIKitBarItemHost: _UIHostingView<BarItemView>, PlatformItemListHost {
    weak var button: UIBarButtonItem?

    override class func defaultViewGraphOutputs() -> ViewGraph.Outputs {
        [.defaults, .platformItemList]
    }

    override class var requiresExplicitGeometryChangedRegistration: Bool {
        false
    }

    override func appendViewGraphFeatures() {
        viewGraph.append(feature: PlatformItemListViewGraph())
        viewGraph.append(feature: BarItemViewGraph())
    }

    func initializeSize() {
        bounds = CGRect(origin: .zero, size: idealSize())
    }

    override func willMove(toSuperview newSuperview: UIView?) {
        super.willMove(toSuperview: newSuperview)
        guard newSuperview != nil else {
            viewGraph.sizeThatFitsObservers.removeAll()
            return
        }
        initializeSize()
        viewGraph.sizeThatFitsObservers.addObserver(for: .unspecified) { [weak self] oldSize, newSize in
            guard let self else { return }
            let width = newSize.width.rounded(.up, toMultipleOf: viewGraph.environment.pixelLength)
            guard width != oldSize.width else { return }
            frame.size.width = width
            invalidateIntrinsicContentSize()
        }
        viewGraph.sizeThatFitsObservers.resetObserver(for: .unspecified)
    }

    func updateBridge(_ bridge: PreferenceBridge?) {
        guard base.environmentOverride == nil || viewGraph.preferenceBridge !== bridge else { return }
        var environment = base.environmentOverride ?? EnvironmentValues()
        environment.preferenceBridge = bridge
        base.environmentOverride = environment
        viewGraph.preferenceBridge = bridge
        invalidateProperties(.environment)
    }

    nonisolated func platformItemListDidChange(list: () -> PlatformItemList) {
        updateButton(from: list())
    }

    nonisolated func updateButton(from list: PlatformItemList) {
        let item = list.items.isEmpty ? nil : list.mergedContentItem
        let title = (item?.label ?? item?.text)?.string
        let isEnabled = item?.isEnabled
        MainActor.assumeIsolated {
            guard let button else { return }
            button.title = title
            if let isEnabled, button.isEnabled != isEnabled { button.isEnabled = isEnabled }
        }
    }

    override var intrinsicContentSize: CGSize {
        idealSize()
    }
}

// MARK: - BarItemViewGraph

private struct BarItemViewGraph: ViewGraphFeature {
    func modifyViewInputs(inputs: inout _ViewInputs, graph: ViewGraph) {
        inputs.platformItemListFlags.formUnion([.layout, .accessibility])
    }
}
#endif
