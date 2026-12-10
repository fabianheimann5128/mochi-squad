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
            case .pipeline: return t("Stages", "Stand")
            case .list: return t("List", "Liste")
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
                Button { chooseFile() } label: {
                    Label(importing ? t("Importing…", "Importiere …") : t("Import", "Importieren"), systemImage: "square.and.arrow.down")
                }
                .buttonStyle(.borderless).fixedSize().disabled(importing)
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
            // Opening the app brings in what another agent added meanwhile, without waiting for the next round.
            store.readInbox(projects: settings.projects)
            let parts = (TestHook.open ?? "").split(separator: "/").map(String.init)
            if parts.count > 1, let wanted = Tab(rawValue: parts[1]) { tab = wanted }
            if parts.count > 2 {
                let matches = store.sorted.filter { $0.company.localizedCaseInsensitiveContains(parts[2]) }
                selected = (matches.first { $0.stage == .talking } ?? matches.first)?.id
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
            Image(systemName: "paperplane").font(.system(size: 38, weight: .light)).foregroundStyle(Desk.accent)
            Text(t("No applications yet", "Noch keine Bewerbungen")).font(.system(size: 20, weight: .semibold))
            Text(t("Import the spreadsheet you kept so far, or let \(settings.value.coordinatorName) send the first ones.",
                   "Übernimm deine bisherige Tabelle, oder lass \(settings.value.coordinatorName) die ersten verschicken."))
                .font(.system(size: 14)).foregroundStyle(Desk.dim).multilineTextAlignment(.center).frame(maxWidth: 420)
            HStack(spacing: 10) {
                Button(t("Choose a spreadsheet…", "Tabelle auswählen …")) { chooseFile() }.buttonStyle(.primaryPill).disabled(importing)
                Button(t("Set up the sending plan", "Versandplan einrichten")) { tab = .plan }.buttonStyle(.pill)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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

/// The company's initials on a quiet neutral square.
private struct CompanyMark: View {
    let name: String
    var size: CGFloat = 32
    var body: some View {
        let letters = name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
        Text(letters.isEmpty ? "?" : letters)
            .font(.system(size: size * 0.36, weight: .semibold)).foregroundStyle(Desk.dim)
            .frame(width: size, height: size)
            .background(Desk.hover, in: RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: size * 0.26, style: .continuous).strokeBorder(Desk.edge) }
    }
}

private extension Date {
    var short: String { formatted(.dateTime.day().month(.abbreviated)) }
    var shortTime: String { formatted(.dateTime.day().month(.abbreviated).hour().minute()) }
}

// MARK: - Overview

/// The overview: the plan in one line, four figures, the weekly rhythm, where everything stands and the latest news.
/// Hairlines instead of boxes, one accent colour, numbers in tabular figures.
private struct ApplicationsOverview: View {
    @ObservedObject var store: JobApplicationStore
    let select: (UUID) -> Void
    let plan: () -> Void

    var body: some View {
        let stats = store.stats
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                planLine.padding(.bottom, 26)
                figures(stats).padding(.bottom, 30)
                HStack(alignment: .top, spacing: 40) {
                    VStack(alignment: .leading, spacing: 14) {
                        heading(t("Sent per week", "Gesendet pro Woche"), t("last 12 weeks", "letzte 12 Wochen"))
                        weekly(stats)
                    }
                    .frame(maxWidth: .infinity)
                    VStack(alignment: .leading, spacing: 14) {
                        heading(t("Where they stand", "Stand"), "\(stats.total)")
                        standing
                    }
                    .frame(width: 330)
                }
                .padding(.bottom, 34)
                heading(t("Latest", "Neueste Ereignisse"), t("replies first", "Antworten zuerst")).padding(.bottom, 6)
                activity
            }
            .padding(.horizontal, 36).padding(.vertical, 28)
            .frame(maxWidth: 1240).frame(maxWidth: .infinity)
        }
    }

    private func heading(_ title: String, _ note: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.system(size: 13, weight: .semibold))
            Spacer()
            Text(note).font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.faint)
        }
    }

    private var planLine: some View {
        let next = store.plan.next()
        return HStack(spacing: 10) {
            Circle().fill(store.plan.active ? Desk.success : Desk.faint).frame(width: 7, height: 7)
            Text(store.plan.active ? t("Sending", "Versand läuft") : t("Sending paused", "Versand pausiert")).font(.system(size: 12.5, weight: .semibold))
            Text(store.plan.summary).font(.system(size: 12.5)).foregroundStyle(Desk.dim)
            if store.plan.active, let next { Text("· " + t("next ", "nächste ") + next.shortTime).font(.system(size: 12.5)).foregroundStyle(Desk.dim) }
            if store.plan.repliesOn {
                Text("· " + t("mailbox checked every 30 minutes while applications wait for replies",
                              "Postfach wird alle 30 Minuten geprüft, solange Bewerbungen auf Antwort warten"))
                    .font(.system(size: 12.5)).foregroundStyle(Desk.dim)
            }
            Spacer()
            Button(t("Change", "Ändern"), action: plan).buttonStyle(.plain).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.accent)
        }
        .padding(.horizontal, 14).frame(height: 38)
        .background(Desk.selected, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Desk.edge) }
    }

    private func figures(_ stats: ApplicationStats) -> some View {
        let items: [(String, String, String)] = [
            (t("Sent this week", "Diese Woche gesendet"), "\(stats.thisWeek)", t("\(stats.total) in total", "\(stats.total) insgesamt")),
            (t("Reply rate", "Antwortquote"), stats.replyRate.formatted(.percent.precision(.fractionLength(0))), t("\(stats.answered) of \(stats.delivered) delivered", "\(stats.answered) von \(stats.delivered) zugestellt")),
            (t("In talks", "Im Gespräch"), "\(stats.talking + stats.offers)", stats.offers == 1 ? t("1 offer", "1 Angebot") : stats.offers > 1 ? t("\(stats.offers) offers", "\(stats.offers) Angebote") : t("no offer yet", "noch kein Angebot")),
            (t("Follow up", "Nachfassen"), "\(stats.followUp)", t("no reply after \(JobApplication.followUpDays) days", "ohne Antwort nach \(JobApplication.followUpDays) Tagen")),
        ]
        return HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.0).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.faint)
                    Text(item.1).font(.system(size: 32, weight: .semibold).monospacedDigit()).tracking(-0.5).contentTransition(.numericText())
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

    private func weekly(_ stats: ApplicationStats) -> some View {
        let last = stats.weeks.last?.start
        return Chart(Array(stats.weeks.enumerated()), id: \.offset) { _, week in
            BarMark(x: .value("Week", week.start, unit: .weekOfYear), y: .value("Sent", week.count), width: .ratio(0.55))
                .foregroundStyle(week.start == last ? Desk.accent : Desk.text.opacity(0.22))
                .cornerRadius(2)
                .annotation(position: .top, spacing: 4) {
                    if week.count > 0 { Text("\(week.count)").font(.system(size: 10).monospacedDigit()).foregroundStyle(Desk.faint) }
                }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .weekOfYear, count: 2)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated)).foregroundStyle(Desk.faint)
            }
        }
        .chartYAxis(.hidden)
        .frame(height: 190)
        .padding(.top, 6)
    }

    private var standing: some View {
        let stages: [JobApplication.Stage] = [.sent, .received, .talking, .offer, .rejected, .bounced]
        let counts = stages.map { stage in (stage, store.items(in: stage).count) }
        let total = max(1, counts.map(\.1).reduce(0, +))
        return VStack(alignment: .leading, spacing: 14) {
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(counts.filter { $0.1 > 0 }, id: \.0) { stage, count in
                        Rectangle().fill(stage.tint).frame(width: max(3, (geo.size.width - 12) * CGFloat(count) / CGFloat(total)))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
            }
            .frame(height: 10)
            VStack(spacing: 0) {
                ForEach(counts, id: \.0) { stage, count in
                    HStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 2).fill(stage.tint).frame(width: 8, height: 8)
                        Text(stage.title).font(.system(size: 12.5)).foregroundStyle(Desk.dim)
                        Spacer()
                        Text("\(count)").font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                        Text((Double(count) / Double(total)).formatted(.percent.precision(.fractionLength(0))))
                            .font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.faint).frame(width: 40, alignment: .trailing)
                    }
                    .frame(height: 30)
                    Rectangle().fill(Desk.rule).frame(height: 1)
                }
            }
        }
    }

    private var activity: some View {
        let replied = store.items.filter { $0.lastReply != nil || [.talking, .offer, .received, .rejected, .bounced].contains($0.stage) }
            .sorted { ($0.lastReply ?? $0.sent ?? .distantPast) > ($1.lastReply ?? $1.sent ?? .distantPast) }
        let sent = store.sorted.filter { $0.stage == .sent }
        let shown = Array((replied.prefix(5) + sent.prefix(8 - min(replied.count, 5))).prefix(8))
        return VStack(spacing: 0) {
            ForEach(shown) { item in
                Button { select(item.id) } label: {
                    HStack(spacing: 16) {
                        Text((item.lastReply ?? item.sent)?.shortTime ?? "–").font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.faint)
                            .frame(width: 110, alignment: .leading)
                        Text(item.company).font(.system(size: 13, weight: .semibold)).lineLimit(1).frame(width: 220, alignment: .leading)
                        Text(item.reply ?? item.role).font(.system(size: 13)).foregroundStyle(Desk.dim).lineLimit(1)
                        Spacer(minLength: 12)
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 2).fill(item.stage.tint).frame(width: 7, height: 7)
                            Text(item.stage.title).font(.system(size: 12)).foregroundStyle(Desk.dim)
                        }
                        .frame(width: 140, alignment: .leading)
                    }
                    .padding(.horizontal, 10).frame(height: 40)
                    .contentShape(Rectangle())
                }
                .buttonStyle(RowHover())
                Rectangle().fill(Desk.rule).frame(height: 1)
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
                TableColumn(t("Company", "Firma")) { item in Text(item.company).font(.system(size: 13, weight: .semibold)) }
                    .width(min: 160, ideal: 230)
                TableColumn(t("Job", "Stelle")) { item in Text(item.role).font(.system(size: 13)).foregroundStyle(Desk.dim) }
                    .width(min: 200, ideal: 360)
                TableColumn(t("Stage", "Stufe")) { item in
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 2).fill(item.stage.tint).frame(width: 7, height: 7)
                        Text(item.stage.title).font(.system(size: 12.5))
                    }
                }
                .width(140)
                TableColumn(t("Sent", "Gesendet")) { item in Text(item.sent?.short ?? "–").foregroundStyle(Desk.dim) }.width(80)
                TableColumn(t("Reply", "Antwort")) { item in Text(item.lastReply?.short ?? "–").foregroundStyle(Desk.dim) }.width(80)
                TableColumn(t("Channel", "Kanal")) { item in Text(item.channel ?? "–").foregroundStyle(Desk.dim) }.width(min: 80, ideal: 120)
                TableColumn(t("Through", "Über")) { item in Text(item.via ?? "–").foregroundStyle(Desk.dim) }.width(min: 60, ideal: 80)
            }
            .scrollContentBackground(.hidden)
            .tableStyle(.inset(alternatesRowBackgrounds: true))
            .environment(\.defaultMinListRowHeight, 34)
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
                // Head: who and what, the stage to change, when; then the three links side by side.
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(item.company).font(.system(size: 19, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 8)
                        Button(action: close) {
                            Image(systemName: "xmark").font(.system(size: 10.5, weight: .semibold)).foregroundStyle(Desk.dim).frame(width: 24, height: 24)
                                .background(Desk.hover, in: Circle())
                        }.buttonStyle(.press).help(t("Close", "Schließen"))
                    }
                    Text(item.role).font(.system(size: 13.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 10) {
                        Menu {
                            ForEach(JobApplication.Stage.allCases) { stage in
                                Button { store.move(item.id, to: stage) } label: { Label(stage.title, systemImage: stage.symbol) }
                            }
                        } label: { StageBadge(stage: item.stage) }
                        .menuStyle(.borderlessButton).fixedSize()
                        if let sent = item.sent {
                            Text(t("sent ", "gesendet ") + sent.shortTime).font(.system(size: 12).monospacedDigit()).foregroundStyle(Desk.faint)
                        }
                    }
                }
                let links = [(t("Posting", "Anzeige"), "doc.text.magnifyingglass", item.posting),
                             (t("Sent mail", "Gesendet"), "paperplane", item.sentProof),
                             (t("Reply", "Antwort"), "arrowshape.turn.up.left", item.replyProof)]
                    .filter { $0.2.map { $0.hasPrefix("http") } ?? false }
                if !links.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(links, id: \.0) { link in
                            Button { if let url = link.2.flatMap(URL.init(string:)) { NSWorkspace.shared.open(url) } } label: {
                                Label(link.0, systemImage: link.1).font(.system(size: 12, weight: .medium)).foregroundStyle(Desk.text)
                                    .frame(maxWidth: .infinity).frame(height: 30)
                                    .background(Desk.hover, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .overlay { RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Desk.edge) }
                            }.buttonStyle(.press)
                        }
                    }
                }
                Rectangle().fill(Desk.rule).frame(height: 1)
                // Facts: label above value, two columns, only what is known.
                let facts = [(t("Contact", "Ansprechpartner"), item.contact), (t("E-mail", "E-Mail"), item.email),
                             (t("Channel", "Kanal"), item.channel), (t("Sent through", "Gesendet über"), item.via),
                             (t("Work model", "Arbeitsmodell"), item.workModel), (t("Category", "Kategorie"), item.category),
                             (t("Found via", "Gefunden über"), item.source), (t("CV", "Lebenslauf"), item.resume)]
                    .compactMap { pair in pair.1.flatMap { $0.isEmpty ? nil : (pair.0, $0) } }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 16, alignment: .topLeading), GridItem(.flexible(), spacing: 16, alignment: .topLeading)],
                          alignment: .leading, spacing: 14) {
                    ForEach(facts, id: \.0) { fact in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(fact.0).font(.system(size: 11, weight: .medium)).foregroundStyle(Desk.faint)
                            Text(fact.1).font(.system(size: 12.5)).lineLimit(3).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                if let next = item.nextStep, !next.isEmpty {
                    HStack(alignment: .top, spacing: 9) {
                        Image(systemName: "arrow.forward.circle").foregroundStyle(Desk.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t("Next step", "Nächster Schritt")).font(.system(size: 11, weight: .medium)).foregroundStyle(Desk.faint)
                            Text(next).font(.system(size: 12.5)).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Desk.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                Rectangle().fill(Desk.rule).frame(height: 1)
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

struct SendingPlanView: View {
    @ObservedObject var store: JobApplicationStore
    let mochi: String
    let ask: (String) -> Void
    @State private var draft = SendingPlan()
    /// The switch was turned on: sending starts only after the inline "Start sending".
    @State private var confirming = false
    @EnvironmentObject private var manager: SessionManager
    @ObservedObject private var watch = ReplyWatch.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let proposal = manager.planProposal { SendingPlanCard(proposal: proposal) }
                Panel {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(t("\(mochi) sends applications for you", "\(mochi) verschickt Bewerbungen für dich")).font(.system(size: 16, weight: .semibold))
                                Text(draft.active ? (draft.next().map { t("Next one ", "Nächste ") + $0.shortTime } ?? "")
                                                  : t("Paused. Nothing is sent.", "Pausiert. Es wird nichts gesendet."))
                                    .font(.system(size: 13)).foregroundStyle(draft.active ? Desk.accent : Desk.dim)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(get: { draft.active || confirming }, set: { on in
                                withAnimation(.easeOut(duration: 0.18)) {
                                    if on { confirming = true } else { confirming = false; draft.active = false }
                                }
                            }))
                            .toggleStyle(.switch).labelsHidden().controlSize(.large)
                            .accessibilityLabel(t("\(mochi) sends applications for you", "\(mochi) verschickt Bewerbungen für dich"))
                        }
                        if confirming, !draft.active {
                            // Said once, plainly, before anything goes out in the user's name.
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Text(Self.confirmation(mochi: mochi, perDay: draft.perDay, from: watch.address))
                                    .font(.system(size: 13)).foregroundStyle(Desk.text).fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 8)
                                Button(t("Start sending", "Versand starten")) {
                                    withAnimation(.easeOut(duration: 0.18)) { confirming = false; draft.active = true }
                                }
                                .buttonStyle(.primaryPill)
                            }
                            .transition(.opacity)
                        }
                    }
                }
                RepliesPanel(mochi: mochi, on: Binding(get: { draft.repliesOn }, set: { draft.checkReplies = $0 }))
                Panel(title: t("How often", "Wie oft")) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 6) {
                            ForEach(SendingPlan.minuteChoices, id: \.self) { minutes in
                                choice(Self.label(minutes),
                                       on: draft.minutes == minutes) { draft.minutes = minutes }
                            }
                        }
                        HStack(spacing: 6) {
                            Text(t("At most a day", "Höchstens am Tag")).font(.system(size: 12.5)).foregroundStyle(Desk.faint).padding(.trailing, 6)
                            ForEach(SendingPlan.limitChoices, id: \.self) { limit in
                                choice("\(limit)", on: draft.limit == limit) { draft.dailyLimit = limit }
                            }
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
                        // What the plan means per day: what interval and hours allow, never more than the daily limit.
                        HStack(spacing: 6) {
                            Image(systemName: "equal.circle").foregroundStyle(Desk.accent)
                            Text(t("up to \(draft.perDay) applications a day", "bis zu \(draft.perDay) Bewerbungen am Tag")).font(.system(size: 13, weight: .semibold))
                            Text(t("· every \(draft.minutes) min from \(String(format: "%02d:00", draft.from)) to \(String(format: "%02d:59", draft.until))",
                                   "· alle \(draft.minutes) Min. von \(String(format: "%02d:00", draft.from)) bis \(String(format: "%02d:59", draft.until))"))
                                .font(.system(size: 12.5)).foregroundStyle(Desk.faint)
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

    /// The one sentence shown before sending starts.
    static func confirmation(mochi: String, perDay: Int, from address: String?) -> String {
        let sender = address ?? t("your connected mailbox", "deinem verbundenen Postfach")
        return t("\(mochi) sends up to \(perDay) applications a day in your name from \(sender) and searches the internet for job postings; you can pause any time.",
                 "\(mochi) verschickt bis zu \(perDay) Bewerbungen am Tag in deinem Namen von \(sender) und sucht dafür im Internet nach Stellen; du kannst jederzeit pausieren.")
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

/// Replies from the mailbox: instantly when the mailbox is set up (Mochi listens itself), otherwise a check every
/// 30 minutes by a model through the connected mail service.
private struct RepliesPanel: View {
    let mochi: String
    @Binding var on: Bool
    @ObservedObject private var watch = ReplyWatch.shared
    @State private var setup = false

    var body: some View {
        Panel {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(t("Replies from my mailbox", "Antworten aus meinem Postfach")).font(.system(size: 14, weight: .semibold))
                        Text(explanation).font(.system(size: 12.5)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Toggle("", isOn: $on).toggleStyle(.switch).labelsHidden()
                        .accessibilityLabel(t("Replies from my mailbox", "Antworten aus meinem Postfach"))
                }
                if on {
                    HStack(spacing: 8) {
                        Circle().fill(dot).frame(width: 7, height: 7)
                        Text(status).font(.system(size: 12.5, weight: .medium))
                        if let last = watch.lastMatch { Text("· " + t("last: ", "zuletzt: ") + last).font(.system(size: 12)).foregroundStyle(Desk.faint) }
                        Spacer()
                        if watch.configured {
                            Button(t("Disconnect", "Trennen")) { watch.disconnect() }.buttonStyle(.plain).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Desk.dim)
                        } else {
                            Button(t("Set up instant replies", "Sofort-Antworten einrichten")) { setup = true }.buttonStyle(.pill)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $setup) { MailSetup(done: { setup = false }).dialogStyle() }
        .task { if TestHook.open?.hasSuffix("/mailsetup") == true { setup = true } }
    }

    private var explanation: String {
        watch.configured
            ? t("\(mochi) listens to your mailbox and adds every reply, receipt and bounce the moment it arrives, with a notification on your Mac. Nothing is answered or deleted.",
                "\(mochi) lauscht an deinem Postfach und trägt jede Antwort, Eingangsbestätigung und jeden Rückläufer ein, sobald sie ankommen, mit einer Mitteilung auf deinem Mac. Beantwortet oder gelöscht wird nichts.")
            : t("Without setup, \(mochi) looks in your connected mailbox every 30 minutes while applications wait for replies. Set up instant replies and every reply arrives within seconds.",
                "Ohne Einrichtung schaut \(mochi) alle 30 Minuten in dein verbundenes Postfach, solange Bewerbungen auf Antwort warten. Mit Sofort-Antworten ist jede Antwort nach Sekunden da.")
    }

    private var status: String {
        switch watch.state {
        case .listening: return t("Listening to \(watch.address ?? "")", "Lauscht an \(watch.address ?? "")")
        case .connecting: return t("Connecting…", "Verbinde …")
        case .loginFailed: return t("Sign-in refused: make a new app password", "Anmeldung abgelehnt: neues App-Passwort erstellen")
        case .problem: return t("No connection, trying again", "Keine Verbindung, neuer Versuch läuft")
        case .off: return watch.configured ? t("Off", "Aus") : t("Every 30 minutes", "Alle 30 Minuten")
        }
    }

    private var dot: Color {
        switch watch.state {
        case .listening: return Desk.success
        case .loginFailed, .problem: return Desk.warning
        default: return Desk.faint
        }
    }
}

/// Connects a Gmail mailbox with an app password: the user makes it at Google and types it in; it goes into the
/// keychain and nowhere else.
private struct MailSetup: View {
    let done: () -> Void
    @State private var address = ""
    @State private var password = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(t("Instant replies from Gmail", "Sofort-Antworten aus Gmail")).font(.system(size: 18, weight: .semibold))
            Text(t("Mochi keeps a read-only connection to your inbox and notices replies to your applications the second they arrive. For that Google needs an app password: a separate password only for Mochi, which you can delete at any time.",
                   "Mochi hält eine Nur-Lesen-Verbindung zu deinem Posteingang und merkt Antworten auf deine Bewerbungen in der Sekunde, in der sie ankommen. Dafür braucht Google ein App-Passwort: ein eigenes Passwort nur für Mochi, das du jederzeit löschen kannst."))
                .font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 6) {
                Text("1. " + t("Make an app password at Google (2-step verification must be on).", "Bei Google ein App-Passwort erstellen (Bestätigung in zwei Schritten muss an sein)."))
                Link(t("Open Google app passwords", "Google-App-Passwörter öffnen"), destination: URL(string: "https://myaccount.google.com/apppasswords")!)
                    .padding(.leading, 16)
                Text("2. " + t("Enter your Gmail address and the 16 letters here.", "Deine Gmail-Adresse und die 16 Buchstaben hier eintragen."))
            }
            .font(.system(size: 12.5))
            TextField(t("Gmail address", "Gmail-Adresse"), text: $address).textFieldStyle(.roundedBorder)
            SecureField(t("App password", "App-Passwort"), text: $password).textFieldStyle(.roundedBorder)
            Text(t("The password lies only in your Mac's keychain. Mochi reads headers and the start of new mail, changes nothing and sends nothing.",
                   "Das Passwort liegt nur im Schlüsselbund deines Macs. Mochi liest Kopfzeilen und den Anfang neuer Mails, ändert nichts und sendet nichts."))
                .font(.system(size: 11.5)).foregroundStyle(Desk.faint).fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button(t("Cancel", "Abbrechen"), action: done).buttonStyle(.pill)
                Button(t("Connect", "Verbinden")) {
                    ReplyWatch.shared.connect(address: address, password: password)
                    AppState.shared.followSendingPlan(JobApplicationStore.shared.plan)
                    done()
                }
                .buttonStyle(.primaryPill)
                .disabled(!address.contains("@") || password.replacingOccurrences(of: " ", with: "").count < 12)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24).frame(width: 480)
    }
}

// MARK: - Sending plan proposal

/// A sending plan Mochi asked for that switches sending on or sends more: what would change, worded by the app, and
/// the user's click. Shown only on the Mac (chat and the page "Sending plan"), never on the phone or in a messenger.
struct SendingPlanCard: View {
    let proposal: SendingPlanProposal
    @EnvironmentObject private var manager: SessionManager
    @EnvironmentObject private var settings: SettingsStore
    @ObservedObject private var watch = ReplyWatch.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "paperplane").font(.system(size: 14, weight: .semibold)).foregroundStyle(Desk.accent)
                    .frame(width: 36, height: 36).background(Desk.accent.opacity(0.14), in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(t("Suggested: sending plan", "Vorschlag: Versandplan")).font(.system(size: 12, weight: .semibold)).foregroundStyle(Desk.faint)
                    Text(proposal.change).font(.system(size: 15, weight: .semibold)).foregroundStyle(Desk.text).fixedSize(horizontal: false, vertical: true)
                    Text(SendingPlanView.confirmation(mochi: settings.value.coordinatorName, perDay: proposal.after.perDay, from: watch.address))
                        .font(.system(size: 13)).foregroundStyle(Desk.dim).fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: 8) {
                Spacer(minLength: 8)
                Button(t("No", "Nein")) { withAnimation(.easeOut(duration: 0.2)) { manager.declineSendingPlan(proposal.id) } }.buttonStyle(.pill)
                Button(proposal.before.active ? t("Apply", "Übernehmen") : t("Start sending", "Versand starten")) {
                    withAnimation(.easeOut(duration: 0.2)) { _ = manager.confirmSendingPlan(proposal.id, store: .shared) }
                }
                .buttonStyle(.primaryPill)
            }
        }
        .padding(18).frame(maxWidth: 560, alignment: .leading)
        .background(Desk.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Desk.accent.opacity(0.3)) }
        .rise(0, distance: 10)
    }
}
