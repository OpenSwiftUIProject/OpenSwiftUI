//
//  CanvasExample.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

// Examples adapted from the Canvas and GraphicsContext documentation.

struct CanvasExample: View {
    enum Example: String, CaseIterable, Identifiable {
        case strokeEllipse
        case scatterPlot
        case filledEllipse
        case clippedEllipse
        case copiedContext

        var id: Self { self }

        var title: String {
            switch self {
            case .strokeEllipse: "Stroke Ellipse"
            case .scatterPlot: "Scatter Plot"
            case .filledEllipse: "Filled Ellipse"
            case .clippedEllipse: "Clipped Ellipse"
            case .copiedContext: "Copied Context"
            }
        }
    }

    @State private var selection: Example

    init(selection: Example = .strokeEllipse) {
        _selection = State(initialValue: selection)
    }

    var body: some View {
        VStack(spacing: 16) {
            Picker("Example", selection: $selection) {
                ForEach(Example.allCases) { example in
                    Text(example.title).tag(example)
                }
            }.pickerStyle(.segmented)
            switch selection {
            case .strokeEllipse:
                CanvasStrokeEllipseExample()
            case .scatterPlot:
                CanvasScatterPlotExample()
            case .filledEllipse:
                GraphicsContextFilledEllipseExample()
            case .clippedEllipse:
                GraphicsContextClippedEllipseExample()
            case .copiedContext:
                GraphicsContextCopiedContextExample()
            }
        }
        .padding()
    }
}

// MARK: - Canvas DocC

// Canvas-1
struct CanvasStrokeEllipseExample: View {
    var body: some View {
        Canvas { context, size in
            context.stroke(
                Path(ellipseIn: CGRect(origin: .zero, size: size)),
                with: .color(.green),
                lineWidth: 4
            )
        }
        .frame(width: 300, height: 200)
        .border(Color.blue)
    }
}

// Canvas-init-1
struct ScatterPlotView<Mark: View>: View {
    let rects: [CGRect]
    let mark: Mark

    enum SymbolID: Int {
        case mark
    }

    var body: some View {
        Canvas { context, _ in
            if let mark = context.resolveSymbol(id: SymbolID.mark) {
                for rect in rects {
                    context.draw(mark, in: rect)
                }
            }
        } symbols: {
            mark.tag(SymbolID.mark)
        }
        .frame(width: 300, height: 200)
        .border(Color.blue)
    }
}

// Canvas-init-1 (deterministic rects in place of random data)
struct CanvasScatterPlotExample: View {
    var body: some View {
        ScatterPlotView(
            rects: Self.sampleRects,
            mark: Image(systemName: "circle")
        )
    }

    private static let sampleRects: [CGRect] = (1 ... 50).map { index in
        let markSize: CGFloat = 14
        let inset: CGFloat = 12
        let x = inset + halton(index, base: 2) * (300 - inset * 2 - markSize)
        let y = inset + halton(index, base: 3) * (200 - inset * 2 - markSize)
        return CGRect(x: x, y: y, width: markSize, height: markSize)
    }

    private static func halton(_ index: Int, base: Int) -> CGFloat {
        var result: CGFloat = 0
        var fraction: CGFloat = 1
        var value = index
        while value > 0 {
            fraction /= CGFloat(base)
            result += fraction * CGFloat(value % base)
            value /= base
        }
        return result
    }
}

// MARK: - GraphicsContext DocC

// GraphicsContext-1
struct GraphicsContextFilledEllipseExample: View {
    var body: some View {
        Canvas { context, size in
            context.fill(
                Path(ellipseIn: CGRect(origin: .zero, size: size)),
                with: .color(.green)
            )
        }
        .frame(width: 300, height: 200)
    }
}

// GraphicsContext-2
struct GraphicsContextClippedEllipseExample: View {
    var body: some View {
        Canvas { context, size in
            let halfSize = size.applying(CGAffineTransform(scaleX: 0.5, y: 0.5))
            context.clip(to: Path(CGRect(origin: .zero, size: halfSize)))
            context.fill(
                Path(ellipseIn: CGRect(origin: .zero, size: size)),
                with: .color(.green)
            )
        }
        .frame(width: 300, height: 200)
    }
}

// GraphicsContext-3
struct GraphicsContextCopiedContextExample: View {
    var body: some View {
        Canvas { context, size in
            // Create a copy of the context to draw a clipped ellipse.
            var maskedContext = context
            let halfSize = size.applying(CGAffineTransform(scaleX: 0.5, y: 0.5))
            maskedContext.clip(to: Path(CGRect(origin: .zero, size: halfSize)))
            maskedContext.fill(
                Path(ellipseIn: CGRect(origin: .zero, size: size)),
                with: .color(.green)
            )

            // Go back to the original context to draw the rectangle.
            let origin = CGPoint(x: size.width / 4, y: size.height / 4)
            context.fill(
                Path(CGRect(origin: origin, size: halfSize)),
                with: .color(.blue)
            )
        }
        .frame(width: 300, height: 200)
    }
}

#Preview {
    CanvasExample()
}
