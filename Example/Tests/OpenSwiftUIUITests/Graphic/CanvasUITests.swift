//
//  CanvasUITests.swift
//  OpenSwiftUIUITests

import SnapshotTesting
import Testing
@testable import TestingHost

@MainActor
@Suite(.snapshots(record: .never, diffTool: diffTool))
struct CanvasUITests {
    private static let snapshotSize = CGSize(width: 320, height: 220)

    // MARK: - Canvas DocC

    @Test
    func strokeEllipse() {
        openSwiftUIAssertSnapshot(
            of: CanvasStrokeEllipseExample(),
            size: Self.snapshotSize
        )
    }

    @Test
    func scatterPlot() {
        openSwiftUIAssertSnapshot(
            of: CanvasScatterPlotExample(),
            size: Self.snapshotSize
        )
    }

    // MARK: - GraphicsContext DocC

    @Test
    func filledEllipse() {
        openSwiftUIAssertSnapshot(
            of: GraphicsContextFilledEllipseExample(),
            size: Self.snapshotSize
        )
    }

    @Test
    func clippedEllipse() {
        openSwiftUIAssertSnapshot(
            of: GraphicsContextClippedEllipseExample(),
            size: Self.snapshotSize
        )
    }

    @Test
    func copiedContext() {
        openSwiftUIAssertSnapshot(
            of: GraphicsContextCopiedContextExample(),
            size: Self.snapshotSize
        )
    }

    // MARK: - Additional Coverage

    @Test
    func symbols() {
        struct ContentView: View {
            private enum SymbolID: Int {
                case dot
                case pill
                case missing
            }

            var body: some View {
                Canvas { context, size in
                    context.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .color(Color(white: 0.95))
                    )

                    if let dot = context.resolveSymbol(id: SymbolID.dot) {
                        context.draw(dot, at: CGPoint(x: 20, y: 20), anchor: .topLeading)
                        context.draw(dot, at: CGPoint(x: size.width / 2, y: size.height / 2), anchor: .center)
                        context.draw(dot, at: CGPoint(x: size.width - 20, y: size.height - 20), anchor: .bottomTrailing)
                    }

                    if let pill = context.resolveSymbol(id: SymbolID.pill) {
                        context.draw(pill, in: CGRect(x: 20, y: 120, width: 96, height: 48))
                        context.draw(pill, at: CGPoint(x: size.width - 20, y: 20), anchor: .topTrailing)
                    }

                    if let missing = context.resolveSymbol(id: SymbolID.missing) {
                        context.draw(missing, in: CGRect(origin: .zero, size: size))
                    }
                } symbols: {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 28, height: 28)
                        .tag(SymbolID.dot)
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.purple)
                        .frame(width: 48, height: 24)
                        .tag(SymbolID.pill)
                }
                .frame(width: 300, height: 200)
                .border(Color.gray)
            }
        }

        openSwiftUIAssertSnapshot(
            of: ContentView(),
            size: Self.snapshotSize
        )
    }

    @Test
    func transformsAndLayers() {
        struct ContentView: View {
            var body: some View {
                Canvas { context, size in
                    let gradient = Gradient(colors: [
                        Color(red: 0.95, green: 0.3, blue: 0.25),
                        Color(red: 0.98, green: 0.72, blue: 0.2),
                        Color(red: 0.2, green: 0.65, blue: 0.95),
                    ])
                    context.fill(
                        Path(CGRect(origin: .zero, size: size)),
                        with: .linearGradient(
                            gradient,
                            startPoint: .zero,
                            endPoint: CGPoint(x: size.width, y: size.height)
                        )
                    )

                    context.drawLayer { layerContext in
                        layerContext.opacity = 0.75
                        layerContext.translateBy(x: size.width / 2, y: size.height / 2)
                        layerContext.rotate(by: .degrees(25))
                        layerContext.fill(
                            Path(CGRect(x: -70, y: -32, width: 140, height: 64)),
                            with: .color(.blue)
                        )
                        layerContext.fill(
                            Path(CGRect(x: -35, y: -16, width: 70, height: 32)),
                            with: .color(.white)
                        )
                    }

                    var scaledContext = context
                    scaledContext.translateBy(x: 24, y: 24)
                    scaledContext.scaleBy(x: 1.5, y: 0.8)
                    scaledContext.stroke(
                        Path(ellipseIn: CGRect(x: 0, y: 0, width: 44, height: 44)),
                        with: .color(.white),
                        lineWidth: 3
                    )
                }
                .frame(width: 300, height: 200)
            }
        }

        openSwiftUIAssertSnapshot(
            of: ContentView(),
            size: Self.snapshotSize
        )
    }

    @Test
    func opaqueAndOffset() {
        struct ContentView: View {
            var body: some View {
                ZStack(alignment: .topLeading) {
                    Color(white: 0.9)
                    Canvas(opaque: true) { context, size in
                        context.fill(
                            Path(CGRect(origin: .zero, size: size)),
                            with: .color(.white)
                        )
                        context.fill(
                            Path(CGRect(x: 16, y: 16, width: size.width - 32, height: size.height - 32)),
                            with: .color(.green)
                        )
                        context.stroke(
                            Path(ellipseIn: CGRect(x: 24, y: 24, width: size.width - 48, height: size.height - 48)),
                            with: .color(.blue),
                            lineWidth: 4
                        )
                    }
                    .frame(width: 220, height: 140)
                    .padding(.top, 24)
                    .padding(.leading, 32)
                }
                .frame(width: 300, height: 200)
            }
        }

        openSwiftUIAssertSnapshot(
            of: ContentView(),
            size: Self.snapshotSize
        )
    }
}
