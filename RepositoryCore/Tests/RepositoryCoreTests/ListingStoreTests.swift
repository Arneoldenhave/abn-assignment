//
//  ListingStoreTests.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation
import Testing
@testable import RepositoryCore

@Suite("ListingStore")
struct ListingStoreSuite {

    @Test("stream yields initial state then updates")
    func streamYieldsAndBroadcasts() async {
        let store = ListingStore<TestItem, RepositoryError<RemoteErr, LiveErr>>(seed: [TestItem(id: 1, name: "A")])

        let stream = store.stream()
        var it = stream.makeAsyncIterator()

        let first = await it.next()
        #expect(first != nil)
        #expect(first?.items == [TestItem(id: 1, name: "A")])
        #expect(first?.isLoading == false)
        #expect(first?.isRefreshing == false)
        #expect(first?.lastError == nil)

        await store.setLoading(true)
        let second = await it.next()
        #expect(second?.isLoading == true)

        await store.setItems([TestItem(id: 2, name: "B")], clearError: true)
        let third = await it.next()
        #expect(third?.items == [TestItem(id: 2, name: "B")])
        #expect(third?.lastError == nil)
    }

    @Test("cache entry set/get works")
    func cacheEntrySetGet() async {
        let store = ListingStore<TestItem, RepositoryError<RemoteErr, LiveErr>>()
        #expect(await store.getEntry() == nil)

        let items = [TestItem(id: 1, name: "A")]
        await store.setEntry(items, cachedAt: Date(timeIntervalSince1970: 10))

        let entry = await store.getEntry()
        #expect(entry?.items == items)
        #expect(entry?.cachedAt == Date(timeIntervalSince1970: 10))
    }
}

