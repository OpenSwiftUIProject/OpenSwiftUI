//
//  StateOrBinding.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

// MARK: - StateOrBinding

@propertyWrapper
package enum StateOrBinding<Value>: DynamicProperty {
    case state(State<Value>)
    case binding(Binding<Value>)

    package init(wrappedValue: Value) {
        self = .state(State(wrappedValue: wrappedValue))
    }

    package var wrappedValue: Value {
        get {
            switch self {
            case let .state(state):
                state.wrappedValue
            case let .binding(binding):
                binding.wrappedValue
            }
        }
        nonmutating set {
            switch self {
            case let .state(state):
                state.wrappedValue = newValue
            case let .binding(binding):
                binding.wrappedValue = newValue
            }
        }
    }

    package var projectedValue: Binding<Value> {
        switch self {
        case let .state(state):
            state.projectedValue
        case let .binding(binding):
            binding.projectedValue
        }
    }
}
