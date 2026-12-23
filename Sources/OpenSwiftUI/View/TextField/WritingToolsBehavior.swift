//
//  WritingToolsBehavior.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: BF2404ED2C43BC189E1140AEF46C9504 (SwiftUI)

public import OpenSwiftUICore

// MARK: - View + writingToolsBehavior

extension View {
    /// Specifies the Writing Tools behavior for text and text input in the
    /// environment.
    ///
    /// Use this view modifier to customize or disable the Writing Tools editing
    /// experience for ``Text`` (when selectable), ``TextField``, and
    /// ``TextEditor`` views.
    ///
    /// - Parameter behavior: The Writing Tools behavior for text and text input in the
    ///   environment.
    ///
    /// - Returns: A view preferring the specified Writing Tools behavior.
    @available(OpenSwiftUI_v6_0, *)
    @available(OpenSwiftUI_visionOS_v6_4, *)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @inlinable
    @MainActor @preconcurrency public func writingToolsBehavior(_ behavior: WritingToolsBehavior) -> some View {
        environment(\.writingToolsBehavior, behavior)
    }
}

// MARK: - WritingToolsBehavior

/// The Writing Tools editing experience for text and text input.
@available(OpenSwiftUI_v6_0, *)
@available(OpenSwiftUI_visionOS_v6_4, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct WritingToolsBehavior: Sendable, Hashable {
    enum Value: Hashable {
        case disabled
        case automatic
        case complete
        case limited
    }

    var value: Value

    /// An appropriate editing experience will be provided based on context,
    /// which may include disabling the writing tools.
    public static let automatic = WritingToolsBehavior(value: .automatic)

    /// The complete inline-editing experience is provided if possible.
    public static let complete = WritingToolsBehavior(value: .complete)

    /// The limited, overlay-panel experience is provided if possible.
    public static let limited = WritingToolsBehavior(value: .limited)

    /// The writing tools are disabled.
    public static let disabled = WritingToolsBehavior(value: .disabled)
}

// MARK: - EnvironmentValues + writingToolsBehavior

@available(OpenSwiftUI_v6_0, *)
@available(OpenSwiftUI_visionOS_v6_4, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension EnvironmentValues {
    #if OPENSWIFTUI_XCFRAMEWORK_BUILD
    @usableFromInline
    var writingToolsBehavior: WritingToolsBehavior? {
        get { self[__Key_writingToolsBehavior.self] }
        set { self[__Key_writingToolsBehavior.self] = newValue }
    }

    private struct __Key_writingToolsBehavior: EnvironmentKey {
        static var defaultValue: WritingToolsBehavior? { nil }
    }
    #else
    @usableFromInline
    @Entry var writingToolsBehavior: WritingToolsBehavior?
    #endif
}
