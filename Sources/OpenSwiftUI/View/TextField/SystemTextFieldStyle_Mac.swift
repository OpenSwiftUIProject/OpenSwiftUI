//
//  SystemTextFieldStyle_Mac.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: C58093E7172B0A541A997680E343D0D5 (SwiftUI)

#if os(macOS)
import AppKit
import COpenSwiftUI
#if OPENSWIFTUI_LINK_COREUI
import CoreUI
#endif
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - PlatformTextFieldCoordinator

class PlatformTextFieldCoordinator: PlatformViewCoordinator, NSTextViewDelegate, NSTextFieldDelegate, Identifiable, SubmitTriggerSource, AppKitSuggestionsTextFieldDelegate {
    var configuration: TextField<_TextFieldStyleLabel>
    var suggestionsView: BoundInputsView?
    var trailingAccessory: TextFieldAccessory?
    var borderStyle: BorderStyle?
    var environment: EnvironmentValues?
    var label: PlatformItem = .init()
    var lastText: String = ""
    weak var nsTextField: (any AppKitSuggestionsTextField)?
    var isViewUpdating: Bool = false
    var isUserEditing: Bool = false

    init(configuration: TextField<_TextFieldStyleLabel>) {
        self.configuration = configuration
        super.init()
    }

    func configure(textField: any AppKitSuggestionsTextField) {
        self.nsTextField = textField
        textField.target = self
        textField.action = #selector(controlAction(sender:))
        textField.delegate = self
        textField.swiftUIDelegate = self
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(textViewDidChangeSelection(_:)),
            name: NSTextView.didChangeSelectionNotification,
            object: nil
        )
    }

    func dismantle() {
        NotificationCenter.default.removeObserver(self)
    }

    func update() {
        guard let environment, let textField = nsTextField else {
            return
        }
        isViewUpdating = true
        defer { isViewUpdating = false }

        if let cell = textField.cell {
            cell.wraps = configuration.axis == .vertical
        }

        var sizeChanged = textField.update(in: environment, axis: configuration.axis)

        let displayText = configuration.state.displayText
        if updateText(displayText, textField: textField) {
            sizeChanged = true
        }

        if let cell = textField.cell as? _SystemTextFieldCell {
            cell.selectionTintColor = environment.resolvedTintColor.kitColor as? NSColor
        }

        if let currentEditor = textField.currentEditor() as? NSTextView,
           let selection = configuration.selection?.wrappedValue {
            currentEditor.setTextSelection(selection, affinity: environment.textSelectionAffinity)
        }

        let placeholder = label.content?.text?.string
        if textField.placeholderString != placeholder {
            textField.placeholderString = placeholder
            sizeChanged = true
        }

        if let axLabel = label.accessibilityResolvedAttributedLabel ?? label.accessibilityEffectiveText {
            NSAccessibilitySetOverridesAlwaysTakePrecedence(textField, true)
            _ = textField._accessibilitySetOverrideValue(axLabel.string, for: .placeholderValue)
            if let cell = textField.cell as? _SystemTextFieldCell {
                _ = cell._accessibilitySetOverrideValue(axLabel, for: .placeholderAttributedDescription)
            }
        }

        guard let borderStyle else {
            return
        }

        let isBezeled: Bool
        let bezelStyle: NSTextField.BezelStyle
        switch borderStyle {
        case .plain:
            isBezeled = false
            bezelStyle = .squareBezel
        case .squareBorder:
            isBezeled = true
            bezelStyle = .squareBezel
        case .roundedBorder:
            isBezeled = true
            bezelStyle = environment.effectiveFormStyle?.isGroupedForm == true ? .squareBezel : .roundedBezel
        }

        if textField.isBezeled != isBezeled {
            textField.isBezeled = isBezeled
            sizeChanged = true
        }
        if textField.bezelStyle != bezelStyle {
            textField.bezelStyle = bezelStyle
            sizeChanged = true
        }
        textField.drawsBackground = isBezeled

        if let cell = textField.cell {
            cell.sendsActionOnEndEditing = !isLinkedOnOrAfter(.v3)
        }
        textField.focusRingType = borderStyle == .plain ? .none : .default

        let newAccessory = environment.textFieldAccessory
        let accessoryChanged = trailingAccessory != newAccessory
        if accessoryChanged {
            trailingAccessory = newAccessory
        }

        if (accessoryChanged || sizeChanged), let appKitField = textField as? AppKitTextField {
            if let cell = appKitField.cell {
                let idealWidth = cell.cellSize.width
                if idealWidth > 0, appKitField.cachedIdealWidth != idealWidth {
                    appKitField.cachedIdealWidth = idealWidth
                    appKitField.invalidateIntrinsicContentSize()
                }
            }
            if let trailingAccessory {
                appKitField.trailingInset = trailingAccessory.measureWidth(
                    appearance: appKitField.effectiveAppearance,
                    environment: environment
                )
            } else {
                appKitField.trailingInset = 0
            }
        }

        if configuration.axis == .vertical,
           let cell = textField.cell as? _SystemTextFieldCell {
            cell.insertsNewLineOnReturn = !environment.submitsOnReturn
        }

        let isPresenting = configuration.state.isPresentingSuggestions
        let suggestionsBridge = textField.suggestionsBridge
        if suggestionsBridge.isPresentingSuggestions != isPresenting {
            suggestionsBridge.isPresentingSuggestions = isPresenting
        }
        if suggestionsView != nil || suggestionsBridge.suggestionsView != nil {
            suggestionsBridge.suggestionsView = suggestionsView
        }
    }

    @discardableResult
    func updateText(_ text: String) -> Bool {
        guard configuration.state.displayText != text else {
            lastText = text
            return false
        }
        configuration.state.displayText = text
        lastText = text
        return true
    }

    @discardableResult
    private func updateText(_ text: String, textField: NSTextField) -> Bool {
        defer { isUserEditing = false }
        if isUserEditing || lastText == text {
            return false
        }
        let attributed = NSAttributedString(string: text)
        if let editor = textField.currentEditor() as? NSTextView,
           let storage = editor.textStorage {
            _ = editor.performValidatedReplacement(in: storage.range, with: attributed)
        } else {
            textField.stringValue = attributed.string
        }
        lastText = text
        return true
    }

    var triggerSubmission: TriggerSubmitAction? {
        environment?.triggerSubmission
    }

    var sourceTriggers: SubmitTriggers {
        .text
    }

    var shouldReceiveEditChangeEvents: Bool {
        guard let host = nsTextField?.enclosingViewRendererHost,
              let focusBridge = host.viewGraph.environment.focusBridge else {
            return true
        }
        return !focusBridge.ignoreTextFocusEvents
    }

    @objc
    func controlAction(sender: NSTextField) {
        configuration.state.submit()
        if !updateTriggersIfNeeded(),
           let window = sender.window,
           let event = window.currentEvent,
           event.isNewLineOrReturn,
           !event.modifierFlags.contains(.option) {
            _ = window.performKeyEquivalent(with: event)
        }
    }

    @objc
    func controlTextDidBeginEditing(_ notification: Notification) {
        guard shouldReceiveEditChangeEvents else {
            return
        }
        let configuration = configuration
        let hasMenuIndicator = trailingAccessory == .menuIndicator
        Update.enqueueAction(reason: nil) {
            configuration.state.deprecatedActions?.editingChanged(true)
            configuration.state.isEditing = true
            configuration.state.isPresentingSuggestions =
                hasMenuIndicator ? false : (configuration.state.hasSuggestions == true)
        }
    }

    @objc
    func controlTextDidChange(_ notification: Notification) {
        guard let textField = notification.object as? NSTextField else {
            return
        }
        isUserEditing = true
        let appKitField = textField as? AppKitTextField
        if let fieldEditor = notification.userInfo?["NSFieldEditor"] as? NSTextView,
           let layoutManager = fieldEditor.textLayoutManager,
           let documentRange = fieldEditor.textContentStorage?.documentRange,
           fieldEditor.hasMarkedText() {
            layoutManager.ensureLayout(for: documentRange)
            let usageWidth = layoutManager.usageBoundsForTextContainer.width
            let insetWidth = fieldEditor.textContainerInset.width
            let lineFragmentPadding = layoutManager.textContainer?.lineFragmentPadding ?? 0
            if let appKitField {
                let idealWidth = ceil(usageWidth) + insetWidth + lineFragmentPadding
                if idealWidth > 0, appKitField.cachedIdealWidth != idealWidth {
                    appKitField.cachedIdealWidth = idealWidth
                    appKitField.invalidateIntrinsicContentSize()
                }
            }
            return
        }
        let changed = updateText(textField.stringValue)
        if changed, let appKitField, let cell = appKitField.cell {
            let idealWidth = cell.cellSize.width
            if idealWidth > 0, appKitField.cachedIdealWidth != idealWidth {
                appKitField.cachedIdealWidth = idealWidth
                appKitField.invalidateIntrinsicContentSize()
            }
        }
    }

    @objc
    func controlTextDidEndEditing(_ notification: Notification) {
        guard shouldReceiveEditChangeEvents,
              let textField = notification.object as? NSTextField else {
            return
        }
        isUserEditing = false
        let currentString = textField.stringValue
        if currentString != configuration.state.displayText {
            _ = updateText(configuration.state.displayText, textField: textField)
        }
        let configuration = configuration
        Update.enqueueAction(reason: nil) {
            configuration.state.endEditing()
        }
    }

    @objc
    func textViewDidChangeSelection(_ notification: Notification) {
        guard !isViewUpdating,
              let textView = notification.object as? NSTextView,
              let selectionBinding = configuration.selection,
              let newSelection = textView.textSelection else {
            return
        }
        Update.enqueueAction(reason: nil) {
            var transaction = Transaction.current
            transaction.suppressImplicitUndo = true
            withTransaction(transaction) {
                if selectionBinding.wrappedValue == nil {
                    selectionBinding.wrappedValue = newSelection
                } else {
                    selectionBinding.wrappedValue?.indices = newSelection.indices
                }
                let affinity = TextSelectionAffinity(textView.selectionAffinity)
                if selectionBinding.wrappedValue?.affinity != affinity {
                    selectionBinding.wrappedValue?.affinity = affinity
                }
            }
        }
    }

    func textFieldDidCancel(_ textField: any AppKitSuggestionsTextField) -> Bool {
        guard shouldReceiveEditChangeEvents,
              configuration.state.isPresentingSuggestions else {
            return false
        }
        Update.dispatchImmediately(reason: nil) {
            self.configuration.state.isPresentingSuggestions = false
        }
        return true
    }

    func textFieldShouldPresentSuggestions(_ textField: any AppKitSuggestionsTextField) -> Bool {
        guard configuration.state.hasSuggestions == true else {
            return false
        }
        Update.dispatchImmediately(reason: nil) {
            self.configuration.state.isPresentingSuggestions = true
        }
        return true
    }

    func textFieldShouldDismissSuggestions(_ textField: any AppKitSuggestionsTextField) {
        guard shouldReceiveEditChangeEvents else {
            return
        }
        Update.dispatchImmediately(reason: nil) {
            self.configuration.state.isPresentingSuggestions = false
        }
    }

    func textFieldDidCommitSelection(_ textField: any AppKitSuggestionsTextField, allowEnd: Bool) {
        guard shouldReceiveEditChangeEvents else {
            return
        }
        Update.dispatchImmediately(reason: nil) {
            self.configuration.state.isPresentingSuggestions = false
        }
        if allowEnd {
            _ = updateTriggersIfNeeded()
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - _SystemTextFieldCell

private class _SystemTextFieldCell: NSTextFieldCell, AppKitTextFieldCell {
    var trailingInset: CGFloat = 0
    var insertsNewLineOnReturn: Bool = false
    var selectionTintColor: NSColor?
    var disableAutocorrection: Bool? {
        didSet {
            if let fieldEditor = controlView?.window?.fieldEditor(false, for: controlView) as? NSTextView {
                fieldEditor.isAutomaticSpellingCorrectionEnabled = disableAutocorrection.map { !$0 }
                    ?? NSSpellChecker.isAutomaticSpellingCorrectionEnabled
            }
        }
    }

    override var wantsNotificationForMarkedText: Bool {
        true
    }

    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        var bounds = rect
        if trailingInset > 0 {
            if userInterfaceLayoutDirection == .rightToLeft {
                bounds.origin.x += trailingInset
            }
            bounds.size.width = max(0, bounds.size.width - trailingInset)
        }
        return super.drawingRect(forBounds: bounds)
    }

    override func setUpFieldEditorAttributes(_ textObj: NSText) -> NSText {
        _ = super.setUpFieldEditorAttributes(textObj)
        let fieldEditor = textObj as! _SystemTextFieldFieldEditor
        fieldEditor.usesFontPanel = false
        fieldEditor.allowsCharacterPickerTouchBarItem = false
        fieldEditor.isAutomaticSpellingCorrectionEnabled = disableAutocorrection.map { !$0 }
            ?? NSSpellChecker.isAutomaticSpellingCorrectionEnabled
        if let textContainer = fieldEditor.textLayoutManager?.textContainer {
            if !wraps, !isScrollable, lineBreakMode == .byClipping {
                textContainer.widthTracksTextView = true
                textContainer.size.width = 2_777_777.0
            } else {
                textContainer.widthTracksTextView = false
            }
        }
        fieldEditor.insertsNewLineOnReturn = insertsNewLineOnReturn
        fieldEditor.insertionPointColor = selectionTintColor
        fieldEditor.selectedTextAttributes = [
            .backgroundColor: selectionTintColor?._colorForSelectedTextBackground()
                ?? NSColor.selectedTextBackgroundColor,
        ]
        return fieldEditor
    }

    override func accessibilityAttributeNames() -> [NSAccessibility.Attribute] {
        var names = super.accessibilityAttributeNames()
        names.append(.placeholderAttributedDescription)
        return names
    }

    override func fieldEditor(for controlView: NSView) -> NSTextView? {
        if Self.fieldEditor == nil {
            Self.fieldEditor = _SystemTextFieldFieldEditor.fieldEditor()
        }
        return Self.fieldEditor
    }

    static var fieldEditor: NSTextView?
}

// MARK: - AppKitSuggestionsTextField

protocol AppKitSuggestionsTextField: NSTextField {
    var swiftUIDelegate: (any AppKitSuggestionsTextFieldDelegate)? { get set }
    var suggestionsBridge: AppKitTextInputSuggestionsBridge { get }
}

// MARK: - AppKitSuggestionsTextFieldDelegate

protocol AppKitSuggestionsTextFieldDelegate: NSTextFieldDelegate {
    func textFieldDidCancel(_ textField: any AppKitSuggestionsTextField) -> Bool
    func textFieldShouldPresentSuggestions(_ textField: any AppKitSuggestionsTextField) -> Bool
    func textFieldShouldDismissSuggestions(_ textField: any AppKitSuggestionsTextField)
    func textFieldDidCommitSelection(_ textField: any AppKitSuggestionsTextField, allowEnd: Bool)
}

// MARK: - AppKitTextField

class AppKitTextField: NSTextField, AcceptsFirstMouseCustomizing, VerticalTextField, AppKitSuggestionsTextField {
    weak var swiftUIDelegate: (any AppKitSuggestionsTextFieldDelegate)?
    let suggestionsBridge: AppKitTextInputSuggestionsBridge = AppKitTextInputSuggestionsBridge()
    var selectionStorage: WeakSelectionBasedStorage<TextSelection>?
    var cachedIdealWidth: CGFloat?
    var upperLimit: CGFloat?
    var lowerLimit: CGFloat?
    var delegateFocusEffect: Bool = false
    var customAcceptsFirstMouse: Bool?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        suggestionsBridge.windowBridge.textField = self
    }

    required init?(coder: NSCoder) {
        fatalError()
    }

    override var debugDescription: String {
        "Bordered: \(isBordered), bezeled: \(isBezeled), bezel: \(bezelStyle)"
    }

    var trailingInset: CGFloat {
        get {
            (cell as? _SystemTextFieldCell)?.trailingInset ?? 0
        }
        set {
            guard let cell = cell as? _SystemTextFieldCell, cell.trailingInset != newValue else {
                return
            }
            cell.trailingInset = newValue
            updateCellInside(cell)
        }
    }

    override func designatedFocusRing() -> NSView? {
        delegateFocusEffect ? nil : super.designatedFocusRing()
    }

    @objc(textView:menu:forEvent:atIndex:)
    func textView(_ view: NSTextView, menu: NSMenu, for event: NSEvent, at charIndex: Int) -> NSMenu? {
        guard let selectionStorage else {
            return menu
        }
        return view.resolvedMenuForSelection(base: menu, storage: selectionStorage)
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        suggestionsBridge.textField(self, willMoveToWindow: newWindow)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        if ResponderBasedHitTesting.isEnabled {
            return customAcceptsFirstMouse ?? super.acceptsFirstMouse(for: event)
        }
        return effectiveAcceptsFirstMouse ?? super.acceptsFirstMouse(for: event)
    }

    override func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        suggestionsBridge.textView(textView, doCommandBy: commandSelector)
    }

    override func accessibilitySharedFocusElements() -> [Any]? {
        suggestionsBridge.accessibilitySharedFocusElements
    }

    override class var cellClass: AnyClass? {
        get { _SystemTextFieldCell.self }
        set {}
    }

    var controlPadding: CGFloat {
        (cell as? _SystemTextFieldCell)?._bezelCellSizeHeightPadding() ?? 0
    }

    func heightThatFits(_ size: CGSize) -> CGFloat {
        cell?.cellSize(forBounds: CGRect(origin: .zero, size: size)).height ?? 0
    }
}

// MARK: - AppKitSecureTextField

class AppKitSecureTextField: NSSecureTextField, AcceptsFirstMouseCustomizing, AppKitSuggestionsTextField {
    weak var swiftUIDelegate: (any AppKitSuggestionsTextFieldDelegate)?
    let suggestionsBridge: AppKitTextInputSuggestionsBridge = AppKitTextInputSuggestionsBridge()
    var delegateFocusEffect: Bool = false
    var customAcceptsFirstMouse: Bool?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        suggestionsBridge.windowBridge.textField = self
    }

    required init?(coder: NSCoder) {
        fatalError()
    }

    override func designatedFocusRing() -> NSView? {
        delegateFocusEffect ? nil : super.designatedFocusRing()
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        suggestionsBridge.textField(self, willMoveToWindow: newWindow)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        if ResponderBasedHitTesting.isEnabled {
            return customAcceptsFirstMouse ?? super.acceptsFirstMouse(for: event)
        }
        return effectiveAcceptsFirstMouse ?? super.acceptsFirstMouse(for: event)
    }

    override func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        suggestionsBridge.textView(textView, doCommandBy: commandSelector)
    }

    override func accessibilitySharedFocusElements() -> [Any]? {
        suggestionsBridge.accessibilitySharedFocusElements
    }
}

// MARK: - _SystemTextFieldFieldEditor

private class _SystemTextFieldFieldEditor: NSTextView {
    var insertsNewLineOnReturn: Bool = false

    override var allowsCharacterPickerTouchBarItem: Bool {
        get { false }
        set {}
    }

    override var usesFontPanel: Bool {
        get { false }
        set {}
    }

    override func doCommand(by selector: Selector) {
        if insertsNewLineOnReturn, selector == #selector(insertNewline(_:)) {
            insertNewlineIgnoringFieldEditor(self)
            return
        }
        super.doCommand(by: selector)
    }
}

// MARK: - BorderStyle

enum BorderStyle: Equatable, Hashable {
    case plain
    case squareBorder
    case roundedBorder
}

// MARK: - Style BodyContents

extension SquareBorderTextFieldStyle {
    struct BodyContent: View {
        var configuration: TextField<_TextFieldStyleLabel>

        var body: some View {
            SystemTextField(configuration: configuration, borderStyle: .squareBorder)
        }
    }
}

extension PlainTextFieldStyle {
    struct BodyContent: View {
        var configuration: TextField<_TextFieldStyleLabel>

        var body: some View {
            SystemTextField(configuration: configuration, borderStyle: .plain)
                .alignmentGuide(.leadingText) { $0[.leading] }
        }
    }
}

extension RoundedBorderTextFieldStyle {
    struct BodyContent: View {
        var configuration: TextField<_TextFieldStyleLabel>

        var body: some View {
            SystemTextField(configuration: configuration, borderStyle: .roundedBorder)
        }
    }
}

// MARK: - AutomaticBorderTextFieldStyle

struct AutomaticBorderTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<_TextFieldStyleLabel>) -> some View {
        BodyContent(configuration: configuration)
    }

    struct BodyContent: View {
        var configuration: TextField<_TextFieldStyleLabel>
        @Environment(\.menuIndicatorVisibility) var indicatorVisibility

        var body: some View {
            StaticIf(HasTextInputSuggestions.self) {
                SystemTextField(
                    configuration: configuration,
                    borderStyle: indicatorVisibility == .visible ? .roundedBorder : .squareBorder
                )
            } else: {
                SystemTextField(configuration: configuration, borderStyle: .squareBorder)
            }
        }
    }
}

// MARK: - TextFieldAccessory

enum TextFieldAccessory: Equatable, Hashable {
    struct Key: EnvironmentKey {
        static let defaultValue: TextFieldAccessory? = nil
    }

    case stepper
    case menuIndicator

    func measureWidth(appearance: NSAppearance, environment: EnvironmentValues) -> CGFloat {
        switch self {
        case .menuIndicator:
            let definition = ComboBoxIndicatorWidgetDefinition(
                variant: .normal,
                isPressed: false,
                isEnabled: true,
                appearsActive: true,
                displayScale: environment.displayScale,
                controlSize: environment.controlSize,
                layoutDirection: .leftToRight
            )
            return definition.metrics.size.width + 3.0
        case .stepper:
            #if OPENSWIFTUI_LINK_COREUI
            let options: [AnyHashable: Any] = [
                kCUIWidgetKey as String: kCUIWidgetButtonLittleArrows as String,
                kCUIStateKey as String: kCUIStateActive as String,
                kCUISizeKey as String: kCUISizeRegular as String,
                kCUIVariantKey as String: kCUIVariantForm as String,
            ]
            #else
            let options: [AnyHashable: Any] = [
                "widget": "littlearrows",
                "state": "normal",
                "size": "regular",
                "kCUIVariantKey": "kCUIVariantForm",
            ]
            #endif
            return appearance._frameSize(forWidget: options).width
                - appearance._alignmentRectInsets(forWidget: options).right
        }
    }
}

extension EnvironmentValues {
    var textFieldAccessory: TextFieldAccessory? {
        get { self[TextFieldAccessory.Key.self] }
        set { self[TextFieldAccessory.Key.self] = newValue }
    }
}

// MARK: - SystemTextField

private struct SystemTextField: View {
    var configuration: TextField<_TextFieldStyleLabel>
    var borderStyle: BorderStyle
    @FocusState private var isFocused: Bool
    @Environment(\.menuIndicatorVisibility) private var indicatorVisibility

    var body: some View {
        LabeledContent {
            PrimitiveSystemTextField(configuration: configuration, borderStyle: borderStyle)
        } label: {
            StaticIf(HasTextFieldLabelDisplayMode<LeadingFieldTextFieldLabelDisplayMode>.self) {
                _TextFieldStyleLabel()
            } else: {
                EmptyView()
            }
        }
        .modifier(
            LabelsHiddenModifier()
                .requiring(HasTextFieldLabelDisplayMode<LeadingFieldTextFieldLabelDisplayMode>.Inverted.self)
        )
        .spacing(Spacing())
        .focused($isFocused)
        .onChange(of: isFocused) { _, isFocused in
            if isFocused {
                configuration.state.deprecatedActions?.editingChanged(true)
                configuration.state.isEditing = true
                configuration.state.isPresentingSuggestions =
                    indicatorVisibility == .visible ? false : (configuration.state.hasSuggestions == true)
            } else {
                configuration.state.submit()
            }
        }
        .modifier(_AlignmentLayout(horizontal: .center))
        .environment(\.inputText, configuration.$text)
        .modifier(
            ApplyMenuIndicatorAccessoryModifier(
                overlay: borderStyle != .plain,
                configuration: configuration
            )
        )
    }
}

// MARK: - PrimitiveSystemTextField

private struct PrimitiveSystemTextField: PrimitiveView, UnaryView {
    struct MakeRepresentable: Rule {
        @Attribute var configuration: TextField<_TextFieldStyleLabel>
        @Attribute var borderStyle: BorderStyle
        var selectionStorage: WeakSelectionBasedStorage<TextSelection>

        var value: ResolvedSystemTextField {
            ResolvedSystemTextField(
                configuration: configuration,
                borderStyle: borderStyle,
                selectionStorage: selectionStorage
            )
        }
    }

    var configuration: TextField<_TextFieldStyleLabel>
    var borderStyle: BorderStyle

    static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        let storage = inputs.base.selectionStorage(forType: TextSelection.self)
        let selectionStorage = WeakSelectionBasedStorage(storage)
        let representable = MakeRepresentable(
            configuration: view[offset: { .of(&$0.configuration) }].value,
            borderStyle: view[offset: { .of(&$0.borderStyle) }].value,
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
    var configuration: TextField<_TextFieldStyleLabel>
    var borderStyle: BorderStyle
    var selectionStorage: WeakSelectionBasedStorage<TextSelection>

    var body: some View {
        PlatformItemsReader(for: TextPlatformItemsStrategy()) { label in
            StaticIf(HasTextInputSuggestions.self) {
                SearchFieldConfiguration.Suggestions().bindInputs { suggestions in
                    _adaptorView(label: label, suggestions: suggestions)
                }
            } else: {
                _adaptorView(label: label, suggestions: nil)
            }
        } source: {
            StaticIf(HasTextFieldLabelDisplayMode<AutomaticTextFieldLabelDisplayMode>.self) {
                automaticPromptSource
            } else: {
                StaticIf(HasTextFieldLabelDisplayMode<LeadingFieldTextFieldLabelDisplayMode>.self) {
                    leadingPromptSource
                } else: {
                    _TextFieldStyleLabel()
                }
            }
        }
    }

    @ViewBuilder
    private var automaticPromptSource: some View {
        if let prompt = configuration.prompt {
            prompt
        } else {
            _TextFieldStyleLabel()
        }
    }

    @ViewBuilder
    private var leadingPromptSource: some View {
        configuration.prompt
    }

    @ViewBuilder
    func _adaptorView(label: PlatformItem, suggestions: BoundInputsView?) -> some View {
        if configuration.isSecure {
            SecureFieldAdaptor(
                configuration: configuration,
                suggestionsView: suggestions,
                borderStyle: borderStyle,
                label: label
            )
        } else {
            PlatformTextFieldAdaptor(
                configuration: configuration,
                selectionStorage: selectionStorage,
                suggestionsView: suggestions,
                borderStyle: borderStyle,
                label: label
            )
        }
    }
}

// MARK: - PlatformTextFieldAdaptor

private struct PlatformTextFieldAdaptor: NSViewRepresentable {
    var configuration: TextField<_TextFieldStyleLabel>
    var selectionStorage: WeakSelectionBasedStorage<TextSelection>
    var suggestionsView: BoundInputsView?
    var borderStyle: BorderStyle
    var label: PlatformItem
    @Environment(\.delegatesFocusEffect) private var delegatesFocusEffect
    @Environment(\.allowsWindowActivationEvents) private var acceptsFirstMouse

    func makeCoordinator() -> PlatformTextFieldCoordinator {
        PlatformTextFieldCoordinator(configuration: configuration)
    }

    func makeNSView(context: Context) -> AppKitTextField {
        let textField = AppKitTextField(string: "")
        textField.selectionStorage = selectionStorage
        context.coordinator.configure(textField: textField)
        return textField
    }

    func updateNSView(_ nsView: AppKitTextField, context: Context) {
        let coordinator = context.coordinator
        coordinator.configuration = configuration
        coordinator.borderStyle = borderStyle
        coordinator.environment = context.environment
        coordinator.label = label
        if suggestionsView != nil || coordinator.suggestionsView != nil {
            coordinator.suggestionsView = suggestionsView
        }
        coordinator.update()
        nsView.selectionStorage = selectionStorage
        nsView.updateLimits(environment: context.environment, axis: configuration.axis)
        nsView.delegateFocusEffect = delegatesFocusEffect
        nsView.customAcceptsFirstMouse = acceptsFirstMouse
    }

    static func dismantleNSView(_ nsView: AppKitTextField, coordinator: PlatformTextFieldCoordinator) {
        coordinator.dismantle()
    }

    func _overrideSizeThatFits(
        _ size: inout CGSize,
        in proposedSize: _ProposedSize,
        nsView: AppKitTextField
    ) {
        if proposedSize.width == nil {
            if let idealWidth = nsView.cachedIdealWidth {
                size.width = idealWidth
            } else if let cell = nsView.cell {
                size.width = cell.cellSize.width
            }
        }
        if isLinkedOnOrAfter(.v4), borderStyle != .roundedBorder {
            nsView.updateVerticalSize(
                &size,
                in: proposedSize,
                text: configuration.state.displayText,
                measureText: configuration.axis == .vertical
            )
        }
    }
}

// MARK: - SecureFieldAdaptor

private struct SecureFieldAdaptor: NSViewRepresentable {
    var configuration: TextField<_TextFieldStyleLabel>
    var suggestionsView: BoundInputsView?
    var borderStyle: BorderStyle
    var label: PlatformItem
    @Environment(\.delegatesFocusEffect) private var delegatesFocusEffect
    @Environment(\.allowsWindowActivationEvents) private var acceptsFirstMouse

    func makeCoordinator() -> PlatformTextFieldCoordinator {
        PlatformTextFieldCoordinator(configuration: configuration)
    }

    func makeNSView(context: Context) -> AppKitSecureTextField {
        let textField = AppKitSecureTextField(string: "")
        context.coordinator.configure(textField: textField)
        return textField
    }

    func updateNSView(_ nsView: AppKitSecureTextField, context: Context) {
        let coordinator = context.coordinator
        coordinator.configuration = configuration
        coordinator.borderStyle = borderStyle
        coordinator.environment = context.environment
        coordinator.label = label
        if suggestionsView != nil || coordinator.suggestionsView != nil {
            coordinator.suggestionsView = suggestionsView
        }
        coordinator.update()
        nsView.delegateFocusEffect = delegatesFocusEffect
        nsView.customAcceptsFirstMouse = acceptsFirstMouse
    }

    static func dismantleNSView(_ nsView: AppKitSecureTextField, coordinator: PlatformTextFieldCoordinator) {
        coordinator.dismantle()
    }
}
#endif
