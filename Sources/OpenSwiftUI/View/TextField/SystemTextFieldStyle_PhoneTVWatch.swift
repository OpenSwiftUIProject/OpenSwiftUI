//
//  SystemTextFieldStyle_PhoneTVWatch.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: B5BBFA0CB2C8606BFE1A8A9B1471B7CF (SwiftUI)

#if os(iOS) || os(visionOS)
import COpenSwiftUI
import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import OpenSwiftUI_SPI
import UIKit

// MARK: - PlatformTextFieldCoordinator

class PlatformTextFieldCoordinator: PlatformViewCoordinator, UITextViewDelegate, UITextFieldDelegate, VerticalTextViewDelegate, SubmitTriggerSource {
    fileprivate enum FieldStorage {
        case textField(WeakBox<UITextField>)
        case textView(WeakBox<VerticalTextView>)
    }

    var configuration: TextField<_TextFieldStyleLabel>
    var environment: EnvironmentValues?
    var label: PlatformItem = PlatformItem()
    var selectionStorage: WeakSelectionBasedStorage<TextSelection>?
    var isViewUpdating: Bool = false
    fileprivate var field: FieldStorage?
    var ignoreNextUpdate: Bool = false
    var isUserEditing: Bool = false

    var textInputValidation: (any TextInputValidation)? {
        environment?.textInputValidation
    }

    var textInput: (any UIView & UIKitTextInput & UIKitTextInputTraits & UITextInputTraits_Private)? {
        switch field {
        case let .textField(box):
            return box.base
        case let .textView(box):
            return box.base
        case nil:
            return nil
        }
    }

    init(
        configuration: TextField<_TextFieldStyleLabel>,
        selectionStorage: WeakSelectionBasedStorage<TextSelection>? = nil
    ) {
        self.configuration = configuration
        self.selectionStorage = selectionStorage
        super.init()
    }

    fileprivate final func configure(field: FieldStorage) {
        self.field = field
        switch field {
        case let .textField(box):
            if let textField = box.base {
                textField.delegate = self
                textField.addTarget(self, action: #selector(textChanged(_:)), for: .editingChanged)
                textField.addTarget(self, action: #selector(primaryActionTriggered(_:)), for: .primaryActionTriggered)
            }
        case let .textView(box):
            if let textView = box.base {
                textView.delegate = self
                textView.uiDelegate = self
            }
        }
    }

    final func update() {
        guard let environment, let textInput else {
            return
        }
        isViewUpdating = true
        defer { isViewUpdating = false }

        textInput.update(in: environment)
        textInput.updateTraits(in: environment)
        textInput.updatePrivateTraits(in: environment)

        if let generator = environment.inputAccessoryGenerator.base {
            let accessoryView = generator.makeRootView()
            if textInput.uiInputAccessoryView !== accessoryView {
                textInput.uiInputAccessoryView = accessoryView
            }
        }

        var textChanged = false
        if !isUserEditing {
            textChanged = textInput.setText(configuration.state.displayText, environment: environment)
        }
        textInput.setPlaceholderText(label.content?.text ?? NSAttributedString(string: ""))
        textInput.setSelection(configuration.selection?.wrappedValue)
        if let affinity = UITextStorageDirection(environment.textSelectionAffinity),
           textInput.uiTextAffinity != affinity {
            textInput.uiTextAffinity = affinity
        }
        isUserEditing = false
        if textChanged, textInput.uiLayoutAxis == .vertical {
            textInput.invalidateIntrinsicContentSize()
        }
        if let accessibilityLabel = label.accessibilityResolvedAttributedLabel {
            textInput.accessibilityAttributedLabel = accessibilityLabel
        }
        if let accessibilityID = label.accessibility?.properties.identifierStorage?.value {
            textInput.accessibilityIdentifier = accessibilityID
        }
        if case let .textField(box) = field, let textField = box.base {
            textField.isSecureTextEntry = configuration.isSecure
        }
    }

    func updateText(_ text: String) {
        guard !isViewUpdating else {
            return
        }
        configuration.state.displayText = text
    }

    func didBeginEditing() {
        guard shouldReceiveEditChangeEvents else {
            return
        }
        Update.dispatchImmediately(reason: nil) {
            self.configuration.state.deprecatedActions?.editingChanged(true)
        }
    }

    func didEndEditing() {
        guard shouldReceiveEditChangeEvents else {
            return
        }
        Update.dispatchImmediately(reason: nil) {
            self.configuration.state.endEditing()
        }
        updateToDisplayTextIfNeeded()
    }

    func didChangeSelection() {
        guard !isViewUpdating,
              let textInput,
              let selectionBinding = configuration.selection
        else {
            return
        }
        if let range = textInput.uiSelectedRange {
            if selectionBinding.wrappedValue?.range != range {
                if selectionBinding.wrappedValue == nil {
                    selectionBinding.wrappedValue = TextSelection(range: range)
                } else {
                    selectionBinding.wrappedValue?.indices = .selection(range)
                }
            }
            let affinity = TextSelectionAffinity(textInput.uiTextAffinity)
            if selectionBinding.wrappedValue?.affinity != affinity {
                selectionBinding.wrappedValue?.affinity = affinity
            }
        }
    }

    func presentEditMenu(with suggestedActions: [UIMenuElement]) -> UIMenu? {
        guard let textInput,
              let range = textInput.uiSelectedRange,
              let editMenu = Update.ensure({ self.selectionStorage?.editMenu }) else {
            return UIMenu(children: suggestedActions)
        }
        var selection = TextSelection(range: range)
        selection.affinity = TextSelectionAffinity(textInput.uiTextAffinity)
        let itemList = Update.ensure {
            editMenu(selection)
        }
        var uniqueNames: [String] = []
        var visitor = MenuVisitor(options: [])
        visitor.visit(itemList, uniqueNames: &uniqueNames)
        var elements = suggestedActions
        elements.append(contentsOf: visitor.result.menuElements)
        return UIMenu(children: elements)
    }

    func triggerPrimaryAction() {
        guard !isViewUpdating else {
            return
        }
        configuration.state.submit()
        textInput?.endEditing(true)
        updateToDisplayTextIfNeeded()
        _ = updateTriggersIfNeeded()
    }

    func updateToDisplayTextIfNeeded() {
        let displayText = configuration.state.displayText
        if textInput?.uiAttributedText?.string == displayText {
            return
        }
        guard let environment, let textInput else {
            return
        }
        _ = textInput.setText(displayText, environment: environment)
    }

    @objc func primaryActionTriggered(_ textField: UITextField) {
        triggerPrimaryAction()
    }

    @objc func textChanged(_ textField: UITextField) {
        isUserEditing = true
        updateText(textField.text ?? "")
    }

    var triggerSubmission: TriggerSubmitAction? {
        environment?.triggerSubmission
    }

    var sourceTriggers: SubmitTriggers {
        .text
    }

    var shouldReceiveEditChangeEvents: Bool {
        !(environment?.focusBridge?.ignoreTextFocusEvents ?? false)
    }

    // MARK: - UITextFieldDelegate

    func textFieldDidBeginEditing(_ textField: UITextField) {
        didBeginEditing()
    }

    func textFieldDidEndEditing(_ textField: UITextField, reason: UITextField.DidEndEditingReason) {
        didEndEditing()
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        true
    }

    func textField(
        _ textField: UITextField,
        shouldChangeCharactersIn range: NSRange,
        replacementString string: String
    ) -> Bool {
        guard let textInput, let text = textField.text else {
            return true
        }
        return textInput.shouldChangeText(
            in: range,
            text: text,
            replacement: string,
            validator: textInputValidation
        )
    }

    func textFieldDidChangeSelection(_ textField: UITextField) {
        didChangeSelection()
    }

    func textField(
        _ textField: UITextField,
        editMenuForCharactersIn range: NSRange,
        suggestedActions: [UIMenuElement]
    ) -> UIMenu? {
        presentEditMenu(with: suggestedActions)
    }

    // MARK: - UITextViewDelegate

    func textViewDidBeginEditing(_ textView: UITextView) {
        didBeginEditing()
    }

    func textViewDidEndEditing(_ textView: UITextView) {
        didEndEditing()
    }

    func textViewDidChange(_ textView: UITextView) {
        isUserEditing = true
        updateText(textView.attributedText.string)
    }

    func textView(
        _ textView: UITextView,
        shouldChangeTextIn range: NSRange,
        replacementText text: String
    ) -> Bool {
        if ignoreNextUpdate {
            return false
        }
        guard let validator = textInputValidation else {
            return true
        }
        guard let swiftRange = Range(range, in: textView.text!) else {
            return true
        }
        let newText = textView.text!.replacingCharacters(in: swiftRange, with: text)
        return validator.validate(newText)
    }

    func textViewDidChangeSelection(_ textView: UITextView) {
        didChangeSelection()
    }

    // MARK: - VerticalTextViewDelegate

    var shouldSubmitOnReturn: Bool {
        environment?.submitsOnReturn ?? true
    }

    func uiTextViewWillSubmit(_ textView: VerticalTextView) {
        ignoreNextUpdate = true
    }

    func uiTextViewDidSubmit(_ textView: VerticalTextView) {
        ignoreNextUpdate = false
        isUserEditing = false
        guard !isViewUpdating else {
            return
        }
        configuration.state.submit()
        textInput?.endEditing(true)
        updateToDisplayTextIfNeeded()
        _ = updateTriggersIfNeeded()
    }
}

// MARK: - VerticalTextView

class VerticalTextView: UIKitTextView, VerticalTextField {
    var upperLimit: CGFloat?
    var lowerLimit: CGFloat?
    var activationPointPadding: EdgeInsets = .zero
    weak var uiDelegate: (any VerticalTextViewDelegate)?
    var uiDefaultTextAttributes: [NSAttributedString.Key: Any] = [:] {
        didSet {
            textStorage.coordinateEditing { storage in
                guard let storage else {
                    return
                }
                storage.setAttributes(self.uiDefaultTextAttributes, range: storage.range)
            }
            typingAttributes = uiDefaultTextAttributes
        }
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    override init(frame: CGRect, textContainer: NSTextContainer?) {
        super.init(frame: frame, textContainer: textContainer)
    }

    override var accessibilityActivationPoint: CGPoint {
        get {
            let point = super.accessibilityActivationPoint
            return CGPoint(
                x: point.x + activationPointPadding.leading,
                y: point.y + activationPointPadding.top
            )
        }
        set {
            super.accessibilityActivationPoint = newValue
        }
    }

    override var accessibilityTraits: UIAccessibilityTraits {
        get {
            super.accessibilityTraits.subtracting(
                UIAccessibilityTraits(rawValue: AXOpenSwiftUITraits.textArea.rawValue)
            )
        }
        set {
            super.accessibilityTraits = newValue
        }
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        if isSubmission(presses) {
            uiDelegate?.uiTextViewWillSubmit(self)
        }
        super.pressesBegan(presses, with: event)
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        super.pressesEnded(presses, with: event)
        if isSubmission(presses) {
            uiDelegate?.uiTextViewDidSubmit(self)
        }
    }

    private func isSubmission(_ presses: Set<UIPress>) -> Bool {
        presses.contains { press in
            guard let key = press.key,
                  key.characters.isNewLineOrReturn,
                  !key.modifierFlags.contains(.alternate) else {
                return false
            }
            return uiDelegate?.shouldSubmitOnReturn == true
        }
    }

    var controlPadding: CGFloat { 0 }

    func heightThatFits(_ size: CGSize) -> CGFloat {
        let fittedHeight = sizeThatFits(size).height
        let contentHeight = min(contentSize.height, size.height)
        return max(fittedHeight, contentHeight)
    }
}

// MARK: - VerticalTextViewDelegate

protocol VerticalTextViewDelegate: AnyObject {
    var shouldSubmitOnReturn: Bool { get }
    func uiTextViewWillSubmit(_ textView: VerticalTextView)
    func uiTextViewDidSubmit(_ textView: VerticalTextView)
}

// MARK: - Style BodyContents

extension PlainTextFieldStyle {
    struct BodyContent: View {
        var configuration: TextField<_TextFieldStyleLabel>

        var body: some View {
            SystemTextField(
                configuration: SystemTextFieldConfiguration(
                    textField: configuration,
                    style: .none
                )
            )
            .modifier(_AlignmentLayout(horizontal: .center))
            .fixedSize(horizontal: false, vertical: configuration.axis == .horizontal)
        }
    }
}

extension RoundedBorderTextFieldStyle {
    struct BodyContent: View {
        var configuration: TextField<_TextFieldStyleLabel>

        var body: some View {
            SystemTextField(
                configuration: SystemTextFieldConfiguration(
                    textField: configuration,
                    style: .roundedRect
                )
            )
            .modifier(_AlignmentLayout(horizontal: .center))
            .fixedSize(horizontal: false, vertical: configuration.axis == .horizontal)
        }
    }
}

// MARK: - SystemTextFieldConfiguration

private struct SystemTextFieldConfiguration {
    let textField: TextField<_TextFieldStyleLabel>
    let style: UITextField.BorderStyle
}

// MARK: - SystemTextField

private struct SystemTextField: PrimitiveView, UnaryView {
    struct MakeRepresentable: Rule {
        @Attribute var configuration: SystemTextFieldConfiguration
        var selectionStorage: WeakSelectionBasedStorage<TextSelection>

        var value: ResolvedSystemTextField {
            ResolvedSystemTextField(
                configuration: configuration,
                selectionStorage: selectionStorage
            )
        }
    }

    var configuration: SystemTextFieldConfiguration

    static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        let storage = inputs.base.selectionStorage(forType: TextSelection.self)
        let selectionStorage = WeakSelectionBasedStorage(storage)
        let representable = MakeRepresentable(
            configuration: view[offset: { .of(&$0.configuration) }].value,
            selectionStorage: selectionStorage
        )
        return ResolvedSystemTextField._makeView(
            view: _GraphValue(Attribute(representable)),
            inputs: inputs
        )
    }
}

// MARK: - ResolvedSystemTextField

private struct ResolvedSystemTextField: View {
    @Environment(\.dividerThickness) private var dividerThickness
    var configuration: SystemTextFieldConfiguration
    var selectionStorage: WeakSelectionBasedStorage<TextSelection>

    var body: some View {
        PlatformItemsReader(for: StyledTextPlatformItemsStrategy()) { label in
            adaptorView(label: label)
        } source: {
            promptSource
                .environment(\.disableLinkColor, true)
                .foregroundColor(Color(provider: UIColor.placeholderText))
        }
    }

    @ViewBuilder
    private var borderedBorder: some View {
        if configuration.style == .roundedRect {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .stroke(PlainDividerShapeStyle(), style: StrokeStyle(lineWidth: dividerThickness))
        }
    }

    @ViewBuilder
    private var promptSource: some View {
        if let prompt = configuration.textField.prompt {
            prompt
        } else {
            _TextFieldStyleLabel()
        }
    }

    @ViewBuilder
    private func adaptorView(label: PlatformItem) -> some View {
        if configuration.textField.axis == .vertical && !configuration.textField.isSecure {
            let insets = configuration.style == .roundedRect
                ? EdgeInsets(top: 4, leading: 6, bottom: 4, trailing: 6)
                : EdgeInsets.zero
            TextViewAdaptor(
                configuration: configuration,
                label: label,
                selectionStorage: selectionStorage,
                activationPointPadding: insets
            )
            .padding(insets)
            .background(borderedBorder)
            .background(
                configuration.style == .roundedRect
                    ? RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color._background)
                    : nil
            )
        } else {
            PlatformTextFieldAdaptor(
                configuration: configuration,
                label: label,
                selectionStorage: selectionStorage
            )
        }
    }
}

// MARK: - PlatformTextFieldAdaptor

private struct PlatformTextFieldAdaptor: UIViewRepresentable {
    var configuration: SystemTextFieldConfiguration
    var label: PlatformItem
    var selectionStorage: WeakSelectionBasedStorage<TextSelection>?

    func makeCoordinator() -> PlatformTextFieldCoordinator {
        PlatformTextFieldCoordinator(
            configuration: configuration.textField,
            selectionStorage: selectionStorage
        )
    }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        context.coordinator.configure(field: .textField(WeakBox(field)))
        field.borderStyle = configuration.style
        field.text = " "
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        let coordinator = context.coordinator
        field.borderStyle = configuration.style
        coordinator.configuration = configuration.textField
        coordinator.environment = context.environment
        coordinator.label = label
        coordinator.update()
    }

    func _overrideSizeThatFits(
        _ size: inout CGSize,
        in proposedSize: _ProposedSize,
        uiView: UITextField
    ) {
        if let width = proposedSize.width {
            size.width = width
        }
    }

    static func _layoutOptions(_ provider: UITextField) -> _PlatformViewRepresentableLayoutOptions {
        .init(rawValue: 1)
    }
}

// MARK: - TextViewAdaptor

private struct TextViewAdaptor: UIViewRepresentable {
    var configuration: SystemTextFieldConfiguration
    var label: PlatformItem
    var selectionStorage: WeakSelectionBasedStorage<TextSelection>
    var activationPointPadding: EdgeInsets
    @Environment(\.isVisionEnabled) private var isVision

    func makeCoordinator() -> PlatformTextFieldCoordinator {
        PlatformTextFieldCoordinator(
            configuration: configuration.textField,
            selectionStorage: selectionStorage
        )
    }

    func makeUIView(context: Context) -> VerticalTextView {
        let textView = VerticalTextView()
        context.coordinator.configure(field: .textView(WeakBox(textView)))
        textView.backgroundColor = nil
        textView.showsVerticalScrollIndicator = false
        if isLinkedOnOrAfter(.v6) {
            if textView.traitCollection.userInterfaceIdiom != .vision {
                textView.textContainerInset = .zero
            }
        } else {
            textView.textContainerInset = .zero
        }
        textView.textContainer.lineFragmentPadding = 0
        textView.activationPointPadding = activationPointPadding
        _ = textView.setText(" ", environment: context.environment)
        return textView
    }

    func updateUIView(_ textView: VerticalTextView, context: Context) {
        let environment = context.environment
        textView.updateLimits(environment: environment, axis: configuration.textField.axis)
        textView.activationPointPadding = activationPointPadding
        let coordinator = context.coordinator
        coordinator.configuration = configuration.textField
        coordinator.environment = environment
        coordinator.label = label
        coordinator.update()
    }

    func _overrideSizeThatFits(
        _ size: inout CGSize,
        in proposedSize: _ProposedSize,
        uiView: VerticalTextView
    ) {
        guard proposedSize.width != nil, isLinkedOnOrAfter(.v4) else {
            return
        }
        uiView.updateVerticalSize(
            &size,
            in: proposedSize,
            text: configuration.textField.state.displayText,
            measureText: configuration.textField.axis == .vertical
        )
    }
}

// MARK: - UIKitTextInput Helpers

extension UIKitTextInput {
    fileprivate func setText(_ text: String, environment: EnvironmentValues) -> Bool {
        var resolved = Text.Resolved()
        Text(verbatim: text).resolve(into: &resolved, in: environment, with: [])
        let attributesChanged = setDefaultAttributes(resolved: resolved, in: environment)
        guard let resolvedAttributed = resolved.attributedString else {
            return attributesChanged
        }
        var attributed: NSAttributedString = resolvedAttributed
        if uiLayoutAxis == .vertical {
            attributed = attributed.replacingLineBreakModes(.byWordWrapping)
        }
        if let current = uiAttributedText, current.string == attributed.string {
            return attributesChanged
        }
        uiAttributedText = attributed
        return true
    }

    fileprivate func setDefaultAttributes(
        resolved: Text.Resolved,
        in environment: EnvironmentValues
    ) -> Bool {
        var properties = Text.ResolvedProperties()
        var attributes = resolved.nsAttributes(
            content: nil,
            in: environment,
            with: [],
            properties: &properties
        )
        if uiLayoutAxis == .vertical {
            if let paragraphStyle = attributes[.paragraphStyle] as? NSParagraphStyle,
               let mutableStyle = paragraphStyle.mutableCopy() as? NSMutableParagraphStyle {
                mutableStyle.lineBreakMode = .byWordWrapping
                attributes[.paragraphStyle] = mutableStyle
            }
        }
        let current = uiDefaultTextAttributes
        if current.keys == attributes.keys {
            let equal = current.keys.allSatisfy { key in
                guard let lhs = current[key] as? NSObject,
                      let rhs = attributes[key] as? NSObject
                else {
                    return false
                }
                return lhs.isEqual(rhs)
            }
            if equal {
                return false
            }
        }
        uiDefaultTextAttributes = attributes
        return true
    }

    fileprivate func setPlaceholderText(_ placeholder: NSAttributedString) {
        var placeholder = placeholder
        if uiLayoutAxis == .vertical, placeholder.length > 0 {
            if placeholder.attribute(.foregroundColor, at: 0, effectiveRange: nil) == nil,
               let mutable = placeholder.mutableCopy() as? NSMutableAttributedString {
                mutable.addUniformAttribute(.foregroundColor, value: UIColor.placeholderText)
                placeholder = mutable
            }
        }
        uiAttributedPlaceholder = placeholder
    }

    fileprivate func setSelection(_ selection: TextSelection?) {
        guard let selection else {
            return
        }
        let range = selection.range
        if uiSelectedRange != range {
            uiSelectedRange = range
        }
    }
}

#elseif !os(macOS)
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - PlatformTextFieldCoordinator

class PlatformTextFieldCoordinator: PlatformViewCoordinator {
    var configuration: TextField<_TextFieldStyleLabel>
    var environment: EnvironmentValues?
    var label: PlatformItem = PlatformItem()
    var selectionStorage: WeakSelectionBasedStorage<TextSelection>?

    init(
        configuration: TextField<_TextFieldStyleLabel>,
        selectionStorage: WeakSelectionBasedStorage<TextSelection>? = nil
    ) {
        self.configuration = configuration
        self.selectionStorage = selectionStorage
        super.init()
    }

    func update() {
        _openSwiftUIPlatformUnimplementedWarning()
    }
}

// MARK: - Style BodyContents

extension PlainTextFieldStyle {
    struct BodyContent: View {
        var configuration: TextField<_TextFieldStyleLabel>

        var body: some View {
            _TextFieldStyleLabel()
        }
    }
}

extension RoundedBorderTextFieldStyle {
    struct BodyContent: View {
        var configuration: TextField<_TextFieldStyleLabel>

        var body: some View {
            _TextFieldStyleLabel()
        }
    }
}
#endif
