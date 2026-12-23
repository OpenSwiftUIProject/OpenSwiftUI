//
//  OnSubmit.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 0E11C1CA9904795DCEBDEA817E4B814F (SwiftUI)

@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - SubmitTriggers

// TODO: Expose SubmitTriggers, View.onSubmit(of:_:), and View.submitScope(_:) as public API.
struct SubmitTriggers: OptionSet, Sendable {
    let rawValue: Int

    init(rawValue: Int) {
        self.rawValue = rawValue
    }

    static var text: SubmitTriggers {
        SubmitTriggers(rawValue: 1 << 0)
    }

    static var search: SubmitTriggers {
        SubmitTriggers(rawValue: 1 << 2)
    }

    static var collection: SubmitTriggers {
        SubmitTriggers(rawValue: 1 << 3)
    }

    static let all: SubmitTriggers = [.text, .search]
}

// MARK: - TriggerSubmitAction

struct TriggerSubmitAction {
    var onSubmit: (SubmitTriggers) -> Void

    func callAsFunction(_ triggers: SubmitTriggers) {
        onSubmit(triggers)
    }
}

// MARK: - TriggerSubmissionKey

private struct TriggerSubmissionKey: EnvironmentKey {
    static let defaultValue: TriggerSubmitAction? = nil
}

extension EnvironmentValues {
    var triggerSubmission: TriggerSubmitAction? {
        get { self[TriggerSubmissionKey.self] }
        set { self[TriggerSubmissionKey.self] = newValue }
    }
}

// MARK: - SubmitTriggerSource

protocol SubmitTriggerSource {
    var triggerSubmission: TriggerSubmitAction? { get }
    var sourceTriggers: SubmitTriggers { get }
}

extension SubmitTriggerSource {
    @discardableResult
    func updateTriggersIfNeeded() -> Bool {
        guard let triggerSubmission else {
            return false
        }
        let triggers = sourceTriggers
        dispatchUpdate {
            triggerSubmission(triggers)
        }
        return true
    }

    private func dispatchUpdate(_ action: @escaping () -> Void) {
        Update.dispatchImmediately(reason: nil, action)
    }
}
