//
//  ClosureRemoteListingDataSource.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

// MARK: - Closure remote datasource

public struct ClosureRemoteListingDataSource<
    Item: Codable & Hashable & Identifiable & Sendable,
    Failure: Error & Sendable
>: ListingRemoteDataSource, Sendable {

    private let resolver: @Sendable () async throws -> [Item]

    public init(resolver: @escaping @Sendable () async throws -> [Item]) {
        self.resolver = resolver
    }

    public func fetchList() async throws -> [Item] {
        try await resolver()
    }
}

// MARK: - No-live datasource

public struct NoLiveListingDataSource<
    Item: Codable & Hashable & Identifiable & Sendable,
    Failure: Error & Sendable
>: ListingLiveDataSource, Sendable {

    public init() {}

    public func updates() -> AsyncStream<Result<[Item], Failure>> {
        AsyncStream { continuation in
            continuation.finish()
        }
    }
}
