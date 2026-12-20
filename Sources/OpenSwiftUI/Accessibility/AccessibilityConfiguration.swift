//
//  AccessibilityConfiguration.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 0D3243EDC3DD4D641848661DCC354D4B (SwiftUI)

@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - AccessibilityConfigurationModifier

protocol AccessibilityConfigurationModifier {
    associatedtype Configuration = Never
    associatedtype Body
    associatedtype Content

    var configuration: Configuration { get }
    func body(content: Self.Content) -> Self.Body
}

extension AccessibilityConfigurationModifier where Configuration == Never {
    var configuration: Configuration { _openSwiftUIBaseClassAbstractMethod() }
}

// MARK: - AccessibilityTraitsModifier

struct AccessibilityTraitsModifier<Content: View>: AccessibilityConfigurationModifier {
    var traits: AccessibilityTraitSet

    init(traits: AccessibilityTraitSet) {
        self.traits = traits
    }

    func body(content: Content) -> some View {
        content
            .accessibilityCaptureViewResponders()
            .modifier(ChildModifier(traits: traits))
            .accessibilityIgnoreViewResponders()
    }

    private struct ChildModifier: AccessibilityViewModifier {
        var traits: AccessibilityTraitSet

        static var options: AccessibilityModifierOptions { [] }

        func willCreateNode(for nodes: [AccessibilityNode]) -> Bool {
            false
        }

        func initialAttachment(for nodes: [AccessibilityNode]) -> AccessibilityAttachment {
            AccessibilityAttachment()
        }

        func updatedAttachment(
            for token: AccessibilityAttachmentToken,
            nodes: [AccessibilityNode],
            atIndex index: Int
        ) -> AccessibilityAttachment {
            guard index == 0 else {
                return .properties(AccessibilityProperties())
            }
            return .properties(AccessibilityProperties(
                AccessibilityProperties.TraitsKey.self,
                .init(implying: traits)
            ))
        }

        func createOrUpdateNode(
            viewRendererHost: (any ViewRendererHost)?,
            existingNode: AccessibilityNode?
        ) -> AccessibilityNode {
            existingNode ?? AccessibilityNode(viewRendererHost: viewRendererHost, isFromDisplayList: false)
        }

        static func makeAccessibilityViewModifier(
            modifier: _GraphValue<Self>,
            inputs: _ViewInputs,
            body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
        ) -> _ViewOutputs {
            body(_Graph(), inputs)
        }

        var supportsPlaceholders: Bool { false }
    }
}

// MARK: - AccessibilityLabelModifier

struct AccessibilityLabelModifier<Content: View>: AccessibilityConfigurationModifier {
    init() {
        _openSwiftUIEmptyStub()
    }

    func body(content: Content) -> some View {
        content
            .accessibilityCaptureViewResponders()
            .modifier(ChildModifier())
            .accessibilityIgnoreViewResponders()
    }

    private struct ChildModifier: AccessibilityViewModifier {
        let properties: AccessibilityProperties

        init() {
            properties = AccessibilityProperties(
                AccessibilityProperties.TraitsKey.self,
                .init(adding: .isLabel)
            )
        }

        static var options: AccessibilityModifierOptions { [] }

        func willCreateNode(for nodes: [AccessibilityNode]) -> Bool {
            false
        }

        func initialAttachment(for nodes: [AccessibilityNode]) -> AccessibilityAttachment {
            AccessibilityAttachment()
        }

        func updatedAttachment(
            for token: AccessibilityAttachmentToken,
            nodes: [AccessibilityNode],
            atIndex index: Int
        ) -> AccessibilityAttachment {
            .properties(properties)
        }

        func createOrUpdateNode(
            viewRendererHost: (any ViewRendererHost)?,
            existingNode: AccessibilityNode?
        ) -> AccessibilityNode {
            existingNode ?? AccessibilityNode(viewRendererHost: viewRendererHost, isFromDisplayList: false)
        }

        static func makeAccessibilityViewModifier(
            modifier: _GraphValue<Self>,
            inputs: _ViewInputs,
            body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
        ) -> _ViewOutputs {
            body(_Graph(), inputs)
        }

        var supportsPlaceholders: Bool { false }
    }
}

// MARK: - AccessibilityStepperModifier

struct AccessibilityStepperModifier<Content>: AccessibilityConfigurationModifier where Content: View {
    var base: AccessibilityAdjustableModifier<Content, AccessibilityStepperValue>

    init(_ configuration: StepperStyleConfiguration, value: AccessibilityBoundedNumber?) {
        base = AccessibilityAdjustableModifier(configuration: .init(
            value: value.map { AccessibilityStepperValue($0) },
            continuous: false,
            onIncrement: configuration.onIncrement,
            onDecrement: configuration.onDecrement,
            onSet: { number in
                guard let value else {
                    return
                }
                let delta = number.value.doubleValue - value.value.doubleValue
                let count = Int(abs((delta / (value.step?.doubleValue ?? 1)).rounded()))
                for _ in 0 ..< count {
                    if delta > 0 {
                        configuration.onIncrement?()
                    } else {
                        configuration.onDecrement?()
                    }
                }
            },
            onEditingChanged: configuration.onEditingChanged
        ))
    }

    func body(content: Content) -> some View {
        base.body(content: content)
    }
}

// MARK: - AccessibilityAdjustableModifier

struct AccessibilityAdjustableModifier<Content, Value>: AccessibilityConfigurationModifier where Content: View, Value: AccessibilityValue, Value: Codable {
    struct Configuration {
        var value: Value?

        var continuous: Bool

        var onIncrement: (() -> Void)?

        var onDecrement: (() -> Void)?

        var onSet: (AccessibilityNumber) -> Void

        var onEditingChanged: (Bool) -> Void
    }

    var configuration: Configuration

    func body(content: Content) -> some View {
        var view = content.accessibilityAction(
            AccessibilityAdjustableAction(continuous: configuration.continuous)
        ) { direction -> AccessibilityActionResult in
            configuration.onEditingChanged(true)
            switch direction {
            case .increment: configuration.onIncrement?()
            case .decrement: configuration.onDecrement?()
            }
            configuration.onEditingChanged(false)
            return .success
        }
        if let value = configuration.value {
            view = view
                .accessibilityValue(AccessibilityValueStorage(value))
                .accessibilitySetValueAction { number in
                    configuration.onEditingChanged(true)
                    configuration.onSet(number)
                    configuration.onEditingChanged(false)
                }
        }
        return view
    }
}

// TODO: AccessibilityNavigationLinkButtonModifier
// TODO: AccessibilityNavigationLinkButtonModifier.Representable

// MARK: - AccessibilityLinkModifier

struct AccessibilityLinkModifier<Content: View>: AccessibilityConfigurationModifier {
    struct Configuration {
        var destination: LinkDestination
        var isArchive: Bool
    }

    var configuration: Configuration

    init(_ destination: LinkDestination, isArchive: Bool) {
        configuration = Configuration(destination: destination, isArchive: isArchive)
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        if configuration.isArchive {
            content
                .accessibilityIgnoreViewResponders()
                .accessibilityCombinedElement(options: .includeHiddenChild, ignoredTraits: [.isImage, .isStaticText])
                .accessibilityAddTraits(.isButton)
                .accessibilityRemoveTraits(.isLink)
        } else {
            content
                .accessibility(AccessibilityProperties.LinkDestinationKey.self, configuration.destination.configuration)
                .accessibilityAddTraits(.isLink)
        }
    }
}

// MARK: - AccessibilitySliderModifier

struct AccessibilitySliderModifier<Content>: AccessibilityConfigurationModifier where Content: View {
    var base: AccessibilityAdjustableModifier<Content, AccessibilitySliderValue>

    init(_ configuration: SliderStyleConfiguration, value: AccessibilityBoundedNumber?) {
        base = AccessibilityAdjustableModifier(configuration: .init(
            value: value.map { AccessibilitySliderValue($0) },
            continuous: true,
            onIncrement: {
                configuration.value = (configuration.value + configuration.skipDistance).clamped(to: 0 ... 1)
            },
            onDecrement: {
                configuration.value = (configuration.value - configuration.skipDistance).clamped(to: 0 ... 1)
            },
            onSet: { number in
                guard let value,
                      let minValue = value.minValue?.doubleValue,
                      let maxValue = value.maxValue?.doubleValue else {
                    return
                }
                var newValue = number.value.doubleValue
                if let step = value.step {
                    newValue.round(.toNearestOrAwayFromZero, toMultipleOf: step.doubleValue)
                }
                configuration.value = (newValue - minValue) / (maxValue - minValue)
            },
            onEditingChanged: configuration.onEditingChanged
        ))
    }

    func body(content: Content) -> some View {
        base.body(content: content)
    }
}

// MARK: - AccessibilityGroupBoxLabelModifier

struct AccessibilityGroupBoxLabelModifier<Content: View>: AccessibilityConfigurationModifier {
    var namespace: Namespace.ID

    func body(content: Content) -> some View {
        content
            .accessibilityCombinedElement(options: [], ignoredTraits: [])
            .accessibilityAddTraits(.isHeader)
            .accessibilityLabeledPair(role: .label, id: "groupBox", in: namespace)
    }
}

// MARK: - AccessibilityGroupBoxContentModifier

struct AccessibilityGroupBoxContentModifier<Content: View>: AccessibilityConfigurationModifier {
    var namespace: Namespace.ID

    func body(content: Content) -> some View {
        content.accessibilityLabeledPair(role: .content, id: "groupBox", in: namespace)
    }
}

#if os(macOS)
// MARK: - AccessibilityRadioGroupModifier

struct AccessibilityRadioGroupModifier<Content>: AccessibilityConfigurationModifier where Content: View {
    func body(content: Content) -> some View {
        content
            .accessibilityAddTraits(.isRadioButton)
            ._accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isRadioGroup)
    }
}
#endif

// TODO: AccessibilityDisclosureModifier
// TODO: AccessibilityTableCellModifier
// TODO: AccessibilityListCoreCellModifier
// MARK: - AccessibilityDefaultActionRepresentableConfiguration

struct AccessibilityDefaultActionRepresentableConfiguration<Content: View>: AccessibilityConfigurationModifier {
    let action: () -> Void
    let intent: AppIntentAction?
    let label: PrimitiveButtonStyleConfiguration.Label

    func body(content: Content) -> some View {
        content.accessibilityAttachment(content: label) { tree in
            let properties = tree.attachment?.properties
            let label = properties?.labelStorage?.texts.first
            let image = properties?.images.first
            let resolvedAction: AnyAccessibilityAction
            if let intent {
                resolvedAction = AnyAccessibilityAction(
                    AccessibilityAppIntentHandler(
                        action: AccessibilityAppIntentAction(kind: .default, intent: intent),
                        category: nil,
                        label: label,
                        image: image,
                        supportsEncoding: true
                    ),
                    bridged: true
                )
            } else {
                resolvedAction = AnyAccessibilityAction(
                    action: AccessibilityVoidAction(kind: .default),
                    label: label,
                    image: image,
                    handler: {
                        action()
                        return .success
                    },
                    bridged: true
                )
            }
            tree = .leaf(AccessibilityAttachment(properties: AccessibilityProperties(
                AccessibilityProperties.ActionsKey.self,
                [resolvedAction]
            )))
        }
    }
}

// MARK: - AccessibilityButtonModifier

struct AccessibilityButtonModifier<Content: View>: AccessibilityConfigurationModifier {
    struct Configuration {
        var trigger: () -> Void
        var intent: AppIntentAction?
        var label: PrimitiveButtonStyleConfiguration.Label
    }

    var configuration: Configuration

    func body(content: Content) -> some View {
        content.staticIf(
            NavigationButtonInput.self,
            trueModifier: {
                $0.accessibilityConfiguration(Attachment(
                    configuration: configuration,
                    supportsDefaultAction: false
                ))
            },
            falseModifier: {
                $0.staticIf(
                    context: AccessibilityRepresentableStyleContext(),
                    trueModifier: {
                        $0.modifier(Representable(configuration: configuration))
                    },
                    falseModifier: {
                        $0.accessibilityConfiguration(Attachment(
                            configuration: configuration,
                            supportsDefaultAction: true
                        ))
                    }
                )
            }
        )
        .accessibilityShowsLargeContentViewer(.placeholder) {
            configuration.label
        }
    }

    private struct Attachment<AttachmentContent: View>: AccessibilityConfigurationModifier {
        var configuration: Configuration
        var supportsDefaultAction: Bool

        var accessibilityActions: [AnyAccessibilityAction] {
            guard supportsDefaultAction else {
                return []
            }
            if let intent = configuration.intent {
                return [AnyAccessibilityAction(
                    AccessibilityAppIntentHandler(
                        action: AccessibilityAppIntentAction(kind: .default, intent: intent),
                        category: nil,
                        label: nil,
                        image: nil,
                        supportsEncoding: false
                    ),
                    bridged: true
                )]
            }
            return [AnyAccessibilityAction(
                action: AccessibilityVoidAction(kind: .default),
                label: nil,
                image: nil,
                handler: {
                    configuration.trigger()
                    return .success
                },
                bridged: false
            )]
        }

        func body(content: AttachmentContent) -> some View {
            content
                .accessibilityCombinedElement(
                    options: [.allActionsCustom, .includeHiddenChild],
                    ignoredTraits: [.isImage, .isStaticText]
                )
                .accessibilityAddTraits(.isButton)
                .update(AccessibilityProperties.ActionsKey.self, combining: accessibilityActions)
        }
    }

    private struct Representable: ViewModifier {
        var configuration: Configuration

        func body(content: Representable.Content) -> some View {
            content
                .accessibilityConfiguration(Attachment(
                    configuration: configuration,
                    supportsDefaultAction: false
                ))
                .accessibilityConfiguration(AccessibilityDefaultActionRepresentableConfiguration(
                    action: configuration.trigger,
                    intent: configuration.intent,
                    label: configuration.label
                ))
        }
    }
}

// TODO: AccessibilityNavigationLinkButtonModifier.Attachment

// MARK: - AccessibilityToggleModifier

struct AccessibilityToggleModifier<Content: View>: AccessibilityConfigurationModifier {
    var configuration: ToggleStyleConfiguration

    func body(content: Content) -> some View {
        #if os(macOS)
        content
            .modifier(MacDefaultModifier(configuration: configuration))
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(AccessibilityValueStorage(AccessibilityToggleValue(configuration.toggleState), description: .empty))
        #else
        content
            .accessibilityCombinedElement(options: [.allActionsCustom, .includeHiddenChild], ignoredTraits: [.isImage, .isStaticText])
            .accessibilityActions(configuration.accessibilityActions)
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(AccessibilityValueStorage(AccessibilityToggleValue(configuration.toggleState), description: .empty))
            .staticIf(StyleContextAcceptsPredicate<AccessibilityRepresentableStyleContext>.self) {
                $0.modifier(RepresentationModifier(label: configuration.label, intent: configuration.appIntent))
            }
        #endif
    }

    #if os(macOS)
    private struct MacDefaultModifier: ViewModifier {
        var configuration: ToggleStyleConfiguration

        func body(content: MacDefaultModifier.Content) -> some View {
            StaticIf(StyleContextAcceptsPredicate<GroupedFormStyleContext>.Inverted.self) {
                content
                    .accessibilityCombinedElement(
                        options: [.reuseLabelNodes, .allActionsCustom, .includeHiddenChild],
                        ignoredTraits: [.isImage, .isStaticText]
                    )
                    .accessibilityActions(configuration.accessibilityActions)
                    .staticIf(StyleContextAcceptsPredicate<AccessibilityRepresentableStyleContext>.self) {
                        $0.modifier(RepresentationModifier(label: configuration.label, intent: configuration.appIntent))
                    }
            } else: {
                content.accessibilityCombinedElement(
                    options: [.reuseLabelNodes, .includeHiddenChild],
                    ignoredTraits: [.isImage, .isStaticText]
                )
            }
        }
    }
    #endif

    private struct RepresentationModifier<Label: View>: ViewModifier {
        var label: Label
        var intent: AppIntentAction?

        func body(content: RepresentationModifier.Content) -> some View {
            content.accessibilityAttachment(content: label) { tree in
                guard let intent else { return }
                let properties = tree.attachment?.properties
                let action = AnyAccessibilityAction(AccessibilityAppIntentHandler(
                    action: AccessibilityAppIntentAction(kind: .default, intent: intent),
                    category: nil,
                    label: properties?.labelStorage?.texts.first,
                    image: properties?.images.first,
                    supportsEncoding: true
                ), bridged: true)
                tree = .leaf(AccessibilityAttachment(properties: AccessibilityProperties(
                    AccessibilityProperties.ActionsKey.self, [action]
                )))
            }
        }
    }

    #if os(macOS)
    struct Radio: AccessibilityConfigurationModifier {
        struct Configuration {
            var isSelected: ToggleState
        }

        var configuration: Configuration

        init(_ state: ToggleState) {
            configuration = Configuration(isSelected: state)
        }

        func body(content: Content) -> some View {
            content
                .accessibilityCaptureViewResponders()
                .accessibilityAddTraits(.isRadioButton)
                .accessibilityAddTraits(configuration.isSelected == .on ? .isSelected : [])
                .accessibilityValue(AccessibilityToggleValue(configuration.isSelected))
                .accessibilityIgnoreViewResponders()
        }
    }
    #endif
}

// MARK: - ToggleStyleConfiguration + Accessibility

extension ToggleStyleConfiguration {
    fileprivate var appIntent: AppIntentAction? {
        switch effect {
        case let .appIntent(action): action
        case .binding: nil
        }
    }

    fileprivate var accessibilityActions: [AnyAccessibilityAction] {
        switch effect {
        case let .appIntent(action):
            [AnyAccessibilityAction(AccessibilityAppIntentHandler(
                action: AccessibilityAppIntentAction(kind: .default, intent: action),
                category: nil,
                label: nil,
                image: nil,
                supportsEncoding: false
            ), bridged: true)]
        case .binding:
            [AnyAccessibilityAction(action: AccessibilityVoidAction(kind: .default), label: nil, image: nil, handler: {
                isOn.toggle()
                return .success
            }, bridged: false)]
        }
    }
}

// TODO: AccessibilityBadgedViewNeedsValue

#if os(macOS)
// MARK: - AccessibilitySliderMarkModifier

struct AccessibilitySliderMarkModifier<Content, Value>: AccessibilityConfigurationModifier where Content: View, Value: BinaryFloatingPoint {
    struct Configuration {
        var marks: [SliderMark<Value>]?
        var bounds: ClosedRange<Value>
    }

    var configuration: Configuration

    func body(content: Content) -> some View {
        content.accessibility(AccessibilityProperties.CustomContentListKey.self, resolvedCustomContentList ?? [])
    }

    private var resolvedCustomContentList: [AccessibilityCustomContentEntry]? {
        configuration.marks?.reversed().compactMap { mark in
            guard let label = mark.label else {
                return nil
            }
            return AccessibilityCustomContentEntry(
                AccessibilityCustomContentKey(label),
                value: AccessibilitySliderValue(
                    value: mark.value,
                    minValue: configuration.bounds.lowerBound,
                    maxValue: configuration.bounds.upperBound
                )
            )
        }
    }
}
#endif

// TODO: AccessibilityNavigationLinkButtonModifier.Configuration
// TODO: AccessibilityBadgedViewProvidesOwnValue

// MARK: - AccessibilityGaugeModifier

struct AccessibilityGaugeModifier<Content: View>: AccessibilityConfigurationModifier {
    var configuration: Configuration

    init(_ value: Double) {
        configuration = Configuration(value: value)
    }

    func body(content: Content) -> some View {
        content
            .accessibilityIgnoreViewResponders()
            .accessibilityCombinedElement(options: [], ignoredTraits: [.isImage, .isStaticText])
            .update(
                AccessibilityProperties.ValueKey.self,
                combining: AccessibilityValueStorage(
                    AccessibilityBoundedNumber(
                        value: AccessibilityNumber(floatingPoint: configuration.value),
                        minValue: 0,
                        maxValue: 1
                    ),
                    description: nil
                )
            )
    }

    struct Configuration {
        var value: Double
    }
}

// TODO: AccessibilitySidebarListModifier
// TODO: AccessibilityDisclosureModifier.Configuration
// TODO: AccessibilityDisclosureModifier.List
// TODO: AccessibilityPlaybackButtonModifier.Configuration
// TODO: AccessibilityPlaybackButtonModifier
// TODO: AccessibilityPlaybackButtonModifier.ValueStyle

// MARK: - AccessibilityImageModifier

struct AccessibilityImageModifier<Content: View>: AccessibilityConfigurationModifier {
    struct Configuration {
        var image: Image
        var isDecorative: Bool
        var label: AccessibilityImageLabel?
    }

    var configuration: Configuration

    func body(content: Content) -> some View {
        var traits: AccessibilityTraits = .isImage
        var modified = content
            .accessibilityAddVisibility(.element)
            .accessibilityAddImages(configuration.image)
            .accessibilityAddVisibility(configuration.isDecorative ? .hidden : [])
        configuration.label.map { label in
            modified = modified.update(
                AccessibilityProperties.LabelKey.self,
                replacing: AccessibilityLabelStorage(texts: [label.text], placement: .optional)
            )
            if case let .systemSymbol(name) = label {
                modified = modified.update(
                    AccessibilityProperties.IdentifierKey.self,
                    combining: AccessibilityIdentifierStorage(name, placement: .optional)
                )
                if name.hasPrefix("checkmark") {
                    traits.formUnion(.isSelected)
                }
            }
        }
        return modified.accessibilityAddTraits(traits)
    }
}

// MARK: - AccessibilityStaticTextModifier

struct AccessibilityStaticTextModifier<Content: View>: AccessibilityConfigurationModifier {
    struct Configuration {
        var label: Text
        var layoutProperties: TextLayoutProperties
        var isDynamic: Bool
        var isEmpty: Bool
    }

    var configuration: Configuration

    var resolvedLayoutProperties: AccessibilityTextLayoutProperties {
        .custom(configuration.layoutProperties)
    }

    func body(content: Content) -> some View {
        let visibility: AccessibilityVisibility = configuration.isEmpty ? .transparent : .element
        return content
            .accessibilityVisibility(.init(adding: visibility))
            .update(
                AccessibilityProperties.LabelKey.self,
                replacing: AccessibilityLabelStorage(texts: [configuration.label])
            )
            .accessibilityTextLayoutProperties(resolvedLayoutProperties)
            .accessibilityAddTraits(
                configuration.isDynamic ? [.isStaticText, .updatesFrequently] : .isStaticText
            )
    }
}

// MARK: - AccessibilitySelectableTextModifier [TBA]

struct AccessibilitySelectableTextModifier<Content: View>: AccessibilityConfigurationModifier {
    struct Configuration {
        var label: Text
        var layoutProperties: TextLayoutProperties
    }

    var configuration: Configuration

    func body(content: Content) -> some View {
        content
            .accessibility(AccessibilityProperties.LabelKey.self, .init(texts: [configuration.label]))
            .update(AccessibilityProperties.TextLayoutPropertiesKey.self, replacing: .custom(configuration.layoutProperties))
    }
}

// TODO: AccessibilityDisclosureModifier.List.Configuration
// TODO: AccessibilityBadgedViewModifier.Badge
// TODO: AccessibilityBadgedViewModifier
// TODO: AccessibilityBadgedViewModifier.Configuration

// MARK: - View + AccessibilityConfiguration

extension View {
    func accessibilityConfiguration<M>(_ modifier: M) -> M.Body where M: AccessibilityConfigurationModifier, M.Content == Self, M.Body: View {
        modifier.body(content: self)
    }
}
