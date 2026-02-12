//
//  ConcurrentFetchTests.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 12/02/2026.
//

import Foundation
import Testing
@testable import RepositoryCore



@Suite("Concurrent fetch coalescing")
struct ConcurrentFetchTests {

    @Test("multiple concurrent fetchAll(networkOnly) coalesces to a single remote call")
    func coalescesRemoteFetches() async throws {
        let repo = CoalescingFakeRepo(defaultPolicy: .networkOnly(hydrate: true))
        await repo.setRemoteItems([TestModel(id: 1, name: "remote")])
        await repo.setRemoteDelay(nanoseconds: 150_000_000)

        async let a = repo.fetchAll()
        async let b = repo.fetchAll()
        async let c = repo.fetchAll()

        let (ra, rb, rc) = try await (a, b, c)

        #expect(ra.map(\.name) == ["remote"])
        #expect(rb.map(\.name) == ["remote"])
        #expect(rc.map(\.name) == ["remote"])

        // ✅ Core invariant
        #expect(await repo.remoteFetchCount == 1)

        // ✅ Cache is hydrated (semantic assertion)
        let cached = try await repo.fetchAll(policy: .cacheOnly)
        #expect(cached.map(\.name) == ["remote"])
    }
}

// MARK: - Coalescing fake used only for this suite

private actor CoalescingFakeRepo: CachingRepository {
    typealias M = TestModel
    typealias Failure = TestError

    let defaultPolicy: CachePolicy

    private var localItems: [M] = []
    private var remoteItems: [M] = []
    private var remoteThrows: Error?
    private var cachedTimestamp: Date?

    private var remoteDelayNs: UInt64 = 0
    private var inFlightRemote: Task<[M], Error>?

    private(set) var localFetchCount = 0
    private(set) var remoteFetchCount = 0
    private(set) var storeCount = 0

    init(defaultPolicy: CachePolicy) {
        self.defaultPolicy = defaultPolicy
    }

    // Test helpers
    func setLocalItems(_ items: [M]) { self.localItems = items }
    func setRemoteItems(_ items: [M]) { self.remoteItems = items }
    func setRemoteError(_ error: Error?) { self.remoteThrows = error }
    func setCachedTimestamp(_ date: Date?) { self.cachedTimestamp = date }
    func setRemoteDelay(nanoseconds: UInt64) { self.remoteDelayNs = nanoseconds }

    // Hooks used by CachePolicy extension
    func fetchAllLocal() async throws -> [M] {
        localFetchCount += 1
        return localItems
    }

    func fetchAllRemote() async throws -> [M] {
        // ✅ Coalesce in-flight remote work
        if let t = inFlightRemote {
            return try await t.value
        }

        remoteFetchCount += 1
        let t = Task<[M], Error> { [remoteDelayNs, remoteThrows, remoteItems] in
            if remoteDelayNs > 0 {
                try await Task.sleep(nanoseconds: remoteDelayNs)
            }
            if let remoteThrows { throw remoteThrows }
            return remoteItems
        }
        inFlightRemote = t

        do {
            let result = try await t.value
            inFlightRemote = nil
            return result
        } catch {
            inFlightRemote = nil
            throw error
        }
    }

    func store(_ items: [M]) async throws {
        storeCount += 1
        localItems = items
        cachedTimestamp = Date()
    }

    func cachedAt() async -> Date? { cachedTimestamp }

    // CRUD (minimal)
    func fetchById(_ id: M.ID) async throws -> M? { localItems.first { $0.id == id } }
    func upsert(_ item: M) async throws { localItems.append(item) }
    func upsert(_ items: [M]) async throws { localItems.append(contentsOf: items) }
    func deleteById(_ id: M.ID) async throws { localItems.removeAll { $0.id == id } }
    func deleteAll() async throws { localItems.removeAll() }
    func invalidateCache() async { localItems.removeAll(); cachedTimestamp = nil }
}
