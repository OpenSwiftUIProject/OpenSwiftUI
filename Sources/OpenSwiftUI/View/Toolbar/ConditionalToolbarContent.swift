//
//  ConditionalToolbarContent.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 8FBC49ECC3E0C15290CCC0302881D399 (SwiftUI)

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - ToolbarContentBuilder + _ConditionalContent

@available(OpenSwiftUI_v2_0, *)
extension ToolbarContentBuilder {
    @available(OpenSwiftUI_v4_0, *)
    public static func buildIf<Content>(_ content: Content?) -> Content? where Content: ToolbarContent {
        content
    }

    @available(OpenSwiftUI_v4_0, *)
    public static func buildIf<Content>(_ content: Content?) -> Content? where Content: CustomizableToolbarContent {
        content
    }

    @available(OpenSwiftUI_v4_0, *)
    public static func buildEither<TrueContent, FalseContent>(
        first: TrueContent
    ) -> _ConditionalContent<TrueContent, FalseContent> where TrueContent: ToolbarContent, FalseContent: ToolbarContent {
        _ConditionalContent(__storage: .trueContent(first))
    }

    @available(OpenSwiftUI_v4_0, *)
    public static func buildEither<TrueContent, FalseContent>(
        first: TrueContent
    ) -> _ConditionalContent<TrueContent, FalseContent>
    where TrueContent: CustomizableToolbarContent, FalseContent: CustomizableToolbarContent {
        _ConditionalContent(__storage: .trueContent(first))
    }

    @available(OpenSwiftUI_v4_0, *)
    public static func buildEither<TrueContent, FalseContent>(
        second: FalseContent
    ) -> _ConditionalContent<TrueContent, FalseContent> where TrueContent: ToolbarContent, FalseContent: ToolbarContent {
        _ConditionalContent(__storage: .falseContent(second))
    }

    @available(OpenSwiftUI_v4_0, *)
    public static func buildEither<TrueContent, FalseContent>(
        second: FalseContent
    ) -> _ConditionalContent<TrueContent, FalseContent>
    where TrueContent: CustomizableToolbarContent, FalseContent: CustomizableToolbarContent {
        _ConditionalContent(__storage: .falseContent(second))
    }

    @available(OpenSwiftUI_v5_5, *)
    @_alwaysEmitIntoClient
    public static func buildLimitedAvailability(_ content: any ToolbarContent) -> some ToolbarContent {
        if #unavailable(iOS 17.5, macOS 14.5, tvOS 17.5, watchOS 10.5) {
            return TupleToolbarContent(())
        } else {
            return LimitedAvailabilityToolbarContent(erasing: content)
        }
    }

    @available(iOS, deprecated: 14.0, obsoleted: 17.5, message: "this code may crash on earlier versions of the OS; specify '#available(iOS 17.5, *)' or newer instead")
    @available(macOS, deprecated: 11.0, obsoleted: 14.5, message: "this code may crash on earlier versions of the OS; specify '#available(macOS 14.5, *)' or newer instead")
    @available(tvOS, deprecated: 14.0, obsoleted: 17.5, message: "this code may crash on earlier versions of the OS; specify '#available(tvOS 17.5, *)' or newer instead")
    @available(watchOS, deprecated: 7.0, obsoleted: 10.5, message: "this code may crash on earlier versions of the OS; specify '#available(watchOS 10.5, *)' or newer instead")
    @_alwaysEmitIntoClient
    public static func buildLimitedAvailability<Content>(
        _ content: Content
    ) -> some ToolbarContent where Content: ToolbarContent {
        content
    }

    @available(OpenSwiftUI_v5_5, *)
    @_alwaysEmitIntoClient
    public static func buildLimitedAvailability(
        _ content: any CustomizableToolbarContent
    ) -> some CustomizableToolbarContent {
        if #unavailable(iOS 17.5, macOS 14.5, tvOS 17.5, watchOS 10.5) {
            return TupleToolbarContent(())
        } else {
            return LimitedAvailabilityToolbarContent(erasing: content)
        }
    }

    @available(iOS, deprecated: 14.0, obsoleted: 17.5, message: "this code may crash on earlier versions of the OS; specify '#available(iOS 17.5, *)' or newer instead")
    @available(macOS, deprecated: 11.0, obsoleted: 14.5, message: "this code may crash on earlier versions of the OS; specify '#available(macOS 14.5, *)' or newer instead")
    @available(tvOS, deprecated: 14.0, obsoleted: 17.5, message: "this code may crash on earlier versions of the OS; specify '#available(tvOS 17.5, *)' or newer instead")
    @available(watchOS, deprecated: 7.0, obsoleted: 10.5, message: "this code may crash on earlier versions of the OS; specify '#available(watchOS 10.5, *)' or newer instead")
    @_alwaysEmitIntoClient
    public static func buildLimitedAvailability<Content>(
        _ content: Content
    ) -> some CustomizableToolbarContent where Content: CustomizableToolbarContent {
        content
    }
}

// MARK: - _ConditionalContent + ToolbarContent

@available(OpenSwiftUI_v4_0, *)
extension _ConditionalContent: PrimitiveToolbarContent, ToolbarContent
where TrueContent: ToolbarContent, FalseContent: ToolbarContent {
    nonisolated public static func _makeToolbar(
        content: _GraphValue<Self>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        let outputs = _ToolbarOutputs(
            preferences: inputs.preferences.makeIndirectOutputs(),
            nextImplicitID: inputs.implicitID
        )
        let provider = ToolbarProvider(inputs: inputs, outputs: outputs)
        let container = Attribute(Container(content: content.value, provider: provider))
        outputs.preferences.setIndirectDependency(container.identifier)
        return outputs
    }

    private struct ToolbarProvider: ConditionalContentProvider {
        var inputs: _ToolbarInputs
        var outputs: _ToolbarOutputs

        func detachOutputs() {
            outputs.preferences.detachIndirectOutputs()
        }

        func attachOutputs(to child: _ToolbarOutputs) {
            outputs.preferences.attachIndirectOutputs(to: child.preferences)
        }

        func makeChildInputs() -> _ToolbarInputs {
            var inputs = inputs
            inputs.base.copyCaches()
            return inputs
        }

        func makeTrueOutputs(child: Attribute<TrueContent>, inputs: _ToolbarInputs) -> _ToolbarOutputs {
            TrueContent._makeToolbar(content: .init(child), inputs: inputs)
        }

        func makeFalseOutputs(child: Attribute<FalseContent>, inputs: _ToolbarInputs) -> _ToolbarOutputs {
            var inputs = inputs
            inputs.implicitID &+= 1
            return FalseContent._makeToolbar(content: .init(child), inputs: inputs)
        }
    }
}

@available(OpenSwiftUI_v4_0, *)
extension _ConditionalContent: CustomizableToolbarContent
where TrueContent: CustomizableToolbarContent, FalseContent: CustomizableToolbarContent {}

// MARK: - Optional + ToolbarContent

@available(OpenSwiftUI_v4_0, *)
extension Optional: PrimitiveToolbarContent, ToolbarContent where Wrapped: ToolbarContent {
    nonisolated public static func _makeToolbar(
        content: _GraphValue<Self>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        _ConditionalContent<Wrapped, EmptyToolbarContent>._makeToolbar(
            content: _GraphValue(Attribute(Child(content: content.value))),
            inputs: inputs
        )
    }

    private struct Child: Rule, AsyncAttribute {
        @Attribute var content: Wrapped?

        var value: _ConditionalContent<Wrapped, EmptyToolbarContent> {
            if let content {
                _ConditionalContent(__storage: .trueContent(content))
            } else {
                _ConditionalContent(__storage: .falseContent(EmptyToolbarContent()))
            }
        }
    }
}

@available(OpenSwiftUI_v4_0, *)
extension Optional: CustomizableToolbarContent where Wrapped: CustomizableToolbarContent {}
