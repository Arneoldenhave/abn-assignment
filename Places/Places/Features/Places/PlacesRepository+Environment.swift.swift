//
//  PlacesRepository+Environment.swift.swift
//  Places
//
//  Created by Arne Oldenhave on 12/02/2026.
//

import SwiftUI
import RepositoryCore
import NetworkCore


// If you have this typealias somewhere:
public typealias PlacesRepository =
    RemoteCachingRepository<MemoryStorage<LocationModel>, PlacesRemoteStorage>



private struct PlacesRepositoryKey: EnvironmentKey {
    static var defaultValue: PlacesRepository = {
        let service = ProductionNetworkService.production
        return PlacesRepository(
            local: MemoryStorage<LocationModel>(),
            remote: PlacesRemoteStorage(networkService: service),
            defaultPolicy: .cacheFirst
        )
    }()
}

public extension EnvironmentValues {
    var placesRepository: PlacesRepository {
        get { self[PlacesRepositoryKey.self] }
        set { self[PlacesRepositoryKey.self] = newValue }
    }
}
