//
//  PlacesDataSource.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import RepositoryCore



public enum PlacesError: Error, Sendable, Equatable {
    case network(NetworkError)
    case other(String) // optional, if you want a catch-all

    static func map(_ error: Error) -> PlacesError {
        if let e = error as? PlacesError { return e }
        if let e = error as? NetworkError { return .network(e) }
        return .other(String(describing: error))
    }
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
            return .from(dto: response.locations)
        } catch {
            throw PlacesError.map(error)
        }
    }

}
