//
//  UndoManager.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 4E20D03623A4C946F20770AFFC4EBEB5 (SwiftUI)

import OpenSwiftUICore

// MARK: - Transaction + ImplicitUndoSuppressedKey

extension Transaction {
    private struct ImplicitUndoSuppressedKey: TransactionKey {
        static let defaultValue: Bool = false
    }

    var suppressImplicitUndo: Bool {
        get { self[ImplicitUndoSuppressedKey.self] }
        set { self[ImplicitUndoSuppressedKey.self] = newValue }
    }
}
