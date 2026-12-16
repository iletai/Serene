import Foundation

/// Kind of "ngày này năm xưa" entry. Raw values are the microCMS select ids.
public enum OnEventCategory: String, Codable, Sendable, CaseIterable {
    case history = "lich-su"
    case culture = "van-hoa"
    case festival = "le-tet"
}

/// A historical or cultural event that happened on a recurring solar day/month.
public struct OnEvent: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let day: Int
    public let month: Int
    public let year: Int
    public let title: String
    public let body: String
    public let category: OnEventCategory

    public init(
        id: String,
        day: Int,
        month: Int,
        year: Int,
        title: String,
        body: String,
        category: OnEventCategory
    ) {
        self.id = id
        self.day = day
        self.month = month
        self.year = year
        self.title = title
        self.body = body
        self.category = category
    }
}

public extension Array where Element == OnEvent {
    /// Events for an exact solar day/month, oldest first. Leap-day entries only match 29/02.
    func onDate(day: Int, month: Int) -> [OnEvent] {
        filter { $0.day == day && $0.month == month }
            .sorted { $0.year < $1.year }
    }
}
