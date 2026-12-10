//
//  MetalShaderExample.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

struct MetalShaderExample: View {
    enum Section: String, CaseIterable, Identifiable {
        case viewEffects
        case visualEffects
        case shading
        case canvasFilters

        var id: Self { self }

        var title: String {
            switch self {
            case .viewEffects: "View"
            case .visualEffects: "Visual"
            case .shading: "Shading"
            case .canvasFilters: "Filters"
            }
        }
    }

    static let defaultAmplitude: Float = 6
    static let maxAmplitude: Float = 14

    @State private var section: Section
    @State private var enabled: Bool
    @State private var amplitude: Float

    init(
        section: Section = .viewEffects,
        enabled: Bool = true,
        amplitude: Float = Self.defaultAmplitude
    ) {
        _section = State(initialValue: section)
        _enabled = State(initialValue: enabled)
        _amplitude = State(initialValue: amplitude)
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Metal shaders").font(.title)
            Picker("Section", selection: $section) {
                ForEach(Section.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.segmented)
            HStack(spacing: 16) {
                Button(enabled ? "Disable effects" : "Enable effects") {
                    enabled.toggle()
                }
                Button("Change amplitude") {
                    withAnimation(.easeInOut(duration: 1)) {
                        amplitude = amplitude == Self.defaultAmplitude
                            ? Self.maxAmplitude
                            : Self.defaultAmplitude
                    }
                }
            }
            content
        }
        .padding(24)
    }

    @ViewBuilder
    private var content: some View {
        switch section {
        case .viewEffects:
            effectSection(usesVisualEffect: false)
        case .visualEffects:
            effectSection(usesVisualEffect: true)
        case .shading:
            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    Text("Shape style")
                    MetalShaderShapeStyleDemo()
                }
                VStack(spacing: 6) {
                    Text("Canvas shader shading")
                    MetalShaderCanvasShadingDemo(isEnabled: enabled)
                }
            }
        case .canvasFilters:
            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    Text("Color shader filter")
                    MetalShaderCanvasFilterDemo(
                        filter: .color,
                        amplitude: amplitude,
                        isEnabled: enabled
                    )
                }
                VStack(spacing: 6) {
                    Text("Distortion shader filter")
                    MetalShaderCanvasFilterDemo(
                        filter: .distortion,
                        amplitude: amplitude,
                        isEnabled: enabled
                    )
                }
                VStack(spacing: 6) {
                    Text("Layer shader filter")
                    MetalShaderCanvasFilterDemo(
                        filter: .layer,
                        amplitude: amplitude,
                        isEnabled: enabled
                    )
                }
            }
        }
    }

    private func effectSection(usesVisualEffect: Bool) -> some View {
        VStack(spacing: 16) {
            VStack(spacing: 6) {
                Text("Color effect")
                MetalShaderEffectDemo(
                    effect: .color,
                    amplitude: amplitude,
                    isEnabled: enabled,
                    usesVisualEffect: usesVisualEffect
                )
            }
            VStack(spacing: 6) {
                Text("Distortion effect")
                MetalShaderEffectDemo(
                    effect: .distortion,
                    amplitude: amplitude,
                    isEnabled: enabled,
                    usesVisualEffect: usesVisualEffect
                )
            }
            VStack(spacing: 6) {
                Text("Layer effect")
                MetalShaderEffectDemo(
                    effect: .layer,
                    amplitude: amplitude,
                    isEnabled: enabled,
                    usesVisualEffect: usesVisualEffect
                )
            }
        }
    }
}

// MARK: - Reusable Shader Demos

struct MetalShaderEffectDemo: View {
    enum Effect: CaseIterable {
        case color
        case distortion
        case layer
    }

    var effect: Effect
    var amplitude: Float = MetalShaderExample.defaultAmplitude
    var isEnabled = true
    var usesVisualEffect = false

    private var maxSampleOffset: CGSize {
        CGSize(width: CGFloat(MetalShaderExample.maxAmplitude), height: 0)
    }

    var body: some View {
        if usesVisualEffect {
            visualContent
        } else {
            viewContent
        }
    }

    @ViewBuilder
    private var viewContent: some View {
        switch effect {
        case .color:
            MetalShaderPattern()
                .colorEffect(
                    ShaderLibrary.exampleTint(.color(.cyan)),
                    isEnabled: isEnabled
                )
        case .distortion:
            MetalShaderPattern()
                .distortionEffect(
                    ShaderLibrary.exampleWave(.float(amplitude)),
                    maxSampleOffset: maxSampleOffset,
                    isEnabled: isEnabled
                )
        case .layer:
            MetalShaderPattern()
                .layerEffect(
                    ShaderLibrary.exampleChannelShift(.float(amplitude)),
                    maxSampleOffset: maxSampleOffset,
                    isEnabled: isEnabled
                )
        }
    }

    @ViewBuilder
    private var visualContent: some View {
        let amplitude = amplitude
        let isEnabled = isEnabled
        let maxSampleOffset = maxSampleOffset
        switch effect {
        case .color:
            MetalShaderPattern().visualEffect { content, _ in
                content.colorEffect(
                    ShaderLibrary.exampleTint(.color(.cyan)),
                    isEnabled: isEnabled
                )
            }
        case .distortion:
            MetalShaderPattern().visualEffect { content, _ in
                content.distortionEffect(
                    ShaderLibrary.exampleWave(.float(amplitude)),
                    maxSampleOffset: maxSampleOffset,
                    isEnabled: isEnabled
                )
            }
        case .layer:
            MetalShaderPattern().visualEffect { content, _ in
                content.layerEffect(
                    ShaderLibrary.exampleChannelShift(.float(amplitude)),
                    maxSampleOffset: maxSampleOffset,
                    isEnabled: isEnabled
                )
            }
        }
    }
}

struct MetalShaderShapeStyleDemo: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(ShaderLibrary.exampleGradient(.boundingRect))
            .frame(width: 240, height: 64)
    }
}

struct MetalShaderCanvasShadingDemo: View {
    var isEnabled = true

    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            context.fill(
                Path(roundedRect: bounds, cornerRadius: 16),
                with: .shader(ShaderLibrary.exampleGradient(.boundingRect), bounds: bounds)
            )
            context.opacity = isEnabled ? 1 : 0.35
            if let badge = context.resolveSymbol(id: "badge") {
                context.draw(badge, at: CGPoint(x: size.width / 2, y: size.height / 2))
            }
        } symbols: {
            Circle().fill(.white).frame(width: 32, height: 32).tag("badge")
        }
        .frame(width: 240, height: 64)
    }
}

struct MetalShaderCanvasFilterDemo: View {
    enum Filter {
        case color
        case distortion
        case layer
    }

    var filter: Filter = .color
    var amplitude: Float = MetalShaderExample.defaultAmplitude
    var isEnabled = true

    private var maxSampleOffset: CGSize {
        CGSize(width: CGFloat(MetalShaderExample.maxAmplitude), height: 0)
    }

    var body: some View {
        Canvas { context, size in
            context.drawLayer { layer in
                if isEnabled {
                    switch filter {
                    case .color:
                        layer.addFilter(.shadow(color: .black.opacity(0.4), radius: 4, y: 3))
                        layer.addFilter(.colorShader(ShaderLibrary.exampleTint(.color(.cyan))))
                    case .distortion:
                        layer.addFilter(
                            .distortionShader(
                                ShaderLibrary.exampleWave(.float(amplitude)),
                                maxSampleOffset: maxSampleOffset
                            )
                        )
                    case .layer:
                        layer.addFilter(
                            .layerShader(
                                ShaderLibrary.exampleChannelShift(.float(amplitude)),
                                maxSampleOffset: maxSampleOffset
                            )
                        )
                    }
                }
                let bounds = CGRect(x: 8, y: 4, width: size.width - 16, height: size.height - 16)
                layer.fill(
                    Path(roundedRect: bounds, cornerRadius: 16),
                    with: .linearGradient(
                        Gradient(colors: [.red, .yellow, .blue]),
                        startPoint: CGPoint(x: bounds.minX, y: 0),
                        endPoint: CGPoint(x: bounds.maxX, y: 0)
                    )
                )
            }
        }
        .frame(width: 240, height: 64)
    }
}

struct MetalShaderPattern: View {
    var body: some View {
        HStack(spacing: 0) {
            Color.red
            Color.green
            Color.blue
        }
        .frame(width: 240, height: 64)
        .overlay(Text("OpenSwiftUI").foregroundStyle(.white))
    }
}

// MARK: - Previews

#Preview("View Effects") {
    MetalShaderExample(section: .viewEffects)
}

#Preview("VisualEffect") {
    MetalShaderExample(section: .visualEffects)
}

#Preview("Shading") {
    MetalShaderExample(section: .shading)
}

#Preview("Canvas Filters") {
    MetalShaderExample(section: .canvasFilters)
}
