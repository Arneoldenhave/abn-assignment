//
//  URLSessionNetworkClient.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

public struct URLSessionNetworkClient: NetworkClient, Sendable {

    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func send<T: Decodable>(
        _ request: URLRequest
    ) async throws -> T {

        do {
            let (data, response) = try await session.data(for: request)

            guard let http = response as? HTTPURLResponse else {
                throw NetworkError.invalidResponse
            }

            guard (200..<300).contains(http.statusCode) else {
                throw NetworkError.httpStatus(http.statusCode, data)
            }

            do {
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                throw NetworkError.decoding(error)
            }

        } catch let error as NetworkError {
            throw error
        } catch {
            throw NetworkError.transport(error)
        }
    }
}
