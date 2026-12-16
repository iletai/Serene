import XCTest
@testable import VNCalendarDomain
import VNCalendarLunar

final class UpcomingMilestoneTests: XCTestCase {
    private var calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 7 * 3600)!
        return cal
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func solarHoliday(_ title: String, day: Int, month: Int) -> Holiday {
        Holiday(
            id: title,
            title: title,
            calendarType: .solar,
            day: day,
            month: month,
            summary: ""
        )
    }

    private func lunarHoliday(_ title: String, day: Int, month: Int) -> Holiday {
        Holiday(
            id: title,
            title: title,
            calendarType: .lunar,
            day: day,
            month: month,
            summary: ""
        )
    }

    private func memorial(_ title: String, day: Int, month: Int, dateType: CalendarDateType) -> ReminderEvent {
        ReminderEvent(title: title, dateType: dateType, day: day, month: month)
    }

    func testTetCountdownIsNeverNegative() {
        let milestones = UpcomingMilestoneBuilder.upcoming(
            holidays: [],
            memorials: [],
            today: date(2026, 12, 31),
            calendar: calendar,
            tetTitle: "Tết Nguyên Đán"
        )

        XCTAssertEqual(milestones.first?.kind, .tet)
        XCTAssertGreaterThan(milestones.first?.daysUntil ?? 0, 0, "Tết must point at next year's lunar 1/1")
        XCTAssertEqual(milestones.first?.title, "Tết Nguyên Đán")
    }

    func testMilestonesSortedAscendingAndLimitedToThree() {
        let today = date(2026, 12, 16)
        // Solar holidays 40 and 5 days out, plus a Tết ~1.5 months away and two memorials.
        let near = calendar.date(byAdding: .day, value: 5, to: today)!
        let far = calendar.date(byAdding: .day, value: 40, to: today)!
        let holidays = [
            solarHoliday("Far", day: calendar.component(.day, from: far), month: calendar.component(.month, from: far)),
            solarHoliday("Near", day: calendar.component(.day, from: near), month: calendar.component(.month, from: near))
        ]

        let milestones = UpcomingMilestoneBuilder.upcoming(
            holidays: holidays,
            memorials: [],
            today: today,
            calendar: calendar,
            tetTitle: "Tết"
        )

        XCTAssertEqual(milestones.count, 3)
        XCTAssertEqual(milestones.map(\.daysUntil), milestones.map(\.daysUntil).sorted())
        XCTAssertEqual(milestones.first?.title, "Near")
        XCTAssertEqual(milestones[1].title, "Far")
    }

    func testSameDayMilestoneIsZeroNotNegative() {
        let today = date(2026, 12, 16)
        let holidays = [solarHoliday("Today", day: 16, month: 12)]

        let milestones = UpcomingMilestoneBuilder.upcoming(
            holidays: holidays,
            memorials: [],
            today: today,
            calendar: calendar,
            tetTitle: "Tết"
        )

        XCTAssertEqual(milestones.first?.title, "Today")
        XCTAssertEqual(milestones.first?.daysUntil, 0)
    }

    func testDuplicateTetSeedAndLunarHolidayEmittedOnce() {
        let holidays = [
            lunarHoliday("Tết Nguyên Đán", day: 1, month: 1),
            lunarHoliday("Mùng 1 tháng Giêng", day: 1, month: 1)
        ]

        let milestones = UpcomingMilestoneBuilder.upcoming(
            holidays: holidays,
            memorials: [],
            today: date(2026, 12, 16),
            calendar: calendar,
            tetTitle: "Tết"
        )

        XCTAssertEqual(milestones.filter { $0.kind == .tet }.count, 1)
    }

    func testNonGioRemindersAreNotCountedDown() {
        let birthdays = [
            ReminderEvent(title: "Sinh nhật mẹ", category: .birthday, day: 17, month: 12),
            ReminderEvent(title: "Kỷ niệm cưới", category: .wedding, day: 18, month: 12),
            ReminderEvent(title: "Cúng lễ", category: .worship, day: 19, month: 12)
        ]

        let milestones = UpcomingMilestoneBuilder.upcoming(
            holidays: [],
            memorials: birthdays,
            today: date(2026, 12, 16),
            calendar: calendar,
            tetTitle: "Tết"
        )

        XCTAssertTrue(milestones.filter { $0.kind == .memorial }.isEmpty)
    }

    func testTetFirstThreeDaysDoNotRepeatAsHolidays() {
        let holidays = [
            lunarHoliday("Tết Nguyên Đán", day: 1, month: 1),
            lunarHoliday("Mùng 2 Tết", day: 2, month: 1),
            lunarHoliday("Mùng 3 Tết", day: 3, month: 1)
        ]

        let milestones = UpcomingMilestoneBuilder.upcoming(
            holidays: holidays,
            memorials: [],
            today: date(2027, 2, 6),
            calendar: calendar,
            tetTitle: "Tết"
        )

        XCTAssertEqual(milestones.filter { $0.kind == .tet }.count, 1)
        XCTAssertTrue(milestones.filter { $0.kind == .holiday }.isEmpty)
    }

    func testMemorialCarriesLunarDate() {
        let milestones = UpcomingMilestoneBuilder.upcoming(
            holidays: [],
            memorials: [memorial("Giỗ ông", day: 9, month: 10, dateType: .lunar)],
            today: date(2026, 12, 16),
            calendar: calendar,
            tetTitle: "Tết"
        )

        let memorial = milestones.first { $0.kind == .memorial }
        XCTAssertEqual(memorial?.title, "Giỗ ông")
        XCTAssertEqual(memorial?.lunarDate?.day, 9)
        XCTAssertEqual(memorial?.lunarDate?.month, 10)
        XCTAssertGreaterThan(memorial?.daysUntil ?? -1, 0)
    }
}
