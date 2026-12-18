import XCTest
@testable import VNCalendarDomain

final class OnEventTests: XCTestCase {
    func testOnDateReturnsOnlyExactDayAndMonth() {
        let events = [
            OnEvent(id: "a", day: 16, month: 12, year: 1946, title: "A", body: "", category: .history),
            OnEvent(id: "b", day: 16, month: 12, year: 1993, title: "B", body: "", category: .culture),
            OnEvent(id: "c", day: 17, month: 12, year: 1972, title: "C", body: "", category: .history)
        ]

        let matches = events.onDate(day: 16, month: 12)

        XCTAssertEqual(matches.map(\.id), ["a", "b"])
    }

    func testOnDateOnLeapDayIsEmptyInNormalYear() {
        let events = [
            OnEvent(id: "leap", day: 29, month: 2, year: 2000, title: "L", body: "", category: .history)
        ]

        XCTAssertEqual(events.onDate(day: 28, month: 2).count, 0)
        XCTAssertEqual(events.onDate(day: 29, month: 2).count, 1)
    }

    func testOnDateSortsByYearAscending() {
        let events = [
            OnEvent(id: "new", day: 2, month: 9, year: 1993, title: "New", body: "", category: .history),
            OnEvent(id: "old", day: 2, month: 9, year: 1945, title: "Old", body: "", category: .history)
        ]

        XCTAssertEqual(events.onDate(day: 2, month: 9).map(\.id), ["old", "new"])
    }
}
