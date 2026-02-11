//
//  Location.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

public struct LocationModel: Hashable & Identifiable & Sendable {
    public var id: UUID
    var title: String?
    var lat: Double
    var lon: Double
}



extension LocationModel {
    
    static func from(dto: Location_DTO_V1) -> Self {
        .init(
            id: .init(),
            title: dto.title,
            lat: dto.lat,
            lon: dto.long)
    }
}


extension Array where Element == LocationModel {
    
    static func from(dto array: [Location_DTO_V1]) -> [Element] {
        return array.map { .init(
            id: .init(),
            title: $0.title,
            lat: $0.lat ,
            lon: $0.long)}
    }
}
