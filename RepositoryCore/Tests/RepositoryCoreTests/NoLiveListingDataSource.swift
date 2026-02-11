//
//  NoLiveListingDataSource.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation
import Testing
@testable import RepositoryCore

@Suite("NoLiveListingDataSource")
struct NoLiveListingDataSourceSuite {

    @Test("updates stream finishes immediately")
    func updatesFinishes() async {
        let ds = NoLiveListingDataSource<TestItem, LiveErr>()
        let stream = ds.updates()
        var it = stream.makeAsyncIterator()
        let first = await it.next()
        #expect(first == nil)
    }
}
