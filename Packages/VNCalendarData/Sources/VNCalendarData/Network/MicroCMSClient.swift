import Foundation
import OSLog

private let logger = Logger(subsystem: "com.iletai.annien", category: "MicroCMSClient")

public enum MicroCMSResponse<T: Decodable & Sendable>: Sendable {
    case success(data: T, eTag: String?)
    case notModified
}

public enum MicroCMSError: Error, Sendable {
    /// Thrown when serviceDomain/apiKey are missing so callers never mistake
    /// a misconfigured client for "no remote changes".
    case configurationMissing
}

public actor MicroCMSClient {
    private let serviceDomain: String
    private let apiKey: String
    private let session: URLSession
    private let defaults: UserDefaults

    public init(
        serviceDomain: String,
        apiKey: String,
        session: URLSession = .shared,
        /// Resolved inside the actor because `UserDefaults` is not `Sendable`.
        defaultsSuiteName: String? = nil
    ) {
        self.serviceDomain = serviceDomain
        self.apiKey = apiKey
        self.session = session
        if let suite = defaultsSuiteName {
            self.defaults = UserDefaults(suiteName: suite) ?? .standard
        } else {
            self.defaults = .standard
        }
    }

    /// Callers whose persistence fails after a 200 must drop the ETag, otherwise the next sync gets a permanent 304.
    public func clearETag(endpoint: String) {
        defaults.removeObject(forKey: "microcms_etag_\(endpoint)")
    }

    public func fetchList<T: Decodable & Sendable>(
        endpoint: String,
        limit: Int = 100,
        offset: Int = 0
    ) async throws -> MicroCMSResponse<T> {
        guard !serviceDomain.isEmpty, !apiKey.isEmpty else {
            throw MicroCMSError.configurationMissing
        }

        guard var components = URLComponents(string: "https://\(serviceDomain).microcms.io/api/v1/\(endpoint)") else {
            throw URLError(.badURL)
        }
        components.queryItems = [URLQueryItem(name: "limit", value: "\(limit)")]
        // Only sent when paging: the first page's URL stays byte-identical to pre-offset builds,
        // so stored ETags keep matching.
        if offset > 0 {
            components.queryItems?.append(URLQueryItem(name: "offset", value: "\(offset)"))
        }

        guard let url = components.url else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "X-MICROCMS-API-KEY")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        // The stored validator belongs to the endpoint's first page only: sending it with a
        // page offset can yield a 304 for a page we have not fetched, truncating the collection.
        let eTagKey = "microcms_etag_\(endpoint)"
        if offset == 0, let savedETag = defaults.string(forKey: eTagKey) {
            request.setValue(savedETag, forHTTPHeaderField: "If-None-Match")
        }

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        if httpResponse.statusCode == 304 {
            logger.info("Endpoint \(endpoint) returned 304 Not Modified.")
            return .notModified
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            logger.error("Endpoint \(endpoint) failed with status \(httpResponse.statusCode)")
            throw URLError(.badServerResponse)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(T.self, from: data)

        let newETag = httpResponse.value(forHTTPHeaderField: "Etag")
        // Only the first page's validator describes the whole collection.
        if let newETag, offset == 0 {
            defaults.set(newETag, forKey: eTagKey)
        }

        return .success(data: decoded, eTag: newETag)
    }
}
