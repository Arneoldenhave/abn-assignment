//
//  ListingObservationAdapter.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

#if canImport(Observation)
import Observation

@MainActor
@Observable
public final class ListingObservationAdapter<Item: Sendable & Equatable, Failure: Error & Sendable & Equatable> {
    public private(set) var state: ListingState<Item, Failure> = .init()

    private var task: Task<Void, Never>?

    public init(stream: AsyncStream<ListingState<Item, Failure>>) {
        task = Task {
            for await next in stream {
                self.state = next
            }
        }
    }

    deinit {
        task?.cancel()
    }
}
#endif
