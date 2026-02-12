//
//  getLocationsV1.swift
//  Places
//
//  Created by Arne Oldenhave on 12/02/2026.
//

public protocol NetworkService: Sendable {
    
    func getLocationsV1() async throws -> GetLocationsResponse_V1
}


