//
//  NumericTextTransitionExample.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

struct NumericTextTransitionExample: View {
    @State private var counter = 0

    var body: some View {
        VStack {
            Text("\(counter)")
                .contentTransition(.numericText())
                .font(.title)
            Text("\(counter)")
                .font(.title)
        }
        .padding()
        .onTapGesture {
            withAnimation(.interactiveSpring) {
                counter += 1
            }
        }
    }
}

#Preview {
    NumericTextTransitionExample()
}
