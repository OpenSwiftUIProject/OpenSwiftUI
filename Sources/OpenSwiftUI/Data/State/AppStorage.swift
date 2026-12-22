//
//  AppStorage.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: F2BB00CEA25D2617C18DE8984EB64B53 (SwiftUI)

public import Foundation
import OpenAttributeGraphShims
#if OPENSWIFTUI_OPENCOMBINE
@_spi(ObservableObject) public import OpenCombine
#else
public import Combine
#if OPENSWIFTUI_LINK_COMBINE_SPI
@_spiOnly @_spi(ObservableObject) public import Combine_SPI
#endif
#endif
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - AppStorage

/// A property wrapper type that reflects a value from `UserDefaults` and
/// invalidates a view on a change in value in that user default.
@available(OpenSwiftUI_v2_0, *)
@frozen
@propertyWrapper
public struct AppStorage<Value>: DynamicProperty {
    @usableFromInline
    var location: UserDefaultLocation<Value>

    init(
        key: String,
        transform: any UserDefaultsValueTransform.Type,
        store: UserDefaults?,
        defaultValue: Value
    ) {
        self.location = UserDefaultLocation(
            key: key,
            transform: transform,
            store: store,
            defaultValue: defaultValue,
            base: nil
        )
    }

    public var wrappedValue: Value {
        get {
            location.canonicalLocation.getValue(forReading: true)
        }
        nonmutating set {
            location.canonicalLocation.set(newValue, transaction: Transaction())
        }
    }

    public var projectedValue: Binding<Value> {
        Binding(
            value: location.canonicalLocation.getValue(forReading: false),
            location: LocationBox(location.canonicalLocation)
        )
    }

    public static func _makeProperty<V>(
        in buffer: inout _DynamicPropertyBuffer,
        container: _GraphValue<V>,
        fieldOffset: Int,
        inputs: inout _GraphInputs
    ) {
        let signal = Attribute(value: ())
        let box = UserDefaultPropertyBox<Value>(
            host: .currentHost,
            environment: inputs.environment,
            signal: WeakAttribute(signal)
        )
        buffer.append(box, fieldOffset: fieldOffset)
        addTreeValue(
            signal,
            as: Value.self,
            at: fieldOffset,
            in: V.self,
            flags: .appStorageSignal
        )
    }
}

@available(OpenSwiftUI_v2_0, *)
extension AppStorage: Sendable where Value: Sendable {}

// MARK: - AppStorage + Initializers

@available(OpenSwiftUI_v2_0, *)
extension AppStorage {
    /// Creates a property that can read and write to a boolean user default.
    ///
    /// - Parameters:
    ///   - wrappedValue: The default value if a boolean value is not specified
    ///     for the given key.
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Bool {
        self.init(key: key, transform: BoolTransform.self, store: store, defaultValue: wrappedValue)
    }

    /// Creates a property that can read and write to an integer user default.
    ///
    /// - Parameters:
    ///   - wrappedValue: The default value if an integer value is not specified
    ///     for the given key.
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Int {
        self.init(key: key, transform: IntegerTransform.self, store: store, defaultValue: wrappedValue)
    }

    /// Creates a property that can read and write to a double user default.
    ///
    /// - Parameters:
    ///   - wrappedValue: The default value if a double value is not specified
    ///     for the given key.
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Double {
        self.init(key: key, transform: DoubleTransform.self, store: store, defaultValue: wrappedValue)
    }

    /// Creates a property that can read and write to a string user default.
    ///
    /// - Parameters:
    ///   - wrappedValue: The default value if a string value is not specified
    ///     for the given key.
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == String {
        self.init(key: key, transform: StringTransform.self, store: store, defaultValue: wrappedValue)
    }

    /// Creates a property that can read and write to a url user default.
    ///
    /// - Parameters:
    ///   - wrappedValue: The default value if a url value is not specified for
    ///     the given key.
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == URL {
        self.init(key: key, transform: URLTransform.self, store: store, defaultValue: wrappedValue)
    }

    /// Creates a property that can read and write to a date user default.
    ///
    /// - Parameters:
    ///   - wrappedValue: The default value if a date value is not specified for
    ///     the given key.
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    @available(OpenSwiftUI_v6_0, *)
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Date {
        self.init(key: key, transform: PropertyListTransform<Date>.self, store: store, defaultValue: wrappedValue)
    }

    /// Creates a property that can read and write to a user default as data.
    ///
    /// Avoid storing large data blobs in user defaults, such as image data,
    /// as it can negatively affect performance of your app. On tvOS, a
    /// `NSUserDefaultsSizeLimitExceededNotification` notification is posted
    /// if the total user default size reaches 512kB.
    ///
    /// - Parameters:
    ///   - wrappedValue: The default value if a data value is not specified for
    ///    the given key.
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value == Data {
        self.init(key: key, transform: PropertyListTransform<Data>.self, store: store, defaultValue: wrappedValue)
    }

    /// Creates a property that can read and write to an integer user default,
    /// transforming that to `RawRepresentable` data type.
    ///
    /// A common usage is with enumerations:
    ///
    ///     enum MyEnum: Int {
    ///         case a
    ///         case b
    ///         case c
    ///     }
    ///     struct MyView: View {
    ///         @AppStorage("MyEnumValue") private var value = MyEnum.a
    ///         var body: some View { ... }
    ///     }
    ///
    /// - Parameters:
    ///   - wrappedValue: The default value if an integer value
    ///     is not specified for the given key.
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value: RawRepresentable, Value.RawValue == Int {
        self.init(key: key, transform: RawRepresentableTransform<Value, IntegerTransform>.self, store: store, defaultValue: wrappedValue)
    }

    /// Creates a property that can read and write to a string user default,
    /// transforming that to `RawRepresentable` data type.
    ///
    /// A common usage is with enumerations:
    ///
    ///     enum MyEnum: String {
    ///         case a
    ///         case b
    ///         case c
    ///     }
    ///     struct MyView: View {
    ///         @AppStorage("MyEnumValue") private var value = MyEnum.a
    ///         var body: some View { ... }
    ///     }
    ///
    /// - Parameters:
    ///   - wrappedValue: The default value if a string value
    ///     is not specified for the given key.
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) where Value: RawRepresentable, Value.RawValue == String {
        self.init(key: key, transform: RawRepresentableTransform<Value, StringTransform>.self, store: store, defaultValue: wrappedValue)
    }
}

// MARK: - AppStorage + Codable

extension AppStorage where Value: Decodable, Value: Encodable {
    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    @_disfavoredOverload
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) {
        self.init(codableValue: wrappedValue, key, store: store)
    }

    @_spi(OverlaySupport)
    @available(OpenSwiftUI_v5_0, *)
    public init(codableValue: Value, _ key: String, store: UserDefaults? = nil) {
        self.init(key: key, transform: JSONCodableTransform<Value>.self, store: store, defaultValue: codableValue)
    }
}

// MARK: - AppStorage + Optional Initializers

@available(OpenSwiftUI_v2_0, *)
extension AppStorage where Value: ExpressibleByNilLiteral {
    /// Creates a property that can read and write an Optional boolean user
    /// default.
    ///
    /// Defaults to nil if there is no restored value.
    ///
    /// - Parameters:
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(_ key: String, store: UserDefaults? = nil) where Value == Bool? {
        self.init(key: key, transform: BoolTransform.self, store: store, defaultValue: nil)
    }

    /// Creates a property that can read and write an Optional integer user
    /// default.
    ///
    /// Defaults to nil if there is no restored value.
    ///
    /// - Parameters:
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(_ key: String, store: UserDefaults? = nil) where Value == Int? {
        self.init(key: key, transform: IntegerTransform.self, store: store, defaultValue: nil)
    }

    /// Creates a property that can read and write an Optional double user
    /// default.
    ///
    /// Defaults to nil if there is no restored value.
    ///
    /// - Parameters:
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(_ key: String, store: UserDefaults? = nil) where Value == Double? {
        self.init(key: key, transform: DoubleTransform.self, store: store, defaultValue: nil)
    }

    /// Creates a property that can read and write an Optional string user
    /// default.
    ///
    /// Defaults to nil if there is no restored value.
    ///
    /// - Parameters:
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(_ key: String, store: UserDefaults? = nil) where Value == String? {
        self.init(key: key, transform: StringTransform.self, store: store, defaultValue: nil)
    }

    /// Creates a property that can read and write an Optional URL user
    /// default.
    ///
    /// Defaults to nil if there is no restored value.
    ///
    /// - Parameters:
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(_ key: String, store: UserDefaults? = nil) where Value == URL? {
        self.init(key: key, transform: URLTransform.self, store: store, defaultValue: nil)
    }

    /// Creates a property that can read and write an Optional Date user
    /// default.
    ///
    /// Defaults to nil if there is no restored value.
    ///
    /// - Parameters:
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    @available(OpenSwiftUI_v6_0, *)
    public init(_ key: String, store: UserDefaults? = nil) where Value == Date? {
        self.init(key: key, transform: PropertyListTransform<Date>.self, store: store, defaultValue: nil)
    }

    /// Creates a property that can read and write an Optional data user
    /// default.
    ///
    /// Defaults to nil if there is no restored value.
    ///
    /// - Parameters:
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(_ key: String, store: UserDefaults? = nil) where Value == Data? {
        self.init(key: key, transform: PropertyListTransform<Data>.self, store: store, defaultValue: nil)
    }
}

// MARK: - AppStorage + Optional RawRepresentable

@available(OpenSwiftUI_v3_0, *)
extension AppStorage {
    /// Creates a property that can save and restore an Optional string,
    /// transforming it to an Optional `RawRepresentable` data type.
    ///
    /// Defaults to nil if there is no restored value
    ///
    /// A common usage is with enumerations:
    ///
    ///     enum MyEnum: String {
    ///         case a
    ///         case b
    ///         case c
    ///     }
    ///     struct MyView: View {
    ///         @AppStorage("MyEnumValue") private var value: MyEnum?
    ///         var body: some View { ... }
    ///     }
    ///
    /// - Parameters:
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init<R>(_ key: String, store: UserDefaults? = nil) where Value == R?, R: RawRepresentable, R.RawValue == String {
        self.init(key: key, transform: RawRepresentableTransform<R, StringTransform>.self, store: store, defaultValue: nil)
    }

    /// Creates a property that can save and restore an Optional integer,
    /// transforming it to an Optional `RawRepresentable` data type.
    ///
    /// Defaults to nil if there is no restored value
    ///
    /// A common usage is with enumerations:
    ///
    ///     enum MyEnum: Int {
    ///         case a
    ///         case b
    ///         case c
    ///     }
    ///     struct MyView: View {
    ///         @AppStorage("MyEnumValue") private var value: MyEnum?
    ///         var body: some View { ... }
    ///     }
    ///
    /// - Parameters:
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init<R>(_ key: String, store: UserDefaults? = nil) where Value == R?, R: RawRepresentable, R.RawValue == Int {
        self.init(key: key, transform: RawRepresentableTransform<R, IntegerTransform>.self, store: store, defaultValue: nil)
    }
}

// MARK: - AppStorage + Optional Codable

extension AppStorage where Value: Decodable, Value: Encodable, Value: ExpressibleByNilLiteral {
    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    @_disfavoredOverload
    public init<C>(_ key: String, store: UserDefaults? = nil) where Value == C?, C: Decodable, C: Encodable {
        self.init(key: key, transform: JSONCodableTransform<C>.self, store: store, defaultValue: nil)
    }

    @_spi(OverlaySupport)
    @available(OpenSwiftUI_v5_0, *)
    public init<C>(keyForCodable key: String, store: UserDefaults? = nil) where Value == C?, C: Decodable, C: Encodable {
        self.init(key, store: store)
    }
}

// MARK: - AppStorage + ObservableObjectProperty

#if OPENSWIFTUI_OPENCOMBINE || OPENSWIFTUI_LINK_COMBINE_SPI
@_spi(Private)
@available(OpenSwiftUI_v2_3, *)
extension AppStorage: _ObservableObjectProperty {
    public var objectWillChange: ObservableObjectPublisher? {
        get { location.canonicalLocation.observableObjectPublisher }
        set { location.canonicalLocation.observableObjectPublisher = newValue }
    }
}
#else
@_spi(Private)
@available(OpenSwiftUI_v2_3, *)
extension AppStorage {
    public var objectWillChange: ObservableObjectPublisher? {
        get { location.canonicalLocation.observableObjectPublisher }
        set { location.canonicalLocation.observableObjectPublisher = newValue }
    }
}
#endif

// MARK: - View + defaultAppStorage

@available(OpenSwiftUI_v2_0, *)
extension View {
    /// The default store used by `AppStorage` contained within the view.
    ///
    /// If unspecified, the default store for a view hierarchy is
    /// `UserDefaults.standard`, but can be set a to a custom one. For example,
    /// sharing defaults between an app and an extension can override the
    /// default store to one created with `UserDefaults.init(suiteName:_)`.
    ///
    /// - Parameter store: The user defaults to use as the default
    ///   store for `AppStorage`.
    nonisolated public func defaultAppStorage(_ store: UserDefaults) -> some View {
        environment(\.defaultAppStorageDefaults, store)
    }
}

// MARK: - Scene + defaultAppStorage

@available(OpenSwiftUI_v2_0, *)
extension Scene {
    /// The default store used by `AppStorage` contained within the scene and
    /// its view content.
    ///
    /// If unspecified, the default store for a view hierarchy is
    /// `UserDefaults.standard`, but can be set a to a custom one. For example,
    /// sharing defaults between an app and an extension can override the
    /// default store to one created with `UserDefaults.init(suiteName:_)`.
    ///
    /// - Parameter store: The user defaults to use as the default
    ///   store for `AppStorage`.
    nonisolated public func defaultAppStorage(_ store: UserDefaults) -> some Scene {
        environment(\.defaultAppStorageDefaults, store)
    }
}

// MARK: - DefaultAppStorageDefaultsKey

private struct DefaultAppStorageDefaultsKey: EnvironmentKey {
    static var defaultValue: UserDefaults { .standard }
}

@available(OpenSwiftUI_v1_0, *)
extension EnvironmentValues {
    @usableFromInline
    var defaultAppStorageDefaults: UserDefaults {
        get { self[DefaultAppStorageDefaultsKey.self] }
        set { self[DefaultAppStorageDefaultsKey.self] = newValue }
    }
}

// MARK: - AppStorage + ToolbarLabelStyle

@available(OpenSwiftUI_v6_0, *)
extension AppStorage {
    /// Creates a property that can save and restore a toolbarLabelStyle state.
    ///
    /// - Parameters:
    ///   - wrappedValue: The default value if toolbarLabelStyle state is not
    ///     available for the given key.
    ///   - key: The key to read and write the value to in the user defaults
    ///     store.
    ///   - store: The user defaults store to read and write to. A value
    ///     of `nil` will use the user default store from the environment.
    public init(
        wrappedValue: Value = ToolbarLabelStyle.automatic,
        _ key: String,
        store: UserDefaults? = nil
    ) where Value == ToolbarLabelStyle {
        self.init(key: key, transform: ToolbarLabelStyleTransform.self, store: store, defaultValue: wrappedValue)
    }
}

// MARK: - UserDefaultsValueTransform

protocol UserDefaultsValueTransform {
    static func readValue(from defaults: UserDefaults, key: String) -> Any?
    static func writeValue(_ value: Any?, to defaults: UserDefaults, key: String)
}

private struct PropertyListTransform<T>: UserDefaultsValueTransform {
    static func readValue(from defaults: UserDefaults, key: String) -> Any? {
        defaults.object(forKey: key)
    }

    static func writeValue(_ value: Any?, to defaults: UserDefaults, key: String) {
        if let value = value as? T {
            defaults.set(value, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}

private protocol ScalarUserDefaultsValueTransform: UserDefaultsValueTransform {
    associatedtype Scalar
    static func readScalar(from defaults: UserDefaults, key: String) -> Scalar
}

extension ScalarUserDefaultsValueTransform {
    static func readValue(from defaults: UserDefaults, key: String) -> Any? {
        guard defaults.object(forKey: key) != nil else {
            return nil
        }
        return readScalar(from: defaults, key: key)
    }

    static func writeValue(_ value: Any?, to defaults: UserDefaults, key: String) {
        if let value = value as? Scalar {
            defaults.set(value, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}

private struct BoolTransform: ScalarUserDefaultsValueTransform {
    static func readScalar(from defaults: UserDefaults, key: String) -> Bool {
        defaults.bool(forKey: key)
    }
}

private struct IntegerTransform: ScalarUserDefaultsValueTransform {
    static func readScalar(from defaults: UserDefaults, key: String) -> Int {
        defaults.integer(forKey: key)
    }
}

private struct DoubleTransform: ScalarUserDefaultsValueTransform {
    static func readScalar(from defaults: UserDefaults, key: String) -> Double {
        defaults.double(forKey: key)
    }
}

private struct StringTransform: UserDefaultsValueTransform {
    static func readValue(from defaults: UserDefaults, key: String) -> Any? {
        defaults.string(forKey: key)
    }

    static func writeValue(_ value: Any?, to defaults: UserDefaults, key: String) {
        if let value = value as? String {
            defaults.set(value, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}

private struct JSONCodableTransform<T: Codable>: UserDefaultsValueTransform {
    static func readValue(from defaults: UserDefaults, key: String) -> Any? {
        guard let data = defaults.data(forKey: key) else {
            return nil
        }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    static func writeValue(_ value: Any?, to defaults: UserDefaults, key: String) {
        guard let value = value as? T else {
            return
        }
        let data = try? JSONEncoder().encode(value)
        defaults.set(data, forKey: key)
    }
}

private struct URLTransform: UserDefaultsValueTransform {
    static func readValue(from defaults: UserDefaults, key: String) -> Any? {
        defaults.url(forKey: key)
    }

    static func writeValue(_ value: Any?, to defaults: UserDefaults, key: String) {
        if let url = value as? URL {
            #if canImport(Darwin)
            defaults.set(url, forKey: key)
            #else
            // swift-corelibs-foundation's UserDefaults.set(_:forKey:) persists url.path
            // even for non-file URLs, while url(forKey:) decodes archived NSURL Data.
            // See https://github.com/swiftlang/swift-corelibs-foundation/issues/5734
            if url.isFileURL {
                defaults.set(url, forKey: key)
            } else if let data = try? NSKeyedArchiver.archivedData(
                withRootObject: url as NSURL,
                requiringSecureCoding: true
            ) {
                defaults.set(data, forKey: key)
            }
            #endif
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}

private struct RawRepresentableTransform<T: RawRepresentable, Transform: UserDefaultsValueTransform>: UserDefaultsValueTransform {
    static func readValue(from defaults: UserDefaults, key: String) -> Any? {
        (Transform.readValue(from: defaults, key: key) as? T.RawValue).flatMap { T(rawValue: $0) }
    }

    static func writeValue(_ value: Any?, to defaults: UserDefaults, key: String) {
        if let value = value as? T {
            Transform.writeValue(value.rawValue, to: defaults, key: key)
        } else {
            Transform.writeValue(nil, to: defaults, key: key)
        }
    }
}

@available(OpenSwiftUI_v6_0, *)
private struct ToolbarLabelStyleTransform: UserDefaultsValueTransform {
    static func readValue(from defaults: UserDefaults, key: String) -> Any? {
        guard let role = RawRepresentableTransform<ToolbarLabelStyle.Role, IntegerTransform>.readValue(
            from: defaults,
            key: key
        ) as? ToolbarLabelStyle.Role else {
            return nil
        }
        return ToolbarLabelStyle(role: role)
    }

    static func writeValue(_ value: Any?, to defaults: UserDefaults, key: String) {
        let role = (value as? ToolbarLabelStyle)?.role
        RawRepresentableTransform<ToolbarLabelStyle.Role, IntegerTransform>.writeValue(
            role,
            to: defaults,
            key: key
        )
    }
}

// MARK: - UserDefaultLocation

@available(OpenSwiftUI_v2_0, *)
@usableFromInline
class UserDefaultLocation<Value>: Location, @unchecked Sendable {
    let key: String
    private let transform: any UserDefaultsValueTransform.Type
    private let defaultValue: Value
    private let customStore: UserDefaults?
    private let base: UserDefaultLocation<Value>?

    var canonicalLocation: UserDefaultLocation<Value> {
        base ?? self
    }

    fileprivate var observableObjectPublisher: ObservableObjectPublisher? {
        didSet {
            if let publisher = observableObjectPublisher {
                if let observer {
                    observer.target = .publisher(publisher)
                } else {
                    observer = UserDefaultObserver(target: .publisher(publisher))
                    observer!.observeDefaults(store, key: key)
                }
            } else {
                observer = nil
            }
        }
    }

    fileprivate var cachedValue: Value?
    fileprivate var defaultStore: UserDefaults = .standard
    private var observer: UserDefaultObserver?

    @usableFromInline
    var wasRead: Bool = false

    var changeSignal: WeakAttribute<Void>?

    var store: UserDefaults {
        customStore ?? defaultStore
    }

    fileprivate init(
        key: String,
        transform: any UserDefaultsValueTransform.Type,
        store: UserDefaults?,
        defaultValue: Value,
        base: UserDefaultLocation<Value>?
    ) {
        self.key = key
        self.transform = transform
        self.defaultValue = defaultValue
        self.customStore = store
        self.base = base
    }

    @usableFromInline
    deinit {}

    fileprivate func copy() -> UserDefaultLocation<Value> {
        UserDefaultLocation(
            key: key,
            transform: transform,
            store: store,
            defaultValue: defaultValue,
            base: base ?? self
        )
    }

    func getValue(forReading: Bool) -> Value {
        if GraphHost.isUpdating && forReading {
            wasRead = true
        }
        let value = cachedValue ?? (transform.readValue(from: store, key: key) as? Value) ?? defaultValue
        if changeSignal != nil {
            cachedValue = value
        }
        return value
    }

    @usableFromInline
    func get() -> Value {
        getValue(forReading: false)
    }

    @usableFromInline
    func set(_ value: Value, transaction: Transaction) {
        observableObjectPublisher?.send()
        withTransaction(transaction.current) {
            cachedValue = value
            transform.writeValue(value, to: store, key: key)
        }
    }

    @usableFromInline
    func update() -> (Value, Bool) {
        let changed: Bool
        if let signalChanged = changeSignal?.changedValue()?.changed {
            changed = signalChanged
        } else {
            wasRead = true
            changed = true
        }
        return (getValue(forReading: false), changed)
    }

    @usableFromInline
    static func == (lhs: UserDefaultLocation<Value>, rhs: UserDefaultLocation<Value>) -> Bool {
        lhs === rhs
    }
}

// MARK: - UserDefaultPropertyBox

private struct UserDefaultPropertyBox<Value>: DynamicPropertyBox {
    @Attribute var environment: EnvironmentValues
    let observer: UserDefaultObserver
    var firstUpdate: Bool

    typealias Property = AppStorage<Value>

    init(
        host: GraphHost,
        environment: Attribute<EnvironmentValues>,
        signal: WeakAttribute<Void>
    ) {
        self._environment = environment
        self.observer = UserDefaultObserver(target: .graph(.init(host: host, signal: signal)))
        self.firstUpdate = true
    }

    mutating func update(property: inout AppStorage<Value>, phase: _GraphInputs.Phase) -> Bool {
        let location = property.location.canonicalLocation
        location.defaultStore = environment.defaultAppStorageDefaults
        observer.observeDefaults(location.store, key: location.key)
        let changed: Bool
        if observer.target.signal?.changedValue()?.changed == true {
            if firstUpdate {
                firstUpdate = false
            } else {
                property.location = location.copy()
            }
            location.cachedValue = nil
            changed = true
        } else {
            changed = false
        }
        location.changeSignal = observer.target.signal
        return changed && location.wasRead
    }

    mutating func reset() {
        if case let .subscribed(oldDefaults, key) = observer.state {
            observer.unobserve(oldDefaults: oldDefaults, key: key)
        }
    }
}

// MARK: - UserDefaultObserver

private final class UserDefaultObserver: NSObject {
    enum Target {
        struct GraphAttribute {
            weak var host: GraphHost?
            let signal: WeakAttribute<Void>

            func send() {
                onMainThread { [host, signal] in
                    Update.ensure {
                        _ = host?.asyncTransaction(
                            .current,
                            invalidating: signal,
                            style: .immediate
                        )
                    }
                }
            }
        }

        case graph(GraphAttribute)
        case publisher(ObservableObjectPublisher)

        var signal: WeakAttribute<Void>? {
            switch self {
            case let .graph(attribute):
                attribute.signal
            case .publisher:
                nil
            }
        }

        func send() {
            switch self {
            case let .graph(attribute):
                attribute.send()
            case let .publisher(publisher):
                publisher.send()
            }
        }
    }

    enum State {
        case subscribed(userDefaults: UserDefaults, key: String)
        case uninitialized
    }

    #if canImport(Darwin)
    // Address-only KVO context sentinel. Its value is never read or written.
    private nonisolated(unsafe) static var observationContext: Int = 0
    #else
    // Non-Darwin lacks ObjC KVO and #selector observers, so hold the block observer token.
    private var notificationObserver: (any NSObjectProtocol)?
    #endif

    var state: State = .uninitialized
    var target: Target

    init(target: Target) {
        self.target = target
        super.init()
    }

    deinit {
        if case let .subscribed(oldDefaults, key) = state {
            unobserve(oldDefaults: oldDefaults, key: key)
        }
    }

    func observeDefaults(_ defaults: UserDefaults, key: String) {
        if case let .subscribed(oldDefaults, oldKey) = state {
            if defaults == oldDefaults && key == oldKey {
                return
            }
            unobserve(oldDefaults: oldDefaults, key: oldKey)
            noteDefaultChange()
        }
        #if canImport(Darwin)
        // KVO treats "." as a key-path separator rather than a literal UserDefaults key,
        // so fall back to UserDefaults.didChangeNotification for dotted keys.
        if key.contains(".") {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(userDefaultsDidChange(_:)),
                name: UserDefaults.didChangeNotification,
                object: defaults
            )
        } else {
            defaults.addObserver(
                self,
                forKeyPath: key,
                options: [],
                context: &Self.observationContext
            )
        }
        #else
        notificationObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: defaults,
            queue: nil
        ) { [weak self] notification in
            self?.userDefaultsDidChange(notification)
        }
        #endif
        state = .subscribed(userDefaults: defaults, key: key)
    }

    func unobserve(oldDefaults: UserDefaults, key: String) {
        #if canImport(Darwin)
        if key.contains(".") {
            NotificationCenter.default.removeObserver(
                self,
                name: UserDefaults.didChangeNotification,
                object: oldDefaults
            )
        } else {
            oldDefaults.removeObserver(
                self,
                forKeyPath: key,
                context: &Self.observationContext
            )
        }
        #else
        if let notificationObserver {
            NotificationCenter.default.removeObserver(notificationObserver)
            self.notificationObserver = nil
        }
        #endif
        state = .uninitialized
    }

    private func noteDefaultChange() {
        Update.enqueueAction(reason: nil) {
            self.target.send()
        }
    }

    #if canImport(Darwin)
    override func observeValue(
        forKeyPath keyPath: String?,
        of object: Any?,
        change: [NSKeyValueChangeKey: Any]?,
        context: UnsafeMutableRawPointer?
    ) {
        let isObservationContext = withUnsafeMutablePointer(to: &Self.observationContext) {
            context == UnsafeMutableRawPointer($0)
        }
        guard isObservationContext,
              case let .subscribed(defaults, key) = state,
              let object,
              (object as AnyObject) === defaults,
              keyPath == key
        else {
            return
        }
        noteDefaultChange()
    }

    @objc
    private func userDefaultsDidChange(_ notification: Notification) {
        guard case let .subscribed(defaults, key) = state,
              let object = notification.object,
              (object as AnyObject) === defaults,
              key.contains(".")
        else {
            return
        }
        noteDefaultChange()
    }
    #else
    private func userDefaultsDidChange(_ notification: Notification) {
        guard case let .subscribed(defaults, _) = state,
              let object = notification.object,
              (object as AnyObject) === defaults
        else {
            return
        }
        noteDefaultChange()
    }
    #endif
}
