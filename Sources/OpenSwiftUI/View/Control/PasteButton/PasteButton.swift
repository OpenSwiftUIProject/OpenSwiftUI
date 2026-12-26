//
//  PasteButton.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: B62A21EA259929D05882C7658D395AEF (SwiftUI)

#if canImport(Darwin)

#if OPENSWIFTUI_OPENCOMBINE
import OpenCombine
#else
import Combine
#endif
public import CoreTransferable
public import Foundation
public import OpenSwiftUICore
#if os(iOS) || os(visionOS)
import UIKit
#endif
public import UniformTypeIdentifiers

// MARK: - PasteButton

/// A system button that reads items from the pasteboard and delivers it to a
/// closure.
///
/// Use a paste button when you want to provide a button for pasting items from
/// the system pasteboard into your app. The system provides a button
/// appearance and label appropriate to the current environment. However, you
/// can use view modifiers like ``View/buttonBorderShape(_:)``,
/// ``View/labelStyle(_:)``, and ``View/tint(_:)`` to customize the button
/// in some contexts.
///
/// You declare what type of items your app will accept; use a type that
/// conforms to the
/// [Transferable](https://developer.apple.com/documentation/coretransferable/transferable)
/// protocol. When the user taps or clicks the button, your closure receives the
/// pasteboard items in the specified type.
///
/// In the following example, a paste button declares that it accepts a string.
/// When the user taps or clicks the button, the sample's closure receives an
/// array of strings and sets the first as the value of `pastedText`, which
/// updates a nearby ``Text`` view.
///
///     @State private var pastedText: String = ""
///
///     var body: some View {
///         HStack {
///             PasteButton(payloadType: String.self) { strings in
///                 pastedText = strings[0]
///             }
///             Divider()
///             Text(pastedText)
///             Spacer()
///         }
///     }
///
/// ![macOS window titled PasteButton Demo showing (from left to right) a button
/// labeled Paste, a vertical divider, and some pasted
/// text.](OpenSwiftUI-PasteButton-pastedText)
///
/// A paste button automatically validates and invalidates based on changes to
/// the pasteboard on iOS, but not on macOS.
@available(OpenSwiftUI_v1_0, *)
@available(OpenSwiftUI_iOS_v4_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@MainActor
@preconcurrency
public struct PasteButton: View {
    private let pasteHelper: PasteHelper

    @ObservedObject
    private var pasteboardObserver: PasteboardEventObserver

    /// Creates a Paste button that accepts specific types of data from the
    /// pasteboard.
    ///
    /// Set the contents of `supportedContentTypes` in order of your app's
    /// preference for its supported types. The Paste button takes the
    /// most-preferred type that the pasteboard source supports and delivers
    /// this to the `payloadAction` closure.
    ///
    /// - Parameters:
    ///   - supportedContentTypes: The exact uniform type identifiers supported
    ///     by the button. If the pasteboard doesn't contain any of the
    ///     supported types, the button becomes disabled.
    ///   - payloadAction: The handler to call when the user clicks the Paste
    ///     button and the pasteboard has items that conform to
    ///     `supportedContentTypes`. This closure receives an array of
    ///     item providers that you use to inspect and load the pasteboard data.
    @available(OpenSwiftUI_v2_0, *)
    @available(OpenSwiftUI_iOS_v4_0, *)
    public init(
        supportedContentTypes: [UTType],
        payloadAction: @escaping ([NSItemProvider]) -> Void
    ) {
        let pasteHelper = PasteHelper(
            supportedContentTypes: supportedContentTypes,
            payloadAction: payloadAction
        )
        self.pasteHelper = pasteHelper
        self._pasteboardObserver = ObservedObject(
            wrappedValue: PasteboardEventObserver(pasteHelper)
        )
    }

    /// Creates a Paste button that accepts specific types of data from the
    /// pasteboard, performing a custom validation of the data before sending it
    /// to your app.
    ///
    /// Set the contents of `supportedContentTypes` in order of your app's
    /// preference for its supported types. The Paste button takes the
    /// most-preferred type that the pasteboard source supports and delivers
    /// this to the `validator` closure.
    ///
    /// - Parameters:
    ///   - supportedContentTypes: The exact uniform type identifiers supported
    ///     by the button. If the pasteboard doesn't contain any of the
    ///     supported types, the button becomes disabled.
    ///   - validator: A handler that receives those contents of the pasteboard
    ///     that conform to `supportedContentTypes`. Load and inspect these
    ///     items to determine whether to validate the button. If you load a
    ///     valid item, return it from this closure. If the pasteboard doesn't
    ///     contain any valid items, return `nil` to invalidate the button.
    ///   - payloadAction: The handler called when the user clicks the button.
    ///     This closure receives the preprocessed result of `validator`.
    @available(iOS, unavailable)
    @available(macOS, introduced: 11.0, deprecated: 100000.0)
    @available(visionOS, unavailable)
    public init<Payload>(
        supportedContentTypes: [UTType],
        validator: @escaping ([NSItemProvider]) -> Payload?,
        payloadAction: @escaping (Payload) -> Void
    ) {
        let pasteHelper = PasteHelper(
            supportedContentTypes: supportedContentTypes,
            validator: validator,
            payloadAction: payloadAction
        )
        self.pasteHelper = pasteHelper
        self._pasteboardObserver = ObservedObject(
            wrappedValue: PasteboardEventObserver(pasteHelper)
        )
    }

    /// Creates an instance that accepts values of the specified type.
    /// - Parameters:
    ///   - type: The type that you want to paste via the `PasteButton`.
    ///   - onPaste: The handler to call on trigger of the button with at least
    ///     one item of the specified `Transferable` type from the pasteboard.
    @available(OpenSwiftUI_v4_0, *)
    public init<T>(
        payloadType: T.Type,
        onPaste: @escaping ([T]) -> Void
    ) where T: Transferable {
        let pasteHelper = PasteHelper(onPaste: onPaste)
        self.pasteHelper = pasteHelper
        self._pasteboardObserver = ObservedObject(
            wrappedValue: PasteboardEventObserver(pasteHelper)
        )
    }

    private var pasteButton: some View {
        Button {
            pasteHelper.validatedPasteHandler?()
        } label: {
            Label {
                Text.System.paste
            } icon: {
                Image(systemName: "doc.on.clipboard")
            }
        }
        .disabled(!pasteboardObserver.canPaste)
    }

    public var body: some View {
        #if os(iOS) || os(visionOS)
        StaticIf(in: .menu) {
            pasteButton
                .platformItemIdentifier(UIAction.Identifier.paste.rawValue)
        } else: {
            UIKitPasteControl(pasteHelper: pasteHelper)
        }
        #else
        pasteButton
        #endif
    }
}

@available(*, unavailable)
extension PasteButton: Sendable {}

// MARK: - PasteButton + Legacy Types

@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Provide `UTType`s as the `supportedContentTypes` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension PasteButton {
    /// Creates a Paste button that accepts specific types of data from the
    /// pasteboard.
    ///
    /// Set the contents of `supportedTypes` in order of your app's
    /// preference for its supported types. The Paste button takes the
    /// most-preferred type that the pasteboard source supports and delivers
    /// this to the `payloadAction` closure.
    ///
    /// - Parameters:
    ///   - supportedTypes: The exact uniform type identifiers supported
    ///     by the button. If the pasteboard doesn't contain any of the
    ///     supported types, the button becomes disabled.
    ///   - payloadAction: The handler to call when the user clicks the Paste
    ///     button, and the pasteboard has items that conform to
    ///     `supportedTypes`. This closure receives an array of
    ///     item providers that you use to inspect and load the pasteboard data.
    public init(
        supportedTypes: [String],
        payloadAction: @escaping ([NSItemProvider]) -> Void
    ) {
        self.init(
            supportedContentTypes: supportedTypes.compactMap(UTType.init),
            payloadAction: payloadAction
        )
    }

    /// Creates a Paste button that accepts specific types of data from the
    /// pasteboard, performing a custom validation of the data before sending it
    /// to your app.
    ///
    /// Set the contents of `supportedTypes` in order of your app's
    /// preference for its supported types. The Paste button takes the
    /// most-preferred type that the pasteboard source supports and delivers
    /// this to the `validator` closure.
    ///
    /// - Parameters:
    ///   - supportedTypes: The exact uniform type identifiers supported
    ///     by the button. If the pasteboard doesn't contain any of the
    ///     supported types, the button becomes disabled.
    ///   - validator: A handler that receives those contents of the pasteboard
    ///     that conform to `payloadAction`. Load and inspect these
    ///     items to determine whether to validate the button. If you load a
    ///     valid item, return it from this closure. If the pasteboard doesn't
    ///     contain any valid items, return `nil` to invalidate the button.
    ///   - payloadAction: The handler called when the user clicks the button.
    ///     This closure receives the preprocessed result of `validator`.
    public init<Payload>(
        supportedTypes: [String],
        validator: @escaping ([NSItemProvider]) -> Payload?,
        payloadAction: @escaping (Payload) -> Void
    ) {
        self.init(
            supportedContentTypes: supportedTypes.compactMap(UTType.init),
            validator: validator,
            payloadAction: payloadAction
        )
    }
}

// MARK: - PasteboardEventObserver

private class PasteboardEventObserver: ObservableObject {
    var pasteHelper: PasteHelper

    @Published
    var canPaste: Bool = false

    init(_ pasteHelper: PasteHelper) {
        self.pasteHelper = pasteHelper
        invalidateEnabledState()
        #if os(iOS) || os(visionOS)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(invalidateEnabledState),
            name: .uiPasteboardChangedSyncNotification,
            object: nil
        )
        #endif
    }

    #if os(iOS) || os(visionOS)
    deinit {
        NotificationCenter.default.removeObserver(
            self,
            name: .uiPasteboardChangedSyncNotification,
            object: nil
        )
    }
    #endif

    @objc
    func invalidateEnabledState() {
        canPaste = pasteHelper.canPaste()
    }
}

#if os(iOS) || os(visionOS)

// MARK: - Notification.Name + UIPasteboard

extension Notification.Name {
    static let uiPasteboardChangedSyncNotification = Notification.Name("_UIPasteboardChangedSyncNotification")
}

#endif

#endif
