//
//  PresentationMode.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: C74B7EF39067F16772FD9AD5DD735219 (SwiftUI)

@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - PresentationMode

/// An indication whether a view is currently presented by another view.
@available(OpenSwiftUI_v1_0, *)
@available(iOS, deprecated: 100000.0, message: "Use EnvironmentValues.isPresented or EnvironmentValues.dismiss")
@available(macOS, deprecated: 100000.0, message: "Use EnvironmentValues.isPresented or EnvironmentValues.dismiss")
@available(tvOS, deprecated: 100000.0, message: "Use EnvironmentValues.isPresented or EnvironmentValues.dismiss")
@available(watchOS, deprecated: 100000.0, message: "Use EnvironmentValues.isPresented or EnvironmentValues.dismiss")
@available(visionOS, deprecated: 100000.0, message: "Use EnvironmentValues.isPresented or EnvironmentValues.dismiss")
public struct PresentationMode {
    /// Indicates whether a view is currently presented.
    public private(set) var isPresented: Bool

    init(isPresented: Bool) {
        self.isPresented = isPresented
    }

    /// Dismisses the view if it is currently presented.
    ///
    /// If `isPresented` is false, `dismiss()` is a no-op.
    public mutating func dismiss() {
        isPresented = false
    }

    struct FromIsPresented: Projection {
        func get(base: Bool) -> PresentationMode {
            PresentationMode(isPresented: base)
        }

        func set(base: inout Bool, newValue: PresentationMode) {
            base = newValue.isPresented
        }
    }

    struct FromItem<Item>: Projection where Item: Identifiable {
        func get(base: Item?) -> PresentationMode {
            PresentationMode(isPresented: base != nil)
        }

        func set(base: inout Item?, newValue: PresentationMode) {
            if !newValue.isPresented {
                base = nil
            }
        }
    }
}

@available(*, unavailable)
extension PresentationMode: Sendable {}

// MARK: - PresentationModeKey

private struct PresentationModeKey: EnvironmentKey {
    static let defaultValue: Binding<PresentationMode> = .constant(PresentationMode(isPresented: false))
}

// MARK: - EnvironmentValues + presentationMode

extension EnvironmentValues {
    /// A binding to the current presentation mode of the view associated with
    /// this environment.
    @available(OpenSwiftUI_v1_0, *)
    @available(iOS, deprecated: 100000.0, message: "Use isPresented or dismiss")
    @available(macOS, deprecated: 100000.0, message: "Use isPresented or dismiss")
    @available(tvOS, deprecated: 100000.0, message: "Use isPresented or dismiss")
    @available(watchOS, deprecated: 100000.0, message: "Use isPresented or dismiss")
    @available(visionOS, deprecated: 100000.0, message: "Use isPresented or dismiss")
    public internal(set) var presentationMode: Binding<PresentationMode> {
        get { self[PresentationModeKey.self] }
        set { self[PresentationModeKey.self] = newValue }
    }
}

// MARK: - View + presentationMode

extension View {
    func presentationMode(isPresented: Binding<Bool>) -> some View {
        environment(
            \.presentationMode,
            isPresented.projecting(PresentationMode.FromIsPresented())
        )
    }

    func presentationMode<Item>(item: Binding<Item?>) -> some View where Item: Identifiable {
        environment(
            \.presentationMode,
            item.projecting(PresentationMode.FromItem())
        )
    }
}
