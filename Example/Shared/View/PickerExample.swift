//
//  PickerExample.swift
//  Shared

#if OPENSWIFTUI
import OpenSwiftUI
#else
import SwiftUI
#endif

struct PickerExample: View {
    @State private var selection: Color

    init(selection: Color = .green) {
        _selection = State(initialValue: selection)
    }

    var body: some View {
        VStack(spacing: 12) {
            Picker("Favorite color", selection: $selection) {
                Text("Red").tag(Color.red)
                Text("Green").tag(Color.green)
                Text("Blue").tag(Color.blue)
            }
            selection.frame(height: 16)
        }
        .padding()
    }
}

struct ReactionPaletteExample: View {
    private enum Reaction {
        case thumbsUp, thumbsDown, heart
    }

    @State private var selection: Reaction? = .heart

    var body: some View {
        Picker("Reaction", selection: $selection) {
            Label("Thumbs up", systemImage: "hand.thumbsup").tag(Reaction.thumbsUp)
            Label("Thumbs down", systemImage: "hand.thumbsdown").tag(Reaction.thumbsDown)
            Label("Love", systemImage: "heart").tag(Reaction.heart)
        }
        .pickerStyle(.palette)
    }
}

#Preview("Automatic") {
    PickerExample().pickerStyle(.automatic)
}

#Preview("Inline") {
    PickerExample().pickerStyle(.inline)
}

#Preview("Menu") {
    PickerExample().pickerStyle(.menu)
}

#Preview("Segmented") {
    PickerExample().pickerStyle(.segmented)
}

#Preview("Palette in a menu") {
    Menu("Reactions") {
        ReactionPaletteExample()
    }
}

#Preview("Palette outside a menu") {
    ReactionPaletteExample().padding()
}

#if os(macOS)
struct RadioGroupPickerExample: View {
    var body: some View {
        VStack(spacing: 0) {
            PickerExample()
            PickerExample(selection: .blue).horizontalRadioGroupLayout()
        }
        .pickerStyle(.radioGroup)
    }
}

#Preview("Radio group") {
    RadioGroupPickerExample()
}
#elseif os(iOS) || os(visionOS)
#Preview("Wheel") {
    PickerExample(selection: .blue).pickerStyle(.wheel)
}
#endif
