//
//  ToolbarDefaultItemKind.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: E54E8F0036C88C06FCE06176D1A5D36F (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - ToolbarDefaultItemKind

/// A kind of toolbar item a `View` adds by default.
///
/// `View`s can add toolbar items clients may wish to remove or customize. A
/// default item kind can be passed to the ``View/toolbar(removing:)`` modifier
/// to remove the item. Documentation on the `View` placing the default item
/// should reference the `ToolbarDefaultItemKind` used to remove the item.
@available(OpenSwiftUI_v5_0, *)
public struct ToolbarDefaultItemKind {
    enum Kind: Hashable, CaseIterable {
        case sidebarToggle
        case title
        case navigationBackButton
    }

    var kind: Kind

    /// The sidebar toggle toolbar item a `NavigationSplitView` adds by default.
    public static let sidebarToggle = Self(kind: .sidebarToggle)

    /// The title and subtitle shown in title bar / navigation bar.
    @available(OpenSwiftUI_v6_0, *)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public static let title = Self(kind: .title)

    static let customNavigationBackButton_V1 = Self(kind: .navigationBackButton)
}

@available(*, unavailable)
extension ToolbarDefaultItemKind: Sendable {}

// MARK: - View + toolbar(removing:)

extension View {
    /// Remove a toolbar item present by default
    ///
    /// Use this modifier to remove toolbar items other `View`s add
    /// by default. For example, to remove the sidebar toggle toolbar
    /// item provided by `NavigationSplitView`:
    ///
    ///     NavigationSplitView {
    ///         SidebarView()
    ///             .toolbar(removing: .sidebarToggle)
    ///     } detail: {
    ///         DetailView()
    ///     }
    ///
    /// - Parameters:
    ///   - defaultItemKind: The kind of default item to remove
    @available(OpenSwiftUI_v5_0, *)
    nonisolated public func toolbar(removing defaultItemKind: ToolbarDefaultItemKind?) -> some View {
        modifier(ToolbarRemovingModifier(kind: defaultItemKind))
    }
}

// MARK: - ToolbarRemovingModifier

@available(OpenSwiftUI_v5_0, *)
private struct ToolbarRemovingModifier: PrimitiveViewModifier, UnaryViewModifier {
    var kind: ToolbarDefaultItemKind?

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        let kind = modifier[offset: { .of(&$0.kind) }].value
        var outputs = body(_Graph(), inputs)
        outputs.preferences.makePreferenceTransformer(
            inputs: inputs.preferences,
            key: ToolbarKey.self,
            transform: Attribute(ToolbarDefaultItemRemover(kind: kind))
        )
        outputs.preferences.makePreferenceTransformer(
            inputs: inputs.preferences,
            key: NavigationTitleKey.self,
            transform: Attribute(TitleRemover(kind: kind))
        )
        return outputs
    }

    private struct ToolbarDefaultItemRemover: Rule, AsyncAttribute {
        @Attribute var kind: ToolbarDefaultItemKind?
        // TODO: Gate `.sidebarToggle` removal on `NavigationAuthority.StackKeyViewInputKey` once `NavigationState.StackContent.Key` is implemented.

        var value: (inout ToolbarStorage) -> Void {
            let kind = kind
            return { storage in
                guard let kind = kind?.kind else { return }
                switch kind {
                case .sidebarToggle:
                    storage.requestedRemovedDefaultItems.insert(.sidebarToggle)
                case .navigationBackButton:
                    storage.requestedRemovedDefaultItems.insert(.navigationBackButton)
                case .title:
                    break
                }
            }
        }
    }

    private struct TitleRemover: Rule, AsyncAttribute {
        @Attribute var kind: ToolbarDefaultItemKind?

        var value: (inout NavigationTitleStorage?) -> Void {
            let kind = kind
            return { storage in
                guard kind?.kind == .title else { return }
                if storage == nil {
                    storage = NavigationTitleStorage(titleVisibility: .hidden)
                } else {
                    storage?.titleVisibility = .hidden
                }
            }
        }
    }
}
