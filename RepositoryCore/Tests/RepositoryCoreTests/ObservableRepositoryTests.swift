//
//  ObservableRepositoryTests.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 12/02/2026.
//

import Foundation
import Testing
@testable import RepositoryCore

@Suite("ObservableRepository semantics")
struct ObservableRepositoryTests {

    @Test("states() yields initial state immediately")
    func yieldsInitial() async {
        let repo = ObservableFakeRepo()

        var it = repo.states().makeAsyncIterator()
        let first = await it.next()

        #expect(first != nil)
        #expect(first?.items.isEmpty == true)
        #expect(first?.isLoading == false)
        #expect(first?.error == nil)
    }

    @Test("states() yields updates after setItems")
    func yieldsAfterSetItems() async {
        let repo = ObservableFakeRepo()

        var it = repo.states().makeAsyncIterator()
        _ = await it.next() // initial

        await repo.setItems([TestModel(id: 1, name: "A")])

        let next = await it.next()
        #expect(next?.items.map(\.name) == ["A"])
    }

    @Test("cancelling consumer does not crash")
    func cancellationSafe() async {
        let repo = ObservableFakeRepo()
        let stream = repo.states()

        let task = Task {
            var it = stream.makeAsyncIterator()
            _ = await it.next()
        }

        task.cancel()
        _ = await task.result

        // If we get here, cancellation didn't explode.
        #expect(true)
    }
}

// MARK: - Minimal observable fake

private actor ObservableFakeRepo: ObservableRepository {
    typealias M = TestModel
    typealias Failure = TestError
    typealias State = ObservableRepositoryState<M, Failure>

    private var current = State()
    private var continuations: [UUID: AsyncStream<State>.Continuation] = [:]

    nonisolated func states() -> AsyncStream<State> {
        AsyncStream { continuation in
            let id = UUID()

            Task { [weak self] in
                guard let self else { return }
                await self.addContinuation(id: id, continuation: continuation)
                continuation.yield(await self.current)
            }

            continuation.onTermination = { [weak self] _ in
                Task { await self?.removeContinuation(id: id) }
            }
        }
    }

    func state() async -> State { current }

    func setItems(_ items: [M]) async {
        current = State(items: items, isLoading: false, isRefreshing: false, error: nil)
        broadcast()
    }

    private func addContinuation(id: UUID, continuation: AsyncStream<State>.Continuation) {
        continuations[id] = continuation
    }

    private func removeContinuation(id: UUID) {
        continuations[id] = nil
    }

    private func broadcast() {
        for c in continuations.values {
            c.yield(current)
        }
    }
}
