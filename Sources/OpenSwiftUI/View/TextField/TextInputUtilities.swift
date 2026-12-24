//
//  TextInputUtilities.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 2D97DBCDECC1471DC68F54593524245F (SwiftUI)

#if canImport(Darwin)
import Foundation
#if canImport(CoreText)
import CoreText
#endif
#if os(iOS) || os(visionOS)
import COpenSwiftUI
import UIKit
#elseif os(macOS)
import AppKit
#endif
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - VerticalTextField

protocol VerticalTextField: AnyObject {
    var upperLimit: CGFloat? { get set }
    var lowerLimit: CGFloat? { get set }
    func heightThatFits(_ size: CGSize) -> CGFloat
    var controlPadding: CGFloat { get }
}

extension VerticalTextField {
    func updateLimits(environment: EnvironmentValues, axis: Axis) {
        var lowerLineLimit = environment.lowerLineLimit
        if isLinkedOnOrAfter(.v4), axis == .horizontal {
            lowerLineLimit = 1
        }
        var upperLineLimit = environment.lineLimit
        if isLinkedOnOrAfter(.v4), axis == .horizontal {
            upperLineLimit = 1
        }
        guard lowerLineLimit != nil || upperLineLimit != nil else {
            return
        }
        let font = environment.effectiveFont.platformFont(in: environment)
        #if os(iOS) || os(visionOS)
        let platformFont = font as UIFont
        #elseif os(macOS)
        let platformFont = font as NSFont
        #endif
        upperLimit = upperLineLimit.map {
            CTFont.limitedHeight(
                by: $0,
                lineHeight: platformFont.lineHeight,
                leading: platformFont.leading
            ) + controlPadding
        }
        lowerLimit = lowerLineLimit.map {
            CTFont.limitedHeight(
                by: $0,
                lineHeight: platformFont.lineHeight,
                leading: platformFont.leading
            ) + controlPadding
        }
    }

    func updateVerticalSize(
        _ size: inout CGSize,
        in proposedSize: _ProposedSize,
        text: String,
        measureText: Bool
    ) {
        guard let width = proposedSize.width else {
            return
        }
        if measureText {
            let fitted = heightThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
            if let proposedHeight = proposedSize.height {
                size.height = min(fitted, proposedHeight)
            } else {
                size.height = fitted
            }
        }
        if let upperLimit {
            size.height = min(upperLimit, size.height)
        }
        if let lowerLimit {
            size.height = max(lowerLimit, size.height)
        }
    }
}

#if os(macOS)

// MARK: - AppKitTextFieldCell

protocol AppKitTextFieldCell: AnyObject {
    var disableAutocorrection: Bool? { get set }
}

// MARK: - NSTextField + update

extension NSTextField {
    func update(in environment: EnvironmentValues, axis: Axis) -> Bool {
        var changed = false
        if let cell = cell as? any AppKitTextFieldCell {
            cell.disableAutocorrection = environment.disableAutocorrection
        }
        contentType = environment.textContentType.map { NSTextContentType(rawValue: $0) }
        if #available(macOS 15.2, *) {
            allowsWritingTools = environment.writingToolsBehavior != .disabled
        }
        if #available(macOS 15.4, *) {
            allowsWritingToolsAffordance = environment.writingToolsAffordanceVisibility.isVisible(automatic: false)
        }
        let nsControlSize = NSControl.ControlSize(environment.controlSize)
        let defaultFontSize = NSFont.systemFontSize(for: nsControlSize)
        let resolvedFont = environment.font ?? .system(size: defaultFontSize)
        let newFont = resolvedFont.platformFont(in: environment) as NSFont
        if font != newFont {
            font = newFont
            changed = true
        }
        let newTextColor = environment.foregroundColor.map { NSColor($0) } ?? .controlTextColor
        if textColor != newTextColor {
            textColor = newTextColor
        }
        if let cell {
            cell.backgroundStyle = environment.backgroundProminence == .increased ? .emphasized : .normal
        }
        let newAlignment = NSTextAlignment(
            environment.multilineTextAlignment,
            layoutDirection: environment.layoutDirection,
            writingMode: environment.writingMode
        )
        if alignment != newAlignment {
            alignment = newAlignment
            changed = true
        }
        if let cell {
            cell.isScrollable = axis == .horizontal ? environment.textFieldIsScrollable : false
        }
        if let cell {
            cell.usesSingleLineMode = environment.lineLimit == 1
        }
        if let cell = cell as? NSTextFieldCell {
            cell.allowedInputSourceLocales = environment.inputSourceLocales
        }
        let newLineBreakMode: NSLineBreakMode
        if let explicit = environment.explicitTruncationMode {
            newLineBreakMode = NSLineBreakMode(truncationMode: explicit)
        } else if axis == .vertical {
            lineBreakStrategy = []
            newLineBreakMode = .byWordWrapping
        } else {
            if let defaultMode = environment.defaultTextFieldTruncationMode {
                newLineBreakMode = NSLineBreakMode(truncationMode: defaultMode)
            } else {
                newLineBreakMode = .byClipping
            }
            lineBreakStrategy = []
        }

        if lineBreakMode != newLineBreakMode {
            lineBreakMode = newLineBreakMode
            changed = true
        }

        return changed
    }
}

// MARK: - NSTextView + TextSelection

extension NSTextView {
    var textSelection: TextSelection? {
        let ranges = selectedRanges.compactMap { Range($0.rangeValue, in: string) }
        switch ranges.count {
        case 0:
            return nil
        case 1:
            return TextSelection(range: ranges[0])
        default:
            return TextSelection(ranges: RangeSet(ranges))
        }
    }

    func setTextSelection(_ selection: TextSelection?, affinity: TextSelectionAffinity) {
        let newAffinity = NSSelectionAffinity(affinity)
        let nsAffinity: NSSelectionAffinity
        if let newAffinity, newAffinity != selectionAffinity {
            nsAffinity = newAffinity
        } else {
            nsAffinity = selectionAffinity
        }
        switch selection?.indices {
        case .none:
            return
        case let .selection(range):
            let nsRange = NSRange(range, in: string)
            if nsRange != selectedRange {
                setSelectedRange(nsRange, affinity: nsAffinity, stillSelecting: false)
            }
        case let .multiSelection(rangeSet):
            guard !rangeSet.isEmpty else {
                return
            }
            let nsRanges = rangeSet.ranges.map { NSValue(range: NSRange($0, in: string)) }
            if nsRanges != selectedRanges {
                setSelectedRanges(nsRanges, affinity: nsAffinity, stillSelecting: false)
            }
        }
    }

    func resolvedMenuForSelection(
        base: NSMenu,
        storage: WeakSelectionBasedStorage<TextSelection>
    ) -> NSMenu? {
        guard let editMenu = Update.ensure({ storage.editMenu }),
              var selection = textSelection
        else {
            return base
        }
        selection.affinity = TextSelectionAffinity(selectionAffinity)
        let itemList = Update.ensure {
            editMenu(selection)
        }
        base.items.append(.separator())
        base.items.append(contentsOf: itemList.menuItems)
        return base
    }
}

// MARK: - NSFont + lineHeight

extension NSFont {
    private enum Storage {
        static let layoutManager = NSLayoutManager()
        static var cache = Cache3<ObjectIdentifier, CGFloat>()
    }

    var lineHeight: CGFloat {
        Storage.cache.get(ObjectIdentifier(self)) {
            Storage.layoutManager.defaultLineHeight(for: self)
        }
    }
}

#elseif os(iOS) || os(visionOS)

// MARK: - UIKitTextInputTraits

protocol UIKitTextInputTraits: AnyObject {
    var uiAutocapitalizationType: UITextAutocapitalizationType { get set }
    var uiAutoCorrectionType: UITextAutocorrectionType { get set }
    var uiKeyboardType: UIKeyboardType { get set }
    var uiTextContentType: UITextContentType? { get set }
    var uiReturnKeyType: UIReturnKeyType { get set }
    @available(visionOS 2.4, *)
    var uiWritingToolsBehavior: UIWritingToolsBehavior { get set }
}

extension UIKitTextInputTraits {
    func updateTraits(in environment: EnvironmentValues) {
        uiKeyboardType = environment.keyboardType.type
        uiAutoCorrectionType = UITextAutocorrectionType(disableAutocorrection: environment[AutocorrectionTypeKey.self])
        uiTextContentType = environment.textContentType.map { UITextContentType(rawValue: $0) }
        uiAutocapitalizationType = UITextAutocapitalizationType(environment.textInputAutocapitalization)
        let returnKeyType = UIReturnKeyType(environment.submitLabel)
        if uiReturnKeyType != returnKeyType {
            uiReturnKeyType = returnKeyType
        }
        if #available(visionOS 2.4, *) {
            uiWritingToolsBehavior = UIWritingToolsBehavior(environment.writingToolsBehavior)
        }
    }
}

// MARK: - UITextInputTraits_Private + updatePrivateTraits

extension UITextInputTraits_Private {
    func updatePrivateTraits(in environment: EnvironmentValues) {
        guard let dictation = environment.textInputDictation else {
            return
        }
        if (forceEnableDictation ?? false) != dictation.isEnabled {
            __UITextInputTraitSetForceEnableDictation(self, dictation.isEnabled)
        }
        if (forceDisableDictation ?? false) != !dictation.isEnabled {
            __UITextInputTraitSetForceDisableDictation(self, !dictation.isEnabled)
        }
        if (forceSpellingDictation ?? false) != dictation.forceSpelling {
            __UITextInputTraitSetForceSpellingDictation(self, dictation.forceSpelling)
        }
        if (preferOnlineDictation ?? false) != dictation.preferOnline {
            __UITextInputTraitSetPreferOnlineDictation(self, dictation.preferOnline)
        }
    }
}

// MARK: - UITextField + updateTraitsForText

extension UITextField {
    func updateTraitsForText(in environment: EnvironmentValues) {
        font = environment.effectiveFont.platformFont(in: environment) as UIFont
        textAlignment = NSTextAlignment(
            environment.multilineTextAlignment,
            layoutDirection: environment.layoutDirection,
            writingMode: environment.writingMode
        )
    }
}

// MARK: - UIKitTextInput

protocol UIKitTextInput: AnyObject {
    var uiLayoutAxis: Axis { get }
    var uiIsEditing: Bool { get }
    var uiAttributedText: NSAttributedString? { get set }
    var uiAttributedPlaceholder: NSAttributedString? { get set }
    var uiDefaultTextAttributes: [NSAttributedString.Key: Any] { get set }
    var uiInputAccessoryView: UIView? { get set }
    var uiTextAlignment: NSTextAlignment { get set }
    var uiMinimumFontSize: CGFloat { get set }
    var uiAdjustsFontSizeToFitWidth: Bool { get set }
    var uiSelectedRange: Range<String.Index>? { get set }
    var uiTextAffinity: UITextStorageDirection { get set }
}

extension UIKitTextInput {
    func update(in environment: EnvironmentValues) {
        uiTextAlignment = NSTextAlignment(
            environment.multilineTextAlignment,
            layoutDirection: environment.layoutDirection,
            writingMode: environment.writingMode
        )
        let minimumScaleFactor = environment.minimumScaleFactor
        let adjustsFontSizeToFitWidth = minimumScaleFactor < MinimumScaleFactorKey.defaultValue
        if adjustsFontSizeToFitWidth {
            let font = environment.effectiveFont.platformFont(in: environment)
            uiMinimumFontSize = minimumScaleFactor * font.pointSize
        }
        if uiAdjustsFontSizeToFitWidth != adjustsFontSizeToFitWidth {
            uiAdjustsFontSizeToFitWidth = adjustsFontSizeToFitWidth
        }
    }

    func shouldChangeText(
        in range: NSRange,
        text: String,
        replacement: String,
        validator: (any TextInputValidation)?
    ) -> Bool {
        guard let validator else {
            return true
        }
        guard let swiftRange = Range(range, in: text) else {
            return true
        }
        let newText = text.replacingCharacters(in: swiftRange, with: replacement)
        return validator.validate(newText)
    }
}

// MARK: - UIKitTextView

class UIKitTextView: UITextView {
    private var didShowObserver: (any NSObjectProtocol)?
    private var willHideObserver: (any NSObjectProtocol)?

    override func becomeFirstResponder() -> Bool {
        let result = super.becomeFirstResponder()
        if result {
            enqueueScrollIfNeeded()
        }
        return result
    }

    private func enqueueScrollIfNeeded() {
        var current = superview
        var scrollView: UIScrollView?
        while let view = current {
            if let found = view as? UIScrollView {
                scrollView = found
                break
            }
            current = view.superview
        }
        guard let scrollView else {
            return
        }
        let center = NotificationCenter.default
        didShowObserver = center.addObserver(
            forName: UIResponder.keyboardDidShowNotification,
            object: nil,
            queue: nil
        ) { [weak self, weak scrollView] _ in
            MainActor.assumeIsolated {
                guard let self, let scrollView else {
                    return
                }
                let rect = scrollView.convert(self.bounds, from: self).inset(by: EdgeInsets(_all: 4.0))
                scrollView.scrollRectToVisible(rect, animated: true)
            }
        }
        willHideObserver = center.addObserver(
            forName: UIResponder.keyboardWillHideNotification,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else {
                    return
                }
                center.removeObserver(self.didShowObserver!)
                center.removeObserver(self.willHideObserver!)
            }
        }
    }
}

// MARK: - UITextView + range

extension UITextView {
    var range: Range<String.Index> {
        let text = text!
        if text.isEmpty {
            return text.startIndex ..< text.startIndex
        }
        return Range(selectedRange, in: text) ?? text.startIndex ..< text.startIndex
    }
}

// MARK: - UITextField + UIKitTextInputTraits

extension UITextField: UIKitTextInputTraits {
    var uiAutocapitalizationType: UITextAutocapitalizationType {
        get { autocapitalizationType }
        set { autocapitalizationType = newValue }
    }

    var uiAutoCorrectionType: UITextAutocorrectionType {
        get { autocorrectionType }
        set { autocorrectionType = newValue }
    }

    var uiKeyboardType: UIKeyboardType {
        get { keyboardType }
        set { keyboardType = newValue }
    }

    var uiTextContentType: UITextContentType? {
        get { textContentType }
        set { textContentType = newValue }
    }

    var uiReturnKeyType: UIReturnKeyType {
        get { returnKeyType }
        set { returnKeyType = newValue }
    }

    @available(visionOS 2.4, *)
    var uiWritingToolsBehavior: UIWritingToolsBehavior {
        get { writingToolsBehavior }
        set { writingToolsBehavior = newValue }
    }
}

// MARK: - UITextView + UIKitTextInputTraits

extension UITextView: UIKitTextInputTraits {
    var uiAutocapitalizationType: UITextAutocapitalizationType {
        get { autocapitalizationType }
        set { autocapitalizationType = newValue }
    }

    var uiAutoCorrectionType: UITextAutocorrectionType {
        get { autocorrectionType }
        set { autocorrectionType = newValue }
    }

    var uiKeyboardType: UIKeyboardType {
        get { keyboardType }
        set { keyboardType = newValue }
    }

    var uiTextContentType: UITextContentType? {
        get { textContentType }
        set { textContentType = newValue }
    }

    var uiReturnKeyType: UIReturnKeyType {
        get { returnKeyType }
        set { returnKeyType = newValue }
    }

    @available(visionOS 2.4, *)
    var uiWritingToolsBehavior: UIWritingToolsBehavior {
        get { writingToolsBehavior }
        set { writingToolsBehavior = newValue }
    }
}

// MARK: - UITextField + UIKitTextInput

extension UITextField: UIKitTextInput {
    var uiLayoutAxis: Axis {
        .horizontal
    }

    var uiIsEditing: Bool {
        isEditing
    }

    var uiAttributedText: NSAttributedString? {
        get { attributedText }
        set { attributedText = newValue }
    }

    var uiAttributedPlaceholder: NSAttributedString? {
        get { attributedPlaceholder }
        set { attributedPlaceholder = newValue }
    }

    var uiDefaultTextAttributes: [NSAttributedString.Key: Any] {
        get { defaultTextAttributes }
        set { defaultTextAttributes = newValue }
    }

    var uiInputAccessoryView: UIView? {
        get { inputAccessoryView }
        set { inputAccessoryView = newValue }
    }

    var uiTextAlignment: NSTextAlignment {
        get { textAlignment }
        set { textAlignment = newValue }
    }

    var uiMinimumFontSize: CGFloat {
        get { minimumFontSize }
        set { minimumFontSize = newValue }
    }

    var uiAdjustsFontSizeToFitWidth: Bool {
        get { adjustsFontSizeToFitWidth }
        set { adjustsFontSizeToFitWidth = newValue }
    }

    var uiSelectedRange: Range<String.Index>? {
        get {
            guard let text else {
                return nil
            }
            if text.isEmpty {
                return text.startIndex ..< text.startIndex
            }
            return Range(_selectionRange(), in: text) ?? text.startIndex ..< text.startIndex
        }
        set {
            guard let text, let newValue else {
                return
            }
            _setSelectionRange(NSRange(newValue, in: text))
        }
    }

    var uiTextAffinity: UITextStorageDirection {
        get { selectionAffinity }
        set { selectionAffinity = newValue }
    }
}

// MARK: - VerticalTextView + UIKitTextInput

extension VerticalTextView: UIKitTextInput {
    var uiLayoutAxis: Axis {
        .vertical
    }

    var uiIsEditing: Bool {
        isFirstResponder
    }

    var uiAttributedText: NSAttributedString? {
        get { attributedText }
        set {
            if let newValue {
                attributedText = newValue
            }
        }
    }

    var uiAttributedPlaceholder: NSAttributedString? {
        get { nil }
        set {
            if let newValue {
                _setAttributedPlaceholder(newValue)
            }
        }
    }

    var uiInputAccessoryView: UIView? {
        get { inputAccessoryView }
        set { inputAccessoryView = newValue }
    }

    var uiTextAlignment: NSTextAlignment {
        get { textAlignment }
        set { textAlignment = newValue }
    }

    var uiMinimumFontSize: CGFloat {
        get { 0 }
        set {}
    }

    var uiAdjustsFontSizeToFitWidth: Bool {
        get { false }
        set {}
    }

    var uiSelectedRange: Range<String.Index>? {
        get { range }
        set {
            guard let newValue else {
                return
            }
            selectedRange = NSRange(newValue, in: text!)
        }
    }

    var uiTextAffinity: UITextStorageDirection {
        get { selectionAffinity }
        set { selectionAffinity = newValue }
    }
}

#endif
#endif
