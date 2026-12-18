import Foundation

public protocol OnEventRepositoryProtocol: Sendable {
    /// Cached (or bundled) events; never hits the network.
    func fetchOnEvents() async throws -> [OnEvent]
    /// Refreshes the cache from microCMS. Throws on network/decoding failure.
    func synchronizeRemoteContent() async throws
}
