import ActivityKit
import SwiftUI
import WidgetKit

@main
struct MochiWidgets: WidgetBundle {
    var body: some Widget {
        TeamWidget()
        TeamLiveActivity()
    }
}

// MARK: Widget

struct GlanceEntry: TimelineEntry {
    let date: Date
    let data: GlanceData?
}

/// The widget has nothing to fetch: the app writes the team's state whenever the Mac reports a change and asks
/// the system to redraw.
struct GlanceProvider: TimelineProvider {
    func placeholder(in context: Context) -> GlanceEntry { GlanceEntry(date: Date(), data: .placeholder) }
    func getSnapshot(in context: Context, completion: @escaping (GlanceEntry) -> Void) {
        completion(GlanceEntry(date: Date(), data: context.isPreview ? .placeholder : GlanceData.load() ?? .placeholder))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<GlanceEntry>) -> Void) {
        let data = GlanceData.load(), now = Date()
        var entries = [GlanceEntry(date: now, data: data)]
        // A second entry for the moment the state turns stale, so the widget stops showing old work by itself.
        if let heard = data?.heard, heard.addingTimeInterval(GlanceData.staleAfter) > now {
            entries.append(GlanceEntry(date: heard.addingTimeInterval(GlanceData.staleAfter + 1), data: data))
        }
        completion(Timeline(entries: entries, policy: .never))
    }
}

struct TeamWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MochiTeam", provider: GlanceProvider()) { entry in
            TeamWidgetView(entry: entry).containerBackground(Desk.canvas, for: .widget)
        }
        .configurationDisplayName(t("Your Mochi", "Dein Mochi"))
        .description(t("Who is working right now, and whether a question waits for you.", "Wer gerade arbeitet und ob eine Frage auf dich wartet."))
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular])
    }
}

struct TeamWidgetView: View {
    let entry: GlanceEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let data = entry.data, data.waitingForMac {
            VStack(spacing: 6) {
                MochiCanvas(look: .coordinator).frame(width: 44, height: 44)
                Text(t("Waiting for your Mac …", "Warte auf deinen Mac …")).font(.caption).multilineTextAlignment(.center)
                    .foregroundStyle(Desk.dim)
            }
        } else if let data = entry.data, data.paired {
            switch family {
            case .systemMedium: medium(data)
            case .accessoryRectangular: rectangular(data)
            case .accessoryCircular: circular(data)
            default: small(data)
            }
        } else {
            VStack(spacing: 6) {
                MochiCanvas(look: .coordinator).frame(width: 44, height: 44)
                Text(t("Connect your Mac in the app", "Verbinde deinen Mac in der App")).font(.caption).multilineTextAlignment(.center)
                    .foregroundStyle(Desk.dim)
            }
        }
    }

    /// When the Mac was last heard from; without a known contact (a state saved by an older version) it says so
    /// instead of showing the time of the app's last start.
    private func lastSeen(_ data: GlanceData) -> String {
        guard let heard = data.heard else { return t("Last contact unknown", "Letzter Kontakt unbekannt") }
        return t("Last seen \(heard.formatted(date: .omitted, time: .shortened))", "Zuletzt \(heard.formatted(date: .omitted, time: .shortened))")
    }

    /// The project's name; the demo's made-up team says that it is one.
    private func project(_ data: GlanceData) -> String {
        data.demo == true ? t("Demo · \(data.project)", "Demo · \(data.project)") : data.project
    }

    private func headline(_ data: GlanceData) -> String {
        if data.stale(at: entry.date) { return t("No contact with your Mac", "Kein Kontakt zum Mac") }
        if data.waiting > 0, let agent = data.waitingAgent {
            return data.waiting == 1 ? t("\(agent) waits for you", "\(agent) wartet auf dich") : t("\(data.waiting) questions wait", "\(data.waiting) Fragen warten")
        }
        switch data.working.count {
        case 0: return t("Nothing is running", "Gerade läuft nichts")
        case 1: return t("\(data.working[0].name) is working", "\(data.working[0].name) arbeitet")
        default: return t("\(data.working.count) are working", "\(data.working.count) arbeiten")
        }
    }

    private func small(_ data: GlanceData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: -8) {
                ForEach((data.working.isEmpty ? [data.members.first].compactMap { $0 } : data.working).prefix(3), id: \.self) { member in
                    MochiCanvas(look: MochiLook(key: member.avatar), round: true).frame(width: 38, height: 38)
                        .overlay { Circle().strokeBorder(Desk.canvas, lineWidth: 2) }
                }
            }
            Spacer(minLength: 0)
            Text(headline(data)).font(.headline).foregroundStyle(data.waiting > 0 ? Desk.warning : Desk.text).lineLimit(2)
            Text(data.stale(at: entry.date) ? lastSeen(data) : project(data))
                .font(.caption).foregroundStyle(Desk.dim).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func medium(_ data: GlanceData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(headline(data)).font(.headline).foregroundStyle(data.waiting > 0 ? Desk.warning : Desk.text).lineLimit(1)
                Spacer()
                Text(project(data)).font(.caption).foregroundStyle(Desk.dim).lineLimit(1)
            }
            ForEach(data.members.prefix(4), id: \.self) { member in
                HStack(spacing: 8) {
                    MochiCanvas(look: MochiLook(key: member.avatar), round: true).frame(width: 22, height: 22)
                    Text(member.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                    Text(member.job).font(.caption).foregroundStyle(Desk.dim).lineLimit(1)
                    Spacer()
                    if data.stale(at: entry.date) {
                        // Without contact nobody is claimed to be working or free.
                        EmptyView()
                    } else if member.working {
                        Circle().fill(Desk.working).frame(width: 7, height: 7)
                        Text(t("working", "arbeitet")).font(.caption2.weight(.medium)).foregroundStyle(Desk.working)
                    } else {
                        Text(t("free", "frei")).font(.caption2).foregroundStyle(Desk.faint)
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func rectangular(_ data: GlanceData) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(data.coordinator).font(.headline).widgetAccentable()
            Text(headline(data)).font(.caption).lineLimit(2)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func circular(_ data: GlanceData) -> some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Text(data.stale(at: entry.date) ? "–" : data.waiting > 0 ? "!" : "\(data.working.count)").font(.title2.weight(.bold)).widgetAccentable()
                // Without contact the old state is not claimed, also not in the word under the number.
                Text(data.stale(at: entry.date) ? t("offline", "offline") : data.waiting > 0 ? t("ask", "Frage") : t("busy", "aktiv")).font(.system(size: 9))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(data.stale(at: entry.date) ? t("No contact with the Mac", "Kein Kontakt zum Mac")
                            : data.waiting > 0 ? t("\(data.waiting) questions wait", "\(data.waiting) Fragen warten")
                            : t("\(data.working.count) working", "\(data.working.count) arbeiten"))
    }
}

// MARK: Live Activity

struct TeamLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TeamActivity.self) { context in
            LockScreenActivity(context: context).activityBackgroundTint(Desk.canvas).activitySystemActionForegroundColor(Desk.text)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    MochiCanvas(look: MochiLook(key: context.state.avatars.first ?? context.attributes.coordinatorAvatar), round: true)
                        .frame(width: 40, height: 40)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    // Out of date (no word from the Mac for a while): no clock that claims the work goes on.
                    if !context.isStale {
                        Text(context.state.since, style: .timer).font(.caption.monospacedDigit()).foregroundStyle(Desk.dim)
                            .multilineTextAlignment(.trailing).frame(width: 60)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(ActivityText.title(context.state, stale: context.isStale)).font(.headline).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(ActivityText.detail(context.state, project: context.attributes.project, stale: context.isStale)).font(.caption)
                        .foregroundStyle(context.state.waiting > 0 && !context.isStale ? Desk.warning : Desk.dim).lineLimit(2)
                }
            } compactLeading: {
                MochiCanvas(look: MochiLook(key: context.state.avatars.first ?? context.attributes.coordinatorAvatar), round: true)
                    .frame(width: 22, height: 22)
            } compactTrailing: {
                if context.isStale {
                    Image(systemName: "wifi.slash").foregroundStyle(Desk.dim).accessibilityLabel(t("No contact with the Mac", "Kein Kontakt zum Mac"))
                } else if context.state.waiting > 0 {
                    Image(systemName: "hand.raised.fill").foregroundStyle(Desk.warning)
                } else {
                    Text("\(context.state.working.count)").font(.caption.weight(.bold)).foregroundStyle(Desk.working)
                }
            } minimal: {
                MochiCanvas(look: MochiLook(key: context.state.avatars.first ?? context.attributes.coordinatorAvatar), round: true)
                    .frame(width: 22, height: 22)
            }
        }
    }
}

struct LockScreenActivity: View {
    let context: ActivityViewContext<TeamActivity>

    var body: some View {
        HStack(spacing: 14) {
            HStack(spacing: -10) {
                ForEach(Array((context.state.avatars.isEmpty ? [context.attributes.coordinatorAvatar] : context.state.avatars).prefix(3).enumerated()), id: \.offset) { _, key in
                    MochiCanvas(look: MochiLook(key: key), round: true).frame(width: 44, height: 44)
                        .overlay { Circle().strokeBorder(Desk.canvas, lineWidth: 2) }
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(ActivityText.title(context.state, stale: context.isStale)).font(.headline).foregroundStyle(Desk.text).lineLimit(1)
                Text(ActivityText.detail(context.state, project: context.attributes.project, stale: context.isStale)).font(.subheadline)
                    .foregroundStyle(context.state.waiting > 0 && !context.isStale ? Desk.warning : Desk.dim).lineLimit(2)
            }
            Spacer(minLength: 0)
            if !context.state.working.isEmpty, !context.isStale {
                Text(context.state.since, style: .timer).font(.subheadline.monospacedDigit()).foregroundStyle(Desk.dim)
                    .multilineTextAlignment(.trailing).frame(width: 64)
            }
        }
        .padding(16)
    }
}

enum ActivityText {
    /// `stale`: iOS marks the activity out of date (no word from the Mac since its stale date): then it claims
    /// nobody's work and says that the contact is gone.
    static func title(_ state: TeamActivity.ContentState, stale: Bool = false) -> String {
        if stale { return t("No contact with the Mac", "Kein Kontakt zum Mac") }
        switch state.working.count {
        case 0: return state.waiting > 0 ? t("A question waits", "Eine Frage wartet") : t("All done", "Alles erledigt")
        case 1: return t("\(state.working[0]) is working", "\(state.working[0]) arbeitet")
        case 2: return t("\(state.working[0]) and \(state.working[1]) are working", "\(state.working[0]) und \(state.working[1]) arbeiten")
        default: return t("\(state.working.count) are working", "\(state.working.count) arbeiten")
        }
    }

    static func detail(_ state: TeamActivity.ContentState, project: String, stale: Bool = false) -> String {
        if stale { return t("Last state unknown · open Mochi", "Letzter Stand unbekannt · Mochi öffnen") }
        if state.waiting > 0, let agent = state.waitingAgent {
            return state.waiting == 1 ? t("\(agent) needs your answer", "\(agent) braucht deine Antwort")
                                      : t("\(state.waiting) questions wait for you", "\(state.waiting) Fragen warten auf dich")
        }
        return project
    }
}
