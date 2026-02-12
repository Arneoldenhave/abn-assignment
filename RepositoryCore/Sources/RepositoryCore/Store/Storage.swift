//
//  Storage.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 12/02/2026.
//

import Foundation

public protocol Storage: Sendable {
    associatedtype M: Model
    associatedtype Failure: Err = Never

    // MARK: - Read
    func fetchAll() async throws -> [M]
    func fetchById(_ id: M.ID) async throws -> M?

    // MARK: - Write
    func upsert(_ item: M) async throws
    func upsert(_ items: [M]) async throws

    func deleteById(_ id: M.ID) async throws
    func deleteAll() async throws
}


extension Never: Err {} 
