//
//  EnvironmentParagraphStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif
import OpenSwiftUICore

// MARK: - NSLineBreakMode + Text.TruncationMode

extension NSLineBreakMode {
    init(truncationMode: Text.TruncationMode) {
        switch truncationMode {
        case .head: self = .byTruncatingHead
        case .tail: self = .byTruncatingTail
        case .middle: self = .byTruncatingMiddle
        @unknown default: _openSwiftUIUnreachableError()
        }
    }
}

#if os(iOS) || os(visionOS)

// MARK: - UITextAutocorrectionType

extension UITextAutocorrectionType {
    @inline(__always)
    init(disableAutocorrection: Bool?) {
        switch disableAutocorrection {
        case nil: self = .default
        case false: self = .yes
        case true: self = .no
        }
    }
}

// MARK: - UITextAutocapitalizationType

extension UITextAutocapitalizationType {
    @inline(__always)
    init(_ autocapitalization: TextInputAutocapitalization) {
        switch autocapitalization.behavior {
        case .never: self = .none
        case .words: self = .words
        case .sentences: self = .sentences
        case .characters: self = .allCharacters
        }
    }
}

// MARK: - UIReturnKeyType

extension UIReturnKeyType {
    @inline(__always)
    init(_ submitLabel: SubmitLabel) {
        switch submitLabel.role {
        case .done: self = .done
        case .go: self = .go
        case .send: self = .send
        case .join: self = .join
        case .route: self = .route
        case .search: self = .search
        case .return: self = .default
        case .next: self = .next
        case .continue: self = .continue
        }
    }
}

// MARK: - UIWritingToolsBehavior

@available(visionOS 2.4, *)
extension UIWritingToolsBehavior {
    @inline(__always)
    init(_ behavior: WritingToolsBehavior?) {
        switch behavior?.value {
        case .disabled: self = .none
        case .automatic, .none: self = .default
        case .complete: self = .complete
        case .limited: self = .limited
        }
    }
}

// MARK: - UITextStorageDirection + TextSelectionAffinity

extension UITextStorageDirection {
    @inline(__always)
    init?(_ affinity: TextSelectionAffinity) {
        switch affinity {
        case .automatic: return nil
        case .upstream: self = .forward
        case .downstream: self = .backward
        }
    }
}

extension TextSelectionAffinity {
    @inline(__always)
    init(_ direction: UITextStorageDirection) {
        switch direction {
        case .forward: self = .upstream
        case .backward: self = .downstream
        @unknown default: self = .automatic
        }
    }
}

#elseif os(macOS)

// MARK: - NSSelectionAffinity + TextSelectionAffinity

extension NSSelectionAffinity {
    @inline(__always)
    init?(_ affinity: TextSelectionAffinity) {
        switch affinity {
        case .automatic: return nil
        case .upstream: self = .upstream
        case .downstream: self = .downstream
        }
    }
}

extension TextSelectionAffinity {
    @inline(__always)
    init(_ affinity: NSSelectionAffinity) {
        switch affinity {
        case .upstream: self = .upstream
        case .downstream: self = .downstream
        @unknown default: self = .automatic
        }
    }
}

#endif
