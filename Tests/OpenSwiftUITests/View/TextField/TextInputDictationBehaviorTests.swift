//
//  TextInputDictationBehaviorTests.swift
//  OpenSwiftUITests

#if os(iOS) || os(visionOS)
import OpenSwiftUI
import Testing

struct TextInputDictationBehaviorTests {
    @Test
    func activationEquality() {
        #expect(TextInputDictationActivation.onSelect == .onSelect)
        #expect(TextInputDictationActivation.onLook == .onLook)
        #expect(TextInputDictationActivation.onSelect != .onLook)
    }

    @Test
    func behaviorEquality() {
        #expect(TextInputDictationBehavior.automatic == .automatic)
        #expect(TextInputDictationBehavior.inline(activation: .onSelect) == .inline(activation: .onSelect))
        #expect(TextInputDictationBehavior.inline(activation: .onLook) == .inline(activation: .onLook))
        #expect(TextInputDictationBehavior.inline(activation: .onSelect) != .inline(activation: .onLook))
        #expect(TextInputDictationBehavior.automatic != .inline(activation: .onSelect))
        #expect(TextInputDictationBehavior.automatic != .inline(activation: .onLook))
        #if os(visionOS)
        #expect(TextInputDictationBehavior.preventDictation == .preventDictation)
        #expect(TextInputDictationBehavior.preventDictation != .automatic)
        #expect(TextInputDictationBehavior.preventDictation != .inline(activation: .onSelect))
        #endif
    }
}
#endif
