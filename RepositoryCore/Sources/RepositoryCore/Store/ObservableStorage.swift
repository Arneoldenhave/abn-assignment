//
//  ObservableStorage.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 12/02/2026.
//


public protocol ObservableStorage: Storage {
    associatedtype State: Sendable
    func states() -> AsyncStream<State>
}



