//
//  Visibility.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

/// The visibility of a UI element, chosen automatically based on
/// the platform, current context, and other factors.
///
/// For example, the preferred visibility of list row separators can be
/// configured using the ``View/listRowSeparator(_:edges:)``.
@available(OpenSwiftUI_v3_0, *)
@frozen
public enum Visibility: Hashable, CaseIterable, Sendable {

    /// The element may be visible or hidden depending on the policies of the
    /// component accepting the visibility configuration.
    ///
    /// For example, some components employ different automatic behavior
    /// depending on factors including the platform, the surrounding container,
    /// user settings, etc.
    case automatic

    /// The element may be visible.
    ///
    /// Some APIs may use this value to represent a hint or preference, rather
    /// than a mandatory assertion. For example, setting list row separator
    /// visibility to `visible` using the
    /// ``View/listRowSeparator(_:edges:)`` modifier may not always
    /// result in any visible separators, especially for list styles that do not
    /// include separators as part of their design.
    case visible

    /// The element may be hidden.
    ///
    /// Some APIs may use this value to represent a hint or preference, rather
    /// than a mandatory assertion. For example, setting confirmation dialog
    /// title visibility to `hidden` using the
    /// ``View/confirmationDialog(_:isPresented:titleVisibility:actions:)``
    /// modifier may not always hide the dialog title, which is required on
    /// some platforms.
    case hidden
}

extension Visibility {
    package init?(rawValue: Int) {
        switch rawValue {
        case 0: self = .automatic
        case 1: self = .visible
        case 2: self = .hidden
        default: return nil
        }
    }

    package var rawValue: Int {
        switch self {
        case .automatic: 0
        case .visible: 1
        case .hidden: 2
        }
    }

    package func isVisible(automatic: @autoclosure () -> Bool) -> Bool {
        switch self {
        case .automatic: automatic()
        case .visible: true
        case .hidden: false
        }
    }
}

// MARK: - Visibility + CodableByProxy

extension Visibility: CodableByProxy {
    package var codingProxy: CodableVisibility {
        CodableVisibility(self)
    }
}

package struct CodableVisibility: CodableProxy {
    package var base: Visibility

    package init(_ base: Visibility) {
        self.base = base
    }

    package func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(base.rawValue)
    }

    package init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(Int.self)
        self.base = Visibility(rawValue: rawValue) ?? .automatic
    }
}
