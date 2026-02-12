//
//  Util.swift
//  Places
//
//  Created by Arne Oldenhave on 12/02/2026.
//

import Places


final class MockNetworkService: NetworkService, @unchecked Sendable {
    enum MockError: Error, Sendable { case boom }

    var result: Result<Places.GetLocationsResponse_V1, Error>

    init(result: Result<Places.GetLocationsResponse_V1, Error>) {
        self.result = result
    }

    func getLocationsV1() async throws -> Places.GetLocationsResponse_V1 {
        try result.get()
    }
}

// Convenience fixture
func makeLocationsResponse() -> Places.GetLocationsResponse_V1 {
    .init(locations: [
        .init(name: "AmsterdamTest",  lat: 52.3547498, long: 4.8339215),
        .init(name: "MumbaiTest",     lat: 19.0823998, long: 72.8111468),
        .init(name: "CopenhagenTest", lat: 55.6713442, long: 12.523785),
        .init(lat: 40.4380638, long: -3.7495758) // no name
    ])
}

