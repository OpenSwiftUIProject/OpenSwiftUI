//
//  SpatialLongPressGesture.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

public import Foundation
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - SpatialLongPressGesture

@_spi(Private)
@available(OpenSwiftUI_v5_0, *)
@available(OpenSwiftUI_tvOS_v6_0, *)
public struct SpatialLongPressGesture: PrimitiveGesture, PubliclyPrimitiveGesture, Gesture {
    public struct Value: Equatable, Sendable {
        public var location: CGPoint

        public var isPressed: Bool
    }

    public var minimumDuration: Double

    public var maximumDistance: CGFloat

    public var coordinateSpace: CoordinateSpace

    public init(
        minimumDuration: Double = 0.5,
        maximumDistance: CGFloat = 10,
        coordinateSpace: some CoordinateSpaceProtocol = .local
    ) {
        self.minimumDuration = minimumDuration
        self.maximumDistance = maximumDistance
        self.coordinateSpace = coordinateSpace.coordinateSpace
    }

    package var internalBody: some Gesture<SpatialLongPressGesture.Value> {
        SingleLongPressGesture(
            base: EventListener<TappableSpatialEvent>().mapPhase { phase in
                if case let .active(event) = phase {
                    .ended(Value(location: event.location, isPressed: true))
                } else {
                    phase.map { event in
                        Value(location: event.location, isPressed: false)
                    }
                }
            },
            minimumDuration: minimumDuration,
            maximumDistance: maximumDistance
        )
        .coordinateSpace(coordinateSpace)
        .category(.longPress)
    }

    public typealias Body = Never
}

@_spi(Private)
@available(*, unavailable)
extension SpatialLongPressGesture: Sendable {}

// MARK: - View + SpatialLongPressGesture

@_spi(Private)
@available(OpenSwiftUI_v5_0, *)
@available(tvOS, unavailable)
extension View {
    nonisolated public func onLongPressGesture(
        minimumDuration: Double = 0.5,
        maximumDistance: CGFloat = 10,
        coordinateSpace: some CoordinateSpaceProtocol = .local,
        perform action: @escaping (CGPoint) -> Void,
        onPressingChanged: ((Bool) -> Void)? = nil
    ) -> some View {
        gesture(
            SpatialLongPressGesture(
                minimumDuration: minimumDuration,
                maximumDistance: maximumDistance,
                coordinateSpace: coordinateSpace
            )
            .callbacks(pressing: onPressingChanged, pressedWithLocation: { location in
                action(location ?? .zero)
            }),
            including: .all
        )
    }
}
