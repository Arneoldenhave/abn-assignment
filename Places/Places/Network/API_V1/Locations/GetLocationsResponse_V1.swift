//
//  GetLocationsRequest_V1.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

public struct GetLocationsResponse_V1: Codable {
    
    var locations : [Location_DTO_V1]
    
    public init(locations: [Location_DTO_V1]) {
        self.locations = locations
    }
}
