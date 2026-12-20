//
//  Prominence.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

// MARK: - Prominence

/// A type indicating the prominence of a view hierarchy.
@available(OpenSwiftUI_v3_0, *)
public enum Prominence: Sendable {
    /// The standard prominence.
    case standard

    /// An increased prominence.
    ///
    /// - Note: Not all views will react to increased prominence.
    case increased
}

// MARK: - EnvironmentValues + headerProminence

@available(OpenSwiftUI_v3_0, *)
extension EnvironmentValues {
    /// The prominence to apply to section headers within a view.
    ///
    /// The default is ``Prominence/standard``.
    public var headerProminence: Prominence {
        get { self[HeaderProminenceKey.self] }
        set { self[HeaderProminenceKey.self] = newValue }
    }
}

// MARK: - View + headerProminence

@available(OpenSwiftUI_v3_0, *)
extension View {
    /// Sets the header prominence for this view.
    ///
    /// In the following example, the section header appears with increased
    /// prominence:
    ///
    ///     List {
    ///         Section(header: Text("Header")) {
    ///             Text("Row")
    ///         }
    ///         .headerProminence(.increased)
    ///     }
    ///     .listStyle(.insetGrouped)
    ///
    /// - Parameter prominence: The prominence to apply.
    nonisolated public func headerProminence(_ prominence: Prominence) -> some View {
        environment(\.headerProminence, prominence)
            ._trait(HeaderProminenceKey.self, prominence)
    }
}

// MARK: - HeaderProminenceKey

package struct HeaderProminenceKey: EnvironmentKey, _ViewTraitKey {
    package static let defaultValue: Prominence = .standard
}

// MARK: - Deprecated SPI

@_spi(_)
@available(OpenSwiftUI_v3_0, *)
@available(*, deprecated, message: "Use .buttonStyle(.borderedProminent)")
extension View {
    nonisolated public func controlProminence(_ prominence: Prominence) -> some View {
        self
    }
}

@_spi(_)
@available(OpenSwiftUI_v3_0, *)
@available(*, deprecated, message: "Use .buttonStyle(.borderedProminent)")
extension EnvironmentValues {
    public var controlProminence: Prominence {
        get { .standard }
        set { _openSwiftUIEmptyStub() }
    }
}

@_spi(_)
@available(OpenSwiftUI_v3_0, *)
@available(*, deprecated, message: "Use .buttonStyle(.borderedProminent) or headerProminence.")
extension View {
    nonisolated public func prominence(_ prominence: Prominence) -> some View {
        headerProminence(prominence)
    }
}
