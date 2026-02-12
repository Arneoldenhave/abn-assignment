//
//  ObservableCachingRepository.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 12/02/2026.
//

public protocol ObservableCachingRepository: CachingRepository {
    associatedtype State: Sendable

    /// Emits immediately and then on changes.
    func states() -> AsyncStream<State>

    /// Snapshot of current state.
    func state() async -> State
}
