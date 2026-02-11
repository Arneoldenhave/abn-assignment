//
//  MemoryStore.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

public actor MemoryListingStore<
    Item: Hashable & Identifiable & Sendable & Equatable,
    Failure: Error & Sendable & Equatable
>: Store {

    public typealias State = ListingState<Item, Failure>

    private var entry: CacheEntry<Item>?
    private var state: State
    private var continuations: [UUID: AsyncStream<State>.Continuation] = [:]

    public init(seed: [Item] = [], seededAt: Date = .init()) {
        self.entry = seed.isEmpty ? nil : CacheEntry(items: seed, cachedAt: seededAt)
        self.state = State(items: seed, isLoading: false, isRefreshing: false, lastError: nil)
    }

    // MARK: Cache access

    public func getEntry() async -> CacheEntry<Item>? { entry }

    public func setEntry(_ items: [Item], cachedAt: Date = .init()) async {
        self.entry = CacheEntry(items: items, cachedAt: cachedAt)
    }

    public func clearCache() async { self.entry = nil }

    // MARK: State access

    public func getState() async -> State { state }

    public func setLoading(_ loading: Bool) async {
        state.isLoading = loading
        broadcast()
    }

    public func setRefreshing(_ refreshing: Bool) async {
        state.isRefreshing = refreshing
        broadcast()
    }

    public func setError(_ error: Failure?) async {
        state.lastError = error
        broadcast()
    }

    public func setItems(_ items: [Item], clearError: Bool) async {
        state.items = items
        if clearError { state.lastError = nil }
        broadcast()
    }

    // MARK: Observation

    // This can remain nonisolated; protocol doesn't require it either way.
    public nonisolated func stream() -> AsyncStream<State> {
        AsyncStream { continuation in
            let id = UUID()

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
