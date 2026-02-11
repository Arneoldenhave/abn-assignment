//
//  Repository.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

public protocol Repository {
    associatedtype Item: Hashable & Identifiable & Sendable
}
