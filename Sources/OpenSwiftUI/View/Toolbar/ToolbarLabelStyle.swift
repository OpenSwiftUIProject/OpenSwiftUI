//
//  ToolbarLabelStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: DFC2CC0380D4FDF398CFC17360E385A2 (SwiftUI)

#if os(macOS)
import AppKit
import OpenAttributeGraphShims
#endif
public import OpenSwiftUICore

// MARK: - ToolbarLabelStyle

/// The label style of a toolbar.
///
/// Use this type in conjunction with modifiers like ``Scene/windowToolbarLabelStyle(fixed:)``
/// and ``Scene/windowToolbarLabelStyle(_:)`` to customize the appearance of window toolbars
/// managed by OpenSwiftUI.
@available(OpenSwiftUI_v6_0, *)
public struct ToolbarLabelStyle: Sendable, Equatable {
    enum Role: Int, Hashable, Sendable {
        case automatic = 5
        case titleAndIcon = 6
        case iconOnly = 7
        case titleOnly = 8
    }

    var role: Role

    /// The automatic label style. The toolbar will use a labelStyle that best fits
    /// the `Scene` it is applied to.
    public static var automatic: ToolbarLabelStyle {
        ToolbarLabelStyle(role: .automatic)
    }

    /// The title and icon label style. The toolbar contents will display both a control and title
    @available(iOS, unavailable)
    @available(watchOS, unavailable)
    @available(tvOS, unavailable)
    public static var titleAndIcon: ToolbarLabelStyle {
        ToolbarLabelStyle(role: .titleAndIcon)
    }

    /// The icon only label style. The toolbar contents will only display the control
    @available(iOS, unavailable)
    @available(watchOS, unavailable)
    @available(tvOS, unavailable)
    public static var iconOnly: ToolbarLabelStyle {
        ToolbarLabelStyle(role: .iconOnly)
    }

    /// The title only label style. The toolbar contents will only display the title
    @available(iOS, unavailable)
    @available(watchOS, unavailable)
    @available(tvOS, unavailable)
    public static var titleOnly: ToolbarLabelStyle {
        ToolbarLabelStyle(role: .titleOnly)
    }
}

// MARK: - ToolbarLabelStyle.Data

extension ToolbarLabelStyle {
    enum Data: Equatable {
        case fixed(ToolbarLabelStyle)
        case variable(Binding<ToolbarLabelStyle>)

        static func == (lhs: Data, rhs: Data) -> Bool {
            switch (lhs, rhs) {
            case let (.fixed(lhs), .fixed(rhs)):
                lhs == rhs
            case let (.variable(lhs), .variable(rhs)):
                lhs.wrappedValue == rhs.wrappedValue
            default:
                false
            }
        }

        #if os(macOS)
        var displayMode: NSToolbar.DisplayMode {
            let style: ToolbarLabelStyle
            switch self {
            case let .fixed(value):
                style = value
            case let .variable(binding):
                style = binding.wrappedValue
            }
            switch style.role {
            case .automatic:
                return .iconOnly
            case .titleAndIcon:
                return .iconAndLabel
            case .iconOnly:
                return .iconOnly
            case .titleOnly:
                return .labelOnly
            }
        }
        #endif
    }
}

// MARK: - Scene + windowToolbarLabelStyle

@available(OpenSwiftUI_v6_0, *)
extension Scene {
    /// Sets the label style of items in a toolbar.
    ///
    /// Use this modifier to set a static ``ToolbarLabelStyle`` the toolbar should use. The style will
    /// not be configurable by the user.
    ///
    ///         @main
    ///         struct MyApp: App {
    ///             var body: some Scene {
    ///                 WindowGroup {
    ///                     ContentView()
    ///                         .toolbar(id: "browserToolbar") {
    ///                             ...
    ///                         }
    ///                 }
    ///                 .windowToolbarLabelStyle(fixed: .iconOnly)
    ///             }
    ///         }
    ///
    /// - Parameter fixed: The toolbar label style to apply.
    nonisolated public func windowToolbarLabelStyle(
        fixed: ToolbarLabelStyle
    ) -> some Scene {
        #if os(macOS)
        ModifiedContent(content: self, modifier: WindowToolbarLabelStyleModifier(labelStyle: .fixed(fixed)))
        #else
        self
        #endif
    }

    /// Sets the label style of items in a toolbar and enables user customization.
    ///
    /// Use this modifier to bind a ``ToolbarLabelStyle`` to ``AppStorage``.
    /// The toolbar will default to the label style specified but will also be user configurable.
    ///
    ///         @main
    ///         struct MyApp: App {
    ///             @AppStorage("ToolbarLabelStyle")
    ///             private var labelStyle: ToolbarLabelStyle = .iconOnly
    ///
    ///             var body: some Scene {
    ///                 WindowGroup {
    ///                     ContentView()
    ///                         .toolbar(id: "browserToolbar") {
    ///                             ...
    ///                         }
    ///                 }
    ///                 .windowToolbarLabelStyle($labelStyle)
    ///             }
    ///         }
    ///
    /// - Parameter toolbarLabelStyle: The label style to apply.
    nonisolated public func windowToolbarLabelStyle(
        _ toolbarLabelStyle: Binding<ToolbarLabelStyle>
    ) -> some Scene {
        #if os(macOS)
        ModifiedContent(content: self, modifier: WindowToolbarLabelStyleModifier(labelStyle: .variable(toolbarLabelStyle)))
        #else
        self
        #endif
    }
}

// MARK: - EnvironmentValues + toolbarLabelStyle

@available(OpenSwiftUI_v6_0, *)
extension EnvironmentValues {
    private struct ToolbarLabelStyleKey: EnvironmentKey {
        static var defaultValue: ToolbarLabelStyle? { nil }
    }

    /// The label style to apply to controls within a toolbar.
    ///
    /// The default is `nil` for items outside the window toolbar.
    public internal(set) var toolbarLabelStyle: ToolbarLabelStyle? {
        get { self[ToolbarLabelStyleKey.self] }
        set { self[ToolbarLabelStyleKey.self] = newValue }
    }
}

// MARK: - WindowToolbarLabelStyleModifier

#if os(macOS)
private struct WindowToolbarLabelStyleModifier: PrimitiveSceneModifier, _GraphInputsModifier {
    var labelStyle: ToolbarLabelStyle.Data

    static func _makeInputs(modifier: _GraphValue<Self>, inputs: inout _GraphInputs) {
        inputs.environment = Attribute(
            ChildEnvironment(
                labelStyle: modifier[offset: { .of(&$0.labelStyle) }].value,
                environment: inputs.environment
            )
        )
    }

    struct ChildEnvironment: Rule {
        @Attribute var labelStyle: ToolbarLabelStyle.Data
        @Attribute var environment: EnvironmentValues

        var value: EnvironmentValues {
            var env = environment
            env.windowToolbarConfiguration.labelStyle = labelStyle
            return env
        }
    }
}
#endif
