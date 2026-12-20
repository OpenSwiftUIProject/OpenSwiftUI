//
//  Graph+AppKit.swift
//  OpenSwiftUI

import OpenAttributeGraphShims

extension Graph {
    /// Suspends AttributeGraph dependency tracking around AppKit calls on macOS 26+
    /// when OpenSwiftUI uses Apple's AttributeGraph backend.
    ///
    /// On macOS 26+, AppKit visual providers can read system SwiftUI attributes internally.
    /// Because OpenSwiftUI uses a separate AttributeGraph namespace, active dependency
    /// tracking would otherwise trigger a cross-namespace precondition failure.
    @inline(__always)
    static func withoutAppKitUpdate<T>(_ body: () -> T) -> T {
        #if os(macOS) && OPENSWIFTUI_ATTRIBUTEGRAPH
        if #available(macOS 26.0, *) {
            return withoutUpdate(body)
        }
        #endif
        return body()
    }
}
