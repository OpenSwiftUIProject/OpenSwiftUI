//
//  PickerContent.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete (Blocked by Section)
//  ID: 7AD5F459D455E199176BC90D47D4BC88 (SwiftUI)

@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - PickerContent

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
public protocol PickerContent {
    associatedtype SelectionValue: Hashable = Body.SelectionValue
    associatedtype _IdentifiedView: View = _PickerContentBodyAdaptor<Self>

    var _identifiedView: _IdentifiedView { get }

    associatedtype Body: PickerContent

    @PickerBuilder<SelectionValue>
    @MainActor
    @preconcurrency
    var body: Body { get }
}

extension PickerContent {
    func bodyError() -> Body {
        fatalError("body of \(_typeName(Self.self, qualified: false)) should not be called")
    }
}

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
extension PickerContent where _IdentifiedView == _PickerContentBodyAdaptor<Self> {
    public var _identifiedView: _PickerContentBodyAdaptor<Self> {
        _PickerContentBodyAdaptor(content: self)
    }
}

// MARK: - _PickerContentBodyAdaptor

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
public struct _PickerContentBodyAdaptor<C>: View where C: PickerContent {
    @NestedDynamicProperties private var content: C

    nonisolated init(content: C) {
        _content = NestedDynamicProperties(wrappedValue: content)
    }

    public var body: C.Body._IdentifiedView {
        content.body._identifiedView
    }
}

@_spi(_)
@available(*, unavailable)
extension _PickerContentBodyAdaptor: Sendable {}

// MARK: - PrimitivePickerContent

protocol PrimitivePickerContent: PickerContent where Body == Self {}

extension PrimitivePickerContent {
    public var body: Self {
        bodyError()
    }
}

// MARK: - PickerBuilder

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
@resultBuilder
public struct PickerBuilder<SelectionValue> where SelectionValue: Hashable {
    public struct Content<C>: View where C: PickerContent {
        @NestedDynamicProperties var content: C

        nonisolated init(_ content: C) {
            _content = NestedDynamicProperties(wrappedValue: content)
        }

        public var body: some View {
            content._identifiedView
        }
    }

    public struct ContentWithFooter<C, Footer>: View where C: PickerContent, Footer: View {
        @NestedDynamicProperties var content: C
        var footer: Footer

        nonisolated init(content: C, footer: Footer) {
            _content = NestedDynamicProperties(wrappedValue: content)
            self.footer = footer
        }

        public var body: some View {
            content._identifiedView
            Divider()._untagged()
            footer._untagged()
        }
    }

    @_alwaysEmitIntoClient
    public static func buildExpression<Content>(_ content: Content) -> Content
    where SelectionValue == Content.SelectionValue, Content: PickerContent {
        content
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<Content>(_ content: Content) -> Content
    where SelectionValue == Content.SelectionValue, Content: PickerContent {
        content
    }

    @_alwaysEmitIntoClient
    public static func buildIf<Content>(_ content: Content?) -> Content?
    where SelectionValue == Content.SelectionValue, Content: PickerContent {
        content
    }

    @_alwaysEmitIntoClient
    public static func buildEither<T, F>(first: T) -> _ConditionalContent<T, F>
    where SelectionValue == T.SelectionValue, T: PickerContent, F: PickerContent, T.SelectionValue == F.SelectionValue {
        .init(storage: .trueContent(first))
    }

    @_alwaysEmitIntoClient
    public static func buildEither<T, F>(second: F) -> _ConditionalContent<T, F>
    where SelectionValue == T.SelectionValue, T: PickerContent, F: PickerContent, T.SelectionValue == F.SelectionValue {
        .init(storage: .falseContent(second))
    }
}

@_spi(_)
@available(*, unavailable)
extension PickerBuilder: Sendable {}

@_spi(_)
@available(*, unavailable)
extension PickerBuilder.Content: Sendable {}

@_spi(_)
@available(*, unavailable)
extension PickerBuilder.ContentWithFooter: Sendable {}

// MARK: - _ConditionalContent + PickerContent

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
extension _ConditionalContent: PickerContent
where TrueContent: PickerContent, FalseContent: PickerContent, TrueContent.SelectionValue == FalseContent.SelectionValue {
    public typealias SelectionValue = TrueContent.SelectionValue
    public typealias Body = Self

    @usableFromInline
    init(storage: Storage) {
        self.init(__storage: storage)
    }

    public var _identifiedView: _ConditionalContent<TrueContent._IdentifiedView, FalseContent._IdentifiedView> {
        switch storage {
        case let .trueContent(content):
            .init(__storage: .trueContent(content._identifiedView))
        case let .falseContent(content):
            .init(__storage: .falseContent(content._identifiedView))
        }
    }

    public var body: Self {
        return bodyError()
    }
}

// MARK: - Optional + PickerContent

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
extension Optional: PickerContent where Wrapped: PickerContent {
    public typealias SelectionValue = Wrapped.SelectionValue
    public typealias Body = Self

    @inlinable
    public var _identifiedView: Wrapped._IdentifiedView? {
        map(\._identifiedView)
    }

    public var body: Self {
        return bodyError()
    }
}

// MARK: - ForEach + PickerContent

@_spi(_)
@available(OpenSwiftUI_v4_4, *)
extension ForEach: PickerContent where Content: PickerContent {
    public typealias SelectionValue = Content.SelectionValue
    public typealias Body = Self

    public init<SV>(
        _ data: Data,
        id: KeyPath<Data.Element, ID>,
        @PickerBuilder<SV> content: @escaping (Data.Element) -> Content
    ) where SV == Content.SelectionValue {
        self.init(data, idGenerator: .keyPath(id), content: content)
    }

    public var _identifiedView: ForEach<Data, ID, Content._IdentifiedView> {
        ForEach<Data, ID, Content._IdentifiedView>(self, transform: \._identifiedView)
    }

    public var body: Self {
        return bodyError()
    }
}

@_spi(_)
@available(OpenSwiftUI_v4_4, *)
extension ForEach where ID == Data.Element.ID, Content: PickerContent, Data.Element: Identifiable {
    public init<SV>(
        _ data: Data,
        @PickerBuilder<SV> content: @escaping (Data.Element) -> Content
    ) where SV == Content.SelectionValue {
        self.init(data, id: \.id, content: content)
    }
}

@_spi(_)
@available(OpenSwiftUI_v4_4, *)
extension ForEach where Data == Range<Int>, ID == Int, Content: PickerContent {
    @_semantics("openswiftui.requires_constant_range")
    // NOTE: Use this to make Xcode Swift Toolchain emit warning for non-constant ranges. eg. "Non-constant range: not an integer range"
    @_semantics("swiftui.requires_constant_range")
    public init<SV>(
        _ data: Range<Int>,
        @PickerBuilder<SV> content: @escaping (Int) -> Content
    ) where SV == Content.SelectionValue {
        self.init(data, idGenerator: .offset, content: content)
    }
}

// MARK: - Group + PickerContent

@_spi(_)
@available(OpenSwiftUI_v4_4, *)
extension Group: PickerContent where Content: PickerContent {
    public typealias SelectionValue = Content.SelectionValue
    public typealias Body = Self

    @inlinable
    public init<SV>(@PickerBuilder<SV> content: () -> Content) where SV == Content.SelectionValue {
        self = Self._make(content: content())
    }

    @inlinable
    public var _identifiedView: Content._IdentifiedView {
        content._identifiedView
    }

    public var body: Self {
        return bodyError()
    }
}

// MARK: - Section + PickerContent [TBA]

// TODO: Add the Section adapters when Section is available.

// MARK: - _TuplePickerContent

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
@frozen
public struct _TuplePickerContent<T, U>: PrimitivePickerContent, PickerContent where T: Hashable {
    public typealias SelectionValue = T
    public let _identifiedView: TupleView<U>

    @inlinable
    init(_ content: U) {
        _identifiedView = .init(content)
    }
}

@_spi(_)
@available(*, unavailable)
extension _TuplePickerContent: Sendable {}

// MARK: - PickerBuilder + Tuple Content

@_spi(_)
@available(OpenSwiftUI_v4_0, *)
extension PickerBuilder {
    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1>(
        _ c0: C0, _ c1: C1
    ) -> _TuplePickerContent<SelectionValue, (C0._IdentifiedView, C1._IdentifiedView)>
    where SelectionValue == C0.SelectionValue, C0: PickerContent, C1: PickerContent, C0.SelectionValue == C1.SelectionValue {
        .init((c0._identifiedView, c1._identifiedView))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2>(
        _ c0: C0, _ c1: C1, _ c2: C2
    ) -> _TuplePickerContent<SelectionValue, (C0._IdentifiedView, C1._IdentifiedView, C2._IdentifiedView)>
    where SelectionValue == C0.SelectionValue, C0: PickerContent, C1: PickerContent, C2: PickerContent, C0.SelectionValue == C1.SelectionValue, C1.SelectionValue == C2.SelectionValue {
        .init((c0._identifiedView, c1._identifiedView, c2._identifiedView))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3
    ) -> _TuplePickerContent<SelectionValue, (C0._IdentifiedView, C1._IdentifiedView, C2._IdentifiedView, C3._IdentifiedView)>
    where SelectionValue == C0.SelectionValue, C0: PickerContent, C1: PickerContent, C2: PickerContent, C3: PickerContent, C0.SelectionValue == C1.SelectionValue, C1.SelectionValue == C2.SelectionValue, C2.SelectionValue == C3.SelectionValue {
        .init((c0._identifiedView, c1._identifiedView, c2._identifiedView, c3._identifiedView))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4
    ) -> _TuplePickerContent<SelectionValue, (C0._IdentifiedView, C1._IdentifiedView, C2._IdentifiedView, C3._IdentifiedView, C4._IdentifiedView)>
    where SelectionValue == C0.SelectionValue, C0: PickerContent, C1: PickerContent, C2: PickerContent, C3: PickerContent, C4: PickerContent, C0.SelectionValue == C1.SelectionValue, C1.SelectionValue == C2.SelectionValue, C2.SelectionValue == C3.SelectionValue, C3.SelectionValue == C4.SelectionValue {
        .init((c0._identifiedView, c1._identifiedView, c2._identifiedView, c3._identifiedView, c4._identifiedView))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5
    ) -> _TuplePickerContent<SelectionValue, (C0._IdentifiedView, C1._IdentifiedView, C2._IdentifiedView, C3._IdentifiedView, C4._IdentifiedView, C5._IdentifiedView)>
    where SelectionValue == C0.SelectionValue, C0: PickerContent, C1: PickerContent, C2: PickerContent, C3: PickerContent, C4: PickerContent, C5: PickerContent, C0.SelectionValue == C1.SelectionValue, C1.SelectionValue == C2.SelectionValue, C2.SelectionValue == C3.SelectionValue, C3.SelectionValue == C4.SelectionValue, C4.SelectionValue == C5.SelectionValue {
        .init((c0._identifiedView, c1._identifiedView, c2._identifiedView, c3._identifiedView, c4._identifiedView, c5._identifiedView))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6
    ) -> _TuplePickerContent<SelectionValue, (C0._IdentifiedView, C1._IdentifiedView, C2._IdentifiedView, C3._IdentifiedView, C4._IdentifiedView, C5._IdentifiedView, C6._IdentifiedView)>
    where SelectionValue == C0.SelectionValue, C0: PickerContent, C1: PickerContent, C2: PickerContent, C3: PickerContent, C4: PickerContent, C5: PickerContent, C6: PickerContent, C0.SelectionValue == C1.SelectionValue, C1.SelectionValue == C2.SelectionValue, C2.SelectionValue == C3.SelectionValue, C3.SelectionValue == C4.SelectionValue, C4.SelectionValue == C5.SelectionValue, C5.SelectionValue == C6.SelectionValue {
        .init((c0._identifiedView, c1._identifiedView, c2._identifiedView, c3._identifiedView, c4._identifiedView, c5._identifiedView, c6._identifiedView))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7
    ) -> _TuplePickerContent<SelectionValue, (C0._IdentifiedView, C1._IdentifiedView, C2._IdentifiedView, C3._IdentifiedView, C4._IdentifiedView, C5._IdentifiedView, C6._IdentifiedView, C7._IdentifiedView)>
    where SelectionValue == C0.SelectionValue, C0: PickerContent, C1: PickerContent, C2: PickerContent, C3: PickerContent, C4: PickerContent, C5: PickerContent, C6: PickerContent, C7: PickerContent, C0.SelectionValue == C1.SelectionValue, C1.SelectionValue == C2.SelectionValue, C2.SelectionValue == C3.SelectionValue, C3.SelectionValue == C4.SelectionValue, C4.SelectionValue == C5.SelectionValue, C5.SelectionValue == C6.SelectionValue, C6.SelectionValue == C7.SelectionValue {
        .init((c0._identifiedView, c1._identifiedView, c2._identifiedView, c3._identifiedView, c4._identifiedView, c5._identifiedView, c6._identifiedView, c7._identifiedView))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7, C8>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8
    ) -> _TuplePickerContent<SelectionValue, (C0._IdentifiedView, C1._IdentifiedView, C2._IdentifiedView, C3._IdentifiedView, C4._IdentifiedView, C5._IdentifiedView, C6._IdentifiedView, C7._IdentifiedView, C8._IdentifiedView)>
    where SelectionValue == C0.SelectionValue, C0: PickerContent, C1: PickerContent, C2: PickerContent, C3: PickerContent, C4: PickerContent, C5: PickerContent, C6: PickerContent, C7: PickerContent, C8: PickerContent, C0.SelectionValue == C1.SelectionValue, C1.SelectionValue == C2.SelectionValue, C2.SelectionValue == C3.SelectionValue, C3.SelectionValue == C4.SelectionValue, C4.SelectionValue == C5.SelectionValue, C5.SelectionValue == C6.SelectionValue, C6.SelectionValue == C7.SelectionValue, C7.SelectionValue == C8.SelectionValue {
        .init((c0._identifiedView, c1._identifiedView, c2._identifiedView, c3._identifiedView, c4._identifiedView, c5._identifiedView, c6._identifiedView, c7._identifiedView, c8._identifiedView))
    }

    @_alwaysEmitIntoClient
    public static func buildBlock<C0, C1, C2, C3, C4, C5, C6, C7, C8, C9>(
        _ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8, _ c9: C9
    ) -> _TuplePickerContent<SelectionValue, (C0._IdentifiedView, C1._IdentifiedView, C2._IdentifiedView, C3._IdentifiedView, C4._IdentifiedView, C5._IdentifiedView, C6._IdentifiedView, C7._IdentifiedView, C8._IdentifiedView, C9._IdentifiedView)>
    where SelectionValue == C0.SelectionValue, C0: PickerContent, C1: PickerContent, C2: PickerContent, C3: PickerContent, C4: PickerContent, C5: PickerContent, C6: PickerContent, C7: PickerContent, C8: PickerContent, C9: PickerContent, C0.SelectionValue == C1.SelectionValue, C1.SelectionValue == C2.SelectionValue, C2.SelectionValue == C3.SelectionValue, C3.SelectionValue == C4.SelectionValue, C4.SelectionValue == C5.SelectionValue, C5.SelectionValue == C6.SelectionValue, C6.SelectionValue == C7.SelectionValue, C7.SelectionValue == C8.SelectionValue, C8.SelectionValue == C9.SelectionValue {
        .init((c0._identifiedView, c1._identifiedView, c2._identifiedView, c3._identifiedView, c4._identifiedView, c5._identifiedView, c6._identifiedView, c7._identifiedView, c8._identifiedView, c9._identifiedView))
    }
}
