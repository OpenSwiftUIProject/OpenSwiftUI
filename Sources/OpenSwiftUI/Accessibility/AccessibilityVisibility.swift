//
//  AccessibilityVisibility.swift
//  OpenSwiftUI
//
//  Audited for iOS and macOS 6.5.4
//  Status: Complete
//  ID: 02E11489BF481D947C058EF31FF8B42A (SwiftUI?)

@_spi(Private)
public import OpenSwiftUICore

// MARK: - View + AccessibilityVisibility

extension View {
    func accessibilityDisabled() -> some View {
        modifier(DisableAccessibilityNodesModifier())
            .environment(\.accessibilityEnabled, false)
    }

    nonisolated func accessibilityVisibility(
        _ visibility: AccessibilityVisibilityStorage
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility(AccessibilityProperties.VisibilityKey.self, visibility)
    }

    nonisolated func accessibilityAddVisibility(
        _ visibility: AccessibilityVisibility
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibilityVisibility(.init(adding: visibility))
    }
}

extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    nonisolated func accessibilityVisibility(
        _ visibility: AccessibilityVisibilityStorage
    ) -> ModifiedContent<Content, Modifier> {
        update(AccessibilityProperties.VisibilityKey.self, combining: visibility)
    }

    nonisolated func accessibilityAddVisibility(
        _ visibility: AccessibilityVisibility
    ) -> ModifiedContent<Content, Modifier> {
        accessibilityVisibility(.init(adding: visibility))
    }
}

// MARK: - View + accessibilityHidden

@available(OpenSwiftUI_v6_0, *)
extension View {
    /// Specifies whether to hide this view from system accessibility features.
    ///
    /// - Parameters:
    ///   - hidden: Whether to hide this view from accessibility features.
    ///   - isEnabled: If true the accessibility hidden state is applied;
    ///     otherwise the accessibility hidden state is unchanged.
    nonisolated public func accessibilityHidden(
        _ hidden: Bool,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibilityVisibility(.init(hidden: isEnabled ? hidden : nil))
    }
}

@available(OpenSwiftUI_v6_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    /// Specifies whether to hide this view from system accessibility features.
    ///
    /// - Parameters:
    ///   - hidden: Whether to hide this view from accessibility features.
    ///   - isEnabled: If true the accessibility hidden state is applied;
    ///     otherwise the accessibility hidden state is unchanged.
    nonisolated public func accessibilityHidden(
        _ hidden: Bool,
        isEnabled: Bool
    ) -> ModifiedContent<Content, Modifier> {
        accessibilityVisibility(.init(hidden: isEnabled ? hidden : nil))
    }
}

@available(OpenSwiftUI_v2_0, *)
extension View {
    /// Specifies whether to hide this view from system accessibility features.
    nonisolated public func accessibilityHidden(_ hidden: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        hidden ? accessibilityAddVisibility(.hidden) : accessibilityVisibility(.init(removing: .hidden))
    }
}

@available(OpenSwiftUI_v2_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    /// Specifies whether to hide this view from system accessibility features.
    nonisolated public func accessibilityHidden(_ hidden: Bool) -> ModifiedContent<Content, Modifier> {
        hidden ? accessibilityAddVisibility(.hidden) : accessibilityVisibility(.init(removing: .hidden))
    }
}

@_spi(Private)
@available(OpenSwiftUI_v5_1, *)
extension View {
    @available(iOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:isEnabled:)")
    @available(macOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:isEnabled:)")
    @available(tvOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:isEnabled:)")
    @available(watchOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:isEnabled:)")
    @available(visionOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:isEnabled:)")
    @_disfavoredOverload
    nonisolated public func accessibilityHidden(_ hidden: Bool?) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibilityVisibility(.init(hidden: hidden))
    }
}

@_spi(Private)
@available(OpenSwiftUI_v5_1, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    @available(iOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:isEnabled:)")
    @available(macOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:isEnabled:)")
    @available(tvOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:isEnabled:)")
    @available(watchOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:isEnabled:)")
    @available(visionOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:isEnabled:)")
    @_disfavoredOverload
    nonisolated public func accessibilityHidden(_ hidden: Bool?) -> ModifiedContent<Content, Modifier> {
        accessibilityVisibility(.init(hidden: hidden))
    }
}

// MARK: - View + accessibilityHidden (Deprecated)

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Specifies whether to hide this view from system accessibility features.
    @available(iOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:)")
    @available(macOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:)")
    @available(tvOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:)")
    @available(watchOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:)")
    @available(visionOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:)")
    nonisolated public func accessibility(hidden: Bool) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibilityHidden(hidden)
    }
}

@available(OpenSwiftUI_v1_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    /// Specifies whether to hide this view from system accessibility features.
    @available(iOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:)")
    @available(macOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:)")
    @available(tvOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:)")
    @available(watchOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:)")
    @available(visionOS, deprecated: 100000.0, renamed: "accessibilityHidden(_:)")
    nonisolated public func accessibility(hidden: Bool) -> ModifiedContent<Content, Modifier> {
        accessibilityHidden(hidden)
    }
}

private extension AccessibilityVisibilityStorage {
    init(hidden: Bool?) {
        self.init(
            adding: hidden == true ? .hidden : [],
            removing: hidden == false ? .hidden : []
        )
    }
}

// MARK: - AccessibilityVisibilityStorageProxy

@_spi(Ultraviolet)
@available(OpenSwiftUI_v3_0, *)
public struct AccessibilityVisibilityStorageProxy: Equatable, Hashable, Codable {
    var value: AccessibilityVisibilityStorage

    public init() {
        value = .init()
    }

    public var isElement: Bool? {
        value[.element]
    }

    public var isContainer: Bool? {
        value[.container]
    }

    public var resolvesToHidden: Bool {
        value.resolvesToHidden
    }

    public var isDefault: Bool {
        value.isDefault
    }
}

@_spi(Ultraviolet)
@available(*, unavailable)
extension AccessibilityVisibilityStorageProxy: Sendable {}

// MARK: - DisableAccessibilityNodesModifier

private struct DisableAccessibilityNodesModifier: ViewInputsModifier {
    nonisolated static func _makeViewInputs(
        modifier: _GraphValue<Self>,
        inputs: inout _ViewInputs
    ) {
        inputs.preferences.remove(AccessibilityNodesKey.self)
    }
}
