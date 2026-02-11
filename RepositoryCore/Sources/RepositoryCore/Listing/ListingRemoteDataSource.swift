//
//  ListingRemoteDataSource.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//
import Foundation

// MARK: - Remote datasource

public protocol ListingRemoteDataSource: Sendable {
    associatedtype Item: Hashable & Identifiable & Sendable
    associatedtype Failure: Error & Sendable

    func fetchList() async throws -> [Item]
}
