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
    @State private var isMonthYearPickerPresented = false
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
        let leading: [Date?] = Array(repeating: nil, count: lead)
        let monthDays: [Date?] = range.compactMap { cal.date(byAdding: .day, value: $0 - 1, to: month) }
        return leading + monthDays
    }

    private static let monthTitleFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "LLLL yyyy"
        return formatter
    }()

    private var monthTitle: String {
        Self.monthTitleFormatter.string(from: month).capitalized
    }
    
    /// Returns the months available for navigation in the displayed year.
    ///
    /// Excludes months preceding the current month.
    private var availableMonths: [Date] {
        guard let yearStart = cal.dateInterval(of: .year, for: month)?.start,
                let months = cal.range(of: .month, in: .year, for: month) else { return [] }
        
        let currentMonth = Self.startOfMonth(Date())
        
        return months.compactMap { number in
            cal.date(byAdding: .month, value: number - 1, to: yearStart)
        }
        .filter { $0 >= currentMonth }
    }
    
    /// Returns the selectable range of years starting from the current year.
    ///
    /// Initially includes the next ten years and expands as the user
    /// navigates further into the future.
    private var availableYears: ClosedRange<Int> {
        let currentYear = cal.component(.year, from: Date())
        let displayedYear = cal.component(.year, from: month)
        
        return currentYear...max(currentYear + 10, displayedYear + 1)
    }
    
    /// Provides two-way access to the year of the displayed month.
    ///
    /// Preserves the displayed month whenever possible and prevents
    /// navigation to months preceding the current month.
    private var yearBinding: Binding<Int> {
        Binding(
            get: {
                cal.component(.year, from: month)
        },
            set: { newYear in
                var components = cal.dateComponents([.year, .month], from: month)
                components.year = newYear
                
                guard let newDate = cal.date(from: components) else {
                    return
                }
                
                month = max(newDate, Self.startOfMonth(Date()))
            }
        )
    }

    /// Weekday labels use a lighter tone of the title color.
    private let weekdayColor: Color = MallaTheme.titleNormal.opacity(0.9)

    private let gridColumns: [GridItem] = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    // The body is split into small pieces so the compiler can type-check each one quickly.
    var body: some View {
        VStack(spacing: 10) {
            header
            
            if isMonthYearPickerPresented {
                HStack(spacing: 0) {
                    monthPicker
                        .frame(maxWidth: .infinity)

                    yearPicker
                        .frame(maxWidth: .infinity)
                }
            } else {
                weekdayRow
                daysGrid
            }
        }
        .padding(MallaTheme.margin)
        .background(RoundedRectangle(cornerRadius: MallaTheme.cardRadius).fill(MallaTheme.card))
    }

    private var header: some View {
        HStack {
            Button {
                toggleMonthYearPicker()
            } label: {
                HStack(spacing: 6) {
                    Text(monthTitle)
                    
                    Image(systemName: "chevron.right")
                        .rotationEffect(
                            .degrees(isMonthYearPickerPresented ? 90 : 0)
                        )
                }
                .font(.system(size: 16, weight: .semibold))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Seletor de mês e ano")
            .accessibilityValue(
                "\(monthTitle), \(isMonthYearPickerPresented ? "expandido" : "recolhido")"
            )
            .accessibilityHint(
                isMonthYearPickerPresented
                    ? "Exibe os dias do mês"
                    : "Permite selecionar outro mês e ano"
            )

            Spacer()

            Button { shift(-1) } label: {
                Image(systemName: "chevron.left").frame(width: 32, height: 32)
            }
            .disabled(isAtCurrentMonthOrBefore)
            .opacity(isAtCurrentMonthOrBefore ? 0.3 : 1)
            .accessibilityLabel("Mês anterior")

            Button { shift(1) } label: {
                Image(systemName: "chevron.right").frame(width: 32, height: 32)
            }
            .accessibilityLabel("Próximo mês")
        }
        .foregroundStyle(MallaTheme.titleNormal)
    }
    
    private var monthPicker: some View {
        Picker("Mês", selection: $month) {
            ForEach(availableMonths, id: \.self) { date in
                Text(date.formatted(.dateTime.month(.wide)).capitalized)
                    .tag(date)
            }
        }
        .pickerStyle(.wheel)
        .labelsHidden()
    }

    private var yearPicker: some View {
        Picker("Ano", selection: yearBinding) {
            ForEach(availableYears, id: \.self) { year in
                Text(String(year))
                    .tag(year)
            }
        }
        .pickerStyle(.wheel)
        .labelsHidden()
    }
    
    private var weekdayRow: some View {
        HStack(spacing: 0) {
            ForEach(weekdays, id: \.self) { symbol in
                weekdayLabel(symbol)
            }
        }
    }

    private func weekdayLabel(_ symbol: String) -> some View {
        Text(symbol)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(weekdayColor)
            .frame(maxWidth: .infinity)
    }

    private var daysGrid: some View {
        LazyVGrid(columns: gridColumns, spacing: 4) {
            ForEach(Array(days.enumerated()), id: \.offset) { entry in
                dayCell(entry.element)
            }
        }
    }

    @ViewBuilder
    private func dayCell(_ date: Date?) -> some View {
        if let date {
            cell(date)
        } else {
            Color.clear.frame(height: 38)
        }
    }

    private func cell(_ date: Date) -> some View {
        let isEdge = isSame(date, start) || isSame(date, end)
        let isToday = cal.isDateInToday(date)
        let dayNumber = cal.component(.day, from: date)
        let past = isPast(date)
        let textColor: Color = isEdge ? Color.white : MallaTheme.tertiaryText

        return Button { select(date) } label: {
            ZStack {
                rangeBackground(date)

                if isEdge {
                    Circle().fill(MallaTheme.secondaryText)
                } else if isToday {
                    Circle().fill(MallaTheme.tertiary.opacity(0.6))
                }

                Text("\(dayNumber)")
                    .font(.system(size: 16, weight: isEdge ? .semibold : .regular))
                    .foregroundStyle(textColor)
            }
            .frame(height: 38)
            .opacity(past && !isEdge ? 0.3 : 1)
        }
        .buttonStyle(.plain)
        .disabled(past)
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
        guard !isPast(date) else { return }
        let day = cal.startOfDay(for: date)

        if let s = start, end == nil {
            if day < s { start = day } else { end = day }
        } else {
            start = day
            end = nil
        }
    }

    /// Whether the day is before today. Past days cannot be picked; today and later can.
    private func isPast(_ date: Date) -> Bool {
        cal.startOfDay(for: date) < cal.startOfDay(for: Date())
    }

    /// Whether the previous-month button should be disabled (no navigating before the current month).
    private var isAtCurrentMonthOrBefore: Bool {
        month <= Self.startOfMonth(Date())
    }
    
    /// Toggles between the calendar grid and the month and year pickers.
    ///
    /// When editing a past trip, adjusts the displayed month to a valid
    /// picker selection without modifying the selected travel dates.
    private func toggleMonthYearPicker() {
        withAnimation {
            if !isMonthYearPickerPresented {
                month = max(month, Self.startOfMonth(Date()))
            }
            isMonthYearPickerPresented.toggle()
        }
    }

    private func shift(_ value: Int) {
        month = cal.date(byAdding: .month, value: value, to: month) ?? month
    }
}
