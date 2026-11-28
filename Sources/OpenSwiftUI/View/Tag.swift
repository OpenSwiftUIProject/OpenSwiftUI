//
//  Tag.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

public import OpenSwiftUICore

// MARK: - _VariadicView.Children + Tag

@available(OpenSwiftUI_v4_0, *)
extension _VariadicView.Children {
    @_spi(Private)
    public func tagIndex<V>(_ value: Binding<V>) -> Binding<Int?> where V: Hashable {
        value.projectingTagIndex(viewList: list)
    }

    @_spi(Private)
    public func tagIndex<V>(_ value: V) -> Int? where V: Hashable {
        var start = 0
        var result: Int?
        var index = 0
        list.applySublists(from: &start, list: nil) { sublist in
            if sublist.traits.tag(for: V.self) == .some(value),
               !sublist.traits.isAuxiliaryContent {
                result = index
                return false
            }
            index &+= sublist.count
            return true
        }
        return result
    }
}

// MARK: - _VariadicView.Children.Element + Tag

extension _VariadicView.Children.Element {
    @_spi(Private)
    @available(OpenSwiftUI_v4_0, *)
    @MainActor
    @preconcurrency
    public func tag<V>(for type: V.Type = V.self) -> V? where V: Hashable {
        traits.tag(for: type)
    }
}
