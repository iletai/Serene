import SwiftUI
import Observation
import VNCalendarDomain
import VNCalendarKit
import VNCalendarLunar

@Observable
@MainActor
final class CalendarMainViewModel {
    let adapterViewModel: VNCalendarAdapterViewModel
    var todayDetails: DayCalendarDetails?
    /// Tết / holiday / giỗ countdowns shown under the bloc card.
    var milestones: [UpcomingMilestone] = []
    /// "Ngày này năm xưa" entries matching today's solar date.
    var todayOnEvents: [OnEvent] = []

    private let getMonthCalendarUseCase: GetMonthCalendarUseCase
    private let reminderRepository: ReminderRepositoryProtocol
    private let holidayRepository: HolidayRepositoryProtocol
    private let onEventRepository: OnEventRepositoryProtocol
    private let evaluateFeatureGateUseCase: EvaluateFeatureGateUseCase
    private var calendar: Calendar

    init(
        adapterViewModel: VNCalendarAdapterViewModel = VNCalendarAdapterViewModel(),
        getMonthCalendarUseCase: GetMonthCalendarUseCase,
        reminderRepository: ReminderRepositoryProtocol,
        holidayRepository: HolidayRepositoryProtocol,
        onEventRepository: OnEventRepositoryProtocol,
        evaluateFeatureGateUseCase: EvaluateFeatureGateUseCase,
        calendar: Calendar = {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = VNTime.vietnam
            return cal
        }()
    ) {
        self.adapterViewModel = adapterViewModel
        self.getMonthCalendarUseCase = getMonthCalendarUseCase
        self.reminderRepository = reminderRepository
        self.holidayRepository = holidayRepository
        self.onEventRepository = onEventRepository
        self.evaluateFeatureGateUseCase = evaluateFeatureGateUseCase
        self.calendar = calendar
    }

    func loadData() async {
        let now = Date()
        let solar = SolarDate(from: now)
        todayDetails = try? await getMonthCalendarUseCase.execute(solarDate: solar)

        let holidays = (try? await holidayRepository.getHolidays()) ?? []
        if let reminders = try? await reminderRepository.fetchAllReminders() {
            apply(reminders, holidays: holidays)
        }
        await loadOnEvents(solar: solar)
    }

    /// Long-running: keeps the grid in sync after sheet-driven saves. Ends when the calling task is cancelled.
    func observeReminders() async {
        for await reminders in reminderRepository.observeReminders() {
            let holidays = (try? await holidayRepository.getHolidays()) ?? []
            apply(reminders, holidays: holidays)
        }
    }

    private func apply(_ reminders: [ReminderEvent], holidays: [Holiday]) {
        adapterViewModel.updateReminders(reminders)
        milestones = UpcomingMilestoneBuilder.upcoming(
            holidays: holidays,
            memorials: reminders,
            today: Date(),
            calendar: calendar,
            tetTitle: String(localized: "today.countdown_tet_title")
        )
    }

    private func loadOnEvents(solar: SolarDate) async {
        guard let events = try? await onEventRepository.fetchOnEvents() else { return }
        todayOnEvents = events.onDate(day: solar.day, month: solar.month)
    }

    func createReminderGate() async -> CreateReminderGate {
        do {
            return try await evaluateFeatureGateUseCase.canAddReminder() ? .allowed : .requiresPro
        } catch {
            return .requiresPro
        }
    }
}
