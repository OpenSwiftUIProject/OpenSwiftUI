//
//  PlatformItemListMenuStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - PlatformItemListMenuStyle

struct PlatformItemListMenuStyle: MenuStyle {
    @Namespace
    private var namespace

    @Environment(\.menuIndicatorVisibility)
    private var menuIndicatorVisibility: Visibility

    @Environment(\.tintColor)
    private var tintColor: Color?

    func makeBody(configuration: Configuration) -> some View {
        _UnaryViewAdaptor {
            LabelGroup {
                configuration.label
            }
        }
        .platformItemIdentifier("\(namespace)")
        .platformItemTint(tintColor)
        .platformItemChildren(
            systemItem: .menu,
            primaryAction: configuration.primaryAction,
            menuIndicatorVisibility: menuIndicatorVisibility,
            controlSize: .regular
        ) {
            configuration.content
        }
    }
}
