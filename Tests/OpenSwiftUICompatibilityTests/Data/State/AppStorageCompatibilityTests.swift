//
//  AppStorageCompatibilityTests.swift
//  OpenSwiftUICompatibilityTests

import Foundation
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.serialized)
struct AppStorageCompatibilityTests {
    private enum Mode: String, Equatable {
        case light
        case dark
    }

    private func makeIsolatedStore() -> (store: UserDefaults, cleanup: () -> Void) {
        let suiteName = "org.OpenSwiftUIProject.OpenSwiftUI.AppStorageCompatibilityTests.\(UUID().uuidString)"
        let store = UserDefaults(suiteName: suiteName)!
        return (store, { store.removePersistentDomain(forName: suiteName) })
    }

    @Test
    func viewUpdatesOnWrite() async throws {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        @MainActor
        enum Helper {
            static var observedValues: [Int] = []
            static var didResume = false
        }
        Helper.observedValues = []
        Helper.didResume = false

        struct ContentView: View {
            @AppStorage private var count: Int
            var continuation: UnsafeContinuation<Void, Never>

            init(store: UserDefaults, continuation: UnsafeContinuation<Void, Never>) {
                self._count = AppStorage(wrappedValue: 0, "count", store: store)
                self.continuation = continuation
            }

            var body: some View {
                let _ = Helper.observedValues.append(count)
                let _ = {
                    if count == 2, !Helper.didResume {
                        Helper.didResume = true
                        continuation.resume()
                    }
                }()
                Color.white
                    .onAppear {
                        count = 1
                        count = 2
                    }
            }
        }

        try await triggerLayoutWithWindow { continuation in
            PlatformHostingController(
                rootView: ContentView(store: store, continuation: continuation)
            )
        }
        #expect(Helper.observedValues.first == 0)
        #expect(Helper.observedValues.last == 2)
        #expect(store.integer(forKey: "count") == 2)
    }

    @Test
    func viewUpdatesOnExternalDefaultsChange() async throws {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        @MainActor
        enum Helper {
            static var observedValues: [String] = []
            static var didResume = false
        }
        Helper.observedValues = []
        Helper.didResume = false

        struct ContentView: View {
            @AppStorage private var name: String
            var store: UserDefaults
            var continuation: UnsafeContinuation<Void, Never>

            init(store: UserDefaults, continuation: UnsafeContinuation<Void, Never>) {
                self._name = AppStorage(wrappedValue: "initial", "username", store: store)
                self.store = store
                self.continuation = continuation
            }

            var body: some View {
                let _ = Helper.observedValues.append(name)
                let _ = {
                    if name == "external", !Helper.didResume {
                        Helper.didResume = true
                        continuation.resume()
                    }
                }()
                Color.white
                    .onAppear {
                        store.set("external", forKey: "username")
                    }
            }
        }

        try await triggerLayoutWithWindow { continuation in
            PlatformHostingController(
                rootView: ContentView(store: store, continuation: continuation)
            )
        }
        #expect(Helper.observedValues.first == "initial")
        #expect(Helper.observedValues.last == "external")
    }

    @Test
    func viewUpdatesOnDottedKeyChange() async throws {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        @MainActor
        enum Helper {
            static var observedValues: [Int] = []
            static var didResume = false
        }
        Helper.observedValues = []
        Helper.didResume = false

        struct ContentView: View {
            @AppStorage private var value: Int
            var store: UserDefaults
            var continuation: UnsafeContinuation<Void, Never>

            init(store: UserDefaults, continuation: UnsafeContinuation<Void, Never>) {
                self._value = AppStorage(wrappedValue: 0, "com.example.dotted.key", store: store)
                self.store = store
                self.continuation = continuation
            }

            var body: some View {
                let _ = Helper.observedValues.append(value)
                let _ = {
                    if value == 42, !Helper.didResume {
                        Helper.didResume = true
                        continuation.resume()
                    }
                }()
                Color.white
                    .onAppear {
                        store.set(42, forKey: "com.example.dotted.key")
                    }
            }
        }

        try await triggerLayoutWithWindow { continuation in
            PlatformHostingController(
                rootView: ContentView(store: store, continuation: continuation)
            )
        }
        #expect(Helper.observedValues.first == 0)
        #expect(Helper.observedValues.last == 42)
    }

    @Test
    func defaultAppStorageEnvironmentModifier() async throws {
        let (storeA, cleanupA) = makeIsolatedStore()
        let (storeB, cleanupB) = makeIsolatedStore()
        defer {
            cleanupA()
            cleanupB()
        }
        storeA.set("fromA", forKey: "sharedKey")
        storeB.set("fromB", forKey: "sharedKey")

        @MainActor
        enum Helper {
            static var observedValues: [String] = []
            static var didResume = false
        }
        Helper.observedValues = []
        Helper.didResume = false

        struct ChildView: View {
            @AppStorage("sharedKey") private var text = "fallback"
            var onObserved: (String) -> Void

            var body: some View {
                let _ = onObserved(text)
                Color.white
            }
        }

        struct ParentView: View {
            @State private var useSecond = false
            var storeA: UserDefaults
            var storeB: UserDefaults
            var continuation: UnsafeContinuation<Void, Never>

            var body: some View {
                ChildView { value in
                    Helper.observedValues.append(value)
                    if value == "fromB", !Helper.didResume {
                        Helper.didResume = true
                        continuation.resume()
                    }
                }
                .defaultAppStorage(useSecond ? storeB : storeA)
                .onAppear {
                    useSecond = true
                }
            }
        }

        try await triggerLayoutWithWindow { continuation in
            PlatformHostingController(
                rootView: ParentView(storeA: storeA, storeB: storeB, continuation: continuation)
            )
        }
        #expect(Helper.observedValues.first == "fromA")
        #expect(Helper.observedValues.last == "fromB")
    }

    @Test
    func bindingAndOptionalRawRepresentableInView() async throws {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        @MainActor
        enum Helper {
            static var observedModes: [Mode?] = []
            static var didResume = false
        }
        Helper.observedModes = []
        Helper.didResume = false

        struct EditorView: View {
            @Binding var mode: Mode?

            var body: some View {
                Color.white
                    .onAppear {
                        mode = .dark
                    }
            }
        }

        struct ContentView: View {
            @AppStorage private var mode: Mode?
            var continuation: UnsafeContinuation<Void, Never>

            init(store: UserDefaults, continuation: UnsafeContinuation<Void, Never>) {
                self._mode = AppStorage("modeKey", store: store)
                self.continuation = continuation
            }

            var body: some View {
                let _ = Helper.observedModes.append(mode)
                let _ = {
                    if mode == .dark, !Helper.didResume {
                        Helper.didResume = true
                        continuation.resume()
                    }
                }()
                EditorView(mode: $mode)
            }
        }

        try await triggerLayoutWithWindow { continuation in
            PlatformHostingController(
                rootView: ContentView(store: store, continuation: continuation)
            )
        }
        #expect(Helper.observedModes.first == .some(nil))
        #expect(Helper.observedModes.last == .some(.dark))
        #expect(store.string(forKey: "modeKey") == "dark")
    }

    @Test
    func sceneDefaultAppStorageCompiles() {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        struct TestScene: Scene {
            var store: UserDefaults

            var body: some Scene {
                WindowGroup {
                    Color.clear
                }
                .defaultAppStorage(store)
            }
        }

        let scene = TestScene(store: store)
        _ = scene.body
    }

    @Test
    func observableObjectPublishesAppStorageChanges() {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        final class Model: ObservableObject {
            @AppStorage var count: Int

            init(store: UserDefaults) {
                _count = AppStorage(wrappedValue: 0, "compatObservableCountKey", store: store)
            }
        }

        let model = Model(store: store)
        var fireCount = 0
        let cancellable = model.objectWillChange.sink {
            fireCount += 1
        }
        defer { cancellable.cancel() }

        #expect(model.count == 0)

        store.set(5, forKey: "compatObservableCountKey")
        #expect(fireCount >= 1)
        #expect(model.count == 5)

        let afterExternalWrite = fireCount
        model.count = 1
        #expect(fireCount > afterExternalWrite)
        #expect(model.count == 1)
        #expect(store.integer(forKey: "compatObservableCountKey") == 1)

        let afterDirectWrite = fireCount
        store.set(2, forKey: "compatObservableCountKey")
        #expect(fireCount > afterDirectWrite)
        // Matches SwiftUI's UserDefaultLocation.set caching outside a View graph.
        #expect(model.count == 1)
    }

    @Test
    func toolbarLabelStyleInitializerAndStorage() {
        let (store, cleanup) = makeIsolatedStore()
        defer { cleanup() }

        let storage = AppStorage<ToolbarLabelStyle>("compatToolbarStyleKey", store: store)
        #expect(storage.wrappedValue == .automatic)

        #if os(macOS)
        storage.wrappedValue = .titleAndIcon
        #expect(storage.wrappedValue == .titleAndIcon)
        #expect(store.integer(forKey: "compatToolbarStyleKey") == 6)

        let reloaded = AppStorage<ToolbarLabelStyle>("compatToolbarStyleKey", store: store)
        #expect(reloaded.wrappedValue == .titleAndIcon)
        #endif
    }
}
