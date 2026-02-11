//
//  MemCacheRepositroy.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation


public typealias MemCacheRepository<
    Item: Identifiable & Sendable & Hashable,
    Failure: Error & Sendable & Equatable> = CachingRepository<MemoryListingStore<Item, Failure>>
