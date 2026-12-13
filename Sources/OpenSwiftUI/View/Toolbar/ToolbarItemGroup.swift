//
//  ToolbarItemGroup.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 879E3831EF228DFB11B73CC3F6BC3A8F (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - ToolbarItemGroup

/// A model that represents a group of `ToolbarItem`s which can be placed in
/// the toolbar or navigation bar.
@available(OpenSwiftUI_v2_0, *)
public struct ToolbarItemGroup<Content>: PrimitiveToolbarContent, ToolbarContent where Content: View {
    var placement: ToolbarItemPlacement
    var content: Content
    var isEmpty: Bool

    /// Creates a toolbar item group with a specified placement and content.
    ///
    /// - Parameters:
    ///   - placement: Which section of the toolbar all of its vended
    ///     `ToolbarItem`s should be placed in.
    ///   - content: The content of the group. Each view specified in the
    ///     `ViewBuilder` will be given its own `ToolbarItem` in the toolbar.
    nonisolated public init(
        placement: ToolbarItemPlacement = .automatic,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            placement: placement,
            isEmpty: Content.self == EmptyView.self,
            content: content
        )
    }

    nonisolated init(
        placement: ToolbarItemPlacement = .automatic,
        isEmpty: Bool,
        @ViewBuilder content: () -> Content
    ) {
        self.placement = placement
        self.content = content()
        self.isEmpty = isEmpty
    }

    @available(OpenSwiftUI_v4_0, *)
    nonisolated public static func _makeToolbar(
        content: _GraphValue<ToolbarItemGroup<Content>>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        let viewContent = _GraphValue(
            MakeView(content: content[offset: { .of(&$0.content) }].value)
        )
        let placement = content[offset: { .of(&$0.placement) }].value
        let viewList = makeViewList(
            placement: placement,
            content: viewContent,
            inputs: inputs
        )
        let entries = Attribute(
            ToolbarMakeEntries(
                placement: placement,
                toolbarItemGroup: content.value,
                viewList: viewList,
                inputs: inputs
            )
        )
        return makeToolbarOutputs(
            placement: placement,
            entries: entries,
            inputs: inputs
        )
    }

    nonisolated public static func _makeContent(
        content: _GraphValue<ToolbarItemGroup<Content>>,
        inputs: _GraphInputs,
        resolved: inout _ToolbarItemList
    ) {
        _openSwiftUIEmptyStub()
    }

    public typealias Body = Never

    private struct MakeView: Rule {
        @Attribute var content: Content

        var value: some View {
            content
        }
    }
}

@available(*, unavailable)
extension ToolbarItemGroup: Sendable {}

// MARK: - ToolbarItemGroup + LabeledToolbarItemGroupContent

@available(OpenSwiftUI_v4_0, *)
extension ToolbarItemGroup {
    /// Creates a toolbar item group with the specified placement, content,
    /// and a label describing that content.
    ///
    /// A toolbar item group provided a label wraps its content within a
    /// ``ControlGroup`` which allows the content to collapse down into a
    /// menu that presents its content based on available space.
    ///
    /// - Parameters:
    ///   - placement: Which section of the toolbar
    ///     the item should be placed in.
    ///   - content: The content of the item.
    ///   - label: The label describing the content of the item.
    nonisolated public init<C, L>(
        placement: ToolbarItemPlacement = .automatic,
        @ViewBuilder content: () -> C,
        @ViewBuilder label: () -> L
    ) where Content == LabeledToolbarItemGroupContent<C, L>, C: View, L: View {
        self.init(
            placement: placement,
            isEmpty: C.self == EmptyView.self
        ) {
            LabeledToolbarItemGroupContent(content: content(), label: label())
        }
    }
}

// MARK: - LabeledToolbarItemGroupContent

/// A view that represents the view of a toolbar item group with a specified
/// label.
///
/// You don't create this type directly. OpenSwiftUI creates it when you build
/// a ``ToolbarItemGroup``.
@available(OpenSwiftUI_v4_0, *)
public struct LabeledToolbarItemGroupContent<Content, Label>: View where Content: View, Label: View {
    var content: Content
    var label: Label

    @MainActor
    @preconcurrency
    public var body: some View {
        // TODO: Wrap in `ControlGroup(content: { content }, label: { label })` once `ControlGroup` is implemented.
        content
    }
}

@available(*, unavailable)
extension LabeledToolbarItemGroupContent: Sendable {}
