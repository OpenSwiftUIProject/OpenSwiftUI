//
//  ToolbarItemPlacement.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: BDAE41249ADF3713C65D038D62F49795 (SwiftUI)

import OpenAttributeGraphShims
public import OpenSwiftUICore

// MARK: - ToolbarItemPlacement

/// A structure that defines the placement of a toolbar item.
///
/// There are two types of placements:
/// - Semantic placements, such as ``ToolbarItemPlacement/principal`` and
///   ``ToolbarItemPlacement/navigation``, denote the intent of the
///   item being added. OpenSwiftUI determines the appropriate placement for
///   the item based on this intent and its surrounding context, like the
///   current platform.
/// - Positional placements, such as
///   ``ToolbarItemPlacement/navigationBarLeading``, denote a precise
///   placement for the item, usually for a particular platform.
///
/// In iOS, iPadOS, and macOS, the system uses the space available to the
/// toolbar when determining how many items to render in the toolbar. If not
/// all items fit in the available space, an overflow menu may be created
/// and remaining items placed in that menu.
@available(OpenSwiftUI_v2_0, *)
public struct ToolbarItemPlacement {
    enum Role: Hashable {
        case primaryAction(Visibility)
        case accessoryBar(AnyHashable)
        case automatic
        case principal
        case navigation
        case secondaryAction
        case status
        case confirmationAction
        case cancellationAction
        case destructiveAction
        case keyboard
        case navigationBarLeading
        case navigationBarTrailing
        case bottomBar
        case largeNavigationTitleAccessory
        case tabBarLeading
        case tabBarTrailing
        case tabSidebar
        case bottomOrnament
        case navigationBarTitle
        case defaultNavigationBarLeading
        case _implicitNavigation
        case _implicitSidebarLeading
        case _navigationBarTrailing
        case _navigationBarLeading
        case search
        case _tabViewSidebarOverflowMenu
        case _tabViewSidebarBottomBar
        case marker
    }

    var role: Role

    /// The system places the item automatically, depending on many factors
    /// including the platform, size class, or presence of other items.
    ///
    /// In macOS and in Mac Catalyst apps, the system places items in the
    /// current toolbar section in order of leading to trailing. On watchOS,
    /// only the first item appears, pinned beneath the navigation bar.
    ///
    /// In iPadOS, the system places items in the center of the navigation bar
    /// if the navigation bar supports customization. Otherwise, it places
    /// items in the trailing position of the navigation bar.
    ///
    /// In iOS, and tvOS, the system places items in the trailing
    /// position of the navigation bar.
    ///
    /// In iOS, iPadOS, and macOS, the system uses the space available to the
    /// toolbar when determining how many items to render in the toolbar. If not
    /// all items fit in the available space, an overflow menu may be created
    /// and remaining items placed in that menu.
    public static let automatic = Self(role: .automatic)

    /// The system places the item in the principal item section.
    ///
    /// Principal actions are key units of functionality that receive prominent
    /// placement. For example, the location field for a web browser is a
    /// principal item.
    ///
    /// In macOS and in Mac Catalyst apps, the system places the principal item
    /// in the center of the toolbar.
    ///
    /// In iOS, iPadOS, and tvOS, the system places the principal item in the
    /// center of the navigation bar. This item takes precedent over a title
    /// specified through ``View/navigationTitle``.
    @available(watchOS, unavailable)
    public static let principal = Self(role: .principal)

    /// The item represents a navigation action.
    ///
    /// Navigation actions allow the user to move between contexts.
    /// For example, the forward and back buttons of a web browser
    /// are navigation actions.
    ///
    /// In macOS and in Mac Catalyst apps, the system places navigation items
    /// in the leading edge of the toolbar ahead of the inline title if that is
    /// present in the toolbar.
    ///
    /// In iOS, iPadOS, and tvOS, navigation items appear in the leading
    /// edge of the navigation bar. If a system navigation item such as a back
    /// button is present in a compact width, it instead appears in
    /// the ``ToolbarItemPlacement/primaryAction`` placement.
    @available(watchOS, unavailable)
    public static let navigation = Self(role: .navigation)

    /// The item represents a primary action.
    ///
    /// A primary action is a more frequently used action for the current
    /// context. For example, a button the user clicks or taps to compose a new
    /// message in a chat app.
    ///
    /// In macOS and in Mac Catalyst apps, the location for the primary action
    /// is the leading edge of the toolbar.
    ///
    /// In iOS, iPadOS, and tvOS, the location for the primary action is
    /// the trailing edge of the navigation bar.
    ///
    /// In watchOS the system places the primary action beneath the
    /// navigation bar; the user reveals the action by scrolling.
    public static let primaryAction = Self(role: .primaryAction(.automatic))

    @_spi(Private)
    @available(OpenSwiftUI_watchOS_v4_0, *)
    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    public static func primaryAction(initialVisibility: Visibility) -> Self {
        Self(role: .primaryAction(initialVisibility))
    }

    /// The item represents a secondary action.
    ///
    /// A secondary action is a frequently used action for the current context
    /// but is not a requirement for the current context to function.
    @available(OpenSwiftUI_v4_0, *)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public static let secondaryAction = Self(role: .secondaryAction)

    /// The item represents a change in status for the current context.
    ///
    /// Status items are informational in nature, and don't represent an
    /// action that can be taken by the user. For example, a message that
    /// indicates the time of the last communication with the server to check
    /// for new messages.
    ///
    /// In macOS and in Mac Catalyst apps, the system places status items in
    /// the center of the toolbar.
    ///
    /// In iOS and iPadOS, the system places status items in the center of the
    /// bottom toolbar.
    ///
    /// In tvOS, this placement is only available from within the sidebar of a
    /// ``NavigationSplitView``.  The system places status items in the center
    /// of the bottom toolbar within the navigation sidebar.  It has no effect
    /// if used elsewhere.
    @available(OpenSwiftUI_tvOS_v6_0, *)
    @available(watchOS, unavailable)
    public static let status = Self(role: .status)

    /// The item represents a confirmation action for a modal interface.
    ///
    /// Use confirmation actions to receive user confirmation of a
    /// particular action. An example of a confirmation action would be
    /// an action with the label "Add" to add a new event to the calendar.
    ///
    /// In macOS and in Mac Catalyst apps, the system places
    /// `confirmationAction` items on the trailing edge
    /// in the trailing-most position of the sheet and gain the apps accent
    /// color as a background color.
    ///
    /// In iOS, iPadOS, and tvOS, the system places `confirmationAction` items
    /// in the same location as a ``ToolbarItemPlacement/primaryAction``
    /// placement.
    ///
    /// In watchOS, the system places `confirmationAction` items in the
    /// trailing edge of the navigation bar.
    public static let confirmationAction = Self(role: .confirmationAction)

    /// The item represents a cancellation action for a modal interface.
    ///
    /// Cancellation actions dismiss the modal interface without taking any
    /// action, usually by tapping or clicking a Cancel button.
    ///
    /// In macOS and in Mac Catalyst apps, the system places
    /// `cancellationAction` items on the trailing edge of the sheet but
    /// places them before any ``confirmationAction`` items.
    ///
    /// In iOS, iPadOS, tvOS, and watchOS, the system places
    /// `cancellationAction` items on the leading edge of the navigation bar.
    public static let cancellationAction = Self(role: .cancellationAction)

    /// The item represents a destructive action for a modal interface.
    ///
    /// Destructive actions represent the opposite of a confirmation action.
    /// For example, a button labeled "Don't Save" that allows the user to
    /// discard unsaved changes to a document before quitting.
    ///
    /// In macOS and in Mac Catalyst apps, the system places `destructiveAction`
    /// items in the leading edge of the sheet and gives them a special
    /// appearance to caution against accidental use.
    ///
    /// In iOS, tvOS, and watchOS, the system places `destructiveAction` items
    /// in the trailing edge of the navigation bar.
    public static let destructiveAction = Self(role: .destructiveAction)

    /// The item is placed in the keyboard section.
    ///
    /// On iOS, keyboard items are above the software keyboard when present,
    /// or at the bottom of the screen when a hardware keyboard is attached.
    ///
    /// On macOS, keyboard items will be placed inside the Touch Bar.
    ///
    /// A `FocusedValue`can be used to adjust the content of the keyboard bar
    /// based on the currently focused view. In the example below, the keyboard
    /// bar gains additional buttons only when the appropriate `TextField` is
    /// focused.
    ///
    ///     enum Field {
    ///         case suit
    ///         case rank
    ///     }
    ///
    ///     struct KeyboardBarDemo : View {
    ///         @FocusedValue(\.field) var field: Field?
    ///
    ///         var body: some View {
    ///             HStack {
    ///                 TextField("Suit", text: $suitText)
    ///                     .focusedValue(\.field, .suit)
    ///                 TextField("Rank", text: $rankText)
    ///                     .focusedValue(\.field, .rank)
    ///             }
    ///             .toolbar {
    ///                 ToolbarItemGroup(placement: .keyboard) {
    ///                     if field == .suit {
    ///                         Button("♣️", action: {})
    ///                         Button("♥️", action: {})
    ///                         Button("♠️", action: {})
    ///                         Button("♦️", action: {})
    ///                     }
    ///                     DoneButton()
    ///                 }
    ///             }
    ///         }
    ///     }
    ///
    @available(OpenSwiftUI_v3_0, *)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @_spi_available(visionOS, introduced: 1.0)
    public static let keyboard = Self(role: .keyboard)

    /// Places the item in the leading edge of the top bar.
    ///
    /// On watchOS, iOS, and tvOS, the top bar is the navigation bar.
    @available(OpenSwiftUI_watchOS_v5_0, *)
    @backDeployed(before: iOS 17.0, tvOS 17.0)
    @available(macOS, unavailable)
    public static var topBarLeading: Self {
        .navigationBarLeading
    }

    /// Places the item in the trailing edge of the top bar.
    ///
    /// On watchOS, iOS, and tvOS, the top bar is the navigation bar.
    @available(OpenSwiftUI_watchOS_v5_0, *)
    @backDeployed(before: iOS 17.0, tvOS 17.0)
    @available(macOS, unavailable)
    public static var topBarTrailing: Self {
        .navigationBarTrailing
    }

    /// Creates a unique accessory bar placement.
    ///
    /// On macOS, items with an accessory bar placement are placed in a section
    /// below the title bar and toolbar area of the window. Each separate
    /// identifier will correspond to a separate accessory bar that is added to
    /// this area.
    ///
    ///     extension ToolbarItemPlacement {
    ///         static let favoritesBar = accessoryBar(id: "com.example.favorites")
    ///     }
    ///     ...
    ///     BrowserView()
    ///         .toolbar {
    ///             ToolbarItem(placement: .favoritesBar) {
    ///                 FavoritesBar()
    ///             }
    ///         }
    ///
    /// - Parameter id: A unique identifier for this placement.
    @available(OpenSwiftUI_v4_0, *)
    @backDeployed(before: macOS 14.0)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    public static func accessoryBar<ID>(id: ID) -> Self where ID: Hashable {
        if #available(macOS 14.0, *) {
            return backDeployable_accessoryBar(id: id)
        } else {
            return Self(id: id)
        }
    }

    @available(OpenSwiftUI_v5_0, *)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    @usableFromInline
    internal static func backDeployable_accessoryBar<ID>(id: ID) -> Self where ID: Hashable {
        Self(role: .accessoryBar(AnyHashable(id)))
    }

    /// Places the item in the leading edge of the navigation bar.
    @available(iOS, deprecated: 100000.0, message: "use topBarLeading instead")
    @available(tvOS, deprecated: 100000.0, message: "use topBarLeading instead")
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, deprecated: 100000.0, message: "use topBarLeading instead")
    public static let navigationBarLeading = Self(role: .navigationBarLeading)

    /// Places the item in the trailing edge of the navigation bar.
    @available(iOS, deprecated: 100000.0, message: "use topBarTrailing instead")
    @available(tvOS, deprecated: 100000.0, message: "use topBarTrailing instead")
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, deprecated: 100000.0, message: "use topBarTrailing instead")
    public static let navigationBarTrailing = Self(role: .navigationBarTrailing)

    @_spi(Private)
    @available(tvOS 16.4, *)
    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    public static let tabBarLeading = Self(role: .tabBarLeading)

    @_spi(Private)
    @available(tvOS 16.4, *)
    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    public static let tabBarTrailing = Self(role: .tabBarTrailing)

    @_spi(Private)
    @available(OpenSwiftUI_v3_0, *)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public static let largeNavigationTitleAccessory = Self(role: .largeNavigationTitleAccessory)

    /// Places the item in the bottom toolbar.
    ///
    /// On tvOS, this applies only within the sidebar of a
    /// ``NavigationSplitView``.  It has no effect if used elsewhere.
    @available(OpenSwiftUI_tvOS_v6_0, *)
    @available(OpenSwiftUI_watchOS_v5_0, *)
    @available(macOS, unavailable)
    public static let bottomBar = Self(role: .bottomBar)

    @_spi(Private)
    @available(macOS 13.0, *)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public static let _bottomBar = Self(role: .bottomBar)

    @_spi(Uniquely)
    @available(OpenSwiftUI_v6_0, *)
    @available(iOS, deprecated: 18.0, message: "Use tabViewSidebarBottomBar() to set the bottom bar instead")
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    public static let tabSidebar = Self(role: .tabSidebar)

    static let _navigationBarLeading = Self(role: ._navigationBarLeading)
    static let _navigationBarTrailing = Self(role: ._navigationBarTrailing)
    static let search = Self(role: .search)
}

// Keep availability on the extension so Swift does not stub the initializer on visionOS.
@available(visionOS 1.0, *)
@available(iOS, unavailable)
@available(macOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension ToolbarItemPlacement {
    /// Places the item in an ornament under the window.
    public static let bottomOrnament = Self(role: .bottomOrnament)
}

@available(*, unavailable)
extension ToolbarItemPlacement: Sendable {}

@available(OpenSwiftUI_v4_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension ToolbarItemPlacement {
    /// Creates a custom accessory bar item placement.
    ///
    /// ``ToolbarItemPlacement/accessoryBar(id:)`` should be used instead.
    @available(macOS, deprecated: 14.0, renamed: "accessoryBar")
    public init<ID>(id: ID) where ID: Hashable {
        self.init(role: .accessoryBar(AnyHashable(id)))
    }
}

// MARK: - EnvironmentValues + ToolbarItemPlacement

extension EnvironmentValues {
    var toolbarItemPlacement: ToolbarItemPlacement.Role {
        get { self[ToolbarItemPlacementKey.self] }
        set { self[ToolbarItemPlacementKey.self] = newValue }
    }
}

private struct ToolbarItemPlacementKey: EnvironmentKey {
    static let defaultValue = ToolbarItemPlacement.Role.automatic
}

extension CachedEnvironment.ID {
    static let toolbarItemPlacement = CachedEnvironment.ID()
}

#if os(macOS)
// MARK: - _GraphInputs + ToolbarItemPlacement

extension _GraphInputs {
    var toolbarItemPlacement: Attribute<ToolbarItemPlacement.Role> {
        mapEnvironment(id: .toolbarItemPlacement, \.toolbarItemPlacement)
    }
}
#endif

// MARK: - View + navigationBarItems

extension View {
    /// Sets the navigation bar items for this view.
    ///
    /// Use `navigationBarItems(leading:trailing:)` to add navigation bar items
    /// to the leading and trailing edges of the navigation bar for this view.
    ///
    /// This modifier only takes effect when this view is inside of and visible
    /// within a ``NavigationView``.
    ///
    /// On iOS 14 and later, the leading item supplements a visible back button,
    /// instead of replacing it, by default. To hide the back button, use
    /// ``View/navigationBarBackButtonHidden(_:)``.
    ///
    /// The example below adds buttons to the leading and trailing edges of
    /// the button area of the navigation view:
    ///
    ///     struct FlavorView: View {
    ///         var body: some View {
    ///             NavigationView {
    ///                 List {
    ///                     Text("Chocolate")
    ///                     Text("Vanilla")
    ///                     Text("Strawberry")
    ///                 }
    ///                 .navigationBarTitle(Text("Today‘s Flavors"))
    ///                 .navigationBarItems(leading:
    ///                     HStack {
    ///                         Button("Hours") {
    ///                             print("Hours tapped!")
    ///                         }
    ///                     }, trailing:
    ///                     HStack {
    ///                         Button("Favorites") {
    ///                             print("Favorites tapped!")
    ///                         }
    ///
    ///                         Button("Specials") {
    ///                             print("Specials tapped!")
    ///                         }
    ///                     }
    ///                 )
    ///             }
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - leading: A view that appears on the leading edge of the title.
    ///   - trailing: A view that appears on the trailing edge of the title.
    @available(OpenSwiftUI_v1_0, *)
    @available(iOS, deprecated: 100000.0, message: "Use toolbar(_:) with navigationBarLeading or navigationBarTrailing placement")
    @available(tvOS, deprecated: 100000.0, message: "Use toolbar(_:) with navigationBarLeading or navigationBarTrailing placement")
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, deprecated: 100000.0, message: "Use toolbar(_:) with navigationBarLeading or navigationBarTrailing placement")
    nonisolated public func navigationBarItems<L, T>(leading: L, trailing: T) -> some View where L: View, T: View {
        _UnaryViewAdaptor(
            toolbar {
                ToolbarItem(placement: ._navigationBarLeading, content: leading)
                ToolbarItem(placement: ._navigationBarTrailing, content: trailing)
            }
        )
    }

    /// Sets the navigation bar items for this view.
    ///
    /// Use `navigationBarItems(leading:)` to add navigation bar items to the
    /// leading edge of the navigation bar for this view.
    ///
    /// This modifier only takes effect when this view is inside of and visible
    /// within a ``NavigationView``.
    ///
    /// On iOS 14 and later, the leading item supplements a visible back button,
    /// instead of replacing it, by default. To hide the back button, use
    /// ``View/navigationBarBackButtonHidden(_:)``.
    ///
    /// The example below adds buttons to the leading edge of the button area
    /// of the navigation view:
    ///
    ///     struct FlavorView: View {
    ///         var body: some View {
    ///             NavigationView {
    ///                 List {
    ///                     Text("Chocolate")
    ///                     Text("Vanilla")
    ///                     Text("Strawberry")
    ///                 }
    ///                 .navigationBarTitle(Text("Today's Flavors"))
    ///                 .navigationBarItems(leading:
    ///                     HStack {
    ///                         Button("Hours") {
    ///                             print("Hours tapped!")
    ///                         }
    ///
    ///                         Button("Help") {
    ///                             print("Help tapped!")
    ///                         }
    ///                     }
    ///                 )
    ///             }
    ///         }
    ///     }
    ///
    /// - Parameter leading: A view that appears on the leading edge of the
    ///   title.
    @available(OpenSwiftUI_v1_0, *)
    @available(iOS, deprecated: 100000.0, message: "Use toolbar(_:) with navigationBarLeading or navigationBarTrailing placement")
    @available(tvOS, deprecated: 100000.0, message: "Use toolbar(_:) with navigationBarLeading or navigationBarTrailing placement")
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, deprecated: 100000.0, message: "Use toolbar(_:) with navigationBarLeading or navigationBarTrailing placement")
    nonisolated public func navigationBarItems<L>(leading: L) -> some View where L: View {
        _UnaryViewAdaptor(
            toolbar {
                ToolbarItem(placement: ._navigationBarLeading, content: leading)
            }
        )
    }

    /// Configures the navigation bar items for this view.
    ///
    /// Use `navigationBarItems(trailing:)` to add navigation bar items to the
    /// trailing edge of the navigation bar for this view. This modifier only
    /// takes effect when this view is inside of and visible within a
    /// ``NavigationView``.
    ///
    /// The example below adds buttons to the trailing edge of the button area
    /// of the navigation view:
    ///
    ///     struct FlavorView: View {
    ///         var body: some View {
    ///             NavigationView {
    ///                 List {
    ///                     Text("Chocolate")
    ///                     Text("Vanilla")
    ///                     Text("Strawberry")
    ///                 }
    ///                 .navigationBarTitle(Text("Today‘s Flavors"))
    ///                 .navigationBarItems(trailing:
    ///                     HStack {
    ///                         Button("Hours") {
    ///                             print("Hours tapped!")
    ///                         }
    ///
    ///                         Button("Help") {
    ///                             print("Help tapped!")
    ///                         }
    ///                     }
    ///                 )
    ///             }
    ///         }
    ///     }
    ///
    /// - Parameter trailing: A view shown on the trailing edge of the title.
    @available(OpenSwiftUI_v1_0, *)
    @available(iOS, deprecated: 100000.0, message: "Use toolbar(_:) with navigationBarLeading or navigationBarTrailing placement")
    @available(tvOS, deprecated: 100000.0, message: "Use toolbar(_:) with navigationBarLeading or navigationBarTrailing placement")
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, deprecated: 100000.0, message: "Use toolbar(_:) with navigationBarLeading or navigationBarTrailing placement")
    nonisolated public func navigationBarItems<T>(trailing: T) -> some View where T: View {
        _UnaryViewAdaptor(
            toolbar {
                ToolbarItem(placement: ._navigationBarTrailing, content: trailing)
            }
        )
    }
}
