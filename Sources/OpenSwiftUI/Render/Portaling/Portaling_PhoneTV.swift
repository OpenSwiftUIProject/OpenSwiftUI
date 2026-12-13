//
//  Portaling_PhoneTV.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 5DAB09131F46EF4FA69B417F7F09D603 (SwiftUI)

#if os(iOS) || os(visionOS)
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore
import UIKit

// MARK: - View + Portaling

extension View {
    func portalGroup(kind: PortalKinds, id: ViewIdentity) -> some View {
        modifier(
            PortalGroupRendererEffect(kind: kind, id: id)
                .requiring(Semantics.PortaledLiftPreviews.self)
        )
    }

    private func portalTarget(kind: PortalKinds) -> some View {
        modifier(
            PortalTargetRendererEffect(kind: kind)
                .requiring(Semantics.PortaledLiftPreviews.self)
        )
    }
}

@available(OpenSwiftUI_v5_0, *)
@available(macOS, unavailable)
@available(watchOS, unavailable)
extension View {
    @_spi(Private)
    nonisolated public func definesContextMenuPreview() -> some View {
        portalTarget(kind: .contextMenu)
    }
}

@available(OpenSwiftUI_v6_0, *)
@available(macOS, unavailable)
@available(watchOS, unavailable)
extension View {
    @_spi(Private)
    nonisolated public func liftPreviewTarget() -> some View {
        portalTarget(kind: .all)
    }
}

// MARK: - UIView + Portaling

extension UIView {
    func findPortal(
        kind: PortalKinds,
        id: ViewIdentity,
        excludingGroups: Bool
    ) -> PortalTraversalResult? {
        guard let group = findPortalGroup(kind: kind, id: id) else {
            return nil
        }
        for subview in group.subviews {
            if let target = subview.findPortalTarget(kind: kind) {
                return PortalTraversalResult(view: target, isTarget: true)
            }
        }
        guard !excludingGroups else {
            return nil
        }
        return PortalTraversalResult(view: group, isTarget: false)
    }

    private func findPortalGroup(kind: PortalKinds, id: ViewIdentity) -> UIView? {
        firstDescendantWhere { view in
            guard let group = view as? PortalGroupMarkerView else {
                return false
            }
            return group.id == id && group.kind.contains(kind)
        }
    }

    private func findPortalTarget(kind: PortalKinds) -> UIView? {
        if let target = self as? PortalTargetMarkerView, target.kind.contains(kind) {
            return self
        }
        if let group = self as? PortalGroupMarkerView, group.kind.contains(kind) {
            return nil
        }
        for subview in subviews {
            if let target = subview.findPortalTarget(kind: kind) {
                return target
            }
        }
        return nil
    }
}

// MARK: - PortalGroupMarkerView

private class PortalGroupMarkerView: _UIGraphicsView {
    final var kind: PortalKinds
    final var id: ViewIdentity

    init(kind: PortalKinds, id: ViewIdentity) {
        self.kind = kind
        self.id = id
        super.init(frame: .zero)
        layer.allowsGroupOpacity = false
        layer.allowsGroupBlending = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }
}

// MARK: - PortalTargetMarkerView

private class PortalTargetMarkerView: _UIGraphicsView {
    final var kind: PortalKinds

    init(kind: PortalKinds) {
        self.kind = kind
        super.init(frame: .zero)
        layer.allowsGroupOpacity = false
        layer.allowsGroupBlending = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }
}

// MARK: - PortalTargetRendererEffect

private struct PortalTargetRendererEffect: RendererEffect, PlatformGroupFactory {
    var kind: PortalKinds

    static var disabledForFlattenedContent: Bool { true }

    var viewType: any Any.Type { Self.self }

    func effectValue(size: CGSize) -> DisplayList.Effect {
        .platformGroup(self)
    }

    func makePlatformGroup() -> AnyObject? {
        PortalTargetMarkerView(kind: kind)
    }

    func needsUpdateFor(newValue: any PlatformGroupFactory) -> Bool {
        false
    }

    func updatePlatformGroup(_ view: inout AnyObject) {
        if let marker = view as? PortalTargetMarkerView {
            marker.kind = kind
        }
    }

    func platformGroupContainer(_ view: AnyObject) -> AnyObject {
        view
    }
}

// MARK: - PortalKinds

struct PortalKinds: OptionSet {
    var rawValue: Int

    static let contextMenu = PortalKinds(rawValue: 1 << 0)
    static let drag = PortalKinds(rawValue: 1 << 1)
    static let hoverEffect = PortalKinds(rawValue: 1 << 2)
    static let all: PortalKinds = [.contextMenu, .drag, .hoverEffect]
}

// MARK: - PortalTraversalResult

struct PortalTraversalResult {
    var view: UIView
    var isTarget: Bool
}

// MARK: - MakePortalGroupRendererEffect

struct MakePortalGroupRendererEffect: Rule {
    let kind: PortalKinds
    @Attribute var id: ViewIdentity

    var value: PortalGroupRendererEffect {
        PortalGroupRendererEffect(kind: kind, id: id)
    }
}

// MARK: - PortalGroupID

struct PortalGroupID: StatefulRule {
    @Attribute var phase: _GraphInputs.Phase
    var tracker = ViewIdentity.Tracker()

    typealias Value = ViewIdentity

    mutating func updateValue() {
        value = tracker.update(for: phase).value
    }
}

// MARK: - PortalGroupRendererEffect

struct PortalGroupRendererEffect: RendererEffect, PlatformGroupFactory {
    let kind: PortalKinds
    let id: ViewIdentity

    static var disabledForFlattenedContent: Bool { true }

    var viewType: any Any.Type { Self.self }

    func effectValue(size: CGSize) -> DisplayList.Effect {
        .platformGroup(self)
    }

    func makePlatformGroup() -> AnyObject? {
        PortalGroupMarkerView(kind: kind, id: id)
    }

    func needsUpdateFor(newValue: any PlatformGroupFactory) -> Bool {
        false
    }

    func updatePlatformGroup(_ view: inout AnyObject) {
        if let marker = view as? PortalGroupMarkerView {
            marker.kind = kind
            marker.id = id
        }
    }

    func platformGroupContainer(_ view: AnyObject) -> AnyObject {
        view
    }
}
#endif
