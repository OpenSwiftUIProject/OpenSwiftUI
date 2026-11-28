//
//  PickerUITests.swift
//  OpenSwiftUIUITests

import SnapshotTesting
import Testing
@testable import TestingHost

@MainActor
@Suite(.snapshots(record: .never, diffTool: diffTool))
struct PickerUITests {
    enum PopUpStyle: String, CaseIterable {
        case automatic, menu
    }

    @Test(arguments: PopUpStyle.allCases)
    func popUpSelection(style: PopUpStyle) {
        let example = PickerExample(selection: .blue)
        @ViewBuilder var picker: some View {
            switch style {
            case .automatic: example.pickerStyle(.automatic)
            case .menu: example.pickerStyle(.menu)
            }
        }

        withKnownIssue("PopUpButton currently renders EmptyView.") {
            openSwiftUIAssertSnapshot(
                of: picker,
                size: .init(width: 320, height: 100),
                named: style.rawValue
            )
        } when: {
            #if OPENSWIFTUI
            true
            #else
            false
            #endif
        } matching: { issue in
            issue.comments.contains { $0.rawValue.contains("does not match reference.") }
        }
    }

    @Test
    func inlineOptions() {
        openSwiftUIAssertSnapshot(
            of: PickerExample().pickerStyle(.inline),
            size: .init(width: 320, height: 280)
        )
    }

    @Test
    func segmentedSelections() {
        openSwiftUIAssertSnapshot(
            of: VStack(spacing: 0) {
                PickerExample(selection: .red)
                PickerExample(selection: .blue)
            }
            .pickerStyle(.segmented),
            size: .init(width: 320, height: 180)
        )
    }

    @Test
    func paletteOutsideMenu() {
        openSwiftUIAssertSnapshot(
            of: ReactionPaletteExample().padding(),
            size: .init(width: 320, height: 100)
        )
    }

    #if os(macOS)
    @Test
    func radioGroupLayouts() {
        openSwiftUIAssertSnapshot(
            of: RadioGroupPickerExample(),
            size: .init(width: 360, height: 240)
        )
    }
    #elseif os(iOS) || os(visionOS)
    @Test
    func wheelSelection() {
        openSwiftUIAssertSnapshot(
            of: PickerExample(selection: .blue).pickerStyle(.wheel),
            size: .init(width: 320, height: 280)
        )
    }
    #endif
}
