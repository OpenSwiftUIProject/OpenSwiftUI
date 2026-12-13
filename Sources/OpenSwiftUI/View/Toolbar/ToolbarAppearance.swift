//
//  ToolbarAppearance.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: F9FA07C36CE4522121137F5CA701C8A5 (SwiftUI)

public import OpenSwiftUICore

// MARK: - ToolbarBackgroundVisibility

package struct ToolbarBackgroundVisibility: Equatable {
    enum Role: Hashable {
        case automatic
        case visible
        case visibleOnScroll
        case hidden
    }

    var role: Role

    init(role: Role) {
        self.role = role
    }

    package static var automatic: ToolbarBackgroundVisibility {
        ToolbarBackgroundVisibility(role: .automatic)
    }

    package static var visible: ToolbarBackgroundVisibility {
        ToolbarBackgroundVisibility(role: .visible)
    }

    package static var visibleOnScroll: ToolbarBackgroundVisibility {
        ToolbarBackgroundVisibility(role: .visibleOnScroll)
    }

    package static var hidden: ToolbarBackgroundVisibility {
        ToolbarBackgroundVisibility(role: .hidden)
    }

    package init(_ visibility: Visibility) {
        switch visibility {
        case .automatic:
            self.role = .automatic
        case .visible:
            self.role = .visible
        case .hidden:
            self.role = .hidden
        }
    }
}

// MARK: - Environment & FocusedValues

#if os(iOS) || os(visionOS)
extension EnvironmentValues {
    private struct AllowsToolbarConversionKey: EnvironmentKey {
        static let defaultValue = true
    }

    package var allowsNavigationBarToToolbarConversion: Bool {
        get { self[AllowsToolbarConversionKey.self] }
        set { self[AllowsToolbarConversionKey.self] = newValue }
    }
}
#endif

extension FocusedValues {
    fileprivate struct __Key_toolbarVisibility: FocusedValueKey {
        typealias Value = Visibility
    }

    package var toolbarVisibility: Visibility? {
        get { self[__Key_toolbarVisibility.self] }
        set { self[__Key_toolbarVisibility.self] = newValue }
    }
}

