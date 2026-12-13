//
//  ToolbarCustomizationOptions.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: D8F8B35B8E1C27D674C1EB157F00472F (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - ToolbarCustomizationOptions

/// Options that influence the default customization behavior of
/// customizable toolbar content.
///
/// Use this type in conjunction with the
/// ``CustomizableToolbarContent/defaultCustomization(_:options:)`` modifier.
@available(OpenSwiftUI_v4_0, *)
public struct ToolbarCustomizationOptions: OptionSet, Sendable {
    public var rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    /// Configures default customizable toolbar content to always be
    /// present in the toolbar.
    ///
    /// In iOS, default customizable toolbar content have the option of always
    /// being available in the toolbar regardless of the customization status
    /// of the user. These items will always be in the overflow menu of the
    /// toolbar. Users can customize whether the items are present as controls
    /// in the toolbar itself but will still always be able to access the item
    /// if they remove it from the toolbar itself.
    ///
    /// Consider using this for items that users should always be able to
    /// access, but may not be important enough to always occupy space in
    /// the toolbar itself.
    public static var alwaysAvailable: Self { Self(rawValue: 1 << 0) }
}

// MARK: - CustomizableToolbarContent + defaultCustomization

@available(OpenSwiftUI_v2_0, *)
extension CustomizableToolbarContent {
    /// Configures the way customizable toolbar items with the default
    /// behavior behave.
    ///
    /// Default customizable items support a variety of edits by the user.
    /// * A user can add an item that is not in the toolbar.
    /// * A user can remove an item that is in the toolbar.
    /// * A user can move an item within the toolbar.
    ///
    /// By default, all default customizable items will be initially
    /// present in the toolbar. Provide a value of
    /// ``Visibility/hidden`` to this modifier to specify that items should
    /// initially be hidden from the user, and require them to add those items
    /// to the toolbar if desired.
    ///
    ///     ContentView()
    ///         .toolbar(id: "main") {
    ///             ToolbarItem(id: "new") {
    ///                 // new button here
    ///             }
    ///             .defaultCustomization(.hidden)
    ///         }
    ///
    /// You can ensure that the user can always use an item with default
    /// customizability, even if it's removed from the customizable toolbar. To
    /// do this, provide the ``ToolbarCustomizationOptions/alwaysAvailable``
    /// option. These items will remain in the overflow if the user removes them
    /// from the toolbar.
    ///
    /// Provide a value of ``ToolbarCustomizationOptions/alwaysAvailable`` to
    /// the options parameter of this modifier to receive this behavior.
    ///
    ///     ContentView()
    ///         .toolbar(id: "main") {
    ///             ToolbarItem(id: "new") {
    ///                 // new button here
    ///             }
    ///             .defaultCustomization(options: .alwaysAvailable)
    ///         }
    ///
    /// - Parameters:
    ///   - defaultVisibility: The default visibility of toolbar content
    ///     with the default customization behavior.
    ///   - options: The customization options to configure the behavior
    ///     of toolbar content with the default customization behavior.
    @available(OpenSwiftUI_v4_0, *)
    public func defaultCustomization(
        _ defaultVisibility: Visibility = .automatic,
        options: ToolbarCustomizationOptions = []
    ) -> some CustomizableToolbarContent {
        modifier(CustomizationOptionsModifier(visibility: defaultVisibility, options: options))
    }

    @available(OpenSwiftUI_v4_0, *)
    @available(iOS, deprecated: 16.0, message: "Please provide either a visibility or customization options")
    @available(macOS, deprecated: 13.0, message: "Please provide either a visibility or customization options")
    @available(tvOS, deprecated: 16.0, message: "Please provide either a visibility or customization options")
    @available(watchOS, deprecated: 9.0, message: "Please provide either a visibility or customization options")
    public func defaultCustomization() -> some CustomizableToolbarContent {
        self
    }
}

// MARK: - CustomizationOptionsModifier

@available(OpenSwiftUI_v4_0, *)
private struct CustomizationOptionsModifier: PrimitiveToolbarContentModifier {
    var visibility: Visibility?
    var options: ToolbarCustomizationOptions?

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
        @Attribute var modifier: CustomizationOptionsModifier

        var value: EnvironmentValues {
            var environment = environment
            if let visibility = modifier.visibility {
                environment[ToolbarCustomizationVisibilityKey.self] = visibility
            }
            if let options = modifier.options {
                environment[ToolbarCustomizationOptionsKey.self] = options
            }
            return environment
        }
    }
}

// MARK: - EnvironmentValues + ToolbarCustomizationOptions

private struct ToolbarCustomizationVisibilityKey: EnvironmentKey {
    static let defaultValue: Visibility = .automatic
}

@available(OpenSwiftUI_v4_0, *)
private struct ToolbarCustomizationOptionsKey: EnvironmentKey {
    static let defaultValue: ToolbarCustomizationOptions = []
}

extension EnvironmentValues {
    var toolbarCustomizationVisibility: Visibility {
        get { self[ToolbarCustomizationVisibilityKey.self] }
        set { self[ToolbarCustomizationVisibilityKey.self] = newValue }
    }

    @available(OpenSwiftUI_v4_0, *)
    var toolbarCustomizationOptions: ToolbarCustomizationOptions {
        get { self[ToolbarCustomizationOptionsKey.self] }
        set { self[ToolbarCustomizationOptionsKey.self] = newValue }
    }
}

extension CachedEnvironment.ID {
    static let toolbarCustomizationVisibility = CachedEnvironment.ID()
    static let toolbarCustomizationOptions = CachedEnvironment.ID()
}

extension _GraphInputs {
    var toolbarCustomizationVisibility: Attribute<Visibility> {
        mapEnvironment(id: .toolbarCustomizationVisibility, \.toolbarCustomizationVisibility)
    }

    @available(OpenSwiftUI_v4_0, *)
    var toolbarCustomizationOptions: Attribute<ToolbarCustomizationOptions> {
        mapEnvironment(id: .toolbarCustomizationOptions, \.toolbarCustomizationOptions)
    }
}
