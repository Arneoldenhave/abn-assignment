//
//  RepositoryError.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation

public enum RepositoryError<
    RemoteFailure: Error & Sendable & Equatable,
    LiveFailure: Error & Sendable & Equatable
>:
    Error, Sendable , Equatable
{
    case remote(RemoteFailure)
    case live(LiveFailure)
}
