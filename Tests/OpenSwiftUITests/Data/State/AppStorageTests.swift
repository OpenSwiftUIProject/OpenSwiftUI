//
//  AppStorageTests.swift
//  OpenSwiftUITests

import Foundation
#if OPENSWIFTUI_OPENCOMBINE
import OpenCombine
#else
import Combine
#endif
@_spi(OverlaySupport)
@_spi(Private)
import OpenSwiftUI
import Testing

struct AppStorageTests {
    private enum IntEnum: Int, Equatable {
        case first = 1
        case second = 2
    }

    private enum StringEnum: String, Equatable {
        case alpha
        case beta
    }

    private struct CodableRecord: Codable, Equatable {
        var name: String
        var count: Int
    }

    private func makeIsolatedStore() -> (store: UserDefaults, cleanup: () -> Void) {
        let suiteName = "org.OpenSwiftUIProject.OpenSwiftUI.AppStorageTests.\(UUID().uuidString)"
        let store = UserDefaults(suiteName: suiteName)!
        return (store, { store.removePersistentDomain(forName: suiteName) })
    }

    @Test
    func primitiveTypesReadWrite() throws {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        let boolStorage = AppStorage(wrappedValue: true, "boolKey", store: store)
        #expect(boolStorage.wrappedValue == true)
        boolStorage.wrappedValue = false
        #expect(boolStorage.wrappedValue == false)
        #expect(store.object(forKey: "boolKey") as? Bool == false)

        let intStorage = AppStorage(wrappedValue: 42, "intKey", store: store)
        #expect(intStorage.wrappedValue == 42)
        intStorage.wrappedValue = -7
        #expect(intStorage.wrappedValue == -7)
        #expect(store.integer(forKey: "intKey") == -7)

        let doubleStorage = AppStorage(wrappedValue: 1.5, "doubleKey", store: store)
        #expect(doubleStorage.wrappedValue == 1.5)
        doubleStorage.wrappedValue = 3.25
        #expect(doubleStorage.wrappedValue == 3.25)
        #expect(store.double(forKey: "doubleKey") == 3.25)

        let stringStorage = AppStorage(wrappedValue: "initial", "stringKey", store: store)
        #expect(stringStorage.wrappedValue == "initial")
        stringStorage.wrappedValue = "updated"
        #expect(stringStorage.wrappedValue == "updated")
        #expect(store.string(forKey: "stringKey") == "updated")

        let defaultURL = try #require(URL(string: "https://example.com/default"))
        let updatedURL = try #require(URL(string: "https://example.com/updated"))
        let urlStorage = AppStorage(wrappedValue: defaultURL, "urlKey", store: store)
        #expect(urlStorage.wrappedValue == defaultURL)
        urlStorage.wrappedValue = updatedURL
        #expect(urlStorage.wrappedValue == updatedURL)
        #expect(store.url(forKey: "urlKey") == updatedURL)

        let defaultData = Data([0x01, 0x02])
        let updatedData = Data([0x0A, 0x0B, 0x0C])
        let dataStorage = AppStorage(wrappedValue: defaultData, "dataKey", store: store)
        #expect(dataStorage.wrappedValue == defaultData)
        dataStorage.wrappedValue = updatedData
        #expect(dataStorage.wrappedValue == updatedData)
        #expect(store.data(forKey: "dataKey") == updatedData)

        let defaultDate = Date(timeIntervalSince1970: 1_000)
        let updatedDate = Date(timeIntervalSince1970: 2_000)
        let dateStorage = AppStorage(wrappedValue: defaultDate, "dateKey", store: store)
        #expect(dateStorage.wrappedValue == defaultDate)
        dateStorage.wrappedValue = updatedDate
        #expect(dateStorage.wrappedValue == updatedDate)
        #expect(store.object(forKey: "dateKey") as? Date == updatedDate)
    }

    @Test
    func optionalTypesReadWriteAndRemove() throws {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        let boolStorage = AppStorage<Bool?>("optBool", store: store)
        #expect(boolStorage.wrappedValue == nil)
        boolStorage.wrappedValue = true
        #expect(boolStorage.wrappedValue == true)
        boolStorage.wrappedValue = nil
        #expect(boolStorage.wrappedValue == nil)
        #expect(store.object(forKey: "optBool") == nil)

        let intStorage = AppStorage<Int?>("optInt", store: store)
        #expect(intStorage.wrappedValue == nil)
        intStorage.wrappedValue = 99
        #expect(intStorage.wrappedValue == 99)
        intStorage.wrappedValue = nil
        #expect(intStorage.wrappedValue == nil)
        #expect(store.object(forKey: "optInt") == nil)

        let doubleStorage = AppStorage<Double?>("optDouble", store: store)
        #expect(doubleStorage.wrappedValue == nil)
        doubleStorage.wrappedValue = 2.5
        #expect(doubleStorage.wrappedValue == 2.5)
        doubleStorage.wrappedValue = nil
        #expect(doubleStorage.wrappedValue == nil)
        #expect(store.object(forKey: "optDouble") == nil)

        let stringStorage = AppStorage<String?>("optString", store: store)
        #expect(stringStorage.wrappedValue == nil)
        stringStorage.wrappedValue = "hello"
        #expect(stringStorage.wrappedValue == "hello")
        stringStorage.wrappedValue = nil
        #expect(stringStorage.wrappedValue == nil)
        #expect(store.object(forKey: "optString") == nil)

        let url = try #require(URL(string: "https://openswiftui.org"))
        let urlStorage = AppStorage<URL?>("optURL", store: store)
        #expect(urlStorage.wrappedValue == nil)
        urlStorage.wrappedValue = url
        #expect(urlStorage.wrappedValue == url)
        urlStorage.wrappedValue = nil
        #expect(urlStorage.wrappedValue == nil)
        #expect(store.object(forKey: "optURL") == nil)

        let data = Data([0xDE, 0xAD])
        let dataStorage = AppStorage<Data?>("optData", store: store)
        #expect(dataStorage.wrappedValue == nil)
        dataStorage.wrappedValue = data
        #expect(dataStorage.wrappedValue == data)
        dataStorage.wrappedValue = nil
        #expect(dataStorage.wrappedValue == nil)
        #expect(store.object(forKey: "optData") == nil)

        let date = Date(timeIntervalSince1970: 12_345)
        let dateStorage = AppStorage<Date?>("optDate", store: store)
        #expect(dateStorage.wrappedValue == nil)
        dateStorage.wrappedValue = date
        #expect(dateStorage.wrappedValue == date)
        dateStorage.wrappedValue = nil
        #expect(dateStorage.wrappedValue == nil)
        #expect(store.object(forKey: "optDate") == nil)
    }

    @Test
    func rawRepresentableAndOptionalRawRepresentable() {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        let intEnumStorage = AppStorage(wrappedValue: IntEnum.first, "intEnum", store: store)
        #expect(intEnumStorage.wrappedValue == .first)
        intEnumStorage.wrappedValue = .second
        #expect(intEnumStorage.wrappedValue == .second)
        #expect(store.integer(forKey: "intEnum") == 2)

        store.set(999, forKey: "invalidIntEnum")
        let fallbackIntEnum = AppStorage(wrappedValue: IntEnum.first, "invalidIntEnum", store: store)
        #expect(fallbackIntEnum.wrappedValue == .first)

        let stringEnumStorage = AppStorage(wrappedValue: StringEnum.alpha, "stringEnum", store: store)
        #expect(stringEnumStorage.wrappedValue == .alpha)
        stringEnumStorage.wrappedValue = .beta
        #expect(stringEnumStorage.wrappedValue == .beta)
        #expect(store.string(forKey: "stringEnum") == "beta")

        let optIntEnum = AppStorage<IntEnum?>("optIntEnum", store: store)
        #expect(optIntEnum.wrappedValue == nil)
        optIntEnum.wrappedValue = .second
        #expect(optIntEnum.wrappedValue == .second)
        optIntEnum.wrappedValue = nil
        #expect(optIntEnum.wrappedValue == nil)
        #expect(store.object(forKey: "optIntEnum") == nil)

        let optStringEnum = AppStorage<StringEnum?>("optStringEnum", store: store)
        #expect(optStringEnum.wrappedValue == nil)
        optStringEnum.wrappedValue = .beta
        #expect(optStringEnum.wrappedValue == .beta)
        optStringEnum.wrappedValue = nil
        #expect(optStringEnum.wrappedValue == nil)
        #expect(store.object(forKey: "optStringEnum") == nil)
    }

    @Test
    func scalarCoercionAndMissingKeyFallback() {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        store.set("1", forKey: "coercedBool")
        store.set("123", forKey: "coercedInt")
        store.set("4.5", forKey: "coercedDouble")

        let boolStorage = AppStorage(wrappedValue: false, "coercedBool", store: store)
        let intStorage = AppStorage(wrappedValue: 0, "coercedInt", store: store)
        let doubleStorage = AppStorage(wrappedValue: 0.0, "coercedDouble", store: store)
        #expect(boolStorage.wrappedValue == true)
        #expect(intStorage.wrappedValue == 123)
        #expect(doubleStorage.wrappedValue == 4.5)

        let missingBool = AppStorage(wrappedValue: true, "missingBool", store: store)
        let missingInt = AppStorage(wrappedValue: 55, "missingInt", store: store)
        let missingDouble = AppStorage(wrappedValue: 9.25, "missingDouble", store: store)
        #expect(missingBool.wrappedValue == true)
        #expect(missingInt.wrappedValue == 55)
        #expect(missingDouble.wrappedValue == 9.25)
    }

    @Test
    func codableSPIInitializers() {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        let initial = CodableRecord(name: "default", count: 1)
        let updated = CodableRecord(name: "saved", count: 7)

        let storage = AppStorage(wrappedValue: initial, "codableKey", store: store)
        #expect(storage.wrappedValue == initial)
        storage.wrappedValue = updated
        #expect(storage.wrappedValue == updated)

        let reloaded = AppStorage(codableValue: initial, "codableKey", store: store)
        #expect(reloaded.wrappedValue == updated)

        let optionalStorage = AppStorage<CodableRecord?>("optCodableKey", store: store)
        #expect(optionalStorage.wrappedValue == nil)
        optionalStorage.wrappedValue = updated
        #expect(optionalStorage.wrappedValue == updated)

        let overlayOptional = AppStorage<CodableRecord?>(keyForCodable: "optCodableKey", store: store)
        #expect(overlayOptional.wrappedValue == updated)
    }

    @Test
    func projectedValueBinding() {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        let storage = AppStorage(wrappedValue: 10, "bindingKey", store: store)
        let binding = storage.projectedValue
        #expect(binding.wrappedValue == 10)
        binding.wrappedValue = 25
        #expect(storage.wrappedValue == 25)
        #expect(store.integer(forKey: "bindingKey") == 25)
    }

    @Test
    func objectWillChangePublishesOnDirectWrite() {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        var storage = AppStorage(wrappedValue: 0, "publisherKey", store: store)
        let publisher = ObservableObjectPublisher()
        var fireCount = 0
        let cancellable = publisher.sink {
            fireCount += 1
        }
        defer { cancellable.cancel() }

        storage.objectWillChange = publisher
        #expect(storage.objectWillChange === publisher)

        storage.wrappedValue = 1
        #expect(fireCount >= 1)

        storage.objectWillChange = nil
        #expect(storage.objectWillChange == nil)
    }

    #if OPENSWIFTUI_OPENCOMBINE || OPENSWIFTUI_LINK_COMBINE_SPI
    @Test
    @MainActor
    func observableObjectSynthesizesObjectWillChange() {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        final class Model: ObservableObject {
            @AppStorage var count: Int
            @Published var label = "initial"

            init(store: UserDefaults) {
                _count = AppStorage(wrappedValue: 0, "observableCountKey", store: store)
            }
        }

        let model = Model(store: store)
        var fireCount = 0
        let cancellable = model.objectWillChange.sink {
            fireCount += 1
        }
        defer { cancellable.cancel() }

        #expect(model.count == 0)

        #if canImport(Darwin)
        store.set(5, forKey: "observableCountKey")
        #expect(fireCount >= 1)
        #expect(model.count == 5)
        #endif

        let afterExternalWrite = fireCount
        model.count = 1
        #expect(fireCount > afterExternalWrite)
        #expect(model.count == 1)
        #expect(store.integer(forKey: "observableCountKey") == 1)

        let afterDirectWrite = fireCount
        #if canImport(Darwin)
        store.set(2, forKey: "observableCountKey")
        #expect(fireCount > afterDirectWrite)
        #endif

        let afterStorageWrite = fireCount
        model.label = "updated"
        #expect(fireCount > afterStorageWrite)
    }
    #endif

    @Test
    func toolbarLabelStyleReadWrite() {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        let defaultStorage = AppStorage<ToolbarLabelStyle>("toolbarStyleKey", store: store)
        #expect(defaultStorage.wrappedValue == .automatic)

        #if os(macOS)
        defaultStorage.wrappedValue = .iconOnly
        #expect(defaultStorage.wrappedValue == .iconOnly)
        #expect(store.integer(forKey: "toolbarStyleKey") == 7)

        let reloaded = AppStorage<ToolbarLabelStyle>(wrappedValue: .titleOnly, "toolbarStyleKey", store: store)
        #expect(reloaded.wrappedValue == .iconOnly)

        store.set(6, forKey: "toolbarStyleKey")
        let freshRead = AppStorage<ToolbarLabelStyle>("toolbarStyleKey", store: store)
        #expect(freshRead.wrappedValue == .titleAndIcon)

        store.set(999, forKey: "toolbarStyleKey")
        let invalidFallback = AppStorage<ToolbarLabelStyle>(wrappedValue: .titleOnly, "toolbarStyleKey", store: store)
        #expect(invalidFallback.wrappedValue == .titleOnly)
        #endif
    }
}
