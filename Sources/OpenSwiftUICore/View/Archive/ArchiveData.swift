//
//  ArchiveData.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 60F474399ADB3D48C6ACBFA0577E0FFE (SwiftUICore)

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#elseif canImport(WASILibc)
import WASILibc
#endif
package import Foundation
import OpenCoreGraphicsShims

private let archiveMagic: UInt32 = 0xD1561A71

// MARK: - ArchiveWriter

package class ArchiveWriter {
    package static let writerKey = CodingUserInfoKey(rawValue: "org.OpenSwiftUIProject.OpenSwiftUI.ArchiveWriter")!

    final fileprivate var isFinal = false
    final private var attachments: [(offset: UInt64, size: UInt64)] = []
    final private var attachmentHashes: [StrongHash] = []
    final private var currentOffset: UInt64 = 0
    final private var currentHasher: StrongHasher?
    final private var cache = [AnyHashable: Int]()

    #if canImport(Darwin) && !OPENSWIFTUI_SWIFT_LOG
    private let signposter = Signpost.archiving
    #endif

    package init() {
        _openSwiftUIEmptyStub()
    }

    package func finalize() throws {
        guard !isFinal else { return }
        try attachments.withUnsafeBufferPointer { try append($0) }
        try [UInt32(attachments.count), archiveMagic].withUnsafeBufferPointer { try append($0) }
        isFinal = true
    }

    final package func addAttachment(
        hash: StrongHash? = nil,
        from content: (ArchiveWriter) throws -> Void
    ) throws -> Int {
        #if canImport(Darwin) && !OPENSWIFTUI_SWIFT_LOG
        let interval = signposter.beginInterval("addAttachment")
        #endif
        if currentOffset == 0 {
            try [UInt8](repeating: 0, count: 16).withUnsafeBufferPointer { try append($0) }
        }
        if hash == nil {
            currentHasher = StrongHasher()
        }
        let offset = currentOffset
        // A failed content closure leaves its partial bytes and active hash in place.
        try content(self)
        let size = currentOffset - offset
        let attachmentHash: StrongHash
        if let hash {
            attachmentHash = hash
        } else {
            attachmentHash = currentHasher!.finalize()
            currentHasher = nil
        }
        if let index = attachmentHashes.firstIndex(of: attachmentHash) {
            try rewind(to: offset)
            currentOffset = offset
            return index
        }
        attachments.append((offset, size))
        attachmentHashes.append(attachmentHash)
        let padding = ((size &+ 15) & ~15) - size
        if padding != 0 {
            try [UInt8](repeating: 0, count: Int(padding)).withUnsafeBufferPointer { try append($0) }
        }
        let index = attachments.count - 1
        #if canImport(Darwin) && !OPENSWIFTUI_SWIFT_LOG
        signposter.endInterval(
            "addAttachment", interval,
            "index=\(index, attributes: "name=index") size=\(size, attributes: "xcode:size-in-bytes, name=size")"
        )
        #endif
        return index
    }

    final package func addAttachment(data: Data) throws -> Int {
        let hash = StrongHash(of: data)
        if let index = attachmentHashes.firstIndex(of: hash) {
            return index
        }
        return try addAttachment(hash: hash) { try $0.append(data) }
    }

    final func attachmentIndex(for key: AnyHashable, create: () throws -> Int) rethrows -> Int {
        if let index = cache[key] {
            #if canImport(Darwin) && !OPENSWIFTUI_SWIFT_LOG
            signposter.emitEvent("addAttachment.cacheHit", "index=\(index, attributes: "name=index")")
            #endif
            return index
        }
        let index = try create()
        cache[key] = index
        return index
    }

    package func append(_ data: Data) throws {
        _openSwiftUIBaseClassAbstractMethod()
    }

    package func append<T>(_ buffer: UnsafeBufferPointer<T>) throws {
        _openSwiftUIBaseClassAbstractMethod()
    }

    fileprivate func rewind(to offset: UInt64) throws {
        _openSwiftUIBaseClassAbstractMethod()
    }

    final fileprivate func didAppendBytes(ptr: UnsafeRawPointer?, count: Int) {
        guard count > 0 else { return }
        currentOffset += UInt64(count)
        currentHasher?.combineBytes(UnsafeRawBufferPointer(start: ptr!, count: count))
    }
}

// MARK: - FileArchiveWriter

final package class FileArchiveWriter: ArchiveWriter {
    private let file: FileHandle

    package init(file: FileHandle) {
        self.file = file
        super.init()
    }

    package convenience init(url: URL) throws {
        let descriptor = url.path.utf8CString.withUnsafeBufferPointer {
            open($0.baseAddress!, O_WRONLY | O_CREAT | O_TRUNC, mode_t(0o666))
        }
        guard descriptor >= 0 else { throw Error.unableToOpen }
        self.init(file: FileHandle(fileDescriptor: descriptor, closeOnDealloc: true))
    }

    override package func finalize() throws {
        guard !isFinal else { return }
        try super.finalize()
        try? file.close()
    }

    override package func append(_ data: Data) throws {
        guard !data.isEmpty else { return }
        try data.withUnsafeBytes { try appendBytes($0.baseAddress!, size: $0.count) }
    }

    override package func append<T>(_ buffer: UnsafeBufferPointer<T>) throws {
        guard !buffer.isEmpty else { return }
        try appendBytes(buffer.baseAddress!, size: buffer.count * MemoryLayout<T>.stride)
    }

    override package func rewind(to offset: UInt64) throws {
        try file.truncate(atOffset: offset)
    }

    private func appendBytes(_ pointer: UnsafeRawPointer, size: Int) throws {
        let descriptor = file.fileDescriptor
        var remaining = size
        var current = pointer
        while remaining > 0 {
            let count = write(descriptor, current, remaining)
            if count < 0 {
                if errno == EAGAIN { continue }
                throw Error.ioError(Int(errno))
            }
            current += count
            remaining -= count
        }
        didAppendBytes(ptr: pointer, count: size)
    }
}

// MARK: - DataArchiveWriter

final package class DataArchiveWriter: ArchiveWriter {
    private var data = Data()

    package func finalizeData() throws -> Data {
        try finalize()
        return data
    }

    override package func append(_ data: Data) throws {
        self.data.append(data)
        data.withUnsafeBytes { didAppendBytes(ptr: $0.baseAddress, count: $0.count) }
    }

    override package func append<T>(_ buffer: UnsafeBufferPointer<T>) throws {
        data.append(buffer)
        didAppendBytes(ptr: buffer.baseAddress, count: buffer.count * MemoryLayout<T>.stride)
    }

    override package func rewind(to offset: UInt64) throws {
        data.removeSubrange(Int(offset)..<data.count)
    }
}

// MARK: - ArchiveReader

package class ArchiveReader: RandomAccessCollection {
    package static let readerKey = CodingUserInfoKey(rawValue: "org.OpenSwiftUIProject.OpenSwiftUI.ArchiveReader")!
    package static let cacheKey = CodingUserInfoKey(rawValue: "org.OpenSwiftUIProject.OpenSwiftUI.ArchiveReader.cache")!
    package static let namedImagesKey = CodingUserInfoKey(rawValue: "org.OpenSwiftUIProject.OpenSwiftUI.ArchiveReader.namedImages")!
    package typealias Cache = MutableBox<[Int: Any]>

    private let buffer: UnsafeBufferPointer<UInt8>
    private let attachments: UnsafeBufferPointer<(offset: UInt64, size: UInt64)>

    fileprivate init(buffer: UnsafeBufferPointer<UInt8>) throws {
        guard buffer.count > 0, buffer.count.isMultiple(of: 8) else {
            throw Error.invalidSize
        }
        let base = UnsafeRawPointer(buffer.baseAddress!)
        let footer = base + buffer.count - 8
        guard footer.loadUnaligned(fromByteOffset: 4, as: UInt32.self) == archiveMagic else {
            throw Error.invalidMagic
        }
        let count = Int(footer.loadUnaligned(as: UInt32.self))
        let tableOffset = buffer.count - 8 - count * 16
        guard tableOffset >= 0 else { throw Error.invalidCount }
        self.buffer = buffer
        attachments = UnsafeBufferPointer(
            start: (base + tableOffset).assumingMemoryBound(to: (offset: UInt64, size: UInt64).self),
            count: count
        )
        for attachment in attachments {
            let (end, overflow) = attachment.offset.addingReportingOverflow(attachment.size)
            guard !overflow, end <= UInt64(tableOffset) else {
                throw Error.invalidAttachment
            }
        }
    }

    final package var startIndex: Int { 0 }

    final package var endIndex: Int { attachments.count }

    final package subscript(index: Int) -> Data {
        let attachment = attachments[index]
        let pointer = UnsafeMutableRawPointer(mutating: buffer.baseAddress! + Int(attachment.offset))
        let owner = Unmanaged.passRetained(self)
        return Data(bytesNoCopy: pointer, count: Int(attachment.size), deallocator: .custom { _, _ in
            owner.release()
        })
    }
}

// MARK: - FileArchiveReader

final package class FileArchiveReader: ArchiveReader {
    private let data: NSData?
    private let unmapBuffer: UnmapBuffer?

    package init(file: FileHandle) throws {
        let size = Int(file.seekToEndOfFile())
        #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
        let mapping = size >= 32_768
            ? mmap(nil, size, PROT_READ, MAP_PRIVATE, file.fileDescriptor, 0)
            : MAP_FAILED
        if mapping != MAP_FAILED {
            let buffer = UnsafeBufferPointer(start: mapping!.assumingMemoryBound(to: UInt8.self), count: size)
            data = nil
            unmapBuffer = UnmapBuffer(buffer: buffer)
            try super.init(buffer: buffer)
            return
        }
        #endif
        try file.seek(toOffset: 0)
        guard let contents = try file.readToEnd() else { throw Error.readFailed }
        let data = contents as NSData
        self.data = data
        unmapBuffer = nil
        try super.init(buffer: UnsafeBufferPointer(
            start: data.bytes.assumingMemoryBound(to: UInt8.self), count: data.length
        ))
    }

    package convenience init(url: URL) throws {
        try self.init(file: FileHandle(forReadingFrom: url))
    }

    private final class UnmapBuffer {
        var buffer: UnsafeBufferPointer<UInt8>

        init(buffer: UnsafeBufferPointer<UInt8>) {
            self.buffer = buffer
        }

        deinit {
            #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
            munmap(UnsafeMutableRawPointer(mutating: buffer.baseAddress!), buffer.count)
            #endif
        }
    }
}

// MARK: - DataArchiveReader

final package class DataArchiveReader: ArchiveReader {
    private let data: NSData

    package init(data: Data) throws {
        let data = data as NSData
        self.data = data
        try super.init(buffer: UnsafeBufferPointer(
            start: data.bytes.assumingMemoryBound(to: UInt8.self), count: data.length
        ))
    }
}

// MARK: - ArchiveWriter + Data consumer

extension ArchiveWriter {
    func withDataConsumer(do body: (CGDataConsumer) throws -> Void) throws {
        struct Info {
            var writer: ArchiveWriter
            var error: (any Swift.Error)?
        }
        var info = Info(writer: self)
        // Keep the callback context alive until the consumer is released, even if the body throws.
        defer { withExtendedLifetime(info) {} }
        try withUnsafeMutablePointer(to: &info) { info in
            var callbacks = CGDataConsumerCallbacks(putBytes: { info, buffer, count in
                let info = info!.assumingMemoryBound(to: Info.self)
                do {
                    try info.pointee.writer.append(UnsafeBufferPointer(
                        start: buffer.assumingMemoryBound(to: UInt8.self), count: count
                    ))
                } catch {
                    info.pointee.error = info.pointee.error ?? error
                }
                // Defer write errors until the encoder has finished using the consumer.
                return count
            }, releaseConsumer: nil)
            let consumer = CGDataConsumer(info: info, cbks: &callbacks)!
            try body(consumer)
        }
        if let error = info.error {
            throw error
        }
    }
}

// MARK: - Error

private enum Error: Swift.Error {
    case ioError(Int)
    case unableToOpen
    case invalidSize
    case invalidMagic
    case invalidCount
    case invalidAttachment
    case readFailed
}
