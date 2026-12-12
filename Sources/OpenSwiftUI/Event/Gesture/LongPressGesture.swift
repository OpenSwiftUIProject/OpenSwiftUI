//
//  LongPressGesture.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 95296CADE4B1B6231918FF94A8E7AAD1 (SwiftUI)

public import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - LongPressGesture

/// A gesture that succeeds when the user performs a long press.
///
/// To recognize a long-press gesture on a view, create and configure the
/// gesture, then add it to the view using the ``View/gesture(_:including:)``
/// modifier.
///
/// Add a long-press gesture to a ``Circle`` to animate its color from blue to
/// red, and then change it to green when the gesture ends:
///
///     struct LongPressGestureView: View {
///         @GestureState private var isDetectingLongPress = false
///         @State private var completedLongPress = false
///
///         var longPress: some Gesture {
///             LongPressGesture(minimumDuration: 3)
///                 .updating($isDetectingLongPress) { currentState, gestureState,
///                         transaction in
///                     gestureState = currentState
///                     transaction.animation = Animation.easeIn(duration: 2.0)
///                 }
///                 .onEnded { finished in
///                     self.completedLongPress = finished
///                 }
///         }
///
///         var body: some View {
///             Circle()
///                 .fill(self.isDetectingLongPress ?
///                     Color.red :
///                     (self.completedLongPress ? Color.green : Color.blue))
///                 .frame(width: 100, height: 100, alignment: .center)
///                 .gesture(longPress)
///         }
///     }
@available(OpenSwiftUI_v1_0, *)
@available(OpenSwiftUI_tvOS_v2_0, *)
public struct LongPressGesture: PrimitiveGesture, PubliclyPrimitiveGesture, Gesture {
    /// The minimum duration of the long press that must elapse before the
    /// gesture succeeds.
    public var minimumDuration: Double

    var _maximumDistance: CGFloat

    /// The maximum distance that the long press can move before the gesture
    /// fails.
    @available(tvOS, unavailable) // @_spi_available(tvOS, introduced: 18.0)
    public var maximumDistance: CGFloat {
        get { _maximumDistance }
        set { _maximumDistance = newValue }
    }

    /// Creates a long-press gesture with a minimum duration and a maximum
    /// distance that the interaction can move before the gesture fails.
    ///
    /// - Parameters:
    ///   - minimumDuration: The minimum duration of the long press that must
    ///     elapse before the gesture succeeds.
    ///   - maximumDistance: The maximum distance that the fingers or cursor
    ///     performing the long press can move before the gesture fails.
    @available(tvOS, unavailable)
    public init(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10) {
        self.minimumDuration = minimumDuration
        self._maximumDistance = maximumDistance
    }

    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    public init(minimumDuration: Double = 0.5) {
        self.minimumDuration = minimumDuration
        self._maximumDistance = 10
    }

    nonisolated public static func _makeGesture(
        gesture: _GraphValue<LongPressGesture>,
        inputs: _GestureInputs
    ) -> _GestureOutputs<LongPressGesture.Value> {
        makeGesture(gesture: gesture, inputs: inputs)
    }

    public typealias Value = Bool

    package var internalBody: some Gesture<Bool> {
        SingleLongPressGesture(
            base: EventListener<TappableEvent>().longPressPhase(),
            minimumDuration: minimumDuration,
            maximumDistance: _maximumDistance
        )
        .category(.longPress)
    }

    public typealias Body = Never
}

@available(*, unavailable)
extension LongPressGesture: Sendable {}

// MARK: - View + LongPressGesture

@available(OpenSwiftUI_v1_0, *)
@available(OpenSwiftUI_tvOS_v2_0, *)
extension View {
    /// Adds an action to perform when this view recognizes a long press
    /// gesture.
    ///
    /// - Parameters:
    ///     - minimumDuration: The minimum duration of the long press that must
    ///     elapse before the gesture succeeds.
    ///     - maximumDistance: The maximum distance that the fingers or cursor
    ///     performing the long press can move before the gesture fails.
    ///     - action: The action to perform when a long press is recognized.
    ///     - onPressingChanged:  A closure to run when the pressing state of the
    ///     gesture changes, passing the current state as a parameter.
    @available(tvOS, unavailable)
    @_alwaysEmitIntoClient
    nonisolated public func onLongPressGesture(
        minimumDuration: Double = 0.5,
        maximumDistance: CGFloat = 10,
        perform action: @escaping () -> Void,
        onPressingChanged: ((Bool) -> Void)? = nil
    ) -> some View {
        onLongPressGesture(
            minimumDuration: minimumDuration,
            maximumDistance: maximumDistance,
            pressing: onPressingChanged,
            perform: action
        )
    }

    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    @_alwaysEmitIntoClient
    nonisolated public func onLongPressGesture(
        minimumDuration: Double = 0.5,
        perform action: @escaping () -> Void,
        onPressingChanged: ((Bool) -> Void)? = nil
    ) -> some View {
        onLongPressGesture(
            minimumDuration: minimumDuration,
            pressing: onPressingChanged,
            perform: action
        )
    }
}

@available(OpenSwiftUI_v1_0, *)
@available(OpenSwiftUI_tvOS_v2_0, *)
extension View {
    /// Adds an action to perform when this view recognizes a long press
    /// gesture.
    @available(iOS, deprecated: 100000.0, renamed: "onLongPressGesture(minimumDuration:maximumDuration:perform:onPressingChanged:)")
    @available(macOS, deprecated: 100000.0, renamed: "onLongPressGesture(minimumDuration:maximumDuration:perform:onPressingChanged:)")
    @available(tvOS, unavailable)
    @available(watchOS, deprecated: 100000.0, renamed: "onLongPressGesture(minimumDuration:maximumDuration:perform:onPressingChanged:)")
    @available(visionOS, deprecated: 100000.0, renamed: "onLongPressGesture(minimumDuration:maximumDuration:perform:onPressingChanged:)")
    @_disfavoredOverload
    nonisolated public func onLongPressGesture(
        minimumDuration: Double = 0.5,
        maximumDistance: CGFloat = 10,
        pressing: ((Bool) -> Void)? = nil,
        perform action: @escaping () -> Void
    ) -> some View {
        pressableGesture(
            LongPressGesture(
                minimumDuration: minimumDuration,
                maximumDistance: maximumDistance
            ),
            action: action,
            pressingAction: pressing
        )
    }

    @available(iOS, unavailable)
    @available(tvOS, deprecated: 100000.0, renamed: "onLongPressGesture(minimumDuration:perform:onPressingChanged:)")
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    @_disfavoredOverload
    nonisolated public func onLongPressGesture(
        minimumDuration: Double = 0.5,
        pressing: ((Bool) -> Void)? = nil,
        perform action: @escaping () -> Void
    ) -> some View {
        pressableGesture(
            LongPressGesture(minimumDuration: minimumDuration),
            action: action,
            pressingAction: pressing
        )
    }
}

extension View {
    nonisolated private func pressableGesture<G>(
        _ gesture: G,
        action: @escaping () -> Void,
        pressingAction: ((Bool) -> Void)?
    ) -> some View where G: Gesture, G.Value: PressableEventValue {
        StaticIf(GestureContainerFeature.self) {
            self.gesture(
                gesture.callbacks(pressing: nil, pressed: action),
                including: .all
            )
            .simultaneousGesture(
                PrimitiveButtonGesture(
                    pressingAction: pressingAction.map(ButtonPressingAction.simple),
                    pressedAction: { _ in }
                ),
                including: .all
            )
        } else: {
            self.gesture(
                gesture.callbacks(pressing: pressingAction, pressed: action),
                including: .all
            )
        }
    }
}

// MARK: - DelayedLongPressGesture

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
public struct DelayedLongPressGesture: PrimitiveGesture, PubliclyPrimitiveGesture, Gesture {
    public var minimumDuration: Double

    var _maximumDistance: CGFloat

    @available(tvOS, unavailable)
    public var maximumDistance: CGFloat {
        get { _maximumDistance }
        set { _maximumDistance = newValue }
    }

    @available(tvOS, unavailable)
    public init(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10) {
        self.minimumDuration = minimumDuration
        self._maximumDistance = maximumDistance
    }

    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    public init(minimumDuration: Double = 0.5) {
        self.minimumDuration = minimumDuration
        self._maximumDistance = 10
    }

    nonisolated public static func _makeGesture(
        gesture: _GraphValue<DelayedLongPressGesture>,
        inputs: _GestureInputs
    ) -> _GestureOutputs<DelayedLongPressGesture.Value> {
        makeGesture(gesture: gesture, inputs: inputs)
    }

    public typealias Value = Bool

    package var internalBody: some Gesture<Bool> {
        let duration = EventListener<TappableEvent>().duration(minimum: minimumDuration)
        let distance = DistanceGesture(maximumDistance: _maximumDistance).coordinateSpace(.global)
        return EventListener<TappableEvent>()
            .longPressPhase()
            .ended(by: duration)
            .enabled(by: duration)
            .gated(by: distance)
            .eventFilter(forType: MouseEvent.self) { event in
                event.button == .primary
            }
            .dependency(.pausedUntilFailed)
    }

    public typealias Body = Never
}

@_spi(Private)
@available(*, unavailable)
extension DelayedLongPressGesture: Sendable {}

// MARK: - View + DelayedLongPressGesture

@_spi(Private)
@available(OpenSwiftUI_v4_0, *)
extension View {
    @available(tvOS, unavailable)
    nonisolated public func onDelayedLongPressGesture(
        minimumDuration: Double = 0.5,
        maximumDistance: CGFloat = 10,
        perform action: @escaping () -> Void,
        onPressingChanged: ((Bool) -> Void)? = nil
    ) -> some View {
        pressableGesture(
            DelayedLongPressGesture(
                minimumDuration: minimumDuration,
                maximumDistance: maximumDistance
            ),
            action: action,
            pressingAction: onPressingChanged
        )
    }

    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(watchOS, unavailable)
    @available(visionOS, unavailable)
    nonisolated public func onDelayedLongPressGesture(
        minimumDuration: Double = 0.5,
        perform action: @escaping () -> Void,
        onPressingChanged: ((Bool) -> Void)? = nil
    ) -> some View {
        pressableGesture(
            DelayedLongPressGesture(minimumDuration: minimumDuration),
            action: action,
            pressingAction: onPressingChanged
        )
    }
}

// MARK: - SingleLongPressGesture

struct SingleLongPressGesture<Value, Base>: Gesture where Base: Gesture, Base.Value == Value {
    let base: Base

    let minimumDuration: Double

    let maximumDistance: CGFloat

    var body: some Gesture<Value> {
        let duration = EventListener<TappableEvent>().duration(minimum: minimumDuration)
        let distance = DistanceGesture(maximumDistance: maximumDistance).coordinateSpace(.global)
        return EndedByWrapper(base: base, condition: duration)
            .gated(by: distance)
            .eventFilter(forType: MouseEvent.self) { event in
                event.button == .primary
            }
            .dependency(.pausedUntilFailed)
    }
}

// MARK: - EndedByWrapper

private struct EndedByWrapper<Base, Condition>: PrimitiveGesture where Base: Gesture, Condition: Gesture {
    var base: Base

    var condition: Condition

    typealias Value = Base.Value

    nonisolated static func _makeGesture(
        gesture: _GraphValue<EndedByWrapper<Base, Condition>>,
        inputs: _GestureInputs
    ) -> _GestureOutputs<Base.Value> {
        let child = _GraphValue(Child(
            wrapper: gesture.value,
            hasChangedCallbacks: inputs.options.contains(.hasChangedCallbacks)
        ))
        return Child.Value.makeDebuggableGesture(
            gesture: child,
            inputs: inputs
        )
    }

    struct Child: Rule {
        @Attribute var wrapper: EndedByWrapper<Base, Condition>
        var hasChangedCallbacks: Bool

        var value: some Gesture<Base.Value> {
            wrapper.base.ended(
                by: wrapper.condition,
                advanceImmediately: hasChangedCallbacks
            )
        }
    }
}

// MARK: - Gesture + longPressPhase

extension Gesture {
    func longPressPhase() -> ModifierGesture<MapGesture<Value, Bool>, Self> {
        mapPhase { phase in
            if case .active = phase {
                .ended(true)
            } else {
                phase.withValue(false)
            }
        }
    }
}

// MARK: - Bool + PressableEventValue

extension Bool: PressableEventValue {
    static func isPressing(_ phase: GesturePhase<Bool>) -> Bool {
        phase.unwrapped ?? false
    }
}
