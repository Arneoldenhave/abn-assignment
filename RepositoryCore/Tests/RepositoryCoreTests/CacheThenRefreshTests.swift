//
//  CacheThenRefreshTests.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 12/02/2026.
//

import Foundation
import Testing
@testable import RepositoryCore

@Suite("CacheThenRefresh behavior")
struct CacheThenRefreshTests {

    @Test("cacheThenRefresh returns cached immediately and refreshes in background (best-effort)")
    func returnsCachedThenRefreshes() async throws {
        let repo = FakeCachingRepo(defaultPolicy: .cacheThenRefresh)

        await repo.setLocalItems([TestModel(id: 1, name: "cached")])
        await repo.setRemoteItems([TestModel(id: 2, name: "remote")])

        // Immediate result should be cached
        let immediate = try await repo.fetchAll()
        #expect(immediate.map(\.name) == ["cached"])
        #expect(await repo.localFetchCount == 1)
        #expect(await repo.remoteFetchCount == 0) // remote may not be called yet
        #expect(await repo.storeCount == 0)       // store may not have happened yet

        // Wait until background refresh stores remote result
        try await eventually(timeout: 1.0) {
            await repo.storeCount == 1
        }

        // Cache should now be hydrated with remote
        let cachedNow = try await repo.fetchAll(policy: .cacheOnly)
        #expect(cachedNow.map(\.name) == ["remote"])
        #expect(await repo.remoteFetchCount == 1)
    }
}

// MARK: - Helper

private func eventually(
    timeout: TimeInterval,
    pollEvery: TimeInterval = 0.02,
    _ condition: @escaping @Sendable () async -> Bool
) async throws {
    let start = Date()
    while Date().timeIntervalSince(start) < timeout {
        if await condition() { return }
        try await Task.sleep(nanoseconds: UInt64(pollEvery * 1_000_000_000))
    }
    throw TimeoutError(timeout: timeout)
}

private struct TimeoutError: Error, Sendable {
    let timeout: TimeInterval
}
