//
//  TextFieldMenuIndicator.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: ABD92E5D62C7FF1805FB92A5368254D4 (SwiftUI)

#if os(macOS)
#if OPENSWIFTUI_LINK_COREUI
import CoreUI
#endif
import Foundation
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore

// MARK: - ComboBoxIndicatorWidgetDefinition

struct ComboBoxIndicatorWidgetDefinition: Hashable {
    enum Variant: Hashable {
        case normal
        case form
        case toolbar
    }

    struct Metrics {
        var size: CGSize
        var cropInsets: EdgeInsets
        var offset: CGSize
        var cornerRadius: CGFloat
    }

    var variant: Variant
    var isPressed: Bool
    var isEnabled: Bool
    var appearsActive: Bool
    var displayScale: CGFloat
    var controlSize: ControlSize
    var layoutDirection: LayoutDirection

    var metrics: Metrics {
        switch controlSize {
        case .mini:
            Metrics(
                size: CGSize(width: 9.0, height: 9.0),
                cropInsets: EdgeInsets(top: 0.0, leading: 13.0, bottom: 0.0, trailing: 5.0),
                offset: CGSize(width: 0.0, height: 1.0),
                cornerRadius: 2.0
            )
        case .small:
            Metrics(
                size: CGSize(width: 12.0, height: 12.0),
                cropInsets: EdgeInsets(top: 0.0, leading: 15.0, bottom: 1.0, trailing: 4.0),
                offset: CGSize(width: 0.0, height: 0.5),
                cornerRadius: 3.0
            )
        case .regular, .large, .extraLarge:
            Metrics(
                size: CGSize(width: 16.0, height: 16.0),
                cropInsets: EdgeInsets(top: 1.0, leading: 19.0, bottom: 2.0, trailing: 5.0),
                offset: .zero,
                cornerRadius: 4.0
            )
        }
    }
}

#if OPENSWIFTUI_LINK_COREUI
extension ComboBoxIndicatorWidgetDefinition: AppearanceWidgetDefinition, CoreUIAppearanceWidget {
    var coreUIOptions: [String: Any] {
        let state = coreUILegacyState(
            pressed: isPressed,
            enabled: isEnabled,
            appearsActive: appearsActive
        )
        let widget = switch variant {
        case .normal:
            kCUIWidgetButtonComboBox as String
        case .form:
            kCUIWidgetButtonComboBoxForm as String
        case .toolbar:
            kCUIWidgetButtonComboBoxToolbar as String
        }
        return [
            kCUIWidgetKey as String: widget,
            kCUIIndicatorOnlyKey as String: false,
            kCUINoFrameKey as String: false,
            kCUISizeKey as String: controlSize.coreUIControlSize,
            kCUIIsFlippedKey as String: false,
            kCUIStateKey as String: state,
            kCUIUserInterfaceLayoutDirectionKey as String: kCUIUserInterfaceLayoutDirectionLeftToRight,
            kCUIScaleKey as String: displayScale,
        ]
    }

    var coreUIRenderer: CoreUIWidgetRendererType {
        let metrics = metrics
        return .drawing(.init { _ in
            CoreUIWidgetRendererType.DrawingOptions(
                boundsSize: metrics.size.outset(by: metrics.cropInsets),
                displayScale: displayScale,
                capInsets: EdgeInsets(),
                cropInsets: metrics.cropInsets
            )
        })
    }

    func coreUIAdjustMetric<MetricValue>(
        key: AppearanceMetricName<MetricValue>,
        value: MetricValue?,
        for appearance: CatalogAppearance
    ) -> MetricValue? {
        let metrics = metrics
        if key.rawValue == layoutTraitsMetricName.rawValue {
            var traits = value as? _LayoutTraits
            traits?.width = _LayoutTraits.Dimension(
                min: metrics.size.width,
                ideal: metrics.size.width,
                max: metrics.size.width
            )
            traits?.height = _LayoutTraits.Dimension(
                min: metrics.size.height,
                ideal: metrics.size.height,
                max: metrics.size.height
            )
            return traits as? MetricValue
        } else if key.rawValue == insetMetricName.rawValue {
            return EdgeInsets() as? MetricValue
        }
        return value
    }
}
#endif

// MARK: - ApplyMenuIndicatorAccessoryModifier

struct ApplyMenuIndicatorAccessoryModifier: ViewModifier {
    var overlay: Bool
    var configuration: TextField<_TextFieldStyleLabel>
    @Environment(\.menuIndicatorVisibility) private var indicatorVisibility

    func body(content: Content) -> some View {
        StaticIf(HasTextInputSuggestions.self) {
            let layout = overlay
                ? AnyLayout(ZStackLayout(alignment: Alignment(horizontal: .trailing, vertical: ._firstTextLineCenter)))
                : AnyLayout(HStackLayout(alignment: ._firstTextLineCenter, spacing: 3.0))
            return layout {
                content.environment(
                    \.textFieldAccessory,
                    (overlay && indicatorVisibility == .visible) ? .menuIndicator : nil
                )
                if indicatorVisibility == .visible {
                    Toggle("Show Suggestions", isOn: configuration.$state.isPresentingSuggestions)
                        .toggleStyle(TextFieldMenuIndicatorToggleStyle())
                        .padding(.trailing, 3.0)
                        .focusable(false)
                }
            }
        } else: {
            content
        }
    }
}

// MARK: - TextFieldMenuIndicatorToggleStyle

struct TextFieldMenuIndicatorToggleStyle: ToggleStyle {
    @Environment(\.controlSize) private var controlSize

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            configuration.label
        }
        .buttonStyle(IndicatorButtonStyle(isOn: configuration.isOn))
    }

    struct IndicatorButtonStyle: ButtonStyle {
        var isOn: Bool

        func makeBody(configuration: Configuration) -> some View {
            ComboBoxMenuIndicatorDrawing(appearsPressed: configuration.isPressed || isOn)
        }
    }
}

// MARK: - ComboBoxMenuIndicatorDrawing

struct ComboBoxMenuIndicatorDrawing: View {
    var appearsPressed: Bool
    @Environment(\.displayScale) private var displayScale
    @Environment(\.controlSize) private var controlSize
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.appearsActive) private var appearsActive
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.effectiveFormStyle) private var effectiveFormStyle

    init(appearsPressed: Bool) {
        self.appearsPressed = appearsPressed
    }

    var body: some View {
        #if OPENSWIFTUI_LINK_COREUI
        let definition = widgetDefinition
        let metrics = definition.metrics
        AppearanceWidgetView(definition)
            .clipShape(RoundedRectangle(cornerRadius: metrics.cornerRadius, style: .continuous))
            .shadow(color: hasShadow ? .black : .clear, radius: 0.5, x: 0, y: 0)
            .background {
                if hasShadow {
                    RoundedRectangle(cornerRadius: 4.0, style: .circular)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1.0)
                }
            }
            .offset(metrics.offset)
        #else
        _openSwiftUIPlatformUnimplementedWarning()
        EmptyView()
        #endif
    }

    private var widgetDefinition: ComboBoxIndicatorWidgetDefinition {
        let resolvedSize: ControlSize = switch controlSize {
        case .mini: .mini
        case .small: .small
        case .regular, .large, .extraLarge: .regular
        }
        return ComboBoxIndicatorWidgetDefinition(
            variant: effectiveFormStyle?.isGroupedForm == true ? .form : .normal,
            isPressed: appearsPressed,
            isEnabled: isEnabled,
            appearsActive: appearsActive,
            displayScale: displayScale,
            controlSize: resolvedSize,
            layoutDirection: layoutDirection
        )
    }

    private var hasShadow: Bool {
        guard colorScheme == .dark || !appearsActive else {
            return false
        }
        return effectiveFormStyle?.isGroupedForm != true
    }
}
#endif
