//
//  AllowPresentationPredicate.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

import OpenSwiftUICore

// MARK: - IsInImmersiveContext

struct IsInImmersiveContext: ViewInputBoolFlag {}

// MARK: - IsInVolumetricContext

struct IsInVolumetricContext: ViewInputBoolFlag {}

// MARK: - AllowPresentationPredicate

struct AllowPresentationPredicate: ViewInputPredicate {
    static func evaluate(inputs: _GraphInputs) -> Bool {
        guard !inputs[IsInVolumetricContext.self],
              !inputs[IsInImmersiveContext.self]
        else {
            Log.externalWarning("Presentations are not currently supported in Volumetric contexts.")
            return false
        }
        return true
    }
}
