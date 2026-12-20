//
//  Layout+Accessibility.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: BD5DB579992638706C312416A6669149 (SwiftUICore?)

// MARK: - LayoutAccessibilityProvider

package protocol LayoutAccessibilityProvider {
    static func makeAccessibility(
        inputs: _ViewInputs,
        outputs: inout _ViewOutputs
    )
}

// MARK: - EmptyLayoutAccessibilityProvider

struct EmptyLayoutAccessibilityProvider: LayoutAccessibilityProvider {
    static func makeAccessibility(
        inputs _: _ViewInputs,
        outputs _: inout _ViewOutputs
    ) {}
}

// MARK: - LayoutAccessibilityProviderKey

extension _GraphInputs {
    private struct LayoutAccessibilityProviderKey: GraphInput {
        static let defaultValue: any LayoutAccessibilityProvider.Type = EmptyLayoutAccessibilityProvider.self
    }

    package var layoutAccessibilityProvider: any LayoutAccessibilityProvider.Type {
        get { self[LayoutAccessibilityProviderKey.self] }
        set { self[LayoutAccessibilityProviderKey.self] = newValue }
    }
}

extension _ViewInputs {
    package var layoutAccessibilityProvider: any LayoutAccessibilityProvider.Type {
        get { base.layoutAccessibilityProvider }
        set { base.layoutAccessibilityProvider = newValue }
    }
}
