//
//  Storage.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 12/02/2026.
//

import Foundation

public protocol Storage: Sendable {
    associatedtype M: Model
    associatedtype Failure: Err = Never

    // MARK: - Read
    func fetchAll() async throws -> [M]
    func fetchById(_ id: M.ID) async throws -> M?

    // MARK: - Write
    func upsert(_ item: M) async throws
    func upsert(_ items: [M]) async throws

    func deleteById(_ id: M.ID) async throws
    func deleteAll() async throws
}


extension Never: Err {} 



public struct UnsupportedStorageOperation: Err, CustomStringConvertible {
    public let description: String

    public init(_ description: String) {
        self.description = description
    }
}


public extension Storage {

    // MARK: - Write operations (default: unsupported)
    @available(*, deprecated, message: "fetchById(_:) is not supported by this Storage implementation")
    func fetchById(_ id: M.ID) async throws -> M? {
        throw UnsupportedStorageOperation("fetchById(_:) is not supported")
    }
    
    @available(*, deprecated, message: "upsert(_:) is not supported by this Storage implementation")
    func upsert(_ item: M) async throws {
        throw UnsupportedStorageOperation("upsert(_:) is not supported")
    }

    @available(*, deprecated, message: "upsert(_:) is not supported by this Storage implementation")
    func upsert(_ items: [M]) async throws {
        throw UnsupportedStorageOperation("upsert(_:) is not supported")
    }

    @available(*, deprecated, message: "deleteById(_:) is not supported by this Storage implementation")
    func deleteById(_ id: M.ID) async throws {
        throw UnsupportedStorageOperation("deleteById(_:) is not supported")
    }

    @available(*, deprecated, message: "deleteAll() is not supported by this Storage implementation")
    func deleteAll() async throws {
        throw UnsupportedStorageOperation("deleteAll() is not supported")
    }
}
