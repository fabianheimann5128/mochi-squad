import AppKit
import Charts
import SwiftUI
import UniformTypeIdentifiers

/// The page of the Mochi app "Finances": an overview of the month, every booking, the subscriptions, the receipts
/// and the bank. Receipts and statements can be dropped anywhere on the page.
struct FinanceView: View {
    let close: () -> Void
    /// Opens Mochi's chat with a sentence in the message field.
    var ask: (String) -> Void = { _ in }

    enum Tab: String, CaseIterable, Identifiable {
        case overview, analysis, entries, subscriptions, receipts, bank
        var id: String { rawValue }
        var title: String {
            switch self {
            case .overview: return t("Overview", "Übersicht")
            case .analysis: return t("Analysis", "Auswertung")
            case .entries: return t("Bookings", "Buchungen")
            case .subscriptions: return t("Subscriptions", "Abos")
            case .receipts: return t("Receipts", "Belege")
            case .bank: return t("Bank", "Bank")
            }
        }
        var symbol: String {
            switch self {
            case .overview: return "square.grid.2x2"
            case .analysis: return "chart.pie"
            case .entries: return "list.bullet"
            case .subscriptions: return "arrow.triangle.2.circlepath"
            case .receipts: return "doc.text"
            case .bank: return "building.columns"
            }
        }
    }

    @ObservedObject private var store = FinanceStore.shared
    @ObservedObject private var bank = BankConnection.shared
    @EnvironmentObject private var settings: SettingsStore
    @State private var tab = Tab.overview
    @State private var selected: UUID?
    @State private var selectedSubscription: UUID?
    @State private var query = ""
    @State private var month = Date()
    @State private var dropping = false
    @State private var notice: String?

    private var mochi: String { settings.value.coordinatorName }
    private var detail: FinanceEntry? { selected.flatMap { id in store.entries.first { $0.id == id } } }
    private var subscription: FinanceSubscription? { selectedSubscription.flatMap { id in store.subscriptions.first { $0.id == id } } }

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(symbol: MochiAppListing.finance.symbol, title: MochiAppListing.finance.name.text, close: close,
                       closeHelp: t("Close the app", "App schließen")) {
                tabs.padding(.leading, 14)
            } trailing: {
                if tab == .entries { PageSearchField(prompt: t("Search bookings", "Buchungen suchen"), text: $query, width: 200) }
                Menu {
                    Button(t("Add receipts…", "Belege hinzufügen …")) { chooseReceipts() }
                    Button(t("Import a bank statement (CSV)…", "Kontoauszug importieren (CSV) …")) { chooseStatement() }
                    Divider()
                    Button(t("New booking", "Neue Buchung")) { newEntry() }
                    Button(t("New subscription", "Neues Abo")) { newSubscription() }
                } label: {
                    Label(t("Add", "Hinzufügen"), systemImage: "plus")
                }
                .menuStyle(.borderlessButton).fixedSize()
                .help(t("Add receipts, a statement or a booking", "Belege, einen Kontoauszug oder eine Buchung hinzufügen"))
            }
            Rectangle().fill(Desk.rule).frame(height: 1)
            HStack(spacing: 0) {
                Group {
                    switch tab {
                    case .overview:
                        if store.entries.isEmpty && store.subscriptions.isEmpty { empty }
                        else { FinanceOverview(store: store, bank: bank, month: $month, select: { selected = $0 }, open: { tab = $0 }) }
                    case .analysis: FinanceAnalysis(store: store, select: { selected = $0 })
                    case .entries: FinanceEntries(store: store, query: query, selected: $selected)
                    case .subscriptions: FinanceSubscriptions(store: store, selected: $selectedSubscription, add: newSubscription, mochi: mochi, ask: ask)
                    case .receipts: FinanceReceipts(store: store, mochi: mochi, select: { selected = $0 }, choose: chooseReceipts)
                    case .bank: FinanceBankPage(store: store, bank: bank, importCSV: chooseStatement, notice: { show($0) })
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if tab == .subscriptions, let subscription {
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    SubscriptionDetail(item: subscription, store: store, close: { withAnimation(.easeOut(duration: 0.18)) { selectedSubscription = nil } })
                        .id(subscription.id).frame(width: 380)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                } else if tab != .subscriptions, tab != .bank, let detail {
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    EntryDetail(item: detail, store: store, close: { withAnimation(.easeOut(duration: 0.18)) { selected = nil } })
                        .id(detail.id).frame(width: 380)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.2), value: selected)
            .animation(.easeOut(duration: 0.2), value: selectedSubscription)
        }
        .background(Desk.canvas)
        .onDrop(of: [.fileURL], isTargeted: $dropping) { providers in
            take(providers)
            return true
        }
        .overlay { if dropping { dropOverlay } }
        .overlay(alignment: .bottom) {
            if let notice {
                Text(notice).font(.system(size: 13, weight: .medium)).padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Desk.glass, in: Capsule()).overlay { Capsule().strokeBorder(Desk.glassStroke) }
                    .padding(.bottom, 24).transition(.move(edge: .bottom).combined(with: .opacity))
                    .task(id: notice) { try? await Task.sleep(for: .seconds(4)); withAnimation { self.notice = nil } }
            }
        }
        .task {
            let parts = (TestHook.open ?? "").split(separator: "/").map(String.init)
            if parts.count > 1, let wanted = Tab(rawValue: parts[1]) { tab = wanted }
            if parts.count > 2, let shown = JobApplicationStore.date(parts[2] + "-15") {
                month = shown
            } else if parts.count > 2 {
                if tab == .subscriptions { selectedSubscription = store.subscriptions.first { $0.name.localizedCaseInsensitiveContains(parts[2]) }?.id }
                else { selected = store.sorted.first { $0.title.localizedCaseInsensitiveContains(parts[2]) }?.id }
            }
            await store.readInbox()
            await store.scanWatchedFolder()
            await bank.sync(automatic: true)
        }
        .task {
            // While receipts are being read, look for Mochi's answers more often.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(store.reading.isEmpty ? 60 : 4))
                await store.readInbox()
            }
        }
    }

    private var tabs: some View {
        HStack(spacing: 4) {
            ForEach(Tab.allCases) { item in
                Button { withAnimation(.easeOut(duration: 0.18)) { tab = item } } label: {
                    HStack(spacing: 6) {
                        Image(systemName: item.symbol).font(.system(size: 11, weight: .semibold))
                        Text(item.title).font(.system(size: 13, weight: tab == item ? .semibold : .medium))
                        if item == .receipts, !store.toCheck.isEmpty {
                            Text("\(store.toCheck.count)").font(.system(size: 10.5, weight: .bold).monospacedDigit()).foregroundStyle(Desk.onDanger)
                                .padding(.horizontal, 5).frame(minWidth: 16, minHeight: 16).background(Desk.warning, in: Capsule())
                        }
                    }
                    .foregroundStyle(tab == item ? Desk.text : Desk.dim)
                    .padding(.horizontal, 12).frame(height: 30)
                    .background(tab == item ? Desk.pillSelected : .clear, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.press)
            }
        }
        .padding(3).background(Desk.hover, in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }
    }

    private var empty: some View {
        VStack(spacing: 16) {
            Image(systemName: "eurosign.circle").font(.system(size: 40, weight: .light)).foregroundStyle(Desk.accent)
            Text(t("Your money at a glance", "Dein Geld auf einen Blick")).font(.system(size: 22, weight: .semibold))
            Text(t("Connect your bank, import a statement or drop a few receipts here. \(mochi) reads them and files everything.",
                   "Verbinde deine Bank, importiere einen Kontoauszug oder zieh ein paar Belege hierher. \(mochi) liest sie und sortiert alles ein."))
                .font(.system(size: 14)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).frame(maxWidth: 440)
            HStack(spacing: 10) {
                Button(t("Connect bank", "Bank verbinden")) { tab = .bank }.buttonStyle(.primaryPill)
                Button(t("Add receipts", "Belege hinzufügen"), action: chooseReceipts).buttonStyle(.pill)
                Button(t("Import CSV", "CSV importieren"), action: chooseStatement).buttonStyle(.pill)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var dropOverlay: some View {
        ZStack {
            Desk.canvas.opacity(0.82)
            VStack(spacing: 12) {
                Image(systemName: "tray.and.arrow.down").font(.system(size: 34, weight: .light)).foregroundStyle(Desk.accent)
                Text(t("Drop receipts or a statement", "Belege oder Kontoauszug loslassen")).font(.system(size: 18, weight: .semibold))
                Text(t("PDFs and photos are read and filed, CSV files become bookings.", "PDFs und Fotos werden gelesen und abgelegt, CSV-Dateien werden zu Buchungen."))
                    .font(.system(size: 13)).foregroundStyle(Desk.dim)
            }
            .padding(40)
            .background(Desk.selected, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Desk.accent.opacity(0.7), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])) }
        }
        .allowsHitTesting(false)
        .transition(.opacity)
    }

    // MARK: Actions

    private func show(_ text: String) { withAnimation { notice = text } }

    private func take(_ providers: [NSItemProvider]) {
        Task {
            var urls = [URL]()
            for provider in providers {
                if let url = await withCheckedContinuation({ (done: CheckedContinuation<URL?, Never>) in
                    _ = provider.loadObject(ofClass: URL.self) { url, _ in done.resume(returning: url) }
                }) { urls.append(url) }
            }
            await add(urls)
        }
    }

    private func add(_ urls: [URL]) async {
        let statements = urls.filter { ["csv", "txt"].contains($0.pathExtension.lowercased()) }
        let receipts = urls.filter { ReceiptText.kinds.contains($0.pathExtension.lowercased()) }
        var parts = [String]()
        for file in statements {
            if let result = store.importStatement(file) {
                parts.append(t("\(result.new) bookings imported", "\(result.new) Buchungen übernommen") + (result.joined > 0 ? t(", \(result.joined) joined with receipts", ", \(result.joined) mit Belegen verbunden") : ""))
            } else {
                parts.append(t("“\(file.lastPathComponent)” could not be read", "„\(file.lastPathComponent)“ ließ sich nicht lesen"))
            }
        }
        if !receipts.isEmpty {
            let count = await store.add(receipts)
            if count > 0 {
                parts.append(store.settings.localOnly ? t("\(count) receipts read on this Mac", "\(count) Belege auf diesem Mac gelesen")
                                                      : t("\(mochi) reads \(count) receipts", "\(mochi) liest \(count) Belege"))
                if tab != .overview { tab = .receipts }
            } else {
                parts.append(t("These receipts are already here", "Diese Belege sind schon da"))
            }
        }
        if !parts.isEmpty { show(parts.joined(separator: " · ")) }
    }

    private func chooseReceipts() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf, .image]
        panel.allowsMultipleSelection = true
        panel.message = t("Choose invoices and receipts", "Rechnungen und Belege auswählen")
        if panel.runModal() == .OK { let urls = panel.urls; Task { await add(urls) } }
    }

    private func chooseStatement() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.commaSeparatedText, .plainText]
        panel.allowsMultipleSelection = true
        panel.message = t("Choose a statement export (CSV), for example from Revolut", "Kontoauszug als CSV auswählen, zum Beispiel aus Revolut")
        if panel.runModal() == .OK { let urls = panel.urls; Task { await add(urls) } }
    }

    private func newEntry() {
        var entry = FinanceEntry(title: t("New booking", "Neue Buchung"), amount: 0, date: Date())
        entry.via = t("Hand", "Hand")
        store.save(entry)
        if tab == .subscriptions || tab == .bank { tab = .entries }
        selected = entry.id
    }

    private func newSubscription() {
        let item = FinanceSubscription(name: t("New subscription", "Neues Abo"), amount: 0, next: Calendar.current.date(byAdding: .month, value: 1, to: Date()) ?? Date())
        store.save(item)
        tab = .subscriptions
        selectedSubscription = item.id
    }
}

// MARK: - Shared pieces

extension FinanceCategory {
    var color: Color { Color(red: tint.0, green: tint.1, blue: tint.2) }
}

/// A category's sign on its quiet tinted square.
private struct CategoryMark: View {
    let category: FinanceCategory
    var size: CGFloat = 30
    var body: some View {
        Image(systemName: category.symbol)
            .font(.system(size: size * 0.42, weight: .semibold)).foregroundStyle(category.color)
            .frame(width: size, height: size)
            .background(category.color.opacity(0.13), in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}

private struct FinanceRowHover: ButtonStyle {
    @State private var hovered = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(hovered || configuration.isPressed ? Desk.hover : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .onHover { hovered = $0 }
    }
}

private struct FinancePanel<Content: View>: View {
    var title: String? = nil
    var note: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                HStack(alignment: .firstTextBaseline) {
                    Text(title).font(.system(size: 14, weight: .semibold))
                    Spacer()
                    if let note { Text(note).font(.system(size: 12)).foregroundStyle(Desk.faint) }
                }
            }
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Desk.selected, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Desk.edge) }
    }
}

private func heading(_ title: String, _ note: String = "") -> some View {
    HStack(alignment: .firstTextBaseline) {
        Text(title).font(.system(size: 13, weight: .semibold))
        Spacer()
        Text(note).font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.faint)
    }
}

private extension Date {
    var dayMonth: String { formatted(.dateTime.day().month(.abbreviated)) }
    var dayMonthYear: String { formatted(.dateTime.day().month(.abbreviated).year()) }
    var monthYear: String { formatted(.dateTime.month(.wide).year()) }
}

/// "+1.250,00 €" in green, "−39,95 €" plain.
private struct AmountText: View {
    let entry: FinanceEntry
    var size: CGFloat = 13
    var body: some View {
        Text((entry.kind == .income ? "+" : "−") + Money.text(entry.amount, entry.currency))
            .font(.system(size: size, weight: .semibold).monospacedDigit())
            .foregroundStyle(entry.category == .transfer ? Desk.faint : entry.kind == .income ? Desk.success : Desk.text)
    }
}

/// A receipt's first page, loaded off the main thread.
private struct ReceiptThumb: View {
    let url: URL
    var width: CGFloat = 120
    @State private var image: NSImage?

    var body: some View {
        ZStack {
            Desk.card
            if let image {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: url.pathExtension.lowercased() == "pdf" ? "doc.richtext" : "photo").font(.system(size: width * 0.18, weight: .light)).foregroundStyle(Desk.faint)
            }
        }
        .frame(width: width, height: width * 1.3)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Desk.edge) }
        .task(id: url) {
            let target = url, side = width * 2
            image = await Task.detached(priority: .utility) { ReceiptText.thumbnail(target, size: side) }.value
        }
    }
}

// MARK: - Overview

private struct FinanceOverview: View {
    @ObservedObject var store: FinanceStore
    @ObservedObject var bank: BankConnection
    @Binding var month: Date
    let select: (UUID) -> Void
    let open: (FinanceView.Tab) -> Void

    var body: some View {
        let current = store.month(month)
        let notCounted = [FinanceStore.notCountedHint(store.notCounted(inMonth: month)),
                          FinanceStore.notCountedHint(store.subscriptionsNotCounted, subscriptions: true)].compactMap { $0 }
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                monthLine.padding(.bottom, 22)
                figures(current).padding(.bottom, notCounted.isEmpty ? 30 : 10)
                if !notCounted.isEmpty {
                    Label(notCounted.joined(separator: " · "), systemImage: "info.circle").font(.system(size: 12)).foregroundStyle(Desk.faint).padding(.bottom, 24)
                }
                HStack(alignment: .top, spacing: 40) {
                    VStack(alignment: .leading, spacing: 14) {
                        heading(t("In and out", "Rein und raus"), t("last 12 months", "letzte 12 Monate"))
                        chart
                    }
                    .frame(maxWidth: .infinity)
                    VStack(alignment: .leading, spacing: 14) {
                        heading(t("Spending by category", "Ausgaben nach Kategorie"), Money.text(current.expense, whole: true))
                        categories
                    }
                    .frame(width: 340)
                }
                .padding(.bottom, 34)
                HStack(alignment: .top, spacing: 40) {
                    VStack(alignment: .leading, spacing: 6) {
                        heading(t("Latest bookings", "Letzte Buchungen"), month.formatted(.dateTime.month(.wide)))
                        latest
                    }
                    .frame(maxWidth: .infinity)
                    VStack(alignment: .leading, spacing: 6) {
                        heading(t("Due next", "Als Nächstes fällig"), t("30 days", "30 Tage"))
                        upcoming
                    }
                    .frame(width: 340)
                }
                Text(t("An overview, not financial or tax advice. Check important numbers with your bank.",
                       "Ein Überblick, keine Finanz- oder Steuerberatung. Wichtige Zahlen prüfst du bei deiner Bank."))
                    .font(.system(size: 11.5)).foregroundStyle(Desk.faint).padding(.top, 30)
            }
            .padding(.horizontal, 36).padding(.vertical, 26)
            .frame(maxWidth: 1240).frame(maxWidth: .infinity)
        }
    }

    /// The month with arrows, and where the numbers come from (bank, receipts being read).
    private var monthLine: some View {
        let calendar = Calendar.current
        let isNow = calendar.isDate(month, equalTo: Date(), toGranularity: .month)
        return HStack(spacing: 12) {
            HStack(spacing: 2) {
                arrow("chevron.left") { month = calendar.date(byAdding: .month, value: -1, to: month) ?? month }
                Text(month.monthYear).font(.system(size: 20, weight: .semibold)).tracking(-0.3).frame(minWidth: 170)
                arrow("chevron.right") { month = calendar.date(byAdding: .month, value: 1, to: month) ?? month }.disabled(isNow).opacity(isNow ? 0.35 : 1)
            }
            if !isNow {
                Button(t("Today", "Heute")) { month = Date() }.buttonStyle(.plain).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.accent)
            }
            Spacer()
            if !store.reading.isEmpty {
                status(Desk.accent, store.reading.count == 1 ? t("1 receipt being read", "1 Beleg wird gelesen") : t("\(store.reading.count) receipts being read", "\(store.reading.count) Belege werden gelesen")) { open(.receipts) }
            }
            if !store.toCheck.isEmpty {
                status(Desk.warning, t("\(store.toCheck.count) to check", "\(store.toCheck.count) zu prüfen")) { open(.receipts) }
            }
            if bank.link.connected {
                status(bank.link.expiresSoon ? Desk.warning : Desk.success,
                       bank.link.names + (bank.link.lastSync.map { " · " + $0.formatted(.relative(presentation: .named)) } ?? "")) { open(.bank) }
            } else {
                status(Desk.faint, t("Connect bank", "Bank verbinden")) { open(.bank) }
            }
        }
    }

    private func arrow(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.dim).frame(width: 28, height: 28)
                .background(Desk.hover, in: Circle())
        }.buttonStyle(.press)
        .accessibilityLabel(symbol == "chevron.left" ? t("Previous month", "Vorheriger Monat") : t("Next month", "Nächster Monat"))
    }

    private func status(_ color: Color, _ text: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(text).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.dim)
            }
            .padding(.horizontal, 12).frame(height: 30)
            .background(Desk.selected, in: Capsule()).overlay { Capsule().strokeBorder(Desk.edge) }
        }
        .buttonStyle(.press)
    }

    private func figures(_ current: FinanceMonth) -> some View {
        let previous = store.month(Calendar.current.date(byAdding: .month, value: -1, to: month) ?? month)
        let change: (Cents, Cents) -> String = { now, before in
            guard before > 0 else { return t("no month before", "kein Vormonat") }
            let ratio = Double(now - before) / Double(before)
            return (ratio >= 0 ? "+" : "") + ratio.formatted(.percent.precision(.fractionLength(0))) + t(" vs. last month", " zum Vormonat")
        }
        let perMonth = store.subscriptionsPerMonth
        let items: [(String, String, String, Color)] = [
            (t("Income", "Einnahmen"), Money.text(current.income), change(current.income, previous.income), Desk.text),
            (t("Spending", "Ausgaben"), Money.text(current.expense), change(current.expense, previous.expense), Desk.text),
            (t("Left over", "Übrig"), Money.text(current.balance), current.income > 0 ? t("\(max(0, Int(Double(current.balance) / Double(current.income) * 100)))% of income kept", "\(max(0, Int(Double(current.balance) / Double(current.income) * 100))) % der Einnahmen behalten") : "–",
             current.balance >= 0 ? Desk.success : Desk.danger),
            (t("Subscriptions", "Abos & Fixkosten"), Money.text(perMonth), t("a month · \(Money.text(perMonth * 12, whole: true)) a year", "im Monat · \(Money.text(perMonth * 12, whole: true)) im Jahr"), Desk.text),
        ]
        return HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.0).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.faint)
                    Text(item.1).font(.system(size: 28, weight: .semibold).monospacedDigit()).tracking(-0.5).foregroundStyle(item.3)
                        .lineLimit(1).minimumScaleFactor(0.7).contentTransition(.numericText())
                    Text(item.2).font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.dim).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, index == 0 ? 0 : 24)
                if index < items.count - 1 { Rectangle().fill(Desk.edge).frame(width: 1, height: 62) }
            }
        }
        .padding(.vertical, 18)
        .overlay(alignment: .top) { Rectangle().fill(Desk.edge).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(Desk.edge).frame(height: 1) }
    }

    private var chart: some View {
        let months = store.months(12, until: Date())
        let points = months.flatMap { m in [(m.start, t("Income", "Einnahmen"), m.income), (m.start, t("Spending", "Ausgaben"), m.expense)] }
        let shown = Calendar.current.dateInterval(of: .month, for: month)?.start
        return Chart(Array(points.enumerated()), id: \.offset) { _, point in
            BarMark(x: .value("Month", point.0, unit: .month), y: .value("Amount", Double(point.2) / 100), width: .ratio(0.7))
                .position(by: .value("Kind", point.1))
                .foregroundStyle(by: .value("Kind", point.1))
                .opacity(point.0 == shown ? 1 : 0.55)
                .cornerRadius(2)
        }
        .chartForegroundStyleScale([t("Income", "Einnahmen"): Desk.success, t("Spending", "Ausgaben"): Desk.accent])
        .chartXAxis {
            AxisMarks(values: .stride(by: .month, count: 2)) { _ in
                AxisValueLabel(format: .dateTime.month(.abbreviated)).foregroundStyle(Desk.faint)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(Desk.rule)
                AxisValueLabel { if let amount = value.as(Double.self) { Text(Money.text(Cents(amount * 100), whole: true)).font(.system(size: 10)).foregroundStyle(Desk.faint) } }
            }
        }
        .chartLegend(position: .top, alignment: .trailing, spacing: 10)
        .frame(height: 220)
    }

    private var categories: some View {
        let rows = store.spending(in: month)
        let total = max(1, rows.map(\.amount).reduce(0, +))
        return VStack(alignment: .leading, spacing: 14) {
            if rows.isEmpty {
                Text(t("No spending this month yet.", "In diesem Monat noch keine Ausgaben.")).font(.system(size: 12.5)).foregroundStyle(Desk.faint).padding(.vertical, 20)
            } else {
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        ForEach(rows, id: \.category) { row in
                            Rectangle().fill(row.category.color).frame(width: max(3, (geo.size.width - CGFloat(rows.count) * 2) * CGFloat(row.amount) / CGFloat(total)))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
                }
                .frame(height: 10)
                VStack(spacing: 0) {
                    ForEach(rows.prefix(7), id: \.category) { row in
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 2).fill(row.category.color).frame(width: 8, height: 8)
                            Text(row.category.title).font(.system(size: 12.5)).foregroundStyle(Desk.dim).lineLimit(1)
                            Spacer()
                            Text(Money.text(row.amount)).font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                            Text((Double(row.amount) / Double(total)).formatted(.percent.precision(.fractionLength(0))))
                                .font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.faint).frame(width: 40, alignment: .trailing)
                        }
                        .frame(height: 30)
                        Rectangle().fill(Desk.rule).frame(height: 1)
                    }
                }
            }
        }
    }

    private var inMonth: [FinanceEntry] {
        let interval = Calendar.current.dateInterval(of: .month, for: month)
        return store.sorted.filter { interval?.contains($0.date) ?? true }
    }

    private var latest: some View {
        VStack(spacing: 0) {
            if inMonth.isEmpty {
                Text(t("No bookings this month yet.", "In diesem Monat noch keine Buchungen.")).font(.system(size: 12.5)).foregroundStyle(Desk.faint).padding(.vertical, 20)
            }
            ForEach(inMonth.prefix(8)) { entry in
                Button { select(entry.id) } label: {
                    HStack(spacing: 12) {
                        CategoryMark(category: entry.category, size: 28)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(entry.title).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                            Text(entry.category.title + " · " + entry.date.dayMonth).font(.system(size: 11.5)).foregroundStyle(Desk.faint).lineLimit(1)
                        }
                        Spacer(minLength: 12)
                        if entry.document != nil { Image(systemName: "paperclip").font(.system(size: 11)).foregroundStyle(Desk.faint) }
                        AmountText(entry: entry)
                    }
                    .padding(.horizontal, 10).frame(height: 46).contentShape(Rectangle())
                }
                .buttonStyle(FinanceRowHover())
                Rectangle().fill(Desk.rule).frame(height: 1)
            }
        }
    }

    private var upcoming: some View {
        let items = store.upcoming(days: 30)
        return VStack(spacing: 0) {
            if items.isEmpty {
                Text(t("Nothing due in the next 30 days.", "In den nächsten 30 Tagen ist nichts fällig.")).font(.system(size: 12.5)).foregroundStyle(Desk.faint).padding(.vertical, 20)
            }
            ForEach(items.prefix(7), id: \.subscription.id) { item in
                Button { open(.subscriptions) } label: {
                    HStack(spacing: 12) {
                        VStack(spacing: 0) {
                            Text(item.date.formatted(.dateTime.day())).font(.system(size: 14, weight: .semibold).monospacedDigit())
                            Text(item.date.formatted(.dateTime.month(.abbreviated))).font(.system(size: 9.5, weight: .semibold)).textCase(.uppercase).foregroundStyle(Desk.faint)
                        }
                        .frame(width: 34)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.subscription.name).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                            if item.subscription.cancelSoon() {
                                Text(t("cancel by ", "kündbar bis ") + (item.subscription.cancelBy?.dayMonth ?? "")).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.warning)
                            } else {
                                Text(item.subscription.interval.title).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
                            }
                        }
                        Spacer()
                        Text(Money.text(item.subscription.amount, item.subscription.currency)).font(.system(size: 13, weight: .semibold).monospacedDigit())
                            .foregroundStyle(item.subscription.kind == .income ? Desk.success : Desk.text)
                    }
                    .padding(.horizontal, 10).frame(height: 46).contentShape(Rectangle())
                }
                .buttonStyle(FinanceRowHover())
                Rectangle().fill(Desk.rule).frame(height: 1)
            }
        }
    }
}

// MARK: - Bookings

private struct FinanceEntries: View {
    @ObservedObject var store: FinanceStore
    let query: String
    @Binding var selected: UUID?
    @State private var filter = Filter.all
    @State private var category: FinanceCategory?

    enum Filter: String, CaseIterable { case all, income, expense, noReceipt }

    private var rows: [FinanceEntry] {
        let words = query.trimmingCharacters(in: .whitespaces).lowercased()
        return store.sorted.filter { entry in
            let kindOK: Bool
            switch filter {
            case .all: kindOK = true
            case .income: kindOK = entry.kind == .income && entry.category != .transfer
            case .expense: kindOK = entry.kind == .expense && entry.category != .transfer
            case .noReceipt: kindOK = entry.kind == .expense && entry.document == nil && entry.category != .transfer
            }
            return kindOK && (category == nil || entry.category == category)
                && (words.isEmpty || [entry.title, entry.note ?? "", entry.category.title, entry.invoiceNumber ?? ""].contains { $0.lowercased().contains(words) })
        }
    }

    var body: some View {
        let shown = rows
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                chip(t("All", "Alle"), on: filter == .all) { filter = .all }
                chip(t("Income", "Einnahmen"), on: filter == .income, tint: Desk.success) { filter = .income }
                chip(t("Spending", "Ausgaben"), on: filter == .expense) { filter = .expense }
                chip(t("Without receipt", "Ohne Beleg"), on: filter == .noReceipt, tint: Desk.warning) { filter = .noReceipt }
                Menu {
                    Button(t("All categories", "Alle Kategorien")) { category = nil }
                    Divider()
                    ForEach(FinanceCategory.allCases) { item in
                        Button { category = item } label: { Label(item.title, systemImage: item.symbol) }
                    }
                } label: {
                    Text(category?.title ?? t("Category", "Kategorie")).font(.system(size: 12.5, weight: category == nil ? .medium : .semibold))
                }
                .menuStyle(.borderlessButton).fixedSize().padding(.leading, 8)
                Spacer()
                let sum = shown.filter { store.counted($0) }.map(\.signed).reduce(0, +)
                Text(t("\(shown.count) bookings · ", "\(shown.count) Buchungen · ") + Money.text(sum, sign: true))
                    .font(.system(size: 12.5).monospacedDigit()).foregroundStyle(Desk.faint)
            }
            .padding(.horizontal, 24).padding(.vertical, 14)
            if shown.isEmpty {
                Text(store.entries.isEmpty ? t("No bookings yet.", "Noch keine Buchungen.") : t("Nothing matches.", "Nichts gefunden."))
                    .font(.system(size: 13)).foregroundStyle(Desk.faint).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Table(shown, selection: $selected) {
                    TableColumn(t("Date", "Datum")) { entry in Text(entry.date.dayMonthYear).font(.system(size: 12.5).monospacedDigit()).foregroundStyle(Desk.dim) }
                        .width(min: 80, ideal: 100)
                    TableColumn(t("What", "Was")) { entry in
                        HStack(spacing: 9) {
                            CategoryMark(category: entry.category, size: 22)
                            Text(entry.title).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                        }
                    }
                    .width(min: 200, ideal: 320)
                    TableColumn(t("Category", "Kategorie")) { entry in Text(entry.category.title).font(.system(size: 12.5)).foregroundStyle(Desk.dim) }
                        .width(min: 110, ideal: 160)
                    TableColumn(t("Receipt", "Beleg")) { entry in
                        Image(systemName: entry.document != nil ? "paperclip" : "minus").font(.system(size: 11)).foregroundStyle(entry.document != nil ? Desk.dim : Desk.rule)
                    }
                    .width(50)
                    TableColumn(t("From", "Quelle")) { entry in Text(entry.via ?? "–").font(.system(size: 12)).foregroundStyle(Desk.faint) }
                        .width(min: 60, ideal: 80)
                    TableColumn(t("Amount", "Betrag")) { entry in
                        HStack { Spacer(); AmountText(entry: entry) }
                    }
                    .width(min: 100, ideal: 120)
                }
                .scrollContentBackground(.hidden)
                .tableStyle(.inset(alternatesRowBackgrounds: true))
                .environment(\.defaultMinListRowHeight, 36)
            }
        }
    }

    private func chip(_ title: String, on: Bool, tint: Color = Desk.accent, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 12.5, weight: on ? .semibold : .medium))
                .padding(.horizontal, 11).frame(height: 28)
                .background(on ? tint.opacity(0.22) : Desk.hover, in: Capsule())
                .overlay { Capsule().strokeBorder(on ? tint.opacity(0.5) : Desk.edge) }
        }
        .buttonStyle(.press)
    }
}

// MARK: - A booking

private struct EntryDetail: View {
    let item: FinanceEntry
    @ObservedObject var store: FinanceStore
    let close: () -> Void
    @State private var draft: FinanceEntry
    @State private var amountText: String

    init(item: FinanceEntry, store: FinanceStore, close: @escaping () -> Void) {
        self.item = item; self.store = store; self.close = close
        _draft = State(initialValue: item)
        _amountText = State(initialValue: item.amount == 0 ? "" : Money.text(item.amount, item.currency).replacingOccurrences(of: "€", with: "").trimmingCharacters(in: .whitespaces))
    }

    private var document: FinanceDocument? { store.document(draft.document) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    CategoryMark(category: draft.category, size: 40)
                    Spacer()
                    Button(action: close) {
                        Image(systemName: "xmark").font(.system(size: 10.5, weight: .semibold)).foregroundStyle(Desk.dim).frame(width: 24, height: 24)
                            .background(Desk.hover, in: Circle())
                    }.buttonStyle(.press).help(t("Close", "Schließen"))
                }
                TextField(t("Title", "Titel"), text: $draft.title).textFieldStyle(.plain).font(.system(size: 19, weight: .semibold))
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Picker("", selection: $draft.kind) {
                        ForEach(FinanceEntry.Kind.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented).labelsHidden().fixedSize()
                    Spacer()
                    TextField("0,00", text: $amountText)
                        .textFieldStyle(.plain).multilineTextAlignment(.trailing)
                        .font(.system(size: 22, weight: .semibold).monospacedDigit()).frame(width: 130)
                        .onSubmit(commitAmount)
                    Text(draft.currency == "EUR" ? "€" : draft.currency).font(.system(size: 17, weight: .medium)).foregroundStyle(Desk.dim)
                }
                Rectangle().fill(Desk.rule).frame(height: 1)
                VStack(spacing: 0) {
                    row(t("Date", "Datum")) { DatePicker("", selection: $draft.date, displayedComponents: .date).labelsHidden().fixedSize() }
                    row(t("Category", "Kategorie")) {
                        Menu {
                            ForEach(draft.kind == .income ? FinanceCategory.earning + [.transfer] : FinanceCategory.spending + [.transfer]) { category in
                                Button { draft.category = category } label: { Label(category.title, systemImage: category.symbol) }
                            }
                        } label: { Text(draft.category.title).font(.system(size: 13, weight: .medium)) }
                        .menuStyle(.borderlessButton).fixedSize()
                    }
                    if let number = draft.invoiceNumber { row(t("Invoice no.", "Rechnungsnr.")) { Text(number).font(.system(size: 12.5)).textSelection(.enabled) } }
                    if let due = draft.due { row(t("Due", "Fällig")) { Text(due.dayMonthYear).font(.system(size: 12.5)) } }
                    row(t("Repeats", "Wiederholt sich")) {
                        Menu {
                            Button(t("Once", "Einmalig")) { unlinkSubscription() }
                            Divider()
                            ForEach(FinanceSubscription.Interval.allCases) { interval in
                                Button(interval.title) { store.save(draft); store.linkSubscription(draft.id, interval: interval); reload() }
                            }
                        } label: {
                            Text(store.subscriptions.first { $0.id == draft.subscription }?.interval.title ?? t("Once", "Einmalig")).font(.system(size: 13, weight: .medium))
                        }
                        .menuStyle(.borderlessButton).fixedSize()
                    }
                    row(t("From", "Quelle")) { Text(draft.via ?? "–").font(.system(size: 12.5)).foregroundStyle(Desk.dim) }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(t("Note", "Notiz")).font(.system(size: 11, weight: .medium)).foregroundStyle(Desk.faint)
                    TextField(t("Add a note", "Notiz hinzufügen"), text: Binding(get: { draft.note ?? "" }, set: { draft.note = $0.isEmpty ? nil : $0 }), axis: .vertical)
                        .textFieldStyle(.plain).font(.system(size: 12.5)).lineLimit(1...5)
                        .padding(10).background(Desk.hover, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                if let document {
                    Rectangle().fill(Desk.rule).frame(height: 1)
                    receipt(document)
                }
                Rectangle().fill(Desk.rule).frame(height: 1)
                Button(role: .destructive) {
                    store.removeEntry(draft.id)
                    close()
                } label: {
                    Label(t("Delete booking", "Buchung löschen"), systemImage: "trash").font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.danger)
                }
                .buttonStyle(.plain)
            }
            .padding(20)
        }
        .background(Desk.canvas)
        .onChange(of: draft) { _, now in if now != item { store.save(now) } }
        .onChange(of: amountText) { _, _ in commitAmount() }
        .onChange(of: draft.kind) { _, kind in
            if kind == .income, !draft.category.isIncome, draft.category != .transfer { draft.category = .otherIncome }
            if kind == .expense, draft.category.isIncome { draft.category = .other }
        }
    }

    private func commitAmount() {
        if let cents = Money.cents(amountText) { draft.amount = abs(cents) }
    }

    private func reload() { if let fresh = store.entries.first(where: { $0.id == draft.id }) { draft = fresh } }

    private func unlinkSubscription() { draft.subscription = nil }

    private func row<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(title).font(.system(size: 12.5)).foregroundStyle(Desk.faint)
                Spacer()
                content()
            }
            .frame(minHeight: 36)
            Rectangle().fill(Desk.rule).frame(height: 1)
        }
    }

    private func receipt(_ document: FinanceDocument) -> some View {
        let url = store.fileURL(document)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(t("Receipt", "Beleg")).font(.system(size: 13, weight: .semibold))
                Spacer()
                Text(document.status.title).font(.system(size: 11.5, weight: .medium)).foregroundStyle(document.status == .done ? Desk.faint : Desk.warning)
            }
            HStack(alignment: .top, spacing: 14) {
                ReceiptThumb(url: url, width: 110).onTapGesture { NSWorkspace.shared.open(url) }
                VStack(alignment: .leading, spacing: 8) {
                    Text(url.lastPathComponent).font(.system(size: 12)).foregroundStyle(Desk.dim).lineLimit(3)
                    if let remark = document.remark { Text(remark).font(.system(size: 12)).foregroundStyle(Desk.warning).fixedSize(horizontal: false, vertical: true) }
                    Button(t("Open", "Öffnen")) { NSWorkspace.shared.open(url) }.buttonStyle(.pill)
                    Button(t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.activateFileViewerSelecting([url]) }.buttonStyle(.pill)
                    if document.status == .review {
                        Button(t("Looks right", "Passt so")) { store.markChecked(document.id) }.buttonStyle(.primaryPill)
                    }
                }
            }
        }
    }
}

// MARK: - Subscriptions

private struct FinanceSubscriptions: View {
    @ObservedObject var store: FinanceStore
    @Binding var selected: UUID?
    let add: () -> Void
    let mochi: String
    let ask: (String) -> Void

    var body: some View {
        let costs = store.subscriptions.filter { $0.kind == .expense }.sorted { ($0.active ? 0 : 1, $0.upcoming()) < ($1.active ? 0 : 1, $1.upcoming()) }
        let income = store.subscriptions.filter { $0.kind == .income }
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                summary
                if let hint = FinanceStore.notCountedHint(store.subscriptionsNotCounted, subscriptions: true) {
                    Label(hint, systemImage: "info.circle").font(.system(size: 12)).foregroundStyle(Desk.faint).padding(.top, -14)
                }
                if store.subscriptions.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 30, weight: .light)).foregroundStyle(Desk.accent)
                        Text(t("No subscriptions yet", "Noch keine Abos")).font(.system(size: 17, weight: .semibold))
                        Text(t("\(mochi) finds them in your bank bookings and receipts. Or add one yourself.",
                               "\(mochi) findet sie in deinen Bankbuchungen und Belegen. Oder leg selbst eins an."))
                            .font(.system(size: 13)).foregroundStyle(Desk.dim)
                        HStack(spacing: 10) {
                            Button(t("Find my subscriptions", "Meine Abos finden")) { ask(t("Look through my bookings and find my subscriptions and fixed costs.", "Schau meine Buchungen durch und finde meine Abos und Fixkosten.")) }.buttonStyle(.primaryPill)
                            Button(t("Add by hand", "Von Hand anlegen"), action: add).buttonStyle(.pill)
                        }
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 40)
                } else {
                    section(t("Subscriptions and fixed costs", "Abos und Fixkosten"), costs)
                    if !income.isEmpty { section(t("Regular income", "Regelmäßige Einnahmen"), income) }
                    HStack(spacing: 10) {
                        Image(systemName: "bubble.left.and.text.bubble.right").foregroundStyle(Desk.accent)
                        Text(t("You can also tell \(mochi): “Netflix is 13.99 a month, cancel by 1 March.”",
                               "Du kannst es \(mochi) auch sagen: „Netflix kostet 13,99 im Monat, kündbar bis 1. März.“"))
                            .font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                        Spacer()
                        Button(t("New subscription", "Neues Abo"), action: add).buttonStyle(.pill)
                    }
                }
            }
            .padding(.horizontal, 36).padding(.vertical, 26)
            .frame(maxWidth: 1100).frame(maxWidth: .infinity)
        }
    }

    private var summary: some View {
        let active = store.subscriptions.filter { $0.active && $0.kind == .expense }
        let nextCancel = active.compactMap { s in s.cancelBy.flatMap { $0 >= Calendar.current.startOfDay(for: Date()) ? (s, $0) : nil } }.min { $0.1 < $1.1 }
        let items: [(String, String, String)] = [
            (t("Per month", "Pro Monat"), Money.text(store.subscriptionsPerMonth), t("\(active.count) active", "\(active.count) aktiv")),
            (t("Per year", "Pro Jahr"), Money.text(store.subscriptionsPerMonth * 12, whole: true), t("if nothing changes", "wenn alles so bleibt")),
            (t("Next cancellation deadline", "Nächste Kündigungsfrist"), nextCancel.map { $0.1.dayMonth } ?? "–", nextCancel?.0.name ?? t("none entered", "keine eingetragen")),
        ]
        return HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.0).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.faint)
                    Text(item.1).font(.system(size: 28, weight: .semibold).monospacedDigit()).tracking(-0.5)
                    Text(item.2).font(.system(size: 12)).foregroundStyle(Desk.dim).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, index == 0 ? 0 : 24)
                if index < items.count - 1 { Rectangle().fill(Desk.edge).frame(width: 1, height: 62) }
            }
        }
        .padding(.vertical, 18)
        .overlay(alignment: .top) { Rectangle().fill(Desk.edge).frame(height: 1) }
        .overlay(alignment: .bottom) { Rectangle().fill(Desk.edge).frame(height: 1) }
    }

    private func section(_ title: String, _ items: [FinanceSubscription]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            heading(title, Money.text(items.filter { $0.active && FinanceStore.currencyCode($0.currency) == store.mainCurrency }.map(\.monthly).reduce(0, +)) + t(" a month", " im Monat"))
            VStack(spacing: 0) {
                ForEach(items) { item in
                    Button { selected = item.id } label: { row(item) }.buttonStyle(FinanceRowHover())
                    Rectangle().fill(Desk.rule).frame(height: 1)
                }
            }
        }
    }

    private func row(_ item: FinanceSubscription) -> some View {
        HStack(spacing: 14) {
            CategoryMark(category: item.category, size: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name).font(.system(size: 13.5, weight: .semibold)).lineLimit(1)
                Text(item.category.title + " · " + item.interval.title).font(.system(size: 12)).foregroundStyle(Desk.faint).lineLimit(1)
            }
            Spacer(minLength: 12)
            if !item.active {
                Text(t("Cancelled", "Gekündigt")).font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.faint)
                    .padding(.horizontal, 8).frame(height: 22).background(Desk.hover, in: Capsule())
            } else if item.cancelSoon() {
                Label(t("cancel by ", "kündbar bis ") + (item.cancelBy?.dayMonth ?? ""), systemImage: "bell")
                    .font(.system(size: 11.5, weight: .medium)).foregroundStyle(Desk.warning)
                    .padding(.horizontal, 8).frame(height: 22).background(Desk.warning.opacity(0.13), in: Capsule())
            }
            VStack(alignment: .trailing, spacing: 2) {
                Text(t("next ", "nächste ") + item.upcoming().dayMonth).font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.dim)
                if item.interval != .monthly {
                    Text("≈ " + Money.text(item.monthly, item.currency) + t("/mo", "/Mon.")).font(.system(size: 11).monospacedDigit()).foregroundStyle(Desk.faint)
                }
            }
            .frame(width: 120, alignment: .trailing)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(Money.text(item.amount, item.currency)).font(.system(size: 14, weight: .semibold).monospacedDigit())
                Text(item.interval.short).font(.system(size: 11.5)).foregroundStyle(Desk.faint)
            }
            .frame(width: 130, alignment: .trailing)
            .opacity(item.active ? 1 : 0.5)
        }
        .padding(.horizontal, 10).frame(height: 56).contentShape(Rectangle())
    }
}

private struct SubscriptionDetail: View {
    let item: FinanceSubscription
    @ObservedObject var store: FinanceStore
    let close: () -> Void
    @State private var draft: FinanceSubscription
    @State private var amountText: String

    init(item: FinanceSubscription, store: FinanceStore, close: @escaping () -> Void) {
        self.item = item; self.store = store; self.close = close
        _draft = State(initialValue: item)
        _amountText = State(initialValue: item.amount == 0 ? "" : Money.text(item.amount, item.currency).replacingOccurrences(of: "€", with: "").trimmingCharacters(in: .whitespaces))
    }

    var body: some View {
        let history = store.sorted.filter { $0.subscription == draft.id }
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    CategoryMark(category: draft.category, size: 40)
                    Spacer()
                    Button(action: close) {
                        Image(systemName: "xmark").font(.system(size: 10.5, weight: .semibold)).foregroundStyle(Desk.dim).frame(width: 24, height: 24)
                            .background(Desk.hover, in: Circle())
                    }.buttonStyle(.press).help(t("Close", "Schließen"))
                }
                TextField(t("Name", "Name"), text: $draft.name).textFieldStyle(.plain).font(.system(size: 19, weight: .semibold))
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Picker("", selection: $draft.interval) {
                        ForEach(FinanceSubscription.Interval.allCases) { Text($0.title).tag($0) }
                    }
                    .labelsHidden().fixedSize()
                    Spacer()
                    TextField("0,00", text: $amountText).textFieldStyle(.plain).multilineTextAlignment(.trailing)
                        .font(.system(size: 22, weight: .semibold).monospacedDigit()).frame(width: 120)
                    Text("€").font(.system(size: 17, weight: .medium)).foregroundStyle(Desk.dim)
                }
                Text(t("≈ \(Money.text(draft.monthly)) a month · \(Money.text(draft.yearly)) a year", "≈ \(Money.text(draft.monthly)) im Monat · \(Money.text(draft.yearly)) im Jahr"))
                    .font(.system(size: 12.5).monospacedDigit()).foregroundStyle(Desk.faint)
                Rectangle().fill(Desk.rule).frame(height: 1)
                VStack(spacing: 0) {
                    row(t("Next payment", "Nächste Zahlung")) { DatePicker("", selection: $draft.next, displayedComponents: .date).labelsHidden().fixedSize() }
                    row(t("Cancel by", "Kündbar bis")) {
                        if draft.cancelBy != nil {
                            HStack(spacing: 6) {
                                DatePicker("", selection: Binding(get: { draft.cancelBy ?? Date() }, set: { draft.cancelBy = $0 }), displayedComponents: .date).labelsHidden().fixedSize()
                                Button { draft.cancelBy = nil } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Desk.faint) }.buttonStyle(.plain)
                            }
                        } else {
                            Button(t("Add date", "Datum eintragen")) { draft.cancelBy = Calendar.current.date(byAdding: .day, value: -14, to: draft.upcoming()) }
                                .buttonStyle(.plain).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.accent)
                        }
                    }
                    row(t("Category", "Kategorie")) {
                        Menu {
                            ForEach(draft.kind == .income ? FinanceCategory.earning : FinanceCategory.spending) { category in
                                Button { draft.category = category } label: { Label(category.title, systemImage: category.symbol) }
                            }
                        } label: { Text(draft.category.title).font(.system(size: 13, weight: .medium)) }
                        .menuStyle(.borderlessButton).fixedSize()
                    }
                    row(t("Kind", "Art")) {
                        Picker("", selection: $draft.kind) { ForEach(FinanceEntry.Kind.allCases) { Text($0.title).tag($0) } }
                            .pickerStyle(.segmented).labelsHidden().fixedSize()
                    }
                    row(t("Active", "Aktiv")) { Toggle("", isOn: $draft.active).toggleStyle(.switch).labelsHidden().controlSize(.small).accessibilityLabel(t("Active", "Aktiv")) }
                }
                if !history.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(t("Payments", "Zahlungen")).font(.system(size: 13, weight: .semibold)).padding(.bottom, 8)
                        ForEach(history.prefix(12)) { entry in
                            HStack {
                                Text(entry.date.dayMonthYear).font(.system(size: 12.5).monospacedDigit()).foregroundStyle(Desk.dim)
                                if entry.document != nil { Image(systemName: "paperclip").font(.system(size: 10.5)).foregroundStyle(Desk.faint) }
                                Spacer()
                                AmountText(entry: entry, size: 12.5)
                            }
                            .frame(height: 30)
                            Rectangle().fill(Desk.rule).frame(height: 1)
                        }
                    }
                }
                Button(role: .destructive) { store.removeSubscription(draft.id); close() } label: {
                    Label(t("Remove subscription", "Abo entfernen"), systemImage: "trash").font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.danger)
                }
                .buttonStyle(.plain)
            }
            .padding(20)
        }
        .background(Desk.canvas)
        .onChange(of: draft) { _, now in if now != item { store.save(now) } }
        .onChange(of: amountText) { _, text in if let cents = Money.cents(text) { draft.amount = abs(cents) } }
    }

    private func row<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(title).font(.system(size: 12.5)).foregroundStyle(Desk.faint)
                Spacer()
                content()
            }
            .frame(minHeight: 38)
            Rectangle().fill(Desk.rule).frame(height: 1)
        }
    }
}

// MARK: - Receipts

private struct FinanceReceipts: View {
    @ObservedObject var store: FinanceStore
    let mochi: String
    let select: (UUID) -> Void
    let choose: () -> Void

    var body: some View {
        let documents = store.documents.sorted { ($0.status == .done ? 1 : 0, $1.added) < ($1.status == .done ? 1 : 0, $0.added) }
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                dropZone
                HStack(alignment: .top, spacing: 16) {
                    FinancePanel(title: t("Who reads them", "Wer liest")) {
                        toggleRow(t("Read on this Mac only", "Nur auf diesem Mac lesen"),
                                  store.settings.localOnly
                                      ? t("Text recognition on your Mac. Nothing leaves it; unclear receipts are marked for you to check.",
                                          "Texterkennung auf deinem Mac. Nichts verlässt ihn; Unklares wird zum Prüfen markiert.")
                                      : t("\(mochi) reads each receipt with your own Claude or ChatGPT plan and files it. The files stay on this Mac.",
                                          "\(mochi) liest jeden Beleg mit deinem eigenen Claude- oder ChatGPT-Abo und legt ihn ab. Die Dateien bleiben auf diesem Mac."),
                                  isOn: Binding(get: { store.settings.localOnly }, set: { var s = store.settings; s.localOnly = $0; store.setSettings(s) }))
                    }
                    FinancePanel(title: t("Coming in by themselves", "Kommen von selbst")) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(t("Watched folder", "Beobachteter Ordner")).font(.system(size: 13, weight: .semibold))
                                    Text(store.settings.watchFolder.map { ($0 as NSString).abbreviatingWithTildeInPath } ?? t("New PDFs in a folder (say Downloads) come in by themselves.", "Neue PDFs in einem Ordner (etwa Downloads) kommen von selbst rein."))
                                        .font(.system(size: 12)).foregroundStyle(Desk.dim).lineLimit(2)
                                }
                                Spacer()
                                if store.settings.watchFolder != nil {
                                    Button(t("Stop", "Beenden")) { var s = store.settings; s.watchFolder = nil; store.setSettings(s) }.buttonStyle(.pill)
                                } else {
                                    Button(t("Choose…", "Wählen …"), action: chooseFolder).buttonStyle(.pill)
                                }
                            }
                            Rectangle().fill(Desk.rule).frame(height: 1)
                            toggleRow(t("Invoices from my mailbox", "Rechnungen aus meinem Postfach"),
                                      t("Once a day \(mochi) looks for invoices in your connected mailbox and files them. Nothing is answered or deleted.",
                                        "Einmal am Tag sucht \(mochi) in deinem verbundenen Postfach nach Rechnungen und legt sie ab. Beantwortet oder gelöscht wird nichts."),
                                      isOn: Binding(get: { store.settings.mailbox }, set: { var s = store.settings; s.mailbox = $0; store.setSettings(s) }))
                                .disabled(store.settings.localOnly).opacity(store.settings.localOnly ? 0.45 : 1)
                        }
                    }
                }
                if documents.isEmpty {
                    Text(t("No receipts yet.", "Noch keine Belege.")).font(.system(size: 13)).foregroundStyle(Desk.faint).frame(maxWidth: .infinity).padding(.vertical, 30)
                } else {
                    heading(t("Receipts", "Belege"), t("\(documents.count) on this Mac", "\(documents.count) auf diesem Mac"))
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 196, maximum: 240), spacing: 16)], alignment: .leading, spacing: 18) {
                        ForEach(documents) { document in card(document) }
                    }
                }
            }
            .padding(.horizontal, 36).padding(.vertical, 26)
            .frame(maxWidth: 1240).frame(maxWidth: .infinity)
        }
    }

    private var dropZone: some View {
        HStack(spacing: 22) {
            Image(systemName: "doc.viewfinder").font(.system(size: 30, weight: .light)).foregroundStyle(Desk.accent)
                .frame(width: 62, height: 62).background(Desk.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(t("Drop invoices and receipts here", "Rechnungen und Belege hierher ziehen")).font(.system(size: 16, weight: .semibold))
                Text(t("PDFs and photos. \(mochi) reads who, when and how much, sorts each one in and names the file so you find it again.",
                       "PDFs und Fotos. \(mochi) liest, von wem, wann und wie viel, sortiert jeden ein und benennt die Datei, damit du sie wiederfindest."))
                    .font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 16)
            Button(t("Choose files…", "Dateien wählen …"), action: choose).buttonStyle(.primaryPill)
        }
        .padding(22)
        .background(Desk.selected, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Desk.edge, style: StrokeStyle(lineWidth: 1, dash: [5, 5])) }
    }

    private func toggleRow(_ title: String, _ text: String, isOn: Binding<Bool>) -> some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(text).font(.system(size: 12)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Toggle("", isOn: isOn).toggleStyle(.switch).labelsHidden().controlSize(.small).accessibilityLabel(title)
        }
    }

    private func card(_ document: FinanceDocument) -> some View {
        let entry = document.entry.flatMap { id in store.entries.first { $0.id == id } }
        let url = store.fileURL(document)
        return Button { if let entry { select(entry.id) } else { NSWorkspace.shared.open(url) } } label: {
            VStack(alignment: .leading, spacing: 10) {
                ReceiptThumb(url: url, width: 172)
                    .overlay(alignment: .bottomLeading) { badge(document.status).padding(8) }
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry?.title ?? document.original).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                    HStack {
                        Text((entry?.date ?? document.added).dayMonthYear).font(.system(size: 11.5).monospacedDigit()).foregroundStyle(Desk.faint)
                        Spacer()
                        if let entry { Text(Money.text(entry.amount, entry.currency)).font(.system(size: 12.5, weight: .semibold).monospacedDigit()) }
                    }
                }
            }
            .padding(12)
            .background(Desk.selected, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(document.status == .review || document.status == .failed ? Desk.warning.opacity(0.5) : Desk.edge) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .contextMenu {
            Button(t("Open", "Öffnen")) { NSWorkspace.shared.open(url) }
            Button(t("Show in Finder", "Im Finder zeigen")) { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            if document.status != .done { Button(t("Looks right", "Passt so")) { store.markChecked(document.id) } }
            Divider()
            Button(t("Move to Trash", "In den Papierkorb")) { store.removeDocument(document.id) }
        }
    }

    private func badge(_ status: FinanceDocument.Status) -> some View {
        let color: Color = status == .done ? Desk.success : status == .reading ? Desk.accent : Desk.warning
        return HStack(spacing: 5) {
            if status == .reading { ProgressView().controlSize(.mini) } else { Circle().fill(color).frame(width: 6, height: 6) }
            Text(status.title).font(.system(size: 10.5, weight: .semibold))
        }
        .padding(.horizontal, 8).frame(height: 22)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay { Capsule().strokeBorder(Desk.edge) }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        panel.message = t("New PDFs and pictures in this folder come in by themselves", "Neue PDFs und Bilder in diesem Ordner kommen von selbst rein")
        if panel.runModal() == .OK, let url = panel.url { var s = store.settings; s.watchFolder = url.path; store.setSettings(s) }
    }
}

// MARK: - Bank

private struct FinanceBankPage: View {
    @ObservedObject var store: FinanceStore
    @ObservedObject var bank: BankConnection
    let importCSV: () -> Void
    let notice: (String) -> Void
    @State private var appID = ""
    @State private var pasted = ""
    @State private var keyProblem: String?
    /// The .pem file just taken over: offered to go to the Trash, the keychain holds the key now.
    @State private var keyFile: URL?
    @State private var adding = false
    @State private var country = "DE"
    @State private var search = ""
    /// The redirect address was just copied: the button says so for a moment.
    @State private var copied = false

    static let countries: [(String, String)] = [("DE", t("Germany", "Deutschland")), ("AT", t("Austria", "Österreich")), ("CH", t("Switzerland", "Schweiz")),
                                                ("LT", t("Lithuania (Revolut)", "Litauen (Revolut)")), ("NL", t("Netherlands", "Niederlande")),
                                                ("FR", t("France", "Frankreich")), ("ES", t("Spain", "Spanien")), ("IT", t("Italy", "Italien")),
                                                ("IE", t("Ireland", "Irland")), ("BE", t("Belgium", "Belgien")), ("FI", t("Finland", "Finnland")),
                                                ("SE", t("Sweden", "Schweden")), ("DK", t("Denmark", "Dänemark")), ("NO", t("Norway", "Norwegen")),
                                                ("PL", t("Poland", "Polen")), ("PT", t("Portugal", "Portugal"))]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if !bank.ready {
                    setup
                } else {
                    if !bank.link.connections.isEmpty { connections }
                    if bank.link.connections.isEmpty || adding { picker } else {
                        Button { withAnimation(.easeOut(duration: 0.18)) { adding = true } } label: {
                            Label(t("Add another bank", "Weitere Bank verbinden"), systemImage: "plus").font(.system(size: 13, weight: .semibold))
                        }
                        .buttonStyle(.pill)
                    }
                    if bank.link.pendingState != nil { pasteBack }
                }
                if let keyFile { keyHint(keyFile) }
                if let error = bank.link.lastError {
                    Label(error, systemImage: "exclamationmark.triangle").font(.system(size: 12.5)).foregroundStyle(Desk.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // While no bank is set up, the setup shows this way at its top already.
                if bank.ready { FinancePanel(title: t("Without a connection", "Ohne Verbindung")) {
                    HStack(alignment: .top, spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(t("Import a statement as CSV", "Kontoauszug als CSV importieren")).font(.system(size: 13, weight: .semibold))
                            Text(t("In Revolut: Account ▸ Statement ▸ Excel/CSV. German bank exports work too. Bookings that are already here are not doubled.",
                                   "In Revolut: Konto ▸ Kontoauszug ▸ Excel/CSV. Exporte deutscher Banken gehen auch. Was schon da ist, wird nicht doppelt eingetragen."))
                                .font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        Button(t("Choose CSV…", "CSV wählen …"), action: importCSV).buttonStyle(.pill)
                    }
                } }
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "lock.shield").foregroundStyle(Desk.faint)
                    Text(t("Read only: the connection can see bookings and balances, never pay. It runs through Enable Banking, a licensed open-banking service, with your own application; its key stays in your Mac's keychain.",
                           "Nur lesen: Die Verbindung sieht Buchungen und Kontostand, zahlen kann sie nie. Sie läuft über Enable Banking, einen zugelassenen Open-Banking-Dienst, mit deiner eigenen Anwendung; ihr Schlüssel bleibt im Schlüsselbund deines Macs."))
                        .font(.system(size: 12)).foregroundStyle(Desk.faint).fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    if bank.ready {
                        Button(t("Remove key", "Schlüssel entfernen")) { bank.forgetAll() }.buttonStyle(.plain).font(.system(size: 12)).foregroundStyle(Desk.faint)
                    }
                }
            }
            .padding(.horizontal, 36).padding(.vertical, 26)
            .frame(maxWidth: 860).frame(maxWidth: .infinity)
        }
        .onAppear { appID = bank.link.appID }
    }

    /// First time: the user's own Enable Banking application, its id and key, as calm numbered steps. The Enable
    /// Banking website is in English, so its button names are quoted as it shows them. The simpler way, a CSV
    /// statement, stays in view at the top. The security model is unchanged: the user's own application, read only,
    /// the key in the keychain.
    private var setup: some View {
        FinancePanel {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(t("Connect your bank", "Bank verbinden")).font(.system(size: 20, weight: .semibold))
                    Text(t("Then your bookings arrive here by themselves. Mochi can only read them, never pay. You set this up once on the website of Enable Banking, free of charge. The website is in English, so the button names below are in English too.",
                           "Dann kommen deine Buchungen von selbst hierher. Mochi kann sie nur lesen, nie bezahlen. Du richtest das einmal auf der Website von Enable Banking ein, kostenlos. Die Website ist auf Englisch, darum stehen die Knopfnamen unten auch auf Englisch."))
                        .font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                }
                simpler
                step(1, t("Open Enable Banking and sign in with your e-mail address.", "Öffne Enable Banking und melde dich mit deiner E-Mail-Adresse an."),
                     link: (t("Open Enable Banking", "Enable Banking öffnen"), "https://enablebanking.com/sign-in/"))
                step(2, t("Open “Applications” and start a new application.", "Öffne „Applications“ und leg eine neue Anwendung an."),
                     link: (t("Open Applications", "Applications öffnen"), "https://enablebanking.com/cp/applications"))
                step(3, t("Where it asks for the environment, choose “Production”.", "Wo nach der Umgebung gefragt wird, wähl „Production“."), link: nil)
                step(4, t("Where it asks for a redirect URL, paste this address:", "Wo nach einer Redirect-URL gefragt wird, füg diese Adresse ein:")) {
                    HStack(spacing: 8) {
                        Text(BankLink.redirect).font(.system(size: 12.5, design: .monospaced)).textSelection(.enabled)
                            .padding(.horizontal, 10).frame(height: 30).background(Desk.canvas, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay { RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Desk.edge) }
                        Button {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(BankLink.redirect, forType: .string)
                            withAnimation(.easeOut(duration: 0.15)) { copied = true }
                            Task { try? await Task.sleep(for: .seconds(2)); withAnimation(.easeOut(duration: 0.15)) { copied = false } }
                        } label: {
                            Label(copied ? t("Copied", "Kopiert") : t("Copy", "Kopieren"), systemImage: copied ? "checkmark" : "doc.on.doc")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .buttonStyle(.pill)
                        .accessibilityIdentifier("copy-redirect")
                    }
                }
                step(5, t("For the key, choose “Generate in the browser”. Your browser then saves a file whose name ends in .pem, usually in Downloads. Keep it: you need it in step 8.",
                          "Wähl beim Schlüssel „Generate in the browser“. Dein Browser speichert dann eine Datei, deren Name auf .pem endet, meist in Downloads. Heb sie auf: Du brauchst sie in Schritt 8."), link: nil)
                step(6, t("Click “Activate by linking accounts” and log in to each bank whose bookings you want to see here.",
                          "Klick auf „Activate by linking accounts“ und melde dich bei jeder Bank an, deren Buchungen du hier sehen willst."), link: nil)
                step(7, t("Copy the application's ID (a long code of letters and numbers) and paste it here:",
                          "Kopier die ID der Anwendung (ein langer Code aus Buchstaben und Zahlen) und füg sie hier ein:")) {
                    TextField("00000000-0000-0000-0000-000000000000", text: $appID).textFieldStyle(.plain).font(.system(size: 13, design: .monospaced))
                        .padding(.horizontal, 10).frame(height: 32).background(Desk.canvas, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Desk.edge) }
                }
                step(8, t("Choose the .pem file from step 5. Mochi keeps the key in your Mac's keychain.",
                          "Wähl die .pem-Datei aus Schritt 5. Mochi legt den Schlüssel in den Schlüsselbund deines Macs.")) {
                    HStack(spacing: 10) {
                        Button(t("Choose the .pem file…", ".pem-Datei wählen …"), action: chooseKey).buttonStyle(.primaryPill)
                            .disabled(appID.trimmingCharacters(in: .whitespaces).count < 8)
                        if appID.trimmingCharacters(in: .whitespaces).count < 8 {
                            Text(t("First paste the ID from step 7.", "Füg zuerst die ID aus Schritt 7 ein.")).font(.system(size: 12)).foregroundStyle(Desk.faint)
                        }
                        if let keyProblem { Text(keyProblem).font(.system(size: 12)).foregroundStyle(Desk.warning) }
                    }
                }
            }
        }
    }

    /// The simpler way, in view while no bank is set up: a statement downloaded as CSV.
    private var simpler: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "doc.text").font(.system(size: 16)).foregroundStyle(Desk.accent).frame(width: 22)
            VStack(alignment: .leading, spacing: 3) {
                Text(t("Prefer simple? Import a CSV statement instead.", "Lieber einfach? Importier stattdessen einen Kontoauszug als CSV."))
                    .font(.system(size: 13, weight: .semibold))
                Text(t("Download a statement as CSV in your banking app (in Revolut: Account ▸ Statement ▸ Excel/CSV) and choose it here. Bookings that are already here are not counted twice.",
                       "Lade in deiner Banking-App einen Kontoauszug als CSV herunter (in Revolut: Konto ▸ Kontoauszug ▸ Excel/CSV) und wähl ihn hier aus. Was schon da ist, wird nicht doppelt gezählt."))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Button(t("Choose CSV…", "CSV wählen …"), action: importCSV).buttonStyle(.pill)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(Desk.canvas, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Desk.edge) }
    }

    /// A step with something to do right under its text (an address to copy, a field, a button).
    private func step<Extra: View>(_ number: Int, _ text: String, @ViewBuilder extra: () -> Extra) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)").font(.system(size: 11, weight: .bold).monospacedDigit()).foregroundStyle(Desk.onAccentFill)
                .frame(width: 22, height: 22).background(Desk.accentFill, in: Circle())
            VStack(alignment: .leading, spacing: 8) {
                Text(text).font(.system(size: 13)).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                extra()
            }
            Spacer(minLength: 0)
        }
    }

    private func step(_ number: Int, _ text: String, link: (String, String)?) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)").font(.system(size: 11, weight: .bold).monospacedDigit()).foregroundStyle(Desk.onAccentFill)
                .frame(width: 22, height: 22).background(Desk.accentFill, in: Circle())
            Text(text).font(.system(size: 13)).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            Spacer(minLength: 8)
            if let link, let url = URL(string: link.1) {
                Button { NSWorkspace.shared.open(url) } label: { Label(link.0, systemImage: "arrow.up.right").font(.system(size: 12, weight: .semibold)) }
                    .buttonStyle(.plain).foregroundStyle(Desk.accent)
            }
        }
    }

    /// The connected banks, one panel each.
    private var connections: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(t("Connected banks", "Verbundene Banken")).font(.system(size: 20, weight: .semibold))
                Spacer()
                let total = bank.link.connections.flatMap(\.accounts).filter { ($0.currency ?? "EUR") == "EUR" }.compactMap(\.balance).reduce(0, +)
                if bank.link.connections.count > 1 || bank.link.connections.first.map({ $0.accounts.count > 1 }) == true {
                    Text(t("Together ", "Zusammen ") + Money.text(total)).font(.system(size: 14, weight: .semibold).monospacedDigit()).foregroundStyle(Desk.dim)
                }
            }
            ForEach(bank.link.connections) { connection in connectionPanel(connection) }
        }
    }

    private func connectionPanel(_ connection: BankLink.Connection) -> some View {
        let logo = bank.catalog.first { $0.name == connection.bank }?.logo
        return FinancePanel {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    BankLogo(name: connection.bank, url: logo, size: 40)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text(connection.bank).font(.system(size: 16, weight: .semibold))
                            Circle().fill(connection.active ? (connection.expiresSoon ? Desk.warning : Desk.success) : Desk.danger).frame(width: 7, height: 7)
                        }
                        Text(!connection.active ? t("Consent expired: log in once more", "Freigabe abgelaufen: einmal neu einloggen")
                             : (connection.lastSync.map { t("Updated ", "Aktualisiert ") + $0.formatted(.relative(presentation: .named)) } ?? t("Not fetched yet", "Noch nicht abgerufen"))
                               + (connection.validUntil.map { t(" · consent until ", " · Freigabe bis ") + $0.dayMonthYear } ?? ""))
                            .font(.system(size: 12)).foregroundStyle(connection.expiresSoon || !connection.active ? Desk.warning : Desk.dim)
                    }
                    Spacer()
                    if connection.active {
                        Button { Task { await bank.sync(connection.id); notice(t("Bookings updated", "Buchungen aktualisiert")) } } label: {
                            if bank.busy { ProgressView().controlSize(.small) } else { Image(systemName: "arrow.clockwise") }
                        }
                        .buttonStyle(.pill).disabled(bank.busy).help(t("Fetch now", "Jetzt abrufen"))
                    }
                    Menu {
                        Button(t("Renew consent", "Freigabe erneuern")) { Task { await bank.connect(bank: connection.bank, country: connection.country) { NSWorkspace.shared.open($0) } } }
                        Divider()
                        Button(t("Disconnect (bookings stay)", "Trennen (Buchungen bleiben)")) { bank.disconnect(connection.id) }
                    } label: { Image(systemName: "ellipsis.circle").font(.system(size: 15)) }
                    .menuStyle(.borderlessButton).fixedSize()
                    if !connection.active || connection.expiresSoon {
                        Button(t("Renew", "Erneuern")) { Task { await bank.connect(bank: connection.bank, country: connection.country) { NSWorkspace.shared.open($0) } } }
                            .buttonStyle(.primaryPill)
                    }
                }
                ForEach(connection.accounts) { account in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(account.name ?? account.currency.map { connection.bank + " " + $0 } ?? t("Account", "Konto")).font(.system(size: 13, weight: .medium))
                            if let iban = account.iban { Text(Self.masked(iban)).font(.system(size: 11.5, design: .monospaced)).foregroundStyle(Desk.faint) }
                        }
                        Spacer()
                        if let balance = account.balance { Text(Money.text(balance, account.currency ?? "EUR")).font(.system(size: 16, weight: .semibold).monospacedDigit()) }
                    }
                    .padding(.top, 10)
                    .overlay(alignment: .top) { Rectangle().fill(Desk.rule).frame(height: 1) }
                }
                if let error = connection.lastError {
                    Text(error).font(.system(size: 11.5)).foregroundStyle(Desk.warning).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    /// Choosing a bank: the country, a search, the list from Enable Banking.
    private var picker: some View {
        let words = search.trimmingCharacters(in: .whitespaces).lowercased()
        let banks = bank.catalog.filter { words.isEmpty || $0.name.lowercased().contains(words) }
        return FinancePanel {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(bank.link.connections.isEmpty ? t("Choose your bank", "Wähle deine Bank") : t("Add a bank", "Bank hinzufügen")).font(.system(size: 17, weight: .semibold))
                        Text(t("Link the account at Enable Banking first; then log in here once.", "Verknüpfe das Konto zuerst bei Enable Banking; dann hier einmal einloggen."))
                            .font(.system(size: 12)).foregroundStyle(Desk.dim)
                    }
                    Spacer()
                    if !bank.link.connections.isEmpty {
                        Button { withAnimation(.easeOut(duration: 0.18)) { adding = false } } label: { Image(systemName: "xmark").font(.system(size: 11, weight: .semibold)) }
                            .buttonStyle(.plain).foregroundStyle(Desk.faint)
                    }
                }
                HStack(spacing: 10) {
                    Picker("", selection: $country) { ForEach(Self.countries, id: \.0) { Text($0.1).tag($0.0) } }
                        .labelsHidden().fixedSize()
                    PageSearchField(prompt: t("Search banks", "Bank suchen"), text: $search, width: 260)
                    Spacer()
                }
                VStack(spacing: 0) {
                    if bank.catalogCountry == nil {
                        ProgressView().controlSize(.small).frame(maxWidth: .infinity).padding(.vertical, 24)
                    } else if banks.isEmpty {
                        Text(t("No bank found.", "Keine Bank gefunden.")).font(.system(size: 12.5)).foregroundStyle(Desk.faint).frame(maxWidth: .infinity).padding(.vertical, 24)
                    }
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(banks) { info in
                                Button {
                                    Task { await bank.connect(bank: info.name, country: info.country) { NSWorkspace.shared.open($0) } }
                                } label: {
                                    HStack(spacing: 12) {
                                        BankLogo(name: info.name, url: info.logo, size: 28)
                                        Text(info.name).font(.system(size: 13, weight: .medium)).lineLimit(1)
                                        Spacer()
                                        if bank.link.connections.contains(where: { $0.bank == info.name }) {
                                            Text(t("connected", "verbunden")).font(.system(size: 11.5)).foregroundStyle(Desk.success)
                                        }
                                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(Desk.faint)
                                    }
                                    .padding(.horizontal, 10).frame(height: 42).contentShape(Rectangle())
                                }
                                .buttonStyle(FinanceRowHover()).disabled(bank.busy)
                            }
                        }
                    }
                    .frame(maxHeight: 300)
                }
            }
        }
        .task(id: country) { await bank.loadCatalog(country: country) }
    }

    private var pasteBack: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(t("Logging in at \(bank.link.pendingBank ?? "your bank"). Not back by yourself? Paste the address your browser shows after the login:",
                   "Login bei \(bank.link.pendingBank ?? "deiner Bank") läuft. Nicht von selbst zurück? Füge die Adresse ein, die dein Browser nach dem Login zeigt:"))
                .font(.system(size: 12)).foregroundStyle(Desk.faint)
            HStack {
                TextField(BankLink.redirect + "?code=…", text: $pasted).textFieldStyle(.plain).font(.system(size: 12, design: .monospaced))
                    .padding(.horizontal, 10).frame(height: 30).background(Desk.canvas, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Desk.edge) }
                Button(t("Finish", "Abschließen")) { Task { if await bank.finish(pasted) { pasted = ""; adding = false; notice(t("Bank connected", "Bank verbunden")) } } }
                    .buttonStyle(.pill).disabled(!pasted.contains("code="))
            }
        }
    }

    private func keyHint(_ file: URL) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "key").foregroundStyle(Desk.success)
            Text(t("The key is in your keychain now. The file “\(file.lastPathComponent)” is no longer needed; anyone who has it can read your bookings.",
                   "Der Schlüssel liegt jetzt in deinem Schlüsselbund. Die Datei „\(file.lastPathComponent)“ brauchst du nicht mehr; wer sie hat, kann deine Buchungen lesen."))
                .font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button(t("Move to Trash", "In den Papierkorb")) {
                try? FileManager.default.trashItem(at: file, resultingItemURL: nil)
                keyFile = nil
            }.buttonStyle(.pill)
        }
    }

    static func masked(_ iban: String) -> String {
        let clean = iban.replacingOccurrences(of: " ", with: "")
        guard clean.count > 8 else { return clean }
        return String(clean.prefix(4)) + " •••• " + String(clean.suffix(4))
    }

    private func chooseKey() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "pem") ?? .data, .data]
        panel.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        panel.message = t("Choose the private key (.pem) of your Enable Banking application", "Wähle den privaten Schlüssel (.pem) deiner Enable-Banking-Anwendung")
        guard panel.runModal() == .OK, let url = panel.url, let data = AppPaths.readSmallFile(url, limit: 20_000, follow: true),
              let pem = String(data: data, encoding: .utf8) else { return }
        if bank.setUp(appID: appID, pem: pem) {
            keyProblem = nil
            keyFile = url
            notice(t("Key saved in your keychain", "Schlüssel im Schlüsselbund gespeichert"))
        } else {
            keyProblem = t("That is not a usable private key.", "Das ist kein nutzbarer privater Schlüssel.")
        }
    }
}

/// A bank's logo from Enable Banking, or its initial on a quiet square.
private struct BankLogo: View {
    let name: String
    let url: URL?
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous).fill(Color.white)
            if let url {
                AsyncImage(url: url) { image in image.resizable().aspectRatio(contentMode: .fit).padding(size * 0.14) } placeholder: { initial }
            } else {
                initial
            }
        }
        .frame(width: size, height: size)
        .overlay { RoundedRectangle(cornerRadius: size * 0.26, style: .continuous).strokeBorder(Desk.edge) }
    }

    private var initial: some View {
        Text(String(name.prefix(1)).uppercased()).font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(Color.black.opacity(0.75))
    }
}
