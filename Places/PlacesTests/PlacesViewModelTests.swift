//
//  Untitled.swift
//  Places
//
//  Created by Arne Oldenhave on 12/02/2026.
//

import Testing
@testable import Places
import RepositoryCore

@Suite("PlacesViewModel (MockNetworkService)")
struct PlacesViewModelTests {

    @Test("update() loads items on success")
    func updateSuccess() async throws {
        let mock = MockNetworkService(result: .success(makeLocationsResponse()))
        let repo = PlacesRepository(networkService: mock, defaultPolicy: .networkOnly(hydrate: true))
        let vm = PlacesViewModel(repository: repo)

        await vm.update()

        #expect(vm.isLoading == false)
        #expect(vm.lastErrorDescription == nil)
        #expect(vm.items.count == 4)

        // Titles/names: adjust if your LocationModel uses `name` instead of `title`.
        #expect(vm.items.contains(where: { ($0.title ?? "") == "AmsterdamTest" }))
        #expect(vm.items.contains(where: { ($0.title ?? "") == "MumbaiTest" }))
        #expect(vm.items.contains(where: { ($0.title ?? "") == "CopenhagenTest" }))

        // Missing name maps to nil/empty string depending on your mapper.
        #expect(vm.items.contains(where: { ($0.title ?? "").isEmpty }))
    }

    @Test("update() sets error and leaves items empty on failure")
    func updateFailure() async throws {
        let mock = MockNetworkService(result: .failure(MockNetworkService.MockError.boom))
        let repo = PlacesRepository(networkService: mock, defaultPolicy: .networkOnly(hydrate: true))
        let vm = PlacesViewModel(repository: repo)

        await vm.update()

        #expect(vm.isLoading == false)
        #expect(vm.items.isEmpty)
        #expect(vm.lastErrorDescription != nil)
    }

    @Test("refresh() clears previous error on success")
    func refreshClearsError() async throws {
        let mock = MockNetworkService(result: .failure(MockNetworkService.MockError.boom))
        let repo = PlacesRepository(networkService: mock, defaultPolicy: .networkOnly(hydrate: true))
        let vm = PlacesViewModel(repository: repo)

        await vm.update()
        #expect(vm.lastErrorDescription != nil)

        // Switch to success and refresh
        mock.result = .success(makeLocationsResponse())
        await vm.refresh()

        #expect(vm.isRefreshing == false)
        #expect(vm.lastErrorDescription == nil)
        #expect(vm.items.count == 4)
    }
}
