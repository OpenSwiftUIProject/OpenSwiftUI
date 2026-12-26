//
//  EntryMacro.swift
//  OpenSwiftUIMacros

package import SwiftSyntax
package import SwiftSyntaxMacros

package struct EntryMacro: AccessorMacro, PeerMacro {
    private enum EntryKind {
        case environmentValues
        case transaction
        case containerValues
        case focusedValues

        var keyProtocolName: String {
            switch self {
            case .environmentValues:
                "OpenSwiftUICore.EnvironmentKey"
            case .transaction:
                "OpenSwiftUICore.TransactionKey"
            case .containerValues:
                "OpenSwiftUICore.ContainerValueKey"
            case .focusedValues:
                "OpenSwiftUI.FocusedValueKey"
            }
        }
    }

    private static func entryKind(in context: some MacroExpansionContext) throws -> EntryKind {
        let enclosingDecl = context.lexicalContext.first { !$0.is(IfConfigDeclSyntax.self) }
        guard let extensionDecl = enclosingDecl?.as(ExtensionDeclSyntax.self),
              let kind = entryKind(for: extensionDecl.extendedType) else {
            throw MacroExpansionErrorMessage(
                "'@Entry' macro can only attach to var declarations inside extensions of EnvironmentValues, Transaction, ContainerValues, or FocusedValues"
            )
        }
        return kind
    }

    private static func entryKind(for type: TypeSyntax) -> EntryKind? {
        let typeName: String
        let moduleName: String?

        if let identifierType = type.as(IdentifierTypeSyntax.self) {
            typeName = identifierType.name.text
            moduleName = nil
        } else if let memberType = type.as(MemberTypeSyntax.self),
                  let baseIdentifier = memberType.baseType.as(IdentifierTypeSyntax.self) {
            moduleName = baseIdentifier.name.text
            typeName = memberType.name.text
        } else {
            return nil
        }

        switch typeName {
        case "EnvironmentValues":
            guard moduleName == nil || moduleName == "OpenSwiftUI" || moduleName == "OpenSwiftUICore" else {
                return nil
            }
            return .environmentValues
        case "Transaction":
            guard moduleName == nil || moduleName == "OpenSwiftUI" || moduleName == "OpenSwiftUICore" else {
                return nil
            }
            return .transaction
        case "ContainerValues":
            guard moduleName == nil || moduleName == "OpenSwiftUI" || moduleName == "OpenSwiftUICore" else {
                return nil
            }
            return .containerValues
        case "FocusedValues":
            guard moduleName == nil || moduleName == "OpenSwiftUI" else {
                return nil
            }
            return .focusedValues
        default:
            return nil
        }
    }

    package static func expansion(
        of node: AttributeSyntax,
        providingAccessorsOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [AccessorDeclSyntax] {
        guard let varDecl = declaration.as(VariableDeclSyntax.self),
              let binding = varDecl.bindings.first,
              let identifier = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier else {
            throw MacroExpansionErrorMessage("@Entry can only be applied to stored properties")
        }

        // Check that we have either a type annotation OR an initializer (for type inference)
        let hasType = binding.typeAnnotation?.type != nil
        let hasInitializer = binding.initializer != nil

        guard hasType || hasInitializer else {
            throw MacroExpansionErrorMessage("@Entry requires either a type annotation or an initial value")
        }

        let identifierText = identifier.text
        let keyName = "__Key_\(identifierText)"

        return [
            AccessorDeclSyntax(
                accessorSpecifier: .keyword(.get),
                body: CodeBlockSyntax {
                    "self[\(raw: keyName).self]"
                }
            ),
            AccessorDeclSyntax(
                accessorSpecifier: .keyword(.set),
                body: CodeBlockSyntax {
                    "self[\(raw: keyName).self] = newValue"
                }
            )
        ]
    }

    package static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        guard let varDecl = declaration.as(VariableDeclSyntax.self),
              let binding = varDecl.bindings.first,
              let identifier = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier else {
            throw MacroExpansionErrorMessage("@Entry requires a property with valid identifier")
        }

        let kind = try entryKind(in: context)
        let identifierText = identifier.text
        let keyName = "__Key_\(identifierText)"

        if kind == .focusedValues {
            guard let optionalType = binding.typeAnnotation?.type.as(OptionalTypeSyntax.self) else {
                throw MacroExpansionErrorMessage("custom 'FocusedValues' property must be Optional")
            }

            if let initializer = binding.initializer,
               !initializer.value.is(NilLiteralExprSyntax.self) {
                throw MacroExpansionErrorMessage("default value for custom 'FocusedValues' property must be 'nil'")
            }

            let keyStruct = StructDeclSyntax(
                modifiers: [DeclModifierSyntax(name: .keyword(.private))],
                name: .identifier(keyName),
                inheritanceClause: InheritanceClauseSyntax {
                    InheritedTypeSyntax(type: IdentifierTypeSyntax(name: .identifier(kind.keyProtocolName)))
                }
            ) {
                TypeAliasDeclSyntax(
                    name: .identifier("Value"),
                    initializer: TypeInitializerClauseSyntax(
                        value: optionalType.wrappedType.trimmed
                    )
                )
            }

            return [DeclSyntax(keyStruct)]
        }

        // Determine default value
        let defaultValue: ExprSyntax

        if let initializer = binding.initializer {
            // Has initializer - use the initializer value
            defaultValue = initializer.value
        } else if let explicitType = binding.typeAnnotation?.type {
            // Only type annotation, no initializer
            // Check if it's optional type - if so, default to nil
            if explicitType.is(OptionalTypeSyntax.self) {
                defaultValue = ExprSyntax(NilLiteralExprSyntax())
            } else {
                throw MacroExpansionErrorMessage("@Entry requires an initial value for non-optional types")
            }
        } else {
            throw MacroExpansionErrorMessage("@Entry requires either a type annotation or an initial value")
        }

        let keyStruct = StructDeclSyntax(
            modifiers: [DeclModifierSyntax(name: .keyword(.private))],
            name: .identifier(keyName),
            inheritanceClause: InheritanceClauseSyntax {
                InheritedTypeSyntax(type: IdentifierTypeSyntax(name: .identifier(kind.keyProtocolName)))
            }
        ) {
            // Create the variable declaration
            let patternBinding = PatternBindingSyntax(
                pattern: IdentifierPatternSyntax(identifier: .identifier("defaultValue")),
                typeAnnotation: binding.typeAnnotation,
                initializer: InitializerClauseSyntax(
                    equal: .equalToken(),
                    value: defaultValue
                )
            )

            VariableDeclSyntax(
                attributes: AttributeListSyntax([
                    AttributeListSyntax.Element(
                        AttributeSyntax(
                            atSign: .atSignToken(),
                            attributeName: IdentifierTypeSyntax(name: .identifier("__EntryDefaultValue"))
                        )
                    )
                ]),
                modifiers: [DeclModifierSyntax(name: .keyword(.static))],
                bindingSpecifier: .keyword(.var),
                bindings: PatternBindingListSyntax([patternBinding])
            )
        }

        return [DeclSyntax(keyStruct)]
    }
}

package struct MacroExpansionErrorMessage: Error, CustomStringConvertible {
    package let description: String

    package init(_ description: String) {
        self.description = description
    }
}
