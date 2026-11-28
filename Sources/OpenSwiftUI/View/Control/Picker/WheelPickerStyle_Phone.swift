//
//  WheelPickerStyle_Phone.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 6F6D7FC252FF6BD4B4AE026DA1B17798 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - CustomWheelPickerRow

protocol CustomWheelPickerRow {
    associatedtype Identifier: Hashable
    associatedtype Cell: View

    var identifier: Identifier { get }
    var cell: Cell { get }
    var isDisabled: Bool { get }
}

// MARK: - CustomWheelPickerDataSource

protocol CustomWheelPickerDataSource {
    associatedtype Rows: Collection where Rows.Element: CustomWheelPickerRow

    var columnCount: Int { get }
    func rows(in column: Int) -> Rows
}

#if os(iOS) || os(visionOS)
import UIKit

// MARK: - UIKitPickerView

private class UIKitPickerView: UIPickerView {
    override func sizeThatFits(_ size: CGSize) -> CGSize {
        let superSize = super.sizeThatFits(size)
        if enableUnifiedLayout() {
            return CGSize(width: size.width, height: superSize.height)
        } else {
            return superSize
        }
    }
}

// MARK: - CoreCoordinator

private class CoreCoordinator<DataSource>: PlatformViewCoordinator, UIPickerViewDataSource, UIPickerViewDelegate where DataSource: CustomWheelPickerDataSource {
    var dataSource: DataSource
    var selection: Binding<[DataSource.Rows.Index]>
    var selectedRow: [Int: Int] = [:]

    init(dataSource: DataSource, selection: Binding<[DataSource.Rows.Index]>) {
        self.dataSource = dataSource
        self.selection = selection
        super.init()
    }

    func didSelectRow(_ row: Int, inComponent component: Int) {
        selectedRow[component] = row
    }

    func selectedRow(inComponent component: Int) -> Int? {
        selectedRow[component]
    }

    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        let rows = dataSource.rows(in: component)
        let index = rows.index(atOffset: row)
        if rows[index].isDisabled {
            let currentIndex = selection.wrappedValue[component]
            let currentRow = rows.offset(of: currentIndex)
            if currentRow != row {
                pickerView.selectRow(currentRow, inComponent: component, animated: false)
                didSelectRow(currentRow, inComponent: component)
            }
        } else if selection.wrappedValue[component] != index {
            selection.wrappedValue[component] = index
            didSelectRow(row, inComponent: component)
        }
    }

    func numberOfComponents(in pickerView: UIPickerView) -> Int {
        dataSource.columnCount
    }

    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        dataSource.rows(in: component).count
    }

    func pickerView(_ pickerView: UIPickerView, rowHeightForComponent component: Int) -> CGFloat {
        30
    }

    func pickerView(_ pickerView: UIPickerView, viewForRow row: Int, forComponent component: Int, reusing view: UIView?) -> UIView {
        let rows = dataSource.rows(in: component)
        let index = rows.index(atOffset: row)
        guard rows.indices.contains(index) else {
            return UIView()
        }
        let item = rows[index]
        let content = RootCellView(isDisabled: item.isDisabled) {
            item.cell
        }
        if let view = view as? _UIHostingView<RootCellView<DataSource.Rows.Element.Cell>> {
            view.rootView = content
            return view
        } else {
            return _UIHostingView(rootView: content)
        }
    }
}

// MARK: - RootCellView

private struct RootCellView<Content>: View where Content: View {
    var isDisabled: Bool
    @ViewBuilder var content: Content

    var body: some View {
        content.foregroundColor(isDisabled ? .tertiary : .primary)
    }
}

// MARK: - WheelPicker_Phone

struct WheelPicker_Phone<DataSource>: View where DataSource: CustomWheelPickerDataSource {
    var dataSource: DataSource
    var selection: Binding<[DataSource.Rows.Index]>

    var body: some View {
        UIKitWheelPicker(dataSource: dataSource, selection: selection)
            .font(.system(size: 21))
            .frame(maxHeight: 216)
    }
}

// MARK: - WheelPickerRow

struct WheelPickerRow<Identifier, Cell>: CustomWheelPickerRow where Identifier: Hashable, Cell: View {
    var identifier: Identifier
    var cell: Cell
    var isDisabled: Bool
}

// MARK: - UIKitWheelPicker

private struct UIKitWheelPicker<DataSource>: UIViewRepresentable where DataSource: CustomWheelPickerDataSource {
    let dataSource: DataSource
    let selection: Binding<[DataSource.Rows.Index]>

    func makeUIView(context: Context) -> UIPickerView {
        let view = UIKitPickerView(frame: .zero)
        view.delegate = context.coordinator
        return view
    }

    func updateUIView(_ uiView: UIPickerView, context: Context) {
        let coordinator = context.coordinator
        let oldDataSource = coordinator.dataSource
        let unchanged = compareValues(oldDataSource, dataSource)
        coordinator.dataSource = dataSource
        coordinator.selection = selection
        if !unchanged {
            uiView.reloadAllComponents()
        }
        let animated = context.transaction.animation != nil
        for component in 0 ..< uiView.numberOfComponents {
            let selectedRow = uiView.selectedRow(inComponent: component)
            let rows = dataSource.rows(in: component)
            let index = selection.wrappedValue[component]
            let row = rows.offset(of: index)
            guard selectedRow != row else {
                continue
            }
            if coordinator.selectedRow(inComponent: component) == row,
               oldDataSource.rows(in: component).map(\.identifier) == rows.map(\.identifier) {
                continue
            }
            uiView.selectRow(row, inComponent: component, animated: animated)
            coordinator.didSelectRow(row, inComponent: component)
        }
        if !enableUnifiedLayout() {
            uiView.setContentHuggingPriority(.defaultLow, for: .horizontal)
            uiView.setContentCompressionResistancePriority(.fittingSizeLevel, for: .horizontal)
            uiView.setContentCompressionResistancePriority(.fittingSizeLevel, for: .vertical)
        }
    }

    func makeCoordinator() -> CoreCoordinator<DataSource> {
        CoreCoordinator(dataSource: dataSource, selection: selection)
    }
}
#endif
