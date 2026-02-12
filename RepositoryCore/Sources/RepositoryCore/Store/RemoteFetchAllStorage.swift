//
//  RemoteFetchAllStorage.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 12/02/2026.
//

public enum ReadOnlyRemoteError: Err { case unsupported }

public struct RemoteFetchAllStorage<M: Model, Failure: Err>: Storage {
    public let fetch: @Sendable () async throws -> [M]

    public init(fetch: @escaping @Sendable () async throws -> [M]) {
        self.fetch = fetch
    }

    public func fetchAll() async throws -> [M] {
        try await fetch()
    }

}

