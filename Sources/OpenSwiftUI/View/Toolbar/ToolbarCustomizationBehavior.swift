//
//  ToolbarCustomizationBehavior.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: D7F5CC97541271058309F677732081DA (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - ToolbarCustomizationBehavior

/// The customization behavior of customizable toolbar content.
///
/// Customizable toolbar content support different types of customization
/// behaviors. For example, some customizable content may not be removed by
/// the user. Some content may be placed in a toolbar that supports
/// customization overall, but not for that particular content.
///
/// Use this type in conjunction with the
/// ``CustomizableToolbarContent/customizationBehavior(_:)`` modifier.
@available(OpenSwiftUI_v4_0, *)
public struct ToolbarCustomizationBehavior: Sendable {
    enum Role: Hashable, Sendable {
        case `default`
        case reorderable
        case disabled
    }

    var role: Role

    /// The default customization behavior.
    ///
    /// Items with this behavior start in the toolbar and can be
    /// moved or removed from the toolbar by the user.
    public static var `default`: Self { Self(role: .default) }

    /// The reorderable customization behavior.
    ///
    /// Items with this behavior start in the toolbar and can be moved within
    /// the toolbar by the user, but can not be removed from the toolbar.
    public static var reorderable: Self { Self(role: .reorderable) }

    /// The disabled customization behavior.
    ///
    /// Items with this behavior may not be removed or moved by the user.
    /// They will be placed before other customizatable items. Use this
    /// behavior for the most important items that users need for the app
    /// to do common functionality.
    public static var disabled: Self { Self(role: .disabled) }
}

// MARK: - CustomizableToolbarContent + customizationBehavior

@available(OpenSwiftUI_v2_0, *)
extension CustomizableToolbarContent {
    /// Configures the customization behavior of customizable toolbar content.
    ///
    /// Customizable toolbar items support different kinds of customization:
    /// * A user can add an item that is not in the toolbar.
    /// * A user can remove an item that is in the toolbar.
    /// * A user can move an item within the toolbar.
    ///
    /// Based on the customization behavior of the toolbar items, different
    /// edits will be supported.
    ///
    /// Use this modifier to the customization behavior a user can
    /// perform on your toolbar items. In the following example, the
    /// customizable toolbar item supports all of the different kinds of
    /// toolbar customizations and starts in the toolbar.
    ///
    ///     ContentView()
    ///         .toolbar(id: "main") {
    ///             ToolbarItem(id: "new") {
    ///                 // new button here
    ///             }
    ///         }
    ///
    /// You can create an item that can not be removed from the toolbar
    /// or moved within the toolbar by passing a value of
    /// ``ToolbarCustomizationBehavior/disabled`` to this modifier.
    ///
    ///     ContentView()
    ///         .toolbar(id: "main") {
    ///             ToolbarItem(id: "new") {
    ///                 // new button here
    ///             }
    ///             .customizationBehavior(.disabled)
    ///         }
    ///
    /// You can create an item that can not be removed from the toolbar, but
    /// can be moved by passing a value of
    /// ``ToolbarCustomizationBehavior/reorderable``.
    ///
    ///     ContentView()
    ///         .toolbar(id: "main") {
    ///             ToolbarItem(id: "new") {
    ///                 // new button here
    ///             }
    ///             .customizationBehavior(.reorderable)
    ///         }
    ///
    /// - Parameter behavior: The customization behavior of the customizable
    ///   toolbar content.
    @available(OpenSwiftUI_v4_0, *)
    nonisolated public func customizationBehavior(
        _ behavior: ToolbarCustomizationBehavior
    ) -> some CustomizableToolbarContent {
        modifier(CustomizationBehaviorModifier(behavior: behavior))
    }
}

// MARK: - CustomizationBehaviorModifier

@available(OpenSwiftUI_v4_0, *)
private struct CustomizationBehaviorModifier: PrimitiveToolbarContentModifier {
    var behavior: ToolbarCustomizationBehavior

    nonisolated static func _makeToolbar(
        content: _GraphValue<Self>,
        inputs: _ToolbarInputs,
        body: @escaping (_Graph, _ToolbarInputs) -> _ToolbarOutputs
    ) -> _ToolbarOutputs {
        var inputs = inputs
        inputs.base.environment = Attribute(
            ChildEnvironment(
                environment: inputs.base.environment,
                modifier: content.value
            )
        )
        return body(_Graph(), inputs)
    }

    private struct ChildEnvironment: Rule {
        @Attribute var environment: EnvironmentValues
        @Attribute var modifier: CustomizationBehaviorModifier

        var value: EnvironmentValues {
            var environment = environment
            environment[ToolbarCustomizationBehaviorKey.self] = modifier.behavior
            return environment
        }
    }
}

// MARK: - EnvironmentValues + ToolbarCustomizationBehavior

@available(OpenSwiftUI_v4_0, *)
private struct ToolbarCustomizationBehaviorKey: EnvironmentKey {
    static let defaultValue: ToolbarCustomizationBehavior = .default
}

@available(OpenSwiftUI_v4_0, *)
extension EnvironmentValues {
    var toolbarCustomizationBehavior: ToolbarCustomizationBehavior {
        get { self[ToolbarCustomizationBehaviorKey.self] }
        set { self[ToolbarCustomizationBehaviorKey.self] = newValue }
    }
}

extension CachedEnvironment.ID {
    static let toolbarCustomizationBehavior = CachedEnvironment.ID()
}

@available(OpenSwiftUI_v4_0, *)
extension _GraphInputs {
    var toolbarCustomizationBehavior: Attribute<ToolbarCustomizationBehavior> {
        mapEnvironment(id: .toolbarCustomizationBehavior, \.toolbarCustomizationBehavior)
    }
}
