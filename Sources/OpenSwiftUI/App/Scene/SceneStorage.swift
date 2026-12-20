//
//  SceneStorage.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 1700ED20D4EA891B02973E899ABDB425 (SwiftUI)

public import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - SceneStorage

/// A property wrapper type that reads and writes to persisted, per-scene
/// storage.
///
/// You use `SceneStorage` when you need automatic state restoration of the
/// value.  `SceneStorage` works very similar to `State`, except its initial
/// value is restored by the system if it was previously saved, and the value is
/// shared with other `SceneStorage` variables in the same scene.
///
/// The system manages the saving and restoring of `SceneStorage` on your
/// behalf. The underlying data that backs `SceneStorage` is not available to
/// you, so you must access it via the `SceneStorage` property wrapper. The
/// system makes no guarantees as to when and how often the data will be
/// persisted.
///
/// Each `Scene` has its own notion of `SceneStorage`, so data is not shared
/// between scenes.
///
/// Ensure that the data you use with `SceneStorage` is lightweight. Data of a
/// large size, such as model data, should not be stored in `SceneStorage`, as
/// poor performance may result.
///
/// If the `Scene` is explicitly destroyed (e.g. the switcher snapshot is
/// destroyed on iPadOS or the window is closed on macOS), the data is also
/// destroyed. Do not use `SceneStorage` with sensitive data.
@available(OpenSwiftUI_v2_0, *)
@frozen
@propertyWrapper
public struct SceneStorage<Value>: DynamicProperty {
    @usableFromInline
    var _key: String

    @usableFromInline
    var _domain: String?

    @usableFromInline
    var _value: Value

    @usableFromInline
    var _location: AnyLocation<Value>?

    @usableFromInline
    var _transformBox: SceneStorageTransformBox

    init<Transform: SceneStorageValueTransform>(
        key: String,
        transform: Transform,
        defaultValue: Value
    ) {
        self._key = key
        self._domain = nil
        self._value = defaultValue
        self._location = nil
        self._transformBox = TransformBox(transform)
    }

    /// The underlying value referenced by the state variable.
    ///
    /// This works identically to `State.wrappedValue`.
    ///
    /// - SeeAlso: State.wrappedValue
    public var wrappedValue: Value {
        get {
            getValue(forReading: true)
        }
        nonmutating set {
            guard let _location else {
                return
            }
            _location.set(newValue, transaction: Transaction())
        }
    }

    /// A binding to the state value.
    ///
    /// This works identically to `State.projectedValue`.
    ///
    /// - SeeAlso: State.projectedValue
    public var projectedValue: Binding<Value> {
        let value = getValue(forReading: false)
        guard let _location else {
            Log.runtimeIssues("Creating a Binding to SceneStorage value outside of being installed on a View. This will result in a constant Binding of the default value and will not update.")
            return .constant(value)
        }
        return Binding(value: value, location: _location)
    }

    private func getValue(forReading: Bool) -> Value {
        guard let _location else {
            Log.runtimeIssues("Accessing a SceneStorage value outside of being installed on a View or outside OpenSwiftUI App Lifecycle. This will always return the default value.")
            return _value
        }
        if GraphHost.isUpdating {
            if forReading {
                _location.wasRead = true
            }
            return _value
        } else {
            return _location.get()
        }
    }

    public static func _makeProperty<V>(
        in buffer: inout _DynamicPropertyBuffer,
        container: _GraphValue<V>,
        fieldOffset: Int,
        inputs: inout _GraphInputs
    ) {
        let signal = Attribute(value: ())
        let box = Box(
            sceneStorageValues: inputs.sceneStorageValues,
            domain: inputs.sceneStorageDomain,
            signal: WeakAttribute(signal)
        )
        buffer.append(box, fieldOffset: fieldOffset)
        addTreeValue(
            signal,
            as: Value.self,
            at: fieldOffset,
            in: V.self,
            flags: .sceneStorageSignal
        )
    }

    private struct Box: DynamicPropertyBox {
        @Attribute var sceneStorageValues: SceneStorageValues?
        @Attribute var domain: String?
        var hasDomain: Bool = false
        var resolvedDomain: String? = nil
        var key: String? = nil
        let signal: WeakAttribute<Void>
        var location: ObservableLocation<Value>? = nil

        typealias Property = SceneStorage<Value>

        mutating func update(property: inout SceneStorage<Value>, phase: _GraphInputs.Phase) -> Bool {
            let (newDomain, domainChanged) = $domain.changedValue()
            if !hasDomain {
                resolvedDomain = newDomain
                hasDomain = true
            } else if domainChanged {
                if resolvedDomain != newDomain {
                    Log.runtimeIssues("Modifying the domain of an existing SceneStorage, this will cause undefined behavior.")
                    reset()
                    resolvedDomain = newDomain
                }
            }
            if let key {
                if key != property._key {
                    Log.externalWarning("SceneStorage may not change its key after initialization.\nThe new key will be ignored.")
                }
            } else {
                key = property._key
            }
            let isInitial = location == nil
            let resolvedLocation: ObservableLocation<Value>
            if let location {
                resolvedLocation = location
            } else if let existingLocation = property._location as? ObservableLocation<Value> {
                self.location = existingLocation
                resolvedLocation = existingLocation
            } else if let sceneStorageValues {
                let newLocation = sceneStorageValues.getLocation(
                    Value.self,
                    domain: resolvedDomain,
                    key: property._key,
                    transformBox: property._transformBox,
                    signal: signal
                ) { initialValue in
                    ObservableLocation(initialValue: initialValue ?? property._value)
                }
                self.location = newLocation
                resolvedLocation = newLocation
            } else {
                Log.externalWarning("SceneStorage is only for use with OpenSwiftUI App Lifecycle. This will become a fatal error in a future release.")
                return false
            }
            let signalChanged = signal.changedValue()?.changed ?? false
            #if os(macOS)
            if signalChanged {
                ViewGraph.current.delegate?.as(SceneStorageHost.self)?.sceneStorageDidChange()
            }
            #endif
            property._value = resolvedLocation.updateValue
            property._location = resolvedLocation
            property._domain = resolvedDomain
            return (signalChanged && resolvedLocation.wasRead) || isInitial
        }

        mutating func reset() {
            location = nil
            if let key, let sceneStorageValues {
                sceneStorageValues.removeObserver(
                    Value.self,
                    domain: resolvedDomain,
                    key: key,
                    signal: signal
                )
            }
        }
    }
}

@available(OpenSwiftUI_v2_0, *)
extension SceneStorage: @unchecked Sendable where Value: Sendable {}

// MARK: - SceneStorage + Initializers

@available(OpenSwiftUI_v2_0, *)
extension SceneStorage {
    /// Creates a property that can save and restore a boolean.
    ///
    /// - Parameter wrappedValue: The default value if a boolean is not
    ///   available for the given key.
    /// - Parameter key: a key used to save and restore the value.
    public init(wrappedValue: Value, _ key: String) where Value == Bool {
        self.init(key: key, transform: PropertyListTransform<Bool>(), defaultValue: wrappedValue)
    }

    /// Creates a property that can save and restore an integer.
    ///
    /// - Parameter wrappedValue: The default value if an integer is not
    ///   available for the given key.
    /// - Parameter key: a key used to save and restore the value.
    public init(wrappedValue: Value, _ key: String) where Value == Int {
        self.init(key: key, transform: PropertyListTransform<Int>(), defaultValue: wrappedValue)
    }

    /// Creates a property that can save and restore a double.
    ///
    /// - Parameter wrappedValue: The default value if a double is not available
    ///   for the given key.
    /// - Parameter key: a key used to save and restore the value.
    public init(wrappedValue: Value, _ key: String) where Value == Double {
        self.init(key: key, transform: PropertyListTransform<Double>(), defaultValue: wrappedValue)
    }

    /// Creates a property that can save and restore a string.
    ///
    /// - Parameter wrappedValue: The default value if a string is not available
    ///   for the given key.
    /// - Parameter key: a key used to save and restore the value.
    public init(wrappedValue: Value, _ key: String) where Value == String {
        self.init(key: key, transform: PropertyListTransform<String>(), defaultValue: wrappedValue)
    }

    /// Creates a property that can save and restore a URL.
    ///
    /// - Parameter wrappedValue: The default value if a URL is not available
    ///   for the given key.
    /// - Parameter key: a key used to save and restore the value.
    public init(wrappedValue: Value, _ key: String) where Value == URL {
        self.init(key: key, transform: PropertyListTransform<URL>(), defaultValue: wrappedValue)
    }

    /// Creates a property that can save and restore a Date.
    ///
    /// - Parameter wrappedValue: The default value if a Date is not available
    ///   for the given key.
    /// - Parameter key: a key used to save and restore the value.
    @available(OpenSwiftUI_v6_0, *)
    public init(wrappedValue: Value, _ key: String) where Value == Date {
        self.init(key: key, transform: PropertyListTransform<Date>(), defaultValue: wrappedValue)
    }

    /// Creates a property that can save and restore data.
    ///
    /// Avoid storing large data blobs, such as image data, as it can negatively
    /// affect performance of your app.
    ///
    /// - Parameter wrappedValue: The default value if data is not available
    ///   for the given key.
    /// - Parameter key: a key used to save and restore the value.
    public init(wrappedValue: Value, _ key: String) where Value == Data {
        self.init(key: key, transform: PropertyListTransform<Data>(), defaultValue: wrappedValue)
    }

    /// Creates a property that can save and restore an integer, transforming it
    /// to a `RawRepresentable` data type.
    ///
    /// A common usage is with enumerations:
    ///
    ///     enum MyEnum: Int {
    ///         case a
    ///         case b
    ///         case c
    ///     }
    ///     struct MyView: View {
    ///         @SceneStorage("MyEnumValue") private var value = MyEnum.a
    ///         var body: some View { ... }
    ///     }
    ///
    /// - Parameter wrappedValue: The default value if an integer value is not
    ///   available for the given key.
    /// - Parameter key: a key used to save and restore the value.
    public init(wrappedValue: Value, _ key: String) where Value: RawRepresentable, Value.RawValue == Int {
        self.init(key: key, transform: RawRepresentableTransform<Value>(), defaultValue: wrappedValue)
    }

    /// Creates a property that can save and restore a string, transforming it
    /// to a `RawRepresentable` data type.
    ///
    /// A common usage is with enumerations:
    ///
    ///     enum MyEnum: String {
    ///         case a
    ///         case b
    ///         case c
    ///     }
    ///     struct MyView: View {
    ///         @SceneStorage("MyEnumValue") private var value = MyEnum.a
    ///         var body: some View { ... }
    ///     }
    ///
    /// - Parameter wrappedValue: The default value if a String value is not
    ///   available for the given key.
    /// - Parameter key: a key used to save and restore the value.
    public init(wrappedValue: Value, _ key: String) where Value: RawRepresentable, Value.RawValue == String {
        self.init(key: key, transform: RawRepresentableTransform<Value>(), defaultValue: wrappedValue)
    }
}

// MARK: - SceneStorage + Optional Initializers

@available(OpenSwiftUI_v2_0, *)
extension SceneStorage where Value: ExpressibleByNilLiteral {
    /// Creates a property that can save and restore an Optional boolean.
    ///
    /// Defaults to nil if there is no restored value
    ///
    /// - Parameter key: a key used to save and restore the value.
    public init(_ key: String) where Value == Bool? {
        self.init(key: key, transform: PropertyListTransform<Bool?>(), defaultValue: nil)
    }

    /// Creates a property that can save and restore an Optional integer.
    ///
    /// Defaults to nil if there is no restored value
    ///
    /// - Parameter key: a key used to save and restore the value.
    public init(_ key: String) where Value == Int? {
        self.init(key: key, transform: PropertyListTransform<Int?>(), defaultValue: nil)
    }

    /// Creates a property that can save and restore an Optional double.
    ///
    /// Defaults to nil if there is no restored value
    ///
    /// - Parameter key: a key used to save and restore the value.
    public init(_ key: String) where Value == Double? {
        self.init(key: key, transform: PropertyListTransform<Double?>(), defaultValue: nil)
    }

    /// Creates a property that can save and restore an Optional string.
    ///
    /// Defaults to nil if there is no restored value
    ///
    /// - Parameter key: a key used to save and restore the value.
    public init(_ key: String) where Value == String? {
        self.init(key: key, transform: PropertyListTransform<String?>(), defaultValue: nil)
    }

    /// Creates a property that can save and restore an Optional URL.
    ///
    /// Defaults to nil if there is no restored value
    ///
    /// - Parameter key: a key used to save and restore the value.
    public init(_ key: String) where Value == URL? {
        self.init(key: key, transform: PropertyListTransform<URL?>(), defaultValue: nil)
    }

    /// Creates a property that can save and restore an Optional Date.
    ///
    /// Defaults to nil if there is no restored value
    ///
    /// - Parameter key: a key used to save and restore the value.
    @available(OpenSwiftUI_v6_0, *)
    public init(_ key: String) where Value == Date? {
        self.init(key: key, transform: PropertyListTransform<Date?>(), defaultValue: nil)
    }

    /// Creates a property that can save and restore an Optional data.
    ///
    /// Defaults to nil if there is no restored value
    ///
    /// - Parameter key: a key used to save and restore the value.
    public init(_ key: String) where Value == Data? {
        self.init(key: key, transform: PropertyListTransform<Data?>(), defaultValue: nil)
    }
}

// MARK: - SceneStorage + Optional RawRepresentable

@available(OpenSwiftUI_v3_0, *)
extension SceneStorage {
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
    ///         @SceneStorage("MyEnumValue") private var value: MyEnum?
    ///         var body: some View { ... }
    ///     }
    ///
    /// - Parameter key: a key used to save and restore the value.
    public init<R>(_ key: String) where Value == R?, R: RawRepresentable, R.RawValue == String {
        self.init(key: key, transform: RawRepresentableTransform<R>(), defaultValue: nil)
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
    ///         @SceneStorage("MyEnumValue") private var value: MyEnum?
    ///         var body: some View { ... }
    ///     }
    ///
    /// - Parameter key: a key used to save and restore the value.
    public init<R>(_ key: String) where Value == R?, R: RawRepresentable, R.RawValue == Int {
        self.init(key: key, transform: RawRepresentableTransform<R>(), defaultValue: nil)
    }
}

// MARK: - SceneStorage + Codable

extension SceneStorage where Value: Decodable, Value: Encodable {
    @_spi(Private)
    @available(OpenSwiftUI_v2_0, *)
    public init(wrappedValue: Value, _ key: String) {
        self.init(key: key, transform: JSONCodableTransform<Value>(), defaultValue: wrappedValue)
    }

    @_spi(OverlaySupport)
    @available(OpenSwiftUI_v2_0, *)
    @_alwaysEmitIntoClient
    public init(codableValue: Value, _ key: String) {
        self.init(wrappedValue: codableValue, key)
    }
}

// MARK: - SceneStorage + Optional Codable

extension SceneStorage where Value: Decodable, Value: Encodable, Value: ExpressibleByNilLiteral {
    @_spi(Private)
    @available(OpenSwiftUI_v2_0, *)
    public init(_ key: String) {
        self.init(key: key, transform: JSONCodableTransform<Value>(), defaultValue: nil)
    }

    @_spi(OverlaySupport)
    @available(OpenSwiftUI_v2_0, *)
    @_alwaysEmitIntoClient
    public init(keyForCodable key: String) {
        self.init(key)
    }
}

// MARK: - SceneStorageTransformBox

@available(OpenSwiftUI_v2_0, *)
@usableFromInline
class SceneStorageTransformBox {
    func transform(_ value: Any) -> Any? {
        _openSwiftUIBaseClassAbstractMethod()
    }

    func readValue(from values: [AnyHashable: Any], key: String, read: inout Bool) -> Any? {
        _openSwiftUIBaseClassAbstractMethod()
    }

    func writeValue(_ value: Any, to values: inout [AnyHashable: Any], key: String) {
        _openSwiftUIBaseClassAbstractMethod()
    }

    @usableFromInline
    deinit {}
}

private final class TransformBox<Transform: SceneStorageValueTransform>: SceneStorageTransformBox {
    var transform: Transform

    init(_ transform: Transform) {
        self.transform = transform
    }

    override func transform(_ value: Any) -> Any? {
        transform.transform(value)
    }

    override func readValue(from values: [AnyHashable: Any], key: String, read: inout Bool) -> Any? {
        transform.readValue(from: values, key: key, read: &read)
    }

    override func writeValue(_ value: Any, to values: inout [AnyHashable: Any], key: String) {
        transform.writeValue(value, to: &values, key: key)
    }
}

// MARK: - SceneStorageValueTransform

protocol SceneStorageValueTransform {
    func transform(_ value: Any) -> Any?
    func readValue(from values: [AnyHashable: Any], key: String, read: inout Bool) -> Any?
    func writeValue(_ value: Any, to values: inout [AnyHashable: Any], key: String)
}

extension SceneStorageValueTransform {
    func transform(_ value: Any) -> Any? {
        value
    }
}

private struct PropertyListTransform<T>: SceneStorageValueTransform {
    func readValue(from values: [AnyHashable: Any], key: String, read: inout Bool) -> Any? {
        read = true
        return values[key]
    }

    func writeValue(_ value: Any, to values: inout [AnyHashable: Any], key: String) {
        values[key] = value
    }
}

private struct RawRepresentableTransform<T: RawRepresentable>: SceneStorageValueTransform {
    func transform(_ value: Any) -> Any? {
        guard let rawValue = value as? T.RawValue else {
            return nil
        }
        return T(rawValue: rawValue)
    }

    func readValue(from values: [AnyHashable: Any], key: String, read: inout Bool) -> Any? {
        read = true
        return (values[key] as? T.RawValue).flatMap { T(rawValue: $0) }
    }

    func writeValue(_ value: Any, to values: inout [AnyHashable: Any], key: String) {
        guard let value = value as? T else {
            return
        }
        values[key] = value.rawValue
    }
}

private struct JSONCodableTransform<T: Codable>: SceneStorageValueTransform {
    func transform(_ value: Any) -> Any? {
        guard let data = value as? Data else {
            return nil
        }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    func readValue(from values: [AnyHashable: Any], key: String, read: inout Bool) -> Any? {
        guard let data = values[key] as? Data else {
            return nil
        }
        let value = try? JSONDecoder().decode(T.self, from: data)
        read = true
        return value
    }

    func writeValue(_ value: Any, to values: inout [AnyHashable: Any], key: String) {
        guard let value = value as? T else {
            return
        }
        let data = try? JSONEncoder().encode(value)
        values[key] = data
    }
}

// MARK: - SceneStorageValues

class SceneStorageValues {
    private var encodedValues: [AnyHashable: Any]
    private var locations: [String: AnyEntry] = [:]
    var encodedValueCount: Int = 0
    weak var associatedHost: (any ViewRendererHost)? = nil

    init(encodedValues: [AnyHashable: Any] = [:]) {
        self.encodedValues = encodedValues
        self.encodedValueCount = encodedValues.count
    }

    init(associatedHost: any ViewRendererHost) {
        self.encodedValues = [:]
        self.associatedHost = associatedHost
    }

    func replaceAllValues(with values: [AnyHashable: Any]) {
        var remainingCount = values.count
        for (key, entry) in locations {
            if let value = values[key] {
                if entry.attemptReplacement(value) {
                    remainingCount -= 1
                } else {
                    Log.internalWarning("Failed to restore SceneStorage with key \(key).")
                }
            }
        }
        encodedValues = values
        encodedValueCount = remainingCount
    }

    private func initialValue<Value>(
        _ type: Value.Type,
        key: String,
        transformBox: SceneStorageTransformBox
    ) -> Value? {
        var read = false
        guard let value = transformBox.readValue(from: encodedValues, key: key, read: &read) as? Value,
              read
        else {
            return nil
        }
        encodedValueCount &-= 1
        return value
    }

    fileprivate func getLocation<Value>(
        _ type: Value.Type,
        domain: String?,
        key: String,
        transformBox: SceneStorageTransformBox,
        signal: WeakAttribute<Void>,
        makeLocation: (Value?) -> ObservableLocation<Value>
    ) -> ObservableLocation<Value> {
        let resolvedKey = domain.map { $0 + "/" + key } ?? key
        let location: ObservableLocation<Value>
        if let entry = locations[resolvedKey] as? Entry<Value> {
            location = entry.location
        } else {
            let value = initialValue(type, key: resolvedKey, transformBox: transformBox)
            location = makeLocation(value)
            locations[resolvedKey] = Entry(key, domain, location: location, transformBox: transformBox)
        }
        location.addObserver(host: .currentHost, signal: signal)
        return location
    }

    fileprivate func removeObserver<Value>(
        _ type: Value.Type,
        domain: String?,
        key: String,
        signal: WeakAttribute<Void>
    ) {
        let resolvedKey = domain.map { $0 + "/" + key } ?? key
        guard let entry = locations[resolvedKey] as? Entry<Value> else {
            return
        }
        entry.location.removeObserver(signal: signal)
    }

    func restoredValue() -> [AnyHashable: Any] {
        var result = encodedValues
        for entry in locations.values {
            entry.encode(into: &result)
        }
        return result
    }

    #if os(macOS)
    private static let stateRestorationKey = "org.OpenSwiftUIProject.OpenSwiftUI.stateRestoration"

    static var allowedValueClasses: [AnyClass] {
        [
            NSString.classForCoder(),
            NSNumber.classForCoder(),
            NSData.classForCoder(),
            NSURL.classForCoder(),
            NSNull.classForCoder(),
        ]
    }

    func persistValues(to coder: NSCoder) {
        let values = restoredValue()
        if !values.isEmpty {
            coder.encode(values, forKey: Self.stateRestorationKey)
        }
    }

    func restoreValues(from coder: NSCoder) {
        let decoded: [AnyHashable: Any]?
        if coder.requiresSecureCoding {
            decoded = coder.decodeDictionary(
                withKeysOfClasses: [NSString.classForCoder()],
                objectsOfClasses: Self.allowedValueClasses,
                forKey: Self.stateRestorationKey
            )
        } else {
            decoded = LegacySceneDecoder.decodeDictionary(from: coder, forKey: Self.stateRestorationKey)
        }
        if let decoded, !decoded.isEmpty {
            replaceAllValues(with: decoded)
        }
    }
    #endif

    private class AnyEntry {
        func encode(into values: inout [AnyHashable: Any]) {
            _openSwiftUIBaseClassAbstractMethod()
        }

        func attemptReplacement<T>(_ value: T) -> Bool {
            _openSwiftUIBaseClassAbstractMethod()
        }
    }

    private final class Entry<Value>: AnyEntry {
        var key: String
        var domain: String?
        var location: ObservableLocation<Value>
        var transformBox: SceneStorageTransformBox

        init(
            _ key: String,
            _ domain: String?,
            location: ObservableLocation<Value>,
            transformBox: SceneStorageTransformBox
        ) {
            self.key = key
            self.domain = domain
            self.location = location
            self.transformBox = transformBox
        }

        override func encode(into values: inout [AnyHashable: Any]) {
            let value = location.get()
            let resolvedKey = domain.map { $0 + "/" + key } ?? key
            transformBox.writeValue(value, to: &values, key: resolvedKey)
        }

        override func attemptReplacement<T>(_ value: T) -> Bool {
            guard let transformedValue = transformBox.transform(value) as? Value else {
                return false
            }
            location.set(transformedValue, transaction: .current)
            return true
        }
    }
}

#if os(macOS)
private struct LegacySceneDecoder {
    static func decodeDictionary(from coder: NSCoder, forKey key: String) -> [AnyHashable: Any]? {
        coder.decodeObject(forKey: key) as? [AnyHashable: Any]
    }
}
#endif

// MARK: - View + sceneStorageDomain

@_spi(Private)
@available(OpenSwiftUI_v2_0, *)
extension View {
    nonisolated public func sceneStorageDomain(_ domain: String?) -> some View {
        environment(\.sceneStorageDomain, domain)
    }
}

// MARK: - EnvironmentValues + sceneStorageDomain

private struct SceneStorageDomainKey: EnvironmentKey {
    static var defaultValue: String? { nil }
}

@_spi(Private)
@available(OpenSwiftUI_v2_0, *)
extension EnvironmentValues {
    public var sceneStorageDomain: String? {
        get { self[SceneStorageDomainKey.self] }
        set {
            if let newValue {
                if let existing = self[SceneStorageDomainKey.self] {
                    self[SceneStorageDomainKey.self] = existing + "/" + newValue
                } else {
                    self[SceneStorageDomainKey.self] = newValue
                }
            } else {
                self[SceneStorageDomainKey.self] = nil
            }
        }
    }
}

// MARK: - EnvironmentValues + sceneStorageValues

private struct SceneStorageValuesKey: EnvironmentKey {
    static let defaultValue: WeakBox<SceneStorageValues>? = nil
}

extension EnvironmentValues {
    var sceneStorageValues: SceneStorageValues? {
        get { self[SceneStorageValuesKey.self]?.base }
        set { self[SceneStorageValuesKey.self] = newValue.map(WeakBox.init) }
    }
}

// MARK: - CachedEnvironment.ID + SceneStorage

extension CachedEnvironment.ID {
    static let sceneStorageValues: CachedEnvironment.ID = .init()
    static let sceneStorageDomain: CachedEnvironment.ID = .init()
}

// MARK: - _GraphInputs + SceneStorage

extension _GraphInputs {
    var sceneStorageValues: Attribute<SceneStorageValues?> {
        mapEnvironment(id: .sceneStorageValues) { $0.sceneStorageValues }
    }

    var sceneStorageDomain: Attribute<String?> {
        mapEnvironment(id: .sceneStorageDomain) { $0.sceneStorageDomain }
    }
}
