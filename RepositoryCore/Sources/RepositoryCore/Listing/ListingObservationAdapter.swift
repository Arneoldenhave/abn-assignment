//
//  ListingObservationAdapter.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

#if canImport(Observation)
import Observation

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
@MainActor
@Observable
public final class ListingObservationAdapter<Item: Sendable & Equatable,
                                            Failure: Error & Sendable & Equatable> {
    public private(set) var state: ListingState<Item, Failure> = .init()

    // deinit is nonisolated; mark task as nonisolated(unsafe) so we can cancel safely.
    public nonisolated(unsafe) var task: Task<Void, Never>?

    public init(stream: AsyncStream<ListingState<Item, Failure>>) {
        task = Task { [weak self] in
            guard let self else { return }
            for await next in stream {
                await MainActor.run { self.state = next }
            }
        }
    }

    deinit {
        task?.cancel()
    }
}
#endif
