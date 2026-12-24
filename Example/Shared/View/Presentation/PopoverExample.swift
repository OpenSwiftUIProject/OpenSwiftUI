//
//  PopoverExample.swift
//  Shared

// TODO: Enable on iOS/visionOS once UIKit popover presentation bridge is implemented.
#if os(macOS)
#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

struct PopoverExample: View {
    @State private var isPresented = false
    @State private var dismissDisabled = false
    @State private var edgeIndex = 0

    private static let edges: [(name: String, edge: Edge?)] = [
        ("Automatic", nil),
        ("Top", .top),
        ("Bottom", .bottom),
        ("Leading", .leading),
        ("Trailing", .trailing),
    ]

    private var selectedEdge: (name: String, edge: Edge?) {
        Self.edges[edgeIndex]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Popover")
                .font(.headline)

            Toggle("Interactive dismiss disabled", isOn: $dismissDisabled)

            HStack(spacing: 8) {
                Button("Arrow Edge: \(selectedEdge.name)") {
                    edgeIndex = (edgeIndex + 1) % Self.edges.count
                }

                Button("Show Popover") {
                    isPresented = true
                }
                .popover(isPresented: $isPresented, arrowEdge: selectedEdge.edge) {
                    PopoverDetailContent(
                        title: "Popover Content",
                        subtitle: "Arrow edge: \(selectedEdge.name)",
                        dismissDisabled: dismissDisabled
                    )
                }
            }
        }
        .frame(width: 340, alignment: .leading)
        .padding()
    }
}

struct PopoverItemExample: View {
    struct Item: Identifiable {
        let id: String
        let title: String
        let detail: String
    }

    @State private var selectedItem: Item?

    private static let items: [Item] = [
        Item(id: "info", title: "Info", detail: "Presented using popover(item:)."),
        Item(id: "details", title: "Details", detail: "Switching items updates the popover."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Popover (Item)")
                .font(.headline)

            HStack(spacing: 8) {
                ForEach(Self.items) { item in
                    Button(item.title) {
                        selectedItem = item
                    }
                }
            }
            .popover(item: $selectedItem, attachmentAnchor: .point(.bottom), arrowEdge: .bottom) { item in
                PopoverDetailContent(
                    title: item.title,
                    subtitle: item.detail,
                    dismissDisabled: false
                )
            }
        }
        .frame(width: 340, alignment: .leading)
        .padding()
    }
}

struct PopoverAnchorExample: View {
    @State private var showPointPopover = false
    @State private var showRectPopover = false
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Popover Anchors & Resizing")
                .font(.headline)

            HStack(spacing: 12) {
                Button("Point Anchor (.bottomTrailing)") {
                    showPointPopover = true
                }
                .popover(
                    isPresented: $showPointPopover,
                    attachmentAnchor: .point(.bottomTrailing),
                    arrowEdge: .trailing
                ) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Dynamic Popover")
                            .font(.headline)
                        if expanded {
                            Text("Additional content expands the popover size automatically.")
                                .frame(width: 220, alignment: .leading)
                        }
                        Button(expanded ? "Collapse" : "Expand") {
                            expanded.toggle()
                        }
                    }
                    .padding()
                }

                Button("Rect Anchor") {
                    showRectPopover = true
                }
                .popover(
                    isPresented: $showRectPopover,
                    attachmentAnchor: .rect(.rect(CGRect(x: 8, y: 4, width: 24, height: 16))),
                    arrowEdge: .top
                ) {
                    PopoverDetailContent(
                        title: "Rect Anchor",
                        subtitle: "Attached to an explicit sub-rect.",
                        dismissDisabled: false
                    )
                }
            }
        }
        .frame(width: 360, alignment: .leading)
        .padding()
    }
}

private struct PopoverDetailContent: View {
    let title: String
    let subtitle: String
    let dismissDisabled: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPresented) private var isPresented

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(subtitle)
            Text("isPresented: \(isPresented ? "true" : "false")")
            Button("Dismiss") {
                dismiss()
            }
        }
        .padding()
        .frame(width: 220, alignment: .leading)
        .interactiveDismissDisabled(dismissDisabled)
    }
}

#Preview("PopoverExample") {
    PopoverExample()
}

#Preview("PopoverItemExample") {
    PopoverItemExample()
}

#Preview("PopoverAnchorExample") {
    PopoverAnchorExample()
}
#endif
