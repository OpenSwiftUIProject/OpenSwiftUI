//
//  ShaderGallery.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif
import Foundation

struct ShaderGallery: View {
    enum Item: String, CaseIterable, Identifiable {
        case aurora
        case orb
        case sheen
        case dissolve
        case flag
        case ripple
        case lens
        case glitch
        case blobs
        case waves
        case mesh
        case imagePaint

        var id: Self { self }

        var title: String {
            self == .imagePaint ? "Image Paint" : rawValue.capitalized
        }

        @ViewBuilder
        func view(time: Double) -> some View {
            switch self {
            case .aurora: ShaderGalleryAurora(time: time)
            case .orb: ShaderGalleryOrb(time: time)
            case .sheen: ShaderGallerySheen(time: time)
            case .dissolve: ShaderGalleryDissolve(time: time)
            case .flag: ShaderGalleryFlag(time: time)
            case .ripple: ShaderGalleryRipple(time: time)
            case .lens: ShaderGalleryLens(time: time)
            case .glitch: ShaderGalleryGlitch(time: time)
            case .blobs: ShaderGalleryBlobs(time: time)
            case .waves: ShaderGalleryWaves(time: time)
            case .mesh: ShaderGalleryMesh(time: time)
            case .imagePaint: ShaderGalleryImagePaint(time: time)
            }
        }
    }

    @State private var item: Item
    @State private var start = Date()

    init(item: Item = .aurora) {
        _item = State(initialValue: item)
    }

    var body: some View {
        VStack(spacing: 16) {
            FlowLayout(alignment: .center) {
                ForEach(Item.allCases) { candidate in
                    Text(candidate.title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(candidate == item ? Color.white : Color.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(candidate == item ? ShaderGalleryPalette.violet : Color.gray.opacity(0.2))
                        )
                        .onTapGesture {
                            item = candidate
                        }
                }
            }
            TimelineView(.animation) { timeline in
                item.view(time: timeline.date.timeIntervalSince(start))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(ShaderGalleryPalette.backdrop)
        }
        .padding()
    }
}

struct ShaderGalleryAurora: View {
    var time: Double

    var body: some View {
        Rectangle()
            .fill(ShaderLibrary.aurora(.boundingRect, .float(time)))
            .overlay(
                VStack(spacing: 10) {
                    Text("OpenSwiftUI")
                        .font(.system(size: 54, weight: .bold))
                    Text("Rectangle().fill(shader)")
                        .font(.system(size: 17, weight: .medium, design: .monospaced))
                        .opacity(0.8)
                }
                .foregroundStyle(Color.white)
            )
    }
}

struct ShaderGalleryOrb: View {
    var time: Double

    var body: some View {
        Rectangle()
            .fill(ShaderLibrary.orb(.boundingRect, .float(time)))
    }
}

struct ShaderGallerySheen: View {
    var time: Double

    var body: some View {
        VStack(spacing: 22) {
            Image("logo")
                .resizable()
                .frame(width: 180, height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 40))
            Text("OpenSwiftUI")
                .font(.system(size: 60, weight: .heavy))
                .foregroundStyle(Color.white)
        }
        .padding(40)
        .colorEffect(ShaderLibrary.sheen(.boundingRect, .float(time)))
    }
}

struct ShaderGalleryDissolve: View {
    var time: Double

    var body: some View {
        let phase = time.truncatingRemainder(dividingBy: 4) / 4
        let progress = phase < 0.5 ? phase * 2 : (1 - phase) * 2
        ShaderGalleryBoard()
            .frame(width: 380, height: 380)
            .colorEffect(ShaderLibrary.dissolve(.float(progress)))
    }
}

struct ShaderGalleryFlag: View {
    var time: Double

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0 ..< 5, id: \.self) { index in
                LinearGradient(
                    colors: [
                        ShaderGalleryPalette.tiles[(index + 4) % 8],
                        ShaderGalleryPalette.tiles[(index + 5) % 8],
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
        }
        .overlay(
            Text("distortionEffect")
                .font(.system(size: 40, weight: .bold))
                .foregroundStyle(Color.white)
        )
        .frame(width: 420, height: 260)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .distortionEffect(
            ShaderLibrary.flag(.boundingRect, .float(time), .float(16)),
            maxSampleOffset: CGSize(width: 24, height: 40)
        )
        .padding(50)
    }
}

struct ShaderGalleryRipple: View {
    var time: Double

    private let period = 1.8
    private let origins: [CGPoint] = [
        CGPoint(x: 0.28, y: 0.3), CGPoint(x: 0.74, y: 0.66), CGPoint(x: 0.5, y: 0.5),
        CGPoint(x: 0.2, y: 0.78), CGPoint(x: 0.8, y: 0.24),
    ]

    var body: some View {
        let index = Int(time / period)
        let local = time - Double(index) * period
        let unit = origins[index % origins.count]
        GeometryReader { proxy in
            ShaderGalleryBoard()
                .layerEffect(
                    ShaderLibrary.ripple(
                        .float2(CGPoint(x: unit.x * proxy.size.width, y: unit.y * proxy.size.height)),
                        .float(local),
                        .float(12),
                        .float(18),
                        .float(3.6),
                        .float(380)
                    ),
                    maxSampleOffset: CGSize(width: 16, height: 16)
                )
        }
        .frame(width: 380, height: 380)
    }
}

struct ShaderGalleryLens: View {
    var time: Double

    var body: some View {
        GeometryReader { proxy in
            let center = CGPoint(
                x: proxy.size.width * (0.5 + 0.3 * cos(time * 0.9)),
                y: proxy.size.height * (0.5 + 0.3 * sin(time * 1.3))
            )
            ShaderGalleryBoard()
                .layerEffect(
                    ShaderLibrary.lens(.float2(center), .float(92), .float(0.55)),
                    maxSampleOffset: CGSize(width: 92, height: 92)
                )
        }
        .frame(width: 380, height: 380)
    }
}

struct ShaderGalleryGlitch: View {
    var time: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("import OpenSwiftUI")
                .font(.system(size: 30, weight: .semibold, design: .monospaced))
                .foregroundStyle(ShaderGalleryPalette.lilac)
            Text("Metal shaders,\non any view.")
                .font(.system(size: 52, weight: .heavy))
                .foregroundStyle(Color.white)
            HStack(spacing: 10) {
                ForEach(0 ..< 4, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 10)
                        .fill(ShaderGalleryPalette.tiles[index + 4])
                        .frame(width: 72, height: 44)
                }
            }
        }
        .padding(36)
        .layerEffect(
            ShaderLibrary.glitch(.boundingRect, .float(time), .float(7)),
            maxSampleOffset: CGSize(width: 32, height: 0)
        )
    }
}

struct ShaderGalleryBlobs: View {
    var time: Double

    var body: some View {
        let lilac = ShaderGalleryPalette.lilac
        Canvas { context, size in
            context.addFilter(
                .alphaThreshold(min: 0.5, color: lilac)
            )
            context.addFilter(.blur(radius: 18))
            context.drawLayer { layer in
                for blob in blobs(in: size) {
                    layer.fill(blob, with: .color(.white))
                }
            }
        }
    }

    private func blobs(in size: CGSize) -> [Path] {
        (0 ..< 9).map { index in
            let phase = time * (0.5 + 0.11 * Double(index)) + Double(index) * 1.7
            let radius = 42.0 + 12.0 * sin(phase * 0.8 + Double(index))
            let center = CGPoint(
                x: size.width * (0.5 + 0.34 * cos(phase)),
                y: size.height * (0.5 + 0.30 * sin(phase * 1.31))
            )
            return Path(ellipseIn: CGRect(
                x: center.x - radius, y: center.y - radius,
                width: radius * 2, height: radius * 2
            ))
        }
    }
}

struct ShaderGalleryWaves: View {
    var time: Double

    var body: some View {
        Canvas { context, size in
            let gradient = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [
                    ShaderGalleryPalette.blue,
                    ShaderGalleryPalette.violet,
                    ShaderGalleryPalette.pink,
                ]),
                startPoint: .zero,
                endPoint: CGPoint(x: size.width, y: 0)
            )
            context.blendMode = .plusLighter
            for curve in curves(in: size) {
                context.opacity = curve.opacity
                context.stroke(
                    curve.path, with: gradient, lineWidth: 1.6
                )
            }
        }
    }

    private func curves(in size: CGSize) -> [(path: Path, opacity: Double)] {
        let count = 30
        let steps = 110
        return (0 ..< count).map { index in
            let t = Double(index) / Double(count - 1)
            var path = Path()
            for step in 0 ... steps {
                let x = Double(step) / Double(steps)
                let envelope = sin(x * Double.pi)
                let y = 0.5
                    + 0.30 * sin(x * 6.0 + time * 1.1 + t * 2.6) * envelope * (0.35 + 0.65 * t)
                    + 0.05 * sin(x * 19.0 - time * 2.3 + t * 8.0) * envelope
                let point = CGPoint(x: x * size.width, y: y * size.height)
                if step == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
            return (path, 0.35 + 0.5 * t)
        }
    }
}

struct ShaderGalleryMesh: View {
    var time: Double

    var body: some View {
        let a = Float(0.5 + 0.22 * sin(time * 0.9))
        let b = Float(0.5 + 0.22 * cos(time * 0.7))
        MeshGradient(
            width: 3,
            height: 3,
            points: [
                [0, 0], [a, 0], [1, 0],
                [0, b], [b, a], [1, 1 - b],
                [0, 1], [1 - a, 1], [1, 1],
            ],
            colors: [
                ShaderGalleryPalette.violet, ShaderGalleryPalette.blue, ShaderGalleryPalette.pink,
                ShaderGalleryPalette.blue, Color.white, ShaderGalleryPalette.violet,
                ShaderGalleryPalette.pink, ShaderGalleryPalette.violet, ShaderGalleryPalette.blue,
            ]
        )
    }
}

struct ShaderGalleryImagePaint: View {
    var time: Double

    var body: some View {
        RoundedRectangle(cornerRadius: 40)
            .fill(ImagePaint(image: Image("logo"), scale: 0.085 + 0.025 * sin(time * 0.9)))
            .frame(width: 540, height: 380)
    }
}

struct ShaderGalleryBoard: View {
    var columns = 4
    var rows = 4
    var spacing: CGFloat = 12

    var body: some View {
        VStack(spacing: spacing) {
            ForEach(0 ..< rows, id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(0 ..< columns, id: \.self) { column in
                        let index = (row * 3 + column * 5) % ShaderGalleryPalette.tiles.count
                        RoundedRectangle(cornerRadius: 14)
                            .fill(ShaderGalleryPalette.tiles[index])
                            .overlay(
                                Text("\(1 << (1 + (row * columns + column) % 10))")
                                    .font(.system(size: 26, weight: .bold))
                                    .foregroundStyle(Color.black.opacity(0.62))
                            )
                    }
                }
            }
        }
        .padding(spacing)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color(red: 0.73, green: 0.68, blue: 0.63)))
    }
}

enum ShaderGalleryPalette {
    static let backdrop = Color(red: 0.03, green: 0.03, blue: 0.05)
    static let violet = Color(red: 0.31, green: 0.0, blue: 0.75)
    static let lilac = Color(red: 0.70, green: 0.61, blue: 1.0)
    static let pink = Color(red: 0.91, green: 0.47, blue: 0.98)
    static let blue = Color(red: 0.48, green: 0.64, blue: 1.0)
    static let tiles: [Color] = [
        Color(red: 0.93, green: 0.89, blue: 0.85),
        Color(red: 0.95, green: 0.69, blue: 0.47),
        Color(red: 0.96, green: 0.49, blue: 0.37),
        Color(red: 0.93, green: 0.81, blue: 0.45),
        Color(red: 0.48, green: 0.64, blue: 1.0),
        Color(red: 0.70, green: 0.61, blue: 1.0),
        Color(red: 0.91, green: 0.47, blue: 0.98),
        Color(red: 0.36, green: 0.84, blue: 0.67),
    ]
}

#Preview {
    ShaderGallery()
}
