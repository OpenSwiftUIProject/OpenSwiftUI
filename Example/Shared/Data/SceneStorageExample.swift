//
//  SceneStorageExample.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

private enum SceneStorageTab: String, CaseIterable {
    case overview
    case details
    case settings

    var next: Self {
        switch self {
        case .overview: .details
        case .details: .settings
        case .settings: .overview
        }
    }
}

private struct SceneStorageSiblingReader: View {
    @SceneStorage("example.scene.count") private var sharedCount = 0

    var body: some View {
        Text("Sibling @SceneStorage count: \(sharedCount)")
    }
}

struct SceneStorageExample: View {
    @SceneStorage("example.scene.count") private var count = 0
    @SceneStorage("example.scene.flag") private var flag = false
    @SceneStorage("example.scene.title") private var title = "Draft"
    @SceneStorage("example.scene.tab") private var tab: SceneStorageTab = .overview

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("@SceneStorage")

            VStack(alignment: .leading, spacing: 6) {
                Text("count: \(count)")
                Text("title: \(title)")
                Text("tab: \(tab.rawValue)")
                SceneStorageSiblingReader()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))

            Toggle("Flag", isOn: $flag)

            HStack(spacing: 8) {
                Button("+1") {
                    count += 1
                }
                Button("Cycle Title") {
                    title = title == "Draft" ? "Saved" : "Draft"
                }
                Button("Cycle Tab") {
                    tab = tab.next
                }
                Button("Reset") {
                    count = 0
                    flag = false
                    title = "Draft"
                    tab = .overview
                }
            }
        }
        .frame(width: 320, alignment: .leading)
        .padding()
    }
}

#Preview("SceneStorageExample") {
    SceneStorageExample()
}
