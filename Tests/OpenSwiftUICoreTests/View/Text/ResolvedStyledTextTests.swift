//
//  ResolvedStyledTextTests.swift
//  OpenSwiftUICoreTests

#if canImport(Darwin)
import Foundation
@_spi(Private) @testable import OpenSwiftUICore
import Testing

struct ResolvedStyledTextTests {
    @Test
    func unanimatedRunCanChangeLengthBetweenOrdinaryRuns() throws {
        let source = try timerText("9")
        let next = try timerText("10")
        let differentUnit = try timerText("10", unit: "minutes")

        #expect(!source.requiresTransition(to: next))
        #expect(source.requiresTransition(to: differentUnit))
    }

    @Test
    func animatedRunRequiresTransitionWhenItsTextChanges() throws {
        let source = try timerText("9", strategy: .animated)
        let next = try timerText("10", strategy: .animated)

        #expect(source.requiresTransition(to: next))
    }

    @Test
    func changingInterpolationStrategyRequiresTransitionForTheSameText() throws {
        let source = try timerText("9", strategy: .unanimated)
        let next = try timerText("9", strategy: .animated)

        #expect(source.requiresTransition(to: next))
    }

    @Test(arguments: [
        (Text.WritingMode.horizontalTopToBottom, Axis.horizontal),
        (.verticalRightToLeft, .vertical),
    ])
    func numericTransitionSuppliesAxisForWritingMode(_ mode: Text.WritingMode, _ expectedAxis: Axis) throws {
        let text = try timerText("9", writingMode: mode)
        var state = ContentTransition.State(transition: .numericText(.fixed()))

        text.modifyTransition(state: &state, to: text)

        #expect(state.transition == .numericText(.fixed().axis(expectedAxis)))
    }

    private func timerText(
        _ digits: String,
        unit: String = "seconds",
        strategy: AttributeScopes.OpenSwiftUIAttributes.InterpolationStrategy = .unanimated,
        writingMode: Text.WritingMode = .horizontalTopToBottom
    ) throws -> ResolvedStyledText {
        var time = AttributedString(digits)
        time.interpolationStrategy = strategy
        let text = AttributedString("Time: ") + time + AttributedString(" " + unit)
        let storage = try NSAttributedString(text, including: \.openSwiftUI)
        var layout = TextLayoutProperties()
        layout.writingMode = writingMode
        return ResolvedStyledText.styledText(
            storage: storage,
            layoutProperties: layout,
            features: [.checkInterpolationStrategy]
        )
    }
}
#endif
