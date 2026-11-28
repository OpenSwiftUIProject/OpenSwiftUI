//
//  SegmentedControl.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 6879B49D91C6E10F62E4345439470A95 (SwiftUI)

@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - _SegmentedControlContainer

private struct _SegmentedControlContainer<SelectionValue>: _VariadicView.UnaryViewRoot where SelectionValue: Hashable {
    var configuration: PickerStyleConfiguration<SelectionValue>

    func body(children: _VariadicView.Children) -> some View {
        let segments = SubviewsCollection(children)
        return ResolvedSegmentedControl(
            selectedIndices: configuration.selectedBoundIndices(
                children: segments
            ),
            segments: segments
        )
    }
}

// MARK: - _SegmentedControl

struct _SegmentedControl<SelectionValue, Content>: PrimitiveView, UnaryView where SelectionValue: Hashable, Content: View {
    private var _tree: _VariadicView.Tree<_SegmentedControlContainer<SelectionValue>, Content>

    init(configuration: PickerStyleConfiguration<SelectionValue>, @ViewBuilder content: () -> Content) {
        _tree = .init(_SegmentedControlContainer(configuration: configuration), content: content)
    }

    nonisolated static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        _VariadicView.Tree._makeView(view: view[offset: { .of(&$0._tree) }], inputs: inputs)
    }
}

// MARK: - ResolvedSegmentedControl

struct ResolvedSegmentedControl: View {
    var segments: SubviewsCollection
    var selectedIndex: Binding<Int?>
    var selectedIndices: [Binding<Int?>]
    @Environment(\.segmentedControlStyle) private var style

    init(selectedIndices: [Binding<Int?>], segments: SubviewsCollection) {
        self.segments = segments
        self.selectedIndices = selectedIndices
        selectedIndex = Binding {
            selectedIndices[0].wrappedValue
        } set: { index in
            for binding in selectedIndices {
                binding.wrappedValue = index
            }
        }
    }

    var body: AnyView {
        style.body(configuration: self)
    }
}
