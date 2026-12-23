//
//  PopoverPresentation.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 67F6C1EB3E18F41612A59B90E0C92F04 (SwiftUI)

public import Foundation
import OpenAttributeGraphShims
import OpenCoreGraphicsShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - PopoverAttachmentAnchor

/// An attachment anchor for a popover.
@available(OpenSwiftUI_v1_0, *)
public enum PopoverAttachmentAnchor {
    /// The anchor point for the popover relative to the source's frame.
    case rect(Anchor<CGRect>.Source)

    /// The anchor point for the popover expressed as a unit point that
    /// describes possible alignments relative to an OpenSwiftUI view.
    case point(UnitPoint)
}

@available(*, unavailable)
extension PopoverAttachmentAnchor: Sendable {}

// MARK: - View + popover

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension View {
    /// Presents a popover using the given item as a data source for the
    /// popover's content.
    ///
    /// Use this method when you need to present a popover with content
    /// from a custom data source. The example below uses data in
    /// the `PopoverModel` structure to populate the view in the `content`
    /// closure that the popover displays to the user:
    ///
    ///     struct PopoverExample: View {
    ///         @State private var popover: PopoverModel?
    ///
    ///         var body: some View {
    ///             Button("Show Popover") {
    ///                 popover = PopoverModel(message: "Custom Message")
    ///             }
    ///             .popover(item: $popover, arrowEdge: .bottom) { detail in
    ///                 Text("\(detail.message)")
    ///                     .padding()
    ///             }
    ///         }
    ///     }
    ///
    ///     struct PopoverModel: Identifiable {
    ///         var id: String { message }
    ///         let message: String
    ///     }
    ///
    /// ![A screenshot showing a popover that says Custom Message hovering
    /// over a Show Popover button.](View-popover-2)
    ///
    /// - Important: Prior to iOS 18.1, the popover arrow edge was not
    /// respected. Apps that are re-compiled with the iOS 18.1 or later SDK or
    /// visionOS 2.1 or later SDK and run on iOS 18.1 or later or visionOS 2.1
    /// or later have the arrow edge respected. On macOS, arrow edge has always
    /// been respected. Alternatively, to allow the system to choose the
    /// best orientation of the popover's arrow, use the
    /// ``View/popover(item:attachmentAnchor:content:)`` variant.
    ///
    /// ### Breakthrough effect
    ///
    /// In visionOS, most system presentations appear with a breakthrough effect by
    /// default. To change how the enclosing presentation breaks through
    /// content occluding it, use ``presentationBreakthroughEffect(_:)``,
    /// like in the following example:
    ///
    ///     .popover(item: $popover) { detail in
    ///         Text("\(detail.message)")
    ///             .padding()
    ///             .presentationBreakthroughEffect(.prominent)
    ///     }
    ///
    /// - Parameters:
    ///   - item: A binding to an optional source of truth for the popover.
    ///     When `item` is non-`nil`, the system passes the contents to
    ///     the modifier's closure. You use this content to populate the fields
    ///     of a popover that you create that the system displays to the user.
    ///     If `item` changes, the system dismisses the currently presented
    ///     popover and replaces it with a new popover using the same process.
    ///   - attachmentAnchor: The positioning anchor that defines the
    ///     attachment point of the popover. The default is
    ///     ``Anchor/Source/bounds``.
    ///   - arrowEdge: The edge of the `attachmentAnchor` that defines the
    ///     location of the popover's arrow. The default is
    ///     `nil`, which results in the system allowing any arrow edge.
    ///   - content: A closure returning the content of the popover.
    @_alwaysEmitIntoClient
    nonisolated public func popover<Item, Content>(
        item: Binding<Item?>,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        arrowEdge: Edge? = nil,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View where Item: Identifiable, Content: View {
        if #available(iOS 18.1, macOS 15.1, visionOS 2.1, *) {
            return popoverCore(
                item: item,
                attachmentAnchor: attachmentAnchor,
                arrowEdges: arrowEdge.map { .init($0) },
                content: content
            )
        }
        #if os(macOS)
        return popover(
            item: item,
            attachmentAnchor: attachmentAnchor,
            arrowEdge: arrowEdge ?? .top,
            content: content
        )
        #else
        if #available(iOS 18.0, macOS 15.0, visionOS 2.0, *) {
            return popover(
                item: item,
                attachmentAnchor: attachmentAnchor,
                content: content
            )
        } else {
            return popover(
                item: item,
                attachmentAnchor: attachmentAnchor,
                arrowEdge: arrowEdge ?? .top,
                content: content
            )
        }
        #endif
    }

    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @usableFromInline
    nonisolated internal func popover<Item, Content>(
        item: Binding<Item?>,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        arrowEdge: Edge,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View where Item: Identifiable, Content: View {
        #if os(macOS)
        let arrowEdges: Edge.Set? = Edge.Set(arrowEdge)
        #else
        let arrowEdges: Edge.Set? = isLinkedOnOrAfter(.v6) ? Edge.Set(arrowEdge) : nil
        #endif
        return modifier(
            PopoverPresentationModifier(
                provider: PopoverItemStateProvider(item: item, content: content),
                attachmentAnchor: attachmentAnchor,
                arrowEdges: arrowEdges,
                isDetachable: false,
                keyType: .preference,
                attachmentBehavior: .anchor
            )
        )
    }

    @available(OpenSwiftUI_v6_0, *)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @usableFromInline
    nonisolated internal func popover<Item, Content>(
        item: Binding<Item?>,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View where Item: Identifiable, Content: View {
        modifier(
            PopoverPresentationModifier(
                provider: PopoverItemStateProvider(item: item, content: content),
                attachmentAnchor: attachmentAnchor,
                arrowEdges: nil,
                isDetachable: false,
                keyType: .preference,
                attachmentBehavior: .anchor
            )
        )
    }

    /// Presents a popover when a given condition is true.
    ///
    /// Use this method to show a popover with contents that are an OpenSwiftUI view, which you provide when
    /// a bound Boolean variable is `true`. In the example below, a popover displays whenever the user
    /// toggles the `isShowingPopover` state variable by pressing the "Show Popover" button:
    ///
    ///     struct PopoverExample: View {
    ///         @State private var isShowingPopover = false
    ///
    ///         var body: some View {
    ///             Button("Show Popover") {
    ///                 self.isShowingPopover = true
    ///             }
    ///             .popover(isPresented: $isShowingPopover) {
    ///                 Text("Popover Content")
    ///                     .padding()
    ///             }
    ///         }
    ///     }
    ///
    /// ![A screenshot showing a popover that says Popover Content hovering
    /// over a Show Popover button.](View-popover-1)
    ///
    /// - Important: Prior to iOS 18.1, the popover arrow edge was not
    /// respected. Apps that are re-compiled with the iOS 18.1 or later SDK or
    /// visionOS 2.1 or later SDK and run on iOS 18.1 or later or visionOS 2.1
    /// or later have the arrow edge respected. On macOS, arrow edge has always
    /// been respected. Alternatively, to allow the system to choose the
    /// best orientation of the popover's arrow, use the
    /// ``View/popover(isPresented:attachmentAnchor:content:)`` variant.
    ///
    /// On iPhone, popovers adapt into sheets. In vertically compact environments, such as iPhone in
    /// landscape orientation, a popover presentation automatically adapts to appear as a
    /// full-screen cover. Use the ``View/presentationCompactAdaptation(_:)`` or
    /// ``View/presentationCompactAdaptation(horizontal:vertical:)`` modifier to
    /// override this behavior.
    ///
    /// ### Breakthrough effect
    ///
    /// In visionOS, most system presentations appear with a breakthrough effect by
    /// default. To change how the enclosing presentation breaks through
    /// content occluding it, use ``presentationBreakthroughEffect(_:)``,
    /// like in the following example:
    ///
    ///     .popover(isPresented: $isShowingPopover) {
    ///         Text("Popover Content")
    ///             .padding()
    ///             .presentationBreakthroughEffect(.prominent)
    ///     }
    ///
    /// - Parameters:
    ///   - isPresented: A binding to a Boolean value that determines whether
    ///     to present the popover content that you return from the modifier's
    ///     `content` closure.
    ///   - attachmentAnchor: The positioning anchor that defines the
    ///     attachment point of the popover. The default is
    ///     ``Anchor/Source/bounds``.
    ///   - arrowEdge: The edge of the `attachmentAnchor` that defines the
    ///     location of the popover's arrow. The default is `nil`, which results in the system allowing
    ///     any arrow edge.
    ///   - content: A closure returning the content of the popover.
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @_alwaysEmitIntoClient
    nonisolated public func popover<Content>(
        isPresented: Binding<Bool>,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        arrowEdge: Edge? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View where Content: View {
        if #available(iOS 18.1, macOS 15.1, visionOS 2.1, *) {
            return popoverCore(
                isPresented: isPresented,
                attachmentAnchor: attachmentAnchor,
                arrowEdges: arrowEdge.map { .init($0) },
                isDetachable: false,
                content: content
            )
        }
        #if os(macOS)
        return popover(
            isPresented: isPresented,
            attachmentAnchor: attachmentAnchor,
            arrowEdge: arrowEdge ?? .top,
            content: content
        )
        #else
        if #available(iOS 18.0, macOS 15.0, visionOS 2.0, *) {
            return popover(
                isPresented: isPresented,
                attachmentAnchor: attachmentAnchor,
                content: content
            )
        } else {
            return popover(
                isPresented: isPresented,
                attachmentAnchor: attachmentAnchor,
                arrowEdge: arrowEdge ?? .top,
                content: content
            )
        }
        #endif
    }

    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @usableFromInline
    nonisolated internal func popover<Content>(
        isPresented: Binding<Bool>,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        arrowEdge: Edge,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View where Content: View {
        #if os(macOS)
        let arrowEdges: Edge.Set? = Edge.Set(arrowEdge)
        #else
        let arrowEdges: Edge.Set? = isLinkedOnOrAfter(.v6) ? Edge.Set(arrowEdge) : nil
        #endif
        return modifier(
            PopoverPresentationModifier(
                provider: PopoverConditionalStateProvider(
                    isPresented: isPresented,
                    content: content
                ),
                attachmentAnchor: attachmentAnchor,
                arrowEdges: arrowEdges,
                isDetachable: false,
                keyType: .preference,
                attachmentBehavior: .anchor
            )
        )
    }

    @available(OpenSwiftUI_v6_0, *)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @usableFromInline
    nonisolated internal func popover<Content>(
        isPresented: Binding<Bool>,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        @ViewBuilder content: @escaping () -> Content
    ) -> some View where Content: View {
        modifier(
            PopoverPresentationModifier(
                provider: PopoverConditionalStateProvider(
                    isPresented: isPresented,
                    content: content
                ),
                attachmentAnchor: attachmentAnchor,
                arrowEdges: nil,
                isDetachable: false,
                keyType: .preference,
                attachmentBehavior: .anchor
            )
        )
    }

    @_spi(Private)
    @available(macOS 12.0, visionOS 2.0, *)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    nonisolated public func popover<Content>(
        isPresented: Binding<Bool>,
        isDetachable: Bool,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        arrowEdge: Edge = .top,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View where Content: View {
        modifier(
            PopoverPresentationModifier(
                provider: PopoverConditionalStateProvider(
                    isPresented: isPresented,
                    content: content
                ),
                attachmentAnchor: attachmentAnchor,
                arrowEdges: Edge.Set(arrowEdge),
                isDetachable: isDetachable,
                keyType: .preference,
                attachmentBehavior: .anchor
            )
        )
    }
}

// MARK: - View + popoverCore

extension View {
    @available(iOS 18.1, macOS 15.1, visionOS 2.1, *)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @usableFromInline
    nonisolated internal func popoverCore<Content>(
        isPresented: Binding<Bool>,
        attachmentAnchor: PopoverAttachmentAnchor,
        arrowEdges: Edge.Set?,
        isDetachable: Bool,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View where Content: View {
        modifier(
            PopoverPresentationModifier(
                provider: PopoverConditionalStateProvider(
                    isPresented: isPresented,
                    content: content
                ),
                attachmentAnchor: attachmentAnchor,
                arrowEdges: arrowEdges,
                isDetachable: isDetachable,
                keyType: .preference,
                attachmentBehavior: .anchor
            )
        )
    }

    @available(iOS 18.1, macOS 15.1, visionOS 2.1, *)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    @usableFromInline
    nonisolated internal func popoverCore<Item, Content>(
        item: Binding<Item?>,
        attachmentAnchor: PopoverAttachmentAnchor,
        arrowEdges: Edge.Set?,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View where Item: Identifiable, Content: View {
        modifier(
            PopoverPresentationModifier(
                provider: PopoverItemStateProvider(item: item, content: content),
                attachmentAnchor: attachmentAnchor,
                arrowEdges: arrowEdges,
                isDetachable: false,
                keyType: .preference,
                attachmentBehavior: .anchor
            )
        )
    }
}

// MARK: - PopoverStateProvider

protocol PopoverStateProvider: DynamicProperty {
    associatedtype Content: View

    var isPresented: Bool { get }
    var popoverContent: (() -> Content)? { get }
    var identifier: AnyHashable? { get }
    var presentationMode: Binding<PresentationMode> { get }
    func dismiss()
}

struct PopoverConditionalStateProvider<Content>: PopoverStateProvider where Content: View {
    @Binding var isPresented: Bool
    let content: () -> Content
    let identifier: AnyHashable? = nil

    var popoverContent: (() -> Content)? {
        isPresented ? content : nil
    }

    var presentationMode: Binding<PresentationMode> {
        $isPresented.projecting(PresentationMode.FromIsPresented())
    }

    func dismiss() {
        isPresented = false
    }
}

struct PopoverItemStateProvider<Item, Content>: PopoverStateProvider where Item: Identifiable, Content: View {
    @Binding var item: Item?
    let content: (Item) -> Content

    var isPresented: Bool {
        item != nil
    }

    var popoverContent: (() -> Content)? {
        item.map { value in
            { self.content(value) }
        }
    }

    var identifier: AnyHashable? {
        item.map { AnyHashable($0.id) }
    }

    var presentationMode: Binding<PresentationMode> {
        $item.projecting(PresentationMode.FromItem())
    }

    func dismiss() {
        item = nil
    }
}

// MARK: - PopoverPresentation

enum PopoverAttachmentBehavior: Hashable {
    case anchor
    case searchable
}

enum PopoverPresentationKeyType: Hashable {
    case trait
    case preference
}

struct PopoverPresentation {
    let content: AnyView
    let arrowEdges: Edge.Set?
    let targetAnchor: Anchor<CGRect?>
    let onDismiss: () -> Void
    let isDetachable: Bool
    let viewID: ViewIdentity
    let itemID: AnyHashable?
    let environment: EnvironmentValues
    var anchorGeometry: AnchorGeometry?
    let attachmentBehavior: PopoverAttachmentBehavior

    struct Key: HostPreferenceKey {
        static var defaultValue: [PopoverPresentation] { [] }

        static func reduce(value: inout [PopoverPresentation], nextValue: () -> [PopoverPresentation]) {
            value.append(contentsOf: nextValue())
        }
    }
}

struct TabPopoverPresentationsKey: _ViewTraitKey {
    static var defaultValue: [PopoverPresentation] { [] }
}

// MARK: - PopoverPresentationModifier

struct PopoverPresentationModifier<Provider>: EnvironmentalModifier where Provider: PopoverStateProvider {
    var provider: Provider
    var attachmentAnchor: PopoverAttachmentAnchor
    var arrowEdges: Edge.Set?
    var isDetachable: Bool
    var keyType: PopoverPresentationKeyType
    var attachmentBehavior: PopoverAttachmentBehavior

    func resolve(in environment: EnvironmentValues) -> some ViewModifier {
        PopoverModifier(
            provider: provider,
            attachmentAnchor: attachmentAnchor,
            arrowEdges: arrowEdges,
            isDetachable: isDetachable,
            keyType: keyType,
            environment: environment,
            attachmentBehavior: attachmentBehavior
        )
        .requiring(AllowPresentationPredicate.self)
    }

    private struct PopoverModifier: ViewModifier {
        @IdentityLink var viewID: ViewIdentity
        var provider: Provider
        var attachmentAnchor: PopoverAttachmentAnchor
        var arrowEdges: Edge.Set?
        var isDetachable: Bool
        var keyType: PopoverPresentationKeyType
        var environment: EnvironmentValues
        var attachmentBehavior: PopoverAttachmentBehavior

        var anchor: Anchor<CGRect>.Source? {
            guard provider.isPresented else {
                return nil
            }
            switch attachmentAnchor {
            case let .rect(source):
                return source
            case let .point(point):
                return .unitPoint(point)
            }
        }

        @ViewBuilder
        func body(content: Content) -> some View {
            let anchor = Anchor<CGRect?>.Source(self.anchor)
            switch keyType {
            case .preference:
                content
                    .transformAnchorPreference(
                        key: PopoverPresentation.Key.self,
                        value: anchor
                    ) { presentations, targetAnchor in
                        guard let popoverContent = provider.popoverContent else {
                            return
                        }
                        presentations.append(
                            PopoverPresentation(
                                content: wrappedContent(popoverContent),
                                arrowEdges: arrowEdges,
                                targetAnchor: targetAnchor,
                                onDismiss: {
                                    provider.dismiss()
                                },
                                isDetachable: isDetachable,
                                viewID: viewID,
                                itemID: provider.identifier,
                                environment: environment,
                                anchorGeometry: nil,
                                attachmentBehavior: attachmentBehavior
                            )
                        )
                    }
                    .transformAnchorGeometry(key: PopoverPresentation.Key.self) { presentations, anchorGeometry in
                        addAnchorGeometryIfNeeded(
                            presentations: &presentations,
                            anchorGeometry: anchorGeometry
                        )
                    }
            case .trait:
                content.modifier(
                    EmptyAnchorTraitTransformModifier<CGRect?, TabPopoverPresentationsKey>(
                        anchor: anchor
                    ) { presentations, targetAnchor in
                        guard let popoverContent = provider.popoverContent else {
                            return
                        }
                        presentations.append(
                            PopoverPresentation(
                                content: wrappedContent(popoverContent),
                                arrowEdges: arrowEdges,
                                targetAnchor: targetAnchor,
                                onDismiss: {
                                    provider.dismiss()
                                },
                                isDetachable: isDetachable,
                                viewID: viewID,
                                itemID: provider.identifier,
                                environment: environment,
                                anchorGeometry: nil,
                                attachmentBehavior: attachmentBehavior
                            )
                        )
                    }
                )
            }
        }

        private func wrappedContent(_ content: @escaping () -> Provider.Content) -> AnyView {
            // TODO: .clearNavigationContext() on LazyView once NavigationState is implemented.
            AnyView(
                PopoverContent(
                    minimumPopoverSize: CGSize(width: 68, height: 68),
                    content: LazyView(content: content),
                    mode: provider.presentationMode
                )
            )
        }

        private func addAnchorGeometryIfNeeded(
            presentations: inout [PopoverPresentation],
            anchorGeometry: AnchorGeometry
        ) {
            guard environment.popoverAutomaticallyDismissesWhenScrolledOutOfView == true,
                  provider.isPresented,
                  !presentations.isEmpty
            else {
                return
            }
            presentations[presentations.count - 1].anchorGeometry = anchorGeometry
        }
    }
}

// MARK: - PopoverContent

private struct PopoverContent<Content>: View where Content: View {
    let minimumPopoverSize: CGSize
    var content: Content
    @Binding var mode: PresentationMode

    var body: some View {
        // TODO: Apply renderContainerBackgroundInHostingView, hasSeamlessTitlebarInset,
        // tintAdjustmentMode, resetScrollEnvironment, resetListStackBehavior,
        // resetFormEnvironment, resetTabViewEnvironment, clearNavigationContext,
        // and clearSharingPickerHost once those modifiers are implemented.
        content
            .environment(\.presentationMode, $mode)
            .environment(\.presentationNeedsInitialPreferredContentSize, true)
            .environment(\.menuIndicatorProminenceReduced, false)
    }
}

// MARK: - EmptyAnchorTraitTransformModifier

private struct EmptyAnchorTraitTransformModifier<Value, Key>: PrimitiveViewModifier, MultiViewModifier where Key: _ViewTraitKey {
    var anchor: Anchor<Value>.Source
    var transform: (inout Key.Value, Anchor<Value>) -> Void

    nonisolated static func _makeViewList(
        modifier: _GraphValue<Self>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        var inputs = inputs
        let viewInputs = _ViewInputs(withoutGeometry: inputs.base)
        let transformTrait = TransformTrait(
            modifier: modifier.value,
            traits: OptionalAttribute(inputs.traits),
            position: viewInputs.position,
            size: viewInputs.size.cgSize,
            transform: viewInputs.transform
        )
        inputs.traits = Attribute(transformTrait)
        inputs.addTraitKey(Key.self)
        return body(_Graph(), inputs)
    }

    private struct TransformTrait: Rule {
        @Attribute var modifier: EmptyAnchorTraitTransformModifier
        @OptionalAttribute var traits: ViewTraitCollection?
        @Attribute var position: ViewOrigin
        @Attribute var size: CGSize
        @Attribute var transform: ViewTransform

        var value: ViewTraitCollection {
            let geometry = AnchorGeometry(
                position: $position,
                size: $size,
                transform: $transform
            )
            let anchor = modifier.anchor.prepare(geometry: geometry)
            var traits = traits ?? ViewTraitCollection()
            modifier.transform(&traits[Key.self], anchor)
            return traits
        }
    }
}

// MARK: - EnvironmentValues + Popover Keys

private struct PresentationNeedsInitialPreferredContentSizeKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

private struct PopoverAutomaticallyDismissesWhenScrolledOutOfViewKey: EnvironmentKey {
    static var defaultValue: Bool? { nil }
}

extension EnvironmentValues {
    var presentationNeedsInitialPreferredContentSize: Bool {
        get { self[PresentationNeedsInitialPreferredContentSizeKey.self] }
        set { self[PresentationNeedsInitialPreferredContentSizeKey.self] = newValue }
    }

    var popoverAutomaticallyDismissesWhenScrolledOutOfView: Bool? {
        get { self[PopoverAutomaticallyDismissesWhenScrolledOutOfViewKey.self] }
        set { self[PopoverAutomaticallyDismissesWhenScrolledOutOfViewKey.self] = newValue }
    }
}
