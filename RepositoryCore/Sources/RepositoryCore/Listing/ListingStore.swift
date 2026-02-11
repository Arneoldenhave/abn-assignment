//
//  ListingStore.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

public actor ListingStore<Item: Codable & Hashable & Identifiable & Sendable & Equatable, Failure: Error & Sendable & Equatable> {
    public typealias State = ListingState<Item, Failure>

    private var entry: CacheEntry<Item>?
    private var state: State

    private var continuations: [UUID: AsyncStream<State>.Continuation] = [:]

    public init(seed: [Item] = [], seededAt: Date = .init()) {
        self.entry = seed.isEmpty ? nil : CacheEntry(items: seed, cachedAt: seededAt)
        self.state = State(items: seed, isLoading: false, isRefreshing: false, lastError: nil)
    }

    // MARK: Cache access

    public func getEntry() -> CacheEntry<Item>? { entry }

    /// Cache set is NOT considered "remote/live success" by itself.
    /// Callers decide whether to clear errors when setting items.
    public func setEntry(_ items: [Item], cachedAt: Date = .init()) {
        self.entry = CacheEntry(items: items, cachedAt: cachedAt)
    }

    public func clearCache() {
        self.entry = nil
    }

    // MARK: State access

    public func getState() -> State { state }

    public func setLoading(_ loading: Bool) {
        state.isLoading = loading
        broadcast()
    }

    public func setRefreshing(_ refreshing: Bool) {
        state.isRefreshing = refreshing
        broadcast()
    }

    public func setError(_ error: Failure?) {
        state.lastError = error
        broadcast()
    }

    /// Updates items in state and broadcasts.
    /// If `clearError` is true, clears lastError (for remote/live success).
    public func setItems(_ items: [Item], clearError: Bool) {
        state.items = items
        if clearError { state.lastError = nil }
        broadcast()
    }

    // MARK: Observation

    public func stream() -> AsyncStream<State> {
        AsyncStream { continuation in
            let id = UUID()
            continuations[id] = continuation

            continuation.yield(state)

            continuation.onTermination = { [weak self] _ in
                Task { await self?.removeContinuation(id) }
            }
        }
    }

    private func removeContinuation(_ id: UUID) {
        continuations[id] = nil
    }

    private func broadcast() {
        for c in continuations.values {
            c.yield(state)
        }
    }
}
