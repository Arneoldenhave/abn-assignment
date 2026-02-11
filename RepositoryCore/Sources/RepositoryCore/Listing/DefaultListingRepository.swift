//
//  DefaultListingRepository.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

//
//  DefaultListingRepository.swift
//  RepositoryCore
//

import Foundation


public actor DefaultListingRepository<
    Remote: ListingRemoteDataSource,
    Live: ListingLiveDataSource
>: ListingRepository
where
    Remote.Item == Live.Item,
    Remote.Item: Equatable,
    Remote.Failure: Error & Sendable & Equatable,
    Live.Failure: Error & Sendable & Equatable
{
    public typealias Item = Remote.Item
    public typealias Failure = RepositoryError<Remote.Failure, Live.Failure>
    public typealias State = ListingState<Item, Failure>

    private let remote: Remote
    private let live: Live?
    private let store: ListingStore<Item, Failure>
    private let defaultPolicy: CachePolicy

    private var liveTask: Task<Void, Never>?
    private var inFlightFetch: Task<[Item], Error>?

    public init(
        remote: Remote,
        live: Live? = nil,
        store: ListingStore<Item, Failure> = .init(),
        defaultPolicy: CachePolicy = .cacheFirst
    ) {
        self.remote = remote
        self.live = live
        self.store = store
        self.defaultPolicy = defaultPolicy

        if live != nil {
            Task { await self.startLiveListener() }
        }

    }

    deinit {
        liveTask?.cancel()
        inFlightFetch?.cancel()
    }

    // MARK: - ListingRepository

    public nonisolated func states() -> AsyncStream<State> {
        // ListingStore.stream() must be nonisolated.
        store.stream()
    }

    public func getList() async throws -> [Item] {
        try await getList(overridePolicy: nil)
    }

    public func getList(overridePolicy: CachePolicy? = nil) async throws -> [Item] {
        let policy = overridePolicy ?? defaultPolicy
        let entry = await store.getEntry()

        switch policy {
        case .cacheOnly:
            // Cache read does NOT clear lastError.
            return entry?.items ?? []

        case .cacheFirst:
            if let entry { return entry.items }
            return try await fetchAndHydrate(isUserRefresh: false, hydrateCache: true)

        case .networkOnly(let hydrate):
            // User intent (pull-to-refresh)
            return try await fetchAndHydrate(isUserRefresh: true, hydrateCache: hydrate)

        case .networkFirst:
            do {
                return try await fetchAndHydrate(isUserRefresh: entry != nil, hydrateCache: true)
            } catch {
                if let entry { return entry.items }
                throw error
            }

        case .cacheFirstWithTTL(let maxAge):
            if let entry {
                let age = Date().timeIntervalSince(entry.cachedAt)
                if age <= maxAge { return entry.items }
            }
            return try await fetchAndHydrate(isUserRefresh: entry != nil, hydrateCache: true)

        case .cacheThenRefresh:
            if let entry {
                // Return cached immediately, then refresh in background.
                Task { await self.refreshInBackground() }
                return entry.items
            } else {
                return try await fetchAndHydrate(isUserRefresh: false, hydrateCache: true)
            }
        }
    }

    // MARK: - Background refresh

    private func refreshInBackground() async {
        _ = try? await fetchAndHydrate(isUserRefresh: true, hydrateCache: true, throwToCaller: false)
    }

    // MARK: - Core fetch logic (coalesced)

    private func fetchAndHydrate(
        isUserRefresh: Bool,
        hydrateCache: Bool,
        throwToCaller: Bool = true
    ) async throws -> [Item] {

        // Loading flags (based on whether items already exist)
        let currentState = await store.getState()
        let hasItems = !currentState.items.isEmpty

        if isUserRefresh || hasItems {
            await store.setRefreshing(true)
        } else {
            await store.setLoading(true)
        }

        defer {
            Task { [store] in
                await store.setLoading(false)
                await store.setRefreshing(false)
            }
        }

        // Coalesce in-flight remote fetches.
        if let task = inFlightFetch {
            do {
                return try await task.value
            } catch {
                if throwToCaller { throw error }
                return await store.getState().items
            }
        }

        // Start a new remote fetch.
        let task = Task<[Item], Error> { [remote] in
            try await remote.fetchList()
        }
        inFlightFetch = task

        do {
            let fetched = try await task.value
            inFlightFetch = nil

            if hydrateCache {
                await store.setEntry(fetched, cachedAt: Date())
            }

            // Remote success clears lastError (UX rule)
            await store.setItems(fetched, clearError: true)
            return fetched

        } catch {
            inFlightFetch = nil

            if let remoteFailure = error as? Remote.Failure {
                let failure: Failure = .remote(remoteFailure)
                await store.setError(failure)
                if throwToCaller { throw failure }
                return await store.getState().items
            } else {
                // Unknown error type: propagate if requested, otherwise swallow and keep current items.
                if throwToCaller { throw error }
                return await store.getState().items
            }
        }
    }

    // MARK: - Live updates (listener started once)

    private func startLiveListener() {
        guard let live else { return }

        // Cancel any existing listener.
        liveTask?.cancel()

        liveTask = Task { [weak store] in
            guard let store else { return }

            for await result in live.updates() {
                switch result {
                case .success(let items):
                    await store.setEntry(items, cachedAt: Date())
                    await store.setItems(items, clearError: true)

                case .failure(let liveFailure):
                    await store.setError(.live(liveFailure))
                }
            }
        }
    }
}
