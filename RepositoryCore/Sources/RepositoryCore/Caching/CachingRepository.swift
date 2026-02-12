//
//  CachingRepository.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

public protocol CachingRepository: Repository {
    var defaultPolicy: CachePolicy { get }

    // MARK: - Required primitives (to be implemented)

    /// Fetch from local cache/storage only
    func fetchAllLocal() async throws -> [M]

    /// Fetch from remote source only
    func fetchAllRemote() async throws -> [M]

    /// Persist items into local cache/storage
    func store(_ items: [M]) async throws

    /// Optional: cached timestamp (needed only for TTL)
    func cachedAt() async -> Date?
}


public extension CachingRepository {

    // MARK: - Default API

    func fetchAll() async throws -> [M] {
        try await fetchAll(policy: nil)
    }

    func fetchAll(policy: CachePolicy?) async throws -> [M] {
        let policy = policy ?? defaultPolicy

        switch policy {
        case .cacheOnly:
            return try await fetchAllLocal()

        case .cacheFirst:
            let cached = try await fetchAllLocal()
            if !cached.isEmpty { return cached }

            let remote = try await fetchAllRemote()
            try await store(remote)
            return remote

        case .networkOnly(let hydrate):
            let remote = try await fetchAllRemote()
            if hydrate {
                try await store(remote)
            }
            return remote

        case .networkFirst:
            do {
                let remote = try await fetchAllRemote()
                try await store(remote)
                return remote
            } catch {
                let cached = try await fetchAllLocal()
                if !cached.isEmpty { return cached }
                throw error
            }

        case .cacheFirstWithTTL(let maxAge):
            if
                let cachedAt = await cachedAt(),
                Date().timeIntervalSince(cachedAt) <= maxAge
            {
                let cached = try await fetchAllLocal()
                if !cached.isEmpty { return cached }
            }

            let remote = try await fetchAllRemote()
            try await store(remote)
            return remote

        case .cacheThenRefresh:
            let cached = try await fetchAllLocal()
            if !cached.isEmpty {
                Task {
                    do {
                        let remote = try await fetchAllRemote()
                        try await store(remote)
                    } catch {
                        // swallow background refresh errors
                    }
                }
                return cached
            }

            let remote = try await fetchAllRemote()
            try await store(remote)
            return remote
        }
    }

    // MARK: - Single item (default impl)

    func fetchById(_ id: M.ID) async throws -> M? {
        try await fetchById(id, policy: nil)
    }

    func fetchById(_ id: M.ID, policy: CachePolicy?) async throws -> M? {
        let items = try await fetchAll(policy: policy)
        return items.first { $0.id == id }
    }

    // MARK: - Refresh

    @discardableResult
    func refresh() async throws -> [M] {
        try await fetchAll(policy: .networkOnly(hydrate: true))
    }
}
