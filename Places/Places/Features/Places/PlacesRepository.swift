//
//  PlacesRepository.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import RepositoryCore

typealias LocationsRepository = RemoteCachingRepository<LocationMemoryStorage, PlacesRemoteStorage>


public extension RemoteCachingRepository
where Local == MemoryStorage<LocationModel>, Remote == PlacesRemoteStorage {

    init(
        networkService: NetworkService,
        defaultPolicy: CachePolicy = .cacheFirst
    ) {
        self.init(
            local: MemoryStorage<LocationModel>(),
            remote: PlacesRemoteStorage(networkService: networkService),
            defaultPolicy: defaultPolicy
        )
    }
}
