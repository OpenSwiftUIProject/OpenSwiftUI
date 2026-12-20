//
//  FillShapeStyle.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 852ED664AF14B544BFC8135457257D6F (SwiftUI)

public import OpenSwiftUICore
#if os(macOS) && OPENSWIFTUI_LINK_COREUI
import CoreUI
#endif

// MARK: - ShapeStyle + FillShapeStyle

@available(OpenSwiftUI_v5_0, *)
extension ShapeStyle where Self == FillShapeStyle {
    /// An overlay fill style for filling shapes.
    ///
    /// This shape style is appropriate for items situated on top of an existing
    /// background color. It incorporates transparency to allow the background
    /// color to show through.
    ///
    /// Use the primary version of this style to fill thin or small shapes, such
    /// as the track of a slider on iOS.
    /// Use the secondary version of this style to fill medium-size shapes, such
    /// as the background of a switch on iOS.
    /// Use the tertiary version of this style to fill large shapes, such as
    /// input fields, search bars, or buttons on iOS.
    /// Use the quaternary version of this style to fill large areas that
    /// contain complex content, such as an expanded table cell on iOS.
    @_alwaysEmitIntoClient
    public static var fill: FillShapeStyle {
        .init()
    }
}

// MARK: - FillShapeStyle

/// A shape style that displays one of the overlay fills.
@available(OpenSwiftUI_v5_0, *)
@frozen
public struct FillShapeStyle: ShapeStyle {
    /// An overlay fill style for filling shapes.
    ///
    /// This shape style is appropriate for items situated on top of an existing
    /// background color. It incorporates transparency to allow the background
    /// color to show through.
    ///
    /// Use the primary version of this style to fill thin or small shapes, such
    /// as the track of a slider.
    /// Use the secondary version of this style to fill medium-size shapes, such
    /// as the background of a switch.
    /// Use the tertiary version of this style to fill large shapes, such as
    /// input fields, search bars, or buttons.
    /// Use the quaternary version of this style to fill large areas that
    /// contain complex content, such as an expanded table cell.
    @_alwaysEmitIntoClient
    public init() {}

    public func _apply(to shape: inout _ShapeStyle_Shape) {
        #if !os(macOS) || !OPENSWIFTUI_LINK_COREUI
        if let backgroundMaterial = shape.environment.backgroundMaterial {
            shape.role = .fill
            ForegroundMaterialStyle(material: backgroundMaterial)._apply(to: &shape)
            return
        }
        #endif
        switch shape.operation {
        case let .prepareText(level):
            shape.operation = .prepareText(level: 0)
            base(level: level)._apply(to: &shape)
        case let .resolveStyle(name, levels):
            for level in levels {
                var copy = shape
                copy.operation = .resolveStyle(name: name, levels: 0 ..< 1)
                base(level: level)._apply(to: &copy)
                shape.stylePack[name, level] = copy.stylePack[name, 0]
            }
        case let .fallbackColor(level):
            shape.operation = .fallbackColor(level: 0)
            base(level: level)._apply(to: &shape)
        case .copyStyle, .primaryStyle:
            shape.result = .style(AnyShapeStyle(self))
        case let .modifyBackground(level):
            shape.operation = .modifyBackground(level: 0)
            base(level: level)._apply(to: &shape)
        case .multiLevel:
            shape.result = .bool(false)
        }
    }

    #if os(macOS) && OPENSWIFTUI_LINK_COREUI
    private func base(level: Int) -> some ShapeStyle {
        let name: CUIColorName = switch level {
        case ...0: .primaryFill
        case 1: .secondaryFill
        case 2: .tertiaryFill
        case 3: .quaternaryFill
        default: .quinaryFill
        }
        return CoreUIDesignLibraryStyle(name: name)
    }
    #else
    private func base(level: Int) -> Kind {
        Kind(rawValue: min(max(level, 0), 3)) ?? .primary
    }

    enum Kind: Int, ShapeStyle {
        case primary
        case secondary
        case tertiary
        case quaternary

        func resolve(in environment: EnvironmentValues) -> Color {
            switch self {
            case .primary:
                let opacity: Double = switch (environment.colorScheme, environment.colorSchemeContrast) {
                case (.light, .standard): 0.2
                case (.light, .increased): 0.28
                case (.dark, .standard): 0.36
                case (.dark, .increased): 0.44
                }
                return Color(.sRGB, red: 120 / 255, green: 120 / 255, blue: 128 / 255, opacity: opacity)
            case .secondary:
                let opacity: Double = switch (environment.colorScheme, environment.colorSchemeContrast) {
                case (.light, .standard): 0.16
                case (.light, .increased): 0.24
                case (.dark, .standard): 0.32
                case (.dark, .increased): 0.4
                }
                return Color(.sRGB, red: 120 / 255, green: 120 / 255, blue: 128 / 255, opacity: opacity)
            case .tertiary:
                let opacity: Double = switch (environment.colorScheme, environment.colorSchemeContrast) {
                case (.light, .standard): 0.12
                case (.light, .increased): 0.2
                case (.dark, .standard): 0.24
                case (.dark, .increased): 0.32
                }
                return Color(.sRGB, red: 118 / 255, green: 118 / 255, blue: 128 / 255, opacity: opacity)
            case .quaternary:
                let opacity: Double = switch (environment.colorScheme, environment.colorSchemeContrast) {
                case (.light, .standard): 0.08
                case (.light, .increased): 0.16
                case (.dark, .standard): 0.18
                case (.dark, .increased): 0.26
                }
                let redGreen: Double = environment.colorScheme == .dark ? 118 / 255 : 116 / 255
                return Color(.sRGB, red: redGreen, green: redGreen, blue: 128 / 255, opacity: opacity)
            }
        }
    }
    #endif
}
