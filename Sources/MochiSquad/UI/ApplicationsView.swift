import AppKit
import Charts
import SwiftUI

/// The page of the Mochi app "Job applications": an overview, the pipeline, the full list and the sending plan.
/// A page of its own in the main window, like the memory and the skills.
struct ApplicationsView: View {
    let close: () -> Void
    /// Opens Mochi's chat with a sentence in the message field.
    var ask: (String) -> Void = { _ in }

    enum Tab: String, CaseIterable, Identifiable {
        case overview, pipeline, list, plan
        var id: String { rawValue }
        var title: String {
            switch self {
            case .overview: return t("Overview", "Übersicht")
            case .pipeline: return t("Pipeline", "Pipeline")
            case .list: return t("All", "Alle")
            case .plan: return t("Sending plan", "Versandplan")
            }
        }
        var symbol: String {
            switch self {
            case .overview: return "chart.bar.xaxis"
            case .pipeline: return "rectangle.split.3x1"
            case .list: return "list.bullet"
            case .plan: return "clock"
            }
        }
    }

    @ObservedObject private var store = JobApplicationStore.shared
    @EnvironmentObject private var settings: SettingsStore
    @State private var tab = Tab.overview
    @State private var selected: UUID?
    @State private var query = ""
    @State private var importing = false
    @State private var notice: String?

    private var detail: JobApplication? { selected.flatMap { id in store.items.first { $0.id == id } } }

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(symbol: MochiAppListing.applications.symbol, title: MochiAppListing.applications.name.text, close: close,
                       closeHelp: t("Close the app", "App schließen")) {
                tabs.padding(.leading, 14)
            } trailing: {
                if tab == .list { PageSearchField(prompt: t("Search company or job", "Firma oder Stelle suchen"), text: $query, width: 220) }
                Menu {
                    let found = JobApplicationStore.foundSpreadsheets()
                    if !found.isEmpty {
                        Section(t("Found on this Mac", "Auf diesem Mac gefunden")) {
                            ForEach(found, id: \.self) { file in
                                Button(Self.label(for: file)) { runImport(file) }
                            }
                        }
                    }
                    Button(t("Choose a spreadsheet…", "Tabelle auswählen …")) { chooseFile() }
                } label: {
                    Label(importing ? t("Importing…", "Importiere …") : t("Import", "Importieren"), systemImage: "square.and.arrow.down")
                }
                .menuStyle(.borderlessButton).fixedSize().disabled(importing)
                .help(t("Bring in an existing spreadsheet of applications", "Eine bestehende Bewerbungstabelle übernehmen"))
            }
            Rectangle().fill(Desk.rule).frame(height: 1)
            HStack(spacing: 0) {
                Group {
                    if store.items.isEmpty, tab != .plan {
                        empty
                    } else {
                        switch tab {
                        case .overview: ApplicationsOverview(store: store, select: { selected = $0 }, plan: { tab = .plan })
                        case .pipeline: ApplicationsPipeline(store: store, selected: $selected)
                        case .list: ApplicationsList(store: store, query: query, selected: $selected)
                        case .plan: SendingPlanView(store: store, mochi: settings.value.coordinatorName, ask: ask)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if let detail, tab != .plan {
                    Rectangle().fill(Desk.rule).frame(width: 1)
                    ApplicationDetail(item: detail, store: store, close: { withAnimation(.easeOut(duration: 0.18)) { selected = nil } })
                        .frame(width: 380)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.2), value: selected)
        }
        .background(Desk.canvas)
        .overlay(alignment: .bottom) {
            if let notice {
                Text(notice).font(.system(size: 13, weight: .medium)).padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Desk.glass, in: Capsule()).overlay { Capsule().strokeBorder(Desk.glassStroke) }
                    .padding(.bottom, 24).transition(.move(edge: .bottom).combined(with: .opacity))
                    .task { try? await Task.sleep(for: .seconds(4)); withAnimation { self.notice = nil } }
            }
        }
        .task {
            store.readInbox(projects: settings.projects)
            let parts = (TestHook.open ?? "").split(separator: "/").map(String.init)
            if parts.count > 1, let wanted = Tab(rawValue: parts[1]) { tab = wanted }
            if parts.count > 2 { selected = store.sorted.first { $0.company.localizedCaseInsensitiveContains(parts[2]) }?.id }
        }
    }

    private var tabs: some View {
        HStack(spacing: 4) {
            ForEach(Tab.allCases) { item in
                Button { withAnimation(.easeOut(duration: 0.18)) { tab = item } } label: {
                    HStack(spacing: 6) {
                        Image(systemName: item.symbol).font(.system(size: 11, weight: .semibold))
                        Text(item.title).font(.system(size: 13, weight: tab == item ? .semibold : .medium))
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
            Image(systemName: "briefcase").font(.system(size: 38, weight: .light)).foregroundStyle(Desk.accent)
            Text(t("No applications yet", "Noch keine Bewerbungen")).font(.system(size: 20, weight: .semibold))
            Text(t("Import the spreadsheet you kept so far, or let \(settings.value.coordinatorName) send the first ones.",
                   "Übernimm deine bisherige Tabelle, oder lass \(settings.value.coordinatorName) die ersten verschicken."))
                .font(.system(size: 14)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).frame(maxWidth: 420)
            HStack(spacing: 10) {
                if let newest = JobApplicationStore.foundSpreadsheets(limit: 1).first {
                    Button(t("Import “\(newest.lastPathComponent)”", "„\(newest.lastPathComponent)“ übernehmen")) { runImport(newest) }.buttonStyle(.primaryPill)
                }
                Button(t("Set up the sending plan", "Versandplan einrichten")) { tab = .plan }.buttonStyle(.pill)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private static func label(for file: URL) -> String {
        let date = (try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date()
        return file.lastPathComponent + " · " + date.formatted(date: .abbreviated, time: .shortened)
    }

    private func chooseFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.init(filenameExtension: "xlsx")!]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { runImport(url) }
    }

    private func runImport(_ file: URL) {
        importing = true
        Task {
            let result = await store.importSpreadsheet(file)
            importing = false
            withAnimation {
                notice = result.map { t("\($0.new) new, \($0.updated) updated", "\($0.new) neu, \($0.updated) aktualisiert") }
                    ?? t("The spreadsheet could not be read.", "Die Tabelle ließ sich nicht lesen.")
            }
        }
    }
}

// MARK: - Shared pieces

private struct Panel<Content: View>: View {
    var title: String? = nil
    var trailing: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                HStack(alignment: .firstTextBaseline) {
                    Text(title).font(.system(size: 14, weight: .semibold))
                    Spacer()
                    if let trailing { Text(trailing).font(.system(size: 12)).foregroundStyle(Desk.faint) }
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

extension JobApplication.Stage {
    var tint: Color {
        switch self {
        case .draft: return Desk.faint
        case .sent: return Desk.accent
        case .received: return Color(red: 0.48, green: 0.42, blue: 1)
        case .talking: return Desk.warning
        case .offer: return Desk.success
        case .rejected: return Desk.danger.opacity(0.85)
        case .bounced: return Desk.danger.opacity(0.6)
        case .withdrawn: return Desk.faint
        }
    }
}

private struct StageBadge: View {
    let stage: JobApplication.Stage
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(stage.tint).frame(width: 6, height: 6)
            Text(stage.title).font(.system(size: 11.5, weight: .medium))
        }
        .padding(.horizontal, 8).frame(height: 22)
        .background(stage.tint.opacity(0.14), in: Capsule())
    }
}

/// The company's initials on a calm coloured square, the same colour every time.
private struct CompanyMark: View {
    let name: String
    var size: CGFloat = 32
    var body: some View {
        let letters = name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
        let hue = Double(abs(name.unicodeScalars.reduce(0) { ($0 &* 31) &+ Int($1.value) }) % 360) / 360
        Text(letters.isEmpty ? "?" : letters)
            .font(.system(size: size * 0.38, weight: .bold)).foregroundStyle(.white.opacity(0.92))
            .frame(width: size, height: size)
            .background(Color(hue: hue, saturation: 0.45, brightness: 0.42), in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}

private extension Date {
    var short: String { formatted(.dateTime.day().month(.abbreviated)) }
    var shortTime: String { formatted(.dateTime.day().month(.abbreviated).hour().minute()) }
}

// MARK: - Overview

private struct ApplicationsOverview: View {
    @ObservedObject var store: JobApplicationStore
    let select: (UUID) -> Void
    let plan: () -> Void

    var body: some View {
        let stats = store.stats
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    number(t("Sent this week", "Diese Woche gesendet"), "\(stats.thisWeek)", t("\(stats.total) in total", "\(stats.total) insgesamt"), Desk.accent)
                    number(t("Reply rate", "Antwortquote"), stats.replyRate.formatted(.percent.precision(.fractionLength(0))),
                           t("\(stats.answered) of \(stats.delivered) delivered", "\(stats.answered) von \(stats.delivered) zugestellt"), Color(red: 0.48, green: 0.42, blue: 1))
                    number(t("Talking", "Im Gespräch"), "\(stats.talking + stats.offers)",
                           stats.offers > 0 ? t("\(stats.offers) offer", "\(stats.offers) Angebot") : t("invitations and interviews", "Einladungen und Interviews"), Desk.warning)
                    number(t("Follow up", "Nachfassen"), "\(stats.followUp)", t("no answer after \(JobApplication.followUpDays) days", "ohne Antwort nach \(JobApplication.followUpDays) Tagen"), Desk.success)
                }
                .rise(0, distance: 14)
                HStack(alignment: .top, spacing: 14) {
                    Panel(title: t("Applications per week", "Bewerbungen pro Woche"), trailing: t("last 12 weeks", "letzte 12 Wochen")) {
                        Chart(Array(stats.weeks.enumerated()), id: \.offset) { _, week in
                            BarMark(x: .value("Week", week.start, unit: .weekOfYear), y: .value("Sent", week.count), width: .ratio(0.62))
                                .foregroundStyle(LinearGradient(colors: [Desk.accent, Desk.bubble], startPoint: .top, endPoint: .bottom))
                                .cornerRadius(5)
                        }
                        .chartXAxis {
                            AxisMarks(values: .stride(by: .weekOfYear, count: 2)) { _ in
                                AxisValueLabel(format: .dateTime.day().month(.abbreviated)).foregroundStyle(Desk.faint)
                            }
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading) { _ in
                                AxisGridLine().foregroundStyle(Desk.rule)
                                AxisValueLabel().foregroundStyle(Desk.faint)
                            }
                        }
                        .frame(height: 190)
                    }
                    Panel(title: t("Where they stand", "Wo sie stehen")) { funnel(stats) }
                        .frame(width: 340)
                }
                .rise(0.06, distance: 14)
                HStack(alignment: .top, spacing: 14) {
                    Panel(title: t("Latest news", "Neuigkeiten"), trailing: t("replies first", "Antworten zuerst")) { news }
                    planCard.frame(width: 340)
                }
                .rise(0.12, distance: 14)
            }
            .padding(.horizontal, 28).padding(.vertical, 24)
            .frame(maxWidth: 1240).frame(maxWidth: .infinity)
        }
    }

    private func number(_ title: String, _ value: String, _ note: String, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Circle().fill(tint).frame(width: 7, height: 7)
                Text(title).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.dim)
            }
            Text(value).font(.system(size: 34, weight: .semibold).monospacedDigit()).contentTransition(.numericText())
            Text(note).font(.system(size: 12)).foregroundStyle(Desk.faint).lineLimit(1)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Desk.selected, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Desk.edge) }
    }

    private func funnel(_ stats: ApplicationStats) -> some View {
        let rows: [(String, Int, Color)] = [
            (t("Delivered", "Zugestellt"), stats.delivered, Desk.accent),
            (t("Answered", "Geantwortet"), stats.answered, Color(red: 0.48, green: 0.42, blue: 1)),
            (t("Talking", "Im Gespräch"), stats.talking + stats.offers, Desk.warning),
            (t("Offer", "Angebot"), stats.offers, Desk.success),
        ]
        let top = max(rows.first?.1 ?? 1, 1)
        return VStack(alignment: .leading, spacing: 13) {
            ForEach(rows, id: \.0) { row in
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(row.0).font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                        Spacer()
                        Text("\(row.1)").font(.system(size: 13, weight: .semibold).monospacedDigit())
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Desk.hover)
                            Capsule().fill(row.2).frame(width: max(6, geo.size.width * CGFloat(row.1) / CGFloat(top)))
                        }
                    }
                    .frame(height: 7)
                }
            }
            HStack(spacing: 14) {
                Label("\(stats.rejected) " + t("rejections", "Absagen"), systemImage: "xmark").foregroundStyle(Desk.faint)
                Label("\(stats.bounced) " + t("undeliverable", "unzustellbar"), systemImage: "exclamationmark.triangle").foregroundStyle(Desk.faint)
            }
            .font(.system(size: 11.5)).padding(.top, 2)
        }
    }

    private var news: some View {
        let replied = store.items.filter { $0.lastReply != nil || [.talking, .offer, .received, .rejected, .bounced].contains($0.stage) }
            .sorted { ($0.lastReply ?? $0.sent ?? .distantPast) > ($1.lastReply ?? $1.sent ?? .distantPast) }
        let sent = store.sorted.filter { $0.stage == .sent }
        let shown = Array((replied.prefix(4) + sent.prefix(6 - min(replied.count, 4))).prefix(6))
        return VStack(spacing: 2) {
            ForEach(shown) { item in
                Button { select(item.id) } label: {
                    HStack(spacing: 12) {
                        CompanyMark(name: item.company)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.company).font(.system(size: 13.5, weight: .semibold)).lineLimit(1)
                            Text(item.role).font(.system(size: 12)).foregroundStyle(Desk.dim).lineLimit(1)
                        }
                        Spacer(minLength: 10)
                        VStack(alignment: .trailing, spacing: 3) {
                            StageBadge(stage: item.stage)
                            Text((item.lastReply ?? item.sent)?.short ?? "").font(.system(size: 11)).foregroundStyle(Desk.faint)
                        }
                    }
                    .padding(.horizontal, 8).padding(.vertical, 7)
                    .contentShape(Rectangle())
                }
                .buttonStyle(RowHover())
            }
        }
    }

    private var planCard: some View {
        let next = store.plan.next()
        return Panel(title: t("Sending plan", "Versandplan")) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Circle().fill(store.plan.active ? Desk.success : Desk.faint).frame(width: 8, height: 8)
                        .shadow(color: store.plan.active ? Desk.success.opacity(0.7) : .clear, radius: 5)
                    Text(store.plan.active ? t("Running", "Läuft") : t("Paused", "Pausiert")).font(.system(size: 13, weight: .semibold))
                }
                Text(store.plan.summary).font(.system(size: 13)).foregroundStyle(Desk.dim)
                if let next, store.plan.active {
                    Text(t("Next one ", "Nächste ") + next.shortTime).font(.system(size: 12.5, weight: .medium)).foregroundStyle(Desk.accent)
                }
                Text(t("about \(store.plan.perDay) a day", "etwa \(store.plan.perDay) am Tag")).font(.system(size: 12)).foregroundStyle(Desk.faint)
                Button(t("Change", "Anpassen"), action: plan).buttonStyle(.pill)
            }
        }
    }
}

private struct RowHover: ButtonStyle {
    @State private var hovered = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(hovered || configuration.isPressed ? Desk.hover : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .onHover { hovered = $0 }
    }
}

// MARK: - Pipeline

private struct ApplicationsPipeline: View {
    @ObservedObject var store: JobApplicationStore
    @Binding var selected: UUID?
    @State private var target: JobApplication.Stage?
    @State private var showEndings = false

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 14) {
                // Drafts only when there are any: most applications go out right away.
                ForEach(JobApplication.Stage.pipeline.filter { $0 != .draft || !store.items(in: .draft).isEmpty }) { stage in column(stage) }
                if showEndings {
                    ForEach(JobApplication.Stage.endings) { stage in column(stage) }
                } else {
                    Button { withAnimation(.easeOut(duration: 0.2)) { showEndings = true } } label: {
                        VStack(spacing: 8) {
                            Image(systemName: "archivebox").font(.system(size: 15))
                            Text(t("Closed", "Abgeschlossen")).font(.system(size: 12.5, weight: .medium))
                            Text("\(JobApplication.Stage.endings.map { store.items(in: $0).count }.reduce(0, +))")
                                .font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.faint)
                        }
                        .foregroundStyle(Desk.dim).frame(width: 110, height: 120)
                        .background(Desk.selected, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Desk.edge, style: StrokeStyle(lineWidth: 1, dash: [4, 4])) }
                    }
                    .buttonStyle(.press)
                }
            }
            .padding(24)
        }
    }

    private func column(_ stage: JobApplication.Stage) -> some View {
        let items = store.items(in: stage)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                Image(systemName: stage.symbol).font(.system(size: 11, weight: .semibold)).foregroundStyle(stage.tint)
                Text(stage.title).font(.system(size: 13, weight: .semibold))
                Text("\(items.count)").font(.system(size: 12, weight: .medium).monospacedDigit()).foregroundStyle(Desk.faint)
                Spacer()
            }
            .padding(.horizontal, 4)
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(items.prefix(150)) { item in card(item) }
                    if items.count > 150 {
                        Text(t("and \(items.count - 150) more in “All”", "und \(items.count - 150) weitere unter „Alle“"))
                            .font(.system(size: 11.5)).foregroundStyle(Desk.faint).padding(.vertical, 6)
                    }
                }
                .padding(.bottom, 12)
            }
            .scrollIndicators(.never)
        }
        .padding(10)
        .frame(width: 272)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(target == stage ? stage.tint.opacity(0.08) : Desk.selected.opacity(0.55), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(target == stage ? stage.tint.opacity(0.5) : Desk.rule) }
        .dropDestination(for: String.self) { ids, _ in
            for id in ids.compactMap(UUID.init) { store.move(id, to: stage) }
            return true
        } isTargeted: { inside in target = inside ? stage : (target == stage ? nil : target) }
    }

    private func card(_ item: JobApplication) -> some View {
        Button { selected = item.id } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 9) {
                    CompanyMark(name: item.company, size: 26)
                    Text(item.company).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                    Spacer(minLength: 0)
                }
                Text(item.role).font(.system(size: 12)).foregroundStyle(Desk.dim).lineLimit(2).multilineTextAlignment(.leading)
                HStack(spacing: 6) {
                    if let sent = item.sent { Text(sent.short) }
                    if let channel = item.channel { Text("·"); Text(channel).lineLimit(1) }
                    Spacer(minLength: 0)
                    if item.dueForFollowUp() { Image(systemName: "bell.badge").foregroundStyle(Desk.warning).help(t("Follow up", "Nachfassen")) }
                }
                .font(.system(size: 11)).foregroundStyle(Desk.faint)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(selected == item.id ? Desk.pillSelected : Desk.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(selected == item.id ? Desk.accent.opacity(0.6) : Desk.edge) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.press)
        .draggable(item.id.uuidString)
    }
}

// MARK: - List

private struct ApplicationsList: View {
    @ObservedObject var store: JobApplicationStore
    let query: String
    @Binding var selected: UUID?
    @State private var stage: JobApplication.Stage?

    private var rows: [JobApplication] {
        let words = query.trimmingCharacters(in: .whitespaces).lowercased()
        return store.sorted.filter { item in
            (stage == nil || item.stage == stage)
                && (words.isEmpty || [item.company, item.role, item.category ?? "", item.email ?? ""].contains { $0.lowercased().contains(words) })
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    chip(t("All", "Alle"), count: store.items.count, on: stage == nil) { stage = nil }
                    ForEach(JobApplication.Stage.allCases) { s in
                        let n = store.items(in: s).count
                        if n > 0 { chip(s.title, count: n, on: stage == s, tint: s.tint) { stage = stage == s ? nil : s } }
                    }
                }
                .padding(.horizontal, 24).padding(.vertical, 14)
            }
            Table(rows, selection: $selected) {
                TableColumn(t("Company", "Firma")) { item in
                    HStack(spacing: 9) { CompanyMark(name: item.company, size: 22); Text(item.company).fontWeight(.medium) }
                }
                .width(min: 160, ideal: 220)
                TableColumn(t("Job", "Stelle"), value: \.role).width(min: 180, ideal: 320)
                TableColumn(t("Stage", "Stufe")) { item in StageBadge(stage: item.stage) }.width(130)
                TableColumn(t("Sent", "Gesendet")) { item in Text(item.sent?.short ?? "–").foregroundStyle(Desk.dim) }.width(80)
                TableColumn(t("Reply", "Antwort")) { item in Text(item.lastReply?.short ?? "–").foregroundStyle(Desk.dim) }.width(80)
                TableColumn(t("Channel", "Kanal")) { item in Text(item.channel ?? "–").foregroundStyle(Desk.dim) }.width(min: 80, ideal: 120)
            }
            .scrollContentBackground(.hidden)
            .tableStyle(.inset(alternatesRowBackgrounds: false))
        }
    }

    private func chip(_ title: String, count: Int, on: Bool, tint: Color = Desk.accent, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title).font(.system(size: 12.5, weight: on ? .semibold : .medium))
                Text("\(count)").font(.system(size: 11.5).monospacedDigit()).foregroundStyle(on ? Desk.text : Desk.faint)
            }
            .padding(.horizontal, 11).frame(height: 28)
            .background(on ? tint.opacity(0.22) : Desk.hover, in: Capsule())
            .overlay { Capsule().strokeBorder(on ? tint.opacity(0.5) : Desk.edge) }
        }
        .buttonStyle(.press)
    }
}

// MARK: - Detail

private struct ApplicationDetail: View {
    let item: JobApplication
    @ObservedObject var store: JobApplicationStore
    let close: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top, spacing: 12) {
                    CompanyMark(name: item.company, size: 42)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.company).font(.system(size: 17, weight: .semibold))
                        Text(item.role).font(.system(size: 13)).foregroundStyle(Desk.dim)
                    }
                    Spacer(minLength: 0)
                    Button(action: close) {
                        Image(systemName: "xmark").font(.system(size: 11, weight: .semibold)).frame(width: 26, height: 26)
                            .background(Desk.hover, in: Circle())
                    }.buttonStyle(.press)
                }
                Menu {
                    ForEach(JobApplication.Stage.allCases) { stage in
                        Button { store.move(item.id, to: stage) } label: { Label(stage.title, systemImage: stage.symbol) }
                    }
                } label: { StageBadge(stage: item.stage) }
                .menuStyle(.borderlessButton).fixedSize()
                HStack(spacing: 8) {
                    link(t("Job posting", "Anzeige"), "doc.text.magnifyingglass", item.posting)
                    link(t("Sent mail", "Gesendet"), "paperplane", item.sentProof)
                    link(t("Reply", "Antwort"), "arrowshape.turn.up.left", item.replyProof)
                }
                VStack(alignment: .leading, spacing: 9) {
                    field(t("Contact", "Ansprechpartner"), item.contact)
                    field(t("E-mail", "E-Mail"), item.email)
                    field(t("Channel", "Kanal"), item.channel)
                    field(t("Sent through", "Gesendet über"), item.via)
                    field(t("Found via", "Gefunden über"), item.source)
                    field(t("Work model", "Arbeitsmodell"), item.workModel)
                    field(t("Category", "Kategorie"), item.category)
                    field(t("CV", "Lebenslauf"), item.resume)
                    field(t("Next step", "Nächster Schritt"), item.nextStep)
                }
                if !item.events.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(t("Timeline", "Verlauf")).font(.system(size: 13, weight: .semibold)).padding(.bottom, 10)
                        ForEach(item.events.sorted { $0.date > $1.date }) { event in
                            HStack(alignment: .top, spacing: 10) {
                                VStack(spacing: 0) {
                                    Circle().fill((event.stage ?? item.stage).tint).frame(width: 8, height: 8).padding(.top, 4)
                                    Rectangle().fill(Desk.edge).frame(width: 1).frame(maxHeight: .infinity)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(event.date.shortTime).font(.system(size: 11)).foregroundStyle(Desk.faint)
                                    Text(event.text).font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                                }
                                .padding(.bottom, 12)
                            }
                        }
                    }
                }
                if let notes = item.notes, !notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(t("Notes", "Notizen")).font(.system(size: 13, weight: .semibold))
                        Text(notes).font(.system(size: 12.5)).foregroundStyle(Desk.dim).textSelection(.enabled)
                    }
                }
            }
            .padding(20)
        }
        .background(Desk.canvas)
    }

    @ViewBuilder private func link(_ title: String, _ symbol: String, _ url: String?) -> some View {
        if let url, let target = URL(string: url), url.hasPrefix("http") {
            Button { NSWorkspace.shared.open(target) } label: { Label(title, systemImage: symbol) }.buttonStyle(.pill)
        }
    }

    @ViewBuilder private func field(_ title: String, _ value: String?) -> some View {
        if let value, !value.isEmpty {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(title).font(.system(size: 12)).foregroundStyle(Desk.faint).frame(width: 110, alignment: .leading)
                Text(value).font(.system(size: 12.5)).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Sending plan

private struct SendingPlanView: View {
    @ObservedObject var store: JobApplicationStore
    let mochi: String
    let ask: (String) -> Void
    @State private var draft = SendingPlan()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Panel {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(t("\(mochi) sends applications for you", "\(mochi) verschickt Bewerbungen für dich")).font(.system(size: 16, weight: .semibold))
                            Text(draft.active ? (draft.next().map { t("Next one ", "Nächste ") + $0.shortTime } ?? "")
                                              : t("Paused. Nothing is sent.", "Pausiert. Es wird nichts gesendet."))
                                .font(.system(size: 13)).foregroundStyle(draft.active ? Desk.accent : Desk.dim)
                        }
                        Spacer()
                        Toggle("", isOn: $draft.active).toggleStyle(.switch).labelsHidden().controlSize(.large)
                    }
                }
                Panel {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(t("Look for replies in my mailbox", "Antworten in meinem Postfach suchen")).font(.system(size: 14, weight: .semibold))
                            Text(t("Every hour from 7 to 22, \(mochi) checks your connected mailbox and adds replies, receipts and bounces with date and time. Nothing is answered or deleted.",
                                   "Jede Stunde von 7 bis 22 Uhr schaut \(mochi) in dein verbundenes Postfach und trägt Antworten, Eingangsbestätigungen und Rückläufer mit Datum und Uhrzeit ein. Beantwortet oder gelöscht wird nichts."))
                                .font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(get: { draft.repliesOn }, set: { draft.checkReplies = $0 })).toggleStyle(.switch).labelsHidden()
                    }
                }
                Panel(title: t("How often", "Wie oft")) {
                    HStack(spacing: 6) {
                        ForEach(SendingPlan.minuteChoices, id: \.self) { minutes in
                            choice(Self.label(minutes),
                                   on: draft.minutes == minutes) { draft.minutes = minutes }
                        }
                    }
                }
                Panel(title: t("When", "Wann")) {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 18) {
                            hourPicker(t("from", "von"), $draft.from, range: 0...23)
                            hourPicker(t("until", "bis"), $draft.until, range: draft.from...23, end: true)
                            Spacer()
                        }
                        HourBar(from: draft.from, until: draft.until)
                        HStack(spacing: 6) {
                            ForEach(1...7, id: \.self) { day in
                                choice(Routine.dayNames[day], on: draft.days.isEmpty || draft.days.contains(day)) {
                                    var days = draft.days.isEmpty ? Array(1...7) : draft.days
                                    if let i = days.firstIndex(of: day) { days.remove(at: i) } else { days.append(day) }
                                    draft.days = days.count == 7 ? [] : days.sorted()
                                }
                            }
                        }
                    }
                }
                Panel(title: t("At most a day", "Höchstens am Tag")) {
                    HStack(spacing: 14) {
                        Stepper(value: $draft.dailyLimit, in: 0...200, step: 5) {
                            Text(draft.dailyLimit == 0 ? t("no limit", "keine Grenze") : t("\(draft.dailyLimit) applications", "\(draft.dailyLimit) Bewerbungen"))
                                .font(.system(size: 14, weight: .semibold).monospacedDigit())
                        }
                        .fixedSize()
                        Spacer()
                        Text(t("that makes about \(draft.perDay) a day", "das sind etwa \(draft.perDay) am Tag")).font(.system(size: 12.5)).foregroundStyle(Desk.faint)
                    }
                }
                Panel(title: t("What to look for", "Wonach suchen")) {
                    VStack(alignment: .leading, spacing: 8) {
                        TextEditor(text: $draft.brief)
                            .font(.system(size: 13)).scrollContentBackground(.hidden)
                            .padding(10).frame(minHeight: 96)
                            .background(Desk.canvas, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Desk.edge) }
                        Text(t("Jobs, places, what to leave out. Empty: \(mochi) uses what Mochi Memory knows about your job search.",
                               "Stellen, Orte, was nicht in Frage kommt. Leer: \(mochi) nimmt, was Mochi Memory über deine Jobsuche weiß."))
                            .font(.system(size: 12)).foregroundStyle(Desk.faint)
                    }
                }
                HStack(spacing: 10) {
                    Image(systemName: "bubble.left.and.text.bubble.right").foregroundStyle(Desk.accent)
                    Text(t("You can also just tell \(mochi): “Only every 30 minutes from 6 to 20 tomorrow.”",
                           "Du kannst es \(mochi) auch einfach sagen: „Morgen nur alle 30 Minuten, von 6 bis 20 Uhr.“"))
                        .font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                    Spacer()
                    Button(t("Ask \(mochi)", "\(mochi) fragen")) { ask(t("Change my sending plan: ", "Ändere meinen Versandplan: ")) }.buttonStyle(.pill)
                }
                .padding(.horizontal, 4)
            }
            .padding(.horizontal, 28).padding(.vertical, 24)
            .frame(maxWidth: 760).frame(maxWidth: .infinity)
        }
        .onAppear { draft = store.plan }
        .onChange(of: store.plan) { _, now in if now != draft { draft = now } }
        .onChange(of: draft) { _, now in store.setPlan(now) }
    }

    static func label(_ minutes: Int) -> String {
        if minutes < 60 { return t("\(minutes) min", "\(minutes) Min.") }
        let hours = (Double(minutes) / 60).formatted(.number.precision(.fractionLength(0...1)))
        return t("\(hours) h", "\(hours) Std.")
    }

    private func choice(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 12.5, weight: on ? .semibold : .medium)).monospacedDigit()
                .foregroundStyle(on ? Desk.onAccentFill : Desk.dim)
                .padding(.horizontal, 12).frame(minWidth: 44, minHeight: 30)
                .background(on ? Desk.accentFill : Desk.hover, in: Capsule())
                .overlay { if !on { Capsule().strokeBorder(Desk.edge) } }
        }
        .buttonStyle(.press)
    }

    private func hourPicker(_ title: String, _ value: Binding<Int>, range: ClosedRange<Int>, end: Bool = false) -> some View {
        HStack(spacing: 8) {
            Text(title).font(.system(size: 13)).foregroundStyle(Desk.dim)
            Picker("", selection: value) {
                ForEach(Array(range), id: \.self) { hour in Text(String(format: end ? "%02d:59" : "%02d:00", hour)).tag(hour) }
            }
            .labelsHidden().fixedSize()
        }
    }
}

/// The day as 24 small blocks, the sending hours lit.
private struct HourBar: View {
    let from: Int
    let until: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 3) {
                ForEach(0..<24, id: \.self) { hour in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(hour >= from && hour <= until ? Desk.accent : Desk.hover)
                        .frame(height: 18)
                }
            }
            HStack {
                ForEach([0, 6, 12, 18], id: \.self) { hour in
                    Text(String(format: "%02d", hour)).font(.system(size: 10.5).monospacedDigit()).foregroundStyle(Desk.faint)
                    if hour != 18 { Spacer() }
                }
                Spacer()
                Text("24").font(.system(size: 10.5).monospacedDigit()).foregroundStyle(Desk.faint)
            }
        }
    }
}


/// Launch switches that only test copies (bundle id with ".test.") obey; the real app ignores them.
enum TestHook {
    static var enabled: Bool { (Bundle.main.bundleIdentifier ?? "").contains(".test.") }
    static var open: String? { enabled ? ProcessInfo.processInfo.environment["MOCHI_OPEN"] : nil }
    static var importFile: String? { enabled ? ProcessInfo.processInfo.environment["MOCHI_TEST_IMPORT"] : nil }
}
