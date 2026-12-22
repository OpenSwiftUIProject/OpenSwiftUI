//
//  AppStorageExample.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

#if OPENSWIFTUI_OPENCOMBINE
import OpenCombine
#else
import Combine
#endif

import Foundation

private enum AppStorageTheme: String, CaseIterable {
    case system
    case light
    case dark

    var next: Self {
        switch self {
        case .system: .light
        case .light: .dark
        case .dark: .system
        }
    }
}

private final class AppStorageExampleModel: ObservableObject {
    @AppStorage("example.app.modelCount") var count = 0
}

struct AppStorageExample: View {
    @AppStorage("example.app.count") private var count = 0
    @AppStorage("example.app.enabled") private var enabled = false
    @AppStorage("example.app.note") private var note = "Hello"
    @AppStorage("example.app.theme") private var theme: AppStorageTheme = .system
    @StateObject private var model = AppStorageExampleModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("@AppStorage")

            VStack(alignment: .leading, spacing: 6) {
                Text("count: \(count)")
                Text("note: \(note)")
                Text("theme: \(theme.rawValue)")
                Text("ObservableObject count: \(model.count)")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))

            Toggle("Enabled", isOn: $enabled)

            HStack(spacing: 8) {
                Button("+1") {
                    count += 1
                }
                Button("Cycle Note") {
                    note = note == "Hello" ? "OpenSwiftUI" : "Hello"
                }
                Button("Cycle Theme") {
                    theme = theme.next
                }
            }

            HStack(spacing: 8) {
                Button("External +10") {
                    UserDefaults.standard.set(count + 10, forKey: "example.app.count")
                }
                Button("Model +1") {
                    model.count += 1
                }
                Button("Reset") {
                    count = 0
                    enabled = false
                    note = "Hello"
                    theme = .system
                    model.count = 0
                }
            }
        }
        .frame(width: 320, alignment: .leading)
        .padding()
    }
}

struct AppStorageCustomStoreExample: View {
    private static let suiteName = "org.OpenSwiftUIProject.OpenSwiftUI.Example.AppStorageCustomStore"
    private static let customStore = UserDefaults(suiteName: suiteName) ?? .standard

    var body: some View {
        CustomStoreContent()
            .defaultAppStorage(Self.customStore)
    }

    private struct CustomStoreContent: View {
        @AppStorage("counter") private var counter = 0

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                Text("defaultAppStorage(_:)")
                Text("Custom suite counter: \(counter)")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))
                HStack(spacing: 8) {
                    Button("+1") {
                        counter += 1
                    }
                    Button("Reset") {
                        counter = 0
                    }
                }
            }
            .frame(width: 320, alignment: .leading)
            .padding()
        }
    }
}

#Preview("AppStorageExample") {
    AppStorageExample()
}

#Preview("AppStorageCustomStoreExample") {
    AppStorageCustomStoreExample()
}
