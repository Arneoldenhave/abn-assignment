//
//  MockNetworkClient.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

struct MockNetworkClient: NetworkClient {

    let result: Result<Data, Error>

    func send<T>(_ request: URLRequest) async throws -> T where T : Decodable {
        switch result {
        case .success(let data):
            return try JSONDecoder().decode(T.self, from: data)
        case .failure(let error):
            throw error
        }
    }
}

