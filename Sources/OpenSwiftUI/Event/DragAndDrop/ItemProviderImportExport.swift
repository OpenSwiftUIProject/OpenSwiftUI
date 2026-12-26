//
//  ItemProviderImportExport.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: DD39404FA94E274C2E70ABFB6656E64D (SwiftUI)

#if canImport(Darwin)

public import CoreTransferable
public import Foundation
public import OpenSwiftUICore
public import UniformTypeIdentifiers

// MARK: - ServiceItemHandler

struct ServiceItemHandler {
    var contentTypes: [UTType]
    var onExport: (() -> [NSItemProvider])?
    var onImport: (([NSItemProvider]) -> Bool)?
}

// MARK: - FocusedValues + ExportedServiceItem

#if OPENSWIFTUI_XCFRAMEWORK_BUILD
extension FocusedValues {
    var exportedServiceItem: ServiceItemHandler? {
        get { self[__Key_exportedServiceItem.self] }
        set { self[__Key_exportedServiceItem.self] = newValue }
    }

    private struct __Key_exportedServiceItem: FocusedValueKey {
        typealias Value = ServiceItemHandler
    }
}
#else
extension FocusedValues {
    @Entry var exportedServiceItem: ServiceItemHandler?
}
#endif

// MARK: - View + Services

@available(OpenSwiftUI_v4_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    /// Exports items for consumption by shortcuts,
    /// quick actions, and services.
    ///
    /// If the associated view supports selection, the exported item should
    /// reflect that selected subpart.
    ///
    ///     var title: String
    ///     var body: some View {
    ///         Color.pink
    ///             .frame(width: 400, height: 400)
    ///             .exportableToServices([title])
    ///     }
    ///
    /// - Parameters:
    ///   - payload: A closure that will be called on request of the items
    ///     by the shortcut or service.
    nonisolated public func exportableToServices<T>(
        _ payload: @autoclosure @escaping () -> [T]
    ) -> some View where T: Transferable {
        focusedSceneValue(
            \.exportedServiceItem,
            ServiceItemHandler(
                contentTypes: T.writableContentTypes,
                onExport: {
                    payload().map { item in
                        let provider = NSItemProvider()
                        provider.register(item)
                        return provider
                    }
                }
            )
        )
    }

    /// Exports read-write items for consumption by shortcuts,
    /// quick actions, and services.
    ///
    /// If the associated view supports selection, the exported item should
    /// reflect that selected subpart.
    ///
    ///     @State private var title: String
    ///     var body: some View {
    ///         Color.pink
    ///             .frame(width: 400, height: 400)
    ///             .exportableToServices([title]) { editedTitles
    ///                 title = editedTitles.first ?? title
    ///                 return !editedTitles.isEmpty
    ///             }
    ///     }
    ///
    /// - Parameters:
    ///   - payload: A closure that will be called on request of the items
    ///     by the shortcut or service.
    ///   - onEdit: A closure that will be called after the shortcut or
    ///     service completes with its output data. This should replace the
    ///     selected subpart that was exported with `onExport`. Return `false` to
    ///     indicate that there was a failure to receive the items.
    nonisolated public func exportableToServices<T>(
        _ payload: @autoclosure @escaping () -> [T],
        onEdit: @escaping ([T]) -> Bool
    ) -> some View where T: Transferable {
        focusedSceneValue(
            \.exportedServiceItem,
            ServiceItemHandler(
                contentTypes: T.writableContentTypes,
                onExport: {
                    payload().map { item in
                        let provider = NSItemProvider()
                        provider.register(item)
                        return provider
                    }
                },
                onImport: { itemProviders in
                    onEdit(NSItemProvider.transferables(type: T.self, from: itemProviders))
                }
            )
        )
    }

    /// Enables importing items from services, such as Continuity Camera
    /// on macOS.
    ///
    ///     @State private var title: String
    ///     var body: some View {
    ///         Color.pink
    ///             .frame(width: 400, height: 400)
    ///             .importableFromServices(for: String.self) { titles
    ///                 title = titles.first ?? title
    ///                 return !titles.isEmpty
    ///             }
    ///     }
    ///
    /// - Parameters:
    ///   - payloadType: The expected type of the imported models.
    ///   - action: A closure that will be called with the imported service
    ///     item. Return `false` to indicate that there was a failure to receive
    ///     the items.
    nonisolated public func importableFromServices<T>(
        for payloadType: T.Type = T.self,
        action: @escaping ([T]) -> Bool
    ) -> some View where T: Transferable {
        focusedSceneValue(
            \.exportedServiceItem,
            ServiceItemHandler(
                contentTypes: T.readableContentTypes,
                onImport: { itemProviders in
                    action(NSItemProvider.transferables(type: T.self, from: itemProviders))
                }
            )
        )
    }
}

@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    @_spi(_)
    @available(macOS, introduced: 13.0, deprecated: 13.0, message: "Use exportableToServices(_:).")
    @_disfavoredOverload
    nonisolated public func exportableToServices<T>(
        payload: @autoclosure @escaping () -> [T]
    ) -> some View where T: Transferable {
        exportableToServices(payload())
    }

    @_spi(_)
    @available(macOS, introduced: 13.0, deprecated: 13.0, message: "Use exportableToServices(_:onEdit:).")
    @_disfavoredOverload
    nonisolated public func exportableToServices<T>(
        payload: @autoclosure @escaping () -> [T],
        onEdit: @escaping ([T]) -> Bool
    ) -> some View where T: Transferable {
        exportableToServices(payload(), onEdit: onEdit)
    }
}

@available(OpenSwiftUI_v3_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    /// Exports a read-only item provider for consumption by shortcuts,
    /// quick actions, and services.
    ///
    /// If the associated view supports selection, the exported item should
    /// reflect that selected subpart.
    ///
    /// - Parameters:
    ///   - contentTypes: The types of content that the view supports exporting.
    ///     An empty array means the view does not currently support exporting.
    ///   - onExport: A closure that will be called on request of the items
    ///     by the shortcut or service.
    nonisolated public func exportsItemProviders(
        _ contentTypes: [UTType],
        onExport: @escaping () -> [NSItemProvider]
    ) -> some View {
        focusedSceneValue(
            \.exportedServiceItem,
            ServiceItemHandler(
                contentTypes: contentTypes,
                onExport: onExport
            )
        )
    }

    /// Exports a read-write item provider for consumption by shortcuts,
    /// quick actions, and services.
    ///
    /// If the associated view supports selection, the exported item should
    /// reflect that selected subpart.
    ///
    /// - Parameters:
    ///   - contentTypes: The types of content that the view supports exporting
    ///     and importing. An empty array means the view does not currently
    ///     support exporting.
    ///   - onExport: A closure that will be called on request of the items
    ///     by the shortcut or service.
    ///   - onEdit: A closure that will be called after the shortcut or
    ///     service completes with its output data. This should replace the
    ///     selected subpart that was exported with `onExport`. Return `false` to
    ///     indicate that there was a failure to receive the items.
    nonisolated public func exportsItemProviders(
        _ contentTypes: [UTType],
        onExport: @escaping () -> [NSItemProvider],
        onEdit: @escaping ([NSItemProvider]) -> Bool
    ) -> some View {
        focusedSceneValue(
            \.exportedServiceItem,
            ServiceItemHandler(
                contentTypes: contentTypes,
                onExport: onExport,
                onImport: onEdit
            )
        )
    }

    /// Enables importing item providers from services, such as Continuity Camera
    /// on macOS.
    ///
    /// - Parameters:
    ///   - contentTypes: The types of content that the view supports importing.
    ///     An empty array means the view does not currently support importing.
    ///   - onImport: A closure that will be called with the imported service
    ///     item. Return `false` to indicate that there was a failure to receive
    ///     the items.
    nonisolated public func importsItemProviders(
        _ contentTypes: [UTType],
        onImport: @escaping ([NSItemProvider]) -> Bool
    ) -> some View {
        focusedSceneValue(
            \.exportedServiceItem,
            ServiceItemHandler(
                contentTypes: contentTypes,
                onImport: onImport
            )
        )
    }
}

#endif
