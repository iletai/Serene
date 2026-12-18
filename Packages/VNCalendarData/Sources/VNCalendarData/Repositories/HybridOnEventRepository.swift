import Foundation
import OSLog
import VNCalendarDomain

private let logger = Logger(subsystem: "com.iletai.annien", category: "OnEventRepository")

/// microCMS-backed "ngày này năm xưa" content: bundled seed → `UserDefaults` cache → background sync.
public final class HybridOnEventRepository: OnEventRepositoryProtocol, Sendable {
    private static let cacheKey = "onevents_cache_json"
    private static let endpoint = "onevents"
    /// Must match the key format MicroCMSClient uses to persist the ETag.
    private static let eTagKey = "microcms_etag_onevents"
    private static let pageSize = 100
    /// microCMS caps the list API at 100 per page; 20 pages is 2000 events, far past any real corpus.
    private static let maxPages = 20

    private let client: MicroCMSClient
    /// `UserDefaults` is documented thread-safe but not marked `Sendable`.
    nonisolated(unsafe) private let defaults: UserDefaults
    private let bundle: Bundle?

    public init(client: MicroCMSClient, defaults: UserDefaults = .standard, bundle: Bundle? = nil) {
        self.client = client
        self.defaults = defaults
        self.bundle = bundle
    }

    public func fetchOnEvents() async throws -> [OnEvent] {
        if let data = defaults.data(forKey: Self.cacheKey) {
            do {
                return try JSONDecoder().decode([OnEvent].self, from: data)
            } catch {
                logger.error("Corrupt onevents cache discarded: \(error.localizedDescription)")
                defaults.removeObject(forKey: Self.cacheKey)
            }
        }
        return loadBundled()
    }

    public func synchronizeRemoteContent() async throws {
        var collected: [OnEvent] = []
        var offset = 0
        for _ in 0..<Self.maxPages {
            let response: MicroCMSResponse<MicroCMSOnEventListResponse> = try await client.fetchList(
                endpoint: Self.endpoint,
                limit: Self.pageSize,
                offset: offset
            )
            guard case .success(let payload, _) = response else {
                // 304 with no cache (corrupt cache wiped but the ETag survived) would otherwise
                // serve the bundled seed forever; drop the validator so the next sync refetches.
                if defaults.data(forKey: Self.cacheKey) == nil {
                    defaults.removeObject(forKey: Self.eTagKey)
                }
                return
            }
            collected.append(contentsOf: payload.contents.map(\.event))
            guard payload.contents.count == Self.pageSize else { break }
            offset += Self.pageSize
        }

        guard !collected.isEmpty else {
            logger.warning("microCMS returned 0 events; keeping existing cache.")
            return
        }
        do {
            defaults.set(try JSONEncoder().encode(collected), forKey: Self.cacheKey)
        } catch {
            // A stored ETag would turn the next sync into a permanent 304 while the cache is stale.
            logger.error("Failed to encode onevents cache: \(error.localizedDescription)")
            defaults.removeObject(forKey: Self.eTagKey)
        }
    }

    private func loadBundled() -> [OnEvent] {
        #if SWIFT_PACKAGE
        let targetBundle = bundle ?? Bundle.module
        #else
        let targetBundle = bundle ?? Bundle.main
        #endif
        guard let fileURL = targetBundle.url(forResource: "bundled_onevents", withExtension: "json") else {
            logger.warning("bundled_onevents.json not found in resources bundle.")
            return []
        }
        do {
            let data = try Data(contentsOf: fileURL)
            return try JSONDecoder().decode([MicroCMSOnEventDTO].self, from: data).map(\.event)
        } catch {
            logger.error("Failed to decode bundled_onevents.json: \(error.localizedDescription)")
            return []
        }
    }
}
