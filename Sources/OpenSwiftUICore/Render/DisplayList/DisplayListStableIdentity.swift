//
//  DisplayListStableIdentity.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 6C8682BE0755616E63B02969BA08C92E (SwiftUICore)

package import OpenAttributeGraphShims

// MARK: - DisplayList.StableIdentity

package struct _DisplayList_StableIdentity: Hashable, Codable {
    package var hash: StrongHash
    package var serial: UInt32

    package init(hash: StrongHash, serial: UInt32) {
        self.hash = hash
        self.serial = serial
    }
}

// MARK: - DisplayList.StableIdentityMap

package struct _DisplayList_StableIdentityMap {
    package var map: [_DisplayList_Identity : _DisplayList_StableIdentity] = [:]

    package init() {}

    package var isEmpty: Bool { map.isEmpty }

    package subscript(index: _DisplayList_Identity) -> _DisplayList_StableIdentity? {
        get { map[index] }
        set { map[index] = newValue }
    }

    package mutating func formUnion(_ other: _DisplayList_StableIdentityMap) {
        map.merge(other.map) { old, _ in old }
    }
}

// MARK: - DisplayList.StableIdentityRoot

package final class _DisplayList_StableIdentityRoot {
    fileprivate var scopes: [WeakAttribute<_DisplayList_StableIdentityScope>] = []
    fileprivate var map: _DisplayList_StableIdentityMap?

    package init() {
        _openSwiftUIEmptyStub()
    }

    package final subscript(index: _DisplayList_Identity) -> _DisplayList_StableIdentity? {
        if map == nil {
            var map = _DisplayList_StableIdentityMap()
            var scopeIndex = scopes.startIndex
            while scopeIndex < scopes.endIndex {
                guard let scope = scopes[scopeIndex].attribute else {
                    let lastIndex = scopes.index(before: scopes.endIndex)
                    if scopeIndex != lastIndex {
                        scopes.swapAt(scopeIndex, lastIndex)
                    }
                    scopes.removeLast()
                    continue
                }
                map.formUnion(scope[].map)
                scopes.formIndex(after: &scopeIndex)
            }
            self.map = map
        }
        return map![index]
    }
}

// MARK: - DisplayList.StableIdentityScope

package struct _DisplayList_StableIdentityScope: ViewInput, _ViewTraitKey {
    package typealias Value = WeakAttribute<_DisplayList_StableIdentityScope>

    package static let defaultValue = Value()

    package let root: _DisplayList_StableIdentityRoot
    package let hash: StrongHash
    package var map: _DisplayList_StableIdentityMap = .init()
    package var serial: UInt32 = .zero

    package init(root: _DisplayList_StableIdentityRoot) {
        self.root = root
        self.hash = StrongHash(of: "root")
    }

    package init<ID>(id: ID, parent: _DisplayList_StableIdentityScope) where ID: StronglyHashable {
        self.root = parent.root
        var hasher = StrongHasher()
        hasher.combine(id)
        hasher.combine(parent.hash)
        self.hash = hasher.finalize()
    }

    package mutating func makeIdentity() -> _DisplayList_StableIdentity {
        serial.unsafeIncrement()
        return _DisplayList_StableIdentity(hash: hash, serial: serial)
    }

    package mutating func pushIdentity(_ identity: _DisplayList_Identity) {
        map[identity] = makeIdentity()
        root.map = nil
    }
}

// MARK: - ProtobufMessage

extension _DisplayList_StableIdentity: ProtobufMessage {
    package func encode(to encoder: inout ProtobufEncoder) throws {
        try encoder.messageField(1, hash)
        encoder.uintField(2, UInt(serial))
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        self.init(hash: StrongHash(), serial: 0)
        while let field = try decoder.nextField() {
            switch field.tag {
            case 1: hash = try decoder.messageField(field)
            case 2: serial = try decoder.uint32Field(field)
            default: try decoder.skipField(field)
            }
        }
    }
}

extension _DisplayList_StableIdentityMap: ProtobufMessage {
    package func encode(to encoder: inout ProtobufEncoder) throws {
        for (identity, stableID) in map {
            try encoder.messageField(1) { encoder in
                encoder.uintField(1, UInt(identity.value))
                try encoder.messageField(2, stableID)
            }
        }
    }

    package init(from decoder: inout ProtobufDecoder) throws {
        while let field = try decoder.nextField() {
            guard field.tag == 1 else {
                try decoder.skipField(field)
                continue
            }
            let (identity, stableID) = try decoder.messageField(field) { decoder in
                var identity: _DisplayList_Identity?
                var stableID: _DisplayList_StableIdentity?
                while let field = try decoder.nextField() {
                    switch field.tag {
                    case 1: identity = .init(decodedValue: try decoder.uint32Field(field))
                    case 2: stableID = try decoder.messageField(field)
                    default: try decoder.skipField(field)
                    }
                }
                guard let identity, let stableID else {
                    throw ProtobufDecoder.DecodingError.failed
                }
                return (identity, stableID)
            }
            map[identity] = stableID
        }
    }
}

// MARK: - Stable identity inputs

extension Attribute where Value == _DisplayList_StableIdentityScope {
    subscript() -> Value {
        unsafeAddress {
            OAGGraphGetValue(identifier, options: .incrementGraphVersion, type: Value.self)
                .value
                .assumingMemoryBound(to: Value.self)
        }
        nonmutating _modify {
            let storage = OAGGraphGetValue(identifier, options: .incrementGraphVersion, type: Value.self)
            let scope = storage.value.assumingMemoryBound(to: Value.self)
            yield &UnsafeMutablePointer(mutating: scope).pointee
        }
    }
}

extension _ViewInputs {
    package mutating func configureStableIDs(root: _DisplayList_StableIdentityRoot) {
        base.options.insert(.needsStableDisplayListIDs)
        let scope = WeakAttribute(Attribute(value: _DisplayList_StableIdentityScope(root: root)))
        self[_DisplayList_StableIdentityScope.self] = scope
        root.scopes.append(scope)
    }

    package func pushIdentity(_ identity: _DisplayList_Identity) {
        guard base.needsStableDisplayListIDs else {
            return
        }
        self[_DisplayList_StableIdentityScope.self].attribute![].pushIdentity(identity)
    }

    package func makeStableIdentity() -> _DisplayList_StableIdentity {
        guard let scope = self[_DisplayList_StableIdentityScope.self].attribute else {
            Log.internalError("expected stable IDs to be supported")
            return .init(hash: StrongHash(), serial: 0)
        }
        return scope[].makeIdentity()
    }
}

extension _GraphInputs {
    private mutating func pushScope<ID>(id: ID) where ID: StronglyHashable {
        let parent = self[_DisplayList_StableIdentityScope.self].attribute![]
        let scope = WeakAttribute(Attribute(value: _DisplayList_StableIdentityScope(id: id, parent: parent)))
        self[_DisplayList_StableIdentityScope.self] = scope
        parent.root.scopes.append(scope)
    }

    package mutating func pushStableID<ID>(_ id: ID) where ID: Hashable {
        guard needsStableDisplayListIDs else {
            return
        }
        if let stronglyHashable = id as? StronglyHashable {
            pushScope(id: stronglyHashable)
        } else {
            pushScope(id: makeStableIDData(from: id) ?? .random())
        }
    }

    package mutating func pushStableIndex(_ index: Int) {
        guard needsStableDisplayListIDs else {
            return
        }
        pushScope(id: index)
    }

    package mutating func pushStableType(_ type: any Any.Type) {
        guard needsStableDisplayListIDs else {
            return
        }
        pushScope(id: makeStableTypeData(type))
    }

    package var stableIDScope: WeakAttribute<DisplayList.StableIdentityScope>? {
        guard needsStableDisplayListIDs else {
            return nil
        }
        let result = self[_DisplayList_StableIdentityScope.self]
        return result.attribute == nil ? nil : result
    }
}

// MARK: - Stable identity data

package func makeStableTypeData(_ type: any Any.Type) -> StrongHash {
    unsafeBitCast(Metadata(type).signature, to: StrongHash.self)
}

package func makeStableIDData<ID>(from id: ID) -> StrongHash? {
    guard let encodable = id as? Encodable else {
        Log.externalWarning("ID type is not Encodable: \(type(of: id))")
        return nil
    }
    do {
        return try StrongHash(encodable: encodable)
    } catch {
        Log.externalWarning("ID failed to encode: \(type(of: id)), \(error.localizedDescription)")
        return nil
    }
}
