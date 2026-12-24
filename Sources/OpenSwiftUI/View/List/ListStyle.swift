//
//  ListStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

import OpenSwiftUICore

protocol ListStyleContext: StyleContext {}

extension ListStyleContext {
    static func accepts<Q>(_ query: Q.Type, at: Int) -> Bool {
        query == AnyListStyleContext.self || query == Self.self
    }
}

struct AnyListStyleContext: ListStyleContext {
    static func accepts<Q>(_ query: Q.Type, at: Int) -> Bool {
        query is any ListStyleContext.Type
    }
}

struct PlainListStyleContext: ListStyleContext {}

extension StyleContext where Self == PlainListStyleContext {
    static var plainList: PlainListStyleContext {
        .init()
    }
}

struct SidebarListStyleContext: ListStyleContext {}

#if os(macOS)
// TODO: ListStyleContext conformance and matching rules.
struct SystemPreferencesSidebarListStyleContext: StyleContext {}
#endif

extension StyleContext where Self == SidebarListStyleContext {
    static var sidebarList: SidebarListStyleContext {
        .init()
    }
}

struct InsetListStyleContext: ListStyleContext {}

extension StyleContext where Self == InsetListStyleContext {
    static var insetList: InsetListStyleContext {
        .init()
    }
}

struct GroupedListStyleContext: ListStyleContext {}

extension StyleContext where Self == GroupedListStyleContext {
    static var groupedList: GroupedListStyleContext {
        .init()
    }
}

struct InsetGroupedListStyleContext: ListStyleContext {}

extension StyleContext where Self == InsetGroupedListStyleContext {
    static var insetGroupedList: InsetGroupedListStyleContext {
        .init()
    }
}

struct GroupedFormStyleContext: StyleContext {}

extension StyleContext where Self == GroupedFormStyleContext {
    static var groupedForm: GroupedFormStyleContext {
        .init()
    }
}

struct AnyFormStyleContext: StyleContext {}

struct GroupedFormValueStyleContext: StyleContext {}

#if os(macOS)
struct GroupedFormTextFieldStyleContext: StyleContext {}
#endif

struct RadioGroupStyleContext: StyleContext {}

struct GroupedFormLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        _openSwiftUIUnimplementedFailure()
    }
}

#if os(macOS)
struct GroupedFormTextFieldLabeledContentStyle: LabeledContentStyle {
    @Environment(\.labelsVisibility) private var labelsVisibility

    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline) {
            if labelsVisibility != .hidden {
                VStack(alignment: .leading, spacing: 2.0) {
                    LabelGroup {
                        configuration.label
                    }
                }
            }
            configuration.content
                .multilineTextAlignment(labelsVisibility == .hidden ? .leading : .trailing)
        }
    }
}

struct GroupedFormTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<_TextFieldStyleLabel>) -> some View {
        configuration
            .modifier(TextFieldStyleModifier(style: PlainTextFieldStyle()))
            .styleContext(GroupedFormTextFieldStyleContext())
    }
}
#endif

struct ToolbarLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        _openSwiftUIUnimplementedFailure()
    }
}
