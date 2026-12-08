//
//  CoreGraphicsNonDarwinShims.swift
//  OpenSwiftUICore

#if !canImport(Darwin)
package import CoreFoundation
package import OpenCoreGraphicsShims
import OpenSwiftUI_SPI

final package class CoreGraphicsContext {
    private var next: CoreGraphicsContext?
    package let cgContext: CGContext

    package init(cgContext: CGContext) {
        self.cgContext = cgContext
    }

    package func push() {
        next = Self.current
        _setThreadCoreGraphicsContext(Unmanaged.passUnretained(self).toOpaque())
    }

    package func pop() {
        let raw = next.map { Unmanaged.passUnretained($0).toOpaque() }
        _setThreadCoreGraphicsContext(raw)
        next = nil
    }

    package static var current: CoreGraphicsContext? {
        guard let raw = _threadCoreGraphicsContext() else {
            return nil
        }
        return Unmanaged<CoreGraphicsContext>.fromOpaque(raw).takeUnretainedValue()
    }
}

@inline(__always)
package func _CGContextSetShapeDistance(_ ctx: CGContext, _ distance: CGFloat) {
    _openSwiftUIEmptyStub()
}
#endif
