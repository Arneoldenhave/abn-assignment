//
//  Store.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

public protocol Store: Sendable {
    associatedtype Item: Hashable & Identifiable & Sendable & Equatable
    associatedtype Failure: Error & Sendable & Equatable

    typealias State = ListingState<Item, Failure>

    // Cache access
    func getEntry() async -> CacheEntry<Item>?
    func setEntry(_ items: [Item], cachedAt: Date) async
    func clearCache() async

    // State access
    func getState() async -> State
    func setLoading(_ loading: Bool) async
    func setRefreshing(_ refreshing: Bool) async
    func setError(_ error: Failure?) async
    func setItems(_ items: [Item], clearError: Bool) async

    // Observation
    func stream() -> AsyncStream<State>
}
