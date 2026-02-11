//
//  TestUtils.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation
import Testing
@testable import RepositoryCore


actor Counter {
    private(set) var value = 0
    func increment() { value += 1 }
}

let counter = Counter()

let remote = ClosureRemoteListingDataSource<TestItem, RemoteErr> {
    await counter.increment()
    return [TestItem(id: 2, name: "B")]
}



struct TestItem: Codable, Hashable, Identifiable, Sendable, Equatable {
    let id: Int
    let name: String
}

enum RemoteErr: Error, Sendable, Equatable {
    case boom
}

enum LiveErr: Error, Sendable, Equatable {
    case disconnected
}

struct LiveTestDataSource<Item: Codable & Hashable & Identifiable & Sendable & Equatable,
                          Failure: Error & Sendable & Equatable>: ListingLiveDataSource, Sendable {

    private let makeStream: @Sendable () -> AsyncStream<Result<[Item], Failure>>

    init(_ makeStream: @escaping @Sendable () -> AsyncStream<Result<[Item], Failure>>) {
        self.makeStream = makeStream
    }

    func updates() -> AsyncStream<Result<[Item], Failure>> {
        makeStream()
    }
}

func collectUntil<T: Sendable>(
    _ stream: AsyncStream<T>,
    timeoutNanoseconds: UInt64 = 1_000_000_000,
    _ done: @escaping @Sendable ([T]) -> Bool
) async -> [T] {
    var out: [T] = []
    var it = stream.makeAsyncIterator()

    let deadline = DispatchTime.now().uptimeNanoseconds + timeoutNanoseconds
    while DispatchTime.now().uptimeNanoseconds < deadline {
        if let next = await it.next() {
            out.append(next)
            if done(out) { break }
        } else {
            break
        }
    }
    return out
}



/// Helper to await the first N values from an AsyncStream.
func collect<T: Sendable>(_ stream: AsyncStream<T>, count: Int) async -> [T] {
    var out: [T] = []
    out.reserveCapacity(count)
    var it = stream.makeAsyncIterator()
    while out.count < count, let next = await it.next() {
        out.append(next)
    }
    return out
}

/// Helper to wait until predicate is satisfied or timeout.
func awaitUntil(
    timeoutNanoseconds: UInt64 = 1_000_000_000,
    pollNanoseconds: UInt64 = 20_000_000,
    _ predicate: @escaping @Sendable () async -> Bool
) async -> Bool {
    let start = DispatchTime.now().uptimeNanoseconds
    while DispatchTime.now().uptimeNanoseconds - start < timeoutNanoseconds {
        if await predicate() { return true }
        try? await Task.sleep(nanoseconds: pollNanoseconds)
    }
    return await predicate()
}
