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

struct ColumnsFormStyleContext: StyleContext {}

struct AnyFormStyleContext: StyleContext {}

struct GroupedFormValueStyleContext: StyleContext {}

struct GroupedFormTextFieldStyleContext: StyleContext {}

struct RadioGroupStyleContext: StyleContext {}

struct ColumnarLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        _openSwiftUIUnimplementedFailure()
    }
}

struct GroupedFormLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        _openSwiftUIUnimplementedFailure()
    }
}

struct GroupedFormTextFieldLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        _openSwiftUIUnimplementedFailure()
    }
}

struct ToolbarLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        _openSwiftUIUnimplementedFailure()
    }
}
