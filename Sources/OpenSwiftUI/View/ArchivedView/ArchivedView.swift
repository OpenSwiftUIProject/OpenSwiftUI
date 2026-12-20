//
//  ArchivedView.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 145AEADE96C7CFB715E6BB334BECE23C (SwiftUI)

public import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(ForSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - _ArchivedViewStates

@_spi(Private)
@available(OpenSwiftUI_v2_0, *)
public struct _ArchivedViewStates: RandomAccessCollection {
    var reader: ArchiveReader?
    var metadata: ArchivedViewCore.Metadata
    var stableIDs: _DisplayList_StableIdentityMap? = nil
    var cache: MutableBox<[Int: Any]> = MutableBox([:])
    var delegate: AnyArchivedViewDelegate?

    @_spi(Private)
    @available(OpenSwiftUI_v3_0, *)
    @available(*, deprecated, message: "no longer supported")
    public struct EncodingStyle {
        public static let binaryPlist: EncodingStyle = .init()

        public static let json: EncodingStyle = .init()
    }

    public init() {
        reader = nil
        delegate = nil
        metadata = ArchivedViewCore.Metadata()
    }

    public init(data: Data) throws {
        try self.init(reader: DataArchiveReader(data: data), delegate: nil)
    }

    public init(contentsOf url: URL) throws {
        precondition(url.isFileURL, "requires a file URL")
        try self.init(reader: FileArchiveReader(url: url), delegate: nil)
    }

    public init(contentsOf file: FileHandle) throws {
        try self.init(reader: FileArchiveReader(file: file), delegate: nil)
    }

    @available(OpenSwiftUI_v4_0, *)
    public init<D>(data: Data, delegate: D) throws where D: ArchivedViewDelegate {
        try self.init(reader: DataArchiveReader(data: data), delegate: _AnyArchivedViewDelegate(delegate))
    }

    @available(OpenSwiftUI_v4_0, *)
    public init<D>(contentsOf url: URL, delegate: D) throws where D: ArchivedViewDelegate {
        precondition(url.isFileURL, "requires a file URL")
        try self.init(reader: FileArchiveReader(url: url), delegate: _AnyArchivedViewDelegate(delegate))
    }

    @available(OpenSwiftUI_v4_0, *)
    public init<D>(contentsOf file: FileHandle, delegate: D) throws where D: ArchivedViewDelegate {
        try self.init(reader: FileArchiveReader(file: file), delegate: _AnyArchivedViewDelegate(delegate))
    }

    private init(reader: ArchiveReader, delegate: AnyArchivedViewDelegate?) throws {
        ViewDecoders.registerStandard()
        self.reader = reader
        self.delegate = delegate
        let metadata = try JSONDecoder().decode(
            ArchivedViewCore.Metadata.self,
            from: reader[reader.count - 1]
        )
        self.metadata = metadata
        guard metadata.majorVersion == ArchivedViewCore.majorVersion else {
            throw Error.invalidArchiveVersion
        }
        if let index = metadata.stableIDsAttachment {
            guard reader.indices.contains(index) else {
                throw Error.invalidStableIDAttachment
            }
            var decoder = ProtobufDecoder(reader[index])
            stableIDs = try _DisplayList_StableIdentityMap(from: &decoder)
        }
    }

    public var startIndex: Int {
        metadata.stateAttachments.startIndex
    }

    public var endIndex: Int {
        metadata.stateAttachments.endIndex
    }

    public subscript(index: Int) -> _ArchivedView {
        (try? state(at: index)) ?? _ArchivedView()
    }

    public func state(at index: Int) throws -> _ArchivedView {
        guard let reader else {
            preconditionFailure("no reader")
        }
        let data = reader[metadata.stateAttachments[index]]
        func makeUserInfo(_ userInfo: inout [CodingUserInfoKey: Any]) {
            userInfo[ArchiveReader.readerKey] = reader
            userInfo[ArchiveReader.cacheKey] = cache
            userInfo[ArchiveReader.namedImagesKey] = NamedImage.Cache(archiveDelegate: delegate)
            userInfo[ArchivedViewCore.preferredBundleLanguageKey] = metadata.preferredBundleLanguage
            userInfo[ArchivedViewCore.preferredCompositionLanguage] = metadata.preferredCompositionLanguage
        }
        var decoder = ProtobufDecoder(data)
        makeUserInfo(&decoder.userInfo)
        let state = try State(from: &decoder)
        return _ArchivedView(
            state: state,
            stateIndex: index,
            archiveID: metadata.archiveID,
            stableIDs: stableIDs
        )
    }

    public var auxiliaryData: Data? {
        guard let reader else {
            preconditionFailure("no reader")
        }
        return metadata.dataAttachment.map { reader[$0] }
    }

    public func attachment(at index: Int) -> Data? {
        guard let reader else {
            preconditionFailure("no reader")
        }
        return reader[safe: index]
    }

    struct State: ProtobufDecodableMessage, ProtobufEncodableMessage {
        var size: CGSize
        var list: DisplayList

        struct Tag: ProtobufTag {
            let rawValue: UInt

            init(rawValue: UInt) {
                self.rawValue = rawValue
            }

            static let size: Tag = .init(rawValue: 1)

            static let list: Tag = .init(rawValue: 2)
        }

        init(size: CGSize = .zero, list: DisplayList = .init()) {
            self.size = size
            self.list = list
        }

        init(from decoder: inout ProtobufDecoder) throws {
            var size: CGSize = .zero
            var list: DisplayList = .init()
            while let field = try decoder.nextField() {
                switch field.tag(as: Tag.self) {
                case .size:
                    size = try decoder.messageField(field)
                case .list:
                    list = try decoder.messageField(field)
                default:
                    try decoder.skipField(field)
                }
            }
            self.size = size
            self.list = list
        }

        func encode(to encoder: inout ProtobufEncoder) throws {
            try encoder.messageField(Tag.size.rawValue, size)
            try encoder.messageField(Tag.list.rawValue, list)
        }
    }

    enum Error: Swift.Error {
        case unknownUUID(UUID)
        case invalidArchiveVersion
        case invalidStableIDAttachment
    }
}

@_spi(Private)
@available(*, unavailable)
extension _ArchivedViewStates: Sendable {}

@_spi(Private)
@available(*, unavailable)
extension _ArchivedViewStates.EncodingStyle: Sendable {}

// MARK: - _ArchivedViewStates.DeploymentVersion

@_spi(Private)
extension _ArchivedViewStates {
    @available(OpenSwiftUI_v6_0, *)
    public struct DeploymentVersion: Hashable, Comparable, Codable, Sendable {
        var base: ArchivedViewInput.DeploymentVersion

        init(base: ArchivedViewInput.DeploymentVersion) {
            self.base = base
        }

        public static let v5: DeploymentVersion = .init(base: .v5)

        public static let v6: DeploymentVersion = .init(base: .v6)

        @_alwaysEmitIntoClient
        public static var current: DeploymentVersion { .v6 }

        public static func < (
            lhs: DeploymentVersion,
            rhs: DeploymentVersion
        ) -> Bool {
            lhs.base < rhs.base
        }
    }
}

@_spi(Private)
@available(OpenSwiftUI_v6_0, *)
extension _ArchivedViewStates.DeploymentVersion {
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(base.rawValue)
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        base = .init(rawValue: try container.decode(Int8.self))
    }
}

// MARK: - ViewDecoders + Archive

extension ViewDecoders {
    fileprivate static func registerStandard() {
        registerStandard {
            ArchivableLinkModifier.registerDecoder()
            TimelineProgressView<ArchivableLinearProgressView.Base>.ArchivableTimelineProgressView.registerDecoder()
            TimelineProgressView<CircularPercentageGaugeRing>.ArchivableTimelineProgressView.registerDecoder()
            HandGestureShortcutInteractiveControl.HandGestureShortcutPreferenceWriter.registerDecoder()
            TimelineProgressView<ResolvedCircularPlaybackProgressView.Base>.ArchivableTimelineProgressView.registerDecoder()
            // TODO: ArchivableButtonAppIntentModifier.registerDecoder()
            ArchivableToggleAppIntentModifier.registerDecoder()
            // TODO: ArchivablePlaybackButtonViewModifier.registerDecoder()
            ArchivableAccessibilityActionModifier.registerDecoder()
            ArchivableAccessibilityViewModifier.registerDecoder()
            // TODO: InvalidatableContentModifier.registerDecoder()
        }
    }
}

// MARK: - _ArchivedView

@_spi(Private)
@available(OpenSwiftUI_v2_0, *)
public struct _ArchivedView: UnaryView, PrimitiveView {
    nonisolated var state: _ArchivedViewStates.State
    var stateIndex: Int
    var archiveID: UUID
    var stableIDs: _DisplayList_StableIdentityMap?
    var _maxAnimationDuration: Float = 2

    nonisolated public init() {
        self.init(state: .init(), stateIndex: 0, archiveID: UUID(), stableIDs: nil)
    }

    nonisolated fileprivate init(
        state: _ArchivedViewStates.State,
        stateIndex: Int,
        archiveID: UUID,
        stableIDs: _DisplayList_StableIdentityMap?
    ) {
        self.state = state
        self.stateIndex = stateIndex
        self.archiveID = archiveID
        self.stableIDs = stableIDs
    }

    nonisolated public static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        var outputs = _ViewOutputs()
        let interpolatorGroup = DisplayList.UnaryInterpolatorGroup()
        let requiresDisplayList = inputs.preferences.requiresDisplayList
        let requiresAccessibilityNodes = inputs.preferences.requiresAccessibilityNodes
        var hostedInputs = inputs
        if requiresDisplayList {
            hostedInputs.preferences.add(ArchivedViewStatesKey.self)
        }
        hostedInputs.containerPosition = inputs.animatedPosition()
        let identity = DisplayList.Identity()
        inputs.pushIdentity(identity)
        let displayList = Attribute(ArchivedDisplayList(
            interpolatorGroup: interpolatorGroup,
            identity: identity,
            view: view.value,
            size: hostedInputs.animatedSize()
        ))
        hostedInputs.enableDisplayListAccessibility()
        let state = MutableBox(DisplayList.HostedViewState(
            list: displayList,
            parentSubgraph: Subgraph.current!,
            inputs: hostedInputs
        ))
        let info = Attribute(DisplayList.HostedViews(state: state))
        var splicedDisplayList: Attribute<DisplayList>?
        if requiresDisplayList || requiresAccessibilityNodes {
            let spliced = Attribute(DisplayList.HostedViews.SplicedDisplayList(info: info))
            splicedDisplayList = spliced
            if requiresDisplayList {
                outputs.displayList = spliced
                let states = Attribute(DisplayList.HostedViews.Preference<ArchivedViewStatesKey>(info: info))
                let content = Attribute(InterpolatableArchiveContent.Init(view: view.value, states: states))
                outputs.applyInterpolatorGroup(
                    interpolatorGroup,
                    content: content,
                    inputs: inputs,
                    animatesSize: true,
                    defersRender: true
                )
            }
        }
        if inputs.preferences.contains(ViewRespondersKey.self) {
            outputs[ViewRespondersKey.self] = Attribute(DisplayList.HostedViews.ResponderFilter(
                info: info,
                size: inputs.animatedSize(),
                position: inputs.animatedPosition(),
                transform: inputs.transform,
                responder: DisplayList.HostedViewResponder(inputs: inputs)
            ))
        }
        if inputs.requestsLayoutComputer {
            outputs.layoutComputer = Attribute(ArchivedLayoutComputer(view: view.value))
        }
        if requiresAccessibilityNodes {
            outputs.accessibilityNodes = Attribute(ArchivedAccessibilityAttachment(
                list: splicedDisplayList!,
                accessibilityEnabled: inputs.accessibilityEnabled,
                phase: inputs.viewPhase,
                position: inputs.animatedPosition(),
                size: inputs.animatedSize(),
                transform: inputs.transform,
                updater: DisplayList.AccessibilityUpdater(host: ViewGraph.viewRendererHost!)
            ))
        }
        func makePreference<Key: PreferenceKey>(key: Key.Type) {
            guard key != DisplayList.Key.self,
                  key != ViewRespondersKey.self,
                  key != AccessibilityNodesKey.self,
                  key != ArchivedViewStatesKey.self
            else {
                return
            }
            outputs.appendPreference(key: key, value: Attribute(DisplayList.HostedViews.Preference<Key>(info: info)))
        }
        for key in inputs.preferences.keys {
            makePreference(key: key)
        }
        return outputs
    }
}

@_spi(Private)
@available(*, unavailable)
extension _ArchivedView: Sendable {}

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
extension _ArchivedView: Equatable {
    public static func == (lhs: _ArchivedView, rhs: _ArchivedView) -> Bool {
        lhs.stateIndex == rhs.stateIndex && lhs.archiveID == rhs.archiveID
    }

    public var containsForegroundLayers: Bool {
        state.list.properties.contains(.foregroundLayer)
    }

    public func containsForegroundLayers(level: _ForegroundLayerLevel) -> Bool {
        !state.list.properties.intersection(level.properties).isEmpty
    }

    public var containsPrivacySensitive: Bool {
        state.list.properties.contains(.privacySensitive)
    }

    @available(OpenSwiftUI_v5_0, *)
    public var containsInteractiveControls: Bool {
        state.list.properties.contains(.archivesInteractiveControls)
    }
}

@_spi(Private)
@available(OpenSwiftUI_v5_0, *)
extension _ArchivedView {
    public var maxAnimationDuration: Double {
        get { Double(_maxAnimationDuration) }
        set { _maxAnimationDuration = Float(newValue) }
    }
}

// MARK: - _AnyArchivedViewDelegate

private final class _AnyArchivedViewDelegate<D>: AnyArchivedViewDelegate where D: ArchivedViewDelegate {
    var base: D

    init(_ delegate: D) {
        base = delegate
        super.init()
    }

    override func resolveImage(uuid: UUID) throws -> Image.ResolvedUUID {
        try base.resolveImage(uuid: uuid)
    }
}

// MARK: - ArchivedViewState

struct ArchivedViewState: Equatable {
    var id: ID
    var animation: Animation?

    struct ID: Hashable {
        var hash: StrongHash
        var creator: AnyAttribute
    }
}

// MARK: - ArchivedViewStatesKey

struct ArchivedViewStatesKey: PreferenceKey {
    static var defaultValue: [ArchivedViewState] { [] }

    static func reduce(value: inout [ArchivedViewState], nextValue: () -> [ArchivedViewState]) {
        value.append(contentsOf: nextValue())
    }
}

// MARK: - InterpolatableArchiveContent

private struct InterpolatableArchiveContent: InterpolatableContent, Equatable {
    var stateIndex: Int
    var archiveID: UUID
    var hasStableIDs: Bool
    var states: [ArchivedViewState]

    struct Init: Rule, AsyncAttribute {
        @Attribute var view: _ArchivedView
        @Attribute var states: [ArchivedViewState]

        var value: InterpolatableArchiveContent {
            InterpolatableArchiveContent(
                stateIndex: view.stateIndex,
                archiveID: view.archiveID,
                hasStableIDs: view.stableIDs != nil,
                states: states
            )
        }
    }

    static let defaultTransition: ContentTransition = .init(.fadeIfDifferent)

    func modifyTransition(state: inout ContentTransition.State, to other: InterpolatableArchiveContent) {
        guard archiveID != other.archiveID else {
            return
        }
        if hasStableIDs, other.hasStableIDs {
            return
        }
        state.transition.storage = .named(ContentTransition.NamedTransition(name: .opacity))
    }

    func defaultAnimation(to other: InterpolatableArchiveContent) -> Animation? {
        lazy var oldIDs = Set(states.lazy.map(\.id))
        for state in other.states {
            guard let animation = state.animation else {
                continue
            }
            if !oldIDs.contains(state.id) {
                return animation
            }
        }
        return nil
    }
}

// MARK: - ArchivedDisplayList

private struct ArchivedDisplayList: StatefulRule {
    let interpolatorGroup: DisplayList.UnaryInterpolatorGroup
    let identity: DisplayList.Identity
    @Attribute var view: _ArchivedView
    @Attribute var size: ViewSize

    typealias Value = DisplayList

    mutating func updateValue() {
        let version = DisplayList.Version(forUpdate: ())
        let view = view
        let archiveIDs = DisplayList.ArchiveIDs(
            uuid: view.archiveID,
            stableIDs: view.stableIDs ?? .init()
        )
        interpolatorGroup.maxDuration = view.maxAnimationDuration
        var item = DisplayList.Item(
            .effect(.archive(archiveIDs), view.state.list),
            frame: CGRect(origin: .zero, size: size.value),
            identity: identity,
            version: version
        )
        item.canonicalize()
        interpolatorGroup.apply(to: &item)
        value = DisplayList(item)
    }
}

// MARK: - ArchivedAccessibilityAttachment

private struct ArchivedAccessibilityAttachment: StatefulRule {
    @Attribute var list: DisplayList
    @Attribute var accessibilityEnabled: Bool
    @Attribute var phase: _GraphInputs.Phase
    @Attribute var position: CGPoint
    @Attribute var size: ViewSize
    @Attribute var transform: ViewTransform
    var resetSeed: UInt32 = 0
    let updater: DisplayList.AccessibilityUpdater

    typealias Value = AccessibilityNodeList

    mutating func updateValue() {
        guard accessibilityEnabled else {
            value = AccessibilityNodesKey.defaultValue
            if $accessibilityEnabled.changedValue().changed {
                updater.reset()
            }
            return
        }
        if resetSeed != phase.resetSeed {
            resetSeed = phase.resetSeed
            updater.reset()
        }
        var adjustedTransform = transform
        adjustedTransform.resetPosition(position)
        let geometryChanged = $transform.changedValue().changed
            || $position.changedValue().changed
            || $size.changedValue().changed
        let changed = updater.update(
            list: list,
            size: size.value,
            transform: adjustedTransform,
            geometryChanged: geometryChanged
        )
        if changed || !hasValue {
            value = AccessibilityNodeList(nodes: updater.root.map { [$0] } ?? [], version: updater.latestVersion)
        }
    }
}

// MARK: - ArchivedLayoutComputer

private struct ArchivedLayoutComputer: StatefulRule {
    @Attribute var view: _ArchivedView
    var lastSize: CGSize = .zero

    typealias Value = LayoutComputer

    mutating func updateValue() {
        let size = view.state.size
        guard size != lastSize || !hasValue else {
            return
        }
        update(to: Engine(size: size))
        lastSize = size
    }

    struct Engine: LayoutEngine {
        let size: CGSize

        func sizeThatFits(_ proposedSize: _ProposedSize) -> CGSize {
            size
        }
    }
}
