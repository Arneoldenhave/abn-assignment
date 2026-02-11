//
//  ClosureRemoteListingDataSource.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 11/02/2026.
//

import Foundation
import Testing
@testable import RepositoryCore

@Suite("ClosureRemoteListingDataSource")
struct ClosureRemoteListingDataSourceSuite {

    @Test("fetchList returns resolved items")
    func fetchReturnsItems() async throws {
        let ds = ClosureRemoteListingDataSource<TestItem, RemoteErr> {
            [TestItem(id: 1, name: "A"), TestItem(id: 2, name: "B")]
        }

        let items = try await ds.fetchList()
        #expect(items.count == 2)
        #expect(items[0].name == "A")
    }

    @Test("fetchList throws resolver error")
    func fetchThrows() async {
        let ds = ClosureRemoteListingDataSource<TestItem, RemoteErr> {
            throw RemoteErr.boom
        }

        do {
            _ = try await ds.fetchList()
            Issue.record("Expected RemoteErr.boom")
        } catch let e as RemoteErr {
            #expect(e == .boom)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
