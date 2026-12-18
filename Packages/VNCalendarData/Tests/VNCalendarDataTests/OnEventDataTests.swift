import XCTest
@testable import VNCalendarData
import VNCalendarDomain

/// Serves paged canned responses so the paging loop is tested without the network.
private final class OnEventStubURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var pageSize: Int = 100
    nonisolated(unsafe) static var total: Int = 0
    nonisolated(unsafe) static var requestCount = 0
    nonisolated(unsafe) static var replyNotModified = false

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.requestCount += 1
        if Self.replyNotModified {
            let response = HTTPURLResponse(url: request.url!, statusCode: 304, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocolDidFinishLoading(self)
            return
        }
        let offset = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?
            .queryItems?.first { $0.name == "offset" }?.value.flatMap(Int.init) ?? 0
        let limit = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?
            .queryItems?.first { $0.name == "limit" }?.value.flatMap(Int.init) ?? 100
        let count = max(0, min(limit, Self.total - offset))
        let contents = (0..<count).map { index in
            """
            {"id":"e\(offset + index)","day":1,"month":1,"year":\(1900 + offset + index),\
            "title":"Title \(offset + index)","body":"Body","category":["lich-su"]}
            """
        }.joined(separator: ",")
        let body = Data("{\"contents\":[\(contents)],\"totalCount\":\(Self.total)}".utf8)
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class OnEventDataTests: XCTestCase {
    private var suiteName = ""

    private func makeDefaults() throws -> UserDefaults {
        let name = "onevent-tests-\(UUID().uuidString)"
        suiteName = name
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        addTeardownBlock { UserDefaults().removePersistentDomain(forName: name) }
        return defaults
    }

    private func makePagingRepository(defaults: UserDefaults) -> HybridOnEventRepository {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [OnEventStubURLProtocol.self]
        return HybridOnEventRepository(
            client: MicroCMSClient(
                serviceDomain: "annien",
                apiKey: "key",
                session: URLSession(configuration: config),
                defaultsSuiteName: suiteName
            ),
            defaults: defaults
        )
    }

    override func setUp() {
        OnEventStubURLProtocol.requestCount = 0
        OnEventStubURLProtocol.pageSize = 100
        OnEventStubURLProtocol.total = 0
        OnEventStubURLProtocol.replyNotModified = false
    }

    func testDTODecodesBothCategoryShapes() throws {
        let single = #"{"id":"a","day":2,"month":9,"year":1945,"title":"A","body":"B","category":"lich-su"}"#
        XCTAssertEqual(try JSONDecoder().decode(MicroCMSOnEventDTO.self, from: Data(single.utf8)).category, .history)

        let many = #"{"id":"a","day":2,"month":9,"year":1945,"title":"A","body":"B","category":["van-hoa"]}"#
        XCTAssertEqual(try JSONDecoder().decode(MicroCMSOnEventDTO.self, from: Data(many.utf8)).category, .culture)

        let unknown = #"{"id":"a","day":2,"month":9,"year":1945,"title":"A","body":"B","category":"xyz"}"#
        XCTAssertEqual(try JSONDecoder().decode(MicroCMSOnEventDTO.self, from: Data(unknown.utf8)).category, .history)
    }

    func testFetchWithoutCacheUsesBundle() async throws {
        let repo = HybridOnEventRepository(
            client: MicroCMSClient(serviceDomain: "", apiKey: ""),
            defaults: try makeDefaults()
        )

        let events = try await repo.fetchOnEvents()

        XCTAssertGreaterThanOrEqual(events.count, 40, "bundled_onevents.json must seed at least 40 events")
        XCTAssertFalse(events[0].title.isEmpty)
        XCTAssertFalse(events[0].body.isEmpty)
        XCTAssertTrue(events.contains { $0.day == 2 && $0.month == 9 })
    }

    func testCachedJSONWinsOverBundle() async throws {
        let defaults = try makeDefaults()
        let cached = [
            OnEvent(id: "cached", day: 3, month: 2, year: 1930, title: "Cached", body: "B", category: .history)
        ]
        defaults.set(try JSONEncoder().encode(cached), forKey: "onevents_cache_json")

        let repo = HybridOnEventRepository(
            client: MicroCMSClient(serviceDomain: "", apiKey: ""),
            defaults: defaults
        )

        let ids = try await repo.fetchOnEvents().map(\.id)
        XCTAssertEqual(ids, ["cached"])
    }

    func testSyncPagesUntilShortPage() async throws {
        let defaults = try makeDefaults()
        OnEventStubURLProtocol.total = 107
        let repo = makePagingRepository(defaults: defaults)

        try await repo.synchronizeRemoteContent()

        XCTAssertEqual(OnEventStubURLProtocol.requestCount, 2, "107 items at 100 per page is two requests")
        let count = try await repo.fetchOnEvents().count
        XCTAssertEqual(count, 107)
    }

    func testNotModifiedWithoutCacheDropsETagSoNextSyncRefetches() async throws {
        let defaults = try makeDefaults()
        defaults.set("W/\"stale\"", forKey: "microcms_etag_onevents")
        OnEventStubURLProtocol.replyNotModified = true
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [OnEventStubURLProtocol.self]
        let repo = HybridOnEventRepository(
            client: MicroCMSClient(
                serviceDomain: "annien",
                apiKey: "key",
                session: URLSession(configuration: config),
                defaultsSuiteName: suiteName
            ),
            defaults: defaults
        )

        try await repo.synchronizeRemoteContent()

        XCTAssertNil(defaults.string(forKey: "microcms_etag_onevents"),
                     "a 304 with no cache would otherwise freeze the bundle seed forever")
    }

    func testSyncKeepsCacheWhenRemoteReturnsNothing() async throws {
        let defaults = try makeDefaults()
        let cached = [
            OnEvent(id: "cached", day: 3, month: 2, year: 1930, title: "Cached", body: "B", category: .history)
        ]
        defaults.set(try JSONEncoder().encode(cached), forKey: "onevents_cache_json")
        OnEventStubURLProtocol.total = 0
        let repo = makePagingRepository(defaults: defaults)

        try await repo.synchronizeRemoteContent()

        let ids = try await repo.fetchOnEvents().map(\.id)
        XCTAssertEqual(ids, ["cached"])
    }
}
