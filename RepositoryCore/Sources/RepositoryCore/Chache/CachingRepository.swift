//
//  CachingRepository.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

public actor CachingRepository<Item: Sendable & Equatable & Hashable & Identifiable, Failure: Error & Sendable & Equatable> {
    public typealias State = ListingState<Item, Failure>

    private let store: ListingStore<Item, Failure>
    private let defaultPolicy: CachePolicy

    private var inFlightFetch: Task<[Item], Error>?

    public init(
        store: ListingStore<Item, Failure> = .init(),
        defaultPolicy: CachePolicy = .cacheFirst
    ) {
        self.store = store
        self.defaultPolicy = defaultPolicy
    }

    public nonisolated func states() -> AsyncStream<State> {
        store.stream()
    }

    public func setItemsFromLive(_ items: [Item]) async {
        await store.setEntry(items, cachedAt: Date())
        await store.setItems(items, clearError: true)
    }

    public func setLiveError(_ failure: Failure) async {
        await store.setError(failure)
    }

    /// Core API: provide a fetcher and a mapper to your repository error type.
    public func getList(
        overridePolicy: CachePolicy? = nil,
        fetcher: @escaping @Sendable () async throws -> [Item],
        mapError: @escaping @Sendable (Error) -> Failure?
      
    ) async throws -> [Item] {

        let policy = overridePolicy ?? defaultPolicy
        let entry = await store.getEntry()

        switch policy {
        case .cacheOnly:
            return entry?.items ?? []

        case .cacheFirst:
            if let entry { return entry.items }
            return try await fetchAndHydrate(
                isUserRefresh: false,
                hydrateCache: true,
                fetcher: fetcher,
                mapError: mapError
            )

        case .networkOnly(let hydrate):
            return try await fetchAndHydrate(
                isUserRefresh: true,
                hydrateCache: hydrate,
                fetcher: fetcher,
                mapError: mapError
            )

        case .networkFirst:
            do {
                return try await fetchAndHydrate(
                    isUserRefresh: entry != nil,
                    hydrateCache: true,
                    fetcher: fetcher,
                    mapError: mapError
                )
            } catch {
                if let entry { return entry.items }
                throw error
            }

        case .cacheFirstWithTTL(let maxAge):
            if let entry {
                let age = Date().timeIntervalSince(entry.cachedAt)
                if age <= maxAge { return entry.items }
            }
            return try await fetchAndHydrate(
                isUserRefresh: entry != nil,
                hydrateCache: true,
                fetcher: fetcher,
                mapError: mapError
            )

        case .cacheThenRefresh:
            if let entry {
                Task { [weak self] in
                    guard let self else { return }
                    _ = try? await self.fetchAndHydrate(
                        isUserRefresh: true,
                        hydrateCache: true,
                        throwToCaller: false,
                        fetcher: fetcher,
                        mapError: mapError
                    )
                }
                return entry.items
            } else {
                return try await fetchAndHydrate(
                    isUserRefresh: false,
                    hydrateCache: true,
                    fetcher: fetcher,
                    mapError: mapError
                )
            }
        }
    }

    private func fetchAndHydrate(
        isUserRefresh: Bool,
        hydrateCache: Bool,
        throwToCaller: Bool = true,
        fetcher: @escaping @Sendable () async throws -> [Item],
          mapError: @escaping @Sendable (Error) -> Failure?
    ) async throws -> [Item] {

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

        if let task = inFlightFetch {
            do { return try await task.value }
            catch {
                if throwToCaller { throw error }
                return await store.getState().items
            }
        }

        let task = Task<[Item], Error> {
            try await fetcher()
        }
        inFlightFetch = task

        do {
            let fetched = try await task.value
            inFlightFetch = nil

            if hydrateCache {
                await store.setEntry(fetched, cachedAt: Date())
            }

            await store.setItems(fetched, clearError: true)
            return fetched

        } catch {
            inFlightFetch = nil

            if let mapped = mapError(error) {
                await store.setError(mapped)
                if throwToCaller { throw mapped }
                return await store.getState().items
            } else {
                if throwToCaller { throw error }
                return await store.getState().items
            }
        }
    }
}
