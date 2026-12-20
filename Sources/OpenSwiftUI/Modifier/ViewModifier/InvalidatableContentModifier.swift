//
//  InvalidatableContentModifier.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - View + invalidatableContent

@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Mark the receiver as their content might be invalidated.
    ///
    /// Use this modifier to annotate views that display values that are derived
    /// from the current state of your data and might be invalidated in
    /// response of, for example, user interaction.
    ///
    /// The view will change its appearance when ``RedactionReasons/invalidated``
    /// is present in the environment.
    ///
    /// In an interactive widget a view is invalidated from the moment the user
    /// interacts with a control on the widget to the moment when a new timeline
    /// update has been presented.
    ///
    /// - Parameters:
    ///   - invalidatable: Whether the receiver content might be invalidated.
    nonisolated public func invalidatableContent(_ invalidatable: Bool = true) -> some View {
        modifier(InvalidatableContentModifier())
    }
}

// MARK: - InvalidatableContentModifier

struct InvalidatableContentModifier: _ArchivableViewModifier {
    @Environment(\.redactionReasons) var redactionReasons

    static let pulsingAnimation = Animation
        .timingCurve(0.33, 0, 0.67, 1, duration: 0.4)
        .repeatForever(autoreverses: true)
        .delay(0.3)

    func body(content: Content) -> some View {
        if redactionReasons.contains(.invalidated) {
            content.appearanceAnimation(
                animation: Self.pulsingAnimation,
                strategy: isLinkedOnOrAfter(.v6_4) ? .animationValue : .withAnimation
            ) { view, isActive in
                view.opacity(isActive ? 0.1 : 1.0)
            }
        } else {
            content
        }
    }
}

extension InvalidatableContentModifier {
    func encode(to encoder: any Encoder) throws {}

    init(from decoder: any Decoder) throws {}
}
