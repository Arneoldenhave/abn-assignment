//
//  ListingObservationAdapter.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

// Owns the Task lifecycle off the @MainActor object.
private actor TaskCanceller {
    private var task: Task<Void, Never>?

    func set(_ task: Task<Void, Never>?) {
        self.task = task
    }

    func cancel() {
        task?.cancel()
        task = nil
    }

    deinit {
        task?.cancel()
    }
}



#if canImport(Observation)
import Observation

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)



@MainActor
@Observable
public final class ListingObservationAdapter<Item: Sendable & Equatable,
                                            Failure: Error & Sendable & Equatable> {
    public private(set) var state: ListingState<Item, Failure> = .init()

    private let canceller = TaskCanceller()

    public init(stream: AsyncStream<ListingState<Item, Failure>>) {
        let t = Task { [weak self] in
            guard let self else { return }
            for await next in stream {
                // We're already @MainActor, so just assign.
                self.state = next
            }
        }
        Task { await canceller.set(t) }
    }
    
    deinit {
        let canceller = self.canceller
        Task { await canceller.cancel() }
    }

}
#endif
