//
//  PlainButtonMenuStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(Private)
public import OpenSwiftUICore

// MARK: - PlainButtonMenuStyle

@_spi(Private)
@available(iOS, unavailable)
@available(macOS, introduced: 12.0, deprecated: 100000.0, message: "Use .menuStyle(.button) and .buttonStyle(.plain).")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@MainActor
@preconcurrency
public struct PlainButtonMenuStyle: MenuStyle {
    public init() {
        _openSwiftUIEmptyStub()
    }

    public func makeBody(configuration: Configuration) -> some View {
        _PlainButtonMenuStyle().makeBody(configuration: configuration)
    }
}

@_spi(Private)
@available(*, unavailable)
extension PlainButtonMenuStyle: Sendable {}

// MARK: - _PlainButtonMenuStyle

struct _PlainButtonMenuStyle: MenuStyle {
    func makeBody(configuration: Configuration) -> some View {
        Menu(configuration)
            .menuStyle(ButtonStyleAdaptorMenuStyle(style: PlainButtonStyle().buttonStyleRepresentation))
    }
}
