//
//  CachePolicy.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//
import Foundation

public enum CachePolicy: Sendable, Equatable {
    case cacheOnly
    case cacheFirst
    case networkOnly(hydrate: Bool = true)
    case networkFirst
    case cacheFirstWithTTL(TimeInterval)
    case cacheThenRefresh
}
