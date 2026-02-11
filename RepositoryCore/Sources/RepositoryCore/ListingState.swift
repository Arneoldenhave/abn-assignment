//
//  ListingState.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//
import Foundation


public struct ListingState<Item: Sendable, Failure: Error & Sendable & Equatable>: Sendable, Equatable
where Item: Equatable {
    public var items: [Item]
    public var isLoading: Bool
    public var isRefreshing: Bool
    public var lastError: Failure?

    public init(
        items: [Item] = [],
        isLoading: Bool = false,
        isRefreshing: Bool = false,
        lastError: Failure? = nil
    ) {
        self.items = items
        self.isLoading = isLoading
        self.isRefreshing = isRefreshing
        self.lastError = lastError
    }
}
