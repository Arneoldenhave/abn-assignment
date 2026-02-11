//
//  PlacesAPI.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation
import NetworkCore

public struct NetworkService: Sendable {

    private let baseURL: URL
    private let client: NetworkClient

    public init(
        baseURL: URL,
        client: NetworkClient = URLSessionNetworkClient()
    ) {
        self.baseURL = baseURL
        self.client = client
    }

    public func getLocationsV1() async throws -> GetLocationsResponse_V1 {
        let request = GetLocationsRequest_V1()
            .urlRequest(baseURL: baseURL)

        return try await client.send(request)
    }
}
