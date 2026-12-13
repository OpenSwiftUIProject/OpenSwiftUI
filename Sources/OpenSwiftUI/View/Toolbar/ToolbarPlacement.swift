//
//  ToolbarPlacement.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

// MARK: - ToolbarPlacement

/// The placement of a toolbar.
///
/// Use this type in conjunction with modifiers like
/// ``View/toolbarBackground(_:for:)`` and ``View/toolbar(_:for:)`` to
/// customize the appearance of different bars managed by OpenSwiftUI. Not all bars
/// support all types of customizations.
///
/// See ``ToolbarItemPlacement`` to learn about the different regions of these
/// toolbars that you can place your own controls into.
@available(OpenSwiftUI_v4_0, *)
public struct ToolbarPlacement {
    enum Storage: Hashable {
        case role(Role)
        case automatic
    }

    package enum Role: Hashable, CaseIterable {
        case navigationBar
        case windowToolbarItems
        case windowToolbar
        case bottomBar
        case keyboardBar
        case tabBar
        case accessoryBar(AnyHashable)
        case bottomOrnament

        package static var allCases: [Role] {
            [
                .navigationBar,
                .windowToolbar,
                .bottomBar,
                .keyboardBar,
                .tabBar,
                .bottomOrnament,
                .windowToolbarItems,
            ]
        }

        package func effectiveConfiguration(
            _ configurations: [Role: ToolbarAppearanceConfiguration]
        ) -> ToolbarAppearanceConfiguration {
            configurations[self] ?? ToolbarAppearanceConfiguration()
        }
    }

    var storage: Storage

    /// The primary toolbar.
    ///
    /// Depending on the context, this may refer to the navigation bar of an
    /// app on iOS, or watchOS, the tab bar of an app on tvOS, or the window
    /// toolbar / window titlebar of an app on macOS.
    public static var automatic: ToolbarPlacement {
        ToolbarPlacement(storage: .automatic)
    }

    /// The bottom toolbar of an app.
    @available(OpenSwiftUI_watchOS_v5_0, *)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    public static var bottomBar: ToolbarPlacement {
        ToolbarPlacement(storage: .role(.bottomBar))
    }

    @_spi(Private)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public static var _bottomBar: ToolbarPlacement {
        ToolbarPlacement(storage: .role(.bottomBar))
    }

    @_spi(DoNotImport)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public static var keyboardBar: ToolbarPlacement {
        ToolbarPlacement(storage: .role(.keyboardBar))
    }

    /// The navigation bar of an app.
    @available(macOS, unavailable)
    public static var navigationBar: ToolbarPlacement {
        ToolbarPlacement(storage: .role(.navigationBar))
    }

    /// The placement for the containing window's toolbar, sometimes referred to
    /// as the titlebar.
    ///
    /// When hidden using ``View/toolbar(_:for:)``, this hides the entire
    /// window toolbar, including the title and "traffic light" window controls.
    /// To remove the custom toolbar item content only, use
    /// ``ToolbarPlacement/automatic``.
    ///
    /// Use ``View/toolbarBackground(_:for:)`` to hide the background
    /// of the window toolbar.
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    public static var windowToolbar: ToolbarPlacement {
        ToolbarPlacement(storage: .role(.windowToolbar))
    }

    /// The tab bar of an app.
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    public static var tabBar: ToolbarPlacement {
        ToolbarPlacement(storage: .role(.tabBar))
    }

    /// Creates a unique accessory bar placement.
    ///
    /// On macOS, accessory bars are in a section below the title bar and
    /// toolbar area of the window. Each separate identifier will correspond to
    /// a separate accessory bar that is added to this area.
    ///
    /// Use a custom placement to control the appearance of the containing bar
    /// for items using a custom ``ToolbarItemPlacement`` with the same
    /// identifier.
    ///
    ///     private let favoritesBarID = "com.example.favoritesBar"
    ///     extension ToolbarItemPlacement {
    ///         static let favoritesBar = accessoryBar(id: favoritesBarID)
    ///     }
    ///     extension ToolbarPlacement {
    ///         static let favoritesBar = accessoryBar(id: favoritesBarID)
    ///     }
    ///     ...
    ///     BrowserView()
    ///         .toolbar {
    ///             ToolbarItem(placement: .favoritesBar) {
    ///                 FavoritesBar()
    ///             }
    ///         }
    ///         .toolbar(.hidden, for: .favoritesBar)
    ///
    /// - Parameter id: A unique identifier for this placement.
    @backDeployed(before: macOS 14.0)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    public static func accessoryBar<ID>(id: ID) -> ToolbarPlacement where ID: Hashable {
        if #available(macOS 14.0, *) {
            return backDeployable_accessoryBar(id: id)
        } else {
            return ToolbarPlacement(id: id)
        }
    }

    @available(OpenSwiftUI_v5_0, *)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    @usableFromInline
    internal static func backDeployable_accessoryBar<ID>(id: ID) -> ToolbarPlacement where ID: Hashable {
        ToolbarPlacement(storage: .role(.accessoryBar(AnyHashable(id))))
    }

    /// The bottom ornament of an app.
    @available(visionOS 1.0, *)
    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public static var bottomOrnament: ToolbarPlacement {
        ToolbarPlacement(storage: .role(.bottomOrnament))
    }
}

@available(*, unavailable)
extension ToolbarPlacement: Sendable {}

@available(OpenSwiftUI_v4_0, *)
extension ToolbarPlacement {
    /// Creates a custom accessory bar placement.
    ///
    /// ``ToolbarPlacement/accessoryBar(id:)`` should be used instead.
    @available(iOS, unavailable)
    @available(macOS, deprecated: 14.0, renamed: "accessoryBar")
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    public init<ID>(id: ID) where ID: Hashable {
        self.init(storage: .role(.accessoryBar(AnyHashable(id))))
    }
}
