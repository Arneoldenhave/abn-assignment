//
//  NetworkError.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation



public enum NetworkError: Error, Equatable {

    case invalidResponse
    case httpStatus(Int, Data?)
    case decoding(Error)
    case transport(Error)

    public static func == (lhs: NetworkError, rhs: NetworkError) -> Bool {
        switch (lhs, rhs) {

        case (.invalidResponse, .invalidResponse):
            return true

        case let (.httpStatus(lCode, lData), .httpStatus(rCode, rData)):
            return lCode == rCode && lData == rData

        case let (.decoding(lError), .decoding(rError)):
            return String(describing: lError) == String(describing: rError)

        case let (.transport(lError), .transport(rError)):
            return String(describing: lError) == String(describing: rError)

        default:
            return false
        }
    }
}
