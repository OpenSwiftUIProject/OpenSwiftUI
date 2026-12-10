//
//  ContentView.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

struct ContentView: View {
    var body: some View {
        Color.red
            .modifier(MyModifier())
    }
}

private struct MyModifier: ViewModifier {
    var content: AnyView?

    func body(content: Content) -> some View {
        if let outerContent = self.content {
            VStack {
                outerContent
                content
            }
        } else {
            Color.green
                .modifier(MyModifier(content: AnyView(content)))
        }
    }
}

#Preview("Macro Preview") {
    ContentView()
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .previewDisplayName("Legacy Preview")
    }
}
