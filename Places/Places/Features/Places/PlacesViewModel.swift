//
//  PlacesViewModel.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation
import RepositoryCore
import Observation

@Observable
final class PlacesViewModel {

    private let repository: PlacesRepository

    // Exposed to UI
    private(set) var items: [LocationModel] = []
    private(set) var isLoading: Bool = false
    private(set) var isRefreshing: Bool = false
    private(set) var lastErrorDescription: String?

    init(repository: PlacesRepository) {
        self.repository = repository
    }

    /// Initial load (idempotent-ish at VM level).
    func update() async {
        guard !isLoading else { return }
        isLoading = true
        lastErrorDescription = nil
        defer { isLoading = false }

        do {
            items = try await repository.fetchAll()
        } catch {
            lastErrorDescription = String(describing: error)
        }
    }

    /// Pull-to-refresh
    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        lastErrorDescription = nil
        defer { isRefreshing = false }

        do {
            items = try await repository.refresh()
        } catch {
            lastErrorDescription = String(describing: error)
        }
    }
}
