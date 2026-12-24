//
//  EffectiveFormStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

import OpenSwiftUICore

// MARK: - EffectiveFormStyle

struct EffectiveFormStyle: Equatable {
    var baseType: ObjectIdentifier

    var isGroupedForm: Bool {
        // TODO: Compare baseType == ObjectIdentifier(GroupedFormStyle.self) once GroupedFormStyle is implemented.
        false
    }
}

// MARK: - EffectiveFormStyleKey

struct EffectiveFormStyleKey: EnvironmentKey {
    static let defaultValue: EffectiveFormStyle? = nil
}

extension EnvironmentValues {
    var effectiveFormStyle: EffectiveFormStyle? {
        get { self[EffectiveFormStyleKey.self] }
        set { self[EffectiveFormStyleKey.self] = newValue }
    }
}
