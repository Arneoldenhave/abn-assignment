//
//  RemoteLocationStorage.swift
//  Places
//
//  Created by Arne Oldenhave on 12/02/2026.
//

import Foundation
import RepositoryCore
import NetworkCore

public struct PlacesRemoteStorage: Storage, Sendable {

    public typealias Failure = PlacesError

    private let networkService: NetworkService

    public init(networkService: NetworkService) {
        self.networkService = networkService
    }

    public func fetchAll() async throws -> [LocationModel] {
        do {
            let response = try await networkService.getLocationsV1()
            return .from(dto: response.locations)
        } catch {
            throw PlacesError.map(error)
        }
    }

    // Optional: implement if your API supports it.
    public func fetchById(_ id: LocationModel.ID) async throws -> LocationModel? {
        // If not supported, you can just return nil (or throw unsupported)
        nil
    }

    // You do NOT need to implement upsert/delete if your Storage protocol
    // provides default deprecated “unsupported” implementations.
}
