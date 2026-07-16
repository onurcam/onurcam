import SwiftUI

/// The rota: a month calendar where covered days reassure and gaps stand out.
struct ScheduleView: View {
    let periods: [CarePeriod]
    let offers: [CareOffer]

    @State private var displayedMonth: Date
    @State private var hasUserNavigated = false

    private let calendar = Calendar.current

    init(periods: [CarePeriod], offers: [CareOffer]) {
        self.periods = periods
        self.offers = offers
        let anchor = periods.first?.startDate ?? .now
        _displayedMonth = State(initialValue: Self.startOfMonth(anchor, calendar: .current))
    }

    var body: some View {
        VStack(spacing: 14) {
            monthHeader
            weekdayRow
            dayGrid
            legend
            gapSummary
        }
        .pawCard()
        .onChange(of: periods) { _, newPeriods in
            if !hasUserNavigated, let first = newPeriods.first {
                displayedMonth = Self.startOfMonth(first.startDate, calendar: calendar)
            }
        }
    }

    // MARK: - Header

    private var monthHeader: some View {
        HStack {
            Button {
                move(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Previous month")

            Spacer()
            Text(displayedMonth.formatted(.dateTime.month(.wide).year()))
                .font(.system(.headline, design: .rounded, weight: .bold))
            Spacer()

            Button {
                move(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Next month")
        }
    }

    private func move(by months: Int) {
        hasUserNavigated = true
        if let next = calendar.date(byAdding: .month, value: months, to: displayedMonth) {
            displayedMonth = next
        }
    }

    // MARK: - Grid

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    }

    private var weekdayRow: some View {
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(orderedWeekdaySymbols, id: \.self) { symbol in
                Text(symbol)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityHidden(true)
    }

    private var dayGrid: some View {
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(Array(monthCells.enumerated()), id: \.offset) { _, day in
                if let day {
                    DayCell(
                        day: day,
                        coverage: CoverageCalculator.coverage(on: day, periods: periods, offers: offers, calendar: calendar),
                        isToday: calendar.isDateInToday(day)
                    )
                } else {
                    Color.clear.frame(height: 40)
                }
            }
        }
    }

    private var monthCells: [Date?] {
        let start = Self.startOfMonth(displayedMonth, calendar: calendar)
        guard let range = calendar.range(of: .day, in: .month, for: start) else { return [] }
        let firstWeekday = calendar.component(.weekday, from: start)
        let leading = (firstWeekday - calendar.firstWeekday + 7) % 7
        var cells: [Date?] = Array(repeating: nil, count: leading)
        for offset in 0..<range.count {
            cells.append(calendar.date(byAdding: .day, value: offset, to: start))
        }
        return cells
    }

    private var orderedWeekdaySymbols: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let shift = calendar.firstWeekday - 1
        return Array(symbols[shift...]) + Array(symbols[..<shift])
    }

    private static func startOfMonth(_ date: Date, calendar: Calendar) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
    }

    // MARK: - Legend & summary

    private var legend: some View {
        HStack(spacing: 14) {
            legendDot(PawTheme.covered, "Covered")
            legendDot(PawTheme.tentative, "Offered")
            legendDot(PawTheme.uncovered, "Needs cover")
        }
        .font(.caption2)
        .frame(maxWidth: .infinity)
    }

    private func legendDot(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 9, height: 9)
            Text(label).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var gapSummary: some View {
        let gaps = CoverageCalculator.uncoveredDays(periods: periods, offers: offers, calendar: calendar)
        if periods.isEmpty {
            Text("No care periods yet.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        } else if gaps.isEmpty {
            Label("Every care day is covered", systemImage: "checkmark.seal.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(PawTheme.covered)
        } else {
            Label("\(gaps.count) day\(gaps.count == 1 ? "" : "s") still need\(gaps.count == 1 ? "s" : "") cover, next: \(gaps.first!.formatted(.dateTime.day().month()))",
                  systemImage: "exclamationmark.circle.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(PawTheme.uncovered)
        }
    }
}

/// One day on the rota.
private struct DayCell: View {
    let day: Date
    let coverage: DayCoverage
    let isToday: Bool

    var body: some View {
        Text(day.formatted(.dateTime.day()))
            .font(.callout.weight(fontWeight))
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(fill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                if isToday {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(PawTheme.accent, lineWidth: 1.5)
                }
            }
            .foregroundStyle(textColor)
            .accessibilityLabel("\(day.formatted(.dateTime.weekday(.wide).day().month(.wide))), \(coverageDescription)")

    }

    private var fill: Color {
        switch coverage {
        case .notNeeded: return .clear
        case .covered: return PawTheme.coveredFill
        case .tentative: return PawTheme.tentativeFill
        case .uncovered: return PawTheme.uncoveredFill
        }
    }

    private var textColor: Color {
        switch coverage {
        case .notNeeded: return .primary.opacity(0.55)
        case .covered: return PawTheme.covered
        case .tentative: return PawTheme.tentative
        case .uncovered: return PawTheme.uncovered
        }
    }

    private var fontWeight: Font.Weight {
        if case .notNeeded = coverage { return .regular }
        return .semibold
    }

    private var coverageDescription: String {
        switch coverage {
        case .notNeeded: return "no care needed"
        case .covered: return "covered"
        case .tentative: return "offer awaiting confirmation"
        case .uncovered: return "needs cover"
        }
    }
}

#Preview {
    ScrollView {
        ScheduleView(
            periods: [CarePeriod(id: "p", title: "Trip", startDate: .now, endDate: .now.addingTimeInterval(86400 * 18), createdAt: .now)],
            offers: [CareOffer(id: "o", helperUid: "h", periodId: "p", startDate: .now, endDate: .now.addingTimeInterval(86400 * 5), status: .confirmed, createdAt: .now)]
        )
        .padding()
    }
    .background(PawTheme.background)
}
