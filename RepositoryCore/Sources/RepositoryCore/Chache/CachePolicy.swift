//
//  CachePolicy.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//
import Foundation

public enum CachePolicy: Sendable, Equatable {
    case cacheFirst
    case networkFirst
    case cacheThenRefresh
    case cacheOnly
    case networkOnly(hydrate: Bool = true)
    case cacheFirstWithTTL(maxAge: TimeInterval)
}
