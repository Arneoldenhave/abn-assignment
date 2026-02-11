//
//  CacheEntry.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//
import Foundation

public struct CacheEntry<Item: Sendable>: Sendable {
    public let items: [Item]
    public let cachedAt: Date

    public init(items: [Item], cachedAt: Date) {
        self.items = items
        self.cachedAt = cachedAt
    }
}
