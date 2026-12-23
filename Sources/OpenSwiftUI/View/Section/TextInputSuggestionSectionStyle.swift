//
//  TextInputSuggestionSectionStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: AEF6C9E19E57E80DAC5635ECB92EA543 (SwiftUI)

#if os(macOS)
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - TextInputSuggestionSectionStyle

struct TextInputSuggestionSectionStyle: SectionStyle {
    func makeBody(configuration: Configuration) -> some View {
        SuggestionSection(configuration: configuration)
    }
}

// MARK: - SuggestionMetrics

private struct SuggestionMetrics {
    var controlSize: ControlSize

    var defaultAuxiliaryFont: Font {
        switch controlSize {
        case .mini, .small:
            .system(.caption, weight: .semibold)
        case .regular, .large, .extraLarge:
            .subheadline.bold()
        }
    }
}

extension EnvironmentValues {
    fileprivate var suggestionMetrics: SuggestionMetrics {
        SuggestionMetrics(controlSize: controlSize)
    }
}

// MARK: - SuggestionSection

private struct SuggestionSection: View {
    var configuration: SectionStyleConfiguration
    @Environment(\.suggestionMetrics) private var metrics

    var body: some View {
        configuration.header
            .defaultForegroundStyle(HierarchicalShapeStyle.tertiary)
            .font(metrics.defaultAuxiliaryFont)
        configuration.content
        configuration.footer
            .defaultForegroundStyle(HierarchicalShapeStyle.tertiary)
            .font(metrics.defaultAuxiliaryFont)
    }
}
#endif
