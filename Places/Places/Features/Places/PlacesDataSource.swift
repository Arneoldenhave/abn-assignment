//
//  PlacesDataSource.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import RepositoryCore



public enum PlacesError: Error, Sendable, Equatable {
    case network(NetworkError)

    // If NetworkError includes associated values with non-Equatable Error,
    // keep NetworkError Equatable (as you did) or simplify this case.
}

public struct PlacesDataSource: ListingRemoteDataSource, Sendable {

    public typealias Item = LocationModel
    public typealias Failure = PlacesError

    private let networkService: NetworkService

    public init(networkService: NetworkService) {
        self.networkService = networkService
    }

    public func fetchList() async throws -> [LocationModel] {
        do {
            let response = try await networkService.getLocationsV1()

            // Map DTO -> domain model
            let items: [LocationModel] = .from(dto: response.locations)
            return items
        } catch let err as NetworkError {
            throw PlacesError.network(err)
        } catch let err as PlacesError {
            throw err
        }
    }
}
