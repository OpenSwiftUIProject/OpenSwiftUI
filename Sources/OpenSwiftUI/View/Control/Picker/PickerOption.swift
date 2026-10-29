//
//  PickerOption.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

public import OpenSwiftUICore

// MARK: - PickerOption

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
public struct PickerOption<Value, Content>: PrimitivePickerContent, PickerContent where Value: Hashable, Content: View {
    public typealias SelectionValue = Value

    var value: Value
    var content: Content

    public init(value: Value, @ViewBuilder content: () -> Content) {
        self.value = value
        self.content = content()
    }

    public init<T>(value: T, @ViewBuilder content: () -> Content) where Value == T?, T: Hashable {
        self.value = .some(value)
        self.content = content()
    }

    @_disfavoredOverload
    public init<S>(_ title: S, value: Value) where Content == Text, S: StringProtocol {
        self.value = value
        content = Text(title)
    }

    @_disfavoredOverload
    public init<T, S>(_ title: S, value: T) where Value == T?, Content == Text, T: Hashable, S: StringProtocol {
        self.value = .some(value)
        content = Text(title)
    }

    public init(_ titleKey: LocalizedStringKey, value: Value) where Content == Text {
        self.value = value
        content = Text(titleKey)
    }

    public init<T>(_ titleKey: LocalizedStringKey, value: T) where Value == T?, Content == Text, T: Hashable {
        self.value = .some(value)
        content = Text(titleKey)
    }

    public var _identifiedView: some View {
        VStack { content }.tag(value)
    }

    public var body: Self {
        return bodyError()
    }
}

@_spi(_)
@available(*, unavailable)
extension PickerOption: Sendable {}

// MARK: - PickerOption + Deprecated Initializers

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
@available(*, deprecated, message: "Use initializers which take an explicitely labeled `value`")
extension PickerOption {
    public init(_ value: Value, @ViewBuilder content: () -> Content) {
        self.init(value: value, content: content)
    }

    public init<T>(_ value: T, @ViewBuilder content: () -> Content) where Value == T?, T: Hashable {
        self.init(value: value, content: content)
    }

    @_disfavoredOverload
    public init<S>(_ title: S, _ value: Value) where Content == Text, S: StringProtocol {
        self.init(title, value: value)
    }

    @_disfavoredOverload
    public init<T, S>(_ title: S, _ value: T) where Value == T?, Content == Text, T: Hashable, S: StringProtocol {
        self.init(title, value: value)
    }

    public init(_ titleKey: LocalizedStringKey, _ value: Value) where Content == Text {
        self.init(titleKey, value: value)
    }

    public init<T>(_ titleKey: LocalizedStringKey, _ value: T) where Value == T?, Content == Text, T: Hashable {
        self.init(titleKey, value: value)
    }
}
