//
//  ColumnsFormStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

import Foundation
@_spi(Private) public import OpenSwiftUICore

// MARK: - ColumnsFormStyle

// TODO: Enable these declarations when Form and FormStyle are implemented.
/*
@available(OpenSwiftUI_v4_0, *)
extension FormStyle where Self == ColumnsFormStyle {
    @MainActor
    @preconcurrency
    public static var columns: ColumnsFormStyle {
        .init()
    }
}

@available(OpenSwiftUI_v4_0, *)
@MainActor
@preconcurrency
public struct ColumnsFormStyle: FormStyle {
    @MainActor
    public init() {
        _openSwiftUIEmptyStub()
    }

    @MainActor
    public func makeBody(configuration: ColumnsFormStyle.Configuration) -> some View {
        _openSwiftUIUnimplementedFailure()
    }
}

@available(*, unavailable)
extension ColumnsFormStyle: Sendable {}
*/

// MARK: - ColumnarLabeledContentStyle

struct ColumnarLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            configuration.label.staticIf(_SemanticFeature_v3.self) {
                $0.layoutPriority(1)
            }
            Spacer()
                .frame(width: 8)
                .alignmentGuide(.formDetailLeading) { $0[.trailing] }
            configuration.content
        }
    }
}

// MARK: - ColumnsFormStyleContext

struct ColumnsFormStyleContext: StyleContext {}
