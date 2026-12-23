//
//  SubmitLabel.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 72010B5BD2619A18FB551BF3CE1E101E (SwiftUI)

public import OpenSwiftUICore
#if os(iOS) || os(visionOS)
public import UIKit
#endif

// MARK: - SubmitLabel

/// A semantic label describing the label of submission within a view hierarchy.
///
/// A submit label is a description of a submission action provided to a
/// view hierarchy using the ``View/onSubmit(of:_:)`` modifier.
@available(OpenSwiftUI_v3_0, *)
public struct SubmitLabel: Sendable {
    enum Role: Hashable {
        case done
        case go
        case send
        case join
        case route
        case search
        case `return`
        case next
        case `continue`
    }

    var role: Role

    /// Defines a submit label with text of "Done".
    public static var done: SubmitLabel {
        SubmitLabel(role: .done)
    }

    /// Defines a submit label with text of "Go".
    public static var go: SubmitLabel {
        SubmitLabel(role: .go)
    }

    /// Defines a submit label with text of "Send".
    public static var send: SubmitLabel {
        SubmitLabel(role: .send)
    }

    /// Defines a submit label with text of "Join".
    public static var join: SubmitLabel {
        SubmitLabel(role: .join)
    }

    /// Defines a submit label with text of "Route".
    public static var route: SubmitLabel {
        SubmitLabel(role: .route)
    }

    /// Defines a submit label with text of "Search".
    public static var search: SubmitLabel {
        SubmitLabel(role: .search)
    }

    /// Defines a submit label with text of "Return".
    public static var `return`: SubmitLabel {
        SubmitLabel(role: .return)
    }

    /// Defines a submit label with text of "Next".
    public static var next: SubmitLabel {
        SubmitLabel(role: .next)
    }

    /// Defines a submit label with text of "Continue".
    public static var `continue`: SubmitLabel {
        SubmitLabel(role: .continue)
    }
}

// MARK: - View + submitLabel

@available(OpenSwiftUI_v3_0, *)
extension View {
    /// Sets the submit label for this view.
    ///
    ///     Form {
    ///         TextField("Username", $viewModel.username)
    ///             .submitLabel(.continue)
    ///         SecureField("Password", $viewModel.password)
    ///             .submitLabel(.done)
    ///     }
    ///
    /// - Parameter submitLabel: One of the cases specified in ``SubmitLabel``.
    nonisolated public func submitLabel(_ submitLabel: SubmitLabel) -> some View {
        environment(\.submitLabel, submitLabel)
    }
}

#if os(iOS) || os(visionOS)
extension View {
    @_spi(Private)
    @available(OpenSwiftUI_v3_0, *)
    @available(*, deprecated, message: "Use View.submitLabel(_:)")
    nonisolated public func returnKey(_ returnKeyType: UIReturnKeyType) -> some View {
        let label: SubmitLabel = switch returnKeyType {
        case .default: .return
        case .go: .go
        case .google: .return
        case .join: .join
        case .next: .next
        case .route: .route
        case .search: .search
        case .send: .send
        case .yahoo: .return
        case .done: .done
        case .emergencyCall: .return
        case .continue: .continue
        @unknown default: .return
        }
        return environment(\.submitLabel, label)
    }
}
#endif

// MARK: - EnvironmentValues + submitLabel

extension EnvironmentValues {
    private struct SubmitLabelKey: EnvironmentKey {
        static let defaultValue: SubmitLabel = .return
    }

    var submitLabel: SubmitLabel {
        get { self[SubmitLabelKey.self] }
        set { self[SubmitLabelKey.self] = newValue }
    }
}
