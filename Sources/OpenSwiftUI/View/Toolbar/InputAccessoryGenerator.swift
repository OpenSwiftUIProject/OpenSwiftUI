//
//  InputAccessoryGenerator.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 5C36F4A49E2E2562B910FE6399D2C51E? (SwiftUI)

#if os(iOS) || os(visionOS)
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import UIKit

// MARK: - InputAccessoryGenerator

class InputAccessoryGenerator {
    class RootUIView: UIView {
        override init(frame: CGRect) {
            super.init(frame: frame)
        }

        required init?(coder: NSCoder) {
            super.init(coder: coder)
        }
    }

    var barItems: [UIBarButtonItem] = []
    var root: RootUIView?

    func makeRootView() -> RootUIView {
        if let root {
            return root
        }
        let view = RootUIView(frame: .zero)
        view.translatesAutoresizingMaskIntoConstraints = false
        root = view
        updateHostIfNeeded()
        return view
    }

    private func updateHostIfNeeded() {
        // TODO: Host InputAccessoryBar inside InputAccessoryHost when keyboard toolbar support is implemented.
    }
}

// MARK: - EnvironmentValues + InputAccessoryKey

extension EnvironmentValues {
    private struct InputAccessoryKey: EnvironmentKey {
        static let defaultValue = WeakBox<InputAccessoryGenerator>(nil)
    }

    var inputAccessoryGenerator: WeakBox<InputAccessoryGenerator> {
        get { self[InputAccessoryKey.self] }
        set { self[InputAccessoryKey.self] = newValue }
    }
}
#endif
