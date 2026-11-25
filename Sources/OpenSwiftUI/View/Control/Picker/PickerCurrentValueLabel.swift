//
//  PickerCurrentValueLabel.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 525496118B777FBEB0E5DD644D6BFAE3 (SwiftUI)

import OpenSwiftUICore

// MARK: - PickerCurrentValueLabel

struct PickerCurrentValueLabel<Options, SelectionValue>: View where Options: View, SelectionValue: Hashable {
    @OptionalViewAlias var currentValueLabel: PickerStyleConfiguration<SelectionValue>.CurrentValueLabel?
    @Binding var selection: SelectionValue
    var options: Options

    var body: some View {
        if let currentValueLabel {
            currentValueLabel
        } else {
            _VariadicView.Tree(Root(selection: selection)) {
                options
            }
        }
    }

    struct Root: _VariadicView.UnaryViewRoot {
        let selection: SelectionValue

        func body(children: _VariadicView.Children) -> some View {
            if !children.isEmpty {
                StaticIf(Semantics.EmptyPickerCurrentValueLabel.self) {
                    selectedIndex(for: children).map { children[$0] }
                } else: {
                    children[selectedIndex(for: children) ?? 0]
                }
            }
        }

        private func selectedIndex(for children: _VariadicView.Children) -> Int? {
            let index = children.tagIndex(selection)
            if index == nil {
                Log.externalWarning("Picker: the selection \"\(selection)\" is invalid and does not have an associated tag, this will give undefined results.")
            }
            return index
        }
    }
}
