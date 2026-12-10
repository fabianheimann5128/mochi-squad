import Charts
import SwiftUI

/// Where the money goes: a period's spending by category, its course month by month, the payees it goes to, what is
/// left over over time and on which days it is spent, with a few plain sentences about what changed.
struct FinanceAnalysis: View {
    @ObservedObject var store: FinanceStore
    let select: (UUID) -> Void
    @State private var span = Span.six
    @State private var focus: FinanceCategory?

    enum Span: Int, CaseIterable, Identifiable {
        case three = 3, six = 6, twelve = 12
        var id: Int { rawValue }
        var title: String { t("\(rawValue) months", "\(rawValue) Monate") }
    }

    /// One period's numbers, worked out once per drawing.
    struct Numbers {
        var expenses: [FinanceEntry]
        var income: Cents
        var spent: Cents
        var months: [FinanceMonth]
        var byCategory: [(category: FinanceCategory, amount: Cents)]
        var before: [FinanceCategory: Cents]
        var spentBefore: Cents
        var payees: [(name: String, amount: Cents, count: Int)]
        var monthly: [(month: Date, category: String, amount: Cents)]
        var weekdays: [(day: Int, amount: Cents)]
        /// Bookings in another currency, left out of every figure here.
        var notCounted: [String: Int]

        @MainActor init(store: FinanceStore, months count: Int, now: Date = Date()) {
            let calendar = Calendar.current
            let end = calendar.dateInterval(of: .month, for: now)?.end ?? now
            let start = calendar.date(byAdding: .month, value: -count, to: end) ?? now
            let earlier = calendar.date(byAdding: .month, value: -count, to: start) ?? start
            let real = store.entries.filter { store.counted($0) }
            notCounted = store.notCounted(from: start, to: end)
            expenses = real.filter { $0.kind == .expense && $0.date >= start && $0.date < end }
            income = real.filter { $0.kind == .income && $0.date >= start && $0.date < end }.map(\.amount).reduce(0, +)
            spent = expenses.map(\.amount).reduce(0, +)
            months = store.months(count, until: now)
            var sums = [FinanceCategory: Cents]()
            for e in expenses { sums[e.category, default: 0] += e.amount }
            byCategory = sums.map { ($0.key, $0.value) }.sorted { $0.1 > $1.1 }
            var old = [FinanceCategory: Cents]()
            let previous = real.filter { $0.kind == .expense && $0.date >= earlier && $0.date < start }
            for e in previous { old[e.category, default: 0] += e.amount }
            before = old
            spentBefore = previous.map(\.amount).reduce(0, +)
            var people = [String: (Cents, Int)]()
            for e in expenses { let key = e.title; people[key] = ((people[key]?.0 ?? 0) + e.amount, (people[key]?.1 ?? 0) + 1) }
            payees = people.map { ($0.key, $0.value.0, $0.value.1) }.sorted { $0.1 > $1.1 }
            // The five largest categories by month, the rest together.
            let top = Set(byCategory.prefix(5).map(\.category))
            var grid = [Date: [String: Cents]]()
            for e in expenses {
                let month = calendar.dateInterval(of: .month, for: e.date)?.start ?? e.date
                let name = top.contains(e.category) ? e.category.title : t("Everything else", "Alles andere")
                grid[month, default: [:]][name, default: 0] += e.amount
            }
            monthly = grid.flatMap { month, values in values.map { (month, $0.key, $0.value) } }.sorted { $0.0 < $1.0 }
            var days = [Int: Cents]()
            for e in expenses { days[(calendar.component(.weekday, from: e.date) + 5) % 7, default: 0] += e.amount }
            weekdays = (0..<7).map { ($0, days[$0] ?? 0) }
        }
    }

    var body: some View {
        let numbers = Numbers(store: store, months: span.rawValue)
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                HStack {
                    Text(t("Where your money goes", "Wohin dein Geld fließt")).font(.system(size: 22, weight: .semibold)).tracking(-0.3)
                    Spacer()
                    Picker("", selection: $span) { ForEach(Span.allCases) { Text($0.title).tag($0) } }
                        .pickerStyle(.segmented).labelsHidden().fixedSize()
                }
                figures(numbers)
                if let hint = FinanceStore.notCountedHint(numbers.notCounted) {
                    Label(hint, systemImage: "info.circle").font(.system(size: 12)).foregroundStyle(Desk.faint).padding(.top, -22)
                }
                if numbers.expenses.isEmpty {
                    Text(t("No spending in this period yet.", "In diesem Zeitraum noch keine Ausgaben.")).font(.system(size: 13)).foregroundStyle(Desk.faint)
                        .frame(maxWidth: .infinity).padding(.vertical, 60)
                } else {
                    insights(numbers)
                    HStack(alignment: .top, spacing: 44) {
                        donut(numbers).frame(width: 300)
                        categoryTable(numbers).frame(maxWidth: .infinity)
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        title(t("Month by month", "Monat für Monat"), t("the five largest categories", "die fünf größten Kategorien"))
                        stacked(numbers)
                    }
                    HStack(alignment: .top, spacing: 44) {
                        VStack(alignment: .leading, spacing: 14) {
                            title(t("Top payees", "Wo das meiste hingeht"), t("by amount", "nach Betrag"))
                            payees(numbers)
                        }
                        .frame(maxWidth: .infinity)
                        VStack(alignment: .leading, spacing: 30) {
                            VStack(alignment: .leading, spacing: 14) {
                                title(t("Left over", "Übrig geblieben"), t("per month", "pro Monat"))
                                leftOver(numbers)
                            }
                            VStack(alignment: .leading, spacing: 14) {
                                title(t("By weekday", "Nach Wochentag"), "")
                                weekdays(numbers)
                            }
                        }
                        .frame(width: 400)
                    }
                }
            }
            .padding(.horizontal, 36).padding(.vertical, 26)
            .frame(maxWidth: 1240).frame(maxWidth: .infinity)
        }
    }

    private func title(_ text: String, _ note: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(text).font(.system(size: 13, weight: .semibold))
            Spacer()
            Text(note).font(.system(size: 12)).foregroundStyle(Desk.faint)
        }
    }

    // MARK: Figures and sentences

    private func figures(_ n: Numbers) -> some View {
        let months = max(1, span.rawValue)
        let rate = n.income > 0 ? Double(n.income - n.spent) / Double(n.income) : 0
        let subscriptions = store.subscriptionsPerMonth * months
        let items: [(String, String, String)] = [
            (t("Spent per month", "Ausgaben pro Monat"), Money.text(n.spent / months, whole: true), t("on average", "im Schnitt")),
            (t("Saving rate", "Sparquote"), n.income > 0 ? rate.formatted(.percent.precision(.fractionLength(0))) : "–", t("of income kept", "der Einnahmen behalten")),
            (t("Largest category", "Größte Kategorie"), n.byCategory.first?.category.title ?? "–",
             n.byCategory.first.map { (Double($0.amount) / Double(max(1, n.spent))).formatted(.percent.precision(.fractionLength(0))) + t(" of spending", " der Ausgaben") } ?? ""),
            (t("Fixed costs", "Fixkosten"), n.spent > 0 ? min(1, Double(subscriptions) / Double(n.spent)).formatted(.percent.precision(.fractionLength(0))) : "–", t("of spending is fixed", "der Ausgaben sind feste Kosten")),
        ]
        return HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.0).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.faint)
                    Text(item.1).font(.system(size: 26, weight: .semibold).monospacedDigit()).tracking(-0.5).lineLimit(1).minimumScaleFactor(0.6)
                    Text(item.2).font(.system(size: 12)).foregroundStyle(Desk.dim).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, index == 0 ? 0 : 24)
                if index < items.count - 1 { Rectangle().fill(Desk.edge).frame(width: 1, height: 58) }
            }
        }
        .padding(.vertical, 18)
        .overlay(alignment: .top) { Rectangle().fill(Desk.edge).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(Desk.edge).frame(height: 1) }
    }

    /// Up to three plain sentences: the biggest change, the largest single payment, the payee paid most often.
    private func insights(_ n: Numbers) -> some View {
        var lines = [(String, String, Color)]()
        if n.spentBefore > 0, abs(Double(n.spent - n.spentBefore) / Double(n.spentBefore)) >= 0.01 {
            let change = Double(n.spent - n.spentBefore) / Double(n.spentBefore)
            lines.append((change > 0 ? "arrow.up.right" : "arrow.down.right",
                          t("You spent \(abs(change).formatted(.percent.precision(.fractionLength(0)))) \(change > 0 ? "more" : "less") than in the \(span.rawValue) months before.",
                            "Du hast \(abs(change).formatted(.percent.precision(.fractionLength(0)))) \(change > 0 ? "mehr" : "weniger") ausgegeben als in den \(span.rawValue) Monaten davor."),
                          change > 0.05 ? Desk.warning : Desk.success))
        }
        let moved = n.byCategory.compactMap { row -> (FinanceCategory, Double, Cents)? in
            guard let old = n.before[row.category], old > 5_000 else { return nil }
            return (row.category, Double(row.amount - old) / Double(old), row.amount - old)
        }.max { abs($0.2) < abs($1.2) }
        if let moved, abs(moved.1) >= 0.15 {
            lines.append((moved.1 > 0 ? "chart.line.uptrend.xyaxis" : "chart.line.downtrend.xyaxis",
                          t("\(moved.0.title): \(moved.1 > 0 ? "+" : "−")\(abs(moved.1).formatted(.percent.precision(.fractionLength(0)))) (\(Money.text(abs(moved.2), whole: true))) compared with before.",
                            "\(moved.0.title): \(moved.1 > 0 ? "+" : "−")\(abs(moved.1).formatted(.percent.precision(.fractionLength(0)))) (\(Money.text(abs(moved.2), whole: true))) im Vergleich zu vorher."),
                          moved.1 > 0 ? Desk.warning : Desk.success))
        }
        if let biggest = n.expenses.max(by: { $0.amount < $1.amount }) {
            lines.append(("star", t("Largest single payment: \(biggest.title), \(Money.text(biggest.amount)) on \(biggest.date.formatted(.dateTime.day().month(.wide))).",
                                    "Größte Einzelausgabe: \(biggest.title), \(Money.text(biggest.amount)) am \(biggest.date.formatted(.dateTime.day().month(.wide)))."), Desk.accent))
        }
        if let often = n.payees.max(by: { $0.count < $1.count }), often.count >= 4 {
            lines.append(("repeat", t("Most often: \(often.name), \(often.count) times, \(Money.text(often.amount, whole: true)) together.",
                                      "Am häufigsten: \(often.name), \(often.count)-mal, zusammen \(Money.text(often.amount, whole: true))."), Desk.accent))
        }
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(lines.prefix(4).enumerated()), id: \.offset) { index, line in
                HStack(spacing: 12) {
                    Image(systemName: line.0).font(.system(size: 12, weight: .semibold)).foregroundStyle(line.2)
                        .frame(width: 26, height: 26).background(line.2.opacity(0.12), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    Text(line.1).font(.system(size: 13)).foregroundStyle(Desk.text.opacity(0.9))
                    Spacer()
                }
                .padding(.vertical, 9)
                if index < min(lines.count, 4) - 1 { Rectangle().fill(Desk.rule).frame(height: 1).padding(.leading, 38) }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 6)
        .background(Desk.selected, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Desk.edge) }
    }

    // MARK: Charts

    private func donut(_ n: Numbers) -> some View {
        let rows = Array(n.byCategory.prefix(8))
        let shown = focus.flatMap { f in n.byCategory.first { $0.category == f } }
        return Chart(rows, id: \.category) { row in
            SectorMark(angle: .value("Amount", row.amount), innerRadius: .ratio(0.68), angularInset: 1.5)
                .cornerRadius(3)
                .foregroundStyle(row.category.color)
                .opacity(focus == nil || focus == row.category ? 1 : 0.3)
        }
        .chartLegend(.hidden)
        .frame(width: 280, height: 280)
        .overlay {
            VStack(spacing: 4) {
                Text(shown?.category.title ?? t("Spent", "Ausgegeben")).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.faint)
                Text(Money.text(shown?.amount ?? n.spent, whole: true)).font(.system(size: 24, weight: .semibold).monospacedDigit()).tracking(-0.4)
                Text(span.title).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
            }
            .animation(.easeOut(duration: 0.15), value: focus)
        }
    }

    private func categoryTable(_ n: Numbers) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(t("Category", "Kategorie")).frame(maxWidth: .infinity, alignment: .leading)
                Text(t("Share", "Anteil")).frame(width: 140, alignment: .leading)
                Text(t("Amount", "Betrag")).frame(width: 96, alignment: .trailing)
                Text(t("Change", "Änderung")).frame(width: 80, alignment: .trailing)
            }
            .font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.faint).padding(.horizontal, 10).padding(.bottom, 8)
            Rectangle().fill(Desk.rule).frame(height: 1)
            ForEach(n.byCategory.prefix(9), id: \.category) { row in
                let share = Double(row.amount) / Double(max(1, n.spent))
                let old = n.before[row.category] ?? 0
                HStack(spacing: 10) {
                    HStack(spacing: 9) {
                        RoundedRectangle(cornerRadius: 2.5).fill(row.category.color).frame(width: 9, height: 9)
                        Text(row.category.title).font(.system(size: 13)).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Desk.hover)
                            Capsule().fill(row.category.color.opacity(0.85)).frame(width: max(3, geo.size.width * share))
                        }
                    }
                    .frame(width: 100, height: 6)
                    Text(share.formatted(.percent.precision(.fractionLength(0)))).font(.system(size: 11.5).monospacedDigit()).foregroundStyle(Desk.faint).frame(width: 30, alignment: .trailing)
                    Text(Money.text(row.amount, whole: true)).font(.system(size: 13, weight: .semibold).monospacedDigit()).frame(width: 96, alignment: .trailing)
                    Group {
                        if old > 0 {
                            let change = Double(row.amount - old) / Double(old)
                            Text((change >= 0 ? "+" : "−") + abs(change).formatted(.percent.precision(.fractionLength(0))))
                                .foregroundStyle(change > 0.1 ? Desk.warning : change < -0.1 ? Desk.success : Desk.faint)
                        } else {
                            Text(t("new", "neu")).foregroundStyle(Desk.faint)
                        }
                    }
                    .font(.system(size: 12, weight: .medium).monospacedDigit()).frame(width: 80, alignment: .trailing)
                }
                .padding(.horizontal, 10).frame(height: 36)
                .background(focus == row.category ? Desk.hover : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(Rectangle())
                .onHover { inside in withAnimation(.easeOut(duration: 0.12)) { focus = inside ? row.category : (focus == row.category ? nil : focus) } }
                Rectangle().fill(Desk.rule).frame(height: 1)
            }
        }
    }

    private func stacked(_ n: Numbers) -> some View {
        let order = n.byCategory.prefix(5).map(\.category.title) + [t("Everything else", "Alles andere")]
        let colors = n.byCategory.prefix(5).map(\.category.color) + [Desk.text.opacity(0.22)]
        return Chart(Array(n.monthly.enumerated()), id: \.offset) { _, point in
            BarMark(x: .value("Month", point.month, unit: .month), y: .value("Amount", Double(point.amount) / 100), width: .ratio(0.62))
                .foregroundStyle(by: .value("Category", point.category))
        }
        .chartForegroundStyleScale(domain: order, range: colors)
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) { _ in AxisValueLabel(format: .dateTime.month(.abbreviated)).foregroundStyle(Desk.faint) }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(Desk.rule)
                AxisValueLabel { if let amount = value.as(Double.self) { Text(Money.text(Cents(amount * 100), whole: true)).font(.system(size: 10)).foregroundStyle(Desk.faint) } }
            }
        }
        .chartLegend(position: .top, alignment: .leading, spacing: 12)
        .frame(height: 250)
    }

    private func payees(_ n: Numbers) -> some View {
        let rows = Array(n.payees.prefix(10))
        let top = max(1, rows.first?.amount ?? 1)
        return VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                Button {
                    if let entry = n.expenses.filter({ $0.title == row.name }).max(by: { $0.date < $1.date }) { select(entry.id) }
                } label: {
                    HStack(spacing: 12) {
                        Text(row.name).font(.system(size: 13, weight: .medium)).lineLimit(1).frame(width: 150, alignment: .leading)
                        GeometryReader { geo in
                            Capsule().fill(Desk.accent.opacity(0.75)).frame(width: max(4, geo.size.width * CGFloat(row.amount) / CGFloat(top)), height: 8)
                                .frame(maxHeight: .infinity, alignment: .center)
                        }
                        Text(t("\(row.count)×", "\(row.count)×")).font(.system(size: 11.5).monospacedDigit()).foregroundStyle(Desk.faint).frame(width: 32, alignment: .trailing)
                        Text(Money.text(row.amount, whole: true)).font(.system(size: 13, weight: .semibold).monospacedDigit()).frame(width: 84, alignment: .trailing)
                    }
                    .padding(.horizontal, 8).frame(height: 34).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func leftOver(_ n: Numbers) -> some View {
        Chart(Array(n.months.enumerated()), id: \.offset) { _, month in
            BarMark(x: .value("Month", month.start, unit: .month), y: .value("Left", Double(month.balance) / 100), width: .ratio(0.55))
                .foregroundStyle(month.balance >= 0 ? Desk.success.opacity(0.85) : Desk.danger.opacity(0.85))
                .cornerRadius(2)
            RuleMark(y: .value("Zero", 0)).foregroundStyle(Desk.edge)
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .month, count: span == .twelve ? 2 : 1)) { _ in AxisValueLabel(format: .dateTime.month(.narrow)).foregroundStyle(Desk.faint) }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine().foregroundStyle(Desk.rule)
                AxisValueLabel { if let amount = value.as(Double.self) { Text(Money.text(Cents(amount * 100), whole: true)).font(.system(size: 10)).foregroundStyle(Desk.faint) } }
            }
        }
        .frame(height: 150)
    }

    private func weekdays(_ n: Numbers) -> some View {
        let names = [t("Mon", "Mo"), t("Tue", "Di"), t("Wed", "Mi"), t("Thu", "Do"), t("Fri", "Fr"), t("Sat", "Sa"), t("Sun", "So")]
        let top = n.weekdays.map(\.amount).max() ?? 0
        return Chart(n.weekdays, id: \.day) { day in
            BarMark(x: .value("Day", names[day.day]), y: .value("Amount", Double(day.amount) / 100), width: .ratio(0.6))
                .foregroundStyle(day.amount == top && top > 0 ? Desk.accent : Desk.text.opacity(0.22))
                .cornerRadius(3)
        }
        .chartYAxis(.hidden)
        .chartXAxis { AxisMarks { _ in AxisValueLabel().foregroundStyle(Desk.faint) } }
        .frame(height: 110)
    }
}
