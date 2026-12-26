//
//  UIKitPasteControl.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#if os(iOS) || os(visionOS)

import OpenSwiftUICore
import UIKit

// MARK: - UIKitPasteControl

struct UIKitPasteControl: UIViewRepresentable {
    @Environment(\.effectiveLabelStyle)
    private var effectiveLabelStyle: EffectiveLabelStyle?

    @Environment(\.buttonBorderShape)
    private var buttonBorderShape: ButtonBorderShape

    @Environment(\.tintColor)
    private var tintColor: Color?

    @Environment(\.isEnabled)
    private var isEnabled: Bool

    let pasteHelper: PasteHelper

    private var displayMode: UIPasteControl.DisplayMode? {
        switch effectiveLabelStyle {
        case .titleAndIcon:
            .iconAndLabel
        case .titleOnly:
            .labelOnly
        case .iconOnly:
            .iconOnly
        default:
            nil
        }
    }

    private var cornerStyle: UIButton.Configuration.CornerStyle? {
        switch buttonBorderShape.guts {
        case .automatic, .roundedRectangleAutomatic:
            nil
        case .capsule, .circle:
            .capsule
        case .roundedRectangle:
            .dynamic
        }
    }

    func makeUIView(context: Context) -> UIPasteControl {
        let configuration = UIPasteControl.Configuration()
        if let displayMode {
            configuration.displayMode = displayMode
        }
        if let cornerStyle {
            configuration.cornerStyle = cornerStyle
        }
        if let cornerRadius = buttonBorderShape.cornerRadius {
            configuration.cornerRadius = cornerRadius
        }
        let pasteControl = UIPasteControl(configuration: configuration)
        pasteControl.target = context.coordinator
        pasteControl.setContentHuggingPriority(.defaultHigh, for: .horizontal)
        pasteControl.setContentHuggingPriority(.defaultHigh, for: .vertical)
        return pasteControl
    }

    func updateUIView(_ uiView: UIPasteControl, context: Context) {
        let configuration = uiView.configuration
        if let displayMode, displayMode != configuration.displayMode {
            Log.externalWarning("Cannot update PasteButton labelStyle.")
        }
        if let cornerStyle, cornerStyle != configuration.cornerStyle {
            Log.externalWarning("Cannot update PasteButton buttonBorderShape.")
        }
        if let cornerRadius = buttonBorderShape.cornerRadius, cornerRadius != configuration.cornerRadius {
            Log.externalWarning("Cannot update PasteButton cornerRadius.")
        }
        uiView.tintColor = tintColor.map(UIColor.init)
        uiView.isEnabled = isEnabled
        context.coordinator.pasteHelper = pasteHelper
    }

    func makeCoordinator() -> PasteHelper.ConfigurationSupport {
        let coordinator = PasteHelper.ConfigurationSupport()
        coordinator.pasteHelper = pasteHelper
        return coordinator
    }
}

#endif
