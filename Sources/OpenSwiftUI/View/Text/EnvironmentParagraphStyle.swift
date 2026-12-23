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
