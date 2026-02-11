//
//  PlacesRepository.swift
//  Places
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import RepositoryCore


typealias PlacesRepository = DefaultListingRepository<PlacesDataSource, NoLivePlacesDataSource>

// No Live data at the moment
enum LiveLocationsError: Error, Sendable, Equatable {}
typealias NoLivePlacesDataSource =  NoLiveListingDataSource<LocationModel,LiveLocationsError>



