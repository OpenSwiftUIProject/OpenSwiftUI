//
//  ResizableSheet.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by PresentationSizing, PresentationAppQuitBehavior)
//  ID: 71331E1C6C76BEBE543E8AAF4D013EB6 (SwiftUI)

public import Foundation
@_spi(Private)
public import OpenSwiftUICore
#if os(iOS)
import UIKit
#endif

// MARK: - View + Presentation Options

@available(OpenSwiftUI_v4_0, *)
extension View {
    /// Sets the available detents for the enclosing sheet.
    ///
    /// By default, sheets support the ``PresentationDetent/large`` detent.
    ///
    ///     struct ContentView: View {
    ///         @State private var showSettings = false
    ///
    ///         var body: some View {
    ///             Button("View Settings") {
    ///                 showSettings = true
    ///             }
    ///             .sheet(isPresented: $showSettings) {
    ///                 SettingsView()
    ///                     .presentationDetents([.medium, .large])
    ///             }
    ///         }
    ///     }
    ///
    /// - Parameter detents: A set of supported detents for the sheet.
    ///   If you provide more that one detent, people can drag the sheet
    ///   to resize it.
    nonisolated public func presentationDetents(_ detents: Set<PresentationDetent>) -> some View {
        #if os(iOS) || os(visionOS)
        transformPreference(PresentationOptionsPreferenceKey.self) {
            $0.detents = detents
        }
        #else
        self
        #endif
    }

    /// Sets the available detents for the enclosing sheet, giving you
    /// programmatic control of the currently selected detent.
    ///
    /// By default, sheets support the ``PresentationDetent/large`` detent.
    ///
    ///     struct ContentView: View {
    ///         @State private var showSettings = false
    ///         @State private var settingsDetent = PresentationDetent.medium
    ///
    ///         var body: some View {
    ///             Button("View Settings") {
    ///                 showSettings = true
    ///             }
    ///             .sheet(isPresented: $showSettings) {
    ///                 SettingsView()
    ///                     .presentationDetents(
    ///                         [.medium, .large],
    ///                         selection: $settingsDetent
    ///                      )
    ///             }
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - detents: A set of supported detents for the sheet.
    ///     If you provide more that one detent, people can drag the sheet
    ///     to resize it.
    ///   - selection: A ``Binding`` to the currently selected detent.
    ///     Ensure that the value matches one of the detents that you
    ///     provide for the `detents` parameter.
    nonisolated public func presentationDetents(
        _ detents: Set<PresentationDetent>,
        selection: Binding<PresentationDetent>
    ) -> some View {
        #if os(iOS) || os(visionOS)
        transformPreference(PresentationOptionsPreferenceKey.self) {
            $0.detents = detents
            $0.selection = selection
        }
        #else
        self
        #endif
    }

    /// Sets the visibility of the drag indicator on top of a sheet.
    ///
    /// You can show a drag indicator when it isn't apparent that a
    /// sheet can resize or when the sheet can't dismiss interactively.
    ///
    ///     struct ContentView: View {
    ///         @State private var showSettings = false
    ///
    ///         var body: some View {
    ///             Button("View Settings") {
    ///                 showSettings = true
    ///             }
    ///             .sheet(isPresented: $showSettings) {
    ///                 SettingsView()
    ///                     .presentationDetents([.medium, .large])
    ///                     .presentationDragIndicator(.visible)
    ///             }
    ///         }
    ///     }
    ///
    /// - Parameter visibility: The preferred visibility of the drag indicator.
    nonisolated public func presentationDragIndicator(_ visibility: Visibility) -> some View {
        #if os(iOS) || os(visionOS)
        transformPreference(PresentationOptionsPreferenceKey.self) {
            $0.dragIndicatorVisibility = visibility
        }
        #else
        self
        #endif
    }
}

@available(OpenSwiftUI_v4_4, *)
extension View {
    /// Controls whether people can interact with the view behind a
    /// presentation.
    ///
    /// On many platforms, OpenSwiftUI automatically disables the view behind a
    /// sheet that you present, so that people can't interact with the backing
    /// view until they dismiss the sheet. Use this modifier if you want to
    /// enable interaction.
    ///
    /// The following example enables people to interact with the view behind
    /// the sheet when the sheet is at the smallest detent, but not at the other
    /// detents:
    ///
    ///     struct ContentView: View {
    ///         @State private var showSettings = false
    ///
    ///         var body: some View {
    ///             Button("View Settings") {
    ///                 showSettings = true
    ///             }
    ///             .sheet(isPresented: $showSettings) {
    ///                 SettingsView()
    ///                     .presentationDetents(
    ///                         [.height(120), .medium, .large])
    ///                     .presentationBackgroundInteraction(
    ///                         .enabled(upThrough: .height(120)))
    ///             }
    ///         }
    ///     }
    ///
    /// - Parameters:
    ///   - interaction: A specification of how people can interact with the
    ///     view behind a presentation.
    nonisolated public func presentationBackgroundInteraction(
        _ interaction: PresentationBackgroundInteraction
    ) -> some View {
        #if os(iOS) || os(visionOS)
        presentationBackgroundInteraction(interaction, for: .sheet)
        #else
        self
        #endif
    }

    /// Specifies how to adapt a presentation to compact size classes.
    ///
    /// Some presentations adapt their appearance depending on the context. For
    /// example, a sheet presentation over a vertically-compact view uses a
    /// full-screen-cover appearance by default. Use this modifier to indicate
    /// a custom adaptation preference. For example, the following code
    /// uses a presentation adaptation value of ``PresentationAdaptation/none``
    /// to request that the system not adapt the sheet in compact size classes:
    ///
    ///     struct ContentView: View {
    ///         @State private var showSettings = false
    ///
    ///         var body: some View {
    ///             Button("View Settings") {
    ///                 showSettings = true
    ///             }
    ///             .sheet(isPresented: $showSettings) {
    ///                 SettingsView()
    ///                     .presentationDetents([.medium, .large])
    ///                     .presentationCompactAdaptation(.none)
    ///             }
    ///         }
    ///     }
    ///
    /// If you want to specify different adaptations for each dimension,
    /// use the ``View/presentationCompactAdaptation(horizontal:vertical:)``
    /// method instead.
    ///
    /// - Parameter adaptation: The adaptation to use in either a horizontally
    ///   or vertically compact size class.
    nonisolated public func presentationCompactAdaptation(
        _ adaptation: PresentationAdaptation
    ) -> some View {
        #if os(iOS) || os(visionOS)
        transformPreference(PresentationOptionsPreferenceKey.self) {
            $0.horizontalAdaptation = adaptation
            $0.verticalAdaptation = adaptation
        }
        #else
        self
        #endif
    }

    /// Specifies how to adapt a presentation to horizontally and vertically
    /// compact size classes.
    ///
    /// Some presentations adapt their appearance depending on the context. For
    /// example, a popover presentation over a horizontally-compact view uses a
    /// sheet appearance by default. Use this modifier to indicate a custom
    /// adaptation preference.
    ///
    ///     struct ContentView: View {
    ///         @State private var showInfo = false
    ///
    ///         var body: some View {
    ///             Button("View Info") {
    ///                 showInfo = true
    ///             }
    ///             .popover(isPresented: $showInfo) {
    ///                 InfoView()
    ///                     .presentationCompactAdaptation(
    ///                         horizontal: .popover,
    ///                         vertical: .sheet)
    ///             }
    ///         }
    ///     }
    ///
    /// If you want to specify the same adaptation for both dimensions,
    /// use the ``View/presentationCompactAdaptation(_:)`` method instead.
    ///
    /// - Parameters:
    ///   - horizontalAdaptation: The adaptation to use in a horizontally
    ///     compact size class.
    ///   - verticalAdaptation: The adaptation to use in a vertically compact
    ///     size class. In a size class that is both horizontally and vertically
    ///     compact, OpenSwiftUI uses the `verticalAdaptation` value.
    nonisolated public func presentationCompactAdaptation(
        horizontal horizontalAdaptation: PresentationAdaptation,
        vertical verticalAdaptation: PresentationAdaptation
    ) -> some View {
        #if os(iOS) || os(visionOS)
        transformPreference(PresentationOptionsPreferenceKey.self) {
            $0.horizontalAdaptation = horizontalAdaptation
            $0.verticalAdaptation = verticalAdaptation
        }
        #else
        self
        #endif
    }

    /// Requests that the presentation have a specific corner radius.
    ///
    /// Use this modifier to change the corner radius of a presentation.
    ///
    ///     struct ContentView: View {
    ///         @State private var showSettings = false
    ///
    ///         var body: some View {
    ///             Button("View Settings") {
    ///                 showSettings = true
    ///             }
    ///             .sheet(isPresented: $showSettings) {
    ///                 SettingsView()
    ///                     .presentationDetents([.medium, .large])
    ///                     .presentationCornerRadius(21)
    ///             }
    ///         }
    ///     }
    ///
    /// - Parameter cornerRadius: The corner radius, or `nil` to use the system
    ///   default.
    ///
    /// - Note: Configuring a corner radius is not supported on watchOS, tvOS,
    /// or macOS.
    nonisolated public func presentationCornerRadius(_ cornerRadius: CGFloat?) -> some View {
        #if os(iOS) || os(visionOS)
        transformPreference(PresentationOptionsPreferenceKey.self) {
            $0.cornerRadius = cornerRadius
        }
        #else
        self
        #endif
    }

    /// Configures the behavior of swipe gestures on a presentation.
    ///
    /// By default, when a person swipes up on a scroll view in a resizable
    /// presentation, the presentation grows to the next detent. A scroll view
    /// embedded in the presentation only scrolls after the presentation
    /// reaches its largest size. Use this modifier to control which action
    /// takes precedence.
    ///
    /// For example, you can request that swipe gestures scroll content first,
    /// resizing the sheet only after hitting the end of the scroll view, by
    /// passing the ``PresentationContentInteraction/scrolls`` value to this
    /// modifier:
    ///
    ///     struct ContentView: View {
    ///         @State private var showSettings = false
    ///
    ///         var body: some View {
    ///             Button("View Settings") {
    ///                 showSettings = true
    ///             }
    ///             .sheet(isPresented: $showSettings) {
    ///                 SettingsView()
    ///                     .presentationDetents([.medium, .large])
    ///                     .presentationContentInteraction(.scrolls)
    ///             }
    ///         }
    ///     }
    ///
    /// People can always resize your presentation using the drag indicator.
    ///
    /// - Parameter behavior: The requested behavior.
    nonisolated public func presentationContentInteraction(
        _ behavior: PresentationContentInteraction
    ) -> some View {
        #if os(iOS) || os(visionOS)
        transformPreference(PresentationOptionsPreferenceKey.self) {
            $0.swipeUpBehavior = behavior
        }
        #else
        self
        #endif
    }
}

@available(OpenSwiftUI_v5_0, *)
extension View {
    @_spi(Private)
    nonisolated public func presentationDragIndicator(
        _ visibility: Visibility,
        offset: CGFloat?
    ) -> some View {
        #if os(iOS) || os(visionOS)
        transformPreference(PresentationOptionsPreferenceKey.self) {
            $0.dragIndicatorVisibility = visibility
            $0.dragIndicatorOffset = offset
        }
        #else
        self
        #endif
    }
}

@_spi(Private)
@available(OpenSwiftUI_v6_0, *)
extension View {
    nonisolated public func presentationBackgroundInteraction(
        _ interaction: PresentationBackgroundInteraction,
        for presentation: PresentationKind
    ) -> some View {
        #if os(iOS)
        transformPreference(PresentationOptionsPreferenceKey.self) {
            switch interaction.kind {
            case .automatic, .disabled:
                $0.dimmingBehavior = .always
            case .enabled(upThrough: nil):
                $0.dimmingBehavior = .backgroundInteractionEnabled
            case let .enabled(upThrough: detent?):
                $0.dimmingBehavior = .undimmedUpThrough(detent.uiSheetDetentId)
            }
            if presentation == .popover {
                switch interaction.kind {
                case .automatic, .disabled:
                    $0.passthroughBehavior = .disabled
                case .enabled:
                    $0.passthroughBehavior = .enabled
                }
            }
        }
        #elseif os(visionOS)
        transformPreference(PresentationOptionsPreferenceKey.self) {
            // TODO: visionOS UISheetPresentationController SPI
            _openSwiftUIUnimplementedWarning()
            $0.dimmingBehavior = .always
            if presentation == .popover {
                switch interaction.kind {
                case .automatic, .disabled:
                    $0.passthroughBehavior = .disabled
                case .enabled:
                    $0.passthroughBehavior = .enabled
                }
            }
        }
        #else
        self
        #endif
    }
}

@_spi(ForFitnessOnly)
@available(OpenSwiftUI_v6_0, *)
extension View {
    nonisolated public func popoverAutomaticDismissalEnabled(_ enabled: Bool = true) -> some View {
        self
    }
}

// MARK: - PresentationDetent

/// A type that represents a height where a sheet naturally rests.
@available(OpenSwiftUI_v4_0, *)
public struct PresentationDetent: Hashable, Sendable {
    var id: Identifier

    /// The system detent for a sheet that's approximately half the height of
    /// the screen, and is inactive in compact height.
    public static let medium = PresentationDetent(id: .medium)

    /// The system detent for a sheet at full height.
    public static let large = PresentationDetent(id: .large)

    /// A custom detent with the specified fractional height.
    public static func fraction(_ fraction: CGFloat) -> PresentationDetent {
        PresentationDetent(id: .fraction(fraction))
    }

    /// A custom detent with the specified height.
    public static func height(_ height: CGFloat) -> PresentationDetent {
        PresentationDetent(id: .height(height))
    }

    /// A custom detent with a calculated height.
    public static func custom<D>(_ type: D.Type) -> PresentationDetent where D: CustomPresentationDetent {
        PresentationDetent(id: .custom(CustomPresentationDetentWrapper(base: type)))
    }

    #if os(iOS)
    var uiSheetDetentId: UISheetPresentationController.Detent.Identifier {
        switch id {
        case let .fraction(fraction):
            .init("Fraction:\(fraction)")
        case let .height(height):
            .init("Height:\(height)")
        case let .custom(wrapper):
            .init("Custom:\(_typeName(wrapper.base, qualified: false))")
        case .medium:
            .medium
        case .large, .unknown:
            .large
        }
    }

    @MainActor
    var uiSheetDetent: UISheetPresentationController.Detent {
        switch id {
        case let .fraction(fraction):
            .custom(identifier: uiSheetDetentId) { context in
                context.maximumDetentValue * fraction
            }
        case let .height(height):
            .custom(identifier: uiSheetDetentId) { _ in
                height
            }
        case let .custom(wrapper):
            .custom(identifier: uiSheetDetentId) { context in
                wrapper.base.height(in: Context(base: context)) ?? 0
            }
        case .medium:
            .medium()
        case .large, .unknown:
            .large()
        }
    }
    #endif

    /// Information that you use to calculate the presentation's height.
    @dynamicMemberLookup
    public struct Context {
        #if os(iOS)
        var base: any UISheetPresentationControllerDetentResolutionContext
        #endif

        /// The height that the presentation appears in.
        public var maxDetentValue: CGFloat {
            #if os(iOS)
            base.maximumDetentValue
            #else
            0
            #endif
        }

        /// Returns the value specified by the keyPath from the environment.
        ///
        /// This uses the environment from where the sheet is shown, not the
        /// environment where the presentation modifier is applied.
        public subscript<T>(dynamicMember keyPath: KeyPath<EnvironmentValues, T>) -> T {
            #if os(iOS)
            let traitCollection = base.containerTraitCollection
            return traitCollection.resolvedEnvironment(base: EnvironmentValues())[keyPath: keyPath]
            #else
            EnvironmentValues()[keyPath: keyPath]
            #endif
        }
    }

    struct CustomPresentationDetentWrapper: Hashable, @unchecked Sendable {
        var base: any CustomPresentationDetent.Type

        static func == (lhs: CustomPresentationDetentWrapper, rhs: CustomPresentationDetentWrapper) -> Bool {
            lhs.base == rhs.base
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(ObjectIdentifier(base))
        }
    }

    enum Identifier: Hashable, Sendable {
        case medium
        case large
        case fraction(CGFloat)
        case height(CGFloat)
        case custom(CustomPresentationDetentWrapper)
        case unknown
    }
}

@available(*, unavailable)
extension PresentationDetent.Context: Sendable {}

// MARK: - PresentationAdaptation

/// Strategies for adapting a presentation to a different size class.
///
/// Use values of this type with the ``View/presentationCompactAdaptation(_:)``
/// and ``View/presentationCompactAdaptation(horizontal:vertical:)`` modifiers.
@available(OpenSwiftUI_v4_4, *)
public struct PresentationAdaptation: Sendable {
    enum Kind: Hashable, Sendable {
        case automatic
        case none
        case popover
        case sheet
        case fullScreenCover
        case fullScreenBlur
    }

    var kind: Kind

    /// Use the default presentation adaptation.
    public static var automatic: PresentationAdaptation {
        PresentationAdaptation(kind: .automatic)
    }

    /// Don't adapt for the size class, if possible.
    public static var none: PresentationAdaptation {
        PresentationAdaptation(kind: .none)
    }

    /// Prefer a popover appearance when adapting for size classes.
    public static var popover: PresentationAdaptation {
        PresentationAdaptation(kind: .popover)
    }

    /// Prefer a sheet appearance when adapting for size classes.
    public static var sheet: PresentationAdaptation {
        PresentationAdaptation(kind: .sheet)
    }

    /// Prefer a full-screen-cover appearance when adapting for size classes.
    public static var fullScreenCover: PresentationAdaptation {
        PresentationAdaptation(kind: .fullScreenCover)
    }

    @_spi(Private)
    @available(OpenSwiftUI_v6_0, *)
    public static var blurOverFullScreen: PresentationAdaptation {
        PresentationAdaptation(kind: .fullScreenBlur)
    }
}

// MARK: - PresentationPassthroughBehavior

@_spi(Private)
@available(OpenSwiftUI_v6_0, *)
public struct PresentationPassthroughBehavior: Equatable, Sendable {
    enum Kind: Hashable, Sendable {
        case automatic
        case disabled
        case enabled
    }

    var kind: Kind

    public static var automatic: PresentationPassthroughBehavior {
        PresentationPassthroughBehavior(kind: .automatic)
    }

    public static var enabled: PresentationPassthroughBehavior {
        PresentationPassthroughBehavior(kind: .enabled)
    }

    public static var disabled: PresentationPassthroughBehavior {
        PresentationPassthroughBehavior(kind: .disabled)
    }
}

// MARK: - PresentationContentInteraction

/// A behavior that you can use to influence how a presentation responds to
/// swipe gestures.
///
/// Use values of this type with the
/// ``View/presentationContentInteraction(_:)`` modifier.
@available(OpenSwiftUI_v4_4, *)
public struct PresentationContentInteraction: Equatable, Sendable {
    enum Kind: Hashable, Sendable {
        case automatic
        case resize
        case scroll
    }

    var kind: Kind

    /// The default swipe behavior for the presentation.
    public static var automatic: PresentationContentInteraction {
        PresentationContentInteraction(kind: .automatic)
    }

    /// A behavior that prioritizes resizing a presentation when swiping, rather
    /// than scrolling the content of the presentation.
    public static var resizes: PresentationContentInteraction {
        PresentationContentInteraction(kind: .resize)
    }

    /// A behavior that prioritizes scrolling the content of a presentation when
    /// swiping, rather than resizing the presentation.
    public static var scrolls: PresentationContentInteraction {
        PresentationContentInteraction(kind: .scroll)
    }
}

// MARK: - PresentationBackgroundInteraction

/// The kinds of interaction available to views behind a presentation.
///
/// Use values of this type with the
/// ``View/presentationBackgroundInteraction(_:)`` modifier.
@available(OpenSwiftUI_v4_4, *)
public struct PresentationBackgroundInteraction: Sendable {
    enum Kind: Sendable {
        case enabled(upThrough: PresentationDetent?)
        case automatic
        case disabled
    }

    var kind: Kind

    /// The default background interaction for the presentation.
    public static var automatic: PresentationBackgroundInteraction {
        PresentationBackgroundInteraction(kind: .automatic)
    }

    /// People can interact with the view behind a presentation.
    public static var enabled: PresentationBackgroundInteraction {
        PresentationBackgroundInteraction(kind: .enabled(upThrough: nil))
    }

    /// People can interact with the view behind a presentation up through a
    /// specified detent.
    ///
    /// At detents larger than the one you specify, OpenSwiftUI disables
    /// interaction.
    ///
    /// - Parameter detent: The largest detent at which people can interact with
    ///   the view behind the presentation.
    public static func enabled(upThrough detent: PresentationDetent) -> PresentationBackgroundInteraction {
        PresentationBackgroundInteraction(kind: .enabled(upThrough: detent))
    }

    /// People can't interact with the view behind a presentation.
    public static var disabled: PresentationBackgroundInteraction {
        PresentationBackgroundInteraction(kind: .disabled)
    }
}

// MARK: - CustomPresentationDetent

/// The definition of a custom detent with a calculated height.
///
/// You can create and use a custom detent with built-in detents.
///
///     extension PresentationDetent {
///         static let bar = Self.custom(BarDetent.self)
///         static let small = Self.height(100)
///         static let extraLarge = Self.fraction(0.75)
///     }
///
///     private struct BarDetent: CustomPresentationDetent {
///         static func height(in context: Context) -> CGFloat? {
///             max(44, context.maxDetentValue * 0.1)
///         }
///     }
///
///     struct ContentView: View {
///         @State private var showSettings = false
///         @State private var selectedDetent = PresentationDetent.bar
///
///         var body: some View {
///             Button("View Settings") {
///                 showSettings = true
///             }
///             .sheet(isPresented: $showSettings) {
///                 SettingsView(selectedDetent: $selectedDetent)
///                     .presentationDetents(
///                         [.bar, .small, .medium, .large, .extraLarge],
///                         selection: $selectedDetent)
///             }
///         }
///     }
@available(OpenSwiftUI_v4_0, *)
public protocol CustomPresentationDetent {
    /// Calculates and returns a height based on the context.
    ///
    /// - Parameter context: Information that can help to determine the
    ///   height of the detent.
    ///
    /// - Returns: The height of the detent, or `nil` if the detent should be
    ///   inactive based on the `contenxt` input.
    static func height(in context: Self.Context) -> CGFloat?
}

@available(OpenSwiftUI_v4_0, *)
extension CustomPresentationDetent {
    /// Information that you can use to calculate the height of a custom detent.
    public typealias Context = PresentationDetent.Context
}

// MARK: - PresentationOptionsPreference

struct PresentationOptionsPreference: CustomStringConvertible {
    var detents: Set<PresentationDetent> = []
    var selection: Binding<PresentationDetent>? = nil
    var horizontalAdaptation: PresentationAdaptation? = nil
    var verticalAdaptation: PresentationAdaptation? = nil
    var dimmingBehavior: PresentationDimmingBehavior? = nil
    var passthroughBehavior: PresentationPassthroughBehavior? = nil
    var swipeUpBehavior: PresentationContentInteraction = .automatic
    var dragIndicatorVisibility: Visibility = .automatic
    var cornerRadius: CGFloat? = nil
    var dragIndicatorOffset: CGFloat? = nil
    // TODO: PresentationSizing
    // var sizing: (any PresentationSizing)? = nil
    #if os(macOS)
    // TODO: PresentationAppQuitBehavior
    // var appQuitBehavior: PresentationAppQuitBehavior? = nil
    // var defaultAppQuitBehavior: PresentationAppQuitBehavior.Behavior? = nil
    #endif
    var useFormSheetSPISizing: Bool = false

    mutating func merge(_ other: PresentationOptionsPreference) {
        detents = other.detents.isEmpty ? detents : other.detents
        selection = other.selection ?? selection
        dimmingBehavior = other.dimmingBehavior ?? dimmingBehavior
        horizontalAdaptation = other.horizontalAdaptation ?? horizontalAdaptation
        verticalAdaptation = other.verticalAdaptation ?? verticalAdaptation
        passthroughBehavior = other.passthroughBehavior == .automatic ? passthroughBehavior : other.passthroughBehavior
        swipeUpBehavior = other.swipeUpBehavior == .automatic ? swipeUpBehavior : other.swipeUpBehavior
        dragIndicatorVisibility = other.dragIndicatorVisibility == .automatic ? dragIndicatorVisibility : other.dragIndicatorVisibility
        cornerRadius = other.cornerRadius ?? cornerRadius
        dragIndicatorOffset = other.dragIndicatorOffset ?? dragIndicatorOffset
        // TODO: sizing = other.sizing ?? sizing
        useFormSheetSPISizing = useFormSheetSPISizing || other.useFormSheetSPISizing
        // TODO: macOS appQuitBehavior & defaultAppQuitBehavior merge
    }

    var description: String {
        """

        <PresentationOptionsPreference>
            detents: \(Array(detents))
            selection: \(String(describing: selection))
            horizontalAdaptation: \(String(describing: horizontalAdaptation?.kind))
            verticalAdaptation: \(String(describing: verticalAdaptation))
            dimming: \(String(describing: dimmingBehavior))
        """
    }
}

// MARK: - PresentationDimmingBehavior

enum PresentationDimmingBehavior: Equatable {
    #if os(iOS)
    case undimmedUpThrough(UISheetPresentationController.Detent.Identifier)
    case always
    case backgroundInteractionEnabled
    #else
    case always
    #endif
}

// MARK: - PresentationOptionsPreferenceKey

struct PresentationOptionsPreferenceKey: HostPreferenceKey {
    static let defaultValue = PresentationOptionsPreference()

    static func reduce(
        value: inout PresentationOptionsPreference,
        nextValue: () -> PresentationOptionsPreference
    ) {
        value.merge(nextValue())
    }
}

// MARK: - PresentationOptionsPreference + Sheet Configuration Diff

#if os(iOS)
extension PresentationDetent.Identifier: CustomStringConvertible {
    var description: String {
        switch self {
        case .medium: "Medium"
        case .large: "Large"
        case let .fraction(fraction): "Fraction \(fraction)"
        case let .height(height): "Height \(height)"
        case .custom: "Custom CustomPresentationDetentWrapper"
        case .unknown: "Unknown"
        }
    }
}

extension PresentationAdaptation.Kind: CustomStringConvertible {
    var description: String {
        switch self {
        case .automatic: "Automatic"
        case .none: "None"
        case .popover: "Popover"
        case .sheet: "Sheet"
        case .fullScreenCover: "Full-screen Cover"
        case .fullScreenBlur: "Full-screen Blur"
        }
    }
}

extension PresentationOptionsPreference {
    func sheetConfigurationChanged(from other: PresentationOptionsPreference?) -> Bool {
        guard let other else {
            return true
        }
        return horizontalAdaptation?.kind != other.horizontalAdaptation?.kind
            || verticalAdaptation?.kind != other.verticalAdaptation?.kind
            || dimmingBehavior != other.dimmingBehavior
            || cornerRadius != other.cornerRadius
            || dragIndicatorOffset != other.dragIndicatorOffset
            || (swipeUpBehavior == .scrolls) != (other.swipeUpBehavior == .scrolls)
            || dragIndicatorVisibility.isVisible(automatic: detents.count > 1)
                != other.dragIndicatorVisibility.isVisible(automatic: other.detents.count > 1)
            || detents != other.detents
    }

    func differenceMessage(from other: PresentationOptionsPreference) -> String {
        var currentMessage = "-- Most Recent Preferences --\n"
        var previousMessage = "-- Previous Preferences --\n"

        func appendDifference(_ label: String, current: String, previous: String) {
            currentMessage.append(label)
            currentMessage.append(current)
            currentMessage.append("\n")
            previousMessage.append(label)
            previousMessage.append(previous)
            previousMessage.append("\n")
        }

        if detents != other.detents {
            appendDifference(
                "presentationsDetents: ",
                current: detents.map(\.id.description).joined(separator: ", "),
                previous: other.detents.map(\.id.description).joined(separator: ", ")
            )
        }
        if horizontalAdaptation?.kind != other.horizontalAdaptation?.kind {
            appendDifference(
                "presentationCompactAdaptation, horizontal: ",
                current: (horizontalAdaptation?.kind ?? .automatic).description,
                previous: (other.horizontalAdaptation?.kind ?? .automatic).description
            )
        }
        if verticalAdaptation?.kind != other.verticalAdaptation?.kind {
            appendDifference(
                "presentationCompactAdaptation, vertical: ",
                current: (verticalAdaptation?.kind ?? .automatic).description,
                previous: (other.verticalAdaptation?.kind ?? .automatic).description
            )
        }
        if dimmingBehavior != other.dimmingBehavior {
            func describe(_ behavior: PresentationDimmingBehavior?) -> String {
                switch behavior {
                case nil, .always: "Disabled"
                case .backgroundInteractionEnabled: "Enabled"
                case .undimmedUpThrough: "Partially Enabled"
                }
            }
            appendDifference(
                "presentationBackgroundInteraction: ",
                current: describe(dimmingBehavior),
                previous: describe(other.dimmingBehavior)
            )
        }
        if cornerRadius != other.cornerRadius {
            appendDifference(
                "presentationCornerRadius: ",
                current: cornerRadius.map(\.description) ?? "Default",
                previous: other.cornerRadius.map(\.description) ?? "Default"
            )
        }
        if (swipeUpBehavior == .scrolls) != (other.swipeUpBehavior == .scrolls) {
            appendDifference(
                "presentationContentInteraction: ",
                current: swipeUpBehavior == .resizes ? "Resizes" : "Scrolls",
                previous: other.swipeUpBehavior == .resizes ? "Resizes" : "Scrolls"
            )
        }
        if dragIndicatorVisibility.isVisible(automatic: detents.count > 1)
            != other.dragIndicatorVisibility.isVisible(automatic: other.detents.count > 1) {
            appendDifference(
                "presentationDragIndicator: ",
                current: dragIndicatorVisibility.isVisible(automatic: detents.count > 1) ? "Visible" : "Hidden",
                previous: other.dragIndicatorVisibility.isVisible(automatic: other.detents.count > 1) ? "Visible" : "Hidden"
            )
        }

        return "\(currentMessage)\n\n\(previousMessage)\n\n"
    }
}
#endif

// MARK: - EnvironmentValues + popoverAutomaticallyDismissesWhenScrolledOutOfView

#if OPENSWIFTUI_XCFRAMEWORK_BUILD
extension EnvironmentValues {
    var popoverAutomaticallyDismissesWhenScrolledOutOfView: Bool? {
        get { self[__Key_popoverAutomaticallyDismissesWhenScrolledOutOfView.self] }
        set { self[__Key_popoverAutomaticallyDismissesWhenScrolledOutOfView.self] = newValue }
    }

    private struct __Key_popoverAutomaticallyDismissesWhenScrolledOutOfView: EnvironmentKey {
        static var defaultValue: Bool? { nil }
    }
}
#else
extension EnvironmentValues {
    @Entry var popoverAutomaticallyDismissesWhenScrolledOutOfView: Bool?
}
#endif
