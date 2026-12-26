//
//  EntryMacroTests.swift
//  OpenSwiftUIMacrosTests

import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest

#if canImport(OpenSwiftUIMacros)
import OpenSwiftUIMacros

private let testMacros: [String: Macro.Type] = [
    "Entry": EntryMacro.self,
    "__EntryDefaultValue": EntryDefaultValueMacro.self,
]

private let testEntryMacros: [String: Macro.Type] = [
    "Entry": EntryMacro.self,
]

final class EntryMacroTests: XCTestCase {
    func testEntryMacroExpansion() {
        assertMacroExpansion(
            """
            extension EnvironmentValues {
                @Entry var myCustomValue: String = "Default value"
            }
            """,
            expandedSource:
            """
            extension EnvironmentValues {
                var myCustomValue: String {
                    get {
                        self[__Key_myCustomValue.self]
                    }
                    set {
                        self[__Key_myCustomValue.self] = newValue
                    }
                }

                private struct __Key_myCustomValue: OpenSwiftUICore.EnvironmentKey {
                    static var defaultValue: String {
                        get {
                            "Default value"
                        }
                    }
                }
            }
            """,
            macros: testMacros
        )
        assertMacroExpansion(
            """
            extension EnvironmentValues {
                @Entry var myCustomValue: String = "Default value"
            }
            """,
            expandedSource:
            """
            extension EnvironmentValues {
                var myCustomValue: String {
                    get {
                        self[__Key_myCustomValue.self]
                    }
                    set {
                        self[__Key_myCustomValue.self] = newValue
                    }
                }

                private struct __Key_myCustomValue: OpenSwiftUICore.EnvironmentKey {
                    @__EntryDefaultValue static var defaultValue: String = "Default value"
                }
            }
            """,
            macros: testEntryMacros
        )
    }

    func testEntryMacroExpansionWithIntType() {
        assertMacroExpansion(
            """
            extension EnvironmentValues {
                @Entry var intValue: Int = 42
            }
            """,
            expandedSource:
            """
            extension EnvironmentValues {
                var intValue: Int {
                    get {
                        self[__Key_intValue.self]
                    }
                    set {
                        self[__Key_intValue.self] = newValue
                    }
                }

                private struct __Key_intValue: OpenSwiftUICore.EnvironmentKey {
                    static var defaultValue: Int {
                        get {
                            42
                        }
                    }
                }
            }
            """,
            macros: testMacros
        )
    }

    func testEntryDefaultValueMacroExpansion() {
        assertMacroExpansion(
            """
            @__EntryDefaultValue
            static var defaultValue: String = "Default value"
            """,
            expandedSource:
            """
            static var defaultValue: String {
                get {
                    "Default value"
                }
            }
            """,
            macros: testMacros
        )
    }

    func testEntryMacroWithInferredType() {
        assertMacroExpansion(
            """
            extension EnvironmentValues {
                @Entry var inferType = 0
            }
            """,
            expandedSource:
            """
            extension EnvironmentValues {
                var inferType {
                    get {
                        self[__Key_inferType.self]
                    }
                    set {
                        self[__Key_inferType.self] = newValue
                    }
                }

                private struct __Key_inferType: OpenSwiftUICore.EnvironmentKey {
                    static var defaultValue {
                        get {
                            0
                        }
                    }
                }
            }
            """,
            macros: testMacros
        )
    }

    func testEntryMacroWithOptionalType() {
        assertMacroExpansion(
            """
            extension EnvironmentValues {
                @Entry var optionalType: Int?
            }
            """,
            expandedSource:
            """
            extension EnvironmentValues {
                var optionalType: Int? {
                    get {
                        self[__Key_optionalType.self]
                    }
                    set {
                        self[__Key_optionalType.self] = newValue
                    }
                }

                private struct __Key_optionalType: OpenSwiftUICore.EnvironmentKey {
                    static var defaultValue: Int? {
                        get {
                            nil
                        }
                    }
                }
            }
            """,
            macros: testMacros
        )
    }

    func testEntryMacroWithCustomTypeInference() {
        assertMacroExpansion(
            """
            struct CustomType {}

            extension EnvironmentValues {
                @Entry var inferCustomType = CustomType()
            }
            """,
            expandedSource:
            """
            struct CustomType {}

            extension EnvironmentValues {
                var inferCustomType {
                    get {
                        self[__Key_inferCustomType.self]
                    }
                    set {
                        self[__Key_inferCustomType.self] = newValue
                    }
                }

                private struct __Key_inferCustomType: OpenSwiftUICore.EnvironmentKey {
                    static var defaultValue {
                        get {
                            CustomType()
                        }
                    }
                }
            }
            """,
            macros: testMacros
        )
    }

    func testEntryMacroWithMemberFunctionCallInference() {
        assertMacroExpansion(
            """
            extension EnvironmentValues {
                @Entry var custom = A.B()
            }
            enum A {
                static func B() -> C { .init() }
            }
            """,
            expandedSource:
            """
            extension EnvironmentValues {
                var custom {
                    get {
                        self[__Key_custom.self]
                    }
                    set {
                        self[__Key_custom.self] = newValue
                    }
                }

                private struct __Key_custom: OpenSwiftUICore.EnvironmentKey {
                    static var defaultValue {
                        get {
                            A.B()
                        }
                    }
                }
            }
            enum A {
                static func B() -> C { .init() }
            }
            """,
            macros: testMacros
        )
        assertMacroExpansion(
            """
            extension EnvironmentValues {
                @Entry var custom = A.B()
            }
            enum A {
                static func B() -> C { .init() }
            }
            """,
            expandedSource:
            """
            extension EnvironmentValues {
                var custom {
                    get {
                        self[__Key_custom.self]
                    }
                    set {
                        self[__Key_custom.self] = newValue
                    }
                }

                private struct __Key_custom: OpenSwiftUICore.EnvironmentKey {
                    @__EntryDefaultValue static var defaultValue = A.B()
                }
            }
            enum A {
                static func B() -> C { .init() }
            }
            """,
            macros: testEntryMacros
        )
    }

    func testEntryMacroWithFocusedValues() {
        assertMacroExpansion(
            """
            extension FocusedValues {
                @Entry var exportedServiceItem: ServiceItemHandler?
            }
            """,
            expandedSource:
            """
            extension FocusedValues {
                var exportedServiceItem: ServiceItemHandler? {
                    get {
                        self[__Key_exportedServiceItem.self]
                    }
                    set {
                        self[__Key_exportedServiceItem.self] = newValue
                    }
                }

                private struct __Key_exportedServiceItem: OpenSwiftUI.FocusedValueKey {
                    typealias Value = ServiceItemHandler
                }
            }
            """,
            macros: testMacros
        )
        assertMacroExpansion(
            """
            extension OpenSwiftUI.FocusedValues {
                @Entry var handler: (() -> Void)? = nil
            }
            """,
            expandedSource:
            """
            extension OpenSwiftUI.FocusedValues {
                var handler: (() -> Void)? {
                    get {
                        self[__Key_handler.self]
                    }
                    set {
                        self[__Key_handler.self] = newValue
                    }
                }

                private struct __Key_handler: OpenSwiftUI.FocusedValueKey {
                    typealias Value = (() -> Void)
                }
            }
            """,
            macros: testMacros
        )
    }

    func testEntryMacroWithFocusedValuesDiagnostics() {
        assertMacroExpansion(
            """
            extension FocusedValues {
                @Entry var invalid: Int = 0
            }
            """,
            expandedSource:
            """
            extension FocusedValues {
                var invalid: Int {
                    get {
                        self[__Key_invalid.self]
                    }
                    set {
                        self[__Key_invalid.self] = newValue
                    }
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "custom 'FocusedValues' property must be Optional",
                    line: 2,
                    column: 5
                )
            ],
            macros: testMacros
        )
        assertMacroExpansion(
            """
            extension FocusedValues {
                @Entry var invalid: Int? = 1
            }
            """,
            expandedSource:
            """
            extension FocusedValues {
                var invalid: Int? {
                    get {
                        self[__Key_invalid.self]
                    }
                    set {
                        self[__Key_invalid.self] = newValue
                    }
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "default value for custom 'FocusedValues' property must be 'nil'",
                    line: 2,
                    column: 5
                )
            ],
            macros: testMacros
        )
    }

    func testEntryMacroWithTransactionAndContainerValues() {
        assertMacroExpansion(
            """
            extension Transaction {
                @Entry var isAnimated: Bool = false
            }
            extension ContainerValues {
                @Entry var label: String?
            }
            """,
            expandedSource:
            """
            extension Transaction {
                var isAnimated: Bool {
                    get {
                        self[__Key_isAnimated.self]
                    }
                    set {
                        self[__Key_isAnimated.self] = newValue
                    }
                }

                private struct __Key_isAnimated: OpenSwiftUICore.TransactionKey {
                    static var defaultValue: Bool {
                        get {
                            false
                        }
                    }
                }
            }
            extension ContainerValues {
                var label: String? {
                    get {
                        self[__Key_label.self]
                    }
                    set {
                        self[__Key_label.self] = newValue
                    }
                }

                private struct __Key_label: OpenSwiftUICore.ContainerValueKey {
                    static var defaultValue: String? {
                        get {
                            nil
                        }
                    }
                }
            }
            """,
            macros: testMacros
        )
    }

    func testEntryMacroWithUnsupportedExtensionDiagnostic() {
        assertMacroExpansion(
            """
            extension Foo {
                @Entry var value: Int = 0
            }
            """,
            expandedSource:
            """
            extension Foo {
                var value: Int {
                    get {
                        self[__Key_value.self]
                    }
                    set {
                        self[__Key_value.self] = newValue
                    }
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(
                    message: "'@Entry' macro can only attach to var declarations inside extensions of EnvironmentValues, Transaction, ContainerValues, or FocusedValues",
                    line: 2,
                    column: 5
                )
            ],
            macros: testMacros
        )
    }
}

#endif
