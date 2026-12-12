//
//  ImageRendererExample.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

// ImageRenderer-1
struct ImageRendererExample: View {
    var body: some View {
        let renderer = ImageRenderer(content: award)
        if let image = renderer.cgImage {
            Image(decorative: image, scale: renderer.scale)
        }
    }

    private var award: some View {
        VStack {
            Image(systemName: "trophy")
                .resizable()
                .frame(width: 200, height: 200)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .shadow(color: .mint, radius: 5)
            Text(verbatim: "Taylor")
                .font(.largeTitle)
            Text(verbatim: "June 10, 2024")
        }
        .multilineTextAlignment(.center)
        .frame(width: 200, height: 290)
    }
}

// Image-2
struct RenderedImageExample: View {
    var body: some View {
        let size = CGSize(width: 300, height: 200)
        Image(size: size) { context in
            context.fill(
                Path(ellipseIn: CGRect(origin: .zero, size: size)),
                with: .linearGradient(
                    Gradient(colors: [.yellow, .orange]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: size.width, y: size.height)
                )
            )
        }
    }
}

#Preview("ImageRendererExample") {
    ImageRendererExample()
}

#Preview("RenderedImageExample") {
    RenderedImageExample()
}
