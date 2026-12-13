//
//  EditMenu.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 2554D9DFC599D14C3CD7485EE0274C2F (SwiftUI)

#if os(iOS) || os(visionOS)

import Foundation
import OpenCoreGraphicsShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - ActiveEditMenu

struct ActiveEditMenu: Hashable {
    var id: ViewIdentity
    var rect: CGRect
    var text: NSAttributedString?
    var kind: EditMenuPresentation.Kind

    static func == (lhs: ActiveEditMenu, rhs: ActiveEditMenu) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - ActiveEditMenuKey

struct ActiveEditMenuKey: EnvironmentKey {
    static var defaultValue: ActiveEditMenu? { nil }
}

extension EnvironmentValues {
    var activeEditMenu: ActiveEditMenu? {
        get { self[ActiveEditMenuKey.self] }
        set { self[ActiveEditMenuKey.self] = newValue }
    }
}

// MARK: - EditMenuPresentation

struct EditMenuPresentation {
    enum Kind {
        case textSelection(ResolvedStyledText)
        case edit
    }

    struct Key: HostPreferenceKey {
        static var defaultValue: EditMenuPresentation? { nil }

        static func reduce(
            value: inout EditMenuPresentation?,
            nextValue: () -> EditMenuPresentation?
        ) {
            if value?.isPresented.wrappedValue != true {
                value = nextValue()
            }
        }
    }

    var id: ViewIdentity
    var kind: Kind
    var isPresented: Binding<Bool>
    var anchor: Anchor<CGRect?>
}

// MARK: - HasEditMenuKey

struct HasEditMenuKey: HostPreferenceKey {
    static var defaultValue: Bool { false }

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

// MARK: - ProvidesEditMenuInteraction

struct ProvidesEditMenuInteraction: ViewInputBoolFlag {}

// TODO: EditMenuResponder, EditMenuModifier, EditMenuModifierCore,
// EditMenuTransform, EditMenuResponderFilter, ClientHandlesEditMenuTrigger,
// DeferTriggerPredicate, SelectionEditMenuModifier (blocked on
// ContextMenuResponderBase and TextSelection).

#endif
