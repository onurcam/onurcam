import Foundation

/// The state of a single day on the rota.
enum DayCoverage: Equatable {
    /// Not inside any care period — no coverage needed.
    case notNeeded
    /// Inside a care period with at least one confirmed offer. Carries the helper uids.
    case covered([String])
    /// Inside a care period, only unconfirmed offers exist. Carries the helper uids.
    case tentative([String])
    /// Inside a care period with no offer at all — the gap the owner must see.
    case uncovered
}

/// Pure date math for the rota. Days are compared at day granularity in the
/// user's current calendar; period and offer ranges are inclusive of both ends.
enum CoverageCalculator {

    static func coverage(
        on day: Date,
        periods: [CarePeriod],
        offers: [CareOffer],
        calendar: Calendar = .current
    ) -> DayCoverage {
        let needed = periods.contains { contains(day, start: $0.startDate, end: $0.endDate, calendar: calendar) }
        guard needed else { return .notNeeded }

        let overlapping = offers.filter { contains(day, start: $0.startDate, end: $0.endDate, calendar: calendar) }
        let confirmed = overlapping.filter { $0.status == .confirmed }
        if !confirmed.isEmpty {
            return .covered(confirmed.map(\.helperUid))
        }
        let pending = overlapping.filter { $0.status == .offered }
        if !pending.isEmpty {
            return .tentative(pending.map(\.helperUid))
        }
        return .uncovered
    }

    /// All days (start of day) that sit inside a care period but have no
    /// confirmed offer, from `from` onwards, ordered ascending.
    static func uncoveredDays(
        periods: [CarePeriod],
        offers: [CareOffer],
        from: Date = .now,
        calendar: Calendar = .current
    ) -> [Date] {
        let fromDay = calendar.startOfDay(for: from)
        var days: [Date] = []
        for period in periods {
            var day = max(calendar.startOfDay(for: period.startDate), fromDay)
            let end = calendar.startOfDay(for: period.endDate)
            while day <= end {
                let state = coverage(on: day, periods: [period], offers: offers, calendar: calendar)
                if state == .uncovered || isTentative(state) {
                    if !days.contains(day) { days.append(day) }
                }
                guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
                day = next
            }
        }
        return days.sorted()
    }

    /// The next contiguous run of days needing cover, for the home card.
    static func nextGap(
        periods: [CarePeriod],
        offers: [CareOffer],
        from: Date = .now,
        calendar: Calendar = .current
    ) -> ClosedRange<Date>? {
        let days = uncoveredDays(periods: periods, offers: offers, from: from, calendar: calendar)
        guard let first = days.first else { return nil }
        var last = first
        for day in days.dropFirst() {
            guard let next = calendar.date(byAdding: .day, value: 1, to: last), calendar.isDate(day, inSameDayAs: next) else { break }
            last = day
        }
        return first...last
    }

    private static func isTentative(_ state: DayCoverage) -> Bool {
        if case .tentative = state { return true }
        return false
    }

    private static func contains(_ day: Date, start: Date, end: Date, calendar: Calendar) -> Bool {
        let d = calendar.startOfDay(for: day)
        return d >= calendar.startOfDay(for: start) && d <= calendar.startOfDay(for: end)
    }
}
