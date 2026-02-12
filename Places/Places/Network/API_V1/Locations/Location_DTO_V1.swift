//
//  Untitled.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//


public struct Location_DTO_V1: Codable {
    var name: String?
    var lat: Double
    var long: Double
    
    public init(name: String? = nil, lat: Double, long: Double) {
        self.name = name
        self.lat = lat
        self.long = long
    }
}


