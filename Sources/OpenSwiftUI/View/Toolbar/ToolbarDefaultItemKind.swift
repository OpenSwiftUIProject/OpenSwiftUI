//
//  ToolbarDefaultItemKind.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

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
