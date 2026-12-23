//
//  TextInputSuggestionLabelStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: E2C3A599BC4F9553F2FFD5441C0C0E25 (SwiftUI)

#if os(macOS)
import Foundation
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - TextInputSuggestionLabelStyle

struct TextInputSuggestionLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        SuggestionLabel(configuration: configuration)
    }
}

// MARK: - SuggestionMetrics

private struct SuggestionMetrics {
    var controlSize: ControlSize

    var font: Font {
        switch controlSize {
        case .mini:
            .caption
        case .small:
            .subheadline
        case .regular, .large, .extraLarge:
            .body
        }
    }

    var spacing: CGFloat { 6.0 }

    var iconWidth: CGFloat { 16.0 }
}

extension EnvironmentValues {
    fileprivate var suggestionMetrics: SuggestionMetrics {
        SuggestionMetrics(controlSize: controlSize)
    }
}

// MARK: - SuggestionLabel

private struct SuggestionLabel: View {
    var configuration: LabelStyleConfiguration
    @Environment(\.suggestionMetrics) private var metrics

    var body: some View {
        HStack(alignment: ._firstTextLineCenter, spacing: metrics.spacing) {
            configuration.icon
                .imageScale(.medium)
                .frame(width: metrics.iconWidth)
                .defaultForegroundStyle(HierarchicalShapeStyle.secondary)
            configuration.title
        }
        .font(metrics.font)
    }
}
#endif
