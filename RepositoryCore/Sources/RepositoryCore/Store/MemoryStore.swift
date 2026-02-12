//
//  MemoryStore.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation


public actor MemoryStorage<M: Model>: Storage {
    public typealias Failure = Never

    private var dict: [M.ID: M] = [:]

    public init(seed: [M] = []) {
        for item in seed { dict[item.id] = item }
    }

    public func fetchAll() async throws -> [M] {
        Array(dict.values)
    }

    public func fetchById(_ id: M.ID) async throws -> M? {
        dict[id]
    }

    public func upsert(_ item: M) async throws {
        dict[item.id] = item
    }

    public func upsert(_ items: [M]) async throws {
        for item in items { dict[item.id] = item }
    }

    public func deleteById(_ id: M.ID) async throws {
        dict[id] = nil
    }

    public func deleteAll() async throws {
        dict.removeAll()
    }
}
