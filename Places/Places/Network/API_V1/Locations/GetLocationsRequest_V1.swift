//
//  GetLocationsRequest_V1.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

struct GetLocationsRequest_V1 {

    func urlRequest(baseURL: URL) -> URLRequest {
        var url = baseURL
        url.appendPathComponent("locations")
        url.appendPathComponent("api")
        url.appendPathComponent("v1")

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        return request
    }
}
