//
//  NetworkClient.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

public protocol NetworkClient: Sendable {
    func send<T: Decodable>(
        _ request: URLRequest
    ) async throws -> T
}
