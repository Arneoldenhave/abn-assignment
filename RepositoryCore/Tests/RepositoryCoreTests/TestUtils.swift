//
//  TestUtils.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//
import Foundation
import Testing
@testable import RepositoryCore

// MARK: - Test Model

struct TestModel: Model, Equatable {
    let id: Int
    let name: String
}

// MARK: - Test Error

enum TestError: Err, Equatable {
    case boom
}

// MARK: - A controllable fake repo that uses your protocol extension logic

actor FakeCachingRepo: CachingRepository {
    typealias M = TestModel
    typealias Failure = TestError

    let defaultPolicy: CachePolicy

    // State for assertions
    private(set) var localFetchCount = 0
    private(set) var remoteFetchCount = 0
    private(set) var storeCount = 0

    // Controllable behavior
    var localItems: [M] = []
    var remoteItems: [M] = []
    var localThrows: Error?
    var remoteThrows: Error?

    // TTL timestamp
    var cachedTimestamp: Date?

    init(defaultPolicy: CachePolicy = .cacheFirst) {
        self.defaultPolicy = defaultPolicy
    }

    // MARK: - Hooks used by CachePolicy extension

    func fetchAllLocal() async throws -> [M] {
        localFetchCount += 1
        if let localThrows { throw localThrows }
        return localItems
    }

    func fetchAllRemote() async throws -> [M] {
        remoteFetchCount += 1
        if let remoteThrows { throw remoteThrows }
        return remoteItems
    }

    func store(_ items: [M]) async throws {
        storeCount += 1
        localItems = items
        cachedTimestamp = Date()
    }

    func cachedAt() async -> Date? {
        cachedTimestamp
    }

    // MARK: - Repository CRUD (not needed for policy tests; implement trivially)

    func fetchById(_ id: M.ID) async throws -> M? { localItems.first { $0.id == id } }

    func upsert(_ item: M) async throws {
        if let idx = localItems.firstIndex(where: { $0.id == item.id }) { localItems[idx] = item }
        else { localItems.append(item) }
    }

    func upsert(_ items: [M]) async throws {
        for item in items { try await upsert(item) }
    }

    func deleteById(_ id: M.ID) async throws {
        localItems.removeAll { $0.id == id }
    }

    func deleteAll() async throws {
        localItems.removeAll()
    }

    func invalidateCache() async {
        localItems.removeAll()
        cachedTimestamp = nil
    }
}
