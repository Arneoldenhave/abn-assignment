//
//  DefaultListingRepository.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

public final class DefaultListingRepository<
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
    private let now: @Sendable () -> Date

    private var liveTask: Task<Void, Never>?
    private var inFlightFetch: Task<[Item], Error>?

    public init(
        remote: Remote,
        live: Live? = nil,
        store: ListingStore<Item, Failure> = .init(),
        defaultPolicy: CachePolicy = .cacheFirst,
        now: @escaping @Sendable () -> Date = Date.init
    ) {
        self.remote = remote
        self.live = live
        self.store = store
        self.defaultPolicy = defaultPolicy
        self.now = now

        if let live {
            startListeningToLiveUpdates(live)
        }
    }

    deinit {
        liveTask?.cancel()
        inFlightFetch?.cancel()
    }

    public func states() -> AsyncStream<State> {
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
                let age = now().timeIntervalSince(entry.cachedAt)
                if age <= maxAge { return entry.items }
            }
            return try await fetchAndHydrate(isUserRefresh: entry != nil, hydrateCache: true)

        case .cacheThenRefresh:
            if let entry {
                // Return cached immediately, refresh in background.
                Task { [weak self] in
                    guard let self else { return }
                    _ = try? await self.fetchAndHydrate(isUserRefresh: true, hydrateCache: true, throwToCaller: false)
                }
                return entry.items
            } else {
                return try await fetchAndHydrate(isUserRefresh: false, hydrateCache: true)
            }
        }
    }

    // MARK: - Internal fetch coalescing

    private func fetchAndHydrate(
        isUserRefresh: Bool,
        hydrateCache: Bool,
        throwToCaller: Bool = true
    ) async throws -> [Item] {

        // Loading flags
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
                let items = try await task.value
                return items
            } catch {
                if throwToCaller { throw error }
                return await store.getState().items
            }
        }

        let task = Task<[Item], Error> { [remote] in
            try await remote.fetchList()
        }
        inFlightFetch = task

        do {
            let fetched = try await task.value

            // Remote success clears lastError (UX rule)
            if hydrateCache {
                await store.setEntry(fetched, cachedAt: now())
            }
            await store.setItems(fetched, clearError: true)

            inFlightFetch = nil
            return fetched
        } catch {
            inFlightFetch = nil

            // Map + publish error; do NOT end streams
            if let remoteFailure = error as? Remote.Failure {
                await store.setError(.remote(remoteFailure))
                if throwToCaller { throw Failure.remote(remoteFailure) }
                return await store.getState().items
            } else {
                // Should be rare; still surface something sane by rethrowing original error
                // (We do NOT add .other(Error) to keep boundary strictly typed.)
                if throwToCaller { throw error }
                return await store.getState().items
            }
        }
    }

    // MARK: - Live updates

    private func startListeningToLiveUpdates(_ live: Live) {
        liveTask = Task { [weak self] in
            guard let self else { return }

            for await result in live.updates() {
                switch result {
                case .success(let items):
                    // Live success clears lastError (UX rule)
                    await self.store.setEntry(items, cachedAt: self.now())
                    await self.store.setItems(items, clearError: true)

                case .failure(let liveFailure):
                    await self.store.setError(.live(liveFailure))
                    // Stream continues; client decides if they cancel.
                }
            }
        }
    }
}
