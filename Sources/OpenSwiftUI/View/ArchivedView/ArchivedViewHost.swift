//
//  ArchivedViewHost.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 9BA9EC343DB1CA97E2396B69C07556E8 (SwiftUI)

public import Foundation
package import OpenCoreGraphicsShims
import OpenRenderBoxShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore
#if canImport(UniformTypeIdentifiers)
public import UniformTypeIdentifiers
#endif

// MARK: - _ArchivedViewHost

@_spi(Private)
@available(OpenSwiftUI_v2_0, *)
final public class _ArchivedViewHost<Content, Delegate>: AnyArchivedViewHost, ViewRendererHost where Content: View, Delegate: _ArchivedViewHostDelegate {
    package let viewGraph: ViewGraph

    #if canImport(Darwin) && !OPENSWIFTUI_SWIFT_LOG
    private let signposter = Signpost.archiving
    #endif

    package var propertiesNeedingUpdate: ViewRendererHostProperties = .init()

    package var renderingPhase: ViewRenderingPhase = .none

    package var currentTimestamp: Time = .init()

    package var externalUpdateCount: Int = 0

    private var ignoreUpdateRequests: Bool = false

    private var pendingIgnoredUpdates: Bool = false

    private var lastDisplayListVersion: DisplayList.Version = .init()

    private let stableIDRoot = DisplayList.StableIdentityRoot()

    private var archiveOptions: ArchivedViewInput.Value = .isArchived

    private var instantiatedArchiveOptions: ArchivedViewInput.Value = .init()

    public var content: Content {
        didSet {
            viewGraph.emptyTransaction()
            invalidateProperties(.rootView)
        }
    }

    public var environment: EnvironmentValues = .init() {
        didSet {
            viewGraph.emptyTransaction()
            invalidateProperties(.environment)
        }
    }

    public var size: CGSize = .zero {
        didSet {
            viewGraph.emptyTransaction()
            invalidateProperties([.size, .containerSize])
        }
    }

    public var safeAreaInsets: EdgeInsets = .zero {
        didSet {
            viewGraph.emptyTransaction()
            invalidateProperties([.safeArea, .containerSize])
        }
    }

    public var auxiliaryData: Data?

    public var delegate: Delegate

    public var encodesCustomFontsAsURLs: Bool {
        get { archiveOptions.flags.contains(.customFontURLs) }
        set { archiveOptions.flags.setValue(newValue, for: .customFontURLs) }
    }

    public var encodesPreciseTextLayout: Bool {
        get { archiveOptions.flags.contains(.preciseTextLayout) }
        set { archiveOptions.flags.setValue(newValue, for: .preciseTextLayout) }
    }

    #if canImport(UniformTypeIdentifiers)
    public var allowedImageTypes: Set<UTType> = [.png, .jpeg]

    public var defaultImageType: UTType? = .png
    #endif

    @available(OpenSwiftUI_v3_0, *)
    @available(*, deprecated, message: "no longer supported")
    public var encodingStyle: _ArchivedViewStates.EncodingStyle {
        get { .binaryPlist }
        set { _openSwiftUIEmptyStub() }
    }

    @available(OpenSwiftUI_v4_0, *)
    public var encodesStableDisplayListIdentifiers: Bool {
        get { archiveOptions.flags.contains(.stableIDs) }
        set { archiveOptions.flags.setValue(newValue, for: .stableIDs) }
    }

    @available(OpenSwiftUI_v4_0, *)
    public var encodesAssetCatalogReferences: Bool {
        get { archiveOptions.flags.contains(.assetCatalogRefences) }
        set { archiveOptions.flags.setValue(newValue, for: .assetCatalogRefences) }
    }

    @available(OpenSwiftUI_v6_0, *)
    public var deploymentVersion: _ArchivedViewStates.DeploymentVersion {
        get { .init(base: archiveOptions.deploymentVersion) }
        set { archiveOptions.deploymentVersion = newValue.base }
    }

    public init(content: Content, delegate: Delegate) {
        mainThreadPrecondition()
        self.content = content
        self.delegate = delegate
        Update.begin()
        viewGraph = ViewGraph(rootViewType: Content.self, requestedOutputs: [.displayList, .layout])
        viewGraph.append(feature: ArchiveHostViewGraph(host: self))
        viewGraph.append(feature: AccessibilityViewGraph())
        viewGraph.setRootView(content)
        initializeViewGraph()
        Update.end()
    }

    @_spi(ForOpenSwiftUIOnly)
    @available(OpenSwiftUI_v6_0, *)
    public func modifyViewInputs(_ inputs: inout _ViewInputs) {
        _openSwiftUIEmptyStub()
    }

    private func renderUntilStable() {
        if archiveOptions != instantiatedArchiveOptions {
            viewGraph.uninstantiate()
        }
        for _ in 0..<32 {
            pendingIgnoredUpdates = false
            ignoreUpdateRequests = true
            render(targetTimestamp: nil)
            ignoreUpdateRequests = false
            if !pendingIgnoredUpdates {
                break
            }
        }
    }

    public func archiveIfChanged() throws -> Data? {
        mainThreadPrecondition()
        renderUntilStable()
        return try Update.ensure { () throws -> Data? in
            let (displayList, version) = updateViewGraph { $0.displayList() }
            guard version > lastDisplayListVersion else {
                return nil
            }
            lastDisplayListVersion = version
            if readEnvironment(&printTree, "OPENSWIFTUI_PRINT_TREE") {
                print("Archiving \(address(of: self)):\n\(displayList)")
            }
            let writer = DataArchiveWriter()
            var metadata = ArchivedViewCore.Metadata(
                archiveID: UUID(),
                deploymentVersion: archiveOptions.deploymentVersion
            )
            var userInfo = makeUserInfo(writer: writer, metadata: metadata)
            addDisplayList(displayList, to: &userInfo)
            let data = try ProtobufEncoder.encoding { encoder in
                encoder.userInfo = userInfo
                try _ArchivedViewStates.State(size: size, list: displayList).encode(to: &encoder)
            }
            metadata.stateAttachments.append(try writer.addAttachment(data: data))
            if encodesStableDisplayListIdentifiers {
                var stableIDs = DisplayList.StableIdentityMap()
                stableIDs.addIDs(from: displayList, root: stableIDRoot)
                metadata.stableIDsAttachment = try writer.addAttachment(data: ProtobufEncoder.encoding(stableIDs))
            }
            if let auxiliaryData {
                metadata.dataAttachment = try writer.addAttachment(data: auxiliaryData)
            }
            _ = try writer.addAttachment(data: JSONEncoder().encode(metadata))
            return try writer.finalizeData()
        }
    }

    private func makeUserInfo(writer: ArchiveWriter, metadata: ArchivedViewCore.Metadata) -> [CodingUserInfoKey: Any] {
        var userInfo: [CodingUserInfoKey: Any] = [:]
        userInfo[ArchiveWriter.writerKey] = writer
        userInfo[ArchivedViewCore.archivedViewHostKey] = self
        userInfo[ArchivedViewCore.archiveOptionsKey] = archiveOptions
        userInfo[ArchivedViewCore.preferredBundleLanguageKey] = metadata.preferredBundleLanguage
        userInfo[ArchivedViewCore.preferredCompositionLanguage] = metadata.preferredCompositionLanguage
        return userInfo
    }

    @inline(__always)
    private func addDisplayList(_ displayList: DisplayList, to userInfo: inout [CodingUserInfoKey: Any]) {
        let encoderSet = ORBEncoderSet()
        displayList.forEachRBDisplayList { encoderSet.addDisplayList($0) }
        userInfo[ArchivedViewCore.rbEncoderSetKey] = encoderSet
    }

    private func archiveStates<S>(_ states: inout S, to writer: ArchiveWriter) throws where S: ArchivedViewHostStates {
        let count = states.count
        #if canImport(Darwin) && !OPENSWIFTUI_SWIFT_LOG
        let signpostID = signposter.makeSignpostID()
        let interval = signposter.beginInterval(
            "archiveStates",
            id: .exclusive,
            "statesCount=\(count, attributes: "name=statesCount")"
        )
        defer { signposter.endInterval("archiveStates", interval) }
        #endif
        var metadata = ArchivedViewCore.Metadata(
            archiveID: UUID(),
            deploymentVersion: archiveOptions.deploymentVersion
        )
        let userInfo = makeUserInfo(writer: writer, metadata: metadata)
        var stableIDs = DisplayList.StableIdentityMap()
        let proxy = ArchivedViewStateProxy(writer: writer)
        for index in 0..<count {
            #if canImport(Darwin) && !OPENSWIFTUI_SWIFT_LOG
            let interval = signposter.beginInterval("archiveState", id: signpostID)
            defer { signposter.endInterval("archiveState", interval) }
            #endif
            try states.updateState(at: index, proxy: proxy)
            renderUntilStable()
            let displayList = Update.ensure {
                updateViewGraph { $0.displayList() }.0
            }
            if readEnvironment(&printTree, "OPENSWIFTUI_PRINT_TREE") {
                print("Archiving state \(index) of \(address(of: self)):\n\(displayList)")
            }
            let data = try ProtobufEncoder.encoding { encoder in
                var userInfo = userInfo
                addDisplayList(displayList, to: &userInfo)
                encoder.userInfo = userInfo
                try _ArchivedViewStates.State(size: size, list: displayList).encode(to: &encoder)
            }
            if encodesStableDisplayListIdentifiers {
                stableIDs.addIDs(from: displayList, root: stableIDRoot)
            }
            metadata.stateAttachments.append(try writer.addAttachment(data: data))
        }
        if encodesStableDisplayListIdentifiers {
            metadata.stableIDsAttachment = try writer.addAttachment(data: ProtobufEncoder.encoding(stableIDs))
        }
        if let auxiliaryData = try states.auxiliaryData() {
            metadata.dataAttachment = try writer.addAttachment(data: auxiliaryData)
        }
        _ = try writer.addAttachment(data: JSONEncoder().encode(metadata))
        try writer.finalize()
    }

    private struct LegacyStates: ArchivedViewHostStates {
        var count: Int
        var body: (Int) -> Void
        var host: _ArchivedViewHost

        mutating func updateState(at index: Int, proxy: ArchivedViewStateProxy) throws {
            body(index)
        }

        func auxiliaryData() throws -> Data? {
            host.auxiliaryData
        }
    }

    private func archiveStates(to writer: ArchiveWriter, count: Int, body: (Int) -> Void) throws {
        try withoutActuallyEscaping(body) { body in
            var states = LegacyStates(count: count, body: body, host: self)
            try archiveStates(&states, to: writer)
        }
    }

    public func archiveStates(count: Int, body: (Int) -> Void) throws -> Data {
        mainThreadPrecondition()
        let writer = DataArchiveWriter()
        try archiveStates(to: writer, count: count, body: body)
        return try writer.finalizeData()
    }

    public func archiveStates(to file: FileHandle, count: Int, body: (Int) -> Void) throws {
        mainThreadPrecondition()
        let writer = FileArchiveWriter(file: file)
        try archiveStates(to: writer, count: count, body: body)
    }

    public func archiveStates(to url: URL, count: Int, body: (Int) -> Void) throws {
        mainThreadPrecondition()
        precondition(url.isFileURL, "requires a file URL")
        let writer = try FileArchiveWriter(url: url)
        try archiveStates(to: writer, count: count, body: body)
    }

    @available(OpenSwiftUI_v4_0, *)
    public func archiveStates<S>(_ states: inout S) throws -> Data where S: ArchivedViewHostStates {
        mainThreadPrecondition()
        let writer = DataArchiveWriter()
        try archiveStates(&states, to: writer)
        return try writer.finalizeData()
    }

    @available(OpenSwiftUI_v4_0, *)
    public func archiveStates<S>(_ states: inout S, to file: FileHandle) throws where S: ArchivedViewHostStates {
        mainThreadPrecondition()
        let writer = FileArchiveWriter(file: file)
        try archiveStates(&states, to: writer)
    }

    @available(OpenSwiftUI_v4_0, *)
    public func archiveStates<S>(_ states: inout S, to url: URL) throws where S: ArchivedViewHostStates {
        mainThreadPrecondition()
        precondition(url.isFileURL, "requires a file URL")
        let writer = try FileArchiveWriter(url: url)
        try archiveStates(&states, to: writer)
    }

    public func forEachIdentifiedView(body: (_IdentifiedViewProxy) -> Void) {
        mainThreadPrecondition()
        preferenceValue(_IdentifiedViewsKey.self).forEach(body)
    }

    @available(OpenSwiftUI_v5_0, *)
    public func applyMutation(_ mutation: ArchivableMutation) throws {
        renderUntilStable()
        for action in preferenceValue(for: ArchivableMutationsKey.self) {
            action(mutation)
        }
    }

    package func filteredImage(_ image: CGImage) throws -> CGImage {
        try delegate.filteredImage(image)
    }

    #if canImport(UniformTypeIdentifiers)
    package func imageType(for image: CGImage) -> UTType? {
        let preferredType = delegate.preferredImageType(for: image)
            ?? image.utType.flatMap { UTType($0 as String) }
        if let preferredType, allowedImageTypes.contains(preferredType) {
            return preferredType
        }
        return defaultImageType
    }
    #endif

    package func failedToEncodeView(type: any Any.Type) {
        delegate.failedToEncodeView(type: type)
    }

    public func reset() {
        mainThreadPrecondition()
        viewGraph.incrementPhase()
    }

    package func requestUpdate(after delay: Double) {
        if ignoreUpdateRequests {
            pendingIgnoredUpdates = true
        } else {
            delegate.viewDataNeedsUpdate()
        }
    }

    package func updateRootView() {
        viewGraph.setRootView(content)
    }

    package func updateEnvironment() {
        var environment = environment
        environment.configureForPlatform(traitCollection: nil)
        viewGraph.setEnvironment(environment)
    }

    package func updateSize() {
        viewGraph.setProposedSize(size)
    }

    package func updateSafeArea() {
        viewGraph.setSafeAreaInsets(safeAreaInsets)
    }

    package func updateContainerSize() {
        viewGraph.setContainerSize(.fixed(size.inset(by: safeAreaInsets)))
    }

    private struct ArchiveHostViewGraph: ViewGraphFeature {
        weak var host: _ArchivedViewHost?

        mutating func modifyViewInputs(inputs: inout _ViewInputs, graph: ViewGraph) {
            guard let host else {
                return
            }
            inputs.archivedView = host.archiveOptions
            #if (os(iOS) || os(visionOS)) && OPENSWIFTUI_LINK_BACKLIGHTSERVICES
            inputs.textAlwaysOnProvider = OpenSwiftUITextAlwaysOnProvider.self
            #endif
            if host.archiveOptions.stableIDs {
                inputs.configureStableIDs(root: host.stableIDRoot)
            }
            host.instantiatedArchiveOptions = host.archiveOptions
            inputs.base.animationsDisabled = true
            inputs.enableDisplayListAccessibility()
        }
    }
}

@_spi(Private)
@available(*, unavailable)
extension _ArchivedViewHost: Sendable {}

@_spi(Private)
@available(OpenSwiftUI_v2_0, *)
extension _ArchivedViewHost {
    public func preferenceValue<K>(for key: K.Type) -> K.Value where K: HostPreferenceKey {
        mainThreadPrecondition()
        return preferenceValue(key)
    }
}

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
extension _ArchivedViewHost {
    public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        sizeThatFits(_ProposedSize(proposal))
    }
}

private var printTree: Bool?
