//
//  StateOrBindingTests.swift
//  OpenSwiftUICoreTests

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly) @testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

struct StateOrBindingTests {
    @Test
    func bindingCase() {
        var storage = 10
        let binding = Binding(get: { storage }, set: { storage = $0 })
        let property = StateOrBinding.binding(binding)

        #expect(property.wrappedValue == 10)
        property.wrappedValue = 20
        #expect(storage == 20)
        property.wrappedValue += 5
        #expect(storage == 25)

        let projected = property.projectedValue
        #expect(projected.location === binding.location)
        projected.wrappedValue = 30
        #expect(storage == 30)
        #expect(property.wrappedValue == 30)
    }

    @Test
    func stateCase() {
        let property = StateOrBinding(wrappedValue: 42)
        guard case .state = property else {
            Issue.record("init(wrappedValue:) should produce .state")
            return
        }
        #expect(property.wrappedValue == 42)
        property.wrappedValue = 99
        #expect(property.wrappedValue == 42)
        #expect(StateOrBinding<Int>._propertyBehaviors == 0)
    }

    @MainActor
    @Test(.disabled(if: attributeGraphVendor == .oag))
    func dynamicPropertyLifecycle() {
        struct Container {
            @StateOrBinding var value = 1

            init() {}
            init(_ binding: Binding<Int>) { _value = .binding(binding) }
        }

        let host = GraphHost(data: .init())
        var buffer = _DynamicPropertyBuffer()
        defer { buffer.destroy() }

        host.globalSubgraph.apply {
            var inputs = _GraphInputs(
                time: host.data.$time,
                phase: host.data.$phase,
                environment: host.data.$environment,
                transaction: host.data.$transaction
            )
            buffer.addFields(
                DynamicPropertyCache.fields(of: Container.self),
                container: _GraphValue(Attribute(value: Container())),
                inputs: &inputs,
                baseOffset: 0
            )
        }

        func update(_ container: inout Container) -> Bool {
            host.globalSubgraph.apply {
                withUnsafeMutablePointer(to: &container) {
                    buffer.update(container: $0, phase: .init())
                }
            }
        }

        var container = Container()
        #expect(update(&container) == true)
        #expect(container.value == 1)
        #expect(buffer.getState(type: Int.self)?.wrappedValue == 1)

        container.value = 2
        host.flushTransactions()
        container = Container()
        _ = update(&container)
        #expect(container.value == 2)

        container.$value.wrappedValue = 3
        host.flushTransactions()
        container = Container()
        _ = update(&container)
        #expect(container.value == 3)

        var external = 100
        container = Container(Binding(get: { external }, set: { external = $0 }))
        _ = update(&container)
        #expect(container.value == 100)
        #expect(buffer.getState(type: Int.self) == nil)
        container.value = 200
        #expect(external == 200)
    }
}
