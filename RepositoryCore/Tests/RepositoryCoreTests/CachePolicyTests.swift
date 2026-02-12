//
//  CachePolicyTests.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 12/02/2026.
//

import Foundation
import Testing
@testable import RepositoryCore


@Suite("CachePolicy behavior")
struct CachePolicyTests {

    // MARK: - cacheOnly

    @Test("cacheOnly returns local, never calls remote, never stores")
    func cacheOnly() async throws {
        let repo = FakeCachingRepo(defaultPolicy: .cacheOnly)
        await repo.setLocalItems([
            TestModel(id: 1, name: "cached")
        ])

        let items = try await repo.fetchAll()

        #expect(items.map(\.name) == ["cached"])
        #expect(await repo.localFetchCount == 1)
        #expect(await repo.remoteFetchCount == 0)
        #expect(await repo.storeCount == 0)
    }

    // MARK: - cacheFirst

    @Test("cacheFirst returns cached when non-empty and does not call remote")
    func cacheFirstUsesCache() async throws {
        let repo = FakeCachingRepo(defaultPolicy: .cacheFirst)
        await repo.setLocalItems([
            TestModel(id: 1, name: "cached")
        ])
        await repo.setRemoteItems([
            TestModel(id: 2, name: "remote")
        ])

        let items = try await repo.fetchAll()

        #expect(items.map(\.name) == ["cached"])
        #expect(await repo.localFetchCount == 1)
        #expect(await repo.remoteFetchCount == 0)
        #expect(await repo.storeCount == 0)
    }

    @Test("cacheFirst falls back to remote when cache is empty and hydrates")
    func cacheFirstFallsBackToRemote() async throws {
        let repo = FakeCachingRepo(defaultPolicy: .cacheFirst)
        await repo.setLocalItems([])
        await repo.setRemoteItems([
            TestModel(id: 1, name: "remote")
        ])

        let items = try await repo.fetchAll()

        #expect(items.map(\.name) == ["remote"])
        #expect(await repo.localFetchCount == 1)
        #expect(await repo.remoteFetchCount == 1)
        #expect(await repo.storeCount == 1)

        let cached = try await repo.fetchAll(policy: .cacheOnly)
        #expect(cached.map(\.name) == ["remote"])
    }

    // MARK: - networkOnly

    @Test("networkOnly(hydrate: false) returns remote and does not store")
    func networkOnlyNoHydrate() async throws {
        let repo = FakeCachingRepo(defaultPolicy: .networkOnly(hydrate: false))
        await repo.setRemoteItems([
            TestModel(id: 1, name: "remote")
        ])

        let items = try await repo.fetchAll()

        #expect(items.map(\.name) == ["remote"])
        #expect(await repo.remoteFetchCount == 1)
        #expect(await repo.storeCount == 0)
    }

    @Test("networkOnly(hydrate: true) stores result")
    func networkOnlyHydrates() async throws {
        let repo = FakeCachingRepo(defaultPolicy: .networkOnly(hydrate: true))
        await repo.setRemoteItems([
            TestModel(id: 1, name: "remote")
        ])

        let items = try await repo.fetchAll()

        #expect(items.map(\.name) == ["remote"])
        #expect(await repo.remoteFetchCount == 1)
        #expect(await repo.storeCount == 1)
    }

    // MARK: - networkFirst

    @Test("networkFirst returns remote on success and hydrates")
    func networkFirstSuccess() async throws {
        let repo = FakeCachingRepo(defaultPolicy: .networkFirst)
        await repo.setRemoteItems([
            TestModel(id: 1, name: "remote")
        ])

        let items = try await repo.fetchAll()

        #expect(items.map(\.name) == ["remote"])
        #expect(await repo.remoteFetchCount == 1)
        #expect(await repo.storeCount == 1)
    }

    @Test("networkFirst falls back to cache when remote fails")
    func networkFirstFallbackToCache() async throws {
        let repo = FakeCachingRepo(defaultPolicy: .networkFirst)
        await repo.setLocalItems([
            TestModel(id: 1, name: "cached")
        ])
        await repo.setRemoteError(TestError.boom)

        let items = try await repo.fetchAll()

        #expect(items.map(\.name) == ["cached"])
        #expect(await repo.remoteFetchCount == 1)
        #expect(await repo.localFetchCount == 1)
        #expect(await repo.storeCount == 0)
    }

    @Test("networkFirst throws when remote fails and cache is empty")
    func networkFirstThrowsWithoutCache() async {
        let repo = FakeCachingRepo(defaultPolicy: .networkFirst)
        await repo.setLocalItems([])
        await repo.setRemoteError(TestError.boom)

        await #expect(throws: Error.self) {
            _ = try await repo.fetchAll()
        }
    }

    // MARK: - cacheFirstWithTTL

    @Test("cacheFirstWithTTL uses cache when within TTL")
    func cacheFirstWithTTLUsesCache() async throws {
        let repo = FakeCachingRepo(defaultPolicy: .cacheFirstWithTTL(60))
        await repo.setLocalItems([
            TestModel(id: 1, name: "cached")
        ])
        await repo.setCachedTimestamp(Date().addingTimeInterval(-10))

        let items = try await repo.fetchAll()

        #expect(items.map(\.name) == ["cached"])
        #expect(await repo.remoteFetchCount == 0)
        #expect(await repo.storeCount == 0)
    }

    @Test("cacheFirstWithTTL fetches remote when TTL expired")
    func cacheFirstWithTTLExpired() async throws {
        let repo = FakeCachingRepo(defaultPolicy: .cacheFirstWithTTL(5))
        await repo.setLocalItems([
            TestModel(id: 1, name: "stale")
        ])
        await repo.setCachedTimestamp(Date().addingTimeInterval(-60))
        await repo.setRemoteItems([
            TestModel(id: 2, name: "remote")
        ])

        let items = try await repo.fetchAll()

        #expect(items.map(\.name) == ["remote"])
        #expect(await repo.remoteFetchCount == 1)
        #expect(await repo.storeCount == 1)
    }
}
