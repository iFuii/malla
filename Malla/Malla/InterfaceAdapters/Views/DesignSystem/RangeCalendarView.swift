//
//  RangeCalendarView.swift
//  Malla
//
//  Created by Felipe Colares Cardoso on 03/12/26.
//
//  Calendário de seleção de intervalo (início e fim).
//

import SwiftUI

/// Interactive monthly calendar allowing users to select a trip start and end date range.
struct RangeCalendarView: View {

    @Binding var start: Date?
    @Binding var end: Date?
    @State private var month: Date
    private let cal = Calendar.current

    /// Creates a date-range calendar bound to optional start and end dates.
    ///
    /// - Parameters:
    ///   - start: Binding to the selected trip start date.
    ///   - end: Binding to the selected trip end date.
    init(start: Binding<Date?>, end: Binding<Date?>) {
        _start = start
        _end = end
        _month = State(initialValue: Self.startOfMonth(start.wrappedValue ?? Date()))
    }

    private static func startOfMonth(_ date: Date) -> Date {
        let calendar = Calendar.current
        return calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
    }

    private var weekdays: [String] {
        let symbols = cal.shortStandaloneWeekdaySymbols
        let shift = cal.firstWeekday - 1
        return (Array(symbols[shift...]) + Array(symbols[..<shift])).map { $0.uppercased() }
    }

    private var days: [Date?] {
        guard let range = cal.range(of: .day, in: .month, for: month) else { return [] }
        let lead = (cal.component(.weekday, from: month) - cal.firstWeekday + 7) % 7
        return Array(repeating: nil, count: lead)
            + range.compactMap { cal.date(byAdding: .day, value: $0 - 1, to: month) }
    }

    private static let monthTitleFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "LLLL yyyy"
        return formatter
    }()

    private var monthTitle: String {
        Self.monthTitleFormatter.string(from: month).capitalized
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text(monthTitle)
                    .font(.system(size: 16, weight: .semibold))

                Spacer()

                Button { shift(-1) } label: {
                    Image(systemName: "chevron.left").frame(width: 32, height: 32)
                }
                .accessibilityLabel("Mês anterior")

                Button { shift(1) } label: {
                    Image(systemName: "chevron.right").frame(width: 32, height: 32)
                }
                .accessibilityLabel("Próximo mês")
            }
            .foregroundStyle(.titleNormal)

            HStack(spacing: 0) {
                ForEach(weekdays, id: \.self) {
                    Text($0)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color.titleNormal.opacity(0.9))
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7),
                spacing: 4
            ) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, date in
                    if let date {
                        cell(date)
                    } else {
                        Color.clear.frame(height: 38)
                    }
                }
            }
        }
        .padding(MallaTheme.margin)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.card))
    }

    private func cell(_ date: Date) -> some View {
        let isEdge = isSame(date, start) || isSame(date, end)
        let isToday = cal.isDateInToday(date)

        return Button { select(date) } label: {
            ZStack {
                rangeBackground(date)

                if isEdge {
                    Circle().fill(MallaTheme.secondaryText)
                } else if isToday {
                    Circle().fill(MallaTheme.tertiary.opacity(0.6))
                }

                Text("\(cal.component(.day, from: date))")
                    .font(.system(size: 16, weight: isEdge ? .semibold : .regular))
                    .foregroundStyle(isEdge ? Color.white : MallaTheme.tertiaryText)
            }
            .frame(height: 38)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func rangeBackground(_ date: Date) -> some View {
        if let s = start, let e = end, s != e, date >= s, date <= e {
            HStack(spacing: 0) {
                MallaTheme.tertiary.opacity(isSame(date, s) ? 0 : 1)
                MallaTheme.tertiary.opacity(isSame(date, e) ? 0 : 1)
            }
            .frame(height: 34)
        }
    }

    private func isSame(_ a: Date, _ b: Date?) -> Bool {
        guard let b else { return false }
        return cal.isDate(a, inSameDayAs: b)
    }

    private func select(_ date: Date) {
        let day = cal.startOfDay(for: date)

        if let s = start, end == nil {
            if day < s { start = day } else { end = day }
        } else {
            start = day
            end = nil
        }
    }

    private func shift(_ value: Int) {
        month = cal.date(byAdding: .month, value: value, to: month) ?? month
    }
}
