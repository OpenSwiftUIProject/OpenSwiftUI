import Foundation
import OpenSwiftUI
import OpenSwiftUIDemoContent

#if os(Android)
import Android
#elseif canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

#if os(Android) && OPENSWIFTUI_ANDROID_APP
import OpenSwiftUIAndroidDemo

@main
struct DemoApp {
    static func main() {
        let status = MainActor.assumeIsolated {
            AndroidUIKitDemoRunner().run()
        }
        Android.exit(status)
    }
}
#elseif os(Linux) && UIKIT_CROSS_PLATFORM
import OpenSwiftUIUIKitCrossPlatform
import UIKit

@main
final class DemoApp: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        let window = UIWindow()
        window.rootViewController = UIKitCrossPlatformHostingController(rootView: ContentView())
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}
#else
@main
struct DemoApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
#endif
