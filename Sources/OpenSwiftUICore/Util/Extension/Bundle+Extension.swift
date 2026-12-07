//
//  Bundle+Extension.swift
//  OpenSwiftUICore

package import Foundation

/* OpenSwiftUI Addition Begin */

extension Bundle {
    @inline(__always)
    package static var openSwiftUI: Bundle? {
        if let bundle = Bundle(identifier: "org.OpenSwiftUIProject.OpenSwiftUI") {
            return bundle
        }
        #if canImport(Darwin) && !OPENSWIFTUI_XCFRAMEWORK_BUILD
        let candidates = [
            Bundle.main.resourceURL,
            Bundle.openSwiftUICore.resourceURL,
            Bundle.main.bundleURL,
            Bundle.openSwiftUICore.bundleURL.deletingLastPathComponent(),
        ]
        for candidate in candidates {
            if let url = candidate?.appendingPathComponent("OpenSwiftUI_OpenSwiftUI.bundle"),
               let bundle = Bundle(url: url) {
                return bundle
            }
        }
        #endif
        return nil
    }
}

/* OpenSwiftUI Addition End */
