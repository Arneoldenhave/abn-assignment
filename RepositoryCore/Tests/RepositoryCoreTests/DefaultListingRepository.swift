//
//  DefaultListingRepository.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation
import Testing
@testable import RepositoryCore

@Suite("DefaultListingRepository")
struct DefaultListingRepositorySuite {

    @Test("cacheOnly returns cache and does not clear lastError")
    func cacheOnlyUsesCache() async throws {
        let store = ListingStore<TestItem, RepositoryError<RemoteErr, LiveErr>>(seed: [TestItem(id: 1, name: "A")])
        await store.setError(.remote(.boom))

        let remote = ClosureRemoteListingDataSource<TestItem, RemoteErr> {
            // would be ignored
            [TestItem(id: 9, name: "Z")]
        }

        let repo = DefaultListingRepository(
            remote: remote,
            live: nil as LiveTestDataSource<TestItem, LiveErr>?,
            store: store,
            defaultPolicy: .cacheOnly
        )

        let items = try await repo.getList()
        #expect(items == [TestItem(id: 1, name: "A")])

        let state = await store.getState()
        #expect(state.lastError == .remote(.boom)) // not cleared by cache read
    }

    @Test("cacheFirst returns cache when present")
    func cacheFirstHitsCache() async throws {
        let store = ListingStore<TestItem, RepositoryError<RemoteErr, LiveErr>>(seed: [TestItem(id: 1, name: "A")])

        let counter = Counter()

        let remote = ClosureRemoteListingDataSource<TestItem, RemoteErr> {
            await counter.increment()
            return [TestItem(id: 2, name: "B")]
        }
        
        
        let repo = DefaultListingRepository(
            remote: remote,
            live: nil as LiveTestDataSource<TestItem, LiveErr>?,
            store: store,
            defaultPolicy: .cacheFirst
        )

        let items = try await repo.getList()
        let v = await counter.value
        #expect(items == [TestItem(id: 1, name: "A")])
        #expect(v == 0)
    }

    @Test("cacheFirst fetches when cache empty, caches, clears lastError")
    func cacheFirstFetchesOnMiss() async throws {
        let store = ListingStore<TestItem, RepositoryError<RemoteErr, LiveErr>>()
        await store.setError(.remote(.boom))

        let remote = ClosureRemoteListingDataSource<TestItem, RemoteErr> {
            [TestItem(id: 1, name: "A")]
        }

        let repo = DefaultListingRepository(
            remote: remote,
            live: nil as LiveTestDataSource<TestItem, LiveErr>?,
            store: store,
            defaultPolicy: .cacheFirst
        )

        let items = try await repo.getList()
        #expect(items == [TestItem(id: 1, name: "A")])

        let state = await store.getState()
        #expect(state.items == items)
        #expect(state.lastError == nil) // cleared on remote success
        #expect(await store.getEntry()?.items == items)
    }

    @Test("networkFirst returns cache on remote failure")
    func networkFirstFallsBackToCache() async throws {
        let store = ListingStore<TestItem, RepositoryError<RemoteErr, LiveErr>>(seed: [TestItem(id: 1, name: "A")])

        let remote = ClosureRemoteListingDataSource<TestItem, RemoteErr> {
            throw RemoteErr.boom
        }

        let repo = DefaultListingRepository(
            remote: remote,
            live: nil as LiveTestDataSource<TestItem, LiveErr>?,
            store: store,
            defaultPolicy: .networkFirst
        )

        let items = try await repo.getList()
        #expect(items == [TestItem(id: 1, name: "A")])

        let state = await store.getState()
        #expect(state.lastError == .remote(.boom)) // error is published
    }

    @Test("networkOnly throws on remote failure and publishes lastError")
    func networkOnlyThrowsOnFailure() async {
        let store = ListingStore<TestItem, RepositoryError<RemoteErr, LiveErr>>()

        let remote = ClosureRemoteListingDataSource<TestItem, RemoteErr> {
            throw RemoteErr.boom
        }

        let repo = DefaultListingRepository(
            remote: remote,
            live: nil as LiveTestDataSource<TestItem, LiveErr>?,
            store: store,
            defaultPolicy: .networkOnly(hydrate: true)
        )

        do {
            _ = try await repo.getList()
            Issue.record("Expected RepositoryError.remote")
        } catch let e as RepositoryError<RemoteErr, LiveErr> {
            #expect(e == .remote(.boom))
        } catch {
            Issue.record("Unexpected error: \(error)")
        }

        let state = await store.getState()
        #expect(state.lastError == .remote(.boom))
    }

    @Test("cacheThenRefresh returns cached immediately and refreshes in background")
    func cacheThenRefreshBackgroundRefresh() async throws {
        let store = ListingStore<TestItem, RepositoryError<RemoteErr, LiveErr>>(
            seed: [TestItem(id: 1, name: "A")],
            seededAt: Date(timeIntervalSince1970: 0)
        )

        let remote = ClosureRemoteListingDataSource<TestItem, RemoteErr> {
            [TestItem(id: 2, name: "B")]
        }

        let repo = DefaultListingRepository(
            remote: remote,
            live: nil as LiveTestDataSource<TestItem, LiveErr>?,
            store: store,
            defaultPolicy: .cacheThenRefresh
        )

        // immediate return cache
        let immediate = try await repo.getList()
        #expect(immediate == [TestItem(id: 1, name: "A")])

        // wait until store updates to fetched item
        let ok = await awaitUntil {
            let s = await store.getState()
            return s.items == [TestItem(id: 2, name: "B")]
        }
        #expect(ok)
    }

    @Test("states stream emits loading/refreshing transitions")
    func stateStreamTransitions() async throws {
        let store = ListingStore<TestItem, RepositoryError<RemoteErr, LiveErr>>()

        let remote = ClosureRemoteListingDataSource<TestItem, RemoteErr> {
            try await Task.sleep(nanoseconds: 50_000_000)
            return [TestItem(id: 1, name: "A")]
        }

        let repo = DefaultListingRepository(
            remote: remote,
            live: nil as LiveTestDataSource<TestItem, LiveErr>?,
            store: store,
            defaultPolicy: .cacheFirst
        )

        // 1️⃣ Subscribe BEFORE triggering fetch
        let stream = repo.states()
        let collector = Task {
            await collectUntil(stream) { states in
                states.contains(where: { $0.items == [TestItem(id: 1, name: "A")] }) &&
                (states.last?.isLoading == false) &&
                (states.last?.isRefreshing == false)
            }
        }

        // 2️⃣ Trigger fetch concurrently
        async let _ = repo.getList()

        let states = await collector.value

        // 3️⃣ Now assertions make sense
        #expect(states.contains(where: { $0.isLoading == true || $0.isRefreshing == true }))
        #expect(states.contains(where: { $0.items == [TestItem(id: 1, name: "A")] }))

        if let last = states.last {
            #expect(last.isLoading == false)
            #expect(last.isRefreshing == false)
        }
    }



    @Test("live updates apply items and clear lastError; live failures publish lastError")
    func liveUpdatesAndErrors() async {
        let store = ListingStore<TestItem, RepositoryError<RemoteErr, LiveErr>>()
        await store.setError(.remote(.boom))

        let live = LiveTestDataSource<TestItem, LiveErr> {
            AsyncStream { c in
                Task {
                    c.yield(.failure(.disconnected))
                    try? await Task.sleep(nanoseconds: 50_000_000)
                    c.yield(.success([TestItem(id: 7, name: "Live")]))
                    c.finish()
                }
            }
        }

        let remote = ClosureRemoteListingDataSource<TestItem, RemoteErr> {
            [TestItem(id: 1, name: "Remote")]
        }

        // IMPORTANT: keep a strong reference
        let repo = DefaultListingRepository(
            remote: remote,
            live: live,
            store: store,
            defaultPolicy: .cacheFirst
        )
        _ = repo

        let gotFailure = await awaitUntil(timeoutNanoseconds: 2_000_000_000) {
            (await store.getState().lastError) == .live(.disconnected)
        }
        #expect(gotFailure)

        let gotItems = await awaitUntil(timeoutNanoseconds: 2_000_000_000) {
            let s = await store.getState()
            return s.items == [TestItem(id: 7, name: "Live")] && s.lastError == nil
        }
        #expect(gotItems)
    }

}
