//
//  SceneStorageTests.swift
//  OpenSwiftUITests

import Foundation
import OpenAttributeGraphShims
@_spi(OverlaySupport)
@_spi(Private)
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.serialized)
struct SceneStorageTests {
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

    @Test(containsRuntimeIssue("Accessing a SceneStorage value outside of being installed on a View or outside OpenSwiftUI App Lifecycle. This will always return the default value."))
    func defaultValuesOutsideView() throws {
        let boolStorage = SceneStorage(wrappedValue: true, "boolKey")
        #expect(boolStorage.wrappedValue == true)

        let intStorage = SceneStorage(wrappedValue: 42, "intKey")
        #expect(intStorage.wrappedValue == 42)
        intStorage.wrappedValue = 99
        #expect(intStorage.wrappedValue == 42)

        let doubleStorage = SceneStorage(wrappedValue: 3.5, "doubleKey")
        #expect(doubleStorage.wrappedValue == 3.5)

        let stringStorage = SceneStorage(wrappedValue: "hello", "stringKey")
        #expect(stringStorage.wrappedValue == "hello")

        let defaultURL = try #require(URL(string: "https://example.com"))
        let urlStorage = SceneStorage(wrappedValue: defaultURL, "urlKey")
        #expect(urlStorage.wrappedValue == defaultURL)

        let defaultDate = Date(timeIntervalSince1970: 1_234)
        let dateStorage = SceneStorage(wrappedValue: defaultDate, "dateKey")
        #expect(dateStorage.wrappedValue == defaultDate)

        let defaultData = Data([0x01, 0x02, 0x03])
        let dataStorage = SceneStorage(wrappedValue: defaultData, "dataKey")
        #expect(dataStorage.wrappedValue == defaultData)

        let intEnumStorage = SceneStorage(wrappedValue: IntEnum.first, "intEnumKey")
        #expect(intEnumStorage.wrappedValue == .first)

        let stringEnumStorage = SceneStorage(wrappedValue: StringEnum.alpha, "stringEnumKey")
        #expect(stringEnumStorage.wrappedValue == .alpha)

        #expect(SceneStorage<Bool?>("optBool").wrappedValue == nil)
        #expect(SceneStorage<Int?>("optInt").wrappedValue == nil)
        #expect(SceneStorage<Double?>("optDouble").wrappedValue == nil)
        #expect(SceneStorage<String?>("optString").wrappedValue == nil)
        #expect(SceneStorage<URL?>("optURL").wrappedValue == nil)
        #expect(SceneStorage<Date?>("optDate").wrappedValue == nil)
        #expect(SceneStorage<Data?>("optData").wrappedValue == nil)
        #expect(SceneStorage<StringEnum?>("optStringEnum").wrappedValue == nil)
        #expect(SceneStorage<IntEnum?>("optIntEnum").wrappedValue == nil)

        let defaultRecord = CodableRecord(name: "default", count: 1)
        let codableStorage = SceneStorage(wrappedValue: defaultRecord, "codableKey")
        #expect(codableStorage.wrappedValue == defaultRecord)

        let overlayStorage = SceneStorage(codableValue: defaultRecord, "overlayCodableKey")
        #expect(overlayStorage.wrappedValue == defaultRecord)

        let optCodableStorage: SceneStorage<CodableRecord?> = SceneStorage("optCodableKey")
        #expect(optCodableStorage.wrappedValue == nil)

        let optOverlayStorage: SceneStorage<CodableRecord?> = SceneStorage(keyForCodable: "optOverlayCodableKey")
        #expect(optOverlayStorage.wrappedValue == nil)
    }

    @Test(containsRuntimeIssue("Creating a Binding to SceneStorage value outside of being installed on a View. This will result in a constant Binding of the default value and will not update."))
    func projectedValueOutsideView() {
        let boolStorage = SceneStorage(wrappedValue: true, "boolKey")
        let binding = boolStorage.projectedValue
        #expect(binding.wrappedValue == true)
        binding.wrappedValue = false
        #expect(binding.wrappedValue == true)
    }

    @Test
    func sceneStorageDomainNestingAndReset() {
        var env = EnvironmentValues()
        #expect(env.sceneStorageDomain == nil)

        env.sceneStorageDomain = "outer"
        #expect(env.sceneStorageDomain == "outer")

        env.sceneStorageDomain = "inner"
        #expect(env.sceneStorageDomain == "outer/inner")

        env.sceneStorageDomain = nil
        #expect(env.sceneStorageDomain == nil)

        env.sceneStorageDomain = "fresh"
        #expect(env.sceneStorageDomain == "fresh")
    }

    @Test
    func sceneStorageValuesEncodedPassthrough() {
        let initial: [AnyHashable: Any] = ["k1": "v1", "k2": 7]
        let values = SceneStorageValues(encodedValues: initial)
        #expect(values.encodedValueCount == 2)

        let restored = values.restoredValue()
        #expect(restored["k1"] as? String == "v1")
        #expect(restored["k2"] as? Int == 7)
    }

    @Test
    func sendableConformance() {
        func requireSendable<T: Sendable>(_: T) {}
        requireSendable(SceneStorage(wrappedValue: 1, "sendableInt"))
        requireSendable(SceneStorage(wrappedValue: "abc", "sendableString"))
    }

    #if os(macOS)
    @Test
    func persistAndRestoreValuesViaCoder() throws {
        let originalURL = try #require(URL(string: "https://example.com/scene"))
        let originalData = Data([0xDE, 0xAD, 0xBE, 0xEF])
        let source = SceneStorageValues(encodedValues: [
            "name": "window-1",
            "count": 12,
            "url": originalURL,
            "blob": originalData,
        ])

        let secureArchiver = NSKeyedArchiver(requiringSecureCoding: true)
        source.persistValues(to: secureArchiver)
        secureArchiver.finishEncoding()

        let secureUnarchiver = try NSKeyedUnarchiver(forReadingFrom: secureArchiver.encodedData)
        secureUnarchiver.requiresSecureCoding = true
        defer { secureUnarchiver.finishDecoding() }

        let restoredSecure = SceneStorageValues(encodedValues: [:])
        restoredSecure.restoreValues(from: secureUnarchiver)
        let secureDict = restoredSecure.restoredValue()
        #expect(secureDict["name"] as? String == "window-1")
        #expect(secureDict["count"] as? Int == 12)
        #expect(secureDict["url"] as? URL == originalURL)
        #expect(secureDict["blob"] as? Data == originalData)
        #expect(restoredSecure.encodedValueCount == 4)

        let legacyArchiver = NSKeyedArchiver(requiringSecureCoding: false)
        source.persistValues(to: legacyArchiver)
        legacyArchiver.finishEncoding()

        let legacyUnarchiver = try NSKeyedUnarchiver(forReadingFrom: legacyArchiver.encodedData)
        legacyUnarchiver.requiresSecureCoding = false
        defer { legacyUnarchiver.finishDecoding() }

        let restoredLegacy = SceneStorageValues(encodedValues: [:])
        restoredLegacy.restoreValues(from: legacyUnarchiver)
        let legacyDict = restoredLegacy.restoredValue()
        #expect(legacyDict["name"] as? String == "window-1")
        #expect(legacyDict["count"] as? Int == 12)
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func hostingViewSceneStorageHostAndRestorableState() throws {
        let host = NSHostingView(rootView: EmptyView())
        #expect(host.as(SceneStorageHost.self) != nil)
        #expect(host.sceneStorageValues == nil)

        host.identifier = NSUserInterfaceItemIdentifier("test-hosting-view")
        let archiver = NSKeyedArchiver(requiringSecureCoding: true)
        host.encodeRestorableState(with: archiver)
        archiver.finishEncoding()
        let storage = try #require(host.sceneStorageValues)
        #expect(storage.associatedHost === host)

        storage.replaceAllValues(with: ["savedKey": "savedValue", "savedCount": 42])
        let persistArchiver = NSKeyedArchiver(requiringSecureCoding: true)
        host.encodeRestorableState(with: persistArchiver)
        persistArchiver.finishEncoding()

        let restoredHost = NSHostingView(rootView: EmptyView())
        restoredHost.identifier = NSUserInterfaceItemIdentifier("test-hosting-view")
        let unarchiver = try NSKeyedUnarchiver(forReadingFrom: persistArchiver.encodedData)
        unarchiver.requiresSecureCoding = true
        defer { unarchiver.finishDecoding() }
        restoredHost.restoreState(with: unarchiver)

        let restoredStorage = try #require(restoredHost.sceneStorageValues)
        let restored = restoredStorage.restoredValue()
        #expect(restored["savedKey"] as? String == "savedValue")
        #expect(restored["savedCount"] as? Int == 42)
        restoredHost.sceneStorageDidChange()
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func windowControllerRestorableState() throws {
        let sourceValues = SceneStorageValues(encodedValues: [
            "windowTitle": "restored",
            "windowCount": 17,
        ])
        let item = SceneList.Item(
            value: .settings(AnyView(EmptyView())),
            id: .string("test-window-scene"),
            version: DisplayList.Version(),
            environment: EnvironmentValues()
        )
        let sourceHostingVC = NSHostingController(
            rootView: EmptyView().rootEnvironment(sceneStorageValues: sourceValues)
        )
        let sourceController = WindowController(
            sourceHostingVC,
            item: item,
            sceneStorageValues: sourceValues
        )
        let sourceWindow = try #require(sourceController.window)
        #expect(sourceWindow.delegate === sourceController)
        #expect(sourceHostingVC.host.sceneStorageValues == nil)
        #expect(sourceController.responds(to: #selector(NSWindowDelegate.window(_:willEncodeRestorableState:))))
        #expect(sourceController.responds(to: #selector(NSWindowDelegate.window(_:didDecodeRestorableState:))))

        let archiver = NSKeyedArchiver(requiringSecureCoding: true)
        sourceController.window(sourceWindow, willEncodeRestorableState: archiver)
        archiver.finishEncoding()

        let restoredValues = SceneStorageValues()
        let restoredHostingVC = NSHostingController(
            rootView: EmptyView().rootEnvironment(sceneStorageValues: restoredValues)
        )
        let restoredController = WindowController(
            restoredHostingVC,
            item: item,
            sceneStorageValues: restoredValues
        )
        let restoredWindow = try #require(restoredController.window)

        let unarchiver = try NSKeyedUnarchiver(forReadingFrom: archiver.encodedData)
        unarchiver.requiresSecureCoding = true
        defer { unarchiver.finishDecoding() }
        restoredController.window(restoredWindow, didDecodeRestorableState: unarchiver)

        let decodedSceneID = unarchiver.decodeObject(
            of: NSString.self,
            forKey: "org.OpenSwiftUIProject.OpenSwiftUI.sceneID"
        ) as String?
        #expect(decodedSceneID == "test-window-scene")

        let restored = restoredValues.restoredValue()
        #expect(restored["windowTitle"] as? String == "restored")
        #expect(restored["windowCount"] as? Int == 17)
    }
    #endif

    #if canImport(Darwin)
    @Test(.disabled(if: attributeGraphVendor == .oag))
    func viewRestoresUpdatesAndEncodesAllSupportedTypes() async throws {
        let initialRecord = CodableRecord(name: "restored", count: 5)
        let updatedRecord = CodableRecord(name: "saved", count: 9)
        let initialRecordData = try JSONEncoder().encode(initialRecord)
        let initialURL = try #require(URL(string: "https://example.com/initial"))
        let updatedURL = try #require(URL(string: "https://example.com/updated"))
        let initialDate = Date(timeIntervalSince1970: 500)
        let updatedDate = Date(timeIntervalSince1970: 900)
        let initialData = Data([0x01])
        let updatedData = Data([0x02, 0x03])

        let values = SceneStorageValues(encodedValues: [
            "flag": true,
            "count": 10,
            "ratio": 1.25,
            "title": "restored-title",
            "link": initialURL,
            "date": initialDate,
            "blob": initialData,
            "intEnum": IntEnum.second.rawValue,
            "strEnum": StringEnum.beta.rawValue,
            "optInt": 77,
            "optStrEnum": StringEnum.alpha.rawValue,
            "codable": initialRecordData,
        ])

        struct Snapshot: Equatable {
            var flag: Bool
            var count: Int
            var ratio: Double
            var title: String
            var link: URL
            var date: Date
            var blob: Data
            var intEnum: IntEnum
            var strEnum: StringEnum
            var optInt: Int?
            var optStrEnum: StringEnum?
            var record: CodableRecord
        }

        @MainActor
        enum Helper {
            static var counts: [Int] = []
            static var initialSnapshot: Snapshot?
            static var didResume = false
        }
        Helper.counts = []
        Helper.initialSnapshot = nil
        Helper.didResume = false

        struct ContentView: View {
            @SceneStorage("flag") var flag = false
            @SceneStorage("count") var count = 0
            @SceneStorage("ratio") var ratio = 0.0
            @SceneStorage("title") var title = "default"
            @SceneStorage("link") var link = URL(string: "https://example.com/default")!
            @SceneStorage("date") var date = Date(timeIntervalSince1970: 0)
            @SceneStorage("blob") var blob = Data()
            @SceneStorage("intEnum") var intEnum: IntEnum = .first
            @SceneStorage("strEnum") var strEnum: StringEnum = .alpha
            @SceneStorage("optInt") var optInt: Int?
            @SceneStorage("optStrEnum") var optStrEnum: StringEnum?
            @SceneStorage("codable") var record = CodableRecord(name: "default", count: 0)

            var updatedURL: URL
            var updatedDate: Date
            var updatedData: Data
            var updatedRecord: CodableRecord
            var continuation: UnsafeContinuation<Void, Never>

            var body: some View {
                let _ = Helper.counts.append(count)
                let _ = {
                    if Helper.initialSnapshot == nil {
                        Helper.initialSnapshot = Snapshot(
                            flag: flag,
                            count: count,
                            ratio: ratio,
                            title: title,
                            link: link,
                            date: date,
                            blob: blob,
                            intEnum: intEnum,
                            strEnum: strEnum,
                            optInt: optInt,
                            optStrEnum: optStrEnum,
                            record: record
                        )
                    }
                    if count == 20, record == updatedRecord, !Helper.didResume {
                        Helper.didResume = true
                        continuation.resume()
                    }
                }()
                Color.white
                    .onAppear {
                        flag = false
                        $count.wrappedValue = 20
                        ratio = 2.5
                        title = "updated-title"
                        link = updatedURL
                        date = updatedDate
                        blob = updatedData
                        intEnum = .first
                        strEnum = .alpha
                        optInt = 88
                        optStrEnum = .beta
                        record = updatedRecord
                    }
            }
        }

        try await triggerLayoutWithWindow { continuation in
            PlatformHostingController(
                rootView: ContentView(
                    updatedURL: updatedURL,
                    updatedDate: updatedDate,
                    updatedData: updatedData,
                    updatedRecord: updatedRecord,
                    continuation: continuation
                )
                .environment(\.sceneStorageValues, values)
            )
        }

        let initialSnapshot = try #require(Helper.initialSnapshot)
        #expect(initialSnapshot == Snapshot(
            flag: true,
            count: 10,
            ratio: 1.25,
            title: "restored-title",
            link: initialURL,
            date: initialDate,
            blob: initialData,
            intEnum: .second,
            strEnum: .beta,
            optInt: 77,
            optStrEnum: .alpha,
            record: initialRecord
        ))
        #expect(Helper.counts.first == 10)
        #expect(Helper.counts.last == 20)
        #expect(values.encodedValueCount == 0)

        let encoded = values.restoredValue()
        #expect(encoded["flag"] as? Bool == false)
        #expect(encoded["count"] as? Int == 20)
        #expect(encoded["ratio"] as? Double == 2.5)
        #expect(encoded["title"] as? String == "updated-title")
        #expect(encoded["link"] as? URL == updatedURL)
        #expect(encoded["date"] as? Date == updatedDate)
        #expect(encoded["blob"] as? Data == updatedData)
        #expect(encoded["intEnum"] as? Int == IntEnum.first.rawValue)
        #expect(encoded["strEnum"] as? String == StringEnum.alpha.rawValue)
        #expect(encoded["optInt"] as? Int == 88)
        #expect(encoded["optStrEnum"] as? String == StringEnum.beta.rawValue)
        let savedRecordData = try #require(encoded["codable"] as? Data)
        #expect(try JSONDecoder().decode(CodableRecord.self, from: savedRecordData) == updatedRecord)
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func sharedKeyAcrossSiblingViewsAndDomainIsolation() async throws {
        let values = SceneStorageValues(encodedValues: [
            "shared": "initial",
            "outer/inner/scoped": "restored-scoped",
        ])

        @MainActor
        enum Helper {
            static var writerValues: [String] = []
            static var readerValues: [String] = []
            static var scopedValues: [String] = []
            static var didResume = false
        }
        Helper.writerValues = []
        Helper.readerValues = []
        Helper.scopedValues = []
        Helper.didResume = false

        struct WriterView: View {
            @SceneStorage("shared") var text = "default"

            var body: some View {
                let _ = Helper.writerValues.append(text)
                Color.white
                    .onAppear {
                        text = "propagated"
                    }
            }
        }

        struct ReaderView: View {
            @SceneStorage("shared") var text = "default"
            var continuation: UnsafeContinuation<Void, Never>

            var body: some View {
                let _ = Helper.readerValues.append(text)
                let _ = {
                    if text == "propagated", !Helper.didResume {
                        Helper.didResume = true
                        continuation.resume()
                    }
                }()
                Color.white
            }
        }

        struct ScopedView: View {
            @SceneStorage("scoped") var scoped = "fallback"

            var body: some View {
                let _ = Helper.scopedValues.append(scoped)
                Color.white
                    .onAppear {
                        scoped = "updated-scoped"
                    }
            }
        }

        try await triggerLayoutWithWindow { continuation in
            PlatformHostingController(
                rootView: VStack {
                    WriterView()
                    ReaderView(continuation: continuation)
                    ScopedView()
                        .sceneStorageDomain("inner")
                        .sceneStorageDomain("outer")
                }
                .environment(\.sceneStorageValues, values)
            )
        }

        #expect(Helper.writerValues.first == "initial")
        #expect(Helper.readerValues.first == "initial")
        #expect(Helper.readerValues.last == "propagated")
        #expect(Helper.scopedValues.first == "restored-scoped")

        let encoded = values.restoredValue()
        #expect(encoded["shared"] as? String == "propagated")
        #expect(encoded["outer/inner/scoped"] as? String == "updated-scoped")
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func replaceAllValuesUpdatesLiveLocations() async throws {
        let values = SceneStorageValues(encodedValues: [:])
        let replacementRecord = CodableRecord(name: "replaced", count: 99)
        let replacementRecordData = try JSONEncoder().encode(replacementRecord)

        @MainActor
        enum Helper {
            static var observedCount: [Int] = []
            static var observedEnum: [StringEnum] = []
            static var observedRecord: [CodableRecord] = []
            static var didResume = false
        }
        Helper.observedCount = []
        Helper.observedEnum = []
        Helper.observedRecord = []
        Helper.didResume = false

        struct ContentView: View {
            @SceneStorage("count") var count = 1
            @SceneStorage("mode") var mode: StringEnum = .alpha
            @SceneStorage("record") var record = CodableRecord(name: "init", count: 0)
            var values: SceneStorageValues
            var replacementRecordData: Data
            var continuation: UnsafeContinuation<Void, Never>

            var body: some View {
                let _ = Helper.observedCount.append(count)
                let _ = Helper.observedEnum.append(mode)
                let _ = Helper.observedRecord.append(record)
                let _ = {
                    if count == 77, mode == .beta, record.name == "replaced", !Helper.didResume {
                        Helper.didResume = true
                        continuation.resume()
                    }
                }()
                Color.white
                    .onAppear {
                        values.replaceAllValues(with: [
                            "count": 77,
                            "mode": StringEnum.beta.rawValue,
                            "record": replacementRecordData,
                            "unclaimed": "extra",
                        ])
                    }
            }
        }

        try await triggerLayoutWithWindow { continuation in
            PlatformHostingController(
                rootView: ContentView(
                    values: values,
                    replacementRecordData: replacementRecordData,
                    continuation: continuation
                )
                .environment(\.sceneStorageValues, values)
            )
        }

        #expect(Helper.observedCount.first == 1)
        #expect(Helper.observedCount.last == 77)
        #expect(Helper.observedEnum.last == .beta)
        #expect(Helper.observedRecord.last == replacementRecord)
        #expect(values.encodedValueCount == 1)
    }
    #endif
}
