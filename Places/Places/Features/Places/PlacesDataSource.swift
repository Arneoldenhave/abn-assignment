//
//  PlacesDataSource.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import RepositoryCore
import NetworkCore


public enum PlacesError: RepositoryCore.Err {
    case network(NetworkError)
    case other(String)

    static func map(_ error: Error) -> PlacesError {
        if let e = error as? PlacesError { return e }
        if let e = error as? NetworkError { return .network(e) }
        return .other(String(describing: error))
    }
}


