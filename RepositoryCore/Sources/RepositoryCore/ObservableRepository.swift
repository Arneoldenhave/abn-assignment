//
//  ObservableRepository.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 12/02/2026.
//

public protocol ObservableRepository: Sendable {
    associatedtype M: Model
    associatedtype Failure: Err

    typealias State = ObservableRepositoryState<M, Failure>

    /// Emits the current state immediately, then all subsequent changes.
    func states() -> AsyncStream<State>

    /// Synchronous snapshot of the latest state.
    func state() async -> State
}



public struct ObservableRepositoryState<M: Model, Failure: Err>: Sendable {
    public let items: [M]
    public let isLoading: Bool
    public let isRefreshing: Bool
    public let error: Failure?

    public init(
        items: [M] = [],
        isLoading: Bool = false,
        isRefreshing: Bool = false,
        error: Failure? = nil
    ) {
        self.items = items
        self.isLoading = isLoading
        self.isRefreshing = isRefreshing
        self.error = error
    }
}
