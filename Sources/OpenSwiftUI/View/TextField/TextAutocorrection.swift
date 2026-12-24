//
//  TextAutocorrection.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 03F1918356ECB995B53C803ED9EF8D70 (SwiftUI)

public import OpenSwiftUICore

@available(OpenSwiftUI_v1_0, *)
@available(OpenSwiftUI_watchOS_v3_0, *)
extension View {
    /// Sets whether to disable autocorrection for this view.
    ///
    /// Use this method when the effect of autocorrection would
    /// make it more difficult for the user to input information. The entry of
    /// proper names and street addresses are examples where autocorrection can
    /// negatively affect the user's ability complete a data entry task.
    ///
    /// The example below configures a ``TextField`` with the default
    /// keyboard. Disabling autocorrection allows the user to enter arbitrary
    /// text without the autocorrection system offering suggestions or
    /// attempting to override their input.
    ///
    ///     TextField("1234 Main St.", text: $address)
    ///         .keyboardType(.default)
    ///         .autocorrectionDisabled(true)
    ///
    /// - Parameter disable: A Boolean value that indicates whether
    ///   autocorrection is disabled for this view. The default value is `true`.
    @_alwaysEmitIntoClient
    nonisolated public func autocorrectionDisabled(_ disable: Bool = true) -> some View {
        disableAutocorrection(disable)
    }

    /// Sets whether to disable autocorrection for this view.
    ///
    /// Use `disableAutocorrection(_:)` when the effect of autocorrection would
    /// make it more difficult for the user to input information. The entry of
    /// proper names and street addresses are examples where autocorrection can
    /// negatively affect the user's ability complete a data entry task.
    ///
    /// In the example below configures a ``TextField`` with the `.default`
    /// keyboard. Disabling autocorrection allows the user to enter arbitrary
    /// text without the autocorrection system offering suggestions or
    /// attempting to override their input.
    ///
    ///     TextField("1234 Main St.", text: $address)
    ///         .keyboardType(.default)
    ///         .disableAutocorrection(true)
    ///
    /// - Parameter disable: A Boolean value that indicates whether
    ///   autocorrection is disabled for this view.
    @available(iOS, deprecated: 100000.0, renamed: "autocorrectionDisabled(_:)")
    @available(macOS, deprecated: 100000.0, renamed: "autocorrectionDisabled(_:)")
    @available(tvOS, deprecated: 100000.0, renamed: "autocorrectionDisabled(_:)")
    @available(watchOS, deprecated: 100000.0, renamed: "autocorrectionDisabled(_:)")
    @available(visionOS, deprecated: 100000.0, renamed: "autocorrectionDisabled(_:)")
    nonisolated public func disableAutocorrection(_ disable: Bool?) -> some View {
        _disableAutocorrection(disable)
    }

    nonisolated private func _disableAutocorrection(_ disable: Bool?) -> some View {
        environment(\._disableAutocorrection, disable)
    }
}

@available(OpenSwiftUI_v1_0, *)
@available(OpenSwiftUI_watchOS_v3_0, *)
extension EnvironmentValues {
    /// A Boolean value that determines whether the view hierarchy has
    /// auto-correction enabled.
    ///
    /// The default value is `false`.
    @_alwaysEmitIntoClient
    public var autocorrectionDisabled: Bool {
        get { disableAutocorrection ?? false }
        set { disableAutocorrection = newValue }
    }

    /// A Boolean value that determines whether the view hierarchy has
    /// auto-correction enabled.
    ///
    /// When the value is `nil`, OpenSwiftUI uses the system default. The default
    /// value is `nil`.
    @available(iOS, deprecated: 100000.0, renamed: "autocorrectionDisabled")
    @available(macOS, deprecated: 100000.0, renamed: "autocorrectionDisabled")
    @available(tvOS, deprecated: 100000.0, renamed: "autocorrectionDisabled")
    @available(watchOS, deprecated: 100000.0, renamed: "autocorrectionDisabled")
    @available(visionOS, deprecated: 100000.0, renamed: "autocorrectionDisabled")
    public var disableAutocorrection: Bool? {
        get { self[AutocorrectionTypeKey.self] }
        set { self[AutocorrectionTypeKey.self] = newValue }
    }

    fileprivate var _disableAutocorrection: Bool? {
        get { self[AutocorrectionTypeKey.self] }
        set { self[AutocorrectionTypeKey.self] = newValue }
    }
}

struct AutocorrectionTypeKey: EnvironmentKey {
    static let defaultValue: Bool? = nil
}
