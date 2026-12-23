//
//  WritingToolsAffordanceVisibility.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 71AE26654CDC5C9EB314D914252D88C3 (SwiftUI)

public import OpenSwiftUICore

// MARK: - View + writingToolsAffordanceVisibility

extension View {
    /// Specifies whether the system should show the Writing Tools affordance
    /// for text input views affected by the environment.
    ///
    /// Use this view modifier to disable the Writing Tools affordance
    /// for ``TextField`` views when running on macOS or Mac Catalyst.
    ///
    /// - Parameter visibility: Whether the affordance may be shown for text
    /// input views.
    ///
    /// - Returns: A view with the specified Writing Tools affordance visibility.
    @available(OpenSwiftUI_v6_4, *)
    @MainActor @preconcurrency public func writingToolsAffordanceVisibility(_ visibility: Visibility) -> some View {
        environment(\.writingToolsAffordanceVisibility, visibility)
    }
}

// MARK: - EnvironmentValues + writingToolsAffordanceVisibility

#if OPENSWIFTUI_XCFRAMEWORK_BUILD
extension EnvironmentValues {
    var writingToolsAffordanceVisibility: Visibility {
        get { self[__Key_writingToolsAffordanceVisibility.self] }
        set { self[__Key_writingToolsAffordanceVisibility.self] = newValue }
    }

    private struct __Key_writingToolsAffordanceVisibility: EnvironmentKey {
        static var defaultValue: Visibility { .automatic }
    }
}
#else
extension EnvironmentValues {
    @Entry var writingToolsAffordanceVisibility: Visibility = .automatic
}
#endif
