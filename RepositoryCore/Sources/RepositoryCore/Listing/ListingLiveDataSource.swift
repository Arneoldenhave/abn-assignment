//
//  ListingLiveDataSource.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

// MARK: - Live datasource (websocket style)

public protocol ListingLiveDataSource: Sendable {
    associatedtype Item: Codable & Hashable & Identifiable & Sendable
    associatedtype Failure: Error & Sendable

    /// Client decides what to do with errors; this stream should not terminate due to errors.
    func updates() -> AsyncStream<Result<[Item], Failure>>
}

