//
//  HelpExample.swift
//  Shared

// TODO: Add automated tooltip UI / interaction test coverage when supported.
// - OpenSwiftUIUITests only captures static view snapshots without hover input.
// - OpenSwiftUIInteractionTests (Hammer) currently lacks hover / pointer-move
//   events on macOS and iOS, runs macOS inside an offscreen non-activating
//   HammerWindow, and snapshots only hosted view bounds (excluding separate
//   system tooltip windows/overlays).
// - Follow-up options:
//   1. Add SwiftUI vs OpenSwiftUI host parity tests in OpenSwiftUIInteractionTests
//      querying UIToolTipInteraction (iOS) / _dynamicToolTipManager (macOS).
//   2. Add a dedicated XCUITest (.uiTests) target for end-to-end macOS hover.

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

struct HelpExample: View {
    private let localizedHelp: LocalizedStringKey = "Help from a LocalizedStringKey"
    private let stringHelp = "Help from a String value"

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("LocalizedStringKey help")
                .padding(8)
                .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))
                .help(localizedHelp)

            Text("Text view help")
                .padding(8)
                .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))
                .help(Text("Help from a Text view"))

            Text("String help")
                .padding(8)
                .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))
                .help(stringHelp)

            HStack(spacing: 12) {
                Button("Enabled Button") {}
                    .help("Performs the enabled action")

                Button("Disabled Button") {}
                    .disabled(true)
                    .help("Unavailable while disabled")
            }

            Text("Empty help (no tooltip)")
                .padding(8)
                .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))
                .help("")

            Text("Hit testing disabled (no tooltip)")
                .padding(8)
                .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))
                .help("Should not appear")
                .allowsHitTesting(false)
        }
        .frame(width: 300, alignment: .leading)
        .padding()
    }
}

struct HelpHierarchyExample: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // DefaultHelpStyle pushes EmptyHelpStyle into its content, so an
            // outer .help(_:) applies to its subtree and wins over a direct
            // child .help(_:).
            VStack(alignment: .leading, spacing: 8) {
                Text("Inherits outer container help")
                    .padding(8)
                    .background(Color.blue.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))

                Text("Direct child help (outer wins)")
                    .padding(8)
                    .background(Color.green.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
                    .help("Suppressed by outer help")
            }
            .padding(12)
            .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 12))
            .help("Outer container help")

            // Sibling background and foreground branches resolve independently:
            // hovering the background padding shows the background tooltip,
            // while foreground children control their own tooltips.
            VStack(alignment: .leading, spacing: 8) {
                Text("Foreground child help")
                    .padding(8)
                    .background(Color.green.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
                    .help("Foreground child tooltip")

                Text("Foreground empty help (no tooltip)")
                    .padding(8)
                    .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
                    .help("")
            }
            .padding(16)
            .background {
                RoundedRectangle(cornerRadius: 12)
                    .fill(.quaternary)
                    .help("Background container help")
            }

            HStack(spacing: 12) {
                Text("Left")
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(Color.blue.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
                    .help("Left sibling tooltip")

                Text("Right")
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(Color.purple.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
                    .help("Right sibling tooltip")
            }
        }
        .frame(width: 300, alignment: .leading)
        .padding()
    }
}

struct HelpUpdateExample: View {
    @State private var helpEnabled = true
    @State private var useEmptyHelp = false
    @State private var count = 0

    private var dynamicHelp: String {
        useEmptyHelp ? "" : "Current count: \(count)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Attach help modifier", isOn: $helpEnabled)
            Toggle("Use empty help text", isOn: $useEmptyHelp)

            Button("Increment count (\(count))") {
                count += 1
            }

            if helpEnabled {
                targetLabel
                    .help(dynamicHelp)
            } else {
                targetLabel
            }
        }
        .frame(width: 300, alignment: .leading)
        .padding()
    }

    private var targetLabel: some View {
        Text(helpEnabled ? "Hover target (help attached)" : "Hover target (no help)")
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 8))
    }
}

#Preview("HelpExample") {
    HelpExample()
}

#Preview("HelpHierarchyExample") {
    HelpHierarchyExample()
}

#Preview("HelpUpdateExample") {
    HelpUpdateExample()
}
