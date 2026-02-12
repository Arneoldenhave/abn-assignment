//
//  RemoteCachingRepository.swift
//  RepositoryCore
//
//  Created by Arne Oldenhave on 12/02/2026.
//
import Foundation


public enum CachingRepoError<RemoteFailure: Err, LocalFailure: Err>: Err {
    case remote(RemoteFailure)
    case local(LocalFailure)
    case other(String)
}

public actor RemoteCachingRepository<Local: Storage, Remote: Storage>: CachingRepository
where Local.M == Remote.M {

    public typealias M = Local.M
    public typealias Failure = CachingRepoError<Remote.Failure, Local.Failure>

    public let defaultPolicy: CachePolicy

    private let local: Local
    private let remote: Remote

    private var lastCachedAt: Date?
    private var inFlightFetchAll: Task<[M], Error>?

    public init(
        local: Local,
        remote: Remote,
        defaultPolicy: CachePolicy = .cacheFirst
    ) {
        self.local = local
        self.remote = remote
        self.defaultPolicy = defaultPolicy
    }

    // MARK: - Hooks used by the policy extension

    public func fetchAllLocal() async throws -> [M] {
        do { return try await local.fetchAll() }
        catch {
            if let lf = error as? Local.Failure { throw Failure.local(lf) }
            throw Failure.other(String(describing: error))
        }
    }

    public func fetchAllRemote() async throws -> [M] {
        // Coalesce concurrent remote fetches
        if let t = inFlightFetchAll {
            do { return try await t.value }
            catch { throw mapRemoteError(error) }
        }

        let t = Task<[M], Error> { try await remote.fetchAll() }
        inFlightFetchAll = t

        do {
            let items = try await t.value
            inFlightFetchAll = nil
            return items
        } catch {
            inFlightFetchAll = nil
            throw mapRemoteError(error)
        }
    }

    public func store(_ items: [M]) async throws {
        do {
            try await local.upsert(items)
            lastCachedAt = Date()
        } catch {
            if let lf = error as? Local.Failure { throw Failure.local(lf) }
            throw Failure.other(String(describing: error))
        }
    }

    public func cachedAt() async -> Date? {
        lastCachedAt
    }

    // MARK: - CRUD (local by default)

    public func upsert(_ item: M) async throws {
        do { try await local.upsert(item) }
        catch {
            if let lf = error as? Local.Failure { throw Failure.local(lf) }
            throw Failure.other(String(describing: error))
        }
    }

    public func upsert(_ items: [M]) async throws {
        do { try await local.upsert(items) }
        catch {
            if let lf = error as? Local.Failure { throw Failure.local(lf) }
            throw Failure.other(String(describing: error))
        }
    }

    public func deleteById(_ id: M.ID) async throws {
        do { try await local.deleteById(id) }
        catch {
            if let lf = error as? Local.Failure { throw Failure.local(lf) }
            throw Failure.other(String(describing: error))
        }
    }

    public func deleteAll() async throws {
        do { try await local.deleteAll() }
        catch {
            if let lf = error as? Local.Failure { throw Failure.local(lf) }
            throw Failure.other(String(describing: error))
        }
    }

    public func invalidateCache() async {
        do {
            try await local.deleteAll()
            lastCachedAt = nil
        } catch {
            // invalidate is best-effort; if you want strict behavior, change signature to throws
            lastCachedAt = nil
        }
    }

    // MARK: - Helpers

    private func mapRemoteError(_ error: Error) -> Failure {
        if let rf = error as? Remote.Failure { return .remote(rf) }
        return .other(String(describing: error))
    }
}
