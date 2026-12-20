//
//  SceneStorageCompatibilityTests.swift
//  OpenSwiftUICompatibilityTests

import Foundation
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.serialized)
struct SceneStorageCompatibilityTests {
    private enum IntMode: Int, Equatable {
        case first = 1
        case second = 2
    }

    private enum StringMode: String, Equatable {
        case light
        case dark
    }

    @Test
    func defaultValuesAndInitializersOutsideScene() throws {
        let boolStorage = SceneStorage(wrappedValue: true, "boolKey")
        #expect(boolStorage.wrappedValue == true)
        #expect(boolStorage.projectedValue.wrappedValue == true)

        let intStorage = SceneStorage(wrappedValue: 42, "intKey")
        #expect(intStorage.wrappedValue == 42)
        intStorage.wrappedValue = 99
        #expect(intStorage.wrappedValue == 42)

        let doubleStorage = SceneStorage(wrappedValue: 1.5, "doubleKey")
        #expect(doubleStorage.wrappedValue == 1.5)

        let stringStorage = SceneStorage(wrappedValue: "initial", "stringKey")
        #expect(stringStorage.wrappedValue == "initial")

        let defaultURL = try #require(URL(string: "https://example.com"))
        let urlStorage = SceneStorage(wrappedValue: defaultURL, "urlKey")
        #expect(urlStorage.wrappedValue == defaultURL)

        if #available(iOS 18.0, macOS 15.0, tvOS 18.0, watchOS 11.0, visionOS 2.0, *) {
            let defaultDate = Date(timeIntervalSince1970: 1_000)
            let dateStorage = SceneStorage(wrappedValue: defaultDate, "dateKey")
            #expect(dateStorage.wrappedValue == defaultDate)

            let optDateStorage = SceneStorage<Date?>("optDateKey")
            #expect(optDateStorage.wrappedValue == nil)
        }

        let defaultData = Data([0x01, 0x02])
        let dataStorage = SceneStorage(wrappedValue: defaultData, "dataKey")
        #expect(dataStorage.wrappedValue == defaultData)

        let intModeStorage = SceneStorage(wrappedValue: IntMode.first, "intModeKey")
        #expect(intModeStorage.wrappedValue == .first)

        let stringModeStorage = SceneStorage(wrappedValue: StringMode.light, "stringModeKey")
        #expect(stringModeStorage.wrappedValue == .light)

        #expect(SceneStorage<Bool?>("optBoolKey").wrappedValue == nil)
        #expect(SceneStorage<Int?>("optIntKey").wrappedValue == nil)
        #expect(SceneStorage<Double?>("optDoubleKey").wrappedValue == nil)
        #expect(SceneStorage<String?>("optStringKey").wrappedValue == nil)
        #expect(SceneStorage<URL?>("optURLKey").wrappedValue == nil)
        #expect(SceneStorage<Data?>("optDataKey").wrappedValue == nil)

        if #available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *) {
            #expect(SceneStorage<StringMode?>("optStringModeKey").wrappedValue == nil)
            #expect(SceneStorage<IntMode?>("optIntModeKey").wrappedValue == nil)
        }
    }

    @Test
    func viewWithoutSceneLifecycleFallsBackToDefaultValue() async throws {
        @MainActor
        enum Helper {
            static var observedValue: String?
            static var observedBindingValue: String?
            static var didResume = false
        }
        Helper.observedValue = nil
        Helper.observedBindingValue = nil
        Helper.didResume = false

        struct ContentView: View {
            @SceneStorage("fallbackKey") var text = "fallback"
            var continuation: UnsafeContinuation<Void, Never>

            var body: some View {
                let _ = {
                    Helper.observedValue = text
                    Helper.observedBindingValue = $text.wrappedValue
                    if !Helper.didResume {
                        Helper.didResume = true
                        continuation.resume()
                    }
                }()
                Color.white
            }
        }

        try await triggerLayoutWithWindow { continuation in
            PlatformHostingController(
                rootView: ContentView(continuation: continuation)
            )
        }

        #expect(Helper.observedValue == "fallback")
        #expect(Helper.observedBindingValue == "fallback")
    }
}
