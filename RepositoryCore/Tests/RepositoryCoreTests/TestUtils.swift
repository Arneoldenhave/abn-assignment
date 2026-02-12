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

    // Internal state
    private var localItems: [M] = []
    internal var remoteItems: [M] = []
    private var localThrows: Error?
    private var remoteThrows: Error?
    private var cachedTimestamp: Date?

    // Counters
    private(set) var localFetchCount = 0
    private(set) var remoteFetchCount = 0
    private(set) var storeCount = 0

    init(defaultPolicy: CachePolicy = .cacheFirst) {
        self.defaultPolicy = defaultPolicy
    }

    // MARK: - Test setup helpers (THIS IS THE KEY)

    func setLocalItems(_ items: [M]) {
        self.localItems = items
    }

    func setRemoteItems(_ items: [M]) {
        self.remoteItems = items
    }

    func setRemoteError(_ error: Error?) {
        self.remoteThrows = error
    }

    func setCachedTimestamp(_ date: Date?) {
        self.cachedTimestamp = date
    }

    // MARK: - Hooks used by policy extension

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

    // MARK: - Repository CRUD (minimal)

    func fetchById(_ id: M.ID) async throws -> M? {
        localItems.first { $0.id == id }
    }

    func upsert(_ item: M) async throws {
        localItems.append(item)
    }

    func upsert(_ items: [M]) async throws {
        localItems.append(contentsOf: items)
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
