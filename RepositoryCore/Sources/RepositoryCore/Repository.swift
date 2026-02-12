//
//  Repository.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation


public protocol Model: Identifiable & Sendable where ID: Sendable & Hashable {}
public protocol Err : Error & Sendable {}


public protocol Repository: Sendable {
    associatedtype M: Model
    associatedtype Failure: Err

    /// Local-first read, remote-first read, etc.
    func fetchAll(policy: CachePolicy?) async throws -> [M]
    func fetchById(_ id: M.ID, policy: CachePolicy?) async throws -> M?

    /// Writes: decide if these are local-only or also sync remote (your choice).
    func upsert(_ item: M) async throws
    func upsert(_ items: [M]) async throws

    func deleteById(_ id: M.ID) async throws
    func deleteAll() async throws
}
