//
//  TextInputValidation.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 0274EEF61D87CBCF25005203B3263CA6 (SwiftUI)

import OpenSwiftUICore

// MARK: - TextInputValidation

protocol TextInputValidation {
    func validate(_ string: String) -> Bool
}

// MARK: - CustomTextInputValidation

private struct CustomTextInputValidation: TextInputValidation {
    var block: (String) -> Bool

    func validate(_ string: String) -> Bool {
        block(string)
    }
}

// MARK: - TextInputValidationKey

private struct TextInputValidationKey: EnvironmentKey {
    static let defaultValue: (any TextInputValidation)? = nil
}

extension EnvironmentValues {
    var textInputValidation: (any TextInputValidation)? {
        get { self[TextInputValidationKey.self] }
        set { self[TextInputValidationKey.self] = newValue }
    }
}
