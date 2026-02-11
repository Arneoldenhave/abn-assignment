//
//  ListingRepository.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

// MARK: - Repository protocol

public protocol ListingRepository: Repository {
    associatedtype Failure: Error & Sendable & Equatable

    /// Uses default policy configured at init.
    func getList() async throws -> [Item]

    /// Override policy only for this call; does NOT mutate repo defaults.
    func getList(overridePolicy: CachePolicy?) async throws -> [Item]

    /// Observe state changes; stream never fails/ends due to errors.
    func states() -> AsyncStream<ListingState<Item, Failure>>
}

