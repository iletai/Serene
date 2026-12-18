import Foundation
import VNCalendarDomain

/// microCMS `onevents` payload. Select fields arrive as an array of ids; bundled JSON uses a bare string.
public struct MicroCMSOnEventDTO: Decodable, Sendable {
    public let id: String
    public let day: Int
    public let month: Int
    public let year: Int
    public let title: String
    public let body: String
    public let category: OnEventCategory

    private enum CodingKeys: String, CodingKey {
        case id, day, month, year, title, body, category
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        day = try c.decode(Int.self, forKey: .day)
        month = try c.decode(Int.self, forKey: .month)
        year = try c.decode(Int.self, forKey: .year)
        title = try c.decode(String.self, forKey: .title)
        body = try c.decode(String.self, forKey: .body)

        let raw: String
        if let single = try? c.decode(String.self, forKey: .category) {
            raw = single
        } else {
            raw = (try? c.decode([String].self, forKey: .category))?.first ?? "lich-su"
        }
        category = OnEventCategory(rawValue: raw) ?? .history
    }

    public var event: OnEvent {
        OnEvent(id: id, day: day, month: month, year: year, title: title, body: body, category: category)
    }
}

public struct MicroCMSOnEventListResponse: Decodable, Sendable {
    public let contents: [MicroCMSOnEventDTO]
    public let totalCount: Int
}
