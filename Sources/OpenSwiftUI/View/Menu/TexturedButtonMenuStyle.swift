//
//  TexturedButtonMenuStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(Private)
public import OpenSwiftUICore

// MARK: - TexturedButtonMenuStyle

@_spi(Private)
@available(OpenSwiftUI_v2_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct TexturedButtonMenuStyle: MenuStyle {
    nonisolated public init() {
        _openSwiftUIEmptyStub()
    }

    @MainActor
    @preconcurrency
    public func makeBody(configuration: Configuration) -> some View {
        #if os(macOS)
        if let primaryAction = configuration.primaryAction {
            AppKitSegmentedMenu(
                style: .textured,
                showsMenuIndicator: true,
                primaryAction: primaryAction,
                onMenuPresentationChanged: configuration.onPresentationChanged
            ) {
                configuration.content
            } label: {
                configuration.label
            }
        } else {
            AppKitMenu(
                style: .textured,
                showsMenuIndicator: true,
                onMenuPresentationChanged: configuration.onPresentationChanged
            ) {
                configuration.content
            } label: {
                configuration.label
            }
        }
        #else
        _openSwiftUIPlatformUnimplementedFailure()
        #endif
    }
}

@_spi(Private)
@available(*, unavailable)
extension TexturedButtonMenuStyle: Sendable {}
