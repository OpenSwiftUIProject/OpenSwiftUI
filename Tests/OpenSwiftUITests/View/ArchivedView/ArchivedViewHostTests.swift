//
//  ArchivedViewHostTests.swift
//  OpenSwiftUITests

import Foundation
#if canImport(ImageIO)
import ImageIO
#endif
import OpenCoreGraphicsShims
@_spi(Private)
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
import OpenSwiftUICore
import Testing
#if canImport(UniformTypeIdentifiers)
import UniformTypeIdentifiers
#endif

@MainActor
struct ArchivedViewHostTests {
    @Test
    func stateEncodesSizeAndDisplayList() throws {
        let list = DisplayList(.init(
            .effect(.identity, .init()),
            frame: .zero,
            identity: .none,
            version: .init(decodedValue: 1)
        ))
        let state = _ArchivedViewStates.State(
            size: CGSize(width: 1, height: 2),
            list: list
        )
        let data = try ProtobufEncoder.encoding(state)
        #expect(data == Data([
            0x0a, 0x0a,
            0x0d, 0x00, 0x00, 0x80, 0x3f,
            0x15, 0x00, 0x00, 0x00, 0x40,
            0x12, 0x08, 0x0a, 0x06, 0x12, 0x02, 0x12, 0x00, 0x1a, 0x00,
        ]))
    }

    @Test
    func displayListEncodingReportsMissingViewFactory() throws {
        let host = _ArchivedViewHost(content: EmptyView(), delegate: Delegate())
        let list = DisplayList(.init(
            .content(.init(.view(EmptyViewFactory()), seed: .init())),
            frame: .zero,
            identity: .none,
            version: .init()
        ))
        let data = try ProtobufEncoder.encoding { encoder in
            encoder.userInfo[ArchivedViewCore.archivedViewHostKey] = host
            try list.encode(to: &encoder)
        }
        #expect(data == Data([0x0a, 0x08, 0x0a, 0x04, 0x0a, 0x02, 0x3a, 0x00, 0x1a, 0x00]))
        #expect(host.delegate.failedType == EmptyView.self)
    }

    @Test
    func invalidatesContentEnvironmentAndContainerSize() {
        let host = _ArchivedViewHost(content: EmptyView(), delegate: Delegate())
        #expect(host.propertiesNeedingUpdate.isEmpty)

        host.content = EmptyView()
        #expect(host.propertiesNeedingUpdate == [.rootView])
        host.environment = EnvironmentValues()
        #expect(host.propertiesNeedingUpdate == [.rootView, .environment])
        host.size = CGSize(width: 120, height: 80)
        #expect(host.propertiesNeedingUpdate == [.rootView, .environment, .size, .containerSize])
        host.safeAreaInsets = EdgeInsets(top: 2, leading: 3, bottom: 4, trailing: 5)
        #expect(host.propertiesNeedingUpdate == [.rootView, .environment, .size, .safeArea, .containerSize])
        #expect(host.delegate.updateCount > 0)
    }

    @Test
    func archiveOptionsRemainIndependent() {
        let host = _ArchivedViewHost(content: EmptyView(), delegate: Delegate())
        host.encodesCustomFontsAsURLs = true
        host.encodesPreciseTextLayout = true
        host.encodesStableDisplayListIdentifiers = true
        host.encodesAssetCatalogReferences = true
        host.deploymentVersion = .v5

        host.encodesCustomFontsAsURLs = false
        host.encodesStableDisplayListIdentifiers = false
        #expect(!host.encodesCustomFontsAsURLs)
        #expect(host.encodesPreciseTextLayout)
        #expect(!host.encodesStableDisplayListIdentifiers)
        #expect(host.encodesAssetCatalogReferences)
        #expect(host.deploymentVersion == .v5)
        #expect(host.propertiesNeedingUpdate.isEmpty)
        #expect(host.delegate.updateCount == 0)
    }

    @Test
    func forwardsUpdatesAndEncodingFailuresToValueDelegate() {
        let host = _ArchivedViewHost(content: EmptyView(), delegate: Delegate())
        host.requestUpdate(after: .infinity)
        host.failedToEncodeView(type: EmptyView.self)
        #expect(host.delegate.updateCount == 1)
        #expect(host.delegate.failedType == EmptyView.self)
    }

    #if canImport(ImageIO) && canImport(UniformTypeIdentifiers)
    @Test
    func imageTypeUsesPreferenceSourceAndUncheckedFallback() throws {
        let image = try makePNGImage()
        let host = _ArchivedViewHost(content: EmptyView(), delegate: Delegate())
        host.defaultImageType = .jpeg
        #expect(host.imageType(for: image) == .png)

        host.delegate.preferredType = .jpeg
        #expect(host.imageType(for: image) == .jpeg)

        host.delegate.preferredType = .tiff
        host.defaultImageType = .heic
        #expect(host.imageType(for: image) == .heic)

        host.defaultImageType = nil
        #expect(host.imageType(for: image) == nil)

        host.delegate.preferredType = nil
        host.allowedImageTypes = []
        #expect(host.imageType(for: image) == nil)
    }

    @Test
    func imageFilterPreservesDelegateMutationAndErrors() throws {
        let image = try makePNGImage()
        let host = _ArchivedViewHost(content: EmptyView(), delegate: Delegate())
        #expect(try host.filteredImage(image) === image)
        #expect(host.delegate.filterCount == 1)

        host.delegate.rejectsImages = true
        #expect(throws: FilterError.rejected) {
            try host.filteredImage(image)
        }
        #expect(host.delegate.filterCount == 2)
    }

    private func makePNGImage() throws -> CGImage {
        let context = try #require(CGContext(
            data: nil,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let image = try #require(context.makeImage())
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        try #require(CGImageDestinationFinalize(destination))
        let source = try #require(CGImageSourceCreateWithData(data, nil))
        return try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    }
    #endif

    private enum FilterError: Error {
        case rejected
    }

    private struct Delegate: _ArchivedViewHostDelegate {
        var updateCount = 0
        var failedType: (any Any.Type)?
        var filterCount = 0
        var rejectsImages = false
        #if canImport(UniformTypeIdentifiers)
        var preferredType: UTType?
        #endif

        mutating func viewDataNeedsUpdate() {
            updateCount += 1
        }

        mutating func failedToEncodeView(type: any Any.Type) {
            failedType = type
        }

        mutating func filteredImage(_ image: CGImage) throws -> CGImage {
            filterCount += 1
            if rejectsImages {
                throw FilterError.rejected
            }
            return image
        }

        #if canImport(UniformTypeIdentifiers)
        func preferredImageType(for image: CGImage) -> UTType? {
            preferredType
        }
        #endif
    }
}
