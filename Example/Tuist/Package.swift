// swift-tools-version: 6.3

import PackageDescription

#if TUIST
import Foundation
import ProjectDescriptionHelpers

public struct PackageContextEnvironmentProvider: EnvironmentProvider {
    public init() {}

    public func value(forKey key: String) -> String? {
        Context.environment[key]
    }
}

configureOpenSwiftUIEnvironment(provider: PackageContextEnvironmentProvider())
let exampleServerConfiguration = OpenSwiftUIExampleServerConfiguration.resolve()
let enableLookInsideServer = exampleServerConfiguration.enableLookInsideServer
let enableLookInServer = exampleServerConfiguration.enableLookInServer
let openCombineCondition = envBoolValue("OPENCOMBINE")
let useLocalDeps = envBoolValue("USE_LOCAL_DEPS")
#else
let enableLookInsideServer = Context.environment["OPENSWIFTUI_EXAMPLE_LOOKINSIDE_SERVER"] == "1"
let enableLookInServer = Context.environment["OPENSWIFTUI_EXAMPLE_LOOKIN_SERVER"] == "1"
let openCombineCondition = Context.environment["OPENSWIFTUI_OPENCOMBINE"] == "1"
let useLocalDeps = Context.environment["OPENSWIFTUI_USE_LOCAL_DEPS"] == "1"
#endif

var dependencies: [PackageDescription.Package.Dependency] = [
    .package(path: "../../"),
    .package(path: "../../../OpenAttributeGraph"),
    .package(path: "../../../OpenRenderBox"),
    .package(path: "../../../DarwinPrivateFrameworks"),
    .package(url: "https://github.com/apple/swift-collections", from: "1.1.0"),
    .package(url: "https://github.com/apple/swift-numerics", from: "1.0.3"),
    .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "603.0.0"),
    .package(url: "https://github.com/OpenSwiftUIProject/equatable.git", branch: "main"),
    .package(url: "https://github.com/OpenSwiftUIProject/SymbolLocator.git", from: "0.2.0"),
    .package(url: "https://github.com/OpenSwiftUIProject/swift-snapshot-testing.git", exact: "1.19.3"),
    .package(url: "https://github.com/OpenSwiftUIProject/Hammer.git", exact: "0.19.3"),
]

if openCombineCondition {
    if useLocalDeps {
        dependencies.append(.package(path: "../../../OpenCombine"))
    } else {
        dependencies.append(
            .package(url: "https://github.com/OpenSwiftUIProject/OpenCombine.git", from: "0.18.0")
        )
    }
}

if enableLookInsideServer {
    dependencies.append(.package(url: "https://github.com/LookInsideApp/LookInside-Release.git", from: "0.2.2"))
}

if enableLookInServer {
    dependencies.append(.package(url: "https://github.com/QMUI/LookinServer.git", from: "1.2.8"))
}

let package = PackageDescription.Package(
    name: "ExampleDependencies",
    dependencies: dependencies
)

#if TUIST
import ProjectDescription

let examplePackageDestinations: Destinations = [.iPhone, .iPad, .mac, .appleVision]
let openSwiftUIPackageDebugSettings: SettingsDictionary = [
    "SWIFT_COMPILATION_MODE": "singlefile",
    "SWIFT_OPTIMIZATION_LEVEL": "-Onone",
]
let openSwiftUIPackageReleaseSettings: SettingsDictionary = [
    "SWIFT_COMPILATION_MODE": "wholemodule",
    "SWIFT_OPTIMIZATION_LEVEL": "-O",
]
let openSwiftUIPackageConfigurations: [Configuration] = [
    .debug(name: "SwiftUIDebug", settings: openSwiftUIPackageDebugSettings),
    .release(name: "SwiftUIRelease", settings: openSwiftUIPackageReleaseSettings),
    .debug(name: "OpenSwiftUIDebug", settings: openSwiftUIPackageDebugSettings),
    .release(name: "OpenSwiftUIRelease", settings: openSwiftUIPackageReleaseSettings),
]
let openSwiftUIModuleVersion = try String(
    contentsOfFile: "\(Context.packageDirectory)/../../VERSION.txt",
    encoding: .utf8
).trimmingCharacters(in: .whitespacesAndNewlines)
let openSwiftUITargetSettings: SettingsDictionary = [
    "PRODUCT_BUNDLE_IDENTIFIER": "org.OpenSwiftUIProject.OpenSwiftUI",
    "SWIFT_USER_MODULE_VERSION": .string(openSwiftUIModuleVersion),
    "DYLIB_INSTALL_NAME_BASE": "@rpath",
]
let openSwiftUICoreTargetSettings: SettingsDictionary = [
    "PRODUCT_BUNDLE_IDENTIFIER": "org.OpenSwiftUIProject.OpenSwiftUICore",
    "SWIFT_USER_MODULE_VERSION": .string(openSwiftUIModuleVersion),
    "DYLIB_INSTALL_NAME_BASE": "@rpath",
    "OTHER_LDFLAGS": "$(inherited) -ObjC",
]

var packageProductTypes: [String: ProjectDescription.Product] = [
    "Hammer": ProjectDescription.Product.staticFramework,
    "OpenSwiftUI": ProjectDescription.Product.framework,
    "OpenSwiftUICore": ProjectDescription.Product.framework,
    "OpenSwiftUI_SPI": ProjectDescription.Product.staticFramework,
    "COpenSwiftUI": ProjectDescription.Product.staticFramework,
    "OpenSwiftUIMacros": ProjectDescription.Product.macro,
    "OpenSwiftUITestsSupport": ProjectDescription.Product.staticFramework,
    "OpenSwiftUISymbolDualTestsSupport": ProjectDescription.Product.staticFramework,
    "OpenAttributeGraphShims": ProjectDescription.Product.staticFramework,
    "OpenCoreGraphicsShims": ProjectDescription.Product.framework,
    "OpenObservation": ProjectDescription.Product.framework,
    "OpenObservationCxx": ProjectDescription.Product.staticFramework,
    "OpenQuartzCoreShims": ProjectDescription.Product.framework,
    "OpenRenderBoxShims": ProjectDescription.Product.framework,
    "OpenRenderBoxShimsCxx": ProjectDescription.Product.staticFramework,
    "SymbolLocator": ProjectDescription.Product.staticFramework,
]

var packageProductDestinations: [String: Destinations] = [
    "Hammer": [.iPhone, .iPad, .mac],
    "OpenSwiftUI": examplePackageDestinations,
    "OpenSwiftUICore": examplePackageDestinations,
    "OpenSwiftUI_SPI": examplePackageDestinations,
    "OpenSwiftUIExtension": examplePackageDestinations,
    "OpenSwiftUIBridge": examplePackageDestinations,
    "OpenAttributeGraph": examplePackageDestinations,
    "OpenAttributeGraphShims": examplePackageDestinations,
    "OpenRenderBox": examplePackageDestinations,
    "OpenRenderBoxShims": examplePackageDestinations,
]

if enableLookInsideServer {
    packageProductTypes["LookInsideServer"] = ProjectDescription.Product.framework
    packageProductDestinations["LookInsideServer"] = [.iPhone, .iPad, .mac]
}

if enableLookInServer {
    packageProductTypes["LookinServer"] = ProjectDescription.Product.framework
    packageProductDestinations["LookinServer"] = [.iPhone, .iPad]
}

let packageSettings = PackageSettings(
    productTypes: packageProductTypes,
    productDestinations: packageProductDestinations,
    baseSettings: .settings(
        base: [
            // Keep local compilation artifacts outside temporary CI build directories.
            "COMPILATION_CACHE_ENABLE_CACHING": "YES",
            "COMPILATION_CACHE_CAS_PATH": "$(HOME)/Library/Developer/Xcode/DerivedData/CompilationCache.noindex",
            "COMPILATION_CACHE_KEEP_CAS_DIRECTORY": "YES",
            "COMPILATION_CACHE_REMOTE_SERVICE_PATH": "",
            "COMPILATION_CACHE_ENABLE_PLUGIN": "NO",
        ],
        configurations: openSwiftUIPackageConfigurations,
        defaultSettings: .essential,
        defaultConfiguration: "OpenSwiftUIDebug"
    ),
    targetSettings: [
        "Hammer": .settings(
            base: ["ENABLE_TESTING_SEARCH_PATHS": "YES"],
            configurations: openSwiftUIPackageConfigurations,
            defaultSettings: .essential,
            defaultConfiguration: "OpenSwiftUIDebug"
        ),
        "OpenSwiftUITestsSupport": .settings(
            base: ["ENABLE_TESTING_SEARCH_PATHS": "YES"],
            configurations: openSwiftUIPackageConfigurations,
            defaultSettings: .essential,
            defaultConfiguration: "OpenSwiftUIDebug"
        ),
        "OpenSwiftUI": .settings(
            base: openSwiftUITargetSettings,
            configurations: openSwiftUIPackageConfigurations,
            defaultSettings: .essential,
            defaultConfiguration: "OpenSwiftUIDebug"
        ),
        "OpenSwiftUICore": .settings(
            base: openSwiftUICoreTargetSettings,
            configurations: openSwiftUIPackageConfigurations,
            defaultSettings: .essential,
            defaultConfiguration: "OpenSwiftUIDebug"
        ),
    ]
)
#endif
