//
//  PresentationKind.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: C34D14BDA22A0E125B63D385E626F23D (SwiftUI?)

import OpenAttributeGraphShims
public import OpenSwiftUICore

// MARK: - EnvironmentValues + presentationKind

extension EnvironmentValues {
    @_spi(Private)
    @available(OpenSwiftUI_v4_4, *)
    public internal(set) var presentationKind: PresentationKind {
        get { self[PresentationKind.Key.self] }
        set { self[PresentationKind.Key.self] = newValue }
    }
}

// MARK: - PresentationKind

@_spi(Private)
@available(OpenSwiftUI_v4_4, *)
public struct PresentationKind: Equatable, Sendable {
    enum Tag: Equatable, Hashable {
        case none
        case popover
        case sheet
        case fullScreenCover
        case blurOverFullScreen
    }

    var tag: Tag

    public static var none: PresentationKind {
        PresentationKind(tag: .none)
    }

    public static var popover: PresentationKind {
        PresentationKind(tag: .popover)
    }

    public static var sheet: PresentationKind {
        PresentationKind(tag: .sheet)
    }

    public static var fullScreenCover: PresentationKind {
        PresentationKind(tag: .fullScreenCover)
    }

    @available(OpenSwiftUI_v6_0, *)
    public static var blurOverFullScreen: PresentationKind {
        PresentationKind(tag: .blurOverFullScreen)
    }

    fileprivate struct Key: EnvironmentKey {
        static let defaultValue: PresentationKind = .none
    }
}

@_spi(Private)
@available(OpenSwiftUI_v4_4, *)
extension PresentationKind: CustomStringConvertible {
    public var description: String {
        String(describing: tag)
    }
}

// MARK: - CachedEnvironment.ID + presentationKind

extension CachedEnvironment.ID {
    static let presentationKind: CachedEnvironment.ID = .init()
}

extension _GraphInputs {
    var presentationKind: Attribute<PresentationKind> {
        mapEnvironment(id: .presentationKind) { $0.presentationKind }
    }
}
