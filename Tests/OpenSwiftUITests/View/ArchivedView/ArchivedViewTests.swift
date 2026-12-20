//
//  ArchivedViewTests.swift
//  OpenSwiftUITests

import Foundation
import OpenAttributeGraphShims
import OpenCoreGraphicsShims
@_spi(Private)
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
@_spi(ForSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct ArchivedViewTests {
    @Test
    func readsStatesAndStableIDs() throws {
        let state = Data([
            0x0a, 0x0a,
            0x0d, 0x00, 0x00, 0x80, 0x3f,
            0x15, 0x00, 0x00, 0x00, 0x40,
            0x12, 0x08, 0x0a, 0x06, 0x12, 0x02, 0x12, 0x00, 0x1a, 0x00,
        ])
        let stableIDs = Data([0x0a, 0x06, 0x08, 0x09, 0x12, 0x02, 0x10, 0x07])
        let metadata = ArchivedViewCore.Metadata(stateAttachments: [0, 0], stableIDAttachment: 1, dataAttachment: 2)
        let data = try archive([state, stableIDs, Data([42])], metadata: metadata)
        let states = try _ArchivedViewStates(data: data)
        #expect(states.count == 2)
        let first = try states.state(at: 0)
        #expect(first.state.size == CGSize(width: 1, height: 2))
        #expect(first.state.list.items.count == 1)
        #expect(first.stableIDs?[.init(decodedValue: 9)]?.serial == 7)
        #expect(first.archiveID == metadata.archiveID)
        #expect(first.maxAnimationDuration == 2)
        #expect(first == states[0])
        #expect(first != states[1])
        #expect(states.auxiliaryData == Data([42]))
        #expect(states.attachment(at: 0) == state)
        #expect(states.attachment(at: -1) == nil)
        #expect(states.attachment(at: 4) == nil)
    }

    @Test
    func rejectsInvalidMetadata() throws {
        let incompatible = try archive([], metadata: .init(majorVersion: -1))
        do {
            _ = try _ArchivedViewStates(data: incompatible)
            Issue.record("Accepted an incompatible archive.")
        } catch _ArchivedViewStates.Error.invalidArchiveVersion {}

        let missing = try archive([], metadata: .init(stableIDAttachment: 1))
        do {
            _ = try _ArchivedViewStates(data: missing)
            Issue.record("Accepted an invalid stable ID attachment.")
        } catch _ArchivedViewStates.Error.invalidStableIDAttachment {}
    }

    @Test
    func invalidStatesDoNotPreventReadingOtherStates() throws {
        let data = try archive(
            [Data([0x12, 0x03, 0x0a]), Data()],
            metadata: .init(stateAttachments: [0, 1])
        )
        let states = try _ArchivedViewStates(data: data)
        #expect(throws: ProtobufDecoder.DecodingError.self) {
            try states.state(at: 0)
        }
        #expect(states[0].state.list.items.isEmpty)
        #expect(try states.state(at: 1).state.size == .zero)
        #expect(states.auxiliaryData == nil)
    }

    @Test
    func readsFileWithAndWithoutDelegate() throws {
        let data = try archive([Data([42])], metadata: .init(dataAttachment: 0))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try data.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let expected = try _ArchivedViewStates(data: data)
        let archives = [
            try _ArchivedViewStates(contentsOf: url),
            try _ArchivedViewStates(contentsOf: file),
            try _ArchivedViewStates(data: data, delegate: ImageDelegate()),
            try _ArchivedViewStates(contentsOf: url, delegate: ImageDelegate()),
            try _ArchivedViewStates(contentsOf: file, delegate: ImageDelegate()),
        ]
        for archive in archives {
            #expect(archive.metadata.archiveID == expected.metadata.archiveID)
            #expect(archive.auxiliaryData == Data([42]))
        }
        for archive in archives.suffix(3) {
            let delegate = try #require(archive.delegate)
            let id = UUID()
            #expect(throws: ImageDelegate.Failure.missing(id)) {
                try delegate.resolveImage(uuid: id)
            }
        }
    }

    @Test
    func readsDisplayListProperties() throws {
        let list = DisplayList(.init(
            .effect(.properties([.secondaryForegroundLayer, .privacySensitive, .archivesInteractiveControls]), .init()),
            frame: .zero, identity: .none, version: .init()
        ))
        let data = try ProtobufEncoder.encoding(_ArchivedViewStates.State(list: list))
        let states = try _ArchivedViewStates(data: archive([data], metadata: .init(stateAttachments: [0])))
        let view = try states.state(at: 0)
        #expect(!view.containsForegroundLayers)
        #expect(!view.containsForegroundLayers(level: .none))
        #expect(view.containsForegroundLayers(level: .secondary))
        #expect(view.containsPrivacySensitive)
        #expect(view.containsInteractiveControls)
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func enablesAccessibilityOnlyInTheArchivedEnvironment() {
        let host = _ArchivedViewHost(content: AccessibilityReader(), delegate: Delegate())
        host.environment.accessibilityEnabled = false
        #expect(host.preferenceValue(for: AccessibilityEnabled.self))
        #expect(!host.environment.accessibilityEnabled)
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func replaysExportedStates() throws {
        let host = _ArchivedViewHost(content: Color.black, delegate: Delegate())
        host.auxiliaryData = Data([1, 2, 3])
        host.encodesStableDisplayListIdentifiers = true
        let data = try host.archiveStates(count: 2) { index in
            host.size = CGSize(width: 40 + index, height: 20)
        }
        let states = try _ArchivedViewStates(data: data)
        #expect(states.auxiliaryData == host.auxiliaryData)
        #expect(states.count == 2)
        for index in states.indices {
            let view = try states.state(at: index)
            #expect(!view.state.list.items.isEmpty)
            #expect(view.stableIDs != nil)
            let size = CGSize(width: 40 + index, height: 20)
            checkPlayback(of: view, size: size)
        }
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func replacesRegisteredViewWithItsDisplayList() throws {
        Swatch.registerDecoder()
        let host = _ArchivedViewHost(content: Swatch(isDark: true), delegate: Delegate())
        host.size = CGSize(width: 12, height: 8)
        let data = try host.archiveStates(count: 1) { _ in }
        let view = try _ArchivedViewStates(data: data).state(at: 0)
        #expect(view.state.list.features.contains(.views))
        checkPlayback(of: view, size: host.size)
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func archivableViewUsesItsCustomLayoutDuringPlayback() {
        Update.perform {
            let graph = ViewGraph(rootViewType: Swatch.self, requestedOutputs: .layout)
            graph.setRootView(Swatch(isDark: false))
            graph.setProposedSize(CGSize(width: 100, height: 50))
            graph.instantiate()
            #expect(graph.sizeThatFits(.unspecified) == CGSize(width: 12, height: 8))
        }
    }

    private func checkPlayback(of view: _ArchivedView, size: CGSize) {
        Update.perform {
            let graph = ViewGraph(rootViewType: _ArchivedView.self, requestedOutputs: [.layout, .displayList])
            graph.setRootView(view)
            graph.setProposedSize(size)
            graph.instantiate()
            #expect(graph.sizeThatFits(.unspecified) == size)
            let (list, _) = graph.displayList()
            #expect(!list.items.isEmpty)
            #expect(!list.features.contains(.views))
        }
    }

    private struct Swatch: _ArchivableView {
        var isDark: Bool

        var body: some View {
            isDark ? Color.black : Color.white
        }

        nonisolated func sizeThatFits(in proposedSize: _ProposedSize) -> CGSize {
            CGSize(width: 12, height: 8)
        }
    }

    private struct AccessibilityReader: View {
        @Environment(\.accessibilityEnabled) private var isEnabled

        var body: some View {
            Color.black.preference(key: AccessibilityEnabled.self, value: isEnabled)
        }
    }

    private struct AccessibilityEnabled: HostPreferenceKey {
        static let defaultValue = false

        static func reduce(value: inout Bool, nextValue: () -> Bool) {
            value = value || nextValue()
        }
    }

    private struct ImageDelegate: ArchivedViewDelegate {
        enum Failure: Error, Equatable {
            case missing(UUID)
        }

        func resolveImage(uuid: UUID) throws -> Image.ResolvedUUID {
            throw Failure.missing(uuid)
        }
    }

    private struct Delegate: _ArchivedViewHostDelegate {
        mutating func viewDataNeedsUpdate() {}
    }

    private func archive(_ attachments: [Data], metadata: ArchivedViewCore.Metadata) throws -> Data {
        let writer = DataArchiveWriter()
        for data in attachments {
            _ = try writer.addAttachment(data: data)
        }
        _ = try writer.addAttachment(data: JSONEncoder().encode(metadata))
        return try writer.finalizeData()
    }
}
