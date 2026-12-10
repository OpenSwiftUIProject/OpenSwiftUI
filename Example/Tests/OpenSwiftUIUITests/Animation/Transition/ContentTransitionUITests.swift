//
//  ContentTransitionUITests.swift
//  OpenSwiftUIUITests

import SnapshotTesting
import Testing

@MainActor
@Suite(.snapshots(record: .never, diffTool: diffTool))
struct ContentTransitionUITests {
    @Test(arguments: [false, true])
    func numericText(countsDown: Bool) {
        struct ContentView: AnimationTestView {
            nonisolated static var model: AnimationTestModel {
                AnimationTestModel(times: [0, 0.05, 0.1, 0.15, 0.25, 0.5, 1.0])
            }

            let countsDown: Bool
            @State private var counter = 0

            var body: some View {
                VStack {
                    Text("\(counter)")
                        .contentTransition(.numericText(countsDown: countsDown))
                        .font(.title)
                    Text("\(counter)")
                        .font(.title)
                }
                .padding()
                .animation(.linear(duration: Self.model.duration), value: counter)
                .onAppear {
                    counter = 1
                }
            }
        }
        openSwiftUIAssertAnimationSnapshot(
            of: ContentView(countsDown: countsDown),
            testName: #function + "\(countsDown)"
        )
    }
}
