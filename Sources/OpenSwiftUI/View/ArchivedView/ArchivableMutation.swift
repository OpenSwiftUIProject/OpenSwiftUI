//
//  ArchivableMutation.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: F8A88554BB53CC31595CF6044F334C63 (SwiftUI)

import Foundation
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - ArchivableMutation

@_spi(Private)
@available(OpenSwiftUI_v5_0, *)
public struct ArchivableMutation: Codable {
    var stableID: DisplayList.StableIdentity

    var data: Data
}

@_spi(Private)
@available(*, unavailable)
extension ArchivableMutation: Sendable {}

// MARK: - ArchivableMutationHandler

@_spi(Private)
@available(OpenSwiftUI_v5_0, *)
public struct ArchivableMutationHandler {
    public var action: (ArchivableMutation, Transaction) -> Void

    public init(action: @escaping (ArchivableMutation, Transaction) -> Void) {
        self.action = action
    }

    struct Key: EnvironmentKey {
        static var defaultValue: ArchivableMutationHandler? { nil }
    }
}

@_spi(Private)
@available(*, unavailable)
extension ArchivableMutationHandler: Sendable {}

@_spi(Private)
@available(OpenSwiftUI_v5_0, *)
extension EnvironmentValues {
    public var archivableMutationHandler: ArchivableMutationHandler? {
        get { self[ArchivableMutationHandler.Key.self] }
        set { self[ArchivableMutationHandler.Key.self] = newValue }
    }
}

// MARK: - ArchivableMutationsKey

struct ArchivableMutationsKey: HostPreferenceKey {
    static let defaultValue: [(ArchivableMutation) -> Void] = []

    static func reduce(value: inout [(ArchivableMutation) -> Void], nextValue: () -> [(ArchivableMutation) -> Void]) {
        value.append(contentsOf: nextValue())
    }
}
