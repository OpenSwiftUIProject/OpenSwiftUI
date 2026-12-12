//
//  MaskExample.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

struct MaskExample: View {
    var body: some View {
        Image(systemName: "envelope.badge.fill")
            .foregroundColor(Color.blue)
            .font(.system(size: 128, weight: .regular))
            .mask {
                Rectangle().opacity(0.1)
            }
    }
}

#Preview {
    MaskExample()
}
