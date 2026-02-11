//
//  ListingStore.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

public actor ListingStore<Item: Codable & Hashable & Identifiable & Sendable & Equatable,
                          Failure: Error & Sendable & Equatable> {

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

    public func setEntry(_ items: [Item], cachedAt: Date = .init()) {
        self.entry = CacheEntry(items: items, cachedAt: cachedAt)
    }

    public func clearCache() { self.entry = nil }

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

    public func setItems(_ items: [Item], clearError: Bool) {
        state.items = items
        if clearError { state.lastError = nil }
        broadcast()
    }

    // MARK: Observation

    /// Nonisolated so repositories can return a stream from a sync method.
    /// All actor state reads/writes happen inside Tasks.
    public nonisolated func stream() -> AsyncStream<State> {
        AsyncStream { continuation in
            let id = UUID()

            // Register + immediately yield current state (async hop to actor)
            Task { [weak self] in
                guard let self else { return }
                await self.addContinuation(id: id, continuation: continuation)
                continuation.yield(await self.getState())
            }

            continuation.onTermination = { [weak self] _ in
                Task { [weak self] in
                    guard let self else { return }
                    await self.removeContinuation(id: id)
                }
            }
        }
    }

    private func addContinuation(id: UUID, continuation: AsyncStream<State>.Continuation) {
        continuations[id] = continuation
    }

    private func removeContinuation(id: UUID) {
        continuations[id] = nil
    }

    private func broadcast() {
        for c in continuations.values {
            c.yield(state)
        }
    }
}
