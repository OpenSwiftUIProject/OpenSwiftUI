//
//  MainMenuItemHost.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by MainMenuNavigationBridge and FileImportExportBridge)
//  ID: E9CAA77857A30CB2577863ECA37EC677 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - MainMenuItemHostDelegate

protocol MainMenuItemHostDelegate: AnyObject {
    func menuHostDidChangeMenuItems(_ host: MainMenuItemHost)
}

// MARK: - MainMenuItemHost

class MainMenuItemHost: ViewRendererHost {
    let viewGraph: ViewGraph
    #if os(macOS)
    // TODO: MainMenuNavigationBridge
    // var menuNavigationBridge: MainMenuNavigationBridge? {
    //     didSet {
    //         menuNavigationBridge?.addPreferences(to: viewGraph)
    //     }
    // }
    // TODO: FileImportExportBridge
    // var importExportBridge = FileImportExportBridge()
    #endif
    var propertiesNeedingUpdate: ViewRendererHostProperties = []
    var renderingPhase: ViewRenderingPhase = .none
    var currentTimestamp: Time = .zero
    var externalUpdateCount: Int = 0
    var mainMenuItem: MainMenuItem {
        didSet {
            invalidateProperties(.rootView)
        }
    }
    var environment: EnvironmentValues {
        didSet {
            invalidateProperties(.environment)
        }
    }
    final var focusedValues: FocusedValues {
        didSet {
            if !focusedValues.seed.matches(oldValue.seed) {
                invalidateProperties(.focusedValues)
            }
        }
    }
    final var focusStore: FocusStore {
        didSet {
            if !focusStore.seed.matches(oldValue.seed) {
                invalidateProperties(.focusStore)
            }
        }
    }
    unowned var delegate: (any MainMenuItemHostDelegate)?

    init(
        _ mainMenuItem: MainMenuItem,
        environment: EnvironmentValues,
        focusedValues: FocusedValues,
        focusStore: FocusStore
    ) {
        self.mainMenuItem = mainMenuItem
        self.environment = environment
        self.focusedValues = focusedValues
        self.focusStore = focusStore
        Update.begin()
        viewGraph = ViewGraph(
            rootViewType: RootView.self,
            requestedOutputs: [.platformItemList, .focus]
        )
        viewGraph.append(feature: FocusViewGraph(graph: viewGraph))
        viewGraph.append(feature: PlatformItemListViewGraph())
        viewGraph.append(feature: MainMenuItemViewGraph())
        viewGraph.setRootView(RootView(itemContent: MainMenuItem.Content(item: mainMenuItem)))
        viewGraph.setEnvironment(environment)
        viewGraph.setFocusedValues(focusedValues)
        viewGraph.setFocusStore(focusStore)
        initializeViewGraph()
        #if os(macOS)
        // TODO: FileImportExportBridge
        // importExportBridge.host = self
        // importExportBridge.addPreferences(to: viewGraph)
        #endif
        Update.end()
    }

    func updateRootView() {
        viewGraph.setRootView(RootView(itemContent: MainMenuItem.Content(item: mainMenuItem)))
    }

    func updateEnvironment() {
        viewGraph.setEnvironment(environment)
    }

    func updateSize() {
        _openSwiftUIEmptyStub()
    }

    func updateSafeArea() {
        _openSwiftUIEmptyStub()
    }

    func updateContainerSize() {
        _openSwiftUIEmptyStub()
    }

    func updateFocusStore() {
        viewGraph.setFocusStore(focusStore)
    }

    func updateFocusedValues() {
        viewGraph.setFocusedValues(focusedValues)
    }

    func requestUpdate(after delay: Double) {
        updateViewGraph { graph in
            delegate?.menuHostDidChangeMenuItems(self)
            if graph.updatePreferences() {
                preferencesDidChange()
            }
        }
    }

    #if os(macOS)
    func preferencesDidChange() {
        let values = viewGraph.preferenceValues()
        // TODO: MainMenuNavigationBridge & FileImportExportBridge
        // menuNavigationBridge?.preferencesDidChange(values)
        // importExportBridge.preferencesDidChange(values)
        _ = values
    }
    #endif
}

// MARK: - MainMenuItemHost.RootView

extension MainMenuItemHost {
    struct RootView: View {
        var itemContent: MainMenuItem.Content

        var body: some View {
            itemContent.modifier(
                PlatformItemListTransformModifier<AllPlatformItemListFlags> { list in
                    for index in list.items.indices {
                        applyScaleDownMenuItem(&list.items[index])
                    }
                }
            )
        }

        func applyScaleDownMenuItem(_ item: inout PlatformItemList.Item) {
            item.scaleDownMenuImage = true
            if item.children != nil {
                for index in item.children!.items.indices {
                    applyScaleDownMenuItem(&item.children!.items[index])
                }
            }
        }
    }
}

// MARK: - MainMenuItemViewGraph

private struct MainMenuItemViewGraph: ViewGraphFeature {
    func modifyViewInputs(inputs: inout _ViewInputs, graph: ViewGraph) {
        inputs.addPlatformItemListKey(flags: AllPlatformItemListFlags.self)
        inputs.base.animationsDisabled = true
        inputs.base.pushStyleContext(.menu)
    }
}
