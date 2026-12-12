//
//  MenuButtonStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: CA9535B38752C6CB9E58374E8F0AD838 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - MenuButtonStyle

/// A custom specification for the appearance and interaction of a `MenuButton`.
@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Use `MenuStyle` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public protocol MenuButtonStyle {
    associatedtype _Body: View

    @ViewBuilder
    func _body(configuration: Self._Configuration) -> Self._Body

    typealias _Configuration = _MenuButtonStyleConfiguration
}

// MARK: - _MenuButtonStyleConfiguration

@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Use `MenuStyle.Configuration` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct _MenuButtonStyleConfiguration {
    @MainActor
    @preconcurrency
    public struct Label: ViewAlias {
        public typealias Body = Never

        nonisolated package init() {
            _openSwiftUIEmptyStub()
        }
    }

    @MainActor
    @preconcurrency
    public struct Content: ViewAlias {
        public typealias Body = Never

        nonisolated package init() {
            _openSwiftUIEmptyStub()
        }
    }

    public var label: Label
    public var content: Content

    nonisolated public init() {
        self.label = Label()
        self.content = Content()
    }
}

@available(*, unavailable)
extension _MenuButtonStyleConfiguration.Label: Sendable {}

@available(*, unavailable)
extension _MenuButtonStyleConfiguration.Content: Sendable {}

@available(*, unavailable)
extension _MenuButtonStyleConfiguration: Sendable {}

// MARK: - View + menuButtonStyle

@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Use `menuStyle(_:)` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    /// Sets the style for menu buttons within this view.
    nonisolated public func menuButtonStyle<S>(_ style: S) -> some View where S: MenuButtonStyle {
        modifier(MenuButtonStyleWriter(style: style))
    }
}

// MARK: - MenuButtonStyleWriter

@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
struct MenuButtonStyleWriter<Style>: PrimitiveViewModifier, _GraphInputsModifier where Style: MenuButtonStyle {
    var style: Style

    nonisolated static func _makeInputs(modifier: _GraphValue<Self>, inputs: inout _GraphInputs) {
        inputs[MenuButtonStyleInput.self] = AnyStyle(
            type: StyleType<Style>.self,
            attribute: modifier[offset: { .of(&$0.style) }].value.identifier
        )
    }
}

// MARK: - ResolvedMenuButton

@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
struct ResolvedMenuButton: PrimitiveView {
    var configuration: _MenuButtonStyleConfiguration

    nonisolated static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        if let style = inputs[MenuButtonStyleInput.self] {
            return style.type.makeView(view: view, style: style, inputs: inputs)
        } else {
            let body = _GraphValue(StyleBody(view: view.value, style: DefaultMenuButtonStyle()))
            return DefaultMenuButtonStyle._Body.makeDebuggableView(view: body, inputs: inputs)
        }
    }

    nonisolated static func _makeViewList(view: _GraphValue<Self>, inputs: _ViewListInputs) -> _ViewListOutputs {
        if let style = inputs[MenuButtonStyleInput.self] {
            return style.type.makeViewList(view: view, style: style, inputs: inputs)
        } else {
            let body = _GraphValue(StyleBody(view: view.value, style: DefaultMenuButtonStyle()))
            return DefaultMenuButtonStyle._Body.makeDebuggableViewList(view: body, inputs: inputs)
        }
    }

    private struct StyleBody<Style>: Rule where Style: MenuButtonStyle {
        @Attribute var view: ResolvedMenuButton
        var style: Style

        var value: Style._Body {
            style._body(configuration: view.configuration)
        }
    }
}

// MARK: - MenuButtonStyleInput

@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
private struct AnyStyle {
    var type: any AnyStyleType.Type
    var attribute: AnyAttribute
}

@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
private protocol AnyStyleType {
    static func makeView(
        view: _GraphValue<ResolvedMenuButton>,
        style: AnyStyle,
        inputs: _ViewInputs
    ) -> _ViewOutputs

    static func makeViewList(
        view: _GraphValue<ResolvedMenuButton>,
        style: AnyStyle,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs
}

@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
private struct StyleType<Style>: AnyStyleType where Style: MenuButtonStyle {
    static func makeView(
        view: _GraphValue<ResolvedMenuButton>,
        style: AnyStyle,
        inputs: _ViewInputs
    ) -> _ViewOutputs {
        let body = _GraphValue(
            StyleTypeBody<Style>(
                view: view.value,
                style: Attribute(identifier: style.attribute)
            )
        )
        return Style._Body.makeDebuggableView(view: body, inputs: inputs)
    }

    static func makeViewList(
        view: _GraphValue<ResolvedMenuButton>,
        style: AnyStyle,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs {
        let body = _GraphValue(
            StyleTypeBody<Style>(
                view: view.value,
                style: Attribute(identifier: style.attribute)
            )
        )
        return Style._Body.makeDebuggableViewList(view: body, inputs: inputs)
    }
}

@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
private struct StyleTypeBody<Style>: Rule where Style: MenuButtonStyle {
    @Attribute var view: ResolvedMenuButton
    @Attribute var style: Style

    var value: Style._Body {
        style._body(configuration: view.configuration)
    }
}

@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
private struct MenuButtonStyleInput: ViewInput {
    static let defaultValue: AnyStyle? = nil
}
