import Foundation
import VNCalendarLunar

/// One upcoming date worth counting down to on the Today screen.
public struct UpcomingMilestone: Identifiable, Equatable, Sendable {
    public enum Kind: String, Sendable {
        case tet
        case holiday
        case memorial
    }

    public let kind: Kind
    public let title: String
    public let lunarDate: LunarDate?
    public let daysUntil: Int

    public var id: String { "\(kind.rawValue)-\(title)" }

    public init(kind: Kind, title: String, lunarDate: LunarDate?, daysUntil: Int) {
        self.kind = kind
        self.title = title
        self.lunarDate = lunarDate
        self.daysUntil = daysUntil
    }
}

/// Builds the countdown list from data the app already has: bundled holidays, the lunar
/// engine (Tết), and the user's own giỗ reminders. Nothing is persisted.
public enum UpcomingMilestoneBuilder {
    /// ponytail: 400 days covers a full lunar cycle plus the leap-month offset; widen if a
    /// holiday can legitimately fall further out than that.
    private static let searchWindowDays = 400

    public static func upcoming(
        holidays: [Holiday],
        memorials: [ReminderEvent],
        today: Date,
        calendar: Calendar,
        tetTitle: String,
        limit: Int = 3
    ) -> [UpcomingMilestone] {
        let start = calendar.startOfDay(for: today)
        let occurrences = firstOccurrences(from: start, calendar: calendar)

        var milestones = holidayMilestones(
            holidays: holidays,
            occurrences: occurrences,
            start: start,
            calendar: calendar,
            tetTitle: tetTitle
        )
        milestones.append(contentsOf: memorialMilestones(memorials, start: start, calendar: calendar))

        var seen = Set<String>()
        return milestones
            .sorted { $0.daysUntil < $1.daysUntil }
            .filter { seen.insert($0.id).inserted }
            .prefix(limit)
            .map { $0 }
    }

    // MARK: - Occurrence maps

    private struct Occurrences {
        let firstSolarByMonthDay: [String: Date]
        let firstLunarByDayMonth: [String: (date: Date, lunar: LunarDate)]
    }

    /// One pass over the window so each holiday resolves with a dictionary lookup instead of its own scan.
    private static func firstOccurrences(from start: Date, calendar: Calendar) -> Occurrences {
        let engine = LunarAstronomicalEngine.shared
        var solar: [String: Date] = [:]
        var lunar: [String: (date: Date, lunar: LunarDate)] = [:]

        for offset in 0...searchWindowDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: start) else { continue }
            let solarDate = SolarDate(from: day, calendar: calendar)
            let solarKey = "\(solarDate.month)-\(solarDate.day)"
            if solar[solarKey] == nil { solar[solarKey] = day }

            let lunarDate = engine.convertToLunar(from: solarDate)
            guard !lunarDate.isLeapMonth else { continue }
            let lunarKey = "\(lunarDate.day)-\(lunarDate.month)"
            if lunar[lunarKey] == nil { lunar[lunarKey] = (day, lunarDate) }
        }
        return Occurrences(firstSolarByMonthDay: solar, firstLunarByDayMonth: lunar)
    }

    // MARK: - Holidays

    private static func holidayMilestones(
        holidays: [Holiday],
        occurrences: Occurrences,
        start: Date,
        calendar: Calendar,
        tetTitle: String
    ) -> [UpcomingMilestone] {
        var milestones: [UpcomingMilestone] = []

        // Tết is always lunar 1/1; a seeded lunar 1/1 holiday only supplies the nicer title.
        let tetHoliday = holidays.first { isTet($0) }
        if let tet = occurrences.firstLunarByDayMonth["1-1"] {
            milestones.append(
                UpcomingMilestone(
                    kind: .tet,
                    title: tetHoliday?.title ?? tetTitle,
                    lunarDate: tet.lunar,
                    daysUntil: days(from: start, to: tet.date, calendar: calendar)
                )
            )
        }

        for holiday in holidays where !isTetCluster(holiday) {
            guard let resolved = resolve(holiday, occurrences) else { continue }
            milestones.append(
                UpcomingMilestone(
                    kind: .holiday,
                    title: holiday.title,
                    lunarDate: holiday.calendarType == .lunar ? resolved.lunar : nil,
                    daysUntil: days(from: start, to: resolved.date, calendar: calendar)
                )
            )
        }
        return milestones
    }

    private static func isTet(_ holiday: Holiday) -> Bool {
        holiday.calendarType == .lunar && holiday.day == 1 && holiday.month == 1
    }

    /// Mùng 1–3 Tết: only Mùng 1 gets a countdown, otherwise the card would be three Tết rows
    /// for three days and crowd out the user's giỗ.
    private static func isTetCluster(_ holiday: Holiday) -> Bool {
        holiday.calendarType == .lunar && holiday.month == 1 && (1...3).contains(holiday.day)
    }

    private static func resolve(
        _ holiday: Holiday,
        _ occurrences: Occurrences
    ) -> (date: Date, lunar: LunarDate)? {
        switch holiday.calendarType {
        case .lunar:
            return occurrences.firstLunarByDayMonth["\(holiday.day)-\(holiday.month)"]
        case .solar:
            guard let date = occurrences.firstSolarByMonthDay["\(holiday.month)-\(holiday.day)"] else { return nil }
            let lunar = LunarAstronomicalEngine.shared.convertToLunar(from: SolarDate(from: date))
            return (date, lunar)
        }
    }

    // MARK: - Memorials

    private static func memorialMilestones(
        _ memorials: [ReminderEvent],
        start: Date,
        calendar: Calendar
    ) -> [UpcomingMilestone] {
        let engine = LunarAstronomicalEngine.shared
        let gio = memorials.filter { $0.category == .deathAnniversary || $0.category == .ancestral }
        return gio.map { memorial in
            let occurrence = memorial.nextOccurrence(after: start, calendar: calendar)
            return UpcomingMilestone(
                kind: .memorial,
                title: memorial.title,
                lunarDate: engine.convertToLunar(from: SolarDate(from: occurrence, calendar: calendar)),
                daysUntil: days(from: start, to: occurrence, calendar: calendar)
            )
        }
    }

    private static func days(from start: Date, to date: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: date)).day ?? 0
    }
}
