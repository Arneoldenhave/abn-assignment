//
//  PlacesViewModel.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

import RepositoryCore

@Observable
final class PlacesViewModel {

    private let repository: PlacesRepository

    // Exposed to the UI
    var items: [LocationModel] = []

    // Optional: if your ListingState has these flags, keep them too
    var isLoading: Bool = false
    var isRefreshing: Bool = false
    var lastErrorDescription: String?

    private var statesTask: Task<Void, Never>?

    init(repository: PlacesRepository) {
        self.repository = repository
    }

    deinit {
        statesTask?.cancel()
    }

    /// Start listening to repository state updates and kick off an initial load.
    func update() {
        // Avoid multiple listeners
        statesTask?.cancel()

        statesTask = Task { [weak self] in
            guard let self else { return }

            // 1) Start listening to states
            Task { [weak self] in
                guard let self else { return }
                for await state in repository.states() {
                    self.items = state.items
                    self.isLoading = state.isLoading
                    self.isRefreshing = state.isRefreshing
                    self.lastErrorDescription = state.lastError.map { "\($0)" }
                }
            }

            // 2) Trigger initial fetch (policy is handled inside repository)
            _ = try? await repository.getList()
        }
    }

    /// Optional: explicitly refresh (pull-to-refresh)
    func refresh() {
        Task {
            _ = try? await repository.getList(overridePolicy: .networkOnly(hydrate: true))
        }
    }
}
