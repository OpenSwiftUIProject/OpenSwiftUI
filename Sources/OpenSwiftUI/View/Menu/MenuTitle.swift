//
//  MenuTitle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 1DC666686118B21A8491CFFC14BB91A8 (SwiftUI)

public import OpenSwiftUICore

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension EnvironmentValues {
    public var menuTitleVisibility: Visibility {
        get { self[MenuTitleVisibilityKey.self] }
        set { self[MenuTitleVisibilityKey.self] = newValue }
    }
}

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
@available(OpenSwiftUI_tvOS_v5_0, *)
@available(watchOS, unavailable)
extension View {
    @inlinable
    nonisolated public func menuTitle(_ visibility: Visibility) -> some View {
        environment(\.menuTitleVisibility, visibility)
    }

    nonisolated public func overrideMenuTitle(_ title: Text) -> some View {
        platformItemLabel(title, flags: TextPlatformItemListFlags())
    }
}

private struct MenuTitleVisibilityKey: EnvironmentKey {
    static let defaultValue = Visibility.automatic
}
